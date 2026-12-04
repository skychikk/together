import CryptoKit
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

    /// Записи одного вида с датой (detail = yyyy-MM-dd) в промежутке. Нужен supabase-v18.sql.
    static func days(_ kind: String, from: String, to: String, pair: String? = nil) async throws -> [Item] {
        var args = try credentials(pair)
        args["p_kind"] = kind
        args["p_from"] = from
        args["p_to"] = to
        return try await Cloud.call("pair_space_days", args)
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

    @MainActor private static var syncing = false

    /// Обмен профилями: отправляет своё имя и аватарку (раз в день и при изменении) и забирает профиль партнёра.
    /// Возвращает true, если профиль партнёра обновился. Два обмена сразу не идут: иначе они видят
    /// половину чужих изменений и ложно решают, что код устройства общий.
    @MainActor @discardableResult
    static func syncProfiles() async -> Bool {
        guard !syncing else { return false }
        syncing = true
        let result = await exchangeProfiles()
        syncing = false
        return result
    }

    @MainActor
    private static func exchangeProfiles() async -> Bool {
        let d = Store.defaults
        guard let pair = d.string(forKey: "pair"), UUID(uuidString: pair) != nil else { return false }
        let name = d.string(forKey: profileName) ?? ""
        let photo = d.data(forKey: avatar) ?? Data()
        let stamp = SHA256.hash(data: Data((name + "|" + Store.role + "|" + Store.key(.now)).utf8) + photo)
            .map { String(format: "%02x", $0) }.joined()
        let sentKey = "pairSpace.\(pair).profileSent"
        if !name.isEmpty, d.string(forKey: sentKey) != stamp {
            let sent = try? await send("room_profile", title: name, body: Store.role,
                                       data: photo.isEmpty ? nil : photo, id: slot("profile", in: pair), pair: pair)
            if sent != nil { d.set(stamp, forKey: sentKey) }
        }
        let rows: [Item]
        do { rows = try await list("room", pair: pair) } catch {
            d.set("Нет связи с общим хранилищем: \(error.localizedDescription)", forKey: statusKey)
            return false
        }
        guard d.string(forKey: "pair") == pair else { return false }
        // Чужой профиль помечен как «мой» — значит, у второго телефона тот же код устройства
        // (бывает после входа в чужой аккаунт). Заводим этому телефону новый код и всё отправляем заново.
        let mySlot = slot("profile", in: pair)
        if rows.contains(where: { $0.kind == "room_profile" && $0.mine && ($0.id != mySlot || (d.string(forKey: sentKey) == stamp && $0.title != name)) }) {
            d.set(UUID().uuidString, forKey: "pairSpace.device")
            for key in d.dictionaryRepresentation().keys where key.hasPrefix("pairSpace.\(pair).") { d.removeObject(forKey: key) }
            d.set("Исправлен общий код устройства — профиль отправлен заново (\(Date.now.formatted(date: .abbreviated, time: .shortened)))", forKey: "pairSpace.lastFix")
            return await exchangeProfiles()
        }
        // Своего профиля на сервере нет (например, пару пересоздали) — отправим заново в следующий раз.
        // Новый id тоже: старый мог остаться за прежним кодом устройства, и запись под ним не обновится.
        if !rows.contains(where: { $0.kind == "room_profile" && $0.mine }) {
            d.removeObject(forKey: sentKey)
            d.removeObject(forKey: "pairSpace.\(pair).profile")
        }
        // Партнёр — профиль с другой ролью и другим именем, самый свежий. Сначала чужие записи,
        // потом «мои» (на случай общего кода, пока он исправляется), чтобы имя не пропадало.
        let all = rows.filter { $0.kind == "room_profile" && $0.title != name }.sorted { $0.created_ms > $1.created_ms }
        let partnerRole = Thoughts.partnerRole
        let other = all.first { !$0.mine && $0.body == partnerRole } ?? all.first { !$0.mine }
            ?? all.first { $0.body == partnerRole && partnerRole != nil }
        guard let other else {
            d.set("Профиль партнёра ещё не пришёл: на втором телефоне откройте приложение. Записей профилей: \(rows.filter { $0.kind == "room_profile" }.count), моих: \(rows.filter { $0.kind == "room_profile" && $0.mine }.count)", forKey: statusKey)
            return false
        }
        d.set("Профиль партнёра получен ✓", forKey: statusKey)
        var changed = d.string(forKey: "partner.name") != other.title
        d.set(other.title, forKey: "partner.name")
        if d.double(forKey: "partner.avatarMs") != Double(other.created_ms) {
            if !other.attachment {
                d.removeObject(forKey: "partner.avatar")
            } else if let data = try? await file(other, pair: pair) {
                d.set(data, forKey: "partner.avatar")
            } else {
                return changed  // аватарка не скачалась, попробуем в следующий раз
            }
            d.set(Double(other.created_ms), forKey: "partner.avatarMs")
            changed = true
        }
        return changed
    }

    /// Что вышло при последнем обмене профилями — показываем в окне «Пара».
    static let statusKey = "pairSpace.profileStatus"

    static func slot(_ key: String, in pair: String) -> UUID {
        let storageKey = "pairSpace.\(pair).\(key)"
        if let value = Store.defaults.string(forKey: storageKey), let id = UUID(uuidString: value) { return id }
        let id = UUID()
        Store.defaults.set(id.uuidString, forKey: storageKey)
        return id
    }
}
