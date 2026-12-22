import SwiftUI

/// v34, «Комната 18+»:
/// флирт-кнопки (`feel_flirt` title = фраза, баннер у партнёра); колесо фортуны (`play_wheel` title = сектор, свои сектора — на телефоне);
/// «Хотим попробовать» (`play_trylist` title = желание, `play_trydone` body = id желания, title = оценка 1–5);
/// «Границы» (ответы Games `limit.<n>` = yes/maybe/no, `limit.stop` = стоп-слово);
/// фанты (`play_forfeit` title = задание, body = id фанта, в ответ на который это «торг»; `play_forfeitans` body = id, title = accept/done/counter);
/// покер (только на телефоне); квест (`play_quest` title = название, body = шаги через перевод строки; `play_queststep` body = id, title = номер шага).
enum RoomMore {
    static let flirts = [
        "Хочу тебя 🔥", "Думаю о тебе… 😏", "Жду вечера 🌙", "Ты мне снился(-ась) 💭",
        "Скучаю по твоим губам 💋", "Хочу к тебе прямо сейчас", "Не могу забыть прошлую ночь", "У меня для тебя сюрприз 😉",
        "Освободи вечер — он мой", "Ты сегодня очень красивый(-ая)", "Приходи скорее, я жду", "Сегодня ты мой(моя) 😈",
    ]

    static let wheel: [(emoji: String, text: String)] = [
        ("💆", "Массаж 10 минут"), ("💋", "Поцелуй, куда скажу"), ("👕", "Сними одну вещь"), ("🎁", "Твоё желание"),
        ("🙈", "Повязка на глаза на 5 минут"), ("👑", "5 минут командуешь ты"), ("🧊", "Лёд и тёплые губы"), ("🚿", "Душ вдвоём"),
        ("🗣️", "Шепни свою фантазию"), ("⏭️", "Пропуск хода"), ("💃", "Танец для партнёра"), ("🎲", "Крути ещё раз"),
    ]
    static let customWheelKey = "room.wheel.custom"

    static let limits = [
        "Поцелуи в шею", "Укусы", "Шлепки", "Повязка на глаза", "Связанные руки",
        "Грязные слова", "Секс при свете", "Секс в душе", "Игрушки", "Ролевые игры",
        "Фото друг для друга", "Видео друг для друга", "Секс не дома (где никто не увидит)", "Ласки губами — дарить", "Ласки губами — получать",
        "Анальные ласки", "Доминировать", "Подчиняться", "Массаж с маслом", "Секс по утрам",
        "Лёд и воск", "Незаметные ласки при людях", "Стриптиз", "Секстинг", "Смотреть эротику вместе",
    ]

    static let forfeitIdeas = [
        "Сделай мне массаж спины 10 минут", "Поцелуй меня 20 раз в разные места", "Пришли фото в белье",
        "Станцуй для меня под одну песню", "Разденься медленно, пока я смотрю", "Шепни мне свою самую смелую фантазию",
        "Весь вечер без нижнего белья", "Разбуди меня завтра поцелуями",
    ]

    static let quests: [(title: String, steps: [String])] = [
        ("Вечер-разогрев", [
            "Пришли партнёру фото улыбки и напиши, чего ждёшь от вечера.", "Приготовь любимый напиток для вас двоих.",
            "Включи медленную песню и потанцуйте.", "Сделай партнёру массаж плеч 5 минут.",
            "Сними с партнёра одну вещь — медленно.", "Финал: веди партнёра в спальню 😏",
        ]),
        ("Охота за поцелуями", [
            "Поцелуй партнёра в щёку, когда он(а) не ждёт.", "Поцелуй ладонь и запястье.", "Поцелуй шею сзади.",
            "Поцелуй ключицу.", "Долгий поцелуй — минуту без остановки.",
        ]),
        ("Ночь сюрпризов", [
            "Приглуши свет: свеча или гирлянда.", "Надень то, что партнёру нравится на тебе.", "Завяжи партнёру глаза.",
            "Угости партнёра чем-нибудь вкусным с рук.", "Шепни на ухо, что будет дальше.", "Сделай это 🔥",
        ]),
    ]

    // MARK: Покер

    struct Card: Hashable {
        let rank: Int  // 2…14, 14 — туз
        let suit: Int  // 0 ♠, 1 ♥, 2 ♦, 3 ♣
        var label: String { ["", "", "2", "3", "4", "5", "6", "7", "8", "9", "10", "В", "Д", "К", "Т"][rank] }
        var symbol: String { ["♠", "♥", "♦", "♣"][suit] }
        var red: Bool { suit == 1 || suit == 2 }
    }

    static func newDeck() -> [Card] { (0..<4).flatMap { s in (2...14).map { Card(rank: $0, suit: s) } }.shuffled() }

    /// Сила руки: [комбинация, старшие карты…] — сравнивается по порядку.
    static func score(_ hand: [Card]) -> [Int] {
        let counts = Dictionary(grouping: hand.map(\.rank), by: { $0 }).map { (rank: $0.key, n: $0.value.count) }
            .sorted { ($0.n, $0.rank) > ($1.n, $1.rank) }
        let flush = Set(hand.map(\.suit)).count == 1
        let ranks = hand.map(\.rank).sorted(by: >)
        var high: Int?
        if counts.count == 5 {
            if ranks[0] - ranks[4] == 4 { high = ranks[0] }
            if ranks == [14, 5, 4, 3, 2] { high = 5 }  // туз как единица
        }
        let order = counts.flatMap { Array(repeating: $0.rank, count: $0.n) }
        if let high { return [flush ? 8 : 4, high] }
        if counts[0].n == 4 { return [7] + order }
        if counts[0].n == 3 && counts[1].n == 2 { return [6] + order }
        if flush { return [5] + order }
        if counts[0].n == 3 { return [3] + order }
        if counts[0].n == 2 && counts[1].n == 2 { return [2] + order }
        if counts[0].n == 2 { return [1] + order }
        return [0] + order
    }

    static func name(_ score: [Int]) -> String {
        ["Старшая карта", "Пара", "Две пары", "Тройка", "Стрит", "Флеш", "Фулл-хаус", "Каре", "Стрит-флеш"][score[0]]
    }

    /// 1 — первая сильнее, -1 — вторая, 0 — ничья.
    static func compare(_ a: [Int], _ b: [Int]) -> Int {
        a == b ? 0 : (b.lexicographicallyPrecedes(a) ? 1 : -1)
    }

    static func check() {
        func h(_ s: String) -> [Card] {  // "14s 13s …": ранг + масть
            s.split(separator: " ").map { p in Card(rank: Int(p.dropLast())!, suit: ["s": 0, "h": 1, "d": 2, "c": 3][p.last!]!) }
        }
        assert(score(h("14s 5h 4d 3c 2s")) == [4, 5])
        assert(score(h("9h 10h 11h 12h 13h"))[0] == 8)
        assert(compare(score(h("2s 2h 5d 9c 13s")), score(h("14s 12h 9d 7c 3s"))) == 1)
        assert(compare(score(h("3s 3h 3d 9c 9s")), score(h("2h 6h 9h 11h 13h"))) == 1)
        assert(compare(score(h("5s 5h 9d 9c 2s")), score(h("5d 5c 9h 9s 2h"))) == 0)
        assert(compare(score(h("10s 10h 4d 4c 2s")), score(h("10d 10c 4h 4s 3h"))) == -1)
        assert(newDeck().count == 52 && Set(newDeck()).count == 52)
        assert(limits.count == 25 && wheel.count == 12 && quests.allSatisfy { (4...6).contains($0.steps.count) })
    }
}

/// «ты» или имя партнёра по записи.
private func who(_ item: PairSpace.Item) -> String { item.mine ? "Ты" : Thoughts.pronoun }

private func gradientCard<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
    VStack(spacing: 12) { content() }
        .foregroundStyle(.white)
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
}

// MARK: - Флирт-кнопки

struct FlirtGame: View {
    @EnvironmentObject var store: Store
    @State private var received: [PairSpace.Item] = []
    @State private var sent: String?
    @State private var draft = ""
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else if store.pair == nil {
                    PairInvite()
                } else {
                    GameHeader(title: "Флирт", subtitle: "Одно нажатие — и у партнёра баннер", icon: "flame.fill")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(RoomMore.flirts, id: \.self) { text in
                            Button { send(text) } label: {
                                Text(verbatim: sent == text ? "Отправлено 💗" : text)
                                    .font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
                                    .frame(maxWidth: .infinity, minHeight: 56)
                            }
                            .buttonStyle(CuteButtonStyle(filled: sent == text))
                        }
                    }
                    VStack(spacing: 10) {
                        TextField("Своими словами…", text: $draft, axis: .vertical).lineLimit(1...3).cuteInput()
                        Button { send(draft.trimmingCharacters(in: .whitespacesAndNewlines)); draft = "" } label: {
                            Label("Отправить своё", systemImage: "paperplane.fill").wideButton()
                        }
                        .buttonStyle(CuteButtonStyle(filled: true))
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .card()
                    if !received.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("От \(Thoughts.pronoun)").font(.headline)
                            ForEach(received.prefix(6)) { item in
                                HStack {
                                    Text(verbatim: item.title).font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(item.date, style: .relative).font(.caption).foregroundStyle(.secondary)
                                }
                                .frame(minHeight: 32)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Флирт")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.pair) { await load() }
        .modifier(Sender(error: $error))
    }

    private func load() async {
        guard let pair = store.pair, let list = try? await PairSpace.list("feel", pair: pair) else { return }
        received = list.filter { $0.kind == "feel_flirt" && !$0.mine }.sorted { $0.created_ms > $1.created_ms }
    }

    private func send(_ text: String) {
        guard let pair = store.pair, !text.isEmpty else { return }
        Task {
            do {
                try await PairSpace.send("feel_flirt", title: String(text.prefix(1000)), pair: pair)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                sent = text
                try? await Task.sleep(for: .seconds(2))
                if sent == text { sent = nil }
            } catch {
                Oops.retry = { send(text) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Колесо фортуны

struct WheelGame: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var angle = 0.0
    @State private var spinning = false
    @State private var result: Int?
    @State private var custom = Store.defaults.stringArray(forKey: RoomMore.customWheelKey) ?? []
    @State private var draft = ""

    private var sectors: [(emoji: String, text: String)] { RoomMore.wheel + custom.map { ("✨", $0) } }

    var body: some View {
        TurnScreen(title: "Колесо фортуны", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Колесо фортуны", subtitle: "Крути — выпавшее увидите оба", icon: "circle.dashed")
                wheel.padding(.vertical, 6)
                if let result, sectors.indices.contains(result) {
                    gradientCard {
                        Text(verbatim: sectors[result].emoji).font(.system(size: 44))
                        Text(verbatim: sectors[result].text).font(.title3.bold()).multilineTextAlignment(.center)
                    }
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
                Button { spin() } label: { Label("Крутить", systemImage: "arrow.clockwise.circle.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(spinning)
                history
                customEditor
            }
        }
        .animation(.snappy, value: result)
    }

    private var wheel: some View {
        let step = 360 / Double(sectors.count)
        let palette = Theme.current.palette
        return GeometryReader { geo in
            let r = min(geo.size.width, geo.size.height) / 2
            ZStack {
                ForEach(sectors.indices, id: \.self) { i in
                    Wedge(start: Double(i) * step, end: Double(i + 1) * step)
                        .fill(palette[i % palette.count].opacity(i % 2 == 0 ? 0.95 : 0.6))
                    Wedge(start: Double(i) * step, end: Double(i + 1) * step).stroke(.white.opacity(0.5), lineWidth: 1)
                    let mid = (Double(i) + 0.5) * step - 90
                    Text(verbatim: sectors[i].emoji).font(.system(size: sectors.count > 16 ? 16 : 22))
                        .offset(x: cos(mid * .pi / 180) * r * 0.7, y: sin(mid * .pi / 180) * r * 0.7)
                }
                Circle().fill(.white).frame(width: 22, height: 22).shadow(radius: 3)
            }
            .frame(width: r * 2, height: r * 2)
            .rotationEffect(.degrees(angle))
            .overlay(alignment: .top) {
                Image(systemName: "arrowtriangle.down.fill").font(.title).foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 3).offset(y: -14)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: 320)
        .accessibilityLabel("Колесо фортуны, \(sectors.count) секторов")
    }

    @ViewBuilder private var history: some View {
        let spins = TurnPlay.games("play_wheel", in: rows).sorted { $0.created_ms > $1.created_ms }
        if !spins.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Выпадало").font(.headline)
                ForEach(spins.prefix(6)) { item in
                    HStack {
                        Text(verbatim: "\(who(item)): \(item.title)").font(.subheadline)
                        Spacer()
                        Text(item.date, style: .relative).font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }

    private var customEditor: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Свои сектора ✨").font(.headline)
            ForEach(custom, id: \.self) { text in
                HStack {
                    Text(verbatim: text).font(.subheadline)
                    Spacer()
                    Button { save(custom.filter { $0 != text }) } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .buttonStyle(.plain)
                        .frame(minWidth: 44, minHeight: 36)
                        .accessibilityLabel("Убрать сектор")
                }
            }
            HStack {
                TextField("Например: ужин в постель", text: $draft).cuteInput()
                Button("Добавить") {
                    let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !text.isEmpty, !custom.contains(text) { save(custom + [String(text.prefix(80))]) }
                    draft = ""
                }
                .buttonStyle(CuteButtonStyle(filled: true))
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || custom.count >= 12 || spinning)
            }
            Text("Свои сектора видишь только ты — партнёр увидит, что выпало.").font(.footnote).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func save(_ list: [String]) {
        custom = list
        Store.defaults.set(list, forKey: RoomMore.customWheelKey)
        result = nil
    }

    private func spin() {
        let count = sectors.count
        let step = 360 / Double(count)
        let pick = Int.random(in: 0..<count)
        // Под стрелкой (сверху) окажется точка сектора pick: колесо повёрнуто на 360 − её угол.
        let point = (Double(pick) + Double.random(in: 0.15...0.85)) * step
        let base = angle - angle.truncatingRemainder(dividingBy: 360)
        let target = base + 360 * 5 + (360 - point)
        let duration = reduceMotion ? 0.01 : 3.2
        spinning = true
        result = nil
        withAnimation(.timingCurve(0.12, 0.8, 0.22, 1, duration: duration)) { angle = target }
        let picked = sectors[pick]
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(duration))
            spinning = false
            result = pick
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            act($rows, $error) { try await TurnPlay.send("play_wheel", title: "\(picked.emoji) \(picked.text)") }
        }
    }

    private struct Wedge: Shape {
        let start: Double
        let end: Double
        func path(in rect: CGRect) -> Path {
            let c = CGPoint(x: rect.midX, y: rect.midY)
            var p = Path()
            p.move(to: c)
            p.addArc(center: c, radius: min(rect.width, rect.height) / 2,
                     startAngle: .degrees(start - 90), endAngle: .degrees(end - 90), clockwise: false)
            p.closeSubpath()
            return p
        }
    }
}

// MARK: - Хотим попробовать

struct TryListGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var draft = ""
    @State private var rating: PairSpace.Item?
    @State private var removing: PairSpace.Item?

    var body: some View {
        TurnScreen(title: "Хотим попробовать", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Хотим попробовать", subtitle: "Общий список желаний. Было — отметьте и оцените", icon: "list.star")
                VStack(spacing: 10) {
                    HStack {
                        TextField("Что хотите попробовать?", text: $draft).cuteInput()
                        Menu {
                            ForEach(NightGames.wishes, id: \.self) { w in Button(w) { draft = w } }
                        } label: {
                            Image(systemName: "lightbulb.fill").font(.title3).frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Идеи")
                    }
                    Button { add() } label: { Label("Добавить в список", systemImage: "plus").wideButton() }
                        .buttonStyle(CuteButtonStyle(filled: true))
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .card()
                let items = TurnPlay.games("play_trylist", in: rows).sorted { $0.created_ms > $1.created_ms }
                let marks = rows.filter { $0.kind == "play_trydone" }
                let done = items.filter { i in marks.contains { $0.body == i.id.uuidString } }
                let todo = items.filter { i in !done.contains { $0.id == i.id } }
                if items.isEmpty { EmptyState(icon: "list.star", text: "Список пуст. Добавьте первое желание — или возьмите идею под 💡") }
                if !todo.isEmpty { section("Хотим 💭", todo, marks) }
                if !done.isEmpty { section("Было 🔥", done, marks) }
            }
        }
        .confirmationDialog("Как было?", isPresented: Binding(get: { rating != nil }, set: { if !$0 { rating = nil } }),
                            titleVisibility: .visible, presenting: rating) { item in
            ForEach([5, 4, 3, 2, 1], id: \.self) { n in
                Button(String(repeating: "★", count: n)) {
                    act($rows, $error) { try await TurnPlay.send("play_trydone", title: String(n), body: item.id.uuidString) }
                }
            }
            Button("Отмена", role: .cancel) {}
        }
        .confirmationDialog("Убрать из списка?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible, presenting: removing) { item in
            Button("Убрать", role: .destructive) {
                act($rows, $error) { try await PairSpace.update(item, checked: nil, pair: try TurnPlay.pair) }
            }
            Button("Отмена", role: .cancel) {}
        }
    }

    private func add() {
        let text = String(draft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        draft = ""
        act($rows, $error) { try await TurnPlay.send("play_trylist", title: text) }
    }

    private func section(_ title: String, _ items: [PairSpace.Item], _ marks: [PairSpace.Item]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            ForEach(items) { item in
                let mine = marks.last { $0.body == item.id.uuidString && $0.mine }.flatMap { Int($0.title) }
                let theirs = marks.last { $0.body == item.id.uuidString && !$0.mine }.flatMap { Int($0.title) }
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: item.title).font(.subheadline.weight(.semibold))
                        if mine != nil || theirs != nil {
                            Text(verbatim: "ты: \(stars(mine)) · \(Thoughts.pronoun): \(stars(theirs))").font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text(verbatim: "добавил(а): \(item.mine ? "ты" : Thoughts.pronoun)").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 0)
                    if mine == nil {
                        Button(theirs == nil ? "Было ✓" : "Оценить") { rating = item }
                            .font(.footnote.weight(.bold))
                            .buttonStyle(CuteButtonStyle(filled: true))
                    }
                }
                .frame(minHeight: 44)
                .contextMenu {
                    if item.mine { Button("Убрать", systemImage: "trash", role: .destructive) { removing = item } }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func stars(_ n: Int?) -> String { n.map { String(repeating: "★", count: $0) } ?? "ждём" }
}

// MARK: - Границы и стоп-слово

struct LimitsGame: View {
    @State private var version = 0
    @State private var stop = ""
    @State private var error: String?

    private static let options = [("yes", "👍", "Нравится"), ("maybe", "🤔", "Может быть"), ("no", "✋", "Нет")]

    var body: some View {
        GameScreen(title: "Границы", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Границы", subtitle: "Что нравится, что можно попробовать, а что — нет. Ответы видите оба", icon: "hand.raised.square.fill",
                           done: RoomMore.limits.indices.filter { Games.mine["limit.\($0)"] != nil }.count, total: RoomMore.limits.count)
                stopCard
                let both = RoomMore.limits.indices.filter { Games.mine["limit.\($0)"] == "yes" && Games.partner["limit.\($0)"] == "yes" }
                if !both.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Нравится обоим 💞").font(.headline)
                        Text(verbatim: both.map { RoomMore.limits[$0] }.joined(separator: " · ")).font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
                VStack(spacing: 14) {
                    ForEach(RoomMore.limits.indices, id: \.self) { n in row(n) }
                }
                .card()
            }
        }
        .modifier(Sender(error: $error))
        .onAppear { stop = Games.mine["limit.stop"] ?? "" }
    }

    private var stopCard: some View {
        let theirs = Games.partner["limit.stop"]
        return VStack(alignment: .leading, spacing: 10) {
            Label("Стоп-слово", systemImage: "exclamationmark.octagon.fill").font(.headline).foregroundStyle(Color.love)
            Text("Скажешь его — всё сразу останавливается, без вопросов и обид.").font(.footnote).foregroundStyle(.secondary)
            HStack {
                TextField("Например: «ананас»", text: $stop).cuteInput()
                Button("Сохранить") { send("limit.stop", String(stop.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))) }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(stop.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || stop == Games.mine["limit.stop"])
            }
            Text(verbatim: theirs.map { "Стоп-слово \(Thoughts.pronoun): «\($0)»" } ?? "\(Thoughts.pronoun) ещё не выбрал(а) стоп-слово")
                .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func row(_ n: Int) -> some View {
        let key = "limit.\(n)"
        let theirs = Games.partner[key].flatMap { v in Self.options.first { $0.0 == v } }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(verbatim: RoomMore.limits[n]).font(.subheadline.weight(.semibold))
                Spacer()
                if let theirs { Text(verbatim: "\(Thoughts.pronoun): \(theirs.1)").font(.caption.weight(.bold)).foregroundStyle(.secondary) }
            }
            HStack(spacing: 8) {
                ForEach(Self.options.indices, id: \.self) { k in
                    let option = Self.options[k]
                    let picked = Games.mine[key] == option.0
                    Button { send(key, option.0) } label: {
                        Text(verbatim: "\(option.1) \(option.2)").font(.caption.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(CuteButtonStyle(filled: picked))
                    .accessibilityAddTraits(picked ? .isSelected : [])
                }
            }
        }
    }

    private func send(_ key: String, _ value: String) {
        Task {
            do { try await Games.answer("limit", key: key, value: value); version += 1 }
            catch {
                Oops.retry = { send(key, value) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Фанты онлайн

struct ForfeitGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var draft = ""
    @State private var countering: PairSpace.Item?
    @State private var counter = ""

    var body: some View {
        TurnScreen(title: "Фанты", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Фанты", subtitle: "Задай задание. Партнёр примет — или предложит своё взамен", icon: "envelope.open.badge.clock")
                VStack(spacing: 10) {
                    HStack {
                        TextField("Задание для \(Thoughts.pronoun)…", text: $draft, axis: .vertical).lineLimit(1...3).cuteInput()
                        Menu {
                            ForEach(RoomMore.forfeitIdeas, id: \.self) { w in Button(w) { draft = w } }
                        } label: {
                            Image(systemName: "lightbulb.fill").font(.title3).frame(width: 44, height: 44)
                        }
                        .accessibilityLabel("Идеи")
                    }
                    Button { give(draft, answering: nil); draft = "" } label: { Label("Отправить фант", systemImage: "paperplane.fill").wideButton() }
                        .buttonStyle(CuteButtonStyle(filled: true))
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .card()
                let all = TurnPlay.games("play_forfeit", in: rows).sorted { $0.created_ms > $1.created_ms }
                let open = all.filter { state($0) != "done" && state($0) != "counter" }
                let forMe = open.filter { !$0.mine }
                let fromMe = open.filter(\.mine)
                let closed = all.filter { state($0) == "done" || state($0) == "counter" }
                if all.isEmpty { EmptyState(icon: "envelope.open", text: "Фантов пока нет. Задай первый!") }
                if !forMe.isEmpty { list("Тебе задание", forMe) }
                if !fromMe.isEmpty { list("Ты задал(а)", fromMe) }
                if !closed.isEmpty { list("История", Array(closed.prefix(10))) }
                ResetButton(section: "forfeit", label: "Очистить фанты")
            }
        }
        .alert("Твой вариант", isPresented: Binding(get: { countering != nil }, set: { if !$0 { countering = nil } })) {
            TextField("Сделаю вместо этого…", text: $counter)
            Button("Предложить") {
                if let item = countering { give(counter, answering: item) }
                counter = ""
            }
            Button("Отмена", role: .cancel) { counter = "" }
        } message: {
            Text("Партнёр получит твоё задание в ответ.")
        }
    }

    /// Последний ответ получателя фанта: nil, accept, done или counter.
    private func state(_ item: PairSpace.Item) -> String? {
        rows.filter { $0.kind == "play_forfeitans" && $0.body == item.id.uuidString && $0.mine != item.mine }
            .max { $0.created_ms < $1.created_ms }?.title
    }

    private func list(_ title: String, _ items: [PairSpace.Item]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline)
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 8) {
                    if !item.body.isEmpty {
                        Text("↩︎ встречное предложение").font(.caption.weight(.bold)).foregroundStyle(Color.love)
                    }
                    Text(verbatim: item.title).font(.subheadline.weight(.semibold))
                    controls(item)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    @ViewBuilder private func controls(_ item: PairSpace.Item) -> some View {
        let s = state(item)
        if s == "done" {
            Text("Выполнено ✅").font(.caption.weight(.bold)).foregroundStyle(.secondary)
        } else if s == "counter" {
            Text(item.mine ? "\(Thoughts.pronoun) предложил(а) своё взамен" : "Ты предложил(а) своё взамен").font(.caption.weight(.bold)).foregroundStyle(.secondary)
        } else if item.mine {
            Text(s == "accept" ? "\(Thoughts.pronoun) принял(а) — ждём выполнения 😏" : "Ждёт ответа").font(.caption.weight(.bold)).foregroundStyle(.secondary)
        } else if s == "accept" {
            Button { answer(item, "done") } label: { Text("Выполнено ✅").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
        } else {
            HStack(spacing: 10) {
                Button { answer(item, "accept") } label: { Text("Принимаю").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                Button { countering = item } label: { Text("Торг").wideButton() }
                    .buttonStyle(CuteButtonStyle())
            }
        }
    }

    private func answer(_ item: PairSpace.Item, _ value: String) {
        act($rows, $error) { try await TurnPlay.send("play_forfeitans", title: value, body: item.id.uuidString) }
    }

    private func give(_ text: String, answering: PairSpace.Item?) {
        let task = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        guard !task.isEmpty else { return }
        act($rows, $error) {
            if let answering { try await TurnPlay.send("play_forfeitans", title: "counter", body: answering.id.uuidString) }
            try await TurnPlay.send("play_forfeit", title: task, body: answering?.id.uuidString ?? "")
        }
    }
}

// MARK: - Покер на раздевание (рядом)

struct PokerGame: View {
    @State private var deck: [RoomMore.Card] = []
    @State private var hands: [[RoomMore.Card]] = [[], []]
    @State private var phase = 0  // 0 — до раздачи, 1 — ход первого, 2 — ход второго, 3 — вскрытие
    @State private var first = 0  // кто ходит первым: 0 — ты, 1 — партнёр
    @State private var shown = false
    @State private var marked: Set<Int> = []
    @State private var undressed = [0, 0]
    @State private var forfeit = ""

    private func name(_ player: Int) -> String { player == 0 ? "Ты" : Thoughts.pronoun }
    private var current: Int { phase == 1 ? first : 1 - first }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "Покер на раздевание", subtitle: "Рядом, на одном телефоне. Проиграл раунд — снимаешь вещь", icon: "suit.spade.fill")
                    Text(verbatim: "Снято вещей: ты \(undressed[0]) · \(Thoughts.pronoun) \(undressed[1])")
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(Color.love.opacity(0.15), in: Capsule())
                    switch phase {
                    case 0: start
                    case 1, 2: turn
                    default: reveal
                    }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Покер")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.snappy, value: phase)
        .animation(.snappy, value: shown)
    }

    private var start: some View {
        VStack(spacing: 12) {
            Text("🃏").font(.system(size: 52))
            Text("У каждого 5 карт. Один раз можно поменять любые карты. Сильнее комбинация — победа.")
                .font(.subheadline).multilineTextAlignment(.center)
            Text("Пара < Две пары < Тройка < Стрит < Флеш < Фулл-хаус < Каре < Стрит-флеш")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button { deal() } label: { Label("Раздать", systemImage: "rectangle.stack.fill").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    @ViewBuilder private var turn: some View {
        if !shown {
            gradientCard {
                Text(verbatim: "Ход: \(name(current))").font(.title2.bold())
                Text(current == 0 ? "Партнёр не подглядывает 🙈" : "Передай телефон. Ты не подглядываешь 🙈").font(.subheadline)
                Button { shown = true } label: { Label("Показать мои карты", systemImage: "eye.fill").wideButton() }
                    .buttonStyle(GhostButtonStyle())
            }
        } else {
            VStack(spacing: 12) {
                Text("Нажми на карты, которые хочешь сменить").font(.subheadline).foregroundStyle(.secondary)
                cards(hands[current], markable: true)
                Text(verbatim: RoomMore.name(RoomMore.score(hands[current]))).font(.headline).foregroundStyle(Color.love)
                Button { exchange() } label: {
                    Text(marked.isEmpty ? "Оставить как есть" : "Сменить \(marked.count)").wideButton()
                }
                .buttonStyle(CuteButtonStyle(filled: true))
            }
            .frame(maxWidth: .infinity)
            .card()
        }
    }

    private var reveal: some View {
        let s0 = RoomMore.score(hands[0]), s1 = RoomMore.score(hands[1])
        let c = RoomMore.compare(s0, s1)
        return VStack(spacing: 14) {
            ForEach(0..<2, id: \.self) { p in
                VStack(spacing: 8) {
                    Text(verbatim: "\(name(p)) — \(RoomMore.name(p == 0 ? s0 : s1))").font(.headline)
                    cards(hands[p], markable: false)
                }
                .frame(maxWidth: .infinity)
                .card()
            }
            gradientCard {
                Text(c == 0 ? "Ничья — снимаете оба 😏" : "\(name(c == 1 ? 1 : 0)) проигрывает раунд").font(.title3.bold()).multilineTextAlignment(.center)
                Text(verbatim: "Сними одну вещь — или выполни: \(forfeit)").font(.subheadline).multilineTextAlignment(.center)
            }
            Button { deal() } label: { Label("Следующая раздача", systemImage: "arrow.right.circle.fill").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
            Button { undressed = [0, 0]; phase = 0 } label: {
                Label("Начать заново", systemImage: "arrow.counterclockwise").font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
    }

    private func cards(_ hand: [RoomMore.Card], markable: Bool) -> some View {
        HStack(spacing: 6) {
            ForEach(hand.indices, id: \.self) { i in
                let card = hand[i]
                let on = markable && marked.contains(i)
                VStack(spacing: 2) {
                    Text(verbatim: card.label).font(.title3.bold())
                    Text(verbatim: card.symbol).font(.title2)
                }
                .foregroundStyle(card.red ? Color.red : Color.black)
                .frame(maxWidth: .infinity, minHeight: 84)
                .background(.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(on ? Color.love : .clear, lineWidth: 3))
                .opacity(on ? 0.6 : 1)
                .offset(y: on ? -10 : 0)
                .onTapGesture {
                    guard markable else { return }
                    if on { marked.remove(i) } else { marked.insert(i) }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                }
                .accessibilityLabel("\(card.label) \(card.symbol)\(on ? ", сменить" : "")")
                .accessibilityAddTraits(markable ? .isButton : [])
            }
        }
        .animation(.snappy(duration: 0.2), value: marked)
    }

    private func deal() {
        // Счёт прошлого раунда: проигравший (или оба при ничьей) снял вещь.
        if phase == 3 {
            let c = RoomMore.compare(RoomMore.score(hands[0]), RoomMore.score(hands[1]))
            if c <= 0 { undressed[0] += 1 }
            if c >= 0 { undressed[1] += 1 }
            first = 1 - first
        }
        var d = RoomMore.newDeck()
        hands = [Array(d.prefix(5)), Array(d.dropFirst(5).prefix(5))]
        d.removeFirst(10)
        deck = d
        marked = []
        shown = false
        forfeit = NightGames.deck[Int.random(in: 0...1)].randomElement() ?? ""
        phase = 1
    }

    private func exchange() {
        for i in marked.sorted() where !deck.isEmpty { hands[current][i] = deck.removeFirst() }
        marked = []
        shown = false
        phase += 1
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}

// MARK: - Квест-свидание

struct QuestGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var creating = false

    var body: some View {
        TurnScreen(title: "Квест-свидание", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Квест-свидание", subtitle: "Цепочка заданий: следующее открывается, когда выполнено прошлое", icon: "map.circle.fill")
                Button { creating = true } label: { Label("Создать квест для \(Thoughts.pronoun)", systemImage: "plus").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                let quests = TurnPlay.games("play_quest", in: rows).sorted { $0.created_ms > $1.created_ms }
                if let forMe = quests.first(where: { !$0.mine }) { playing(forMe) }
                if let fromMe = quests.first(where: \.mine) { watching(fromMe) }
                if quests.isEmpty { EmptyState(icon: "map", text: "Квестов пока нет. Создай первый — готовый или свой.") }
                ResetButton(section: "quest", label: "Очистить квесты")
            }
        }
        .sheet(isPresented: $creating) {
            QuestSheet { title, steps in
                act($rows, $error) { try await TurnPlay.send("play_quest", title: title, body: steps.joined(separator: "\n")) }
            }
        }
    }

    private func steps(_ q: PairSpace.Item) -> [String] { q.body.split(separator: "\n").map(String.init) }

    /// Сколько шагов выполнил получатель квеста.
    private func progress(_ q: PairSpace.Item) -> Int {
        rows.filter { $0.kind == "play_queststep" && $0.body == q.id.uuidString && $0.mine != q.mine }
            .compactMap { Int($0.title) }.max().map { $0 + 1 } ?? 0
    }

    private func playing(_ q: PairSpace.Item) -> some View {
        let list = steps(q)
        let done = min(progress(q), list.count)
        return VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: "Квест от \(Thoughts.pronoun): \(q.title)").font(.headline)
            ForEach(list.indices, id: \.self) { i in
                if i < done {
                    Label { Text(verbatim: list[i]).strikethrough() } icon: { Image(systemName: "checkmark.circle.fill") }
                        .font(.subheadline).foregroundStyle(.secondary)
                } else if i == done {
                    gradientCard {
                        Text(verbatim: "ШАГ \(i + 1) ИЗ \(list.count)").font(.caption.weight(.heavy)).opacity(0.85)
                        Text(verbatim: list[i]).font(.title3.bold()).multilineTextAlignment(.center)
                        Button { act($rows, $error) { try await TurnPlay.send("play_queststep", title: String(i), body: q.id.uuidString) } } label: {
                            Text("Выполнено ✅").wideButton()
                        }
                        .buttonStyle(GhostButtonStyle())
                    }
                    .transition(.scale(scale: 0.95).combined(with: .opacity))
                } else {
                    Label("Шаг \(i + 1) — откроется позже", systemImage: "lock.fill").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            if done == list.count {
                verdict(true, yes: "Квест пройден! 🔥", no: "")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .animation(.snappy, value: done)
    }

    private func watching(_ q: PairSpace.Item) -> some View {
        let list = steps(q)
        let done = min(progress(q), list.count)
        return VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: "Твой квест «\(q.title)»").font(.headline)
            Text(verbatim: done == list.count ? "\(Thoughts.pronoun) прошёл(прошла) его целиком 🔥" : "\(Thoughts.pronoun): шаг \(done + 1) из \(list.count)")
                .font(.subheadline.weight(.semibold)).foregroundStyle(Color.love)
            ProgressView(value: Double(done), total: Double(max(list.count, 1))).tint(Color.love)
            ForEach(list.indices, id: \.self) { i in
                Label(list[i], systemImage: i < done ? "checkmark.circle.fill" : "circle").font(.caption)
                    .foregroundStyle(i < done ? Color.secondary : Color.primary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct QuestSheet: View {
    let create: (String, [String]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var steps = ["", "", "", ""]

    private var ready: [String] { steps.map { $0.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty } }

    var body: some View {
        NavigationStack {
            List {
                Section("Готовые") {
                    ForEach(RoomMore.quests.indices, id: \.self) { k in
                        let q = RoomMore.quests[k]
                        Button { create(q.title, q.steps); dismiss() } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: q.title).foregroundStyle(Color.primary)
                                Text("\(q.steps.count) шагов").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                Section("Свой квест") {
                    TextField("Название", text: $title)
                    ForEach(steps.indices, id: \.self) { i in
                        TextField("Шаг \(i + 1)", text: $steps[i], axis: .vertical)
                    }
                    if steps.count < 6 { Button("Ещё шаг") { steps.append("") } }
                    Button("Отправить свой квест") {
                        create(String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80)), ready.map { String($0.prefix(600)) })
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || ready.count < 2)
                }
            }
            .navigationTitle("Новый квест")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } } }
        }
    }
}
