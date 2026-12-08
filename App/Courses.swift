import SwiftUI

/// v35, раздел «Наше»: курсы на несколько дней и соревнование привычек.
/// Курс — ответы Games `course<id>.<n>` = done, старт = круг `course<id>` (как челлендж).
/// Привычки — ответы Games `habit.<id>.<yyyy-MM-dd>` = сколько за день (одна запись на телефон и день).
enum Courses {
    struct Course {
        let id: String
        let title: String
        let icon: String
        let about: String
        let days: [String]
        var section: String { "course" + id }
    }

    static let list = [
        Course(id: "thanks", title: "Неделя благодарности", icon: "hands.and.sparkles.fill", about: "7 дней замечать хорошее друг в друге", days: [
            "Напишите друг другу 3 вещи, за которые благодарны сегодня.",
            "Скажите спасибо за то, что партнёр делает каждый день и это кажется обычным.",
            "Вспомните трудный момент, когда партнёр вас поддержал, и поблагодарите.",
            "Поблагодарите партнёра за черту характера, а не за поступок.",
            "Оставьте записку «спасибо» там, где партнёр её найдёт.",
            "Поблагодарите вслух при других людях — друзьях или родных.",
            "Вечером: расскажите, за что из этой недели вы благодарны больше всего.",
        ]),
        Course(id: "compliments", title: "7 дней комплиментов", icon: "heart.text.square.fill", about: "Каждый день — новый вид комплимента", days: [
            "Комплимент внешности — конкретный, не «ты красивый(ая)».",
            "Комплимент уму: что партнёр придумал или решил здорово.",
            "Комплимент характеру: за что ты уважаешь партнёра.",
            "Комплимент голосовым сообщением.",
            "Комплимент тому, как партнёр заботится о других.",
            "Комплимент из прошлого: что тебе понравилось в первые дни.",
            "Напиши 7 комплиментов подряд в одном сообщении.",
        ]),
        Course(id: "knowme", title: "Узнай меня лучше", icon: "person.2.wave.2.fill", about: "5 вечеров разговоров", days: [
            "Расскажите друг другу о самом счастливом дне детства.",
            "Назовите 3 вещи, которых вы боитесь, и одну, которую уже победили.",
            "Расскажите о человеке, который сильно повлиял на вас.",
            "Опишите идеальный обычный день — от утра до ночи.",
            "Расскажите о мечте, о которой ещё никому не говорили.",
        ]),
        Course(id: "nophone", title: "Вечера без телефонов", icon: "iphone.slash", about: "5 вечеров только друг для друга", days: [
            "Час без телефонов: просто поговорите за чаем.",
            "Приготовьте ужин вместе, телефоны — в другой комнате.",
            "Сыграйте в настольную игру или карты.",
            "Прогуляйтесь вечером без телефонов (один можно взять на всякий случай).",
            "Лягте пораньше и поболтайте в темноте перед сном.",
        ]),
        Course(id: "care", title: "Неделя заботы", icon: "cross.case.fill", about: "7 маленьких дел для партнёра", days: [
            "Сделайте за партнёра одно его домашнее дело.",
            "Приготовьте партнёру любимый напиток без просьбы.",
            "Спросите: «Чем я могу тебе помочь на этой неделе?» — и помогите.",
            "Сделайте партнёру массаж плеч или рук 10 минут.",
            "Принесите партнёру маленькое угощение.",
            "Освободите партнёру час свободного времени.",
            "Устройте партнёру уютный вечер: плед, фильм, вкусное.",
        ]),
    ]

    /// Какой сегодня день курса (0…), если он начат.
    static func today(_ course: Course) -> Int? {
        let start = Games.round(course.section)
        guard start > 0 else { return nil }
        let cal = Calendar.current
        let days = cal.dateComponents([.day], from: cal.startOfDay(for: Date(timeIntervalSince1970: Double(start) / 1000)),
                                      to: cal.startOfDay(for: .now)).day ?? 0
        return min(max(days, 0), course.days.count - 1)
    }

    static func done(_ course: Course, partner: Bool = false) -> Int {
        course.days.indices.filter { (partner ? Games.partner : Games.mine)[Games.key(course.section, $0)] != nil }.count
    }
}

enum Habits {
    struct Habit {
        let id: String
        let emoji: String
        let title: String
        let unit: String
    }

    static let list = [
        Habit(id: "water", emoji: "💧", title: "Вода", unit: "стаканов"),
        Habit(id: "steps", emoji: "👟", title: "Шаги", unit: "тысяч шагов"),
        Habit(id: "sport", emoji: "🏋️", title: "Спорт", unit: "тренировок"),
        Habit(id: "read", emoji: "📚", title: "Чтение", unit: "по 10 страниц"),
        Habit(id: "sleep", emoji: "😴", title: "Лечь до полуночи", unit: "раз"),
        Habit(id: "nophone", emoji: "📵", title: "Вечер без телефона", unit: "раз"),
        Habit(id: "fruit", emoji: "🍎", title: "Фрукты и овощи", unit: "порций"),
    ]

    static func key(_ habit: String, _ day: String) -> String { "habit.\(habit).\(day)" }

    /// Дни недели с понедельника: 0 — эта неделя, 1 — прошлая.
    static func week(_ ago: Int) -> [String] {
        var cal = Calendar(identifier: .gregorian)
        cal.firstWeekday = 2
        guard let start = cal.dateInterval(of: .weekOfYear, for: .now)?.start,
              let monday = cal.date(byAdding: .day, value: -7 * ago, to: start) else { return [] }
        return (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: monday) }.map(Store.key)
    }

    static func total(_ habit: String, _ days: [String], partner: Bool) -> Int {
        days.reduce(0) { $0 + (Int((partner ? Games.partner : Games.mine)[key(habit, $1)] ?? "") ?? 0) }
    }

    /// Победы за неделю: (мои, партнёра) — по привычкам, где кто-то впереди.
    static func wins(_ days: [String]) -> (mine: Int, partner: Int) {
        list.reduce((0, 0)) { acc, h in
            let m = total(h.id, days, partner: false), p = total(h.id, days, partner: true)
            return (acc.0 + (m > p ? 1 : 0), acc.1 + (p > m ? 1 : 0))
        }
    }

    static func check() {
        let w = week(0), last = week(1)
        assert(w.count == 7 && last.count == 7 && Set(w + last).count == 14 && w.contains(Store.key(.now)))
        assert(last[6] < w[0])
    }
}

// MARK: - Курсы

struct CoursesView: View {
    @State private var version = 0

    var body: some View {
        GameScreen(title: "Курсы для двоих", version: $version) {
            let _ = version
            GameHeader(title: "Курсы для двоих", subtitle: "Короткие программы: одно задание в день, галочку ставите оба", icon: "graduationcap.fill")
            ForEach(Courses.list, id: \.id) { course in
                NavigationLink { CourseView(course: course) } label: {
                    HStack(spacing: 14) {
                        Image(systemName: course.icon).font(.title3.weight(.semibold)).foregroundStyle(Color.onLove)
                            .frame(width: 44, height: 44)
                            .background(Theme.current.gradient, in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: course.title).font(.headline)
                            Text(verbatim: status(course)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 52)
                }
                .buttonStyle(CuteButtonStyle())
            }
        }
    }

    private func status(_ course: Courses.Course) -> String {
        guard let today = Courses.today(course) else { return "\(course.days.count) дней · \(course.about)" }
        let done = Courses.done(course)
        if done == course.days.count { return "Пройден ✅" }
        return "День \(today + 1) из \(course.days.count) · выполнено \(done)"
    }
}

struct CourseView: View {
    let course: Courses.Course
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: course.title, version: $version) {
            let _ = version
            let count = course.days.count
            GameHeader(title: course.title, subtitle: course.about, icon: course.icon,
                       done: Courses.today(course) == nil ? 0 : Courses.done(course), total: count)
            if let today = Courses.today(course) {
                let key = Games.key(course.section, today)
                VStack(spacing: 12) {
                    Text("ДЕНЬ \(today + 1) ИЗ \(count)").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                    Text(verbatim: course.days[today]).font(.title3.bold()).multilineTextAlignment(.center)
                    if Games.mine[key] == nil {
                        Button { mark(key) } label: { Text("Выполнено ✅").wideButton() }.buttonStyle(CuteButtonStyle(filled: true))
                    } else {
                        verdict(true, yes: "Ты отметил(а) ✅", no: "")
                    }
                    Text(verbatim: Games.partner[key] == nil ? "\(Thoughts.pronoun) ещё не отметил(а)" : "\(Thoughts.pronoun) тоже выполнил(а) 💞")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .card()
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(course.days.indices, id: \.self) { n in
                        let k = Games.key(course.section, n)
                        let marks = (Games.mine[k] != nil ? 1 : 0) + (Games.partner[k] != nil ? 1 : 0)
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(n + 1)").font(.subheadline.weight(.bold))
                                .frame(width: 32, height: 32)
                                .foregroundStyle(marks == 2 ? Color.onLove : Color.primary)
                                .background(marks == 2 ? AnyShapeStyle(Theme.current.gradient)
                                            : AnyShapeStyle(marks == 1 ? Color.love.opacity(0.3) : Color.cardFill), in: Circle())
                                .overlay { if n == today { Circle().stroke(Color.love, lineWidth: 2) } }
                            Text(verbatim: n <= today ? course.days[n] : "Откроется в день \(n + 1)")
                                .font(.subheadline).foregroundStyle(n <= today ? Color.primary : Color.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel("День \(n + 1): \(marks == 2 ? "оба выполнили" : marks == 1 ? "выполнил один" : "не выполнен")")
                    }
                }
                .card()
                Text("Розовое — выполнил один, яркое — вы оба.").font(.caption).foregroundStyle(.secondary)
                ResetButton(section: course.section, label: "Начать курс заново") { version += 1 }
            } else {
                EmptyState(icon: "flag.checkered", text: "\(count) дней — по одному заданию в день. Начните, и курс пойдёт у вас обоих.")
                Button { begin() } label: { Label("Начать курс", systemImage: "play.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
            }
        }
        .modifier(Sender(error: $error))
    }

    private func begin() {
        Task {
            do { try await Games.reset(course.section); version += 1 } catch {
                Oops.retry = { begin() }
                self.error = Oops.text(error)
            }
        }
    }

    private func mark(_ key: String) {
        Task {
            do { try await Games.answer("course", key: key, value: "done"); version += 1 } catch {
                Oops.retry = { mark(key) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Соревнование привычек

struct HabitsView: View {
    @State private var version = 0
    @State private var error: String?
    /// Нажатия, ещё не ушедшие на сервер: ключ → число за день. Отправляем пачкой через секунду после последнего нажатия.
    @State private var pending: [String: Int] = [:]
    @State private var tick = 0

    var body: some View {
        GameScreen(title: "Соревнование", version: $version) {
            let _ = version
            let week = Habits.week(0)
            let today = Store.key(.now)
            let wins = Habits.wins(week)
            GameHeader(title: "Соревнование недели", subtitle: "Кто больше за неделю — с понедельника по воскресенье", icon: "trophy.fill")
            Text(verbatim: "Ведёшь в \(wins.mine) · \(Thoughts.pronoun) ведёт в \(wins.partner)")
                .font(.subheadline.weight(.bold))
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Color.love.opacity(0.15), in: Capsule())
            lastWeek
            ForEach(Habits.list, id: \.id) { habit in
                row(habit, week: week, today: today)
            }
            Text("Нажимай «+», когда сделал(а). Ошибся — «−».").font(.caption).foregroundStyle(.secondary)
        }
        .modifier(Sender(error: $error))
        .task(id: tick) {
            guard !pending.isEmpty else { return }
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
            await flush()
        }
        .onDisappear { Task { await flush() } }
    }

    @ViewBuilder private var lastWeek: some View {
        let days = Habits.week(1)
        let wins = Habits.wins(days)
        if wins.mine + wins.partner > 0 {
            VStack(spacing: 6) {
                Text("🏆").font(.system(size: 36))
                Text(wins.mine == wins.partner ? "Прошлая неделя — ничья!"
                     : "Прошлую неделю выиграл(а): \(wins.mine > wins.partner ? "ты" : Thoughts.pronoun)")
                    .font(.headline).multilineTextAlignment(.center)
                Text(verbatim: "Счёт по привычкам: \(wins.mine) — \(wins.partner)").font(.subheadline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .card()
        }
    }

    private func count(_ key: String) -> Int { pending[key] ?? Int(Games.mine[key] ?? "") ?? 0 }

    private func row(_ habit: Habits.Habit, week: [String], today: String) -> some View {
        let key = Habits.key(habit.id, today)
        let mine = week.reduce(0) { $0 + count(Habits.key(habit.id, $1)) }
        let theirs = Habits.total(habit.id, week, partner: true)
        let top = max(mine, theirs, 1)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(verbatim: "\(habit.emoji) \(habit.title)").font(.headline)
                Spacer()
                if mine != theirs { Text(verbatim: mine > theirs ? "👑 ты" : "👑 \(Thoughts.pronoun)").font(.caption.weight(.bold)).foregroundStyle(Color.love) }
            }
            bar("Ты", mine, top)
            bar(Thoughts.pronoun, theirs, top)
            HStack(spacing: 12) {
                Text(verbatim: "Сегодня: \(count(key)) \(habit.unit)").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Button { change(key, -1) } label: { Image(systemName: "minus.circle.fill").font(.title) }
                    .disabled(count(key) == 0)
                    .accessibilityLabel("Минус один: \(habit.title)")
                Button { change(key, 1) } label: { Image(systemName: "plus.circle.fill").font(.largeTitle) }
                    .accessibilityLabel("Плюс один: \(habit.title)")
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color.love)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func bar(_ who: String, _ value: Int, _ top: Int) -> some View {
        HStack(spacing: 8) {
            Text(verbatim: who).font(.caption.weight(.semibold)).frame(width: 70, alignment: .leading).lineLimit(1)
            GeometryReader { geo in
                Capsule().fill(Color.love.opacity(0.15))
                    .overlay(alignment: .leading) {
                        Capsule().fill(Theme.current.gradient).frame(width: geo.size.width * CGFloat(value) / CGFloat(top))
                    }
            }
            .frame(height: 10)
            Text("\(value)").font(.caption.weight(.bold).monospacedDigit()).frame(minWidth: 28, alignment: .trailing)
        }
        .animation(.snappy, value: value)
    }

    private func change(_ key: String, _ delta: Int) {
        pending[key] = max(0, count(key) + delta)
        tick += 1
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    private func flush() async {
        let batch = pending
        for (key, value) in batch {
            do {
                try await Games.answer("habit", key: key, value: String(value))
                if pending[key] == value { pending[key] = nil }
            } catch {
                Oops.retry = { tick += 1 }
                self.error = Oops.text(error)
                return
            }
        }
        version += 1
    }
}
