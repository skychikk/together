import Foundation

// Проверка математики счётчика. Запускается в облаке перед сборкой.
var cal = Calendar(identifier: .gregorian)
cal.timeZone = TimeZone(identifier: "UTC")!
func d(_ y: Int, _ m: Int, _ day: Int) -> Date { cal.date(from: DateComponents(year: y, month: m, day: day))! }

assert(Together.word(1, "год", "года", "лет") == "год")
assert(Together.word(11, "год", "года", "лет") == "лет")
assert(Together.word(22, "год", "года", "лет") == "года")
assert(Together.word(105, "год", "года", "лет") == "лет")

let p = Together.parts(from: d(2024, 1, 15), to: d(2025, 3, 20), cal: cal)
assert(p.years == 1 && p.months == 2 && p.days == 5 && p.total == 430, "\(p)")
assert(Together.longText(from: d(2024, 1, 15), to: d(2025, 3, 20), cal: cal) == "1 год 2 месяца 5 дней")
assert(Together.longText(from: d(2025, 3, 20), to: d(2025, 3, 20), cal: cal) == "Сегодня ваш первый день ❤️")

let m = Together.nextMilestone(from: d(2024, 1, 15), now: d(2025, 3, 20), cal: cal)
assert(m.title == "500 дней вместе" && m.daysLeft == 70, "\(m)")
let m2 = Together.nextMilestone(from: d(2024, 1, 15), now: d(2025, 12, 20), cal: cal)
assert(m2.title == "2 года вместе" && m2.daysLeft == 26, "\(m2)")

let a1 = Together.nextAnniversary(of: d(2024, 2, 14), now: d(2025, 3, 20), cal: cal)
assert(a1.daysLeft == 331 && a1.years == 2, "\(a1)")
let a2 = Together.nextAnniversary(of: d(2024, 2, 14), now: d(2025, 2, 14), cal: cal)
assert(a2.daysLeft == 0 && a2.years == 1, "\(a2)")
let a3 = Together.nextAnniversary(of: d(2026, 1, 1), now: d(2025, 12, 20), cal: cal)
assert(a3.daysLeft == 12 && a3.years == 0, "\(a3)")

assert(Together.todayMilestone(from: d(2024, 1, 15), now: d(2024, 4, 24), cal: cal) == "100 дней вместе")
assert(Together.todayMilestone(from: d(2024, 1, 15), now: d(2025, 1, 15), cal: cal) == "1 год вместе")
assert(Together.todayMilestone(from: d(2024, 1, 15), now: d(2024, 3, 15), cal: cal) == "2 месяца вместе")
assert(Together.todayMilestone(from: d(2024, 1, 15), now: d(2024, 3, 16), cal: cal) == nil)
assert(Together.todayMilestone(from: d(2024, 1, 15), now: d(2024, 1, 15), cal: cal) == nil)

print("Counter math OK")
