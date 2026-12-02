import SwiftUI

struct PairVoice: View {
    @EnvironmentObject private var store: Store
    @Environment(\.scenePhase) private var phase
    @StateObject private var audio = PairAudio()
    @State private var recordings: [PairSpace.Item] = []
    @State private var sendingID = UUID()
    @State private var busy = false
    @State private var issue: String?

    var body: some View {
        ScrollView {
        VStack(spacing: 14) {
            if store.pair == nil {
                ContentUnavailableView("Подключи партнёра", systemImage: "person.2",
                    description: Text("Открой окно «Пара» на вкладке «Мы» и используй общий код."))
            } else {
                CardSection("Скажи это своим голосом") {
                    if audio.recording {
                        Button { audio.stopRecording() } label: { Label("Остановить запись", systemImage: "stop.circle.fill") }
                            .foregroundStyle(.red)
                    } else {
                        Button { Task { await audio.record() } } label: {
                            Label(audio.draft == nil ? "Записать «Люблю тебя»" : "Перезаписать", systemImage: "mic.fill")
                        }
                        .disabled(audio.requesting || busy)
                        if let draft = audio.draft {
                            Button { audio.play(draft) } label: { Label("Прослушать запись", systemImage: "play.circle") }
                                .disabled(audio.playing)
                            Button {
                                guard let pair = store.pair else { return }
                                run {
                                    try await PairSpace.send("signal_voice", title: "Голосовая записка",
                                                             data: draft, id: sendingID, pair: pair)
                                    audio.clear()
                                    sendingID = UUID()
                                    await refresh()
                                }
                            } label: { Label("Отправить партнёру", systemImage: "paperplane.fill") }
                            .disabled(busy)
                        }
                    }
                    if busy { ProgressView() }
                }
                CardSection("Ваши голосовые записки") {
                    if recordings.isEmpty { Text("Здесь появятся ваши записи.").foregroundStyle(.secondary) }
                    ForEach(recordings) { entry in
                        Button {
                            guard let pair = store.pair else { return }
                            run {
                                let data = try await PairSpace.file(entry, pair: pair)
                                if store.pair == pair && phase == .active { audio.play(data) }
                            }
                        } label: {
                            HStack {
                                Image(systemName: "play.circle.fill").font(.title2)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(entry.mine ? "Ты" : entry.name.isEmpty ? "Партнёр" : entry.name).font(.headline)
                                    Text(entry.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                        .disabled(busy || audio.recording || audio.playing)
                    }
                }
            }
        }
        .padding()
        }
        .themed()
        .navigationTitle("Голосовые записки")
        .refreshable { await refresh(report: true) }
        .task(id: store.pair) {
            recordings = []
            await refresh(report: true)
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(8)) } catch { break }
                if phase == .active { await refresh() }
            }
        }
        .onChange(of: phase) { _, phase in if phase == .background { audio.cancel() } }
        .onDisappear { audio.cancel() }
        .onChange(of: audio.error) { _, error in
            if let error { issue = error; audio.error = nil }
        }
        .alert("Не получилось", isPresented: Binding(get: { issue != nil }, set: { if !$0 { issue = nil } })) {
            Button("OK") {}
        } message: { Text(issue ?? "") }
    }

    private func refresh(report: Bool = false) async {
        guard let pair = store.pair else { return }
        do {
            let result = try await PairSpace.list("signal", pair: pair)
            if !Task.isCancelled && store.pair == pair { recordings = result.filter { $0.kind == "signal_voice" } }
        } catch { if report && !Task.isCancelled { issue = error.localizedDescription } }
    }

    private func run(_ action: @escaping @MainActor () async throws -> Void) {
        guard !busy else { return }
        busy = true
        Task { @MainActor in
            defer { busy = false }
            do { try await action() } catch { issue = error.localizedDescription }
        }
    }
}
