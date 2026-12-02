import Foundation

/// Настроение дня: каждый выбирает своё, второй видит его в приложении и на виджете.
/// Последнее настроение каждого хранится в общих настройках, чтобы его видел виджет.
enum Moods {
    struct Mood: Identifiable, Equatable {
        let id: String
        let emoji: String
        let boy: String
        let girl: String
        func text(for role: String?) -> String { role == "girl" ? girl : boy }
    }

    static let all: [Mood] = [
        Mood(id: "happy", emoji: "😊", boy: "Счастлив", girl: "Счастлива"),
        Mood(id: "love", emoji: "🥰", boy: "Влюблён", girl: "Влюблена"),
        Mood(id: "miss", emoji: "🥺", boy: "Скучаю", girl: "Скучаю"),
        Mood(id: "great", emoji: "😎", boy: "Всё отлично", girl: "Всё отлично"),
        Mood(id: "calm", emoji: "😌", boy: "Спокоен", girl: "Спокойна"),
        Mood(id: "playful", emoji: "😜", boy: "Игривое", girl: "Игривое"),
        Mood(id: "tired", emoji: "😴", boy: "Устал", girl: "Устала"),
        Mood(id: "busy", emoji: "🤯", boy: "Занят", girl: "Занята"),
        Mood(id: "hungry", emoji: "😋", boy: "Голоден", girl: "Голодна"),
        Mood(id: "sad", emoji: "😔", boy: "Грущу", girl: "Грущу"),
        Mood(id: "angry", emoji: "😤", boy: "Злюсь", girl: "Злюсь"),
        Mood(id: "sick", emoji: "🤒", boy: "Болею", girl: "Болею"),
        Mood(id: "hug", emoji: "🫂", boy: "Хочу обнимашек", girl: "Хочу обнимашек"),
    ]

    struct Row: Decodable {
        let from_role: String
        let mood: String
        let ms: Int64
    }

    /// Настроение роли ("boy"/"girl"), если его выбрали сегодня.
    static func today(_ role: String?, now: Date = .now) -> Mood? {
        guard let role, let id = Store.defaults.string(forKey: "mood-\(role)"),
              let at = Store.defaults.object(forKey: "moodAt-\(role)") as? Date,
              Calendar.current.isDate(at, inSameDayAs: now) else { return nil }
        return all.first { $0.id == id }
    }

    private static func remember(_ role: String, _ id: String, _ at: Date) {
        Store.defaults.set(id, forKey: "mood-\(role)")
        Store.defaults.set(at, forKey: "moodAt-\(role)")
    }

    static func set(_ mood: Mood) async throws {
        let pair = try Thoughts.pairForSending()
        let ms: Int64 = try await Cloud.call("set_mood", ["p_pair": pair, "p_role": Store.role, "p_mood": mood.id])
        remember(Store.role, mood.id, Date(timeIntervalSince1970: Double(ms) / 1000))
    }

    /// Скачивает настроения обоих. Без интернета остаются прошлые.
    static func refresh() async {
        guard let pair = Store.defaults.string(forKey: "pair"),
              let rows: [Row] = try? await Cloud.call("get_moods", ["p_pair": pair]) else { return }
        for r in rows { remember(r.from_role, r.mood, Date(timeIntervalSince1970: Double(r.ms) / 1000)) }
    }
}
