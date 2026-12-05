import SwiftUI

/// Что ждёт тебя в игре (v23): значок на плитке и блок «Ждут тебя» на вкладке «Игры».
/// Считается по тем же данным, что и сами игры: ответы `Games.mine/partner` и записи `play_*`.
enum GameStatus: Equatable {
    case yourTurn(String)    // «Твой ход», «Расставь корабли», «Проверь ответ»
    case waiting(Int)        // партнёр уже ответил, ты ещё нет
    case progress(Int, Int)  // отвечено из всего
    case done

    var needsYou: Bool {
        switch self {
        case .yourTurn, .waiting: return true
        case .progress, .done: return false
        }
    }

    var label: String {
        switch self {
        case .yourTurn(let text): return text
        case .waiting(let n): return "Ждут ответа: \(n)"
        case .progress(let mine, let total): return "\(mine) из \(total)"
        case .done: return "Пройдено"
        }
    }

    /// Игра с вопросами: сколько вопросов партнёр уже ответил, а ты нет.
    static func round(_ section: String, count: Int) -> GameStatus {
        keys((0..<count).map { Games.key(section, $0) })
    }

    /// То же для любого набора ключей ответов.
    static func keys(_ keys: [String]) -> GameStatus {
        let count = keys.count
        let waiting = keys.filter { Games.partner[$0] != nil && Games.mine[$0] == nil }.count
        let mine = keys.filter { Games.mine[$0] != nil }.count
        if waiting > 0 { return .waiting(waiting) }
        return mine >= count ? .done : .progress(mine, count)
    }

    static func ticTacToe(_ rows: [PairSpace.Item]) -> GameStatus? {
        guard let game = TurnPlay.latest("play_xo", in: rows) else { return nil }
        let s = XO.state(game, rows)
        return !s.over && s.xTurn == game.mine ? .yourTurn("Твой ход") : nil
    }

    static func four(_ rows: [PairSpace.Item]) -> GameStatus? {
        guard let game = TurnPlay.latest("play_four", in: rows) else { return nil }
        let s = Four.state(game, rows)
        return !s.over && s.firstTurn == game.mine ? .yourTurn("Твой ход") : nil
    }

    static func seaBattle(_ rows: [PairSpace.Item]) -> GameStatus? {
        let cut = Games.cutoff("sea", rows)
        guard let game = rows.filter({ $0.kind == "play_seax" && $0.created_ms > cut }).max(by: { $0.created_ms < $1.created_ms })
        else { return nil }
        let s = Sea.state(game, rows)
        if s.boards[0] == nil { return .yourTurn("Расставь корабли") }
        return s.myTurn ? .yourTurn("Твой ход") : nil
    }

    static func quiz(_ rows: [PairSpace.Item]) -> GameStatus? {
        let open = Quiz.questions(rows).filter { !$0.item.mine && Quiz.answer(to: $0, in: rows) == nil }.count
        return open > 0 ? .waiting(open) : nil
    }

    /// «Горячо — холодно»: партнёр загадал место, а ты ещё не нашёл(ла).
    static func hotCold(_ rows: [PairSpace.Item]) -> GameStatus? {
        guard let game = TurnPlay.latest("play_hotcold", in: rows), !game.mine else { return nil }
        let found = TurnPlay.moves("play_hcguess", of: game, in: rows).contains { $0.title == game.title }
        return found ? nil : .yourTurn("Ищи")
    }

    /// Купоны от партнёра, подаренные после того, как ты последний раз открывал(а) игру.
    static func coupons(_ rows: [PairSpace.Item]) -> GameStatus? {
        let seen = Int64(Store.defaults.double(forKey: seenCoupons))
        let fresh = TurnPlay.games("play_coupon", in: rows).contains { !$0.mine && $0.created_ms > seen }
        return fresh ? .yourTurn("Новый купон") : nil
    }

    /// Тизер партнёра новее того, что ты видел(а). Время последнего тизера пишет `Feelings.refresh`.
    static var tease: GameStatus? {
        Store.defaults.double(forKey: partnerTease) > Store.defaults.double(forKey: seenTease) ? .yourTurn("Новый тизер") : nil
    }

    static let seenCoupons = "coupon.seenMs"
    static let partnerTease = "feel.tease.partnerMs"
    static let seenTease = "feel.tease.readMs"

    /// Рисунки за последнюю неделю: чужой ещё не угадан (и твой ответ не ждёт решения) или твой ждёт твоего решения.
    static func sketch(_ rows: [PairSpace.Item], now: Date = .now) -> GameStatus? {
        let week = Int64((now.timeIntervalSince1970 - 7 * 86_400) * 1000)
        let sketches = rows.filter { $0.kind == "play_sketch" && $0.created_ms > week }
        let tries = rows.filter { $0.kind == "play_try" }
        let decided = Set(rows.filter { $0.kind == "play_verdict" }.map(\.detail))
        let solved = Set(rows.filter { $0.kind == "play_verdict" && $0.title == "yes" }.map(\.detail))
        let mySketches = Set(sketches.filter(\.mine).map(\.id.uuidString))
        if tries.contains(where: { !$0.mine && mySketches.contains($0.detail) && !decided.contains($0.id.uuidString) }) {
            return .yourTurn("Проверь ответ")
        }
        let toGuess = sketches.filter { s in
            !s.mine && !tries.contains { t in
                t.mine && t.detail == s.id.uuidString && (solved.contains(t.id.uuidString) || !decided.contains(t.id.uuidString))
            }
        }.count
        return toGuess > 0 ? .waiting(toGuess) : nil
    }
}

/// Значок на плитке: яркий, когда ждут тебя, спокойный — когда просто прогресс.
struct StatusBadge: View {
    let status: GameStatus

    var body: some View {
        Text(verbatim: status.label)
            .font(.caption2.weight(.bold))
            .lineLimit(1)
            .padding(.horizontal, 8).padding(.vertical, 4)
            .foregroundStyle(status.needsYou ? Color.white : Color.secondary)
            .background(status.needsYou ? AnyShapeStyle(Color.love) : AnyShapeStyle(Color.primary.opacity(0.08)), in: Capsule())
            .contentTransition(.numericText())
            .animation(.snappy, value: status)
    }
}
