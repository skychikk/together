import Foundation
import UserNotifications

struct ImportantDate: Codable, Identifiable {
    let id: String
    let title: String
    /// "yyyy-MM-dd"
    let day: String
    var date: Date? { Store.fmt.date(from: day) }
}

/// Важные даты пары: общие для обоих, хранятся на сервере, копия — в общих настройках (для виджета).
enum ImportantDates {
    static let presets = ["Знакомство", "Первое свидание", "Первый поцелуй", "Её день рождения", "Его день рождения"]

    static var all: [ImportantDate] {
        guard let data = Store.defaults.data(forKey: "importantDates") else { return [] }
        return (try? JSONDecoder().decode([ImportantDate].self, from: data)) ?? []
    }

    private static func pair() throws -> String {
        guard let pair = Store.defaults.string(forKey: "pair") else {
            throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
        }
        return pair
    }

    static func add(title: String, day: Date) async throws {
        let code = try pair()
        let _: Int = try await Cloud.call("save_date", [
            "p_pair": code, "p_id": UUID().uuidString, "p_title": title, "p_day": Store.key(day),
        ])
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
        await refresh()
    }

    static func delete(_ d: ImportantDate) async throws {
        let code = try pair()
        let _: Int = try await Cloud.call("delete_date", ["p_pair": code, "p_id": d.id])
        await refresh()
    }

    /// Скачивает список и заново ставит напоминания. Без интернета остаётся прошлый список.
    static func refresh() async {
        guard let pair = Store.defaults.string(forKey: "pair"),
              let list: [ImportantDate] = try? await Cloud.call("list_dates", ["p_pair": pair]),
              Store.defaults.string(forKey: "pair") == pair else { return }
        Store.defaults.set(try? JSONEncoder().encode(list), forKey: "importantDates")
        scheduleReminders(list)
    }

    /// «через 12 дней · 2 года», «Сегодня! 1 год 🎉»
    static func label(_ d: ImportantDate, now: Date = .now) -> String {
        guard let date = d.date else { return "" }
        let a = Together.nextAnniversary(of: date, now: now)
        let years = a.years > 0 ? "\(a.years) \(Together.word(a.years, "год", "года", "лет"))" : ""
        if a.daysLeft == 0 { return "Сегодня! \(years) 🎉" }
        let days = "через \(a.daysLeft) \(Together.word(a.daysLeft, "день", "дня", "дней"))"
        return years.isEmpty ? days : "\(days) · \(years)"
    }

    /// Ближайшая важная дата — для виджета.
    static func nearest(now: Date = .now) -> (title: String, daysLeft: Int)? {
        all.compactMap { d in d.date.map { (d.title, Together.nextAnniversary(of: $0, now: now).daysLeft) } }
            .min { $0.1 < $1.1 }
            .map { (title: $0.0, daysLeft: $0.1) }
    }

    /// Каждый год: накануне и в сам день в 10:00.
    /// shortcut: стирает все ожидающие уведомления — других в приложении нет; iOS хранит максимум 64, т.е. ~32 даты.
    private static func scheduleReminders(_ list: [ImportantDate]) {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let cal = Calendar.current
        for d in list {
            guard let date = d.date, let before = cal.date(byAdding: .day, value: -1, to: date) else { continue }
            for (when, title, suffix) in [(date, "Сегодня важный день ❤️", "day"), (before, "Завтра важный день ❤️", "before")] {
                var comps = cal.dateComponents([.month, .day], from: when)
                comps.hour = 10
                let content = UNMutableNotificationContent()
                content.title = title
                content.body = d.title
                content.sound = .default
                let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
                center.add(UNNotificationRequest(identifier: "\(d.id)-\(suffix)", content: content, trigger: trigger))
            }
        }
    }
}
