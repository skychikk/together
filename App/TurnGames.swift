import SwiftUI

/// Игры по очереди из v19. Всё в pair_space, id игры лежит в body хода (detail пустой, чтобы не путать с ответами Games).
/// Крестики-нолики: `play_xo` (новая игра, X — тот, кто создал), `play_xomove` (title = клетка 0…8).
/// Викторина: `play_quiz` (title = вопрос, body = "верный\nвариант1\n…"), `play_quizans` (title = выбранный, body = id вопроса).
/// Морской бой: `play_sea` (новая игра, первым стреляет создатель), `play_seaboard` (title = корабли "1,2,3;10,18;…"),
/// `play_seashot` (title = клетка 0…63). Попадания считает каждый телефон сам по обоим полям.
enum TurnPlay {
    static var pair: String {
        get throws {
            guard let pair = Store.defaults.string(forKey: "pair") else {
                throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
            }
            return pair
        }
    }

    static func rows() async -> [PairSpace.Item]? {
        guard let pair = try? pair else { return nil }
        return try? await PairSpace.list("play", pair: pair)
    }

    static func send(_ kind: String, title: String = "", body: String = "") async throws {
        try await PairSpace.send(kind, title: title, body: body, pair: try pair)
    }

    /// Игры раздела после последнего сброса (раздел — kind без «play_»).
    static func games(_ kind: String, in rows: [PairSpace.Item]) -> [PairSpace.Item] {
        let cut = Games.cutoff(String(kind.dropFirst(5)), rows)
        return rows.filter { $0.kind == kind && $0.created_ms > cut }
    }

    static func latest(_ kind: String, in rows: [PairSpace.Item]) -> PairSpace.Item? {
        games(kind, in: rows).max { $0.created_ms < $1.created_ms }
    }

    static func moves(_ kind: String, of game: PairSpace.Item, in rows: [PairSpace.Item]) -> [PairSpace.Item] {
        rows.filter { $0.kind == kind && $0.body == game.id.uuidString }.sorted { ($0.created_ms, $0.id.uuidString) < ($1.created_ms, $1.id.uuidString) }
    }
}

/// Общий каркас: список записей «Игр» обновляется раз в 3 секунды, пока экран открыт.
private struct TurnScreen<Content: View>: View {
    let title: String
    @Binding var rows: [PairSpace.Item]
    @Binding var error: String?
    @ViewBuilder let content: Content
    @EnvironmentObject var store: Store

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.pair == nil { PairInvite() } else { content }
            }
            .padding()
        }
        .background(FloatingHearts(count: 8).opacity(0.35).allowsHitTesting(false).ignoresSafeArea())
        .themed()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.pair) {
            while !Task.isCancelled {
                if let fresh = await TurnPlay.rows() { rows = fresh }
                do { try await Task.sleep(for: .seconds(3)) } catch { break }
            }
        }
        .refreshable { if let fresh = await TurnPlay.rows() { rows = fresh } }
        .modifier(Sender(error: $error))
    }
}

/// Отправить ход и сразу перечитать список.
@MainActor private func act(_ rows: Binding<[PairSpace.Item]>, _ failure: Binding<String?>, _ action: @escaping () async throws -> Void) {
    Task {
        do {
            try await action()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            if let fresh = await TurnPlay.rows() { rows.wrappedValue = fresh }
        } catch { failure.wrappedValue = error.localizedDescription }
    }
}

private func score(_ mine: Int, _ theirs: Int) -> some View {
    Text(verbatim: "Счёт: ты \(mine) — \(theirs) \(Thoughts.pronoun)")
        .font(.subheadline.weight(.bold))
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(Color.love.opacity(0.15), in: Capsule())
}

/// Квадратное поле n×n из клеток.
private struct CellGrid: View {
    let side: Int
    let cell: (Int) -> (text: String, fill: Color)
    var tap: ((Int) -> Void)?

    var body: some View {
        VStack(spacing: 3) {
            ForEach(0..<side, id: \.self) { r in
                HStack(spacing: 3) {
                    ForEach(0..<side, id: \.self) { c in
                        let i = r * side + c
                        let look = cell(i)
                        Button { tap?(i) } label: {
                            look.fill
                                .aspectRatio(1, contentMode: .fit)
                                .overlay { Text(verbatim: look.text).font(side > 3 ? .caption : .system(size: 44, weight: .heavy)) }
                                .clipShape(RoundedRectangle(cornerRadius: side > 3 ? 4 : 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(tap == nil)
                    }
                }
            }
        }
    }
}

// MARK: - Крестики-нолики

enum XO {
    struct State {
        var cells = [Bool?](repeating: nil, count: 9)  // true — крестик
        var xTurn = true
        var winner: Bool?  // true — победил крестик
        var line: [Int] = []
        var full: Bool { !cells.contains(nil) }
        var over: Bool { winner != nil || full }
    }

    static let lines = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]]

    /// Повторяем ходы по порядку; ход не в свою очередь или в занятую клетку пропускаем.
    static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
        var s = State()
        for move in TurnPlay.moves("play_xomove", of: game, in: rows) {
            guard !s.over, let i = Int(move.title), (0..<9).contains(i), s.cells[i] == nil else { continue }
            let isX = move.mine == game.mine
            guard isX == s.xTurn else { continue }
            s.cells[i] = isX
            if let line = lines.first(where: { $0.allSatisfy { s.cells[$0] == isX } }) { s.winner = isX; s.line = line }
            s.xTurn.toggle()
        }
        return s
    }
}

struct TicTacToeGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?

    var body: some View {
        TurnScreen(title: "Крестики-нолики ❌⭕", rows: $rows, error: $error) {
            GameHeader(title: "Крестики-нолики", subtitle: "Ходите по очереди со своих телефонов", icon: "number")
            let games = TurnPlay.games("play_xo", in: rows)
            let wins = games.map { g -> Bool? in XO.state(g, rows).winner.map { $0 == g.mine } }
            score(wins.filter { $0 == true }.count, wins.filter { $0 == false }.count)
            if let game = TurnPlay.latest("play_xo", in: rows) {
                let s = XO.state(game, rows)
                let meX = game.mine
                let myTurn = !s.over && s.xTurn == meX
                VStack(spacing: 14) {
                    Text(verbatim: status(s, meX: meX, myTurn: myTurn)).font(.headline).multilineTextAlignment(.center)
                    CellGrid(side: 3, cell: { i in
                        let mark = s.cells[i].map { $0 ? "❌" : "⭕" } ?? ""
                        return (mark, s.line.contains(i) ? Color.love.opacity(0.35) : Color.cardFill)
                    }, tap: myTurn ? { (i: Int) in
                        guard s.cells[i] == nil else { return }
                        act($rows, $error) { try await TurnPlay.send("play_xomove", title: "\(i)", body: game.id.uuidString) }
                    } : nil)
                    Text(verbatim: "Ты играешь за \(meX ? "❌" : "⭕"). Ход партнёра появится через пару секунд.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .card()
                if s.over { newGame }
            } else {
                EmptyState(icon: "number.square", text: "Начни игру — ты будешь играть за ❌ и ходить первым(ой).")
                newGame
            }
            ResetButton(section: "xo", label: "Сбросить счёт") { Task { if let fresh = await TurnPlay.rows() { rows = fresh } } }
        }
    }

    private var newGame: some View {
        Button { act($rows, $error) { try await TurnPlay.send("play_xo") } } label: {
            Label("Новая игра", systemImage: "plus").wideButton()
        }
        .buttonStyle(CuteButtonStyle(filled: true))
    }

    private func status(_ s: XO.State, meX: Bool, myTurn: Bool) -> String {
        if let w = s.winner { return w == meX ? "Ты победил(а)! 🎉" : "\(Thoughts.pronoun) победил(а) 😏" }
        if s.full { return "Ничья 🤝" }
        return myTurn ? "Твой ход" : "Ходит \(Thoughts.pronoun)…"
    }
}

// MARK: - Викторина про нас

enum Quiz {
    struct Question {
        let item: PairSpace.Item
        let correct: Int
        let options: [String]
    }

    static func questions(_ rows: [PairSpace.Item]) -> [Question] {
        TurnPlay.games("play_quiz", in: rows).sorted { $0.created_ms > $1.created_ms }.compactMap { item in
            let lines = item.body.components(separatedBy: "\n")
            guard let correct = lines.first.flatMap { Int($0) }, lines.count >= 3 else { return nil }
            return Question(item: item, correct: correct, options: Array(lines.dropFirst()))
        }
    }

    static func answer(to q: Question, in rows: [PairSpace.Item]) -> Int? {
        rows.filter { $0.kind == "play_quizans" && $0.body == q.item.id.uuidString && $0.mine != q.item.mine }
            .min { $0.created_ms < $1.created_ms }.flatMap { Int($0.title) }
    }
}

struct QuizGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var writing = false

    var body: some View {
        TurnScreen(title: "Викторина про нас 🧠", rows: $rows, error: $error) {
            GameHeader(title: "Викторина про нас", subtitle: "Вопрос о себе и 4 варианта", icon: "brain.head.profile")
            let qs = Quiz.questions(rows)
            // Мои очки — верные ответы на вопросы партнёра, и наоборот.
            let mineRight = qs.filter { !$0.item.mine && Quiz.answer(to: $0, in: rows) == $0.correct }.count
            let theirRight = qs.filter { $0.item.mine && Quiz.answer(to: $0, in: rows) == $0.correct }.count
            score(mineRight, theirRight)
            Button { writing = true } label: { Label("Задать вопрос о себе", systemImage: "plus.bubble.fill").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
            if qs.isEmpty {
                EmptyState(icon: "questionmark.bubble", text: "Придумай вопрос о себе и 4 варианта ответа. Партнёр выберет, а вы оба увидите, угадал(а) ли.")
            }
            ForEach(qs, id: \.item.id) { q in card(q) }
            ResetButton(section: "quiz", label: "Начать викторину заново") { Task { if let fresh = await TurnPlay.rows() { rows = fresh } } }
        }
        .sheet(isPresented: $writing, onDismiss: { Task { if let fresh = await TurnPlay.rows() { rows = fresh } } }) { NewQuizSheet() }
    }

    private func card(_ q: Quiz.Question) -> some View {
        let answer = Quiz.answer(to: q, in: rows)
        let open = q.item.mine || answer != nil  // верный ответ партнёра видно только после его выбора
        return VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: q.item.mine ? "Твой вопрос" : "Вопрос от " + (q.item.name.isEmpty ? "партнёра" : q.item.name))
                .font(.caption.weight(.heavy)).foregroundStyle(.secondary)
            Text(verbatim: q.item.title).font(.headline)
            ForEach(q.options.indices, id: \.self) { i in
                let mark = !open ? "" : i == q.correct ? " ✅" : i == answer ? " ❌" : ""
                choice(q.options[i] + mark, picked: answer == i) {
                    guard !q.item.mine, answer == nil else { return }
                    act($rows, $error) { try await TurnPlay.send("play_quizans", title: "\(i)", body: q.item.id.uuidString) }
                }
                .disabled(q.item.mine || answer != nil)
            }
            if let answer {
                verdict(answer == q.correct,
                        yes: q.item.mine ? "\(Thoughts.pronoun) угадал(а) 💞" : "Ты угадал(а)! 🎉",
                        no: q.item.mine ? "\(Thoughts.pronoun) не угадал(а) 😅" : "Не угадал(а) 😅")
            } else if q.item.mine {
                Text("Ждём ответа…").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct NewQuizSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var question = ""
    @State private var options = ["", "", "", ""]
    @State private var correct = 0
    @State private var busy = false
    @State private var error: String?

    private var ready: Bool {
        !question.trimmingCharacters(in: .whitespaces).isEmpty && options.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    CardSection("Вопрос о тебе") {
                        TextField("Например: мой любимый фильм?", text: $question, axis: .vertical).lineLimit(1...3).cuteInput()
                    }
                    CardSection("Варианты — отметь верный") {
                        ForEach(0..<4, id: \.self) { i in
                            HStack {
                                Button { correct = i } label: {
                                    Image(systemName: correct == i ? "checkmark.circle.fill" : "circle").font(.title2)
                                        .foregroundStyle(Color.love)
                                }
                                .accessibilityLabel("Верный ответ \(i + 1)")
                                TextField("Вариант \(i + 1)", text: $options[i]).cuteInput()
                            }
                        }
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Новый вопрос")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Отправить", action: send).disabled(!ready || busy) }
            }
        }
    }

    private func send() {
        busy = true
        let clean = options.map { $0.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces).prefix(120) }
        Task {
            defer { busy = false }
            do {
                try await TurnPlay.send("play_quiz", title: String(question.trimmingCharacters(in: .whitespacesAndNewlines).prefix(300)),
                                        body: (["\(correct)"] + clean.map(String.init)).joined(separator: "\n"))
                dismiss()
            } catch { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Морской бой

enum Sea {
    static let side = 8
    static let fleet = [4, 3, 2, 2, 1]

    struct Board {
        let ships: [[Int]]
        var cells: Set<Int> { Set(ships.flatMap { $0 }) }

        init(ships: [[Int]]) { self.ships = ships }
        init?(_ text: String) {
            let ships = text.split(separator: ";").map { $0.split(separator: ",").compactMap { Int($0) } }
            guard ships.map(\.count).sorted() == Sea.fleet.sorted(), Set(ships.flatMap { $0 }).count == Sea.fleet.reduce(0, +),
                  ships.flatMap({ $0 }).allSatisfy({ (0..<Sea.side * Sea.side).contains($0) }) else { return nil }
            self.ships = ships
        }
        var text: String { ships.map { $0.map(String.init).joined(separator: ",") }.joined(separator: ";") }
    }

    /// Случайная расстановка: корабли не касаются друг друга даже углами.
    static func random() -> Board {
        while true {
            var taken = Set<Int>()
            var ships: [[Int]] = []
            for size in fleet {
                var placed = false
                for _ in 0..<200 {
                    let across = Bool.random()
                    let r = Int.random(in: 0..<(across ? side : side - size + 1))
                    let c = Int.random(in: 0..<(across ? side - size + 1 : side))
                    let ship = (0..<size).map { across ? r * side + c + $0 : (r + $0) * side + c }
                    if ship.allSatisfy({ !taken.contains($0) }) {
                        ships.append(ship)
                        for cell in ship {
                            let (cr, cc) = (cell / side, cell % side)
                            for dr in -1...1 { for dc in -1...1 where (0..<side).contains(cr + dr) && (0..<side).contains(cc + dc) {
                                taken.insert((cr + dr) * side + cc + dc)
                            } }
                        }
                        placed = true
                        break
                    }
                }
                if !placed { break }
            }
            if ships.count == fleet.count { return Board(ships: ships) }
        }
    }

    struct State {
        var mine: Board?
        var theirs: Board?
        var myShots: [Int: Bool] = [:]     // по полю партнёра: клетка → попал
        var theirShots: [Int: Bool] = [:]  // по моему полю
        var myTurn = true
        var iWon = false
        var theyWon = false
        var over: Bool { iWon || theyWon }
        var ready: Bool { mine != nil && theirs != nil }
    }

    /// Попал — стреляет ещё раз, промах — ход переходит. Выстрелы не в свою очередь пропускаем.
    static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
        var s = State()
        let boards = TurnPlay.moves("play_seaboard", of: game, in: rows)
        s.mine = boards.last(where: { $0.mine }).flatMap { Board($0.title) }
        s.theirs = boards.last(where: { !$0.mine }).flatMap { Board($0.title) }
        s.myTurn = game.mine
        guard let mine = s.mine, let theirs = s.theirs else { return s }
        for shot in TurnPlay.moves("play_seashot", of: game, in: rows) {
            guard !s.over, let i = Int(shot.title), (0..<side * side).contains(i), shot.mine == s.myTurn else { continue }
            if shot.mine {
                guard s.myShots[i] == nil else { continue }
                let hit = theirs.cells.contains(i)
                s.myShots[i] = hit
                if !hit { s.myTurn = false }
                s.iWon = theirs.cells.allSatisfy { s.myShots[$0] == true }
            } else {
                guard s.theirShots[i] == nil else { continue }
                let hit = mine.cells.contains(i)
                s.theirShots[i] = hit
                if !hit { s.myTurn = true }
                s.theyWon = mine.cells.allSatisfy { s.theirShots[$0] == true }
            }
        }
        return s
    }

    static func sunk(_ cell: Int, _ board: Board?, _ shots: [Int: Bool]) -> Bool {
        guard let ship = board?.ships.first(where: { $0.contains(cell) }) else { return false }
        return ship.allSatisfy { shots[$0] == true }
    }
}

struct SeaBattleGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var draft = Sea.random()

    var body: some View {
        TurnScreen(title: "Морской бой ⚓", rows: $rows, error: $error) {
            GameHeader(title: "Морской бой", subtitle: "Корабли 4, 3, 2, 2 и 1. Попал — стреляй ещё", icon: "scope")
            let games = TurnPlay.games("play_sea", in: rows)
            let results = games.map { Sea.state($0, rows) }
            score(results.filter(\.iWon).count, results.filter(\.theyWon).count)
            if let game = TurnPlay.latest("play_sea", in: rows) {
                let s = Sea.state(game, rows)
                if s.mine == nil {
                    placement(game)
                } else if s.theirs == nil {
                    Text(verbatim: "Ждём, пока \(Thoughts.pronoun) расставит корабли…")
                        .font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity).card()
                    myField(s)
                } else {
                    battle(game, s)
                }
            } else {
                EmptyState(icon: "water.waves", text: "Нажми «Новая игра», расставь корабли и жди партнёра.")
                newGame
            }
            ResetButton(section: "sea", label: "Сбросить счёт") { Task { if let fresh = await TurnPlay.rows() { rows = fresh } } }
        }
    }

    private var newGame: some View {
        Button { act($rows, $error) { try await TurnPlay.send("play_sea") } } label: {
            Label("Новая игра", systemImage: "plus").wideButton()
        }
        .buttonStyle(CuteButtonStyle(filled: true))
    }

    private func placement(_ game: PairSpace.Item) -> some View {
        VStack(spacing: 12) {
            Text("Расставь корабли").font(.headline)
            CellGrid(side: Sea.side, cell: { i in ("", draft.cells.contains(i) ? Color.love.opacity(0.7) : Color.cardFill) })
            HStack(spacing: 10) {
                Button { withAnimation { draft = Sea.random() } } label: { Label("Перемешать", systemImage: "shuffle").wideButton() }
                    .buttonStyle(CuteButtonStyle())
                Button {
                    let board = draft
                    act($rows, $error) { try await TurnPlay.send("play_seaboard", title: board.text, body: game.id.uuidString) }
                } label: { Text("Готово").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
            }
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func battle(_ game: PairSpace.Item, _ s: Sea.State) -> some View {
        VStack(spacing: 14) {
            let text = s.iWon ? "Ты победил(а)! 🎉" : s.theyWon ? "\(Thoughts.pronoun) победил(а) 😏"
                : s.myTurn ? "Твой выстрел — жми на клетку" : "Стреляет \(Thoughts.pronoun)…"
            verdict(true, yes: text, no: "")
            VStack(spacing: 8) {
                Text(verbatim: "Поле: \(Thoughts.pronoun)").font(.headline)
                CellGrid(side: Sea.side, cell: { i in
                    switch s.myShots[i] {
                    case true?: return (Sea.sunk(i, s.theirs, s.myShots) ? "💥" : "🔥", Color.love.opacity(0.35))
                    case false?: return ("•", Color.cardFill.opacity(0.5))
                    case nil: return ("", Color.cardFill)
                    }
                }, tap: s.myTurn && !s.over ? { (i: Int) in
                    guard s.myShots[i] == nil else { return }
                    act($rows, $error) { try await TurnPlay.send("play_seashot", title: "\(i)", body: game.id.uuidString) }
                } : nil)
            }
            .card()
            myField(s)
            if s.over { newGame }
        }
    }

    private func myField(_ s: Sea.State) -> some View {
        VStack(spacing: 8) {
            Text("Твоё поле").font(.headline)
            CellGrid(side: Sea.side, cell: { i in
                let ship = s.mine?.cells.contains(i) == true
                switch s.theirShots[i] {
                case true?: return ("🔥", Color.love.opacity(0.7))
                case false?: return ("•", Color.cardFill.opacity(0.5))
                case nil: return ("", ship ? Color.love.opacity(0.45) : Color.cardFill)
                }
            })
            .padding(.horizontal, 40)
        }
        .card()
    }
}
