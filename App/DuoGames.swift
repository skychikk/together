import SwiftUI

/// v36, игры по очереди: «Точки и квадраты» (`play_dots` + `play_dotsmove` title = палочка 0…39),
/// «Мемори» (`play_memo` + `play_memomove` title = "a,b"), «Сапёр на двоих» (`play_mines` + `play_minemove` title = клетка),
/// «Путь любви» (`play_path` body = normal/adult + `play_pathmove` title = выпавшее на кубике).
/// Ставка на любую игру по очереди — `play_stake` body = id игры, title = желание.
/// Ходы: body = id игры, первым ходит создатель, ход не в свою очередь пропускается.
enum Duo {
    struct Result {
        var over: Bool
        var winner: Bool?      // true — победил создатель игры
        var creatorTurn: Bool  // сейчас ход создателя
    }

    /// Перемешивание, одинаковое на обоих телефонах (зерно — строка).
    static func order(_ seed: String, _ count: Int) -> [Int] {
        var h: UInt64 = 14_695_981_039_346_656_037
        for b in seed.utf8 { h = (h ^ UInt64(b)) &* 1_099_511_628_211 }
        var items = Array(0..<count)
        guard count > 1 else { return items }
        for i in stride(from: count - 1, to: 0, by: -1) {
            h = h &+ 0x9E37_79B9_7F4A_7C15
            var z = h
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            z ^= z >> 31
            items.swapAt(i, Int(z % UInt64(i + 1)))
        }
        return items
    }

    /// Значок «Твой ход» на плитке.
    static func status(_ kind: String, _ rows: [PairSpace.Item], body: String? = nil,
                       _ result: (PairSpace.Item) -> Result) -> GameStatus? {
        guard let game = TurnPlay.games(kind, in: rows).filter({ body == nil || $0.body == body }).max(by: { $0.created_ms < $1.created_ms })
        else { return nil }
        let r = result(game)
        return !r.over && r.creatorTurn == game.mine ? .yourTurn("Твой ход") : nil
    }

    // MARK: Точки и квадраты

    enum Dots {
        static let n = 4  // квадратов в ряду
        static let edgeCount = 2 * n * (n + 1)

        struct State {
            var edges = [Bool?](repeating: nil, count: Dots.edgeCount)  // true — палочка создателя
            var boxes = [Bool?](repeating: nil, count: Dots.n * Dots.n)
            var firstTurn = true
            var over: Bool { !boxes.contains(nil) }
            func count(_ first: Bool) -> Int { boxes.filter { $0 == first }.count }

            mutating func draw(_ e: Int, first: Bool) -> Bool {
                guard !over, edges.indices.contains(e), edges[e] == nil, first == firstTurn else { return false }
                edges[e] = first
                var closed = false
                for b in Dots.boxes(of: e) where boxes[b] == nil && Dots.sides(b).allSatisfy({ edges[$0] != nil }) {
                    boxes[b] = first
                    closed = true
                }
                if !closed { firstTurn.toggle() }  // замкнул квадрат — ходишь ещё
                return true
            }
        }

        /// Палочки квадрата: верх, низ, лево, право. Горизонтальные 0…19, вертикальные 20…39.
        static func sides(_ b: Int) -> [Int] {
            let r = b / n, c = b % n, v = n * (n + 1)
            return [r * n + c, (r + 1) * n + c, v + r * (n + 1) + c, v + r * (n + 1) + c + 1]
        }

        static func boxes(of e: Int) -> [Int] { (0..<n * n).filter { sides($0).contains(e) } }

        static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
            var s = State()
            for move in TurnPlay.moves("play_dotsmove", of: game, in: rows) {
                guard let e = Int(move.title) else { continue }
                _ = s.draw(e, first: move.mine == game.mine)
            }
            return s
        }

        static func result(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> Result {
            let s = state(game, rows)
            let a = s.count(true), b = s.count(false)
            return Result(over: s.over, winner: s.over && a != b ? a > b : nil, creatorTurn: s.firstTurn)
        }
    }

    // MARK: Мемори

    enum Memo {
        static let faces = ["💖", "🌹", "🍓", "🧸", "🌙", "🔥", "🍷", "🐱"]
        /// «Мемори страсти»: нашёл пару — партнёр выполняет действие.
        static let hotFaces = [("💋", "Поцелуй, куда скажешь"), ("🧊", "Лёд по коже"), ("👅", "Ласка губами"), ("💆", "Массаж 5 минут"),
                               ("🙈", "Повязка на глаза"), ("👕", "Сними вещь"), ("🦷", "Лёгкий укус"), ("🚿", "Душ вдвоём")]

        struct State {
            var owner = [Bool?](repeating: nil, count: 16)
            var firstTurn = true
            var last: [Int] = []
            var over: Bool { !owner.contains(nil) }
            func count(_ first: Bool) -> Int { owner.filter { $0 == first }.count / 2 }
        }

        static func layout(_ game: PairSpace.Item) -> [Int] { Duo.order(game.id.uuidString, 16).map { $0 % faces.count } }

        static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
            let cards = layout(game)
            var s = State()
            for move in TurnPlay.moves("play_memomove", of: game, in: rows) {
                let p = move.title.split(separator: ",").compactMap { Int($0) }
                guard !s.over, p.count == 2, p[0] != p[1], p.allSatisfy({ (0..<16).contains($0) && s.owner[$0] == nil }),
                      (move.mine == game.mine) == s.firstTurn else { continue }
                s.last = p
                if cards[p[0]] == cards[p[1]] { p.forEach { s.owner[$0] = s.firstTurn } } else { s.firstTurn.toggle() }
            }
            return s
        }

        static func result(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> Result {
            let s = state(game, rows)
            let a = s.count(true), b = s.count(false)
            return Result(over: s.over, winner: s.over && a != b ? a > b : nil, creatorTurn: s.firstTurn)
        }
    }

    // MARK: Сапёр

    enum Mines {
        static let side = 8, count = 10

        struct State {
            var open = [Bool](repeating: false, count: Mines.side * Mines.side)
            var mines: Set<Int> = []
            var firstTurn = true
            var loser: Bool?  // true — подорвался создатель
            var boom: Int?
            var boomBy: Bool?  // «Сапёр-соблазн»: кто подорвался последним (true — создатель)
            var hits = [0, 0]   // «Сапёр-соблазн»: мины создателя и второго
            var cleared: Bool { !mines.isEmpty && open.indices.allSatisfy { open[$0] || mines.contains($0) } }
            var over: Bool { loser != nil || cleared }
        }

        static func neighbors(_ i: Int) -> [Int] {
            let r = i / side, c = i % side
            return (-1...1).flatMap { dr in (-1...1).compactMap { dc -> Int? in
                let rr = r + dr, cc = c + dc
                guard (dr, dc) != (0, 0), (0..<side).contains(rr), (0..<side).contains(cc) else { return nil }
                return rr * side + cc
            } }
        }

        static func number(_ i: Int, _ s: State) -> Int { neighbors(i).filter { s.mines.contains($0) }.count }

        static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
            var s = State()
            let soft = game.body == "adult"  // мина — задание, игра идёт дальше
            for move in TurnPlay.moves("play_minemove", of: game, in: rows) {
                guard !s.over, let i = Int(move.title), s.open.indices.contains(i), !s.open[i],
                      (move.mine == game.mine) == s.firstTurn else { continue }
                if s.mines.isEmpty {
                    // Мины раскладываются после первого хода: первая клетка и её соседи всегда пустые.
                    let banned = Set([i] + neighbors(i))
                    s.mines = Set(Duo.order(game.id.uuidString, s.open.count).filter { !banned.contains($0) }.prefix(count))
                }
                if s.mines.contains(i) {
                    s.open[i] = true
                    s.boom = i
                    if soft {
                        s.boomBy = s.firstTurn
                        s.hits[s.firstTurn ? 0 : 1] += 1
                        s.firstTurn.toggle()
                    } else {
                        s.loser = s.firstTurn
                    }
                    continue
                }
                var stack = [i]
                while let k = stack.popLast() {
                    guard !s.open[k] else { continue }
                    s.open[k] = true
                    if number(k, s) == 0 { stack += neighbors(k).filter { !s.open[$0] && !s.mines.contains($0) } }
                }
                s.firstTurn.toggle()
            }
            return s
        }

        static func result(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> Result {
            let s = state(game, rows)
            if game.body == "adult" {
                return Result(over: s.over, winner: s.over && s.hits[0] != s.hits[1] ? s.hits[0] < s.hits[1] : nil, creatorTurn: s.firstTurn)
            }
            return Result(over: s.over, winner: s.loser.map { !$0 }, creatorTurn: s.firstTurn)
        }
    }

    // MARK: Путь любви

    enum Path {
        static let finish = 30
        /// Лестницы вверх и горки вниз.
        static let jumps: [Int: Int] = [3: 11, 8: 15, 17: 24, 20: 28, 13: 6, 19: 9, 27: 18]

        static let tasks = [
            "Скажи партнёру 3 комплимента подряд.", "Расскажи, когда понял(а), что влюбился(лась).", "Пришли партнёру смешное селфи.",
            "Назови любимую черту партнёра.", "Спой партнёру строчку из любой песни (голосовым).", "Вспомни ваше самое смешное фото.",
            "Опиши идеальное свидание.", "Признайся в маленьком секрете.", "Пришли голосовое «я тебя люблю».",
            "Расскажи, что тебе недавно снилось.", "Придумай партнёру новое ласковое прозвище.", "Назови 3 места, куда хочешь поехать вместе.",
            "Пообещай партнёру что-то приятное на выходные.", "Расскажи, за что ты сегодня благодарен(на).", "Пришли сердечко из 5 разных эмодзи.",
            "Вспомни ваш первый поцелуй.", "Расскажи, чем партнёр тебя удивил.", "Назови песню, которая про вас.",
            "Опиши партнёра тремя словами.", "Отдых — клетка без задания 😌",
        ]

        static let adultTasks = [
            "Опиши, во что ты сейчас одет(а).", "Расскажи, где хочешь поцелуй.", "Пришли фото плеча или шеи 😏",
            "Назови любимую часть тела партнёра.", "Расскажи свою фантазию одним предложением.", "Опиши ваш самый горячий момент.",
            "Голосовым шепни, что сделаешь при встрече.", "Сними одну вещь (если рядом) — или пообещай.", "Назови место, где хочешь попробовать.",
            "Партнёр выбирает тебе задание на вечер.", "Расскажи, что тебя заводит в партнёре.", "Пришли самое пошлое сообщение из эмодзи.",
            "Опиши идеальную ночь в трёх шагах.", "Признайся, о чём думал(а) вчера перед сном.", "Опиши поцелуй, который хочешь прямо сейчас.",
            "Назови то, что хочешь попробовать впервые.", "Поцелуй партнёра туда, куда он(а) скажет (или пообещай).", "Расскажи любимый момент вашей близости.",
            "Партнёр задаёт тебе любой откровенный вопрос.", "Отдых — но вечером с тебя поцелуй 😈",
            "Опиши бельё, которое хочешь видеть на партнёре сегодня.",
            "Назови время, когда хочешь партнёра сегодня.",
            "Расскажи, где партнёр тебя ещё не целовал(а).",
            "Поставь партнёру задание на завтрашнее утро.",
            "Опиши один звук партнёра, который тебя заводит.",
            "Пообещай партнёру массаж — и назначь время.",
            "Назови позу, которую хочешь на этой неделе.",
            "Признайся, что тебя возбудило сегодня днём.",
            "Партнёр выбирает тебе слово-пароль на вечер.",
            "Опиши прикосновение, которое тебе нужно прямо сейчас.",
        ]

        struct Step {
            let creator: Bool  // ходил создатель
            let roll: Int
            let landed: Int
            let to: Int
        }

        struct State {
            var pos = [0, 0]  // [создатель, второй]
            var firstTurn = true
            var last: Step?
            var winner: Bool?
            var over: Bool { winner != nil }
        }

        static func task(_ cell: Int, adult: Bool) -> String? {
            guard (1..<finish).contains(cell) else { return nil }
            let list = adult ? adultTasks : tasks
            return list[(cell * 7) % list.count]
        }

        static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
            var s = State()
            for move in TurnPlay.moves("play_pathmove", of: game, in: rows) {
                let creator = move.mine == game.mine
                guard !s.over, let roll = Int(move.title), (1...6).contains(roll), creator == s.firstTurn else { continue }
                let p = creator ? 0 : 1
                let landed = min(s.pos[p] + roll, finish)
                let to = jumps[landed] ?? landed
                s.pos[p] = to
                s.last = Step(creator: creator, roll: roll, landed: landed, to: to)
                if to >= finish { s.winner = creator } else { s.firstTurn.toggle() }
            }
            return s
        }

        static func result(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> Result {
            let s = state(game, rows)
            return Result(over: s.over, winner: s.winner, creatorTurn: s.firstTurn)
        }
    }

    static func check() {
        var d = Dots.State()
        _ = d.draw(0, first: true); _ = d.draw(4, first: false); _ = d.draw(20, first: true)
        assert(!d.firstTurn)
        _ = d.draw(21, first: false)
        assert(d.boxes[0] == false && !d.firstTurn)  // замкнул квадрат — ход остался
        assert(d.draw(21, first: false) == false && d.draw(1, first: true) == false)
        assert((0..<16).allSatisfy { Dots.sides($0).count == 4 } && Set((0..<16).flatMap(Dots.sides)).count == Dots.edgeCount)
        let o = order("abc", 16)
        assert(o == order("abc", 16) && Set(o).count == 16)
        assert(Dictionary(grouping: o.map { $0 % 8 }, by: { $0 }).values.allSatisfy { $0.count == 2 })
        assert(Mines.neighbors(0).count == 3 && Mines.neighbors(9).count == 8)
        assert(Path.jumps.values.allSatisfy { Path.jumps[$0] == nil && (1..<Path.finish).contains($0) })
        assert(Path.tasks.count == 20 && Path.adultTasks.count == 30)
    }
}

// MARK: - Ставка на игру

struct StakeCard: View {
    let game: PairSpace.Item
    @Binding var rows: [PairSpace.Item]
    @Binding var error: String?
    let over: Bool
    let iWon: Bool?  // nil после конца — ничья
    @State private var draft = ""

    var body: some View {
        let stakes = rows.filter { $0.kind == "play_stake" && $0.body == game.id.uuidString }
        let mine = stakes.last(where: \.mine)?.title
        let theirs = stakes.last(where: { !$0.mine })?.title
        if over {
            if let iWon {
                let wish = iWon ? mine : theirs
                VStack(spacing: 8) {
                    Text("🏆").font(.system(size: 40))
                    Text(verbatim: iWon ? "Ты победил(а)! \(Thoughts.pronoun) выполняет:" : "Победил(а) \(Thoughts.pronoun). Ты выполняешь:")
                        .font(.subheadline).multilineTextAlignment(.center)
                    Text(verbatim: wish.map { "«\($0)»" } ?? "Желание не загадали — придумай сейчас 😏")
                        .font(.title3.bold()).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .card()
            } else if mine != nil || theirs != nil {
                Text("Ничья — ставки сгорают 🤝").font(.headline).frame(maxWidth: .infinity).card()
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Label("Ставка на игру", systemImage: "gift.fill").font(.headline).foregroundStyle(Color.love)
                if let mine {
                    Text(verbatim: "Твоё желание, если выиграешь: «\(mine)»").font(.subheadline)
                } else {
                    HStack {
                        TextField("Если выиграю, ты…", text: $draft).cuteInput()
                        Button("Поставить") {
                            let wish = String(draft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(150))
                            draft = ""
                            act($rows, $error) { try await TurnPlay.send("play_stake", title: wish, body: game.id.uuidString) }
                        }
                        .buttonStyle(CuteButtonStyle(filled: true))
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
                Text(verbatim: theirs == nil ? "\(Thoughts.pronoun) ещё не поставил(а)" : "\(Thoughts.pronoun) поставил(а) желание — узнаешь в конце 🤫")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }
}

// MARK: - Общий экран игр v36

private struct DuoScreen<Board: View>: View {
    let title: String
    let subtitle: String
    let icon: String
    let kind: String
    var mode: String? = nil  // body игры, если у вида игры несколько полей
    var empty = "Начни игру — ты ходишь первым(ой)."
    @Binding var rows: [PairSpace.Item]
    @Binding var error: String?
    let result: (PairSpace.Item) -> Duo.Result
    @ViewBuilder let board: (PairSpace.Item, Bool) -> Board

    var body: some View {
        TurnScreen(title: title, rows: $rows, error: $error) {
            GameHeader(title: title, subtitle: subtitle, icon: icon)
            let games = TurnPlay.games(kind, in: rows).filter { mode == nil || $0.body == mode }
            let wins = games.map { g -> Bool? in result(g).winner.map { $0 == g.mine } }
            score(wins.filter { $0 == true }.count, wins.filter { $0 == false }.count)
            if let game = games.max(by: { $0.created_ms < $1.created_ms }) {
                let r = result(game)
                let myTurn = !r.over && r.creatorTurn == game.mine
                VStack(spacing: 14) {
                    Text(verbatim: status(r, game: game, myTurn: myTurn)).font(.headline).multilineTextAlignment(.center)
                    board(game, myTurn)
                }
                .frame(maxWidth: .infinity)
                .card()
                StakeCard(game: game, rows: $rows, error: $error, over: r.over, iWon: r.winner.map { $0 == game.mine })
                if r.over { newGame }
            } else {
                EmptyState(icon: icon, text: empty)
                newGame
            }
            ResetButton(section: String(kind.dropFirst(5)), label: "Сбросить счёт") {
                Task { if let fresh = await TurnPlay.rows() { rows = fresh } }
            }
        }
    }

    private var newGame: some View {
        Button { act($rows, $error) { try await TurnPlay.send(kind, body: mode ?? "") } } label: {
            Label("Новая игра", systemImage: "plus").wideButton()
        }
        .buttonStyle(CuteButtonStyle(filled: true))
    }

    private func status(_ r: Duo.Result, game: PairSpace.Item, myTurn: Bool) -> String {
        if let w = r.winner { return w == game.mine ? "Ты победил(а)! 🎉" : "\(Thoughts.pronoun) победил(а) 😏" }
        if r.over { return "Ничья 🤝" }
        return myTurn ? "Твой ход" : "Ходит \(Thoughts.pronoun)…"
    }
}

private func mark(_ mine: Bool) -> Color { mine ? .love : .yellow }

// MARK: - Точки и квадраты

struct DotsGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?

    var body: some View {
        DuoScreen(title: "Точки и квадраты", subtitle: "Замкни квадрат — он твой, и ходишь ещё раз", icon: "square.grid.3x3.square",
                  kind: "play_dots", rows: $rows, error: $error, result: { Duo.Dots.result($0, rows) }) { game, myTurn in
            let s = Duo.Dots.state(game, rows)
            let n = Duo.Dots.n
            GeometryReader { geo in
                let cell = geo.size.width / (CGFloat(n) + 0.6)
                let pad = cell * 0.3
                let pt = { (r: Int, c: Int) in CGPoint(x: pad + CGFloat(c) * cell, y: pad + CGFloat(r) * cell) }
                ZStack {
                    ForEach(0..<n * n, id: \.self) { b in
                        if let owner = s.boxes[b] {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(mark(owner == game.mine).opacity(0.55))
                                .frame(width: cell - 8, height: cell - 8)
                                .position(x: pad + (CGFloat(b % n) + 0.5) * cell, y: pad + (CGFloat(b / n) + 0.5) * cell)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    ForEach(0..<Duo.Dots.edgeCount, id: \.self) { e in
                        let horizontal = e < n * (n + 1)
                        let k = horizontal ? e : e - n * (n + 1)
                        let a = horizontal ? pt(k / n, k % n) : pt(k / (n + 1), k % (n + 1))
                        let b = horizontal ? pt(k / n, k % n + 1) : pt(k / (n + 1) + 1, k % (n + 1))
                        let owner = s.edges[e]
                        Button {
                            act($rows, $error) { try await TurnPlay.send("play_dotsmove", title: "\(e)", body: game.id.uuidString) }
                        } label: {
                            Capsule()
                                .fill(owner.map { mark($0 == game.mine) } ?? Color.primary.opacity(0.12))
                                .frame(width: horizontal ? cell - 14 : 6, height: horizontal ? 6 : cell - 14)
                                .frame(width: horizontal ? cell - 10 : cell * 0.4, height: horizontal ? cell * 0.4 : cell - 10)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(!myTurn || owner != nil)
                        .position(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
                        .accessibilityLabel(horizontal ? "Горизонтальная палочка" : "Вертикальная палочка")
                    }
                    ForEach(0..<(n + 1) * (n + 1), id: \.self) { d in
                        Circle().fill(Color.primary).frame(width: 10, height: 10).position(pt(d / (n + 1), d % (n + 1)))
                    }
                }
            }
            .aspectRatio(1, contentMode: .fit)
            .animation(.snappy, value: s.boxes)
            Text(verbatim: "Квадраты: ты \(s.count(game.mine)) · \(Thoughts.pronoun) \(s.count(!game.mine)). Твои — цвета темы, у \(Thoughts.pronoun) — жёлтые.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .task { Duo.check() }
    }
}

// MARK: - Мемори

struct MemoGame: View {
    var adult = false
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var first: Int?

    var body: some View {
        DuoScreen(title: adult ? "Мемори страсти" : "Мемори",
                  subtitle: adult ? "Нашёл пару — партнёр выполняет действие с карточки" : "Открой две карточки. Пара — твоя, и ходишь ещё раз",
                  icon: adult ? "heart.square.fill" : "square.grid.2x2.fill", kind: "play_memo", mode: adult ? "adult" : "",
                  rows: $rows, error: $error, result: { Duo.Memo.result($0, rows) }) { game, myTurn in
            let s = Duo.Memo.state(game, rows)
            let cards = Duo.Memo.layout(game)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                ForEach(0..<16, id: \.self) { i in
                    let shown = s.owner[i] != nil || s.last.contains(i) || first == i
                    Button { pick(i, game: game) } label: {
                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(shown ? AnyShapeStyle(Color.cardFill) : AnyShapeStyle(Theme.current.gradient))
                            if shown && adult {
                                VStack(spacing: 2) {
                                    Text(verbatim: Duo.Memo.hotFaces[cards[i]].0).font(.system(size: 26))
                                    Text(verbatim: Duo.Memo.hotFaces[cards[i]].1).font(.system(size: 9, weight: .semibold))
                                        .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.7)
                                }
                                .padding(3)
                            } else if shown {
                                Text(verbatim: Duo.Memo.faces[cards[i]]).font(.system(size: 34))
                            } else {
                                Image(systemName: "heart.fill").foregroundStyle(Color.onLove.opacity(0.6))
                            }
                        }
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            if let o = s.owner[i] { RoundedRectangle(cornerRadius: 12).strokeBorder(mark(o == game.mine), lineWidth: 3) }
                        }
                        .rotation3DEffect(.degrees(shown ? 0 : 180), axis: (x: 0, y: 1, z: 0))
                        .opacity(s.owner[i] != nil ? 0.7 : 1)
                    }
                    .buttonStyle(.plain)
                    .disabled(!myTurn || s.owner[i] != nil || first == i)
                    .accessibilityLabel(shown ? (adult ? Duo.Memo.hotFaces[cards[i]].1 : Duo.Memo.faces[cards[i]]) : "Закрытая карточка")
                }
            }
            .animation(.spring(duration: 0.4, bounce: 0.2), value: s.last)
            .animation(.spring(duration: 0.4, bounce: 0.2), value: first)
            if adult, s.last.count == 2, let who = s.owner[s.last[0]] {
                Text(verbatim: "\(who == game.mine ? "Ты нашёл(ла)" : "\(Thoughts.pronoun) нашёл(ла)") пару «\(Duo.Memo.hotFaces[cards[s.last[0]]].1)» — выполняет \(who == game.mine ? Thoughts.pronoun : "ты") 😏")
                    .font(.headline).multilineTextAlignment(.center)
            }
            Text(verbatim: "Пары: ты \(s.count(game.mine)) · \(Thoughts.pronoun) \(s.count(!game.mine)). Открытые прошлым ходом видны обоим.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }

    private func pick(_ i: Int, game: PairSpace.Item) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        guard let a = first else { first = i; return }
        first = nil
        act($rows, $error) { try await TurnPlay.send("play_memomove", title: "\(a),\(i)", body: game.id.uuidString) }
    }
}

// MARK: - Сапёр на двоих

struct MinesGame: View {
    var adult = false
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?

    private static let digits: [Color] = [.clear, .blue, .green, .red, .purple, .orange, .teal, .pink, .gray]

    var body: some View {
        DuoScreen(title: adult ? "Сапёр-соблазн" : "Сапёр на двоих",
                  subtitle: adult ? "Мина — горячее задание, игра идёт дальше. Меньше мин — победа" : "Открывайте клетки по очереди. Кто попал на мину — проиграл",
                  icon: adult ? "flame" : "burst.fill", kind: "play_mines", mode: adult ? "adult" : "",
                  rows: $rows, error: $error, result: { Duo.Mines.result($0, rows) }) { game, myTurn in
            let s = Duo.Mines.state(game, rows)
            let side = Duo.Mines.side
            VStack(spacing: 3) {
                ForEach(0..<side, id: \.self) { r in
                    HStack(spacing: 3) {
                        ForEach(0..<side, id: \.self) { c in
                            let i = r * side + c
                            let mine = s.mines.contains(i)
                            let n = s.mines.isEmpty ? 0 : Duo.Mines.number(i, s)
                            Button {
                                act($rows, $error) { try await TurnPlay.send("play_minemove", title: "\(i)", body: game.id.uuidString) }
                            } label: {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(s.open[i] ? (s.boom == i ? Color.red.opacity(0.6) : Color.primary.opacity(0.06))
                                                        : Color.love.opacity(0.35))
                                    if s.open[i] && !mine && n > 0 {
                                        Text("\(n)").font(.subheadline.weight(.heavy)).foregroundStyle(Self.digits[n])
                                    } else if mine && (s.open[i] || s.over) {
                                        Text(verbatim: s.boom == i ? "💥" : "💣").font(.caption)
                                    }
                                }
                                .aspectRatio(1, contentMode: .fit)
                            }
                            .buttonStyle(.plain)
                            .disabled(!myTurn || s.open[i])
                            .accessibilityLabel(s.open[i] ? (mine ? "Мина" : "Открыто, \(n)") : "Закрытая клетка")
                        }
                    }
                }
            }
            .animation(.snappy, value: s.open)
            if adult, let boom = s.boom, let by = s.boomBy {
                Text(verbatim: "💥 \(by == game.mine ? "Ты подорвался(лась)" : "\(Thoughts.pronoun) подорвался(лась)"): \(HotGames.mineTasks[boom % HotGames.mineTasks.count])")
                    .font(.headline).multilineTextAlignment(.center)
                Text(verbatim: "Мин: ты \(s.hits[game.mine ? 0 : 1]) · \(Thoughts.pronoun) \(s.hits[game.mine ? 1 : 0])").font(.subheadline.weight(.bold))
            }
            Text(verbatim: "Мин: \(Duo.Mines.count). Цифра — сколько мин вокруг клетки. Первый ход всегда безопасный.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }
}

// MARK: - Путь любви

struct PathGame: View {
    let adult: Bool
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var rolling = false

    var body: some View {
        if adult && !Games.adultUnlocked {
            ScrollView { AdultGate().padding() }.themed()
        } else {
            DuoScreen(title: adult ? "Путь страсти" : "Путь любви",
                      subtitle: adult ? "Кубик, лестницы и горячие задания на клетках" : "Кубик, лестницы, горки и задания на клетках",
                      icon: adult ? "flame.circle.fill" : "flag.checkered.2.crossed", kind: "play_path", mode: adult ? "adult" : "normal",
                      empty: "Бросайте кубик по очереди. Кто первым дойдёт до 30 — победил. На клетках — задания.",
                      rows: $rows, error: $error, result: { Duo.Path.result($0, rows) }) { game, myTurn in
                let s = Duo.Path.state(game, rows)
                let me = game.mine ? 0 : 1
                board(s, me: me)
                if let step = s.last { event(step, mineMove: step.creator == game.mine) }
                if myTurn {
                    Button { roll(game) } label: { Label(rolling ? "Бросаю…" : "Бросить кубик 🎲", systemImage: "dice.fill").wideButton() }
                        .buttonStyle(CuteButtonStyle(filled: true))
                        .disabled(rolling)
                }
                Text(verbatim: "Ты — на клетке \(s.pos[me]), \(Thoughts.pronoun) — на \(s.pos[1 - me]). ⬆️ лестница, ⬇️ горка.")
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
    }

    /// Змейка 5×6 снизу вверх: 1…6 слева направо, 7…12 справа налево и т. д.
    private func board(_ s: Duo.Path.State, me: Int) -> some View {
        VStack(spacing: 3) {
            ForEach((0..<5).reversed(), id: \.self) { row in
                HStack(spacing: 3) {
                    ForEach(0..<6, id: \.self) { k in
                        let cell = row * 6 + (row % 2 == 0 ? k : 5 - k) + 1
                        let jump = Duo.Path.jumps[cell]
                        ZStack(alignment: .topLeading) {
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(cell == Duo.Path.finish ? AnyShapeStyle(Theme.current.gradient) : AnyShapeStyle(Color.primary.opacity(0.06)))
                            Text("\(cell)").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary).padding(3)
                            if let jump { Text(verbatim: jump > cell ? "⬆️" : "⬇️").font(.system(size: 10)).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing).padding(2) }
                            HStack(spacing: 2) {
                                if s.pos[me] == cell { Circle().fill(Color.love).frame(width: 12, height: 12) }
                                if s.pos[1 - me] == cell { Circle().fill(Color.yellow).frame(width: 12, height: 12) }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                        .aspectRatio(1, contentMode: .fit)
                    }
                }
            }
        }
        .animation(.spring(duration: 0.45, bounce: 0.25), value: s.pos)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Поле от 1 до 30")
    }

    private func event(_ step: Duo.Path.Step, mineMove: Bool) -> some View {
        let who = mineMove ? "Ты" : Thoughts.pronoun
        let jump = step.to != step.landed ? (step.to > step.landed ? " ⬆️ лестница до \(step.to)!" : " ⬇️ горка до \(step.to)…") : ""
        return VStack(spacing: 8) {
            Text(verbatim: "🎲 \(who): \(step.roll) → клетка \(step.landed)\(jump)").font(.subheadline.weight(.bold))
            if step.to >= Duo.Path.finish {
                Text("Финиш! 🏁").font(.title3.bold())
            } else if let task = Duo.Path.task(step.to, adult: adult) {
                Text(verbatim: "\(mineMove ? "Твоё задание" : "Задание для \(Thoughts.pronoun)"): \(task)")
                    .font(.headline).multilineTextAlignment(.center)
            }
        }
        .foregroundStyle(Color.onLove)
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .transition(.scale(scale: 0.95).combined(with: .opacity))
        .id(step.to * 10 + step.roll)
    }

    private func roll(_ game: PairSpace.Item) {
        rolling = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        let value = Int.random(in: 1...6)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(500))
            act($rows, $error) { try await TurnPlay.send("play_pathmove", title: "\(value)", body: game.id.uuidString) }
            rolling = false
        }
    }
}
