import SwiftUI

/// v37, «Комната 18+»: морской бой на раздевание (`play_seax` body = strip), мемори страсти и сапёр-соблазн
/// (`play_memo`/`play_mines` body = adult, см. `DuoGames.swift`), «Камень, ножницы, бумага» (`play_rps` + `play_rpsmove` title = r/p/s),
/// «Угадай мою фантазию» (`play_fant` title = фантазия, создатель загадывает; `play_fantq` title = вопрос, `play_fanta` body = id вопроса,
/// title = yes/no/almost; `play_fantguess` title = догадка; `play_fantverdict` title = yes/no), твистер и бомба — только на телефоне.
enum HotGames {
    static let mineTasks = [
        "Минуту гладь себя там, где покажет партнёр.", "Признайся, когда в последний раз трогал(а) себя.", "Массаж плеч 3 минуты.", "Шепни партнёру фантазию.",
        "Поцелуй, куда скажет партнёр.", "Пришли фото с намёком.", "Минуту целуй партнёра без рук.", "Расскажи, что хочешь сегодня ночью.",
        "Полминуты ласкай партнёра через бельё.", "Укуси партнёра за мочку уха.",
        "Поцелуй партнёра в колено.",
        "Партнёр выбирает, какую вещь снять с тебя.",
        "Поцелуй партнёра в плечо.",
        "Поцелуй партнёра в ключицу.",
        "30 секунд гладь партнёра по спине.",
        "Погладь партнёра по волосам и шепни комплимент.",
        "Посмотри партнёру в глаза и прикуси губу.",
        "Расскажи, что на тебе из белья.",
        "Поцелуй партнёра в живот.",
        "Сними часы или украшение — до конца игры.",
        "Назови место, где хочешь свидание вдвоём.",
        "Расстегни одну пуговицу.",
        "Медленно проведи пальцем по губам партнёра.",
        "Обними партнёра сзади на минуту.",
        "Поцелуй партнёра в нос и в губы.",
        "Поцелуй партнёра за ухом.",
        "Сделай комплимент телу партнёра.",
        "Массаж шеи — минуту.",
        "Расскажи, что хочешь на завтрак после ночи.",
        "Нежно укуси партнёра за плечо.",
        "Сегодня не трогай себя без разрешения партнёра.",
        "Расскажи, какой рукой и как ласкаешь себя.",
    ]

    static let seaForfeits = [1: "Сними одну вещь", 2: "Сними вещь — или поцелуй, куда скажет партнёр",
                              3: "Массаж 5 минут там, где попросит партнёр", 4: "Партнёр выбирает любое желание"]

    // MARK: Камень, ножницы, бумага

    static let wins = 5
    static let signs = ["r": "✊", "s": "✌️", "p": "✋"]

    struct RPS {
        var a: [String] = []  // выборы создателя
        var b: [String] = []
        var score = [0, 0]
        var winner: Bool?
        var rounds: Int { min(a.count, b.count) }
        var over: Bool { winner != nil }
    }

    static func beats(_ x: String, _ y: String) -> Bool { [("r", "s"), ("s", "p"), ("p", "r")].contains { $0 == (x, y) } }

    static func rps(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> RPS {
        var s = RPS()
        for move in TurnPlay.moves("play_rpsmove", of: game, in: rows) where signs[move.title] != nil && !s.over {
            let creator = move.mine == game.mine
            // Выбор в следующий раунд — только когда этот уже закрыт: вперёд на один ход, не больше.
            if creator { guard s.a.count <= s.b.count else { continue }; s.a.append(move.title) }
            else { guard s.b.count <= s.a.count else { continue }; s.b.append(move.title) }
            guard s.a.count == s.b.count, let x = s.a.last, let y = s.b.last else { continue }
            if beats(x, y) { s.score[0] += 1 } else if beats(y, x) { s.score[1] += 1 }
            if s.score[0] == wins { s.winner = true } else if s.score[1] == wins { s.winner = false }
        }
        return s
    }

    static func rpsStatus(_ rows: [PairSpace.Item]) -> GameStatus? {
        guard let game = TurnPlay.latest("play_rps", in: rows) else { return nil }
        let s = rps(game, rows)
        let mine = game.mine ? s.a.count : s.b.count
        return !s.over && mine == s.rounds ? .yourTurn("Твой ход") : nil
    }

    // MARK: Угадай фантазию

    static let maxQuestions = 20

    struct Fantasy {
        var questions: [(item: PairSpace.Item, answer: String?)] = []
        var guess: String?
        var verdict: Bool?
        var pending: Bool { questions.contains { $0.answer == nil } }
        var over: Bool { verdict != nil }
    }

    static func fantasy(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> Fantasy {
        let id = game.id.uuidString
        let fromGuesser = rows.filter { $0.mine != game.mine }
        let fromWriter = rows.filter { $0.mine == game.mine }
        var f = Fantasy()
        let asked = fromGuesser.filter { $0.kind == "play_fantq" && $0.body == id }.sorted { $0.created_ms < $1.created_ms }.prefix(maxQuestions)
        f.questions = asked.map { q in (q, fromWriter.last { $0.kind == "play_fanta" && $0.body == q.id.uuidString }?.title) }
        f.guess = fromGuesser.first { $0.kind == "play_fantguess" && $0.body == id }?.title
        if f.guess != nil {
            f.verdict = fromWriter.last { $0.kind == "play_fantverdict" && $0.body == id }.map { $0.title == "yes" }
        }
        return f
    }

    static func fantasyStatus(_ rows: [PairSpace.Item]) -> GameStatus? {
        guard let game = TurnPlay.latest("play_fant", in: rows) else { return nil }
        let f = fantasy(game, rows)
        guard !f.over else { return nil }
        if game.mine { return f.pending || f.guess != nil ? .yourTurn("Ответь") : nil }
        return !f.pending && f.guess == nil ? .yourTurn("Твой вопрос") : nil
    }

    // MARK: Твистер и бомба

    static let limbs = ["✋ Правая рука", "🤚 Левая рука", "💋 Губы", "👃 Кончик носа", "🦶 Правая нога", "🦶 Левая нога", "☝️ Один палец"]
    static let spots = ["шея", "бедро", "живот", "спина", "ключица", "поясница", "ухо", "грудь", "колено", "ладонь", "плечо", "ягодица"]

    static let bombQuestions = [
        "Когда ты в последний раз ласкал(а) себя?", "Правая или левая — какая рука опытнее?", "Какая твоя самая смелая фантазия?",
        "Что ты вспоминаешь о нашей лучшей ночи?", "Какое бельё ты хочешь на мне увидеть?", "Что бы ты сделал(а), если бы мы были одни прямо сейчас?",
        "Какое место в доме ещё не опробовано?", "Одним словом: какая твоя мастурбация?", "Какой звук от меня тебя заводит?",
        "Утро или ночь — когда тебе больше хочется?", "Что ты хочешь попробовать в этом месяце?", "Какую часть моего тела ты любишь больше всего?",
        "Тебе нравится, когда я командую?", "Назови три слова, которые тебя заводят.", "Где самое необычное место, о котором ты думал(а)?",
        "Что тебе снилось про нас?", "Какой мой взгляд тебя сводит с ума?", "Хочешь повязку на глаза — на себе или на мне?",
        "Что я должен(на) надеть сегодня вечером?", "Кто из нас лучше владеет твоим телом: ты или я?", "Что тебя смущает, но хочется?",
        "Назови место, где ты никогда не решишься трогать себя.", "Какую позу ты хочешь повторить?", "Что бы ты мне шепнул(а) прямо сейчас?",
        "Если бы у тебя была одна ночь-желание — какая?",
        "Сколько ты продержишься, если я начну раздеваться?",
        "Что ты сделаешь, если я сяду тебе на колени прямо сейчас?",
        "Где ты хочешь, чтобы мы оказались через час?",
        "Какую мою фотографию ты хотел(а) бы получить сегодня?",
        "Какое твоё самое смелое желание на эти выходные?",
        "Какой поцелуй тебя заводит больше: нежный или жадный?",
        "Что ты подумал(а), когда впервые меня увидел(а)?",
        "Какую позу ты выберешь сегодня?",
        "Куда ты меня поцелуешь, если я закрою глаза?",
        "Какая часть меня сейчас нравится тебе больше всего?",
        "Сегодня ты хочешь командовать или подчиняться?",
        "Какой твой самый тайный комплимент мне?",
        "Чего ты хочешь сразу после этой игры?",
        "Сколько вещей на тебе сейчас?",
        "Где на твоём теле самая нежная кожа?",
        "Назови три предмета, которые помогают тебе наедине с собой.",
        "Сколько раз в месяц ты ласкаешь себя? Отвечай быстро.",
        "Свет, плед или музыка — без чего ты не ласкаешь себя?",
        "Что бы ты сделал(а), если бы я сейчас положил(а) руку тебе на бельё?",
    ]
    static let bombTasks = [
        "Сними одну вещь.", "Поцелуй партнёра туда, куда он(а) скажет.", "Массаж 5 минут — где попросит партнёр.",
        "Станцуй для партнёра 30 секунд.", "Минута поцелуев без рук.", "Выполни любое желание партнёра (в пределах «Границ»).",
        "Шепни партнёру, что сделаешь с ним(ней) сегодня.", "Разреши партнёру снять с тебя одну вещь зубами.",
        "Поцелуй партнёра в шею 10 секунд.",
        "Сядь партнёру на колени до следующего раунда.",
        "Расстегни на партнёре одну застёжку.",
        "Признайся в самой горячей мысли за сегодня.",
        "Позволь партнёру поцеловать тебя куда угодно.",
        "Массаж плеч партнёру, пока идёт следующий раунд.",
        "Прошепчи партнёру, где хочешь его(её) губы.",
        "Сними одну вещь — или выполни желание партнёра.",
        "Гладь себя по внутренней стороне бедра до следующего раунда.",
        "Держи ладонь партнёра у себя между ног целый раунд, не двигаясь.",
        "Покажи на пальцах партнёра, в каком ритме любишь.",
    ]

    static func check() {
        assert(beats("r", "s") && beats("s", "p") && beats("p", "r") && !beats("r", "r") && !beats("s", "r"))
        assert(Set(signs.keys) == ["r", "s", "p"] && seaForfeits.keys.sorted() == [1, 2, 3, 4])
    }

    // MARK: Морской бой на раздевание

    struct SeaStripCard: View {
        let state: Sea.State

        var body: some View {
            let mine = sunk(0), theirs = sunk(1)
            VStack(alignment: .leading, spacing: 8) {
                Label("На раздевание", systemImage: "flame.fill").font(.headline).foregroundStyle(Color.love)
                if mine.isEmpty && theirs.isEmpty {
                    Text("Потопили твой корабль — ты выполняешь фант. Чем больше корабль, тем смелее.").font(.subheadline).foregroundStyle(.secondary)
                }
                ForEach(Array(mine.enumerated()), id: \.offset) { _, size in
                    Text(verbatim: "🔥 Тебе (корабль на \(size)): \(HotGames.seaForfeits[size] ?? "")").font(.subheadline)
                }
                ForEach(Array(theirs.enumerated()), id: \.offset) { _, size in
                    Text(verbatim: "😏 \(Thoughts.pronoun) (корабль на \(size)): \(HotGames.seaForfeits[size] ?? "")").font(.subheadline)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }

        /// Потопленные корабли игрока p (0 — мои): по ним стрелял соперник.
        private func sunk(_ p: Int) -> [Int] {
            let shots = state.fire[1 - p]
            return state.boards[p]?.ships.filter { ship in ship.allSatisfy { shots[$0] == .hit } }.map { $0.count } ?? []
        }
    }
}

// MARK: - Камень, ножницы, бумага на раздевание

struct RPSGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?

    var body: some View {
        TurnScreen(title: "Камень, ножницы, бумага", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Камень, ножницы, бумага", subtitle: "Выбираете одновременно. Проиграл раунд — снимаешь вещь. До \(HotGames.wins) побед",
                           icon: "hand.raised.fingers.spread.fill")
                if let game = TurnPlay.latest("play_rps", in: rows) {
                    play(game, HotGames.rps(game, rows))
                } else {
                    EmptyState(icon: "hand.raised.fingers.spread", text: "Начни игру — выбор партнёра скрыт, пока не выберете оба.")
                    newGame
                }
                ResetButton(section: "rps", label: "Очистить игры")
            }
        }
        .task { HotGames.check() }
    }

    @ViewBuilder private func play(_ game: PairSpace.Item, _ s: HotGames.RPS) -> some View {
        let me = game.mine ? 0 : 1
        let mine = game.mine ? s.a : s.b, theirs = game.mine ? s.b : s.a
        VStack(spacing: 14) {
            Text(verbatim: "Ты \(s.score[me]) — \(s.score[1 - me]) \(Thoughts.pronoun)")
                .font(.title2.bold()).contentTransition(.numericText()).animation(.snappy, value: s.score)
            if s.rounds > 0 {
                let x = mine[s.rounds - 1], y = theirs[s.rounds - 1]
                let line = HotGames.beats(x, y) ? "Ты выиграл(а) раунд — \(Thoughts.pronoun) снимает вещь 😏"
                    : HotGames.beats(y, x) ? "Раунд за \(Thoughts.pronoun) — снимай вещь 🔥" : "Ничья — переигрываем"
                VStack(spacing: 6) {
                    Text(verbatim: "\(HotGames.signs[x] ?? "") против \(HotGames.signs[y] ?? "")").font(.system(size: 44))
                    Text(verbatim: line).font(.headline).multilineTextAlignment(.center)
                }
                .modifier(FlipIn())
                .id(s.rounds)
            }
            if s.over {
                verdict(s.winner == game.mine, yes: "Ты победил(а)! 🎉", no: "\(Thoughts.pronoun) победил(а) 😏")
            } else if mine.count == s.rounds {
                Text("Твой выбор:").font(.subheadline).foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    ForEach(["r", "s", "p"], id: \.self) { sign in
                        Button {
                            act($rows, $error) { try await TurnPlay.send("play_rpsmove", title: sign, body: game.id.uuidString) }
                        } label: {
                            Text(verbatim: HotGames.signs[sign] ?? "").font(.system(size: 40)).frame(maxWidth: .infinity, minHeight: 70)
                        }
                        .buttonStyle(CuteButtonStyle())
                        .accessibilityLabel(["r": "Камень", "s": "Ножницы", "p": "Бумага"][sign] ?? "")
                    }
                }
            } else {
                Text(verbatim: "Ты выбрал(а) \(HotGames.signs[mine.last ?? ""] ?? ""). Ждём выбор: \(Thoughts.pronoun) 🤫")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .card()
        StakeCard(game: game, rows: $rows, error: $error, over: s.over, iWon: s.winner.map { $0 == game.mine })
        if s.over { newGame }
    }

    private var newGame: some View {
        Button { act($rows, $error) { try await TurnPlay.send("play_rps") } } label: {
            Label("Новая игра", systemImage: "plus").wideButton()
        }
        .buttonStyle(CuteButtonStyle(filled: true))
    }
}

// MARK: - Угадай мою фантазию

struct FantasyGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var draft = ""
    @State private var question = ""
    @State private var guess = ""

    private func trimmed(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        TurnScreen(title: "Угадай мою фантазию", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Угадай мою фантазию", subtitle: "Один загадывает, второй угадывает вопросами «да/нет» — до \(HotGames.maxQuestions)",
                           icon: "questionmark.bubble.fill")
                let game = TurnPlay.latest("play_fant", in: rows)
                if let game {
                    let f = HotGames.fantasy(game, rows)
                    if game.mine { writer(game, f) } else { guesser(game, f) }
                }
                if game == nil || game.map({ HotGames.fantasy($0, rows).over }) == true { create }
                ResetButton(section: "fant", label: "Очистить игры")
            }
        }
    }

    private var create: some View {
        VStack(spacing: 10) {
            Text("Загадай фантазию").font(.headline)
            TextField("Например: ночь в отеле с повязкой на глазах", text: $draft, axis: .vertical).lineLimit(1...4).cuteInput()
            Button {
                let text = String(trimmed(draft).prefix(1000))
                draft = ""
                act($rows, $error) { try await TurnPlay.send("play_fant", title: text) }
            } label: { Label("Загадать", systemImage: "lock.fill").wideButton() }
            .buttonStyle(CuteButtonStyle(filled: true))
            .disabled(trimmed(draft).isEmpty)
            Text("\(Thoughts.pronoun) не увидит текст, пока не угадает или не сдастся.").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func answerText(_ a: String?) -> String {
        switch a {
        case "yes": return "Да ✅"
        case "no": return "Нет ❌"
        case "almost": return "Почти 🤏"
        default: return "ждёт ответа…"
        }
    }

    private func questions(_ f: HotGames.Fantasy, canAnswer: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: "Вопросы: \(f.questions.count) из \(HotGames.maxQuestions)").font(.headline)
            ForEach(f.questions.indices, id: \.self) { i in
                let q = f.questions[i]
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: q.item.title).font(.subheadline.weight(.semibold))
                    if q.answer == nil && canAnswer {
                        HStack(spacing: 8) {
                            ForEach(["yes", "no", "almost"], id: \.self) { a in
                                Button(["yes": "Да", "no": "Нет", "almost": "Почти"][a] ?? a) {
                                    act($rows, $error) { try await TurnPlay.send("play_fanta", title: a, body: q.item.id.uuidString) }
                                }
                                .buttonStyle(CuteButtonStyle(filled: a == "yes"))
                            }
                        }
                    } else {
                        Text(verbatim: answerText(q.answer)).font(.caption.weight(.bold)).foregroundStyle(q.answer == nil ? Color.secondary : Color.love)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    @ViewBuilder private func writer(_ game: PairSpace.Item, _ f: HotGames.Fantasy) -> some View {
        VStack(spacing: 8) {
            Text("ТВОЯ ФАНТАЗИЯ").font(.caption.weight(.heavy)).opacity(0.85)
            Text(verbatim: game.title).font(.title3.bold()).multilineTextAlignment(.center)
        }
        .foregroundStyle(Color.onLove)
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        if let g = f.guess {
            VStack(spacing: 10) {
                Text(verbatim: "Догадка \(Thoughts.pronoun): «\(g)»").font(.headline).multilineTextAlignment(.center)
                if let v = f.verdict {
                    verdict(v, yes: "Угадал(а) — фантазия на вечер 🔥", no: "Не угадал(а) 🙈")
                } else {
                    HStack(spacing: 10) {
                        Button { judge(game, "yes") } label: { Text("Угадал(а)!").wideButton() }.buttonStyle(CuteButtonStyle(filled: true))
                        Button { judge(game, "no") } label: { Text("Мимо").wideButton() }.buttonStyle(CuteButtonStyle())
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .card()
        }
        if f.questions.isEmpty && f.guess == nil {
            EmptyState(icon: "hourglass", text: "Ждём первый вопрос от \(Thoughts.pronoun).")
        } else {
            questions(f, canAnswer: true)
        }
    }

    @ViewBuilder private func guesser(_ game: PairSpace.Item, _ f: HotGames.Fantasy) -> some View {
        if let v = f.verdict {
            VStack(spacing: 8) {
                verdict(v, yes: "Ты угадал(а)! 🔥", no: "Не угадал(а) 🙈")
                Text(verbatim: "Фантазия: «\(game.title)»").font(.title3.bold()).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .card()
        } else if let g = f.guess {
            Text(verbatim: "Твоя догадка: «\(g)». Ждём, что скажет \(Thoughts.pronoun)…")
                .font(.subheadline).multilineTextAlignment(.center).frame(maxWidth: .infinity).card()
        } else {
            VStack(spacing: 10) {
                Text(verbatim: "\(Thoughts.pronoun) загадал(а) фантазию 🤫").font(.headline)
                if f.pending {
                    Text("Ждём ответ на твой вопрос…").font(.subheadline).foregroundStyle(.secondary)
                } else if f.questions.count < HotGames.maxQuestions {
                    TextField("Вопрос «да/нет»: это в спальне?", text: $question).cuteInput()
                    Button {
                        let q = String(trimmed(question).prefix(1000))
                        question = ""
                        act($rows, $error) { try await TurnPlay.send("play_fantq", title: q, body: game.id.uuidString) }
                    } label: { Label("Спросить", systemImage: "questionmark").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(trimmed(question).isEmpty)
                }
                TextField("Твоя догадка — одна попытка", text: $guess).cuteInput()
                Button {
                    let g = String(trimmed(guess).prefix(1000))
                    guess = ""
                    act($rows, $error) { try await TurnPlay.send("play_fantguess", title: g, body: game.id.uuidString) }
                } label: { Label("Угадать", systemImage: "sparkles").wideButton() }
                .buttonStyle(CuteButtonStyle())
                .disabled(trimmed(guess).isEmpty)
            }
            .frame(maxWidth: .infinity)
            .card()
        }
        if !f.questions.isEmpty { questions(f, canAnswer: false) }
    }

    private func judge(_ game: PairSpace.Item, _ value: String) {
        act($rows, $error) { try await TurnPlay.send("play_fantverdict", title: value, body: game.id.uuidString) }
    }
}

// MARK: - Твистер в постели (рядом)

struct TwisterGame: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var angle = 0.0
    @State private var result: (limb: String, spot: String, mine: Bool)?
    @State private var myTurn = true

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "Твистер в постели", subtitle: "Крути по очереди и держи позу до следующего хода", icon: "arrow.triangle.2.circlepath.circle.fill")
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 80))
                        .foregroundStyle(Theme.current.gradient)
                        .rotationEffect(.degrees(angle))
                        .frame(height: 140)
                        .accessibilityHidden(true)
                    if let result {
                        VStack(spacing: 8) {
                            Text(verbatim: result.mine ? "ТВОЙ ХОД" : "ХОД: \(Thoughts.pronoun.uppercased())").font(.caption.weight(.heavy)).opacity(0.85)
                            Text(verbatim: "\(result.limb) → \(result.spot) \(result.mine ? "партнёра" : "твоё")")
                                .font(.title2.bold()).multilineTextAlignment(.center)
                        }
                        .foregroundStyle(Color.onLove)
                        .padding(18)
                        .frame(maxWidth: .infinity)
                        .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                        .id("\(result.limb)\(result.spot)\(angle)")
                    }
                    Button { spin() } label: {
                        Label(myTurn ? "Крутить — мой ход" : "Крутить — ход \(Thoughts.pronoun)", systemImage: "arrow.clockwise").wideButton()
                    }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    Text("Не держится — выбываешь из раунда и снимаешь вещь 😏").font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Твистер")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func spin() {
        let next = (limb: HotGames.limbs.randomElement() ?? "", spot: HotGames.spots.randomElement() ?? "", mine: myTurn)
        withAnimation(reduceMotion ? nil : .timingCurve(0.15, 0.8, 0.25, 1, duration: 1.2)) {
            angle += 720 + Double.random(in: 0..<360)
        }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.snappy.delay(reduceMotion ? 0 : 1.1)) { result = next }
        myTurn.toggle()
    }
}

// MARK: - Горячая бомба (рядом)

struct BombGame: View {
    @State private var running = false
    @State private var exploded = false
    @State private var deadline = Date.now
    @State private var question = 0
    @State private var holderMe = true
    @State private var task = ""
    @State private var pulse = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "Горячая бомба", subtitle: "Ответь на вопрос и передай телефон. У кого взорвётся — выполняет", icon: "timer.circle.fill")
                    VStack(spacing: 12) {
                        Text(verbatim: exploded ? "💥" : "💣").font(.system(size: 72))
                            .scaleEffect(running && pulse ? 1.12 : 1)
                            .animation(running ? .easeInOut(duration: 0.45).repeatForever(autoreverses: true) : .default, value: pulse)
                        if exploded {
                            Text(verbatim: "Взорвалось у: \(holderMe ? "тебя" : Thoughts.pronoun)!").font(.title3.bold())
                            Text(verbatim: task).font(.headline).multilineTextAlignment(.center)
                        } else if running {
                            Text(verbatim: "Отвечает: \(holderMe ? "ты" : Thoughts.pronoun)").font(.caption.weight(.heavy)).opacity(0.85)
                            Text(verbatim: HotGames.bombQuestions[question % HotGames.bombQuestions.count]).font(.title3.bold()).multilineTextAlignment(.center)
                        } else {
                            Text("Бомба взорвётся через 20–60 секунд — никто не знает когда.").font(.subheadline).multilineTextAlignment(.center)
                        }
                    }
                    .foregroundStyle(Color.onLove)
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 220)
                    .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    if running {
                        Button { pass() } label: { Label("Ответил(а) — передать", systemImage: "arrow.left.arrow.right").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                    } else {
                        Button { start() } label: { Label(exploded ? "Ещё раунд" : "Запустить бомбу", systemImage: "flame.fill").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                    }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Горячая бомба")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: running) {
            while running {
                do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
                if Date.now >= deadline {
                    task = HotGames.bombTasks.randomElement() ?? ""
                    exploded = true
                    running = false
                    UINotificationFeedbackGenerator().notificationOccurred(.error)
                }
            }
        }
    }

    private func start() {
        deadline = .now + Double.random(in: 20...60)
        question = Int.random(in: 0..<HotGames.bombQuestions.count)
        exploded = false
        running = true
        pulse = true
    }

    private func pass() {
        question += 1 + Int.random(in: 0..<4)
        holderMe.toggle()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}
