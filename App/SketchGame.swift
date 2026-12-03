import SwiftUI

/// «Угадай рисунок»: один рисует загаданное слово, второй пишет ответ, автор рисунка решает — верно или нет.
/// pair_space: `play_sketch` (рисунок, загаданное слово в title), `play_try` (ответ, detail = id рисунка),
/// `play_verdict` (решение автора, detail = id ответа, title yes/no).
enum Sketch {
    static func rounds(_ rows: [PairSpace.Item]) -> [PairSpace.Item] {
        rows.filter { $0.kind == "play_sketch" }.sorted { $0.created_ms > $1.created_ms }
    }

    static func tries(for sketch: PairSpace.Item, in rows: [PairSpace.Item]) -> [PairSpace.Item] {
        rows.filter { $0.kind == "play_try" && $0.detail == sketch.id.uuidString }.sorted { $0.created_ms < $1.created_ms }
    }

    static func verdict(for attempt: PairSpace.Item, in rows: [PairSpace.Item]) -> String? {
        rows.first { $0.kind == "play_verdict" && $0.detail == attempt.id.uuidString }?.title
    }

    private static var pair: String {
        get throws {
            guard let pair = Store.defaults.string(forKey: "pair") else {
                throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
            }
            return pair
        }
    }

    static func load() async throws -> [PairSpace.Item] { try await PairSpace.list("play", pair: try pair) }

    static func draw(word: String, image: Data) async throws {
        try await PairSpace.send("play_sketch", title: String(word.prefix(100)), data: image, pair: try pair)
    }

    static func guess(_ sketch: PairSpace.Item, _ text: String) async throws {
        try await PairSpace.send("play_try", title: String(text.prefix(100)), detail: sketch.id.uuidString, pair: try pair)
    }

    static func judge(_ attempt: PairSpace.Item, correct: Bool) async throws {
        try await PairSpace.send("play_verdict", title: correct ? "yes" : "no", detail: attempt.id.uuidString, pair: try pair)
    }
}

struct SketchGame: View {
    @EnvironmentObject var store: Store
    @State private var rows: [PairSpace.Item] = []
    @State private var newRound = false
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.pair == nil {
                    PairInvite()
                } else {
                    Button { newRound = true } label: { Label("Нарисовать загадку", systemImage: "pencil.and.scribble").wideButton() }
                        .buttonStyle(CuteButtonStyle(filled: true))
                    let rounds = Sketch.rounds(rows)
                    if rounds.isEmpty {
                        Text("Загадай слово и нарисуй его. Партнёр увидит рисунок и попробует угадать, а ты решишь — верно или нет 🎨")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).card()
                    }
                    ForEach(rounds) { sketch in round(sketch) }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Угадай рисунок")
        .navigationBarTitleDisplayMode(.inline)
        .disabled(busy)
        .task(id: store.pair) {
            while !Task.isCancelled {
                await load()
                do { try await Task.sleep(for: .seconds(6)) } catch { break }
            }
        }
        .refreshable { await load() }
        .sheet(isPresented: $newRound, onDismiss: { Task { await load() } }) { NewSketchSheet() }
        .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: { Text(error ?? "") }
    }

    private func round(_ sketch: PairSpace.Item) -> some View {
        let tries = Sketch.tries(for: sketch, in: rows)
        let solved = tries.contains { Sketch.verdict(for: $0, in: rows) == "yes" }
        let pending = tries.last.flatMap { Sketch.verdict(for: $0, in: rows) == nil ? $0 : nil }
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(verbatim: sketch.mine ? "Твой рисунок" : "Рисунок от " + (sketch.name.isEmpty ? "партнёра" : sketch.name)).font(.headline)
                Spacer()
                if solved { Text("Угадано 🎉").font(.caption.weight(.heavy)).foregroundStyle(Color.love) }
            }
            SketchImage(item: sketch)
            if sketch.mine || solved {
                Text("Загадано: «\(sketch.title)»").font(.subheadline.weight(.bold))
            }
            ForEach(tries) { attempt in
                let verdict = Sketch.verdict(for: attempt, in: rows)
                HStack {
                    Text("«\(attempt.title)»").font(.subheadline.weight(.semibold))
                    Spacer()
                    if verdict == "yes" { Text("Верно ✅").font(.caption.weight(.bold)) }
                    else if verdict == "no" { Text("Нет ❌").font(.caption.weight(.bold)).foregroundStyle(.secondary) }
                    else if sketch.mine {
                        Button("Нет ❌") { run { try await Sketch.judge(attempt, correct: false) } }
                            .font(.caption.weight(.bold)).buttonStyle(CuteButtonStyle())
                        Button("Верно ✅") { run { try await Sketch.judge(attempt, correct: true) } }
                            .font(.caption.weight(.bold)).buttonStyle(CuteButtonStyle(filled: true))
                    } else {
                        Text("Ждём решения…").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if !sketch.mine && !solved && pending == nil {
                GuessField { text in run { try await Sketch.guess(sketch, text) } }
            }
            if sketch.mine && tries.isEmpty {
                Text("Ждём, что ответит партнёр…").font(.footnote).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func run(_ action: @escaping () async throws -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await action()
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                await load()
            } catch { self.error = error.localizedDescription }
        }
    }

    private func load() async {
        guard store.pair != nil, let fresh = try? await Sketch.load() else { return }
        rows = fresh
    }
}

/// Поле ответа под рисунком.
private struct GuessField: View {
    let send: (String) -> Void
    @State private var text = ""

    var body: some View {
        HStack {
            TextField("Что это?", text: $text).cuteInput().submitLabel(.send).onSubmit(submit)
            Button(action: submit) { Image(systemName: "paperplane.fill").font(.title3) }
                .buttonStyle(CuteButtonStyle(filled: true))
                .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Отправить ответ")
        }
    }

    private func submit() {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        text = ""
        send(value)
    }
}

private struct SketchImage: View {
    let item: PairSpace.Item
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                Color.white.overlay(ProgressView()).aspectRatio(1, contentMode: .fit)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .task(id: item.id) {
            guard image == nil, let data = try? await PairSpace.file(item) else { return }
            image = UIImage(data: data)
        }
    }
}

/// Новая загадка: слово (партнёр не видит) и рисунок.
private struct NewSketchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var word = ""
    @State private var drawing = false
    @State private var image: Data?
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    CardSection("Что загадываешь?") {
                        TextField("Например: кот в шляпе", text: $word).cuteInput()
                        Text("Партнёр не увидит слово, пока не угадает.").font(.caption).foregroundStyle(.secondary)
                    }
                    CardSection("Рисунок") {
                        if let image, let ui = UIImage(data: image) {
                            Image(uiImage: ui).resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        Button { drawing = true } label: { Label(image == nil ? "Нарисовать" : "Перерисовать", systemImage: "pencil").wideButton() }
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Новая загадка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Отправить", action: send)
                        .disabled(busy || image == nil || word.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .overlay { if busy { ProgressView() } }
            .interactiveDismissDisabled(busy)
            .sheet(isPresented: $drawing) { PairDrawing { image = $0 } }
        }
    }

    private func send() {
        guard let image else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Sketch.draw(word: word.trimmingCharacters(in: .whitespacesAndNewlines), image: image)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
            } catch { self.error = error.localizedDescription }
        }
    }
}
