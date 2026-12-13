import CryptoKit
import Foundation
import WidgetKit

struct TogetherAccountProfile: Codable, Equatable {
    var name: String
    var avatar: Data
    var pair: String?
    var role: String
    var start: Date?
    var device: String?

    var isComplete: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !avatar.isEmpty }

    static var empty: Self { .init(name: "", avatar: Data(), pair: nil, role: "", start: nil, device: nil) }

    static var current: Self {
        let prefs = Store.defaults
        return Self(
            name: prefs.string(forKey: PairSpace.profileName) ?? "",
            avatar: prefs.data(forKey: PairSpace.avatar) ?? Data(),
            pair: prefs.string(forKey: "pair"),
            role: Store.role,
            start: prefs.object(forKey: "start") as? Date,
            device: prefs.string(forKey: "pairSpace.device")
        )
    }

    func apply() {
        let prefs = Store.defaults
        let samePair = prefs.string(forKey: "pair") == pair
        prefs.set(name, forKey: PairSpace.profileName)
        prefs.set(avatar, forKey: PairSpace.avatar)
        prefs.set(pair, forKey: "pair")
        prefs.set(role, forKey: "role")
        prefs.set(start, forKey: "start")
        // Код устройства у телефона один навсегда: при входе и выходе не меняем, иначе сервер перестаёт
        // узнавать свои записи (профиль, ответы), а у партнёра всплывает «Ждём».
        if prefs.string(forKey: "pairSpace.device") == nil { prefs.set(device, forKey: "pairSpace.device") }
        var forget = ["importantDates", "partnerThought", "partnerThoughtKind", "thought.seen"]
        if !samePair {
            forget += ["partner.name", "partner.avatar", "partner.avatarMs"]
            PairLog.note("Вход/выход из аккаунта с другим кодом пары — имя партнёра стёрто")
        }  // та же пара — партнёр тот же
        for key in forget { prefs.removeObject(forKey: key) }
        for kind in ["mood", "moodAt", "note", "noteAt"] {
            for role in ["boy", "girl"] { prefs.removeObject(forKey: kind + "-" + role) }
        }
        PairSpace.prepareDevice()
        WidgetCenter.shared.reloadAllTimelines()
    }
}

enum AccountVault {
    private struct RemoteProfile: Codable {
        let user_id: UUID
        let profile: TogetherAccountProfile
    }

    private struct RemoteFile: Decodable {
        let path: String
        let digest: String
    }

    private struct RemoteContents: Codable { let contents: Data }

    private struct FileWrite: Encodable {
        let user_id: UUID
        let path: String
        let digest: String
        let contents: Data
    }

    private static let stateEndpoint = "rest/v1/together_account_state"
    private static let fileEndpoint = "rest/v1/together_account_files"
    private static let activeKey = "account.active"
    private static let claimedKey = "account.claimed"
    private static let guestProfileKey = "account.guest.profile"
    private static let fileManager = FileManager.default

    static var active: UUID? { Store.defaults.string(forKey: activeKey).flatMap(UUID.init(uuidString:)) }

    static func profile(_ session: TogetherSession) async throws -> TogetherAccountProfile? {
        let data = try await AccountAPI.request(stateEndpoint, query: [owner(session), .init(name: "select", value: "user_id,profile")],
                                                session: session)
        return try JSONDecoder().decode([RemoteProfile].self, from: data).first?.profile
    }

    static func save(_ profile: TogetherAccountProfile, session: TogetherSession) async throws {
        let data = try JSONEncoder().encode(RemoteProfile(user_id: session.user.id, profile: profile))
        _ = try await AccountAPI.request(stateEndpoint, method: "POST",
            query: [.init(name: "on_conflict", value: "user_id")], body: data, session: session,
            prefer: "resolution=merge-duplicates,return=minimal")
    }

    static func importCandidate() -> TogetherAccountProfile {
        guard active == nil, !Store.defaults.bool(forKey: claimedKey) else { return .empty }
        return .current
    }

    @MainActor
    static func activate(_ remote: TogetherAccountProfile, session: TogetherSession) async throws -> TogetherAccountProfile {
        let prefs = Store.defaults
        let id = session.user.id
        let target = Store.accountDirectory(id)
        let current = TogetherAccountProfile.current
        let importing = active == nil && !prefs.bool(forKey: claimedKey)
            && (current.pair == nil || remote.pair == nil || current.pair == remote.pair)
        var merged = remote
        if importing && merged.pair == nil {
            merged.pair = current.pair
            merged.role = current.role
            merged.start = merged.start ?? current.start
        }
        // Код устройства принадлежит телефону, а не аккаунту: иначе вход в аккаунт на другом телефоне
        // даёт двум телефонам один код, и каждый считает профиль партнёра своим («Ждём»).
        merged.device = current.device ?? merged.device ?? UUID().uuidString

        try fileManager.createDirectory(at: target, withIntermediateDirectories: true)
        let diskProfile = target.appendingPathComponent("account-profile.json")
        if merged.pair == nil && !fileManager.fileExists(atPath: diskProfile.path) {
            try await restoreFiles(to: target, session: session)
        }
        if importing { try copyLegacyData(from: Store.dir, to: target) }
        if merged != remote { try await save(merged, session: session) }
        try write(try JSONEncoder().encode(merged), to: diskProfile)
        if active == nil {
            if importing {
                prefs.removeObject(forKey: guestProfileKey)
                prefs.set(true, forKey: claimedKey)
            } else {
                prefs.set(try JSONEncoder().encode(current), forKey: guestProfileKey)
            }
        }
        prefs.set(id.uuidString, forKey: activeKey)
        merged.apply()
        return merged
    }

    @MainActor
    static func deactivate() throws {
        guard let id = active else { return }
        let current = try JSONEncoder().encode(TogetherAccountProfile.current)
        try write(current, to: Store.accountDirectory(id).appendingPathComponent("account-profile.json"))
        let prefs = Store.defaults
        let guest = prefs.data(forKey: guestProfileKey)
            .flatMap { try? JSONDecoder().decode(TogetherAccountProfile.self, from: $0) } ?? .empty
        prefs.removeObject(forKey: activeKey)
        guest.apply()
    }

    static func syncFiles(session: TogetherSession) async throws {
        let folder = Store.accountDirectory(session.user.id)
        let url = folder.appendingPathComponent("account-digests.json")
        var synced = (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode([String: String].self, from: $0) } ?? [:]
        let local = paths(in: folder)
        // Upload images first so the index can only point to photos already on the server.
        let ordered = local.sorted { $0 == "memories.json" ? false : ($1 == "memories.json" ? true : $0 < $1) }
        for path in ordered {
            try Task.checkCancellation()
            let raw = try Data(contentsOf: folder.appendingPathComponent(path))
            let digest = hash(raw)
            guard !raw.isEmpty && raw.count <= PairSpace.maxBytes else { throw CocoaError(.fileWriteOutOfSpace) }
            if synced[path] == digest { continue }
            let bytes = try JSONEncoder().encode(FileWrite(user_id: session.user.id, path: path, digest: digest, contents: raw))
            _ = try await AccountAPI.request(fileEndpoint, method: "POST",
                query: [.init(name: "on_conflict", value: "user_id,path")], body: bytes, session: session,
                prefer: "resolution=merge-duplicates,return=minimal")
            synced[path] = digest
            try write(try JSONEncoder().encode(synced), to: url)
        }
        let existing = Set(local)
        for (path, digest) in synced where !existing.contains(path) {
            try Task.checkCancellation()
            _ = try await AccountAPI.request(fileEndpoint, method: "DELETE", query: [
                owner(session), .init(name: "path", value: "eq." + path), .init(name: "digest", value: "eq." + digest)
            ], session: session)
            synced.removeValue(forKey: path)
            try write(try JSONEncoder().encode(synced), to: url)
        }
    }

    private static func restoreFiles(to folder: URL, session: TogetherSession) async throws {
        let state = folder.appendingPathComponent("account-digests.json")
        var restored: [String: String] = [:]
        var offset = 0
        let pageSize = 100
        while true {
            let data = try await AccountAPI.request(fileEndpoint,
                query: [owner(session), .init(name: "select", value: "path,digest"),
                        .init(name: "order", value: "path.asc"), .init(name: "limit", value: String(pageSize)),
                        .init(name: "offset", value: String(offset))], session: session)
            let rows = try JSONDecoder().decode([RemoteFile].self, from: data)
            for item in rows where validPath(item.path) {
                try Task.checkCancellation()
                let path = folder.appendingPathComponent(item.path)
                if let existing = try? Data(contentsOf: path), hash(existing) == item.digest {
                    restored[item.path] = item.digest
                    continue
                }
                if fileManager.fileExists(atPath: path.path) { continue }
                let data = try await AccountAPI.request(fileEndpoint,
                    query: [owner(session), .init(name: "select", value: "contents"),
                            .init(name: "path", value: "eq." + item.path)], session: session)
                guard let file = try JSONDecoder().decode([RemoteContents].self, from: data).first,
                      hash(file.contents) == item.digest else { throw CocoaError(.fileReadCorruptFile) }
                try write(file.contents, to: path)
                restored[item.path] = item.digest
            }
            if rows.count < pageSize { break }
            offset += rows.count
        }
        try write(try JSONEncoder().encode(restored), to: state)
    }

    private static func copyLegacyData(from source: URL, to destination: URL) throws {
        for relative in paths(in: source) {
            let target = destination.appendingPathComponent(relative)
            let local = try Data(contentsOf: source.appendingPathComponent(relative))
            if relative == "memories.json",
               let current = try? Data(contentsOf: target),
               let first = try? JSONDecoder().decode([String: Memory].self, from: current),
               let second = try? JSONDecoder().decode([String: Memory].self, from: local) {
                try write(try JSONEncoder().encode(first.merging(second) { existing, _ in existing }), to: target)
            } else if !fileManager.fileExists(atPath: target.path) {
                try write(local, to: target)
            }
        }
    }

    private static func paths(in folder: URL) -> [String] {
        var files: [String] = []
        if fileManager.fileExists(atPath: folder.appendingPathComponent("memories.json").path) { files.append("memories.json") }
        for name in ["photos", "thumbs"] {
            let dir = folder.appendingPathComponent(name)
            let children = (try? fileManager.contentsOfDirectory(atPath: dir.path)) ?? []
            files.append(contentsOf: children.map { name + "/" + $0 }.filter(validPath))
        }
        return files
    }

    private static func validPath(_ path: String) -> Bool {
        path == "memories.json" || path.range(of: #"^(photos|thumbs)/[0-9]{4}-[0-9]{2}-[0-9]{2}\.jpg$"#, options: .regularExpression) != nil
    }

    private static func owner(_ session: TogetherSession) -> URLQueryItem {
        .init(name: "user_id", value: "eq." + session.user.id.uuidString.lowercased())
    }

    private static func hash(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private static func write(_ data: Data, to path: URL) throws {
        try fileManager.createDirectory(at: path.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: path, options: .atomic)
    }
}
