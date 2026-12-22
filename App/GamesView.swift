import SwiftUI

/// Вкладка «Игры» по макету: вопросы по темам, четыре игры и замок на 18+.
struct GamesView: View {
    @EnvironmentObject var store: Store
    @State private var category = "romance"
    @State private var index: [String: Int] = [:]
    @State private var draft = ""
    @State private var editing = false
    @State private var version = 0
    @State private var busy = false
    @State private var error: String?
    @State private var rows: [PairSpace.Item] = []
    @AppStorage("games.last", store: Store.defaults) private var lastGame = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if store.pair == nil {
                        PairInvite()
                    } else {
                        let _ = version
                        let main = games
                        let adult = Games.adultUnlocked ? adultEntries(rows: rows) : []
                        // 18+ на главной не называем: их «ждут тебя» — счётчик на карточке комнаты.
                        let waiting = main.filter { $0.status?.needsYou == true }
                        if !waiting.isEmpty {
                            gameSection("Ждут тебя", "bell.badge.fill")
                            GameTiles(list: waiting)
                        }
                        if let last = main.first(where: { $0.title == lastGame }),
                           !waiting.contains(where: { $0.title == last.title }) {
                            ContinueCard(entry: last)
                        }
                        chips
                        if Games.categories.first(where: { $0.id == category })?.adult == true && !Games.adultUnlocked {
                            adultLock
                        } else {
                            questionCard
                        }
                        gameSection("Друг о друге", "heart.text.square.fill")
                        GameTiles(list: main.filter { $0.group == .about })
                        gameSection("По очереди", "arrow.triangle.2.circlepath")
                        GameTiles(list: main.filter { $0.group == .turns })
                        if Games.adultUnlocked { AdultRoomCard(entries: adult) }
                        if !Games.adultUnlocked && category != "adult" { adultLock }
                    }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Игры")
            .onAppear {
                // Вернулись из комнаты 18+ — обычная тема.
                Theme.roomOpen = false
                Theme.roomMode = false
                version += 1
            }
            .task(id: store.pair) {
                Games.checkOrder()
                PlayHistory.check()
                MoreGames.check()
                NightGames.check()
                RoomMore.check()
                NightLog.check()
                Habits.check()
                while !Task.isCancelled, store.pair != nil {
                    if let fresh = await Games.refresh() { rows = fresh }
                    // Новый круг заводит один телефон (иначе два разных сброса прячут ответы) и не в открытом разделе,
                    // чтобы последние ответы не пропадали на глазах.
                    for c in Games.categories where Store.role != "girl" && c.id != category
                        && Games.progress("q.\(c.id)", count: c.questions.count).both == c.questions.count {
                        try? await Games.reset("q.\(c.id)")
                    }
                    version += 1
                    do { try await Task.sleep(for: .seconds(8)) } catch { break }
                }
            }
            .modifier(Sender(error: $error))
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Games.categories) { c in
                    Button { category = c.id; draft = ""; editing = false } label: {
                        Text(c.adult && !Games.adultUnlocked ? "🔒 \(c.title)" : c.title)
                            .font(.subheadline.weight(.bold))
                            .padding(.horizontal, 16).frame(minHeight: 40)
                            .foregroundStyle(category == c.id ? Color.onLove : Color.primary)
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
            let section = "q.\(c.id)"
            let count = c.questions.count
            let pos = (((index[c.id] ?? 0) % count) + count) % count
            let n = Games.order(section, count: count)[pos]
            let key = Games.key(section, n)
            let mine = Games.mine[key]
            let partner = Games.partner[key]
            let progress = Games.progress(section, count: count)
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("ВОПРОС \(pos + 1) ИЗ \(count)").font(.caption.weight(.heavy))
                    Spacer()
                    Text("Отвечено \(progress.mine)").font(.caption.weight(.heavy))
                }
                .opacity(0.85)
                ProgressView(value: Double(progress.mine), total: Double(count)).tint(.white)
                Text(c.questions[n]).font(.title3.bold()).fixedSize(horizontal: false, vertical: true)
                if let mine, !editing {
                    answerBubble("Ты", mine)
                    answerBubble(Thoughts.pronoun, partner ?? "ещё не ответил(а)")
                } else {
                    TextField("Твой ответ", text: $draft, axis: .vertical)
                        .lineLimit(1...4)
                        .padding(.horizontal, 12).padding(.vertical, 10)
                        .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    if partner != nil && mine == nil {
                        Text("\(Thoughts.pronoun) уже ответил(а) — ответь, чтобы увидеть").font(.footnote.weight(.semibold))
                    }
                }
                if mine == nil || editing {
                    Button {
                        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                        send("answer", key, text) { draft = ""; editing = false }
                    } label: { Text(editing ? "Сохранить" : "Ответить").wideButton() }
                    .buttonStyle(CuteButtonStyle())
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || busy)
                } else {
                    Button { draft = mine ?? ""; editing = true } label: { Label("Изменить ответ", systemImage: "pencil") }
                        .buttonStyle(GhostButtonStyle())
                }
                // Листание — тише главной кнопки: «Ответить» остаётся единственной сплошной.
                HStack {
                    Button { index[c.id] = pos - 1; draft = ""; editing = false } label: { Label("Назад", systemImage: "chevron.left") }
                    Spacer(minLength: 10)
                    Button { index[c.id] = pos + 1; draft = ""; editing = false } label: {
                        HStack(spacing: 6) { Text("Дальше"); Image(systemName: "chevron.right") }
                    }
                }
                .buttonStyle(GhostButtonStyle())
            }
            .foregroundStyle(Color.onLove)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .shadow(color: Color.love.opacity(0.3), radius: 12, y: 6)
            ResetButton(section: section, label: "Начать раздел заново") { index[c.id] = 0; version += 1 }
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

    private var games: [GameEntry] { Self.mainGames(rows) }

    /// Обычные игры вкладки; «Мы» считает по ним, сколько ждут твоего хода.
    static func mainGames(_ rows: [PairSpace.Item]) -> [GameEntry] {
        [
            GameEntry(title: "Кто из нас?", subtitle: "Голосуете оба", icon: "person.2.fill", group: .about,
                      status: .round("who", count: Games.who.count)) { AnyView(WhoGame()) },
            GameEntry(title: "Угадай ответ", subtitle: "Как хорошо знаешь", icon: "questionmark.bubble.fill", group: .about,
                      status: .round("guess", count: Games.guesses.count)) { AnyView(GuessGame()) },
            GameEntry(title: "Это или то", subtitle: "Быстрый выбор", icon: "arrow.left.arrow.right", group: .about,
                      status: .round("tot", count: Games.thisOrThat.count)) { AnyView(ThisOrThatGame()) },
            GameEntry(title: "Правда или действие", subtitle: "Мило или жарко", icon: "flame.fill", group: .about) { AnyView(TruthDareGame()) },
            GameEntry(title: "Ассоциации", subtitle: "Совпадёте ли?", icon: "link", group: .about,
                      status: .round("assoc", count: MoreGames.words.count)) { AnyView(AssociationGame()) },
            GameEntry(title: "Крокодил", subtitle: "Рядом: покажи жестами", icon: "figure.wave", group: .turns) { AnyView(CrocodileGame()) },
            GameEntry(title: "Крестики-нолики", subtitle: "По очереди", icon: "number", group: .turns,
                      status: GameStatus.ticTacToe(rows)) { AnyView(TicTacToeGame()) },
            GameEntry(title: "Морской бой", subtitle: "Поле 10×10", icon: "scope", group: .turns,
                      status: GameStatus.seaBattle(rows)) { AnyView(SeaBattleGame()) },
            GameEntry(title: "Угадай рисунок", subtitle: "Рисуй и угадывай", icon: "pencil.and.scribble", group: .turns,
                      status: GameStatus.sketch(rows)) { AnyView(SketchGame()) },
            GameEntry(title: "Четыре в ряд", subtitle: "По очереди", icon: "circle.grid.3x3.fill", group: .turns,
                      status: GameStatus.four(rows)) { AnyView(FourGame()) },
            GameEntry(title: "Точки и квадраты", subtitle: "Замкни квадрат", icon: "square.grid.3x3.square", group: .turns,
                      status: Duo.status("play_dots", rows) { Duo.Dots.result($0, rows) }) { AnyView(DotsGame()) },
            GameEntry(title: "Мемори", subtitle: "Найди пары", icon: "square.grid.2x2.fill", group: .turns,
                      status: Duo.status("play_memo", rows, body: "") { Duo.Memo.result($0, rows) }) { AnyView(MemoGame()) },
            GameEntry(title: "Сапёр на двоих", subtitle: "Не наступи на мину", icon: "burst.fill", group: .turns,
                      status: Duo.status("play_mines", rows, body: "") { Duo.Mines.result($0, rows) }) { AnyView(MinesGame()) },
            GameEntry(title: "Путь любви", subtitle: "Кубик и задания", icon: "flag.checkered.2.crossed", group: .turns,
                      status: Duo.status("play_path", rows, body: "normal") { Duo.Path.result($0, rows) }) { AnyView(PathGame(adult: false)) },
            GameEntry(title: "Викторина про нас", subtitle: "Вопросы о себе", icon: "brain.head.profile", group: .turns,
                      status: GameStatus.quiz(rows)) { AnyView(QuizGame()) },
        ]
    }

    private func send(_ kind: String, _ key: String, _ value: String, done: @escaping () -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Games.answer(kind, key: key, value: value)
                done()
                version += 1
            } catch {
                Oops.retry = { send(kind, key, value, done: done) }
                self.error = Oops.text(error)
            }
        }
    }
}

/// Вторая по важности кнопка на цветной карточке: полупрозрачная капсула, белый текст, 44 pt в высоту.
struct GhostButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .background(.white.opacity(configuration.isPressed ? 0.28 : 0.16), in: Capsule())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Плитки игр, «Продолжить» и комната 18+ (v23)

/// Игра на вкладке: название, подсказка, иконка, группа, что ждёт тебя и экран игры.
struct GameEntry {
    enum Shelf { case about, turns, talk, guess, tell, act }  // раздел на вкладке или в комнате 18+
    let title: String
    let subtitle: String
    let icon: String
    let group: Shelf
    var status: GameStatus?
    let screen: () -> AnyView
}

/// 18+ игры. Статус считается по ответам, поэтому список нужен и вкладке, и комнате.
func adultEntries(rows: [PairSpace.Item] = []) -> [GameEntry] {
    [
        GameEntry(title: "Что выберешь?", subtitle: "Варианты ответа", icon: "flame.circle.fill", group: .talk,
                  status: .round("hot", count: Games.hotPicks.count)) { AnyView(HotPickGame()) },
        GameEntry(title: "Да, нет, может быть", subtitle: "Фантазии", icon: "hand.thumbsup.fill", group: .talk,
                  status: .round("ynm", count: Games.fantasies.count)) { AnyView(YesNoMaybeGame()) },
        GameEntry(title: "Я никогда не…", subtitle: "Было или нет", icon: "hand.raised.fill", group: .talk,
                  status: .round("never", count: Games.never.count)) { AnyView(NeverGame()) },
        GameEntry(title: "Насколько хочешь?", subtitle: "Оценка 1–10", icon: "thermometer.high", group: .talk,
                  status: .round("rate", count: Games.rate.count)) { AnyView(RateGame()) },
        GameEntry(title: "Кто из нас — пикантно", subtitle: "Голосуете оба", icon: "person.2.wave.2.fill", group: .talk,
                  status: .round("hotwho", count: Games.hotWho.count)) {
            AnyView(WhoGame(title: "Кто из нас — пикантно", list: Games.hotWho, kind: "hotwho"))
        },
        GameEntry(title: "Угадай ответ — в постели", subtitle: "Как хорошо знаешь", icon: "questionmark.bubble.fill", group: .guess,
                  status: .round("hotguess", count: Games.hotGuesses.count)) {
            AnyView(GuessGame(title: "Угадай ответ — в постели", list: Games.hotGuesses, kind: "hotguess"))
        },
        GameEntry(title: "Тайное совпадение", subtitle: "Видно только общее", icon: "eye.slash.fill", group: .talk,
                  status: .round("secret", count: AdultMore.secretWishes.count)) { AnyView(SecretGame()) },
        GameEntry(title: "Вспомни", subtitle: "Ваши моменты", icon: "clock.arrow.circlepath", group: .tell,
                  status: .round("recall", count: AdultMore.recall.count)) { AnyView(RecallGame()) },
        GameEntry(title: "Подробнее о фантазиях", subtitle: "Ответ текстом", icon: "cloud.moon.fill", group: .tell,
                  status: .round("dream", count: AdultMore.dreams.count)) { AnyView(DreamGame()) },
        GameEntry(title: "Это или то 18+", subtitle: "Выбор из двух", icon: "arrow.left.arrow.right.circle.fill", group: .talk,
                  status: .round("hottot", count: AdultQuiz.thisOrThat.count)) { AnyView(HotThisGame()) },
        GameEntry(title: "Продолжи фразу", subtitle: "Допиши сам(а)", icon: "text.cursor", group: .tell,
                  status: .round("phrase", count: AdultQuiz.phrases.count)) { AnyView(PhraseGame()) },
        GameEntry(title: "Блиц", subtitle: "5 секунд на ответ", icon: "bolt.heart.fill", group: .talk,
                  status: .blitz) { AnyView(BlitzGame()) },
        GameEntry(title: "Ставки", subtitle: "Угадай или выполняй", icon: "suit.diamond.fill", group: .guess,
                  status: .round("bet", count: AdultQuiz.bets.count)) { AnyView(BetGame()) },
        GameEntry(title: "Расставь по местам", subtitle: "Насколько похожи", icon: "list.number", group: .talk,
                  status: .round("rank", count: AdultQuiz.rankSets.count)) { AnyView(RankGame()) },
        GameEntry(title: "Хочу чаще", subtitle: "О вашей близости", icon: "heart.text.square.fill", group: .tell,
                  status: .round("more", count: AdultQuiz.more.count)) { AnyView(MoreOftenGame()) },
        GameEntry(title: "Без стеснения 🔥🔥", subtitle: "Очень откровенно", icon: "flame.fill", group: .tell,
                  status: Games.mine["wild.ready"] == "yes" && Games.partner["wild.ready"] == "yes"
                      ? .round("wild", count: MoreGames.wild.count) : nil) { AnyView(WildGame()) },
        GameEntry(title: "Раздевающий квиз", subtitle: "Рядом: ошибся — снимай", icon: "tshirt.fill", group: .guess) { AnyView(StripQuizGame()) },
        GameEntry(title: "Горячая записка", subtitle: "Допиши и отправь", icon: "envelope.badge.fill", group: .act) { AnyView(HotNoteGame()) },
        GameEntry(title: "Позиция дня", subtitle: "Каждый день новая", icon: "figure.2", group: .act) { AnyView(PoseGame()) },
        GameEntry(title: "Аукцион желаний", subtitle: "100 монет на желания", icon: "dollarsign.circle.fill", group: .guess,
                  status: .keys([Games.key("auction", 0)])) { AnyView(AuctionGame()) },
        GameEntry(title: "15 минут власти", subtitle: "Рядом: приказы и таймер", icon: "crown.fill", group: .act) { AnyView(PowerGame()) },
        GameEntry(title: "Тайная миссия", subtitle: "Задание на день", icon: "theatermasks.fill", group: .guess,
                  status: .keys(["missionguess.\(Store.key(.now))"])) { AnyView(MissionGame()) },
        GameEntry(title: "Колода ночи", subtitle: "Рядом: 30 карт", icon: "rectangle.stack.fill", group: .act) { AnyView(DeckGame()) },
        GameEntry(title: "Сценарий ночи", subtitle: "Соберите ночь", icon: "moon.stars.fill", group: .act,
                  status: .round("night", count: Games.night.count)) { AnyView(NightGame()) },
        GameEntry(title: "Кубики страсти", subtitle: "Действие + место", icon: "dice.fill", group: .act) { AnyView(DiceGame()) },
        GameEntry(title: "Карта желаний", subtitle: "Где приятнее", icon: "map.fill", group: .act) { AnyView(WishMapGame()) },
        GameEntry(title: "Задание на вечер", subtitle: "Новое каждый день", icon: "moon.haze.fill", group: .act) { AnyView(EveningTaskGame()) },
        GameEntry(title: "Горячо — холодно", subtitle: "Найди место", icon: "thermometer.sun.fill", group: .act,
                  status: GameStatus.hotCold(rows)) { AnyView(HotColdGame()) },
        GameEntry(title: "Купоны", subtitle: "Подари и погаси", icon: "ticket.fill", group: .act,
                  status: GameStatus.coupons(rows)) { AnyView(CouponGame()) },
        GameEntry(title: "Тизер дня", subtitle: "Намёк на вечер", icon: "sparkles", group: .act,
                  status: GameStatus.tease) { AnyView(TeaseGame()) },
        GameEntry(title: "Таймер", subtitle: "Задание на время", icon: "timer", group: .act) { AnyView(TimerGame()) },
        GameEntry(title: "Мемори страсти", subtitle: "Пара — действие", icon: "heart.square.fill", group: .act,
                  status: Duo.status("play_memo", rows, body: "adult") { Duo.Memo.result($0, rows) }) { AnyView(MemoGame(adult: true)) },
        GameEntry(title: "Сапёр-соблазн", subtitle: "Мина — задание", icon: "flame", group: .act,
                  status: Duo.status("play_mines", rows, body: "adult") { Duo.Mines.result($0, rows) }) { AnyView(MinesGame(adult: true)) },
        GameEntry(title: "Камень, ножницы, бумага", subtitle: "На раздевание", icon: "hand.raised.fingers.spread.fill", group: .act,
                  status: HotGames.rpsStatus(rows)) { AnyView(RPSGame()) },
        GameEntry(title: "Угадай мою фантазию", subtitle: "20 вопросов", icon: "questionmark.bubble.fill", group: .guess,
                  status: HotGames.fantasyStatus(rows)) { AnyView(FantasyGame()) },
        GameEntry(title: "Твистер в постели", subtitle: "Рядом: крути стрелку", icon: "arrow.triangle.2.circlepath.circle.fill", group: .act) { AnyView(TwisterGame()) },
        GameEntry(title: "Горячая бомба", subtitle: "Рядом: передавай телефон", icon: "timer.circle.fill", group: .act) { AnyView(BombGame()) },
        GameEntry(title: "Путь страсти", subtitle: "Кубик и горячие задания", icon: "flame.circle.fill", group: .act,
                  status: Duo.status("play_path", rows, body: "adult") { Duo.Path.result($0, rows) }) { AnyView(PathGame(adult: true)) },
        GameEntry(title: "Флирт", subtitle: "Горячие кнопки", icon: "flame.fill", group: .act) { AnyView(FlirtGame()) },
        GameEntry(title: "Колесо фортуны", subtitle: "Крути и выполняй", icon: "circle.dashed", group: .act) { AnyView(WheelGame()) },
        GameEntry(title: "Хотим попробовать", subtitle: "Общий список", icon: "list.star", group: .talk) { AnyView(TryListGame()) },
        GameEntry(title: "Границы", subtitle: "И стоп-слово", icon: "hand.raised.square.fill", group: .talk) { AnyView(LimitsGame()) },
        GameEntry(title: "Фанты", subtitle: "Задай или торгуйся", icon: "envelope.open.badge.clock", group: .act) { AnyView(ForfeitGame()) },
        GameEntry(title: "Покер на раздевание", subtitle: "Рядом: 5 карт", icon: "suit.spade.fill", group: .guess) { AnyView(PokerGame()) },
        GameEntry(title: "Квест-свидание", subtitle: "Шаг за шагом", icon: "map.circle.fill", group: .act) { AnyView(QuestGame()) },
        GameEntry(title: "Бинго ночи", subtitle: "Своя карта 4×4", icon: "square.grid.4x3.fill", group: .act) { AnyView(BingoGame()) },
        GameEntry(title: "Дневник ночей", subtitle: "Звёзды, теги, заметки", icon: "book.closed.fill", group: .tell) { AnyView(DiaryGame()) },
    ]
}

func gameSection(_ title: String, _ icon: String) -> some View {
    Label(title, systemImage: icon).font(.title3.bold()).foregroundStyle(Color.love)
        .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 6)
}

/// Сетка плиток в две колонки. Открытая игра запоминается для «Продолжить».
struct GameTiles: View {
    let list: [GameEntry]
    @AppStorage("games.last", store: Store.defaults) private var lastGame = ""

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(list, id: \.title) { entry in
                NavigationLink { entry.screen() } label: { GameTile(entry: entry) }
                    .buttonStyle(CuteButtonStyle())
                    .simultaneousGesture(TapGesture().onEnded { lastGame = entry.title })
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel([entry.title, entry.subtitle, entry.status?.label].compactMap { $0 }.joined(separator: ", "))
            }
        }
    }
}

/// Плитка игры: у всех одна высота, иконка в кружке, справа значок «что ждёт тебя».
private struct GameTile: View {
    let entry: GameEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .top, spacing: 4) {
                Image(systemName: entry.icon).font(.title3.weight(.semibold)).foregroundStyle(Color.onLove)
                    .frame(width: 40, height: 40)
                    .background(Theme.current.gradient, in: Circle())
                Spacer(minLength: 0)
                if let status = entry.status { StatusBadge(status: status) }
            }
            Spacer(minLength: 0)
            Text(entry.title).font(.subheadline.weight(.bold))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
            Text(entry.subtitle).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 118, maxHeight: .infinity, alignment: .leading)
    }
}

/// Широкая карточка «Продолжить» — последняя открытая игра, одним нажатием.
private struct ContinueCard: View {
    let entry: GameEntry

    var body: some View {
        NavigationLink { entry.screen() } label: {
            HStack(spacing: 12) {
                Image(systemName: entry.icon).font(.title3.weight(.semibold)).foregroundStyle(Color.onLove)
                    .frame(width: 44, height: 44)
                    .background(Theme.current.gradient, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Продолжить").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                    Text(entry.title).font(.headline).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                if let status = entry.status { StatusBadge(status: status) }
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(CuteButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Продолжить: \(entry.title)" + (entry.status.map { ", \($0.label)" } ?? ""))
    }
}

/// Цвета комнаты 18+: всегда тёмная, винная, с тёплым свечением сверху.
private enum Room {
    static let top = Color(red: 0.20, green: 0.04, blue: 0.11)
    static let bottom = Color(red: 0.06, green: 0.01, blue: 0.04)
    static var backdrop: some View {
        ZStack {
            LinearGradient(colors: [top, bottom], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color.love.opacity(0.35), .clear], center: .top, startRadius: 0, endRadius: 420)
        }
    }
}

/// Вход в комнату 18+ на вкладке «Игры».
private struct AdultRoomCard: View {
    let entries: [GameEntry]

    var body: some View {
        let waiting = entries.filter { $0.status?.needsYou == true }.count
        NavigationLink { AdultRoom() } label: {
            HStack(spacing: 14) {
                Image(systemName: "flame.fill").font(.title2).foregroundStyle(Color.love)
                    .frame(width: 52, height: 52)
                    .background(.white.opacity(0.08), in: Circle())
                VStack(alignment: .leading, spacing: 4) {
                    Text("Комната 18+").font(.title3.bold())
                    Text(verbatim: "\(entries.count) \(Together.word(entries.count, "игра", "игры", "игр")) только для вас двоих").font(.subheadline).foregroundStyle(.white.opacity(0.7))
                }
                Spacer(minLength: 0)
                if waiting > 0 { StatusBadge(status: .waiting(waiting)) }
                Image(systemName: "chevron.right").font(.footnote.weight(.bold)).foregroundStyle(.white.opacity(0.6))
            }
            .foregroundStyle(.white)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Room.backdrop)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: Room.bottom.opacity(0.4), radius: 14, y: 6)
        }
        .buttonStyle(.plain)
        .padding(.top, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Комната 18+, \(entries.count) \(Together.word(entries.count, "игра", "игры", "игр"))" + (waiting > 0 ? ", ждут ответа: \(waiting)" : ""))
    }
}

/// Отдельная тёмная «комната» с 18+ играми: узнать друг друга и действовать.
private struct AdultRoom: View {
    @State private var version = 0
    @State private var entering = true
    @State private var rows: [PairSpace.Item] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                let _ = version
                let list = adultEntries(rows: rows)
                Text("Только для вас двоих. Ответы партнёра откроются после твоих.")
                    .font(.subheadline).foregroundStyle(.white.opacity(0.7))
                if Games.adultUnlocked { WantSlider(version: version) }
                let waiting = list.filter { $0.status?.needsYou == true }
                if !waiting.isEmpty {
                    gameSection("Ждут тебя", "bell.badge.fill")
                    GameTiles(list: waiting)
                }
                gameSection("Быстрый выбор", "hand.tap.fill")
                GameTiles(list: list.filter { $0.group == .talk })
                gameSection("Угадай партнёра", "questionmark.bubble.fill")
                GameTiles(list: list.filter { $0.group == .guess })
                gameSection("Расскажи словами", "text.bubble.fill")
                GameTiles(list: list.filter { $0.group == .tell })
                gameSection("Действовать", "flame.fill")
                GameTiles(list: list.filter { $0.group == .act })
            }
            .padding()
        }
        .themed()
        .environment(\.colorScheme, .dark)
        .overlay { if entering { RoomEntrance().onDisappear { entering = false } } }
        .onAppear {
            // Всё внутри комнаты (и игры) — в тёмно-винной теме с угольками.
            Theme.roomOpen = true
            Theme.roomMode = true
            version += 1
        }
        .navigationTitle("Комната 18+")
        .toolbarColorScheme(.dark, for: .navigationBar)
        .task {
            while !Task.isCancelled {
                if let fresh = await Games.refresh() { rows = fresh }
                version += 1
                do { try await Task.sleep(for: .seconds(8)) } catch { break }
            }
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

/// Понятный текст ошибки вместо системного и повтор последнего действия (v23).
enum Oops {
    /// Что повторить по кнопке «Попробовать ещё»; ставится там, где ошибка случилась.
    @MainActor static var retry: (() -> Void)?

    static func text(_ error: Error) -> String {
        // Свои понятные подсказки («Сначала подключитесь…») показываем как есть, техническое — нет.
        if let failure = error as? Cloud.Failure, let text = failure.errorDescription, !text.hasPrefix("Сервер ответил") { return text }
        if let failure = error as? AccountAPI.Failure, let text = failure.errorDescription { return text }
        switch (error as? URLError)?.code {
        case .notConnectedToInternet?, .networkConnectionLost?, .dataNotAllowed?:
            return "Нет интернета. Проверь Wi-Fi или мобильную сеть и попробуй ещё раз."
        case .timedOut?, .cannotConnectToHost?, .cannotFindHost?:
            return "Сервер долго не отвечает. Подожди немного и попробуй ещё раз."
        default:
            return "Не получилось связаться с сервером. Попробуй ещё раз чуть позже."
        }
    }
}

/// Отправка ответа с ошибкой в алерте — общая для мини-игр.
struct Sender: ViewModifier {
    @Binding var error: String?

    func body(content: Content) -> some View {
        content.alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            if Oops.retry != nil {
                Button("Попробовать ещё") { let again = Oops.retry; Oops.retry = nil; again?() }
            }
            Button("Закрыть", role: .cancel) { Oops.retry = nil }
        } message: { Text(error ?? "") }
    }
}

func choice(_ title: String, picked: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
        Text(verbatim: title).font(.headline).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 40, maxHeight: .infinity)
    }
    .buttonStyle(CuteButtonStyle(filled: picked))
    .animation(.snappy(duration: 0.2), value: picked)
    .sensoryFeedback(.selection, trigger: picked)
}

func verdict(_ match: Bool, yes: String, no: String) -> some View {
    Text(match ? yes : no)
        .font(.headline)
        .multilineTextAlignment(.center)
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color.love.opacity(0.15), in: Capsule())
        .modifier(FlipIn())  // ответ партнёра открывается переворотом
        .overlay { if match { Confetti(count: 45).frame(width: 340, height: 420).allowsHitTesting(false) } }
}

// MARK: - Кто из нас?

struct WhoGame: View {
    var title = "Кто из нас?"
    var list = Games.who
    var kind = "who"  // вид записи и начало ключа ответа

    var body: some View {
        RoundGame(title: title, subtitle: "Голосуете оба — совпадёт ли?", icon: "person.2.fill",
                  section: kind, kind: kind, count: list.count, adult: kind != "who",
                  match: { n, m, p in (m == "me") == (p == "you") ? list[n] : nil }) { n, mine, partner, send in
            Text(list[n]).font(.title3.bold()).multilineTextAlignment(.center)
            ChoiceRow {
                choice("Я", picked: mine == "me") { send("me") }
                choice(Thoughts.pronoun, picked: mine == "you") { send("you") }
            }
            // partner "me" — партнёр назвал себя, это совпадает с моим «ты».
            partnerLine(mine: mine, partner: partner, match: (mine == "me") == (partner == "you"),
                        shown: "\(Thoughts.pronoun) выбрал(а): \(partner == "me" ? "себя" : "тебя")")
        }
    }
}

// MARK: - Это или то

struct ThisOrThatGame: View {
    var body: some View {
        RoundGame(title: "Это или то", subtitle: "Быстрый выбор из двух", icon: "arrow.left.arrow.right",
                  section: "tot", kind: "tot", count: Games.thisOrThat.count,
                  match: { n, m, p in m == p ? (m == "0" ? Games.thisOrThat[n].0 : Games.thisOrThat[n].1) : nil }) { n, mine, partner, send in
            let pair = Games.thisOrThat[n]
            ChoiceRow {
                choice(pair.0, picked: mine == "0") { send("0") }
                Text("или").font(.subheadline.weight(.bold)).foregroundStyle(.secondary)
                choice(pair.1, picked: mine == "1") { send("1") }
            }
            partnerLine(mine: mine, partner: partner, match: mine == partner,
                        shown: "\(Thoughts.pronoun) выбрал(а) «\(partner == "0" ? pair.0 : pair.1)»")
        }
    }
}

// MARK: - Угадай ответ

/// Сначала отвечаешь про себя, потом угадываешь ответ партнёра. Хранится как «мой:угадал».
struct GuessGame: View {
    var title = "Угадай ответ"
    var list = Games.guesses  // у каждого вопроса ровно 4 варианта
    var kind = "guess"

    var body: some View {
        RoundGame(title: title, subtitle: "Ответь про себя и угадай партнёра", icon: "questionmark.bubble.fill",
                  section: kind, kind: kind, count: list.count, adult: kind != "guess") { n, mine, partner, send in
            GuessCard(g: list[n], mine: GuessCard.parse(mine), partner: GuessCard.parse(partner), send: send)
        }
    }
}

struct GuessCard: View {
    let g: Games.Guess
    let mine: (own: Int, guess: Int)?
    let partner: (own: Int, guess: Int)?
    let send: (String) -> Void
    @State private var own: Int?
    @State private var editing = false

    static func parse(_ value: String?) -> (own: Int, guess: Int)? {
        let parts = (value ?? "").split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2, parts.allSatisfy({ (0..<4).contains($0) }) else { return nil }
        return (parts[0], parts[1])
    }

    var body: some View {
        Text(g.question).font(.title3.bold()).multilineTextAlignment(.center)
        if let mine, !editing {
            Text("Ты: «\(g.options[mine.own])», угадываешь «\(g.options[mine.guess])»")
                .font(.subheadline).multilineTextAlignment(.center)
            if let partner {
                verdict(mine.guess == partner.own, yes: "Ты угадал(а) 🎯", no: "Мимо: \(Thoughts.pronoun) — «\(g.options[partner.own])»")
                verdict(partner.guess == mine.own, yes: "\(Thoughts.pronoun) угадал(а) тебя 💞", no: "\(Thoughts.pronoun) думал(а): «\(g.options[partner.guess])»")
            } else {
                Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
            }
            Button { editing = true; own = nil } label: { Label("Изменить ответ", systemImage: "pencil").wideButton() }
                .buttonStyle(CuteButtonStyle())
        } else {
            Text(own == nil ? "Сначала ответь про себя" : "А что ответит \(Thoughts.pronoun)?")
                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            ForEach(g.options.indices, id: \.self) { o in
                choice(g.options[o], picked: own == o) {
                    if let own { send("\(own):\(o)"); editing = false } else { own = o }
                }
            }
        }
    }
}

// MARK: - Что выберешь? 🔥

struct HotPickGame: View {
    var body: some View {
        RoundGame(title: "Что выберешь?", subtitle: "Варианты ответа — увидишь выбор партнёра", icon: "flame.circle.fill",
                  section: "hot", kind: "hot", count: Games.hotPicks.count, adult: true, matchTitle: "Вы выбрали одно и то же 🔥",
                  match: { n, m, p in m == p ? "\(Games.hotPicks[n].question) — \(Int(m).map { Games.hotPicks[n].options[$0] } ?? "")" : nil }) { n, mine, partner, send in
            let q = Games.hotPicks[n]
            Text(q.question).font(.title3.bold()).multilineTextAlignment(.center)
            ForEach(q.options.indices, id: \.self) { o in
                choice(q.options[o], picked: mine == String(o)) { send(String(o)) }
            }
            partnerLine(mine: mine, partner: partner, match: mine == partner,
                        shown: "\(Thoughts.pronoun) выбрал(а): «\(Int(partner ?? "").flatMap { q.options.indices.contains($0) ? q.options[$0] : nil } ?? "—")»")
        }
    }
}

// MARK: - Да, нет, может быть 🔥

private let yesNoMaybe = [("yes", "Да 🔥"), ("maybe", "Может быть 🤔"), ("no", "Нет 🙅")]

struct YesNoMaybeGame: View {
    var body: some View {
        RoundGame(title: "Да, нет, может быть", subtitle: "Фантазии 18+: что интересно обоим", icon: "hand.thumbsup.fill",
                  section: "ynm", kind: "ynm", count: Games.fantasies.count, adult: true, matchTitle: "Интересно вам обоим 💞",
                  match: { n, m, p in m != "no" && p != "no" ? Games.fantasies[n] : nil }) { n, mine, partner, send in
            Text(Games.fantasies[n]).font(.title3.bold()).multilineTextAlignment(.center)
            ForEach(yesNoMaybe, id: \.0) { option in
                choice(option.1, picked: mine == option.0) { send(option.0) }
            }
            partnerLine(mine: mine, partner: partner, match: mine == partner,
                        shown: "\(Thoughts.pronoun): \(yesNoMaybe.first { $0.0 == partner }?.1 ?? "—")")
        }
    }
}

// MARK: - Я никогда не… 🔥

struct NeverGame: View {
    var body: some View {
        RoundGame(title: "Я никогда не…", subtitle: "Было или не было? Честно!", icon: "hand.raised.fill",
                  section: "never", kind: "never", count: Games.never.count, adult: true, matchTitle: "Было у вас обоих 😏",
                  match: { n, m, p in m == "yes" && p == "yes" ? Games.never[n] : nil }) { n, mine, partner, send in
            Text(Games.never[n] + "…").font(.title3.bold()).multilineTextAlignment(.center)
            ChoiceRow {
                choice("Было 😏", picked: mine == "yes") { send("yes") }
                choice("Не было 🙈", picked: mine == "no") { send("no") }
            }
            partnerLine(mine: mine, partner: partner, match: mine == partner,
                        shown: "\(Thoughts.pronoun): \(partner == "yes" ? "было 😏" : "не было 🙈")")
        }
    }
}

// MARK: - Насколько хочешь? 1–10

struct RateGame: View {
    var body: some View {
        RoundGame(title: "Насколько хочешь?", subtitle: "Оцени от 1 до 10", icon: "thermometer.high",
                  section: "rate", kind: "rate", count: Games.rate.count, adult: true, matchTitle: "Вы оба хотите (8+) 🔥",
                  match: { n, m, p in (Int(m) ?? 0) >= 8 && (Int(p) ?? 0) >= 8 ? "\(Games.rate[n]) — \(m) и \(p)" : nil }) { n, mine, partner, send in
            Text(Games.rate[n]).font(.title3.bold()).multilineTextAlignment(.center)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(1...10, id: \.self) { v in
                    choice("\(v)", picked: mine == "\(v)") { send("\(v)") }
                }
            }
            partnerLine(mine: mine, partner: partner, match: mine == partner,
                        shown: "\(Thoughts.pronoun): \(partner ?? "—") из 10")
        }
    }
}

// MARK: - Сценарий ночи 🌙

struct NightGame: View {
    var body: some View {
        RoundGame(title: "Сценарий ночи", subtitle: "Собери ночь — совпадения станут общим планом", icon: "moon.stars.fill",
                  section: "night", kind: "night", count: Games.night.count, adult: true, matchTitle: "Ваш общий сценарий 🔥",
                  match: { n, m, p in m == p ? "\(Games.night[n].0) \(Int(m).map { Games.night[n].1[$0] } ?? "")" : nil }) { n, mine, partner, send in
            let step = Games.night[n]
            Text(step.0).font(.title3.bold())
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(step.1.indices, id: \.self) { o in
                    choice(step.1[o], picked: mine == String(o)) { send(String(o)) }
                }
            }
            partnerLine(mine: mine, partner: partner, match: mine == partner,
                        shown: "\(Thoughts.pronoun) выбрал(а): «\(Int(partner ?? "").flatMap { step.1.indices.contains($0) ? step.1[$0] : nil } ?? "—")»")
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
    @State private var editing: PairSpace.Item?
    @State private var editText = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                GameHeader(title: "Правда или действие", subtitle: "\(Games.hotTruths.count) жарких правд и \(Games.hotDares.count) действий", icon: "flame.fill")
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
                .foregroundStyle(Color.onLove)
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
                ChoiceRow {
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
                ResetButton(section: "truth", label: "Очистить историю") { Task { await load() } }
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
        .alert("Изменить ответ", isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            TextField("Твой ответ", text: $editText)
            Button("Сохранить") { if let item = editing { save(item) } }
            Button("Отмена", role: .cancel) {}
        } message: { Text(editing?.title ?? "") }
    }

    @ViewBuilder private var history: some View {
        let cut = Games.cutoff("truth", rows)
        let items = rows.filter { ($0.kind == "play_truth" || $0.kind == "play_dare") && $0.created_ms > cut }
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
                        if item.mine && item.kind == "play_truth" {
                            Button { editText = item.body; editing = item } label: {
                                Label("Изменить ответ", systemImage: "pencil").font(.caption.weight(.bold))
                            }
                            .buttonStyle(.borderless).tint(Color.love)
                        }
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
                                         body: String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(3000)), pair: pair)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                answer = ""
                card = nil
                await load()
            } catch { self.error = Oops.text(error) }
        }
    }

    /// Та же запись (тот же id) — сервер просто обновит ответ.
    private func save(_ item: PairSpace.Item) {
        guard let pair = store.pair else { return }
        let text = editText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        Task {
            do {
                try await PairSpace.send("play_truth", title: item.title, body: String(text.prefix(3000)), id: item.id, pair: pair)
                await load()
            } catch {
                Oops.retry = { save(item) }
                self.error = Oops.text(error)
            }
        }
    }

    private func load() async {
        guard let pair = store.pair, let fresh = try? await PairSpace.list("play", pair: pair) else { return }
        rows = fresh
    }
}

