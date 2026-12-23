import SwiftUI

/// Игры по очереди из v19. Всё в pair_space, id игры лежит в body хода (detail пустой, чтобы не путать с ответами Games).
/// Крестики-нолики: `play_xo` (новая игра, X — тот, кто создал), `play_xomove` (title = клетка 0…8).
/// Викторина: `play_quiz` (title = вопрос, body = "верный\nвариант1\n…"), `play_quizans` (title = выбранный, body = id вопроса).
/// Морской бой — ниже, у `Sea` (v22) и `OldSea` (старые игры 8×8, только для счёта).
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
struct TurnScreen<Content: View>: View {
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
@MainActor func act(_ rows: Binding<[PairSpace.Item]>, _ failure: Binding<String?>, _ action: @escaping () async throws -> Void) {
    Task {
        do {
            try await action()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            if let fresh = await TurnPlay.rows() { rows.wrappedValue = fresh }
        } catch {
            Oops.retry = { act(rows, failure, action) }
            failure.wrappedValue = Oops.text(error)
        }
    }
}

func score(_ mine: Int, _ theirs: Int) -> some View {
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
        TurnScreen(title: "Крестики-нолики", rows: $rows, error: $error) {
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
                StakeCard(game: game, rows: $rows, error: $error, over: s.over, iWon: s.winner.map { $0 == meX })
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
        TurnScreen(title: "Викторина про нас", rows: $rows, error: $error) {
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
        let clean = options.map { $0.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces).prefix(500) }
        Task {
            defer { busy = false }
            do {
                try await TurnPlay.send("play_quiz", title: String(question.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000)),
                                        body: (["\(correct)"] + clean.map(String.init)).joined(separator: "\n"))
                dismiss()
            } catch { self.error = Oops.text(error) }
        }
    }
}

// MARK: - Морской бой 8×8 (до v22) — только для счёта старых игр

enum OldSea {
    static let side = 8
    static let fleet = [4, 3, 2, 2, 1]

    struct Board {
        let ships: [[Int]]
        var cells: Set<Int> { Set(ships.flatMap { $0 }) }

        init(ships: [[Int]]) { self.ships = ships }
        init?(_ text: String) {
            let ships = text.split(separator: ";").map { $0.split(separator: ",").compactMap { Int($0) } }
            guard ships.map(\.count).sorted() == OldSea.fleet.sorted(), Set(ships.flatMap { $0 }).count == OldSea.fleet.reduce(0, +),
                  ships.flatMap({ $0 }).allSatisfy({ (0..<OldSea.side * OldSea.side).contains($0) }) else { return nil }
            self.ships = ships
        }
        var text: String { ships.map { $0.map(String.init).joined(separator: ",") }.joined(separator: ";") }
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
}

// MARK: - Морской бой (v22)

/// Поле 10×10, флот 4, 3, 3, 2, 2, 2, 1, 1, 1, 1. Записи: `play_seax` (новая игра, body = classic/weapons,
/// первым стреляет создатель), `play_seaxboard` (title = "корабли|мины", body = id игры),
/// `play_seaxshot` (title = "s:клетка" выстрел, "r:" радар, "a:" налёт, "u:" подлодка; body = id игры).
/// Счёт — старые игры 8×8 (`OldSea`) плюс новые; сброс счёта — раздел "sea" для обоих.
enum Sea {
    static let side = 10
    static let fleet = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1]
    static let letters = Array("АБВГДЕЖЗИК")
    static func label(_ i: Int) -> String { "\(letters[i % side])\(i / side + 1)" }

    struct Board: Equatable {
        var ships: [[Int]]
        var mines: [Int] = []
        var cells: Set<Int> { Set(ships.flatMap { $0 }) }

        init(ships: [[Int]], mines: [Int] = []) { self.ships = ships; self.mines = mines }
        init?(_ text: String) {
            let parts = text.split(separator: "|", omittingEmptySubsequences: false)
            let ships = (parts.first ?? "").split(separator: ";").map { $0.split(separator: ",").compactMap { Int($0) } }
            let mines = parts.count > 1 ? parts[1].split(separator: ",").compactMap { Int($0) } : []
            guard Sea.valid(ships), mines.count <= 2, mines.allSatisfy({ (0..<100).contains($0) }),
                  Set(mines).isDisjoint(with: Set(ships.flatMap { $0 })) else { return nil }
            self.ships = ships
            self.mines = mines
        }
        var text: String {
            ships.map { $0.map(String.init).joined(separator: ",") }.joined(separator: ";") + "|" + mines.map(String.init).joined(separator: ",")
        }
    }

    /// Клетки вокруг корабля (и по углам), без самого корабля.
    static func around(_ ship: [Int]) -> Set<Int> {
        var out = Set<Int>()
        for cell in ship {
            let (r, c) = (cell / side, cell % side)
            for dr in -1...1 { for dc in -1...1 where (0..<side).contains(r + dr) && (0..<side).contains(c + dc) {
                out.insert((r + dr) * side + c + dc)
            } }
        }
        return out.subtracting(ship)
    }

    /// Прямой корабль подряд внутри поля.
    static func straight(_ ship: [Int]) -> Bool {
        let s = ship.sorted()
        guard let first = s.first, s.allSatisfy({ (0..<side * side).contains($0) }) else { return false }
        if s.allSatisfy({ $0 / side == first / side }) { return zip(s, s.dropFirst()).allSatisfy { $1 == $0 + 1 } }
        return zip(s, s.dropFirst()).allSatisfy { $1 == $0 + side }
    }

    /// Флот полный, корабли прямые и не касаются друг друга даже углами.
    static func valid(_ ships: [[Int]]) -> Bool {
        guard ships.map(\.count).sorted() == fleet.sorted(), ships.allSatisfy(straight) else { return false }
        for (i, ship) in ships.enumerated() {
            let zone = around(ship).union(ship)
            for other in ships[(i + 1)...] where !zone.isDisjoint(with: other) { return false }
        }
        return true
    }

    static func random(mines: Bool) -> Board {
        while true {
            var ships: [[Int]] = []
            for size in fleet {
                let options = (0..<200).lazy.map { _ -> [Int] in
                    let across = Bool.random()
                    let r = Int.random(in: 0..<(across ? side : side - size + 1))
                    let c = Int.random(in: 0..<(across ? side - size + 1 : side))
                    return (0..<size).map { across ? r * side + c + $0 : (r + $0) * side + c }
                }
                guard let ship = options.first(where: { valid(ships + [$0], partial: true) }) else { break }
                ships.append(ship)
            }
            guard ships.count == fleet.count else { continue }
            let water = Array(Set(0..<side * side).subtracting(ships.flatMap { $0 })).shuffled()
            return Board(ships: ships, mines: mines ? Array(water.prefix(2)) : [])
        }
    }

    /// Проверка без требования полного флота — для расстановки по одному.
    static func valid(_ ships: [[Int]], partial: Bool) -> Bool {
        guard ships.allSatisfy(straight) else { return false }
        for (i, ship) in ships.enumerated() {
            let zone = around(ship).union(ship)
            for other in ships[(i + 1)...] where !zone.isDisjoint(with: other) { return false }
        }
        return true
    }

    enum Mark { case miss, hit, mine, auto }

    struct State {
        var weapons = false
        var boards: [Board?] = [nil, nil]          // 0 — моё, 1 — партнёра
        var fire: [[Int: Mark]] = [[:], [:]]       // fire[p] — выстрелы игрока p по чужому полю
        var hidden: [Set<Int>] = [[], []]          // выстрелы подлодкой — сопернику не видны до конца
        var radar: [[(cell: Int, found: Bool)]] = [[], []]
        var spotted: [Set<Int>] = [[], []]         // чужие клетки кораблей, раскрытые миной
        var used: [Set<String>] = [[], []]
        var turn = 0
        var won: Int?
        var over: Bool { won != nil }
        var ready: Bool { boards[0] != nil && boards[1] != nil }
        var myTurn: Bool { ready && !over && turn == 0 }

        func sunk(_ cell: Int, by p: Int) -> Bool {
            guard let ship = boards[1 - p]?.ships.first(where: { $0.contains(cell) }) else { return false }
            return ship.allSatisfy { fire[p][$0] == .hit }
        }
        func shipsLeft(of p: Int) -> Int {
            boards[p]?.ships.filter { !$0.allSatisfy { fire[1 - p][$0] == .hit } }.count ?? fleet.count
        }
    }

    /// Повтор всех ходов. Ход не в свою очередь, повторный выстрел или оружие второй раз — пропускаем.
    static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
        var s = State()
        s.weapons = game.body == "weapons"
        let boards = TurnPlay.moves("play_seaxboard", of: game, in: rows)
        s.boards[0] = boards.last(where: { $0.mine }).flatMap { Board($0.title) }
        s.boards[1] = boards.last(where: { !$0.mine }).flatMap { Board($0.title) }
        s.turn = game.mine ? 0 : 1
        guard let b0 = s.boards[0], let b1 = s.boards[1] else { return s }
        let all = [b0, b1]
        for shot in TurnPlay.moves("play_seaxshot", of: game, in: rows) {
            let p = shot.mine ? 0 : 1, q = 1 - p
            let parts = shot.title.split(separator: ":").map(String.init)
            guard !s.over, p == s.turn, parts.count == 2, let cell = Int(parts[1]), (0..<side * side).contains(cell) else { continue }
            let kind = parts[0]
            guard ["s", "r", "a", "u"].contains(kind), kind == "s" || (s.weapons && !s.used[p].contains(kind)) else { continue }
            let target = all[q]
            if kind == "r" {
                let (r, c) = (cell / side, cell % side)
                var area: [Int] = []
                for dr in -1...1 { for dc in -1...1 where (0..<side).contains(r + dr) && (0..<side).contains(c + dc) {
                    area.append((r + dr) * side + c + dc)
                } }
                s.radar[p].append((cell, !target.cells.isDisjoint(with: area)))
                s.used[p].insert(kind)
                s.turn = q
                continue
            }
            var cells = [cell]
            if kind == "a" {  // налёт: 3 клетки в ряд по горизонтали, сдвинуты внутрь поля
                let start = min(max(cell % side - 1, 0), side - 3) + cell / side * side
                cells = [start, start + 1, start + 2]
            }
            cells = cells.filter { s.fire[p][$0] == nil || s.fire[p][$0] == .auto }
            guard !cells.isEmpty else { continue }
            var hit = false, mine = false
            for c in cells {
                if target.cells.contains(c) {
                    s.fire[p][c] = .hit
                    hit = true
                    if let ship = target.ships.first(where: { $0.contains(c) }), ship.allSatisfy({ s.fire[p][$0] == .hit }) {
                        for n in around(ship) where s.fire[p][n] == nil { s.fire[p][n] = .auto }
                    }
                } else if target.mines.contains(c) {
                    s.fire[p][c] = .mine
                    mine = true
                } else {
                    s.fire[p][c] = .miss
                }
                if kind == "u" { s.hidden[p].insert(c) }
            }
            if mine {  // мина раскрывает сопернику одну клетку корабля стрелявшего — одинаково на обоих телефонах
                let open = all[p].cells.subtracting(s.spotted[q]).filter { s.fire[q][$0] != .hit }.sorted()
                if !open.isEmpty {
                    let seed = shot.id.uuidString.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
                    s.spotted[q].insert(open[seed % open.count])
                }
            }
            if kind != "s" { s.used[p].insert(kind) }
            if target.cells.allSatisfy({ s.fire[p][$0] == .hit }) { s.won = p }
            if !hit { s.turn = q }
        }
        return s
    }

    // MARK: подглядывание (v42)

    /// Приписка к полю: «этот телефон умеет показать, что за ним подглядывают». Старые версии её пропускают.
    static let peekTag = "|peek"
    /// «Использовать читы» в «Мой профиль» → «⋯»: подглядывать во всех играх, партнёр это видит.
    static let cheatKey = "sea.cheats"

    static func modeName(_ mode: String) -> String {
        switch mode {
        case "weapons": "С оружием"
        case "strip": "На раздевание 🔥"
        default: "Классика"
        }
    }

    /// Подглядывать можно, только если поле партнёра отправила версия, которая ему об этом скажет.
    static func canPeek(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> Bool {
        TurnPlay.moves("play_seaxboard", of: game, in: rows).last { !$0.mine }?.title.hasSuffix(peekTag) == true
    }

    /// true — подглядывает сейчас, false — подглядывал(а) раньше, nil — ни разу за игру.
    static func peek(_ game: PairSpace.Item, _ rows: [PairSpace.Item], mine: Bool) -> Bool? {
        TurnPlay.moves("play_seaxpeek", of: game, in: rows).last { $0.mine == mine }.map { $0.title == "on" }
    }

    static func checkRules() {
        let b = random(mines: true)
        assert(Board(b.text + peekTag) == b)
        assert(valid(b.ships) && b.mines.count == 2 && Board(b.text) == b)
        assert(!valid([[0, 1, 2, 3]]) && !valid([[0], [11]], partial: true))  // неполный флот, касание углом
        assert(straight([5, 6, 7]) && !straight([8, 9, 10]) && straight([3, 13, 23]))
    }
}

struct SeaBattleGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var draft: Sea.Board?
    @State private var weapon = "s"
    /// Неначатая игра, вместо которой выбирают другой режим. Новая игра приходит с другим id — выбор закрывается сам.
    @State private var switching: UUID?
    @AppStorage(Sea.cheatKey, store: Store.defaults) private var cheats = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TurnScreen(title: "Морской бой", rows: $rows, error: $error) {
            GameHeader(title: "Морской бой", subtitle: "Поле 10×10. Попал — стреляй ещё", icon: "scope")
            let cut = Games.cutoff("sea", rows)
            let old = rows.filter { $0.kind == "play_sea" && $0.created_ms > cut }.map { OldSea.state($0, rows) }
            let games = rows.filter { $0.kind == "play_seax" && $0.created_ms > cut }
            let results = games.map { Sea.state($0, rows) }
            score(old.filter(\.iWon).count + results.filter { $0.won == 0 }.count,
                  old.filter(\.theyWon).count + results.filter { $0.won == 1 }.count)
            if let game = games.max(by: { $0.created_ms < $1.created_ms }) {
                let s = Sea.state(game, rows)
                let waiting = s.boards[0] == nil || s.boards[1] == nil
                Text(verbatim: "Режим: \(Sea.modeName(game.body))").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity)
                if waiting && switching == game.id {
                    newGame
                } else if s.boards[0] == nil {
                    // .id: у новой игры своя расстановка, черновик создаётся заново в onAppear.
                    placement(game, weapons: s.weapons).id(game.id)
                } else if s.boards[1] == nil {
                    Text(verbatim: "Ждём, пока \(Thoughts.pronoun) расставит корабли…")
                        .font(.subheadline).foregroundStyle(.secondary).frame(maxWidth: .infinity).card()
                    myField(game, s)
                } else {
                    battle(game, s)
                    if game.body == "strip" { HotGames.SeaStripCard(state: s) }
                }
                if waiting {
                    Button { switching = switching == game.id ? nil : game.id } label: {
                        Label(switching == game.id ? "Оставить этот режим" : "Выбрать другой режим",
                              systemImage: switching == game.id ? "arrow.uturn.backward" : "arrow.left.arrow.right").wideButton()
                    }
                    .buttonStyle(CuteButtonStyle())
                }
                StakeCard(game: game, rows: $rows, error: $error, over: s.over, iWon: s.won.map { $0 == 0 })
            } else {
                EmptyState(icon: "water.waves", text: "Выбери режим, расставь корабли и жди партнёра. Кто начал — стреляет первым.")
                newGame
            }
            ResetButton(section: "sea", label: "Сбросить счёт") { Task { if let fresh = await TurnPlay.rows() { rows = fresh } } }
        }
        .task { Sea.checkRules() }
    }

    private var newGame: some View {
        VStack(spacing: 10) {
            Text("Новая игра").font(.headline)
            ChoiceRow {
                Button { start("classic") } label: { Label("Классика", systemImage: "scope").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                Button { start("weapons") } label: { Label("С оружием", systemImage: "bolt.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
            }
            Text("С оружием: 💣 2 мины на своём поле, по разу 📡 радар 3×3, ✈️ налёт на 3 клетки и 🌊 тихий выстрел подлодкой.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            if Games.adultUnlocked {
                Button { start("strip") } label: { Label("На раздевание 🔥", systemImage: "flame.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle())
                Text("18+: потопили твой корабль — снимаешь вещь или выполняешь фант. Чем больше корабль, тем смелее.")
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func start(_ mode: String) {
        draft = nil
        act($rows, $error) { try await TurnPlay.send("play_seax", body: mode) }
    }

    // MARK: расстановка

    private func placement(_ game: PairSpace.Item, weapons: Bool) -> some View {
        // Черновик от прошлой игры другого режима не годится: в «Классике» мин нет.
        let board = draft.flatMap { $0.mines.isEmpty != weapons ? $0 : nil } ?? Sea.random(mines: weapons)
        return VStack(spacing: 12) {
            Text("Расставь корабли").font(.headline)
            Text("Тяни корабль пальцем, нажми — повернётся. Корабли не должны касаться.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            PlacementGrid(board: Binding(get: { board }, set: { draft = $0 }))
            HStack(spacing: 10) {
                Button { withAnimation(.snappy) { draft = Sea.random(mines: weapons) } } label: {
                    Label("Случайно", systemImage: "shuffle").wideButton()
                }
                .buttonStyle(CuteButtonStyle())
                Button {
                    let ready = board
                    act($rows, $error) { try await TurnPlay.send("play_seaxboard", title: ready.text + Sea.peekTag, body: game.id.uuidString) }
                } label: { Text("Готово").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
            }
        }
        .frame(maxWidth: .infinity)
        .card()
        .onAppear { draft = board }
    }

    // MARK: бой

    private func battle(_ game: PairSpace.Item, _ s: Sea.State) -> some View {
        let hits = s.fire.map { $0.values.filter { $0 == .hit }.count }
        let misses = s.fire.map { $0.values.filter { $0 != .hit }.count }
        // Корабли открываются только после того, как запись «подглядывает» дошла до сервера: партнёр её увидит.
        let peeking = cheats && !s.over && Sea.canPeek(game, rows) && Sea.peek(game, rows, mine: true) == true
        return VStack(spacing: 14) {
            let text = s.won == 0 ? "Ты победил(а)! 🎉" : s.won == 1 ? "\(Thoughts.pronoun) победил(а) 😏"
                : s.myTurn ? "Твой ход — жми на клетку" : "Стреляет \(Thoughts.pronoun)…"
            verdict(s.won != 1, yes: text, no: text)
            HStack {
                Text(verbatim: "Кораблей у тебя: \(s.shipsLeft(of: 0))")
                Spacer()
                Text(verbatim: "У \(Thoughts.pronoun): \(s.shipsLeft(of: 1))")
            }
            .font(.subheadline.weight(.bold))
            .contentTransition(.numericText())
            .animation(.snappy, value: s.shipsLeft(of: 1) + s.shipsLeft(of: 0))
            if s.weapons && !s.over { weaponPicker(s) }
            VStack(spacing: 8) {
                Text(verbatim: "Поле: \(Thoughts.pronoun)").font(.headline)
                SeaGrid(look: { i in enemyCell(i, s, peeking: peeking) }, tap: s.myTurn ? { i in shoot(i, game, s) } : nil)
                if !s.over { cheatNote(game) }
            }
            .card()
            myField(game, s)
            if s.over { newGame }
        }
        .task(id: "\(game.id)|\(cheats)|\(Sea.canPeek(game, rows))|\(s.over)") { await syncCheats(game, over: s.over) }
        .sensoryFeedback(.impact(weight: .heavy), trigger: hits)
        .sensoryFeedback(.impact(weight: .light), trigger: misses)
        .sensoryFeedback(.success, trigger: s.won == 0)
    }

    /// Читы включаются в «Мой профиль» → «⋯». Здесь только подпись, партнёр видит свою под своим полем.
    @ViewBuilder private func cheatNote(_ game: PairSpace.Item) -> some View {
        if cheats {
            Text(verbatim: Sea.canPeek(game, rows) ? "Читы включены. \(Thoughts.pronoun) видит, что ты подглядываешь"
                 : "Читы сработают в новой игре, когда у вас обоих будет v42 или новее")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }

    /// Доводит запись «подглядывает» до выбора в профиле. Нет сети — пробует снова, корабли до этого закрыты.
    private func syncCheats(_ game: PairSpace.Item, over: Bool) async {
        guard !over, Sea.canPeek(game, rows), (Sea.peek(game, rows, mine: true) == true) != cheats else { return }
        while !Task.isCancelled {
            do {
                let pair = try TurnPlay.pair
                try await PairSpace.send("play_seaxpeek", title: cheats ? "on" : "off", body: game.id.uuidString,
                                         id: PairSpace.slot("seaxpeek.\(game.id.uuidString)", in: pair), pair: pair)
                if let fresh = await TurnPlay.rows() { rows = fresh }
                return
            } catch { try? await Task.sleep(for: .seconds(5)) }
        }
    }

    private func weaponPicker(_ s: Sea.State) -> some View {
        let items = [("s", "🎯", "Выстрел"), ("r", "📡", "Радар"), ("a", "✈️", "Налёт"), ("u", "🌊", "Подлодка")]
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 4), spacing: 6) {
            ForEach(items, id: \.0) { item in
                let spent = item.0 != "s" && s.used[0].contains(item.0)
                Button { weapon = item.0 } label: {
                    VStack(spacing: 2) {
                        Text(item.1).font(.title3)
                        Text(item.2).font(.system(size: 11, weight: .semibold, design: .rounded)).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 52)
                }
                .buttonStyle(CuteButtonStyle(filled: weapon == item.0, compact: true))
                .disabled(spent)
                .opacity(spent ? 0.4 : 1)
                .accessibilityLabel(item.2 + (spent ? ", использовано" : ""))
            }
        }
        .sensoryFeedback(.selection, trigger: weapon)
        .onChange(of: s.used[0]) { _, used in if used.contains(weapon) { weapon = "s" } }
    }

    private func shoot(_ i: Int, _ game: PairSpace.Item, _ s: Sea.State) {
        let kind = s.weapons && !s.used[0].contains(weapon) ? weapon : "s"
        if kind == "s" || kind == "u" {
            guard s.fire[0][i] == nil || s.fire[0][i] == .auto else { return }
        }
        weapon = "s"
        act($rows, $error) { try await TurnPlay.send("play_seaxshot", title: "\(kind):\(i)", body: game.id.uuidString) }
    }

    private func enemyCell(_ i: Int, _ s: Sea.State, peeking: Bool) -> SeaGrid.Cell {
        let scanned = s.radar[0].first { r in abs(r.cell / 10 - i / 10) <= 1 && abs(r.cell % 10 - i % 10) <= 1 }
        let tint = scanned.map { $0.found ? Color.orange.opacity(0.3) : Color.blue.opacity(0.15) } ?? Color.cardFill
        switch s.fire[0][i] {
        case .hit?: return .init(text: s.sunk(i, by: 0) ? "💥" : "🔥", fill: Color.love.opacity(0.4), pop: true)
        case .mine?: return .init(text: "💣", fill: Color.orange.opacity(0.35), pop: true)
        case .miss?: return .init(text: "💧", fill: Color.blue.opacity(0.12), pop: true)
        case .auto?: return .init(text: "·", fill: Color.cardFill.opacity(0.5))
        case nil:
            if s.spotted[0].contains(i) { return .init(text: "👁", fill: Color.love.opacity(0.2)) }
            if s.over, s.boards[1]?.cells.contains(i) == true { return .init(text: "", fill: Color.love.opacity(0.25)) }
            if peeking, s.boards[1]?.cells.contains(i) == true { return .init(text: "🚢", fill: Color.green.opacity(0.3)) }
            return .init(text: "", fill: tint)
        }
    }

    private func myField(_ game: PairSpace.Item, _ s: Sea.State) -> some View {
        VStack(spacing: 8) {
            Text("Твоё поле").font(.headline)
            SeaGrid(look: { i in
                let ship = s.boards[0]?.cells.contains(i) == true
                let mine = s.boards[0]?.mines.contains(i) == true
                let base = ship ? Color.love.opacity(0.45) : Color.cardFill
                let shot = s.fire[1][i].flatMap { s.over || !s.hidden[1].contains(i) ? $0 : nil }
                switch shot {
                case .hit?: return .init(text: "🔥", fill: Color.love.opacity(0.75), pop: true)
                case .mine?: return .init(text: "💥", fill: Color.orange.opacity(0.4), pop: true)
                case .miss?: return .init(text: "💧", fill: Color.blue.opacity(0.12), pop: true)
                default: return .init(text: mine ? "💣" : s.spotted[1].contains(i) ? "👁" : "", fill: base)
                }
            })
            if let now = Sea.peek(game, rows, mine: false) {
                Label {
                    Text(verbatim: now && !s.over ? "\(Thoughts.pronoun) видит твои корабли" : "\(Thoughts.pronoun) подглядывал(а) в этой игре")
                } icon: { Image(systemName: "eye.fill") }
                .font(.caption).foregroundStyle(Color.love)
                .frame(maxWidth: .infinity)
            }
            if !s.spotted[1].isEmpty {
                Text("👁 — эти клетки \(Thoughts.pronoun) узнал(а) из-за твоей мины").font(.caption2).foregroundStyle(.secondary)
            }
        }
        .card()
    }
}

/// Поле 10×10 с подписями А–К и 1–10. Новые отметки появляются с лёгким «хлопком».
private struct SeaGrid: View {
    struct Cell { var text: String; var fill: Color; var pop = false }
    let look: (Int) -> Cell
    var tap: ((Int) -> Void)?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Grid(horizontalSpacing: 2, verticalSpacing: 2) {
            GridRow {
                Color.clear.frame(width: 16, height: 14)
                ForEach(0..<Sea.side, id: \.self) { c in
                    Text(String(Sea.letters[c])).font(.system(size: 10, weight: .bold, design: .rounded)).foregroundStyle(.secondary)
                }
            }
            ForEach(0..<Sea.side, id: \.self) { r in
                GridRow {
                    Text("\(r + 1)").font(.system(size: 10, weight: .bold, design: .rounded)).foregroundStyle(.secondary)
                        .frame(width: 16)
                    ForEach(0..<Sea.side, id: \.self) { c in
                        let i = r * Sea.side + c
                        let cell = look(i)
                        Button { tap?(i) } label: {
                            cell.fill
                                .aspectRatio(1, contentMode: .fit)
                                .overlay {
                                    Text(verbatim: cell.text).font(.system(size: 14))
                                        .id(cell.text)
                                        .transition(reduceMotion ? .opacity : .scale(scale: 0.4).combined(with: .opacity))
                                }
                                .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                                .animation(.spring(duration: 0.3, bounce: 0.4), value: cell.text)
                        }
                        .buttonStyle(.plain)
                        .disabled(tap == nil)
                        .accessibilityLabel(Sea.label(i) + (cell.text.isEmpty ? "" : " " + cell.text))
                    }
                }
            }
        }
    }
}

/// Расстановка: тянешь корабль — он переезжает, если не касается других; короткое нажатие — поворот.
private struct PlacementGrid: View {
    @Binding var board: Sea.Board
    @State private var dragging: Int?      // номер корабля
    @State private var preview: [Int]?
    @State private var refused = 0

    var body: some View {
        GeometryReader { geo in
            let size = geo.size.width / CGFloat(Sea.side)
            ZStack(alignment: .topLeading) {
                ForEach(0..<Sea.side * Sea.side, id: \.self) { i in
                    let ship = board.cells.contains(i)
                    let ghost = preview?.contains(i) == true
                    let ok = preview.map(isFree) ?? true
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(ghost ? (ok ? Color.green.opacity(0.5) : Color.red.opacity(0.45))
                              : ship ? Color.love.opacity(dragging.map { board.ships[$0].contains(i) } == true ? 0.3 : 0.7) : Color.cardFill)
                        .overlay { if board.mines.contains(i) { Text("💣").font(.system(size: 13)) } }
                        .frame(width: size - 2, height: size - 2)
                        .position(x: (CGFloat(i % Sea.side) + 0.5) * size, y: (CGFloat(i / Sea.side) + 0.5) * size)
                }
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { g in
                    let start = cell(at: g.startLocation, size)
                    if dragging == nil { dragging = board.ships.firstIndex { $0.contains(start) } }
                    guard let n = dragging else { return }
                    preview = tapped(g) ? nil : shift(board.ships[n], from: start, to: cell(at: g.location, size))
                }
                .onEnded { g in
                    defer { dragging = nil; preview = nil }
                    guard let n = dragging else { return }
                    let next = tapped(g) ? rotate(board.ships[n])
                        : shift(board.ships[n], from: cell(at: g.startLocation, size), to: cell(at: g.location, size))
                    if let next, isFree(next, except: n) {
                        withAnimation(.snappy) { board.ships[n] = next }
                    } else { refused += 1 }
                })
        }
        .aspectRatio(1, contentMode: .fit)
        .sensoryFeedback(.selection, trigger: board)
        .sensoryFeedback(.error, trigger: refused)
        .accessibilityElement()
        .accessibilityLabel("Поле расстановки. Нажми «Случайно», чтобы расставить корабли автоматически.")
    }

    private func tapped(_ g: DragGesture.Value) -> Bool { abs(g.translation.width) + abs(g.translation.height) < 8 }

    private func cell(at p: CGPoint, _ size: CGFloat) -> Int {
        let c = min(max(Int(p.x / size), 0), Sea.side - 1), r = min(max(Int(p.y / size), 0), Sea.side - 1)
        return r * Sea.side + c
    }

    /// Сдвиг корабля на разницу строк и столбцов; nil, если вылезает за поле.
    private func shift(_ ship: [Int], from: Int, to: Int) -> [Int]? {
        let dr = to / Sea.side - from / Sea.side, dc = to % Sea.side - from % Sea.side
        let moved = ship.map { ($0 / Sea.side + dr, $0 % Sea.side + dc) }
        guard moved.allSatisfy({ (0..<Sea.side).contains($0.0) && (0..<Sea.side).contains($0.1) }) else { return nil }
        return moved.map { $0.0 * Sea.side + $0.1 }
    }

    /// Поворот вокруг первой клетки: горизонтальный становится вертикальным и наоборот.
    private func rotate(_ ship: [Int]) -> [Int]? {
        guard ship.count > 1, let head = ship.min() else { return nil }
        let across = ship.allSatisfy { $0 / Sea.side == head / Sea.side }
        let next = (0..<ship.count).map { across ? head + $0 * Sea.side : head + $0 }
        return Sea.straight(next) && next.allSatisfy({ (0..<100).contains($0) }) ? next : nil
    }

    private func isFree(_ ship: [Int]) -> Bool { isFree(ship, except: dragging ?? -1) }

    private func isFree(_ ship: [Int], except n: Int) -> Bool {
        var ships = board.ships
        if ships.indices.contains(n) { ships[n] = ship } else { return false }
        return Sea.valid(ships) && Set(board.mines).isDisjoint(with: ship)
    }
}

// MARK: - Четыре в ряд (v31)

/// `play_four` — новая игра (первым ходит создатель), `play_fourmove` — title = столбец 0…6, body = id игры.
enum Four {
    static let cols = 7, rows = 6

    struct State {
        var cells = [Bool?](repeating: nil, count: Four.cols * Four.rows)  // true — фишка создателя; ряд 0 — верхний
        var firstTurn = true
        var winner: Bool?
        var line: [Int] = []
        var full: Bool { !cells.contains(nil) }
        var over: Bool { winner != nil || full }

        func top(_ c: Int) -> Int? { (0..<Four.rows).reversed().first { cells[$0 * Four.cols + c] == nil } }

        /// Фишка падает вниз столбца. Возвращает false, если ход невозможен.
        mutating func drop(_ c: Int, first: Bool) -> Bool {
            guard !over, (0..<Four.cols).contains(c), first == firstTurn, let r = top(c) else { return false }
            let i = r * Four.cols + c
            cells[i] = first
            for (dr, dc) in [(0, 1), (1, 0), (1, 1), (1, -1)] {
                var run = [i]
                for sign in [1, -1] {
                    var rr = r + dr * sign, cc = c + dc * sign
                    while (0..<Four.rows).contains(rr), (0..<Four.cols).contains(cc), cells[rr * Four.cols + cc] == first {
                        run.append(rr * Four.cols + cc); rr += dr * sign; cc += dc * sign
                    }
                }
                if run.count >= 4 { winner = first; line = run; break }
            }
            firstTurn.toggle()
            return true
        }
    }

    static func state(_ game: PairSpace.Item, _ rows: [PairSpace.Item]) -> State {
        var s = State()
        for move in TurnPlay.moves("play_fourmove", of: game, in: rows) {
            guard let c = Int(move.title) else { continue }
            _ = s.drop(c, first: move.mine == game.mine)
        }
        return s
    }

    static func check() {
        var s = State()
        for c in [0, 1, 0, 1, 0, 1, 0] { _ = s.drop(c, first: s.firstTurn) }
        assert(s.winner == true && s.line.count == 4)
        var d = State()
        for c in [0, 1, 1, 2, 2, 3, 2, 3, 3, 6, 3] { _ = d.drop(c, first: d.firstTurn) }
        assert(d.winner == true)  // диагональ
        var f = State()
        assert(f.drop(0, first: false) == false && f.drop(9, first: true) == false)  // не в свою очередь / нет столбца
    }
}

struct FourGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?

    var body: some View {
        TurnScreen(title: "Четыре в ряд", rows: $rows, error: $error) {
            GameHeader(title: "Четыре в ряд", subtitle: "Бросайте фишки по очереди. Собери 4 в ряд — по прямой или наискосок", icon: "circle.grid.3x3.fill")
            let games = TurnPlay.games("play_four", in: rows)
            let wins = games.map { g -> Bool? in Four.state(g, rows).winner.map { $0 == g.mine } }
            score(wins.filter { $0 == true }.count, wins.filter { $0 == false }.count)
            if let game = TurnPlay.latest("play_four", in: rows) {
                let s = Four.state(game, rows)
                let meFirst = game.mine
                let myTurn = !s.over && s.firstTurn == meFirst
                VStack(spacing: 14) {
                    Text(verbatim: status(s, meFirst: meFirst, myTurn: myTurn)).font(.headline).multilineTextAlignment(.center)
                    HStack(spacing: 4) {
                        ForEach(0..<Four.cols, id: \.self) { c in
                            Button {
                                guard myTurn, s.top(c) != nil else { return }
                                act($rows, $error) { try await TurnPlay.send("play_fourmove", title: "\(c)", body: game.id.uuidString) }
                            } label: {
                                VStack(spacing: 4) {
                                    ForEach(0..<Four.rows, id: \.self) { r in
                                        let i = r * Four.cols + c
                                        Circle()
                                            .fill(s.cells[i].map { $0 == meFirst ? Color.love : Color.yellow } ?? Color.primary.opacity(0.08))
                                            .overlay(Circle().stroke(Color.white, lineWidth: s.line.contains(i) ? 3 : 0))
                                            .aspectRatio(1, contentMode: .fit)
                                    }
                                }
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .disabled(!myTurn || s.top(c) == nil)
                            .accessibilityLabel("Столбец \(c + 1)")
                        }
                    }
                    .padding(8)
                    .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .animation(.spring(duration: 0.35, bounce: 0.3), value: s.cells)
                    Text(verbatim: "Твои фишки — цвета темы, у \(Thoughts.pronoun) — жёлтые. Нажми на столбец, чтобы бросить фишку.")
                        .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .card()
                StakeCard(game: game, rows: $rows, error: $error, over: s.over, iWon: s.winner.map { $0 == meFirst })
                if s.over { newGame }
            } else {
                EmptyState(icon: "circle.grid.3x3", text: "Начни игру — ты ходишь первым(ой).")
                newGame
            }
            ResetButton(section: "four", label: "Сбросить счёт") { Task { if let fresh = await TurnPlay.rows() { rows = fresh } } }
        }
        .onAppear { Four.check() }
    }

    private var newGame: some View {
        Button { act($rows, $error) { try await TurnPlay.send("play_four") } } label: {
            Label("Новая игра", systemImage: "plus").wideButton()
        }
        .buttonStyle(CuteButtonStyle(filled: true))
    }

    private func status(_ s: Four.State, meFirst: Bool, myTurn: Bool) -> String {
        if let w = s.winner { return w == meFirst ? "Ты победил(а)! 🎉" : "\(Thoughts.pronoun) победил(а) 😏" }
        if s.full { return "Ничья 🤝" }
        return myTurn ? "Твой ход" : "Ходит \(Thoughts.pronoun)…"
    }
}
