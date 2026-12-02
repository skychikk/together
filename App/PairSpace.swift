import Foundation

enum PairSpace {
    struct Item: Decodable, Identifiable {
        let id: UUID
        let kind: String
        let name: String
        let title: String
        let body: String
        let detail: String
        let created_ms: Int64
        let visible_ms: Int64
        let attachment: Bool
        let mine: Bool
        let checked: Bool

        var date: Date { Date(timeIntervalSince1970: Double(created_ms) / 1000) }
        var arrival: Date { Date(timeIntervalSince1970: Double(visible_ms) / 1000) }
    }

    static let maxBytes = 2_500_000
    static let profileName = "pairSpace.profile.name"
    static let avatar = "pairSpace.profile.avatar"
    static let widgetStyle = "pairSpace.widget.style"

    static func prepareDevice() {
        if Store.defaults.string(forKey: "pairSpace.device") == nil {
            Store.defaults.set(UUID().uuidString, forKey: "pairSpace.device")
        }
    }

    private static func credentials(_ pair: String? = nil) throws -> [String: Any?] {
        guard let pair = pair ?? Store.defaults.string(forKey: "pair"),
              let code = UUID(uuidString: pair),
              let device = Store.defaults.string(forKey: "pairSpace.device") else {
            throw Cloud.Failure(errorDescription: "Открой «Пара» и подключись по коду.")
        }
        return ["p_pair": code.uuidString, "p_device": device]
    }

    @discardableResult
    static func send(
        _ kind: String, title: String = "", body: String = "", detail: String = "",
        data: Data? = nil, date: Date = .now, id: UUID = UUID(), pair: String? = nil
    ) async throws -> UUID {
        guard (data?.count ?? 0) <= maxBytes else {
            throw Cloud.Failure(errorDescription: "Файл слишком большой. Максимум 2,5 МБ.")
        }
        var args = try credentials(pair)
        args["p_id"] = id.uuidString
        args["p_kind"] = kind
        args["p_name"] = Store.defaults.string(forKey: profileName) ?? ""
        args["p_title"] = title
        args["p_body"] = body
        args["p_detail"] = detail
        args["p_payload"] = data?.base64EncodedString() as Any?
        args["p_visible_ms"] = Int64(date.timeIntervalSince1970 * 1000)
        return try await Cloud.call("pair_space_send", args)
    }

    static func list(_ category: String? = nil, pair: String? = nil) async throws -> [Item] {
        var args = try credentials(pair)
        args["p_category"] = category as Any?
        return try await Cloud.call("pair_space_list", args)
    }

    static func file(_ item: Item, pair: String? = nil) async throws -> Data {
        var args = try credentials(pair)
        args["p_id"] = item.id.uuidString
        let encoded: String? = try await Cloud.call("pair_space_file", args)
        guard let encoded, let data = Data(base64Encoded: encoded), data.count <= maxBytes else {
            throw Cloud.Failure(errorDescription: "Вложение недоступно.")
        }
        return data
    }

    static func update(_ item: Item, checked: Bool?, pair: String? = nil) async throws {
        var args = try credentials(pair)
        args["p_id"] = item.id.uuidString
        args["p_checked"] = checked as Any?
        let changed: Bool = try await Cloud.call("pair_space_update", args)
        if !changed { throw Cloud.Failure(errorDescription: "Запись уже удалена или доступна только автору.") }
    }

    static func slot(_ key: String, in pair: String) -> UUID {
        let storageKey = "pairSpace.\(pair).\(key)"
        if let value = Store.defaults.string(forKey: storageKey), let id = UUID(uuidString: value) { return id }
        let id = UUID()
        Store.defaults.set(id.uuidString, forKey: storageKey)
        return id
    }
}
