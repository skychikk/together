import SwiftUI

/// 18+ из v19: «Кубики страсти» (`play_dice`), «Карта желаний» (ответы `zone.<n>`), «Задание на вечер» (`task.<день>`).
enum AdultPlay {
    /// Действие → места, где оно имеет смысл. Ключи — порядок кубика.
    static let pairs: KeyValuePairs<String, [String]> = [
        "Поцелуй": ["Шея", "Ухо", "Губы", "Грудь", "Соски", "Живот", "Внутренняя сторона бедра", "Ягодицы", "Спина", "Поясница", "Ключицы", "Плечи", "Пальцы", "Место на выбор 😏"],
        "Укуси": ["Шея", "Ухо", "Губы", "Плечи", "Ключицы", "Соски", "Ягодицы", "Внутренняя сторона бедра"],
        "Оближи": ["Шея", "Ухо", "Губы", "Грудь", "Соски", "Живот", "Ключицы", "Пальцы", "Внутренняя сторона бедра", "Место на выбор 😏"],
        "Погладь": ["Шея", "Губы", "Грудь", "Живот", "Спина", "Поясница", "Плечи", "Ягодицы", "Внутренняя сторона бедра", "Затылок", "Место на выбор 😏"],
        "Подуй": ["Шея", "Ухо", "Живот", "Соски", "Спина", "Поясница", "Затылок", "Внутренняя сторона бедра"],
        "Сожми": ["Ягодицы", "Грудь", "Внутренняя сторона бедра", "Пальцы", "Запястья", "Плечи"],
        "Помассируй": ["Шея", "Плечи", "Спина", "Поясница", "Затылок", "Пальцы", "Ягодицы", "Внутренняя сторона бедра"],
        "Оставь засос": ["Шея", "Ключицы", "Плечи", "Грудь", "Живот", "Ягодицы", "Внутренняя сторона бедра"],
        "Проведи ногтями": ["Шея", "Затылок", "Плечи", "Спина", "Поясница", "Живот", "Внутренняя сторона бедра"],
        "Пососи": ["Губы", "Ухо", "Пальцы", "Соски", "Место на выбор 😏"],
        "Шлёпни": ["Ягодицы", "Внутренняя сторона бедра"],
        "Пощекочи языком": ["Шея", "Ухо", "Ключицы", "Живот", "Поясница", "Соски", "Внутренняя сторона бедра", "Место на выбор 😏"],
    ]
    /// Девушка бросает для парня — без этих мест (так попросил Влад).
    static let notForBoy: Set<String> = ["Грудь", "Соски", "Ягодицы", "Внутренняя сторона бедра"]

    static var actions: [String] { pairs.map(\.key) }
    static var places: [String] { Array(Set(pairs.flatMap(\.value))).sorted() }

    /// Что может выпасть у этого телефона: девушке — без «женских» мест, парню и без роли — всё.
    static func options(role: String = Store.role) -> [(String, [String])] {
        pairs.map { action, places in (action, role == "girl" ? places.filter { !notForBoy.contains($0) } : places) }
            .filter { !$0.1.isEmpty }
    }

    static func checkDice() {
        assert(options(role: "girl").allSatisfy { $0.1.allSatisfy { !notForBoy.contains($0) } })
        assert(!options(role: "girl").contains { $0.0 == "Шлёпни" } && options(role: "boy").count == pairs.count)
    }

    static let zones = [
        "Губы", "Шея", "Уши", "Грудь", "Соски", "Живот", "Спина", "Поясница",
        "Ягодицы", "Внутренняя сторона бёдер", "Ступни", "Пальцы рук", "Волосы (потянуть)",
        "Затылок", "Колени", "Интимные места",
    ]
    static let marks = [("love", "Обожаю 😍"), ("try", "Хочу попробовать 🔥"), ("ok", "Можно 🙂"), ("no", "Не трогать 🚫")]

    static let tasks = [
        "Весь вечер шептать друг другу на ухо комплименты телу",
        "Принять душ вместе и намылить друг друга",
        "Сделать друг другу массаж с маслом — по 15 минут каждому",
        "Раздеть друг друга медленно, только зубами и губами",
        "Отправить партнёру самое смелое сообщение за день",
        "Весь ужин держать руку на бедре партнёра",
        "Целоваться 5 минут без рук",
        "Надеть то, что партнёр выберет на вечер",
        "Рассказать свою самую горячую фантазию",
        "Завязать партнёру глаза и удивить прикосновениями",
        "Лечь в постель без одежды и просто обниматься 10 минут",
        "Поцеловать каждую родинку на теле партнёра",
        "Станцевать друг для друга медленный танец",
        "Уложить партнёра и делать всё, что он(а) попросит, 15 минут",
        "Сделать фото, которое увидит только партнёр",
        "Покормить друг друга чем-то сладким с рук",
        "Провести вечер при свечах в одном белье",
        "Нарисовать пальцем на спине слово — партнёр угадывает",
        "Шёпотом описать, что сделаешь ночью, и сделать это",
        "Поменяться ролями: сегодня ведёт тот, кто обычно ведомый",
        "Целовать партнёра от шеи вниз, пока он(а) не скажет «стоп»",
        "Принять ванну вдвоём с пеной",
        "Не касаться друг друга руками весь вечер — только губами",
        "Устроить «запрет»: никакого секса до полуночи, только дразнить",
        "Выбрать новую позу и попробовать её",
        "Сделать массаж ступней и закончить поцелуями",
        "Каждый час отправлять партнёру одно грязное словечко",
        "Раздеваться по одной вещи за каждый поцелуй",
        "Включить любимую музыку и раздеться под неё",
        "Сказать три вещи, которые больше всего заводят в партнёре",
        "Связать руки партнёру шарфом на 10 минут",
        "Поиграть в «горячо-холодно»: найти самое чувствительное место",
        "Заняться любовью при включённом свете и не отводить глаз",
        "Утром разбудить партнёра поцелуями",
        "Лёд и тёплое дыхание: провести кубиком льда по телу",
        "Выполнить одно желание партнёра без вопросов",
        "Написать на теле партнёра губной помадой или пальцем, чего хочешь",
        "Целоваться в неожиданном месте дома",
        "Провести вечер в постели с завтраком на ужин",
        "Медленно раздеть партнёра, не говоря ни слова",
    ]

    static var todayTask: (key: String, text: String) {
        let day = Store.key(.now)
        let n = Int(Date.now.timeIntervalSince1970 / 86_400) % tasks.count
        return ("task.\(day)", tasks[n])
    }

    static func rolls() async -> [PairSpace.Item] {
        guard let pair = Store.defaults.string(forKey: "pair"),
              let rows = try? await PairSpace.list("play", pair: pair) else { return [] }
        let cut = Games.cutoff("dice", rows)
        return rows.filter { $0.kind == "play_dice" && $0.created_ms > cut }.sorted { $0.created_ms > $1.created_ms }
    }

    static func roll() async throws -> String {
        guard let pair = Store.defaults.string(forKey: "pair") else {
            throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
        }
        let (action, places) = options().randomElement()!
        let text = "\(action) · \(places.randomElement()!)"
        try await PairSpace.send("play_dice", title: text, pair: pair)
        return text
    }
}

// MARK: - Кубики страсти

struct DiceGame: View {
    @EnvironmentObject var store: Store
    @State private var rows: [PairSpace.Item] = []
    @State private var rolling = false
    @State private var face = ("🎲", "🎲")
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "Кубики страсти", subtitle: "Действие + место. Делай, что выпало 😏", icon: "dice.fill")
                    VStack(spacing: 14) {
                        HStack(spacing: 12) {
                            die(face.0)
                            die(face.1)
                        }
                        Button { roll() } label: { Label("Бросить кубики", systemImage: "dice.fill").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                            .disabled(rolling)
                        Text("Выпавшее увидите вы оба. Делай, что выпало 😏")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                    if rows.isEmpty {
                        EmptyState(icon: "dice", text: "Бросков пока нет. Брось первым(ой)!")
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Последние броски").font(.headline)
                            ForEach(rows.prefix(15)) { row in
                                HStack(alignment: .top) {
                                    Text(verbatim: row.mine ? "Ты:" : (row.name.isEmpty ? "Партнёр:" : row.name + ":"))
                                        .font(.subheadline.weight(.bold)).foregroundStyle(Color.love)
                                    Text(verbatim: row.title).font(.subheadline)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    }
                    ResetButton(section: "dice", label: "Очистить историю") { Task { rows = await AdultPlay.rolls() } }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Кубики страсти 🎲")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.pair) {
            AdultPlay.checkDice()
            while !Task.isCancelled {
                rows = await AdultPlay.rolls()
                do { try await Task.sleep(for: .seconds(6)) } catch { break }
            }
        }
        .modifier(Sender(error: $error))
    }

    private func die(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.headline).multilineTextAlignment(.center).minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, minHeight: 90)
            .padding(8)
            .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .foregroundStyle(.white)
            .rotationEffect(.degrees(rolling ? 8 : 0))
    }

    private func roll() {
        rolling = true
        Task {
            // Короткая «прокрутка» граней перед результатом.
            for _ in 0..<8 {
                face = (AdultPlay.actions.randomElement()!, AdultPlay.places.randomElement()!)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                try? await Task.sleep(for: .milliseconds(90))
            }
            do {
                let text = try await AdultPlay.roll()
                let parts = text.components(separatedBy: " · ")
                face = (parts.first ?? text, parts.last ?? "")
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                rows = await AdultPlay.rolls()
            } catch { self.error = error.localizedDescription }
            withAnimation(.spring) { rolling = false }
        }
    }
}

// MARK: - Карта желаний

struct WishMapGame: View {
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Карта желаний 🗺️", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Карта желаний", subtitle: "Где тебе приятнее всего", icon: "map.fill",
                           done: AdultPlay.zones.indices.filter { Games.mine[Games.key("zone", $0)] != nil }.count, total: AdultPlay.zones.count)
                let both = AdultPlay.zones.indices.filter {
                    let m = Games.mine[Games.key("zone", $0)], p = Games.partner[Games.key("zone", $0)]
                    return (m == "love" || m == "try") && (p == "love" || p == "try")
                }
                if !both.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Совпало у вас обоих 💞").font(.headline)
                        ForEach(both, id: \.self) { Text("• " + AdultPlay.zones[$0]).font(.subheadline) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
                Text("Отметь, как тебе нравятся прикосновения к каждому месту. Партнёр увидит твои отметки.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                ForEach(AdultPlay.zones.indices, id: \.self) { n in zone(n) }
                ResetButton(section: "zone", label: "Сбросить все отметки") { version += 1 }
            }
        }
        .modifier(Sender(error: $error))
    }

    private func zone(_ n: Int) -> some View {
        let key = Games.key("zone", n)
        let mine = Games.mine[key]
        let partner = Games.partner[key].flatMap { p in AdultPlay.marks.first { $0.0 == p }?.1 }
        return VStack(alignment: .leading, spacing: 8) {
            Text(AdultPlay.zones[n]).font(.headline)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(AdultPlay.marks, id: \.0) { mark in
                    Button { pick(key, mark.0) } label: {
                        Text(verbatim: mark.1).font(.footnote.weight(.bold)).frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(CuteButtonStyle(filled: mine == mark.0))
                }
            }
            Text(verbatim: "\(Thoughts.pronoun): \(partner ?? "ещё не отметил(а)")")
                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func pick(_ key: String, _ value: String) {
        Task {
            do { try await Games.answer("zone", key: key, value: value); version += 1 }
            catch { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Задание на вечер

struct EveningTaskGame: View {
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Задание на вечер 🔥", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Задание на вечер", subtitle: "Одно на двоих, каждый день новое", icon: "moon.haze.fill")
                let task = AdultPlay.todayTask
                let mine = Games.mine[task.key] == "done"
                let partner = Games.partner[task.key] == "done"
                VStack(spacing: 14) {
                    Text("ЗАДАНИЕ НА СЕГОДНЯ").font(.caption.weight(.heavy)).opacity(0.85)
                    Text(task.text).font(.title3.bold()).multilineTextAlignment(.center)
                    Text("Завтра будет новое. У вас обоих одно и то же задание.")
                        .font(.footnote).opacity(0.85).multilineTextAlignment(.center)
                }
                .foregroundStyle(.white)
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                VStack(spacing: 10) {
                    if mine {
                        verdict(true, yes: "Ты выполнил(а) ✅", no: "")
                    } else {
                        Button {
                            Task {
                                do { try await Games.answer("task", key: task.key, value: "done"); version += 1 }
                                catch { self.error = error.localizedDescription }
                            }
                        } label: { Text("Выполнено ✅").wideButton() }
                        .buttonStyle(CuteButtonStyle(filled: true))
                    }
                    Text(verbatim: partner ? "\(Thoughts.pronoun) тоже отметил(а) 🔥" : "\(Thoughts.pronoun) ещё не отметил(а)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .card()
            }
        }
        .modifier(Sender(error: $error))
    }
}
