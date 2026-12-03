import SwiftUI

/// Вкладка «Игры» по макету: вопросы по темам, четыре игры и замок на 18+.
struct GamesView: View {
    @EnvironmentObject var store: Store
    @State private var category = "romance"
    @State private var index: [String: Int] = [:]
    @State private var draft = ""
    @State private var version = 0
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if store.pair == nil {
                        PairInvite()
                    } else {
                        let _ = version
                        chips
                        if Games.categories.first(where: { $0.id == category })?.adult == true && !Games.adultUnlocked {
                            adultLock
                        } else {
                            questionCard
                        }
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            gameTile("Кто из нас?", "Голосуете оба", "person.2.fill") { WhoGame() }
                            gameTile("Правда или действие", "Мило или жарко", "flame.fill") { TruthDareGame() }
                            gameTile("Угадай ответ", "Как хорошо знаешь", "questionmark.bubble.fill") { GuessGame() }
                            gameTile("Это или то", "Быстрый выбор", "arrow.left.arrow.right") { ThisOrThatGame() }
                        }
                        gameTile("Угадай рисунок 🎨", "Один рисует, другой угадывает", "pencil.and.scribble") { SketchGame() }
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            gameTile("Крестики-нолики ❌⭕", "По очереди", "number") { TicTacToeGame() }
                            gameTile("Викторина про нас 🧠", "Вопросы о себе", "brain.head.profile") { QuizGame() }
                        }
                        gameTile("Морской бой ⚓", "Поле 8×8, каждый со своего телефона", "scope") { SeaBattleGame() }
                        if Games.adultUnlocked {
                            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                                gameTile("Что выберешь? 🔥", "Варианты ответа", "flame.circle.fill") { HotPickGame() }
                                gameTile("Да, нет, может быть", "Фантазии 18+", "hand.thumbsup.fill") { YesNoMaybeGame() }
                                gameTile("Кто из нас? 🔥", "Пикантная версия", "person.2.wave.2.fill") {
                                    WhoGame(title: "Кто из нас? 🔥", list: Games.hotWho, kind: "hotwho")
                                }
                                gameTile("Угадай ответ 🔥", "Как хорошо знаешь в постели", "questionmark.bubble.fill") {
                                    GuessGame(title: "Угадай ответ 🔥", list: Games.hotGuesses, kind: "hotguess")
                                }
                                gameTile("Кубики страсти 🎲", "Действие + место", "dice.fill") { DiceGame() }
                                gameTile("Карта желаний 🗺️", "Где приятнее всего", "map.fill") { WishMapGame() }
                            }
                            gameTile("Задание на вечер 🔥", "Новое каждый день", "moon.stars.fill") { EveningTaskGame() }
                        }
                        if !Games.adultUnlocked && category != "adult" { adultLock }
                    }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Игры")
            .task(id: store.pair) {
                while !Task.isCancelled, store.pair != nil {
                    await Games.refresh()
                    version += 1
                    do { try await Task.sleep(for: .seconds(8)) } catch { break }
                }
            }
            .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") {}
            } message: { Text(error ?? "") }
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Games.categories) { c in
                    Button { category = c.id; draft = "" } label: {
                        Text(c.adult && !Games.adultUnlocked ? "🔒 \(c.title)" : c.title)
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 16).frame(minHeight: 40)
                            .foregroundStyle(category == c.id ? Color.white : Color.primary)
                            .background(category == c.id ? AnyShapeStyle(Theme.current.gradient) : AnyShapeStyle(Color.cardFill), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder private var questionCard: some View {
        if let c = Games.categories.first(where: { $0.id == category }) {
            let i = (index[c.id] ?? 0) % c.questions.count
            let key = "q.\(c.id).\(i)"
            let mine = Games.mine[key]
            let partner = Games.partner[key]
            VStack(alignment: .leading, spacing: 12) {
                Text("ВОПРОС \(i + 1) ИЗ \(c.questions.count)").font(.caption.weight(.heavy)).opacity(0.85)
                Text(c.questions[i]).font(.title3.bold()).fixedSize(horizontal: false, vertical: true)
                if let mine {
                    answerBubble("Ты", mine)
                    answerBubble(Thoughts.pronoun, partner ?? "ещё не ответил(а)")
                } else {
                    TextField("Твой ответ", text: $draft, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    if partner != nil {
                        Text("\(Thoughts.pronoun) уже ответил(а) — ответь, чтобы увидеть").font(.footnote.weight(.semibold))
                    }
                }
                HStack(spacing: 10) {
                    if mine == nil {
                        Button {
                            let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                            send("answer", key, text) { draft = "" }
                        } label: { Text("Ответить").wideButton() }
                        .buttonStyle(CuteButtonStyle())
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || busy)
                    }
                    Button {
                        index[c.id] = i + 1
                        draft = ""
                    } label: { Text("Дальше").wideButton() }
                    .buttonStyle(CuteButtonStyle())
                }
            }
            .foregroundStyle(.white)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: Color.love.opacity(0.3), radius: 12, y: 6)
        }
    }

    private func answerBubble(_ who: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: who).font(.caption.weight(.heavy)).opacity(0.85)
            Text(verbatim: text).font(.body.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var adultLock: some View {
        let mine = Games.mine["adult"] == "yes"
        return VStack(spacing: 10) {
            Image(systemName: "lock.heart.fill").font(.title).foregroundStyle(Color.love)
            Text("Пикантные вопросы 18+ откроются, когда вы оба подтвердите возраст")
                .font(.subheadline.weight(.semibold)).multilineTextAlignment(.center)
            if mine {
                Text("Ты подтвердил(а). Осталось подтвердить второму 💞")
                    .font(.footnote).foregroundStyle(.secondary)
            } else {
                Button { send("adult", "adult", "yes") {} } label: { Text("Мне есть 18").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(busy)
            }
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func gameTile<Destination: View>(_ title: String, _ subtitle: String, _ icon: String,
                                             @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink { destination() } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon).font(.title2).foregroundStyle(Color.love)
                Text(title).font(.subheadline.weight(.bold)).lineLimit(2).minimumScaleFactor(0.8)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 92, alignment: .leading)
        }
        .buttonStyle(CuteButtonStyle())
    }

    private func send(_ kind: String, _ key: String, _ value: String, done: @escaping () -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Games.answer(kind, key: key, value: value)
                done()
                version += 1
            } catch { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Общая обёртка мини-игры

/// Экран игры: карточка с вопросом, ответы, кнопка «Дальше». Обновляет ответы партнёра раз в 8 секунд.
struct GameScreen<Content: View>: View {
    let title: String
    @Binding var version: Int
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 14) { content }.padding()
        }
        .themed()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            while !Task.isCancelled {
                await Games.refresh()
                version += 1
                do { try await Task.sleep(for: .seconds(8)) } catch { break }
            }
        }
    }
}

/// Отправка ответа с ошибкой в алерте — общая для мини-игр.
struct Sender: ViewModifier {
    @Binding var error: String?

    func body(content: Content) -> some View {
        content.alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: { Text(error ?? "") }
    }
}

func choice(_ title: String, picked: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Text(verbatim: title).font(.headline).frame(maxWidth: .infinity, minHeight: 40)
    }
    .buttonStyle(CuteButtonStyle(filled: picked))
}

func verdict(_ match: Bool, yes: String, no: String) -> some View {
    Text(match ? yes : no)
        .font(.headline)
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color.love.opacity(0.15), in: Capsule())
}

// MARK: - Кто из нас?

private struct WhoGame: View {
    var title = "Кто из нас?"
    var list = Games.who
    var kind = "who"  // вид записи и начало ключа ответа
    @State private var i = 0
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: title, version: $version) {
            let _ = version
            let key = "\(kind).\(i % list.count)"
            let mine = Games.mine[key]
            let partner = Games.partner[key]
            VStack(spacing: 14) {
                Text("\(i % list.count + 1) из \(list.count)").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                Text(list[i % list.count]).font(.title3.bold()).multilineTextAlignment(.center)
                HStack(spacing: 10) {
                    choice("Я", picked: mine == "me") { vote(key, "me") }
                    choice(Thoughts.pronoun, picked: mine == "you") { vote(key, "you") }
                }
                if let mine {
                    if let partner {
                        // partner "me" — партнёр назвал себя, это совпадает с моим «ты».
                        verdict((mine == "me") == (partner == "you"), yes: "Совпало 💞", no: "Мнения разошлись 😅")
                        Text("\(Thoughts.pronoun) выбрал(а): \(partner == "me" ? "себя" : "тебя")").font(.subheadline).foregroundStyle(.secondary)
                    } else {
                        Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .card()
            Button { i += 1 } label: { Text("Дальше").wideButton() }.buttonStyle(CuteButtonStyle())
        }
        .modifier(Sender(error: $error))
    }

    private func vote(_ key: String, _ value: String) {
        Task {
            do { try await Games.answer(kind, key: key, value: value); version += 1 }
            catch { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Это или то

private struct ThisOrThatGame: View {
    @State private var i = 0
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Это или то", version: $version) {
            let _ = version
            let n = i % Games.thisOrThat.count
            let pair = Games.thisOrThat[n]
            let key = "tot.\(n)"
            let mine = Games.mine[key]
            let partner = Games.partner[key]
            VStack(spacing: 14) {
                Text("\(n + 1) из \(Games.thisOrThat.count)").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    choice(pair.0, picked: mine == "0") { pick(key, "0") }
                    Text("или").font(.subheadline.weight(.bold)).foregroundStyle(.secondary)
                    choice(pair.1, picked: mine == "1") { pick(key, "1") }
                }
                if mine != nil {
                    if let partner {
                        verdict(mine == partner, yes: "Одинаково 💞", no: "\(Thoughts.pronoun) выбрал(а) «\(partner == "0" ? pair.0 : pair.1)»")
                    } else {
                        Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .card()
            Button { i += 1 } label: { Text("Дальше").wideButton() }.buttonStyle(CuteButtonStyle())
        }
        .modifier(Sender(error: $error))
    }

    private func pick(_ key: String, _ value: String) {
        Task {
            do { try await Games.answer("tot", key: key, value: value); version += 1 }
            catch { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Угадай ответ

/// Сначала отвечаешь про себя, потом угадываешь ответ партнёра. Хранится как «мой:угадал».
private struct GuessGame: View {
    var title = "Угадай ответ"
    var list = Games.guesses  // у каждого вопроса ровно 4 варианта
    var kind = "guess"
    @State private var i = 0
    @State private var own: Int?
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: title, version: $version) {
            let _ = version
            let n = i % list.count
            let g = list[n]
            let key = "\(kind).\(n)"
            let mine = parse(Games.mine[key])
            let partner = parse(Games.partner[key])
            VStack(spacing: 12) {
                Text("\(n + 1) из \(list.count)").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                Text(g.question).font(.title3.bold()).multilineTextAlignment(.center)
                if let mine {
                    Text("Ты: «\(g.options[mine.own])», угадываешь «\(g.options[mine.guess])»")
                        .font(.subheadline).multilineTextAlignment(.center)
                    if let partner {
                        verdict(mine.guess == partner.own, yes: "Ты угадал(а) 🎯", no: "Мимо: \(Thoughts.pronoun) — «\(g.options[partner.own])»")
                        verdict(partner.guess == mine.own, yes: "\(Thoughts.pronoun) угадал(а) тебя 💞", no: "\(Thoughts.pronoun) думал(а): «\(g.options[partner.guess])»")
                    } else {
                        Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
                    }
                } else {
                    Text(own == nil ? "Сначала ответь про себя" : "А что ответит \(Thoughts.pronoun)?")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                    ForEach(g.options.indices, id: \.self) { o in
                        choice(g.options[o], picked: own == o) {
                            if let own { save(key, "\(own):\(o)") } else { own = o }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .card()
            Button { i += 1; own = nil } label: { Text("Дальше").wideButton() }.buttonStyle(CuteButtonStyle())
        }
        .modifier(Sender(error: $error))
    }

    private func parse(_ value: String?) -> (own: Int, guess: Int)? {
        let parts = (value ?? "").split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, parts.allSatisfy({ (0..<4).contains($0) }) else { return nil }
        return (parts[0], parts[1])
    }

    private func save(_ key: String, _ value: String) {
        Task {
            do { try await Games.answer(kind, key: key, value: value); version += 1 }
            catch { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Правда или действие

/// Локальная игра: карточки тянутся случайно, «жарко» доступно после 18+ у обоих.
private struct TruthDareGame: View {
    @EnvironmentObject var store: Store
    @State private var hot = false
    @State private var card: (truth: Bool, text: String)?
    @State private var answer = ""
    @State private var rows: [PairSpace.Item] = []
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Picker("Режим", selection: $hot) {
                    Text("Мило 💗").tag(false)
                    Text(Games.adultUnlocked ? "Жарко 🔥" : "Жарко 🔒").tag(true)
                }
                .pickerStyle(.segmented)
                .disabled(!Games.adultUnlocked)
                if !Games.adultUnlocked {
                    Text("«Жарко» откроется, когда вы оба подтвердите 18+ на вкладке «Игры».")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                VStack(spacing: 10) {
                    Text(card.map { $0.truth ? "ПРАВДА" : "ДЕЙСТВИЕ" } ?? "Выбирай 👇").font(.caption.weight(.heavy)).opacity(0.85)
                    Text(card?.text ?? "Правда или действие?").font(.title3.bold()).multilineTextAlignment(.center)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 160)
                .padding()
                .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                if let card, store.pair != nil {
                    if card.truth {
                        VStack(alignment: .leading, spacing: 10) {
                            TextField("Твой честный ответ…", text: $answer, axis: .vertical).lineLimit(2...6).cuteInput()
                            Button { send("play_truth", card.text, answer) } label: { Text("Отправить ответ 💌").wideButton() }
                                .buttonStyle(CuteButtonStyle(filled: true))
                                .disabled(answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || busy)
                        }
                        .card()
                    } else {
                        Button { send("play_dare", card.text, "") } label: { Text("Выполнено ✅").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                            .disabled(busy)
                    }
                }
                HStack(spacing: 10) {
                    choice("Правда", picked: false) {
                        answer = ""
                        card = (true, (hot ? Games.hotTruths : Games.truths).randomElement() ?? "")
                    }
                    choice("Действие", picked: true) {
                        answer = ""
                        card = (false, (hot ? Games.hotDares : Games.dares).randomElement() ?? "")
                    }
                }
                history
            }
            .padding()
        }
        .themed()
        .navigationTitle("Правда или действие")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.pair) {
            while !Task.isCancelled {
                await load()
                do { try await Task.sleep(for: .seconds(8)) } catch { break }
            }
        }
        .modifier(Sender(error: $error))
    }

    @ViewBuilder private var history: some View {
        let items = rows.filter { $0.kind == "play_truth" || $0.kind == "play_dare" }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Ваши правды и действия").font(.title3.bold())
                ForEach(items) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: (item.mine ? "Ты" : (item.name.isEmpty ? "Партнёр" : item.name))
                             + (item.kind == "play_truth" ? " · правда" : " · действие выполнено ✅"))
                            .font(.caption.weight(.heavy)).foregroundStyle(Color.love)
                        Text(verbatim: item.title).font(.subheadline.weight(.semibold))
                        if !item.body.isEmpty { Text(verbatim: "«\(item.body)»").font(.body) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if item.id != items.last?.id { Divider() }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }

    private func send(_ kind: String, _ question: String, _ text: String) {
        guard let pair = store.pair else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                try await PairSpace.send(kind, title: String(question.prefix(300)),
                                         body: String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000)), pair: pair)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                answer = ""
                card = nil
                await load()
            } catch { self.error = error.localizedDescription }
        }
    }

    private func load() async {
        guard let pair = store.pair, let fresh = try? await PairSpace.list("play", pair: pair) else { return }
        rows = fresh
    }
}

// MARK: - Что выберешь? 🔥

private struct HotPickGame: View {
    @State private var i = 0
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Что выберешь? 🔥", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                Text("Эта игра откроется, когда вы оба подтвердите 18+ на вкладке «Игры».")
                    .font(.subheadline).multilineTextAlignment(.center).frame(maxWidth: .infinity).card()
            } else {
                let n = i % Games.hotPicks.count
                let q = Games.hotPicks[n]
                let key = "hot.\(n)"
                let mine = Games.mine[key].flatMap { Int($0) }
                let partner = Games.partner[key].flatMap { Int($0) }
                VStack(spacing: 12) {
                    Text("\(n + 1) из \(Games.hotPicks.count)").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                    Text(q.question).font(.title3.bold()).multilineTextAlignment(.center)
                    ForEach(q.options.indices, id: \.self) { o in
                        choice(q.options[o], picked: mine == o) { pick(key, o) }
                    }
                    if mine != nil {
                        if let partner, q.options.indices.contains(partner) {
                            verdict(mine == partner, yes: "Вы выбрали одно и то же 🔥",
                                    no: "\(Thoughts.pronoun) выбрал(а): «\(q.options[partner])»")
                        } else {
                            Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
                        }
                    } else if partner != nil {
                        Text("\(Thoughts.pronoun) уже ответил(а). Выбери сам(а), чтобы увидеть 🙈")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .card()
                Button { i += 1 } label: { Text("Дальше").wideButton() }.buttonStyle(CuteButtonStyle())
            }
        }
        .modifier(Sender(error: $error))
    }

    private func pick(_ key: String, _ value: Int) {
        Task {
            do { try await Games.answer("hot", key: key, value: String(value)); version += 1 }
            catch { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Да, нет, может быть 🔥

/// 18+: на каждую фантазию — «Да», «Может быть» или «Нет». Ответ партнёра виден после своего,
/// а сверху — то, что интересно вам обоим.
private struct YesNoMaybeGame: View {
    @State private var i = 0
    @State private var version = 0
    @State private var error: String?

    private let options = [("yes", "Да 🔥"), ("maybe", "Может быть 🤔"), ("no", "Нет 🙅")]

    var body: some View {
        GameScreen(title: "Да, нет, может быть", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                Text("Эта игра откроется, когда вы оба подтвердите 18+ на вкладке «Игры».")
                    .font(.subheadline).multilineTextAlignment(.center).frame(maxWidth: .infinity).card()
            } else {
                let both = Games.fantasies.indices.filter {
                    let m = Games.mine["ynm.\($0)"], p = Games.partner["ynm.\($0)"]
                    return (m == "yes" || m == "maybe") && (p == "yes" || p == "maybe")
                }
                if !both.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Интересно вам обоим 💞").font(.headline)
                        ForEach(both, id: \.self) { Text("• " + Games.fantasies[$0]).font(.subheadline) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
                let n = i % Games.fantasies.count
                let key = "ynm.\(n)"
                let mine = Games.mine[key]
                let partner = Games.partner[key]
                VStack(spacing: 12) {
                    Text("\(n + 1) из \(Games.fantasies.count)").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                    Text(Games.fantasies[n]).font(.title3.bold()).multilineTextAlignment(.center)
                    ForEach(options, id: \.0) { option in
                        choice(option.1, picked: mine == option.0) { pick(key, option.0) }
                    }
                    if mine != nil {
                        if let partner, let label = options.first(where: { $0.0 == partner })?.1 {
                            verdict(mine == partner, yes: "Ответили одинаково 💞", no: "\(Thoughts.pronoun): \(label)")
                        } else {
                            Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .card()
                Button { i += 1 } label: { Text("Дальше").wideButton() }.buttonStyle(CuteButtonStyle())
            }
        }
        .modifier(Sender(error: $error))
    }

    private func pick(_ key: String, _ value: String) {
        Task {
            do { try await Games.answer("ynm", key: key, value: value); version += 1 }
            catch { self.error = error.localizedDescription }
        }
    }
}
