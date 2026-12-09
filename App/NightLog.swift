import SwiftUI

/// v39: ползунок «Хочу тебя» (Games `want.level` = "0"…"10"), «Бинго ночи» (Games `bingo[.r<круг>].<n>` = done/no,
/// своя карта 4×4 у каждого телефона, отметка общая), «Дневник ночей» (`play_diary`: title = звёзды 1–5,
/// body = "yyyy-MM-dd\nтег,тег\nзаметка", detail пустой, чтобы Games не принял запись за ответ).
enum NightLog {
    static let bingo = [
        "Поцелуй в шею не меньше минуты",
        "Раздеть друг друга без рук",
        "Массаж спины с маслом",
        "Шёпот на ухо: что хочешь прямо сейчас",
        "Повязка на глаза для одного",
        "Душ вдвоём",
        "Медленный танец в белье",
        "Поцелуи от щиколотки до колена",
        "Пять минут без слов, только руки",
        "Новая поза",
        "Ласки при свечах",
        "Лёд или холодный поцелуй",
        "Связать запястья мягким поясом",
        "Стриптиз под одну песню",
        "Поменяться ролями: ведёт другой",
        "Сказать три комплимента телу",
        "Любовь не в спальне",
        "Утренняя близость",
        "Покусывания мочки уха",
        "Довести поцелуями до мурашек",
        "Не торопиться: дольше обычного",
        "Сообщение-намёк днём",
        "Одеться для партнёра",
        "Перо или мягкая кисть по коже",
        "Свет включён до конца",
        "Пауза на самом пике",
        "Целовать там, где попросят",
        "Взаимный массаж ног",
        "Признаться в одной фантазии",
        "Уснуть, обнявшись без одежды",
    ]

    static let side = 4

    static let tags = ["Нежно", "Страстно", "Долго", "Быстро", "Новое", "Игры", "Утро", "Ночь", "Душ", "Массаж", "Спонтанно", "Романтика"]

    /// Своя карта: 16 номеров из 30, перемешанных по кругу и коду телефона (у партнёра — другая).
    static func card(round: Int64, device: String) -> [Int] {
        var seed: UInt64 = 14_695_981_039_346_656_037
        for byte in "bingo#\(round)#\(device)".utf8 { seed = (seed ^ UInt64(byte)) &* 1_099_511_628_211 }
        var items = Array(bingo.indices)
        for i in stride(from: items.count - 1, to: 0, by: -1) {
            seed = seed &+ 0x9E37_79B9_7F4A_7C15
            var z = seed
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            z ^= z >> 31
            items.swapAt(i, Int(z % UInt64(i + 1)))
        }
        return Array(items.prefix(side * side))
    }

    /// Собранные линии (строки, столбцы, диагонали) по отметкам клеток.
    static func lines(_ done: [Bool]) -> Int {
        var all: [[Int]] = []
        for r in 0..<side { all.append((0..<side).map { r * side + $0 }) }
        for c in 0..<side { all.append((0..<side).map { $0 * side + c }) }
        all.append((0..<side).map { $0 * side + $0 })
        all.append((0..<side).map { $0 * side + side - 1 - $0 })
        return all.filter { line in line.allSatisfy { done[$0] } }.count
    }

    struct Entry {
        let item: PairSpace.Item
        let day: String
        let stars: Int
        let tags: [String]
        let note: String
    }

    static func entry(_ item: PairSpace.Item) -> Entry? {
        let parts = item.body.split(separator: "\n", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
        guard let day = parts.first, Store.fmt.date(from: day) != nil, let stars = Int(item.title), (1...5).contains(stars) else { return nil }
        let tags = parts.count > 1 ? parts[1].split(separator: ",").map(String.init) : []
        return Entry(item: item, day: day, stars: stars, tags: tags, note: parts.count > 2 ? parts[2] : "")
    }

    static func body(day: Date, tags: [String], note: String) -> String {
        "\(Store.key(day))\n\(tags.joined(separator: ","))\n\(note)"
    }

    static func check() {
        let a = card(round: 0, device: "x")
        assert(a.count == 16 && Set(a).count == 16 && a == card(round: 0, device: "x") && a.allSatisfy { bingo.indices.contains($0) })
        assert(bingo.count == 30 && Set(bingo).count == 30)
        assert(lines(Array(repeating: false, count: 16)) == 0 && lines(Array(repeating: true, count: 16)) == 10)
        assert(lines((0..<16).map { $0 % 5 == 0 }) == 1)  // одна диагональ
        let sample = PairSpace.Item(id: UUID(), kind: "play_diary", name: "", title: "4", body: "2026-12-09\nНежно,Долго\nбыло\nздорово",
                                    detail: "", created_ms: 0, visible_ms: 0, attachment: false, mine: true, checked: false)
        let e = entry(sample)
        assert(e?.stars == 4 && e?.tags == ["Нежно", "Долго"] && e?.note == "было\nздорово")
    }
}

// MARK: - Ползунок «Хочу тебя»

struct WantSlider: View {
    let version: Int
    @State private var value = 5.0
    @State private var loaded = false
    @State private var error: String?

    var body: some View {
        let _ = version
        let theirs = Games.partner["want.level"].flatMap(Int.init)
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Хочу тебя", systemImage: "heart.fill").font(.headline).foregroundStyle(Color.love)
                Spacer()
                Text(verbatim: "\(Int(value))/10").font(.headline.monospacedDigit())
            }
            Slider(value: $value, in: 0...10, step: 1, onEditingChanged: { editing in
                if !editing { send(Int(value)) }
            })
            .tint(Color.love)
            .accessibilityValue("\(Int(value)) из 10")
            Text(verbatim: theirs.map { "\(Thoughts.pronoun): \($0)/10 \(Self.mood($0))" } ?? "\(Thoughts.pronoun) ещё не двигал(а) ползунок")
                .font(.subheadline.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .modifier(Sender(error: $error))
        .onAppear {
            guard !loaded else { return }
            loaded = true
            if let mine = Games.mine["want.level"].flatMap(Double.init) { value = mine }
        }
    }

    static func mood(_ n: Int) -> String {
        switch n {
        case 0...2: "😴"
        case 3...5: "🙂"
        case 6...8: "😏"
        default: "🔥"
        }
    }

    private func send(_ n: Int) {
        guard Games.mine["want.level"] != String(n) else { return }
        Task {
            do {
                try await Games.answer("want", key: "want.level", value: String(n))
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            } catch {
                Oops.retry = { send(n) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Бинго ночи

struct BingoGame: View {
    @State private var version = 0
    @State private var error: String?
    @State private var asking: Int?

    var body: some View {
        GameScreen(title: "Бинго ночи", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                let card = NightLog.card(round: Games.round("bingo"), device: Store.defaults.string(forKey: "pairSpace.device") ?? "")
                let done = card.map { Self.isDone($0) }
                let lines = NightLog.lines(done)
                let total = NightLog.bingo.indices.filter { Self.isDone($0) }.count
                GameHeader(title: "Бинго ночи", subtitle: "У каждого своя карта. Сделали вместе — отметка появится у обоих",
                           icon: "square.grid.4x3.fill", done: done.filter { $0 }.count, total: card.count)
                if lines > 0 {
                    Text(verbatim: lines == 1 ? "Бинго! 🎉 Линия собрана" : "Бинго! 🎉 Линий: \(lines)")
                        .font(.title3.bold()).frame(maxWidth: .infinity).card()
                        .overlay { Confetti().allowsHitTesting(false) }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: NightLog.side), spacing: 8) {
                    ForEach(card.indices, id: \.self) { i in cell(card[i], done: done[i]) }
                }
                .card()
                Text(verbatim: "Всего сделано вместе: \(total) из \(NightLog.bingo.count)")
                    .font(.footnote).foregroundStyle(.secondary)
                ResetButton(section: "bingo", label: "Новая карта") { version += 1 }
            }
        }
        .modifier(Sender(error: $error))
        .confirmationDialog("Убрать отметку?", isPresented: Binding(get: { asking != nil }, set: { if !$0 { asking = nil } }),
                            titleVisibility: .visible, presenting: asking) { n in
            Button("Убрать") { send(n, "no") }
            Button("Отмена", role: .cancel) {}
        }
    }

    static func isDone(_ n: Int) -> Bool {
        let key = Games.key("bingo", n)
        let mine = Games.mine[key], theirs = Games.partner[key]
        // Решает последнее действие: свою отметку снимаю я, отметку партнёра видно, пока он(а) её не снимет.
        return mine == "done" || (theirs == "done" && mine != "no")
    }

    private func cell(_ n: Int, done: Bool) -> some View {
        Button {
            if done { asking = n } else { send(n, "done") }
        } label: {
            Text(verbatim: NightLog.bingo[n])
                .font(.caption2.weight(.semibold))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.85)
                .padding(4)
                .frame(maxWidth: .infinity, minHeight: 78)
                .background(done ? Color.love.opacity(0.85) : Color.white.opacity(0.08),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    if done { Image(systemName: "checkmark.circle.fill").font(.caption).padding(4) }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(NightLog.bingo[n])
        .accessibilityAddTraits(done ? .isSelected : [])
    }

    private func send(_ n: Int, _ value: String) {
        Task {
            do {
                try await Games.answer("bingo", key: Games.key("bingo", n), value: value)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                version += 1
            } catch {
                Oops.retry = { send(n, value) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Дневник ночей

struct DiaryGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var day = Date.now
    @State private var stars = 0
    @State private var picked: Set<String> = []
    @State private var note = ""
    @State private var removing: PairSpace.Item?

    var body: some View {
        TurnScreen(title: "Дневник ночей", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                let entries = rows.filter { $0.kind == "play_diary" }.compactMap(NightLog.entry)
                    .sorted { ($0.day, $0.item.created_ms) > ($1.day, $1.item.created_ms) }
                GameHeader(title: "Дневник ночей", subtitle: "Общий на двоих. Видите оба", icon: "book.closed.fill")
                stats(entries)
                form
                if entries.isEmpty { EmptyState(icon: "book.closed", text: "Пока пусто. Запишите первую ночь") }
                ForEach(entries, id: \.item.id) { row($0) }
            }
        }
        .confirmationDialog("Удалить запись?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible, presenting: removing) { item in
            Button("Удалить", role: .destructive) {
                act($rows, $error) { try await PairSpace.update(item, checked: nil, pair: try TurnPlay.pair) }
            }
            Button("Отмена", role: .cancel) {}
        }
    }

    private func stats(_ entries: [NightLog.Entry]) -> some View {
        let cal = Calendar.current
        let month = entries.filter { Store.fmt.date(from: $0.day).map { cal.isDate($0, equalTo: .now, toGranularity: .month) } ?? false }
        let nights = Set(month.map(\.day)).count
        let average = month.isEmpty ? 0 : Double(month.map(\.stars).reduce(0, +)) / Double(month.count)
        let top = Dictionary(month.flatMap(\.tags).map { ($0, 1) }, uniquingKeysWith: +).max { $0.value < $1.value }?.key
        let last = entries.compactMap { Store.fmt.date(from: $0.day) }.max()
        let ago = last.map { cal.dateComponents([.day], from: cal.startOfDay(for: $0), to: cal.startOfDay(for: .now)).day ?? 0 }
        return VStack(alignment: .leading, spacing: 8) {
            Text("Этот месяц").font(.headline)
            HStack(spacing: 10) {
                statBox("\(nights)", Together.word(nights, "ночь", "ночи", "ночей"))
                statBox(month.isEmpty ? "—" : String(format: "%.1f★", average), "в среднем")
                statBox(top ?? "—", "чаще всего")
            }
            if let ago {
                Text(verbatim: ago <= 0 ? "Последний раз — сегодня 🔥" : "Последний раз \(ago) \(Together.word(ago, "день", "дня", "дней")) назад")
                    .font(.subheadline.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func statBox(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(verbatim: value).font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.6)
            Text(verbatim: label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Новая запись").font(.headline)
            DatePicker("Когда", selection: $day, in: ...Date.now, displayedComponents: .date)
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { n in
                    Button { stars = n } label: {
                        Image(systemName: n <= stars ? "star.fill" : "star").font(.title2)
                            .foregroundStyle(n <= stars ? Color.love : .secondary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(n) из 5")
                    .accessibilityAddTraits(n == stars ? .isSelected : [])
                }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 8)], spacing: 8) {
                ForEach(NightLog.tags, id: \.self) { tag in
                    let on = picked.contains(tag)
                    Button { if on { picked.remove(tag) } else { picked.insert(tag) } } label: {
                        Text(verbatim: tag).font(.caption.weight(.bold)).lineLimit(1).frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(CuteButtonStyle(filled: on))
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            TextField("Заметка (по желанию)", text: $note, axis: .vertical).lineLimit(2...5).cuteInput()
            Button { save() } label: { Label("Записать", systemImage: "square.and.pencil").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
                .disabled(stars == 0)
        }
        .card()
    }

    private func row(_ e: NightLog.Entry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(verbatim: Store.fmt.date(from: e.day)?.formatted(.dateTime.day().month(.wide).year()) ?? e.day).font(.subheadline.weight(.bold))
                Spacer()
                Text(verbatim: String(repeating: "★", count: e.stars)).foregroundStyle(Color.love)
                if e.item.mine {
                    Menu {
                        Button("Удалить", systemImage: "trash", role: .destructive) { removing = e.item }
                    } label: {
                        Image(systemName: "ellipsis").frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Действия с записью")
                }
            }
            if !e.tags.isEmpty { Text(verbatim: e.tags.joined(separator: " · ")).font(.caption.weight(.semibold)).foregroundStyle(.secondary) }
            if !e.note.isEmpty { Text(verbatim: e.note).font(.subheadline) }
            Text(verbatim: e.item.mine ? "Запись: ты" : "Запись: \(Thoughts.pronoun)").font(.caption2).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func save() {
        let text = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000))
        let tags = NightLog.tags.filter { picked.contains($0) }
        let n = stars, d = day
        stars = 0; picked = []; note = ""; day = .now
        act($rows, $error) { try await TurnPlay.send("play_diary", title: String(n), body: NightLog.body(day: d, tags: tags, note: text)) }
    }
}
