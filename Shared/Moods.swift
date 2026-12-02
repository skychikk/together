import Foundation

/// Значение «на сегодня» для каждой роли (настроение, записка) в общих настройках — его читает и виджет.
enum Daily {
    static func remember(_ kind: String, _ role: String, _ value: String, ms: Int64) {
        Store.defaults.set(value, forKey: "\(kind)-\(role)")
        Store.defaults.set(Date(timeIntervalSince1970: Double(ms) / 1000), forKey: "\(kind)At-\(role)")
    }

    /// Значение роли ("boy"/"girl"), если его задали сегодня.
    static func today(_ kind: String, _ role: String?, now: Date) -> String? {
        guard let role, let value = Store.defaults.string(forKey: "\(kind)-\(role)"),
              let at = Store.defaults.object(forKey: "\(kind)At-\(role)") as? Date,
              Calendar.current.isDate(at, inSameDayAs: now) else { return nil }
        return value
    }
}

/// Настроение дня: каждый выбирает своё, второй видит его в приложении и на виджете.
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

    static func today(_ role: String?, now: Date = .now) -> Mood? {
        Daily.today("mood", role, now: now).flatMap { id in all.first { $0.id == id } }
    }

    static func set(_ mood: Mood) async throws {
        let pair = try Thoughts.pairForSending()
        let ms: Int64 = try await Cloud.call("set_mood", ["p_pair": pair, "p_role": Store.role, "p_mood": mood.id])
        Daily.remember("mood", Store.role, mood.id, ms: ms)
    }

    /// Скачивает настроения обоих. Без интернета остаются прошлые.
    static func refresh() async {
        guard let pair = Store.defaults.string(forKey: "pair"),
              let rows: [Row] = try? await Cloud.call("get_moods", ["p_pair": pair]),
              Store.defaults.string(forKey: "pair") == pair else { return }
        for r in rows { Daily.remember("mood", r.from_role, r.mood, ms: r.ms) }
    }
}

/// Записка дня: короткое сообщение (до 50 символов), второй видит его в приложении и на виджете.
enum DayNotes {
    static let limit = 50

    struct Row: Decodable {
        let from_role: String
        let body: String
        let ms: Int64
    }

    static func today(_ role: String?, now: Date = .now) -> String? { Daily.today("note", role, now: now) }

    static func set(_ body: String) async throws {
        let pair = try Thoughts.pairForSending()
        let ms: Int64 = try await Cloud.call("set_day_note", ["p_pair": pair, "p_role": Store.role, "p_body": body])
        Daily.remember("note", Store.role, body, ms: ms)
    }

    static func refresh() async {
        guard let pair = Store.defaults.string(forKey: "pair"),
              let rows: [Row] = try? await Cloud.call("get_day_notes", ["p_pair": pair]),
              Store.defaults.string(forKey: "pair") == pair else { return }
        for r in rows { Daily.remember("note", r.from_role, r.body, ms: r.ms) }
    }
}
