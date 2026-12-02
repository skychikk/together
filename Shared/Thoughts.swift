import Foundation

/// «Думаю о тебе» (и обнимаю, целую, скучаю): последнее нажатие второго человека.
/// Запоминается в общих настройках, чтобы его видел и виджет даже без интернета.
enum Thoughts {
    struct Row: Decodable {
        let from_role: String
        let ms: Int64
        let kind: String?
    }

    struct Kind {
        let id: String
        let emoji: String
        let button: String
        let verb: String
    }

    static let kinds = [
        Kind(id: "heart", emoji: "💗", button: "Думаю", verb: "думает о тебе"),
        Kind(id: "hug", emoji: "🫂", button: "Обнимаю", verb: "обнимает тебя"),
        Kind(id: "kiss", emoji: "😘", button: "Целую", verb: "целует тебя"),
        Kind(id: "miss", emoji: "🥺", button: "Скучаю", verb: "скучает по тебе"),
    ]

    static var partnerRole: String? {
        switch Store.role {
        case "boy": return "girl"
        case "girl": return "boy"
        default: return nil
        }
    }

    static var pronoun: String { partnerRole == "boy" ? "Он" : "Она" }
    /// Слово в роде второго человека: partner("ответил", "ответила").
    static func partner(_ boy: String, _ girl: String) -> String { partnerRole == "boy" ? boy : girl }

    static var partnerKind: Kind {
        kinds.first { $0.id == Store.defaults.string(forKey: "partnerThoughtKind") } ?? kinds[0]
    }
    /// «🫂 Она обнимает тебя»
    static var title: String { "\(partnerKind.emoji) \(pronoun) \(partnerKind.verb)" }

    /// Последнее нажатие второго, если оно было не больше суток назад.
    static func recent(now: Date = .now) -> Date? {
        guard let d = Store.defaults.object(forKey: "partnerThought") as? Date,
              now.timeIntervalSince(d) < 86_400 else { return nil }
        return d
    }

    /// Код пары, если можно отправлять (пара подключена и роль выбрана).
    static func pairForSending() throws -> String {
        guard let pair = Store.defaults.string(forKey: "pair") else {
            throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
        }
        guard partnerRole != nil else {
            throw Cloud.Failure(errorDescription: "Выбери в окне «Пара», кто ты: парень или девушка.")
        }
        return pair
    }

    static func send(_ kind: Kind) async throws {
        let pair = try pairForSending()
        let _: Int64 = try await Cloud.call("send_thought", ["p_pair": pair, "p_role": Store.role, "p_kind": kind.id])
    }

    /// Скачивает нажатие второго. Без интернета остаётся прошлое значение.
    static func refresh() async {
        guard let pair = Store.defaults.string(forKey: "pair"), let other = partnerRole,
              let rows: [Row] = try? await Cloud.call("get_thoughts", ["p_pair": pair]),
              Store.defaults.string(forKey: "pair") == pair,
              let row = rows.first(where: { $0.from_role == other }) else { return }
        Store.defaults.set(Date(timeIntervalSince1970: Double(row.ms) / 1000), forKey: "partnerThought")
        Store.defaults.set(row.kind ?? "heart", forKey: "partnerThoughtKind")
    }
}
