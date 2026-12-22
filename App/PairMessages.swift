import PhotosUI
import SwiftUI
import UIKit

enum PairComposeKind: String, CaseIterable, Identifiable {
    case letter, photo, drawing, secret, openwhen
    var id: String { rawValue }
    var title: String {
        switch self {
        case .letter: return "Любовная записка"
        case .secret: return "Секретное послание"
        case .photo: return "Фото"
        case .drawing: return "Рисунок"
        case .openwhen: return "Открой, когда…"
        }
    }

    var image: String {
        switch self {
        case .letter: return "envelope.fill"
        case .secret: return "envelope.badge.fill"
        case .photo: return "photo"
        case .drawing: return "scribble"
        case .openwhen: return "envelope.open.fill"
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
    @State private var showVoice = false
    @State private var revealed: Set<UUID> = []
    @State private var attachment: MessagePhoto?
    @State private var error: String?
    @State private var busy = false
    @State private var sentTouch = false
    @State private var removing: PairSpace.Item?

    struct MessagePhoto: Identifiable {
        let id = UUID()
        let image: UIImage
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.pair == nil {
                    PairInvite()
                } else {
                    Menu {
                        ForEach(PairComposeKind.allCases) { kind in
                            Button { composer = kind } label: { Label(kind.title, systemImage: kind.image) }
                        }
                    } label: {
                        row("square.and.pencil", "Написать послание", "Записка, фото, рисунок, секрет или «Открой, когда…»", chevron: "chevron.down")
                    }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    voiceCard
                    NavigationLink { PairTogetherNow() } label: {
                        row("heart.circle.fill", "Сейчас вдвоём", "Когда вы рядом друг с другом")
                    }
                    .buttonStyle(CuteButtonStyle())
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Ответить касанием").font(.title3.bold())
                        HStack { ForEach(Thoughts.kinds, id: \.id) { sendButton($0) } }
                            .disabled(busy)
                    }
                    .card()
                    Text("Ваши послания").font(.title3.bold()).frame(maxWidth: .infinity, alignment: .leading)
                    if entries.isEmpty {
                        EmptyState(icon: "envelope.open.fill", text: "Здесь появятся ваши послания 💌 Напиши первое!")
                    }
                    ForEach(entries) { entry in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.title).font(.headline)
                            if entry.kind == "signal_secret" && !entry.mine && !revealed.contains(entry.id) {
                                Button("🔒 Открыть секретное послание") { revealed.insert(entry.id) }.buttonStyle(.borderless)
                            } else if entry.kind == "signal_openwhen" && !entry.mine && !OpenWhen.isOpened(entry) {
                                Button { OpenWhen.open(entry); revealed.insert(entry.id) } label: {
                                    Label("Запечатано. Открыть сейчас?", systemImage: "envelope.fill").font(.subheadline.weight(.bold))
                                }
                                .buttonStyle(CuteButtonStyle())
                            } else if entry.kind == "signal_openwhen" && revealed.contains(entry.id) && !entry.body.isEmpty {
                                EnvelopeReveal(text: entry.body)  // только что открыли — конверт раскрывается
                            } else if !entry.body.isEmpty { Text(entry.body) }
                            if entry.kind == "signal_openwhen" && entry.mine && entry.arrival > .now {
                                Text("Откроется \(entry.arrival.formatted(.dateTime.day().month(.wide).hour().minute()))")
                                    .font(.caption.weight(.semibold)).foregroundStyle(Color.love)
                            }
                            if entry.attachment {
                                Button { open(entry) } label: { Label("Открыть", systemImage: "photo") }
                                    .buttonStyle(.borderless)
                            }
                            HStack {
                                (Text(entry.mine ? "Ты" : entry.name.isEmpty ? "Партнёр" : entry.name)
                                 + Text(" · ") + Text(entry.date, format: .relative(presentation: .named)))
                                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                Spacer()
                                if entry.mine {
                                    Menu {
                                        Button("Удалить", systemImage: "trash", role: .destructive) { removing = entry }
                                    } label: {
                                        Image(systemName: "ellipsis").font(.headline).foregroundStyle(.secondary)
                                            .frame(width: 44, height: 32)
                                    }
                                    .accessibilityLabel("Ещё")
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                        .frame(maxWidth: .infinity, alignment: entry.mine ? .trailing : .leading)
                        .padding(entry.mine ? .leading : .trailing, 24)
                    }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Послания")
        .navigationDestination(isPresented: $showPaired) { PairTogetherNow() }
        .navigationDestination(isPresented: $showVoice) { PairVoice() }
        .sheet(item: $composer, onDismiss: { Task { await refresh() } }) { PairMessageComposer(kind: $0) }
        .sheet(item: $attachment) { opened in
            Image(uiImage: opened.image).resizable().scaledToFit().padding(12)
        }
        .onChange(of: fromWidget, initial: true) { _, event in
            guard let event else { return }
            if event == "paired" { showPaired = true }
            else if event == "voice" { showVoice = true }
            else if store.pair != nil { composer = PairComposeKind(rawValue: event) }
            fromWidget = nil
        }
        .task(id: store.pair) {
            entries = []
            revealed = []
            await refresh(report: true)
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(5)) } catch { break }
                if phase == .active { await refresh() }
            }
        }
        .refreshable { await refresh(report: true) }
        .confirmationDialog("Удалить это послание у вас обоих?",
                            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible) {
            Button("Удалить", role: .destructive) { if let item = removing { remove(item) } }
        }
        .overlay(alignment: .bottom) {
            if sentTouch {
                Text("Отправлено 💗").font(.headline)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: sentTouch)
        .modifier(Sender(error: $error))
    }

    /// Строка-карточка: значок в круге, название, подпись.
    private func row(_ icon: String, _ title: String, _ subtitle: String, chevron: String = "chevron.right") -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .frame(width: 46, height: 46)
                .background(Color.love.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption.weight(.semibold)).opacity(0.8)
            }
            .multilineTextAlignment(.leading)
            Spacer()
            Image(systemName: chevron)
        }
        .padding(.vertical, 4)
    }

    private var voiceCard: some View {
        Button { showVoice = true } label: { row("waveform", "Голосовые записки", "Запиши, как скучаешь 🎙️") }
            .buttonStyle(CuteButtonStyle())
    }

    /// Касание уходит туда же, куда кнопки на вкладке «Мы»: партнёр увидит его на виджете.
    private func sendButton(_ kind: Thoughts.Kind) -> some View {
        Button {
            guard !busy else { return }
            busy = true
            Task {
                defer { busy = false }
                do {
                    try await Thoughts.send(kind)
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    sentTouch = true
                    Task { try? await Task.sleep(for: .seconds(2)); sentTouch = false }
                } catch { self.error = Oops.text(error) }
            }
        } label: {
            VStack(spacing: 4) {
                Text(kind.emoji).font(.title2)
                Text(kind.button).font(.caption2).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(kind.button)
    }

    /// Удаляет своё послание у обоих (как фото и планы: update с checked = nil).
    private func remove(_ item: PairSpace.Item) {
        guard let pair = store.pair else { return }
        Task {
            do {
                try await PairSpace.update(item, checked: nil, pair: pair)
                entries.removeAll { $0.id == item.id }
            } catch {
                Oops.retry = { remove(item) }
                self.error = Oops.text(error)
            }
        }
    }

    private func open(_ item: PairSpace.Item) {
        guard let pair = store.pair else { return }
        Task {
            do {
                let data = try await PairSpace.file(item, pair: pair)
                guard store.pair == pair, let image = UIImage(data: data) else { return }
                attachment = MessagePhoto(image: image)
            } catch { self.error = Oops.text(error) }
        }
    }

    private func refresh(report: Bool = false) async {
        guard let pair = store.pair else { return }
        do {
            let result = try await PairSpace.list("signal", pair: pair)
            guard !Task.isCancelled, store.pair == pair else { return }
            // Касания живут в thoughts; здесь только записки, фото, рисунки и секреты.
            entries = result.filter { PairComposeKind(rawValue: String($0.kind.dropFirst("signal_".count))) != nil }
        } catch { if report && !Task.isCancelled { self.error = Oops.text(error) } }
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
    @State private var editing: EditablePhoto?
    @State private var when = OpenWhen.sad
    @State private var openDate = Calendar.current.date(byAdding: .day, value: 7, to: .now) ?? .now

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if kind == .photo {
                        PhotosPicker(selection: $photo, matching: .images) { Label("Выбрать фото", systemImage: "photo").wideButton() }
                            .buttonStyle(CuteButtonStyle())
                    }
                    if kind == .drawing {
                        Button { drawing = true } label: { Label("Нарисовать", systemImage: "pencil").wideButton() }
                            .buttonStyle(CuteButtonStyle())
                    }
                    if let data, let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    if kind == .openwhen {
                        Picker("Когда открыть", selection: $when) {
                            ForEach(OpenWhen.all, id: \.self) { Text(OpenWhen.title($0)).tag($0) }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        if when == OpenWhen.date {
                            DatePicker("Откроется", selection: $openDate, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                            Text("До этой даты письмо у партнёра не появится совсем.")
                                .font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text("Партнёр увидит запечатанный конверт и откроет его, когда будет нужно.")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    TextField(kind == .letter || kind == .secret || kind == .openwhen ? "Напиши что-нибудь тёплое" : "Подпись", text: $text, axis: .vertical)
                        .lineLimit(3...8)
                        .cuteInput()
                    if text.count > Self.limit {
                        Text("Слишком длинно: \(text.count) из \(Self.limit) символов. Раздели на два послания.")
                            .font(.caption).foregroundStyle(.red)
                    }
                    if loading || busy { ProgressView() }
                    if let error { Text(error).foregroundStyle(.red) }
                }
                .card()
                .padding()
            }
            .themed()
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) { Button("Отправить", action: send).disabled(!ready || busy || loading || text.count > Self.limit) }
            }
            .task(id: photo) {
                guard let photo else { loading = false; return }
                loading = true
                defer { if !Task.isCancelled { loading = false } }
                do {
                    guard let bytes = try await photo.loadTransferable(type: Data.self), let image = UIImage(data: bytes) else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    if !Task.isCancelled { editing = EditablePhoto(image: image); error = nil }
                } catch { if !Task.isCancelled { data = nil; self.error = "Не удалось открыть выбранное фото." } }
            }
            .sheet(isPresented: $drawing) { PairDrawing { bytes in data = bytes } }
            .photoEditor($editing) { data = $0.resized(1200).jpegData(compressionQuality: 0.78) }
            .interactiveDismissDisabled(busy)
        }
    }

    private static let limit = 3000

    private var ready: Bool {
        kind == .letter || kind == .secret || kind == .openwhen ? !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty : data != nil
    }

    private func send() {
        guard let pair = store.pair else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                if kind == .openwhen {
                    try await PairSpace.send("signal_openwhen", title: OpenWhen.title(when), body: String(text.prefix(Self.limit)),
                                             detail: when, date: when == OpenWhen.date ? openDate : .now, id: messageID, pair: pair)
                } else {
                    try await PairSpace.send("signal_" + kind.rawValue, title: kind.title, body: String(text.prefix(Self.limit)),
                                             data: data, id: messageID, pair: pair)
                }
                dismiss()
            } catch { self.error = Oops.text(error) }
        }
    }
}

/// Письма «Открой, когда…»: по дате (сервер прячет до visible_at) или по настроению (запечатанный конверт).
enum OpenWhen {
    static let date = "date", sad = "sad"
    static let all = [sad, "miss", "angry", "sleep", "proud", date]

    static func title(_ id: String) -> String {
        switch id {
        case "sad": return "Открой, когда грустно"
        case "miss": return "Открой, когда скучаешь"
        case "angry": return "Открой, когда злишься на меня"
        case "sleep": return "Открой, когда не спится"
        case "proud": return "Открой, когда гордишься собой"
        default: return "Открой в нужный день"
        }
    }

    private static let key = "openwhen.opened"
    static func isOpened(_ item: PairSpace.Item) -> Bool {
        item.detail == date || (Store.defaults.stringArray(forKey: key) ?? []).contains(item.id.uuidString)
    }
    static func open(_ item: PairSpace.Item) {
        Store.defaults.set((Store.defaults.stringArray(forKey: key) ?? []) + [item.id.uuidString], forKey: key)
    }
}
