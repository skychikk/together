import CoreLocation
import Foundation

/// Статус, энергия, комплименты, встреча и расстояние. Здесь только то, что хранится на телефоне
/// (читает и виджет); отправка и загрузка — в App/FeelingsSync.swift.
enum Feelings {
    static let d = Store.defaults

    struct Status: Identifiable {
        let id: String
        let boy: String
        let girl: String
        let symbol: String
        func text(for role: String?) -> String { role == "girl" ? girl : boy }
    }

    static let statuses = [
        Status(id: "home", boy: "Дома", girl: "Дома", symbol: "house.fill"),
        Status(id: "work", boy: "На работе", girl: "На работе", symbol: "briefcase.fill"),
        Status(id: "study", boy: "Учусь", girl: "Учусь", symbol: "book.fill"),
        Status(id: "road", boy: "В дороге", girl: "В дороге", symbol: "car.fill"),
        Status(id: "sleep", boy: "Сплю", girl: "Сплю", symbol: "moon.zzz.fill"),
        Status(id: "free", boy: "Свободен", girl: "Свободна", symbol: "sparkles"),
        Status(id: "busy", boy: "Занят", girl: "Занята", symbol: "hourglass"),
        Status(id: "miss", boy: "Скучаю", girl: "Скучаю", symbol: "heart.fill"),
    ]

    static let compliments = [
        "У тебя самая красивая улыбка",
        "С тобой даже понедельник хороший",
        "Ты мой самый любимый человек",
        "Обожаю, как ты смеёшься",
        "Мне так повезло с тобой",
        "Ты делаешь мой день лучше",
        "Хочу обнять тебя прямо сейчас",
        "Ты самый уютный человек на свете",
    ]

    // MARK: статус и энергия

    static func status(_ who: String) -> Status? {
        statuses.first { $0.id == d.string(forKey: "feel.status.\(who)") }
    }

    /// Энергия 1…5, если её выставили сегодня.
    static func energy(_ who: String, now: Date = .now) -> Int? {
        guard let at = d.object(forKey: "feel.energyAt.\(who)") as? Date,
              Calendar.current.isDate(at, inSameDayAs: now) else { return nil }
        let value = d.integer(forKey: "feel.energy.\(who)")
        return (1...5).contains(value) ? value : nil
    }

    // MARK: встреча

    static var meeting: Date? {
        let t = d.double(forKey: "meeting.date")
        return t > 0 ? Date(timeIntervalSince1970: t) : nil
    }

    /// «2 д 5 ч», «3 ч 10 мин», «сейчас!» или nil, если встреча не назначена или прошла больше суток назад.
    static func meetingText(now: Date = .now) -> String? {
        guard let m = meeting else { return nil }
        let s = Int(m.timeIntervalSince(now))
        if s <= 0 { return s > -86_400 ? "вы вместе!" : nil }
        let days = s / 86_400, hours = s % 86_400 / 3600, minutes = s % 3600 / 60
        if days > 0 { return "\(days) д \(hours) ч" }
        if hours > 0 { return "\(hours) ч \(minutes) мин" }
        return "\(max(minutes, 1)) мин"
    }

    // MARK: где мы

    static var sharingLocation: Bool { d.bool(forKey: "near.enabled") }

    static func place(_ who: String) -> CLLocation? {
        guard let text = d.string(forKey: "near.coords.\(who)") else { return nil }
        let parts = text.split(separator: ",").compactMap { Double($0) }
        guard parts.count == 2 else { return nil }
        return CLLocation(latitude: parts[0], longitude: parts[1])
    }

    /// Расстояние между вами, если оба включили «Где мы».
    static var distanceText: String? {
        guard sharingLocation, let a = place("mine"), let b = place("partner") else { return nil }
        let km = a.distance(from: b) / 1000
        return km < 1 ? "рядом" : km < 10 ? String(format: "%.1f км", km) : "\(Int(km.rounded())) км"
    }

    static var partnerCity: String? { d.string(forKey: "near.city.partner").flatMap { $0.isEmpty ? nil : $0 } }
    static var partnerWeather: String? { d.string(forKey: "near.weather.partner") }

    /// Время у партнёра, если он в другом часовом поясе.
    static func partnerTime(now: Date = .now) -> String? {
        guard let id = d.string(forKey: "near.tz.partner"), let tz = TimeZone(identifier: id),
              tz.secondsFromGMT(for: now) != TimeZone.current.secondsFromGMT(for: now) else { return nil }
        let f = DateFormatter()
        f.timeZone = tz
        f.dateFormat = "HH:mm"
        return f.string(from: now)
    }

    /// Погода по коду Open-Meteo.
    static func weatherEmoji(_ code: Int) -> String {
        switch code {
        case 0: return "☀️"
        case 1...3: return "⛅️"
        case 45, 48: return "🌫"
        case 51...67, 80...82: return "🌧"
        case 71...77, 85, 86: return "❄️"
        case 95...99: return "⛈"
        default: return "🌤"
        }
    }
}
