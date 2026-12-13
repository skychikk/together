import SwiftUI
import UIKit
import WidgetKit

struct Memory: Codable {
    var caption: String
    var hasPhoto: Bool
    /// nil/false — ещё не отправлено на сервер (старые записи тоже уйдут при первой синхронизации).
    var synced: Bool?
    /// Версия с сервера: по ней понимаем, что запись поменялась.
    var ver: Int64?
    /// Личные заметки: каждый пишет только свою (роль выбирается в окне «Пара»).
    var noteBoy: String?
    var noteGirl: String?
}

/// Все данные лежат в общей папке App Group, чтобы их видел и виджет.
/// Сервер — общая копия для двоих; телефон хранит свою копию, поэтому всё работает и без интернета.
final class Store: ObservableObject {
    static let group = "group.com.vlad.together"
    static let groupDir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    static var baseDirectory: URL { groupDir ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static func accountDirectory(_ id: UUID) -> URL {
        baseDirectory.appendingPathComponent("accounts", isDirectory: true)
            .appendingPathComponent(id.uuidString.lowercased(), isDirectory: true)
    }
    static var dir: URL {
        if let scope = defaults.string(forKey: "account.active"), let id = UUID(uuidString: scope) {
            return accountDirectory(id)
        }
        return defaults.bool(forKey: "account.claimed") ? baseDirectory.appendingPathComponent("guest", isDirectory: true) : baseDirectory
    }
    private let workingDirectory: URL
    private var isCurrentScope: Bool { workingDirectory == Store.dir }
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }
    /// "boy", "girl" или "" — у каждого телефона своя.
    static var role: String { defaults.string(forKey: "role") ?? "" }

    @Published var startDate: Date? {
        didSet {
            guard isCurrentScope else { return }
            Store.defaults.set(startDate, forKey: "start")
            WidgetCenter.shared.reloadAllTimelines()
            if !applyingRemote, let pair, let startDate {
                Task { _ = try? await Cloud.call("set_start", ["p_pair": pair, "p_date": Store.key(startDate)]) as String? }
            }
        }
    }
    /// Секретный код пары: у обоих телефонов одинаковый.
    @Published var pair: String? {
        didSet {
            guard isCurrentScope else { return }
            Store.defaults.set(pair, forKey: "pair")
            if pair != oldValue {
                PairLog.note("Код пары сменился: \(oldValue.map { String($0.prefix(8)) } ?? "нет") → \(pair.map { String($0.prefix(8)) } ?? "нет"), имя партнёра стёрто")
                // Другой партнёр — забываем профиль и касания прежнего.
                for key in ["partner.name", "partner.avatar", "partner.avatarMs", "partnerThought", "partnerThoughtKind", "thought.seen"] {
                    Store.defaults.removeObject(forKey: key)
                }
            }
            // Новая пара: всё своё отправить туда заново, иначе синхронизация сочтёт эти дни удалёнными.
            if pair != oldValue {
                try? commit(memories.mapValues { var m = $0; m.synced = false; m.ver = nil; return m })
            }
        }
    }
    /// Ключ — "yyyy-MM-dd"
    @Published var memories: [String: Memory] = [:]
    @Published var syncing = false
    @Published var syncError: String?
    /// Когда второй последний раз нажал «Думаю о тебе» (за последние сутки).
    @Published var partnerThought: Date? = Thoughts.recent()
    /// Меняется после синхронизации настроений, записок и дат, чтобы экраны перерисовались.
    @Published var cloudVersion = 0
    /// Открыто ли окно «Оформление» (живёт выше вкладок, чтобы не закрываться при смене темы).
    @Published var showAppearance = false
    /// Какую вкладку открыть (например, из «Входящих»).
    @Published var openTab: Int?
    private var applyingRemote = false

    init() {
        workingDirectory = Store.dir
        startDate = Store.defaults.object(forKey: "start") as? Date
        pair = Store.defaults.string(forKey: "pair")
        memories = Store.loadMemories()
    }

    // MARK: файлы

    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static func key(_ d: Date) -> String { fmt.string(from: d) }

    static func url(_ folder: String, _ key: String, in directory: URL = Store.dir) -> URL {
        let d = directory.appendingPathComponent(folder)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d.appendingPathComponent(key + ".jpg")
    }
    static var memoriesURL: URL { dir.appendingPathComponent("memories.json") }

    static func loadMemories() -> [String: Memory] {
        guard let data = try? Data(contentsOf: memoriesURL) else { return [:] }
        return (try? JSONDecoder().decode([String: Memory].self, from: data)) ?? [:]
    }

    private func commit(_ next: [String: Memory]) throws {
        try FileManager.default.createDirectory(at: workingDirectory, withIntermediateDirectories: true)
        try JSONEncoder().encode(next).write(to: workingDirectory.appendingPathComponent("memories.json"), options: .atomic)
        memories = next
        if isCurrentScope { WidgetCenter.shared.reloadAllTimelines() }
    }

    private func removeFiles(_ k: String) {
        try? FileManager.default.removeItem(at: Store.url("photos", k, in: workingDirectory))
        try? FileManager.default.removeItem(at: Store.url("thumbs", k, in: workingDirectory))
    }

    // MARK: изменения

    /// Сохраняет на телефон, потом пробует отправить. Возвращает текст, если отправить не вышло.
    @MainActor
    func save(_ date: Date, caption: String, note: String, image: UIImage?) async throws -> String? {
        guard isCurrentScope else { throw CancellationError() }
        let k = Store.key(date)
        if let image {
            guard let full = image.resized(1600).jpegData(compressionQuality: 0.8),
                  let thumb = image.resized(500).jpegData(compressionQuality: 0.8) else { throw CocoaError(.fileWriteUnknown) }
            try full.write(to: Store.url("photos", k, in: workingDirectory), options: .atomic)
            try thumb.write(to: Store.url("thumbs", k, in: workingDirectory), options: .atomic)
        }
        var next = memories
        let old = memories[k]
        let memory = Memory(caption: caption, hasPhoto: image != nil, synced: false, ver: old?.ver,
                            noteBoy: Store.role == "boy" ? note : old?.noteBoy,
                            noteGirl: Store.role == "girl" ? note : old?.noteGirl)
        next[k] = memory
        try commit(next)

        guard let pair else { return nil }
        do {
            next[k] = try await push(k, memory, pair)
            try commit(next)
            return nil
        } catch {
            return "Сохранено на телефоне. На сервер отправится при следующей синхронизации."
        }
    }

    /// Удаляет и на сервере, и на телефоне. Без интернета не удаляет, чтобы день не «воскрес» при синхронизации.
    @MainActor
    func remove(_ date: Date) async throws {
        guard isCurrentScope else { throw CancellationError() }
        let k = Store.key(date)
        if let pair, memories[k]?.synced == true {
            let _: Int = try await Cloud.call("delete_memory", ["p_pair": pair, "p_day": k])
        }
        var next = memories
        next[k] = nil
        try commit(next)
        removeFiles(k)
    }

    private func push(_ k: String, _ m: Memory, _ pair: String) async throws -> Memory {
        guard isCurrentScope else { throw CancellationError() }
        let thumb = m.hasPhoto ? (try? Data(contentsOf: Store.url("thumbs", k, in: workingDirectory)))?.base64EncodedString() : nil
        let photo = m.hasPhoto ? (try? Data(contentsOf: Store.url("photos", k, in: workingDirectory)))?.base64EncodedString() : nil
        let ver: Int64 = try await Cloud.call("save_memory", [
            "p_pair": pair, "p_day": k, "p_caption": m.caption, "p_thumb": thumb, "p_photo": photo,
            // Отправляем только свою заметку; null не трогает заметку второго.
            "p_note_boy": Store.role == "boy" ? m.noteBoy ?? "" : nil,
            "p_note_girl": Store.role == "girl" ? m.noteGirl ?? "" : nil,
        ])
        var out = m
        out.synced = true
        out.ver = ver
        return out
    }

    // MARK: синхронизация

    @MainActor
    func sync() async {
        guard let pair, !syncing, isCurrentScope else { return }
        syncing = true
        defer { syncing = false }
        await Thoughts.refresh()
        guard isCurrentScope else { return }
        await Moods.refresh()
        guard isCurrentScope else { return }
        await DayNotes.refresh()
        guard isCurrentScope else { return }
        await ImportantDates.refresh()
        guard isCurrentScope else { return }
        partnerThought = Thoughts.recent()
        cloudVersion += 1
        WidgetCenter.shared.reloadAllTimelines()
        do {
            var next = memories

            // 1. Отправить то, что ещё не ушло.
            for (k, m) in next where m.synced != true {
                next[k] = try await push(k, m, pair)
                try commit(next)
            }

            // 2. Дата начала: у кого есть — та и общая.
            let remoteStart: String? = try await Cloud.call("get_start", ["p_pair": pair])
            guard isCurrentScope else { return }
            if let remoteStart, let d = Store.fmt.date(from: remoteStart) {
                if startDate.map(Store.key) != remoteStart {
                    applyingRemote = true
                    startDate = d
                    applyingRemote = false
                }
            } else if let startDate {
                let _: String? = try await Cloud.call("set_start", ["p_pair": pair, "p_date": Store.key(startDate)])
            }

            // 3. Скачать изменения от второго телефона.
            let rows: [Cloud.Row] = try await Cloud.call("list_memories", ["p_pair": pair])
            let remoteKeys = Set(rows.map(\.day))
            for (k, m) in next where m.synced == true && !remoteKeys.contains(k) {
                next[k] = nil   // удалили на другом телефоне
                removeFiles(k)
            }
            for r in rows where next[r.day]?.ver != r.ver {
                if r.has_photo {
                    for (kind, folder) in [("thumb", "thumbs"), ("photo", "photos")] {
                        let b64: String? = try await Cloud.call("get_photo", ["p_pair": pair, "p_day": r.day, "p_kind": kind])
                        if let b64, let data = Data(base64Encoded: b64) {
                            try data.write(to: Store.url(folder, r.day, in: workingDirectory), options: .atomic)
                        }
                    }
                } else {
                    removeFiles(r.day)
                }
                next[r.day] = Memory(caption: r.caption, hasPhoto: r.has_photo, synced: true, ver: r.ver,
                                     noteBoy: r.note_boy, noteGirl: r.note_girl)
            }
            try commit(next)
            syncError = nil
        } catch {
            syncError = error.localizedDescription
        }
    }

    // MARK: чтение для экранов и виджета

    static func thumb(for d: Date) -> UIImage? { UIImage(contentsOfFile: url("thumbs", key(d)).path) }
    static func photo(for d: Date) -> UIImage? { UIImage(contentsOfFile: url("photos", key(d)).path) }

    /// Фото для виджета: этот же день в прошлые годы, иначе — новое каждый день по кругу.
    static func widgetPhoto(now: Date) -> UIImage? {
        let folder = dir.appendingPathComponent("thumbs").path
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [])
            .filter { $0.hasSuffix(".jpg") }.sorted()
        guard !names.isEmpty else { return nil }
        let monthDay = String(key(now).suffix(6)) + ".jpg"   // "-MM-dd.jpg"
        let dayIndex = Calendar.current.ordinality(of: .day, in: .era, for: now) ?? 0
        let name = names.last { $0.hasSuffix(monthDay) } ?? names[dayIndex % names.count]
        return UIImage(contentsOfFile: folder + "/" + name)
    }
}

extension UIImage {
    func resized(_ maxSide: CGFloat) -> UIImage {
        let s = min(1, maxSide / max(size.width, size.height))
        let newSize = CGSize(width: size.width * s, height: size.height * s)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}

/// Журнал «куда пропал партнёр»: последние события про пару и профиль, виден в окне «Пара».
enum PairLog {
    static let key = "pairSpace.log"

    static func note(_ text: String) {
        let d = Store.defaults
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "dd.MM HH:mm:ss"
        let line = f.string(from: .now) + " — " + text
        d.set(Array(((d.stringArray(forKey: key) ?? []) + [line]).suffix(20)), forKey: key)
    }

    /// Кратко о главном: есть ли код пары, своё имя и имя партнёра.
    static var state: String {
        let d = Store.defaults
        func has(_ k: String) -> String { (d.string(forKey: k) ?? "").isEmpty ? "нет" : "есть" }
        return "пара \(has("pair")), моё имя \(has("pairSpace.profile.name")), имя партнёра \(has("partner.name")), код телефона \(has("pairSpace.device"))"
    }
}
