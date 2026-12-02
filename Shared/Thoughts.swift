import Foundation

/// «Думаю о тебе»: время последнего нажатия второго человека.
/// Запоминается в общих настройках, чтобы его видел и виджет даже без интернета.
enum Thoughts {
    struct Row: Decodable {
        let from_role: String
        let ms: Int64
    }

    static var partnerRole: String? {
        switch Store.role {
        case "boy": return "girl"
        case "girl": return "boy"
        default: return nil
        }
    }

    /// «Она думает о тебе» / «Он думает о тебе».
    static var title: String { "\(pronoun) думает о тебе" }
    static var pronoun: String { partnerRole == "boy" ? "Он" : "Она" }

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

    static func send() async throws {
        let pair = try pairForSending()
        let _: Int64 = try await Cloud.call("send_thought", ["p_pair": pair, "p_role": Store.role])
    }

    /// Скачивает время нажатия второго. Без интернета остаётся прошлое значение.
    static func refresh() async {
        guard let pair = Store.defaults.string(forKey: "pair"), let other = partnerRole,
              let rows: [Row] = try? await Cloud.call("get_thoughts", ["p_pair": pair]),
              let row = rows.first(where: { $0.from_role == other }) else { return }
        Store.defaults.set(Date(timeIntervalSince1970: Double(row.ms) / 1000), forKey: "partnerThought")
    }
}
