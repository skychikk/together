import PhotosUI
import SwiftUI
import UIKit

enum PairComposeKind: String, CaseIterable, Identifiable {
    case letter, photo, drawing, secret
    var id: String { rawValue }
    var title: String {
        switch self {
        case .letter: return "Любовная записка"
        case .secret: return "Секретное послание"
        case .photo: return "Фото"
        case .drawing: return "Рисунок"
        }
    }

    var image: String {
        switch self {
        case .letter: return "envelope.fill"
        case .secret: return "envelope.badge.fill"
        case .photo: return "photo"
        case .drawing: return "scribble"
        }
    }
}

struct PairMessages: View {
    @Binding var fromWidget: String?
    @EnvironmentObject private var store: Store
    @Environment(\.scenePhase) private var phase
    @State private var entries: [PairSpace.Item] = []
    @State private var composer: PairComposeKind?
    @State private var showPaired = false
    @State private var revealed: Set<UUID> = []
    @State private var attachment: MessagePhoto?
    @State private var lastBuzz: UUID?
    @State private var error: String?
    @State private var busy = false

    struct MessagePhoto: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    var body: some View {
        List {
            if store.pair == nil {
                ContentUnavailableView("Подключи партнёра", systemImage: "person.2",
                    description: Text("Открой окно «Пара» на вкладке «Мы»."))
            } else {
                Section {
                    NavigationLink { PairTogetherNow() } label: { Label("Сейчас вдвоём", systemImage: "heart.circle") }
                }
                Section("Ответить касанием") {
                    HStack {
                        sendButton("Сердце", "💗", "heart")
                        sendButton("Поцелуй", "😘", "kiss")
                        sendButton("Объятие", "🫂", "hug")
                        sendButton("Вибрация", "✨", "buzz")
                    }
                    .disabled(busy)
                }
                Section("Ваши послания") {
                    if entries.isEmpty { Text("Здесь появятся ваши послания.").foregroundStyle(.secondary) }
                    ForEach(entries) { entry in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.title).font(.headline)
                            if entry.kind == "signal_secret" && !entry.mine && !revealed.contains(entry.id) {
                                Button("Открыть секретное послание") { revealed.insert(entry.id) }.buttonStyle(.borderless)
                            } else if !entry.body.isEmpty { Text(entry.body) }
                            Text(entry.mine ? "Ты" : entry.name.isEmpty ? "Партнёр" : entry.name)
                                .font(.caption).foregroundStyle(.secondary)
                            if entry.attachment {
                                Button { open(entry) } label: { Label("Открыть", systemImage: "photo") }
                                    .buttonStyle(.borderless)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Послания")
        .navigationDestination(isPresented: $showPaired) { PairTogetherNow() }
        .toolbar {
            if store.pair != nil {
                Menu {
                    ForEach(PairComposeKind.allCases) { kind in
                        Button { composer = kind } label: { Label(kind.title, systemImage: kind.image) }
                    }
                } label: { Label("Добавить", systemImage: "plus.circle.fill") }
            }
        }
        .sheet(item: $composer, onDismiss: { Task { await refresh() } }) { PairMessageComposer(kind: $0) }
        .sheet(item: $attachment) { opened in
            Image(uiImage: opened.image).resizable().scaledToFit().padding(12)
        }
        .onChange(of: fromWidget, initial: true) { _, event in
            guard let event else { return }
            if event == "paired" { showPaired = true }
            else if store.pair != nil { composer = PairComposeKind(rawValue: event) }
            fromWidget = nil
        }
        .task(id: store.pair) {
            entries = []
            revealed = []
            lastBuzz = nil
            await refresh(report: true)
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(5)) } catch { break }
                if phase == .active { await refresh() }
            }
        }
        .refreshable { await refresh(report: true) }
        .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: { Text(error ?? "") }
    }

    private func sendButton(_ title: String, _ symbol: String, _ kind: String) -> some View {
        Button {
            guard !busy, let pair = store.pair else { return }
            busy = true
            Task {
                defer { busy = false }
                do { try await PairSpace.send("signal_" + kind, title: title, body: symbol, pair: pair); await refresh() }
                catch { self.error = error.localizedDescription }
            }
        } label: {
            VStack(spacing: 4) {
                Text(symbol).font(.title2)
                Text(title).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(title)
    }

    private func open(_ item: PairSpace.Item) {
        guard let pair = store.pair else { return }
        Task {
            do {
                let data = try await PairSpace.file(item, pair: pair)
                guard store.pair == pair, let image = UIImage(data: data) else { return }
                attachment = MessagePhoto(image: image)
            } catch { self.error = error.localizedDescription }
        }
    }

    private func refresh(report: Bool = false) async {
        guard let pair = store.pair else { return }
        do {
            let result = try await PairSpace.list("signal", pair: pair)
            guard !Task.isCancelled, store.pair == pair else { return }
            if let buzz = result.first(where: { $0.kind == "signal_buzz" && !$0.mine }), buzz.id != lastBuzz {
                if Date.now.timeIntervalSince(buzz.date) < 15 && phase == .active {
                    UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                }
                lastBuzz = buzz.id
            }
            entries = result.filter { $0.kind != "signal_voice" }
        } catch { if report && !Task.isCancelled { self.error = error.localizedDescription } }
    }
}

private struct PairMessageComposer: View {
    let kind: PairComposeKind
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: Store
    @State private var text = ""
    @State private var photo: PhotosPickerItem?
    @State private var data: Data?
    @State private var drawing = false
    @State private var loading = false
    @State private var busy = false
    @State private var error: String?
    @State private var messageID = UUID()

    var body: some View {
        NavigationStack {
            Form {
                if kind == .photo {
                    PhotosPicker(selection: $photo, matching: .images) { Label("Выбрать фото", systemImage: "photo") }
                }
                if kind == .drawing {
                    Button { drawing = true } label: { Label("Нарисовать", systemImage: "pencil") }
                }
                if let data, let image = UIImage(data: data) {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 180)
                }
                TextField(kind == .letter || kind == .secret ? "Напиши что-нибудь тёплое" : "Подпись", text: $text, axis: .vertical)
                    .lineLimit(3...8)
                if loading || busy { ProgressView() }
                if let error { Text(error).foregroundStyle(.red) }
            }
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) { Button("Отправить", action: send).disabled(!ready || busy || loading) }
            }
            .task(id: photo) {
                guard let photo else { loading = false; return }
                loading = true
                defer { if !Task.isCancelled { loading = false } }
                do {
                    guard let bytes = try await photo.loadTransferable(type: Data.self),
                          let image = UIImage(data: bytes), let jpeg = image.resized(1200).jpegData(compressionQuality: 0.78) else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    if !Task.isCancelled { data = jpeg; error = nil }
                } catch { if !Task.isCancelled { data = nil; self.error = "Не удалось открыть выбранное фото." } }
            }
            .sheet(isPresented: $drawing) { PairDrawing { bytes in data = bytes } }
            .interactiveDismissDisabled(busy)
        }
    }

    private var ready: Bool {
        kind == .letter || kind == .secret ? !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty : data != nil
    }

    private func send() {
        guard let pair = store.pair else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                try await PairSpace.send("signal_" + kind.rawValue, title: kind.title, body: String(text.prefix(750)),
                                         data: data, id: messageID, pair: pair)
                dismiss()
            } catch { self.error = error.localizedDescription }
        }
    }
}
