import Foundation

/// Чистая математика счётчика: без UIKit, чтобы проверять её в облаке (Tests/main.swift).
enum Together {
    static func parts(from start: Date, to now: Date = .now, cal: Calendar = .current) -> (years: Int, months: Int, days: Int, total: Int) {
        let s = cal.startOfDay(for: start), n = cal.startOfDay(for: now)
        let c = cal.dateComponents([.year, .month, .day], from: s, to: n)
        let total = cal.dateComponents([.day], from: s, to: n).day ?? 0
        return (c.year ?? 0, c.month ?? 0, c.day ?? 0, total)
    }

    /// Русские окончания: 1 год, 2 года, 5 лет.
    static func word(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
        let n10 = n % 10, n100 = n % 100
        if n10 == 1 && n100 != 11 { return one }
        if (2...4).contains(n10) && !(12...14).contains(n100) { return few }
        return many
    }

    /// «1 год 2 месяца 5 дней»
    static func longText(from start: Date, to now: Date = .now, cal: Calendar = .current) -> String {
        let p = parts(from: start, to: now, cal: cal)
        var out: [String] = []
        if p.years > 0 { out.append("\(p.years) \(word(p.years, "год", "года", "лет"))") }
        if p.months > 0 { out.append("\(p.months) \(word(p.months, "месяц", "месяца", "месяцев"))") }
        if p.days > 0 { out.append("\(p.days) \(word(p.days, "день", "дня", "дней"))") }
        return out.isEmpty ? "Сегодня ваш первый день ❤️" : out.joined(separator: " ")
    }

    /// Ближайшее событие: круглые 100 дней или годовщина — что раньше.
    static func nextMilestone(from start: Date, now: Date = .now, cal: Calendar = .current) -> (title: String, daysLeft: Int) {
        let s = cal.startOfDay(for: start), n = cal.startOfDay(for: now)
        let p = parts(from: s, to: n, cal: cal)
        let hundred = (p.total / 100 + 1) * 100
        let toHundred = hundred - p.total
        let ann = cal.date(byAdding: .year, value: p.years + 1, to: s)!
        let toAnn = cal.dateComponents([.day], from: n, to: ann).day ?? 0
        let y = p.years + 1
        return toAnn <= toHundred
            ? ("\(y) \(word(y, "год", "года", "лет")) вместе", toAnn)
            : ("\(hundred) дней вместе", toHundred)
    }

    /// Круглая дата сегодня: каждые 100 дней, годовщина, первые 11 месяцев. Иначе nil.
    static func todayMilestone(from start: Date, now: Date = .now, cal: Calendar = .current) -> String? {
        let p = parts(from: start, to: now, cal: cal)
        guard p.total > 0 else { return nil }
        if p.months == 0 && p.days == 0 && p.years > 0 { return "\(p.years) \(word(p.years, "год", "года", "лет")) вместе" }
        if p.total % 100 == 0 { return "\(p.total) дней вместе" }
        if p.years == 0 && p.days == 0 && p.months > 0 { return "\(p.months) \(word(p.months, "месяц", "месяца", "месяцев")) вместе" }
        return nil
    }

    /// Ближайшая годовщина важной даты: сколько дней до неё (сегодня — 0) и сколько лет исполнится.
    /// Если дата ещё впереди — дни до неё самой и 0 лет.
    static func nextAnniversary(of day: Date, now: Date = .now, cal: Calendar = .current) -> (daysLeft: Int, years: Int) {
        let d = cal.startOfDay(for: day), n = cal.startOfDay(for: now)
        var years = max(0, cal.dateComponents([.year], from: d, to: n).year ?? 0)
        var next = cal.date(byAdding: .year, value: years, to: d)!
        if next < n {
            years += 1
            next = cal.date(byAdding: .year, value: years, to: d)!
        }
        return (cal.dateComponents([.day], from: n, to: next).day ?? 0, years)
    }
}
