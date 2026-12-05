import PhotosUI
import SwiftUI

/// Вкладка «Память»: календарь, воспоминания и планы под одним переключателем.
struct MemoryTab: View {
    @State private var section = 0

    var body: some View {
        NavigationStack {
            Group {
                switch section {
                case 1: MemoriesView()
                case 2: PlansView()
                case 3: OurHub()
                default: CalendarView()
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                Picker("Раздел", selection: $section) {
                    Text("Календарь").tag(0)
                    Text("Фото").tag(1)
                    Text("Планы").tag(2)
                    Text("Наше").tag(3)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16).padding(.vertical, 8)
            }
            .navigationTitle("Память")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// Сообщение об ошибке в алерте — общий модификатор для экранов «Памяти».
private extension View {
    func failure(_ error: Binding<String?>) -> some View {
        modifier(Sender(error: error))
    }
}

// MARK: - Воспоминания

struct MemoriesView: View {
    @EnvironmentObject var store: Store
    @State private var items: [PairSpace.Item] = []
    @State private var adding = false
    @State private var deleting: PairSpace.Item?
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.pair == nil {
                    PairInvite()
                } else {
                    Button { adding = true } label: { Label("Добавить воспоминание", systemImage: "plus.circle.fill").wideButton() }
                        .buttonStyle(CuteButtonStyle(filled: true))
                    let ago = yearAgo
                    if !ago.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("В этот день ✨").font(.title3.bold())
                            ForEach(ago) { item in MemoryCard(item: item, compact: true) }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    }
                    if items.isEmpty {
                        EmptyState(icon: "photo.on.rectangle.angled", text: "Здесь будет ваш общий альбом: фото, подписи и прошедшие свидания 📸")
                    }
                    ForEach(items) { item in
                        MemoryCard(item: item, compact: false, onDelete: item.mine ? { deleting = item } : nil)
                            .card()
                            .contextMenu {
                                if item.mine {
                                    Button("Удалить", systemImage: "trash", role: .destructive) { deleting = item }
                                }
                            }
                    }
                }
            }
            .padding()
        }
        .themed()
        .task(id: store.pair) {
            while !Task.isCancelled {
                await load()
                do { try await Task.sleep(for: .seconds(15)) } catch { break }
            }
        }
        .refreshable { await load(report: true) }
        .sheet(isPresented: $adding, onDismiss: { Task { await load() } }) { AddMemorySheet() }
        .confirmationDialog("Удалить это воспоминание у вас обоих?",
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                guard let item = deleting else { return }
                Task {
                    do { try await Memories.delete(item); await load() } catch { self.error = Oops.text(error) }
                }
            }
        }
        .failure($error)
    }

    /// Воспоминания с тем же днём и месяцем в прошлые годы.
    private var yearAgo: [PairSpace.Item] {
        let cal = Calendar.current
        let today = cal.dateComponents([.day, .month, .year], from: .now)
        return items.filter {
            let d = cal.dateComponents([.day, .month, .year], from: Memories.day($0))
            return d.day == today.day && d.month == today.month && (d.year ?? 0) < (today.year ?? 0)
        }
    }

    private func load(report: Bool = false) async {
        guard store.pair != nil else { return }
        do { items = try await Memories.album() } catch { if report { self.error = Oops.text(error) } }
    }
}

private struct MemoryCard: View {
    let item: PairSpace.Item
    let compact: Bool
    var onDelete: (() -> Void)? = nil
    @State private var photo: UIImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let photo {
                Image(uiImage: photo).resizable().scaledToFill()
                    .frame(maxWidth: .infinity).frame(height: compact ? 120 : 240)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else if item.attachment {
                RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.love.opacity(0.1))
                    .frame(height: compact ? 120 : 240)
                    .overlay(ProgressView())
            }
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: item.kind == "date_done" ? "💞 \(item.title)" : item.title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(Memories.day(item), format: .dateTime.day().month().year()).font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Text(verbatim: item.mine ? "Добавлено тобой" : "Добавлено: " + (item.name.isEmpty ? "партнёр" : item.name))
                    .font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                if let onDelete {
                    Menu {
                        Button("Удалить", systemImage: "trash", role: .destructive, action: onDelete)
                    } label: {
                        Image(systemName: "ellipsis").font(.headline).foregroundStyle(.secondary)
                            .frame(width: 44, height: 32)
                    }
                    .accessibilityLabel("Ещё")
                }
            }
        }
        .task(id: item.id) {
            guard item.attachment, photo == nil, let data = try? await PairSpace.file(item) else { return }
            photo = UIImage(data: data)
        }
    }
}

private struct AddMemorySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var pick: PhotosPickerItem?
    @State private var data: Data?
    @State private var editing: EditablePhoto?
    @State private var caption = ""
    @State private var day = Date.now
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    CardSection("Фото") {
                        if let data, let image = UIImage(data: data) {
                            Image(uiImage: image).resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        PhotosPicker(selection: $pick, matching: .images) {
                            Label(data == nil ? "Выбрать фото" : "Другое фото", systemImage: "photo").wideButton()
                        }
                    }
                    CardSection("Подпись") {
                        TextField("Что это был за момент?", text: $caption, axis: .vertical).lineLimit(2...5).cuteInput()
                    }
                    CardSection("Когда это было?") {
                        DatePicker("Дата", selection: $day, in: ...Date.now, displayedComponents: .date)
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Новое воспоминание")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) { Button("Сохранить", action: save).disabled(busy || data == nil) }
            }
            .overlay { if busy { ProgressView() } }
            .interactiveDismissDisabled(busy)
            .task(id: pick) {
                guard let pick else { return }
                guard let bytes = try? await pick.loadTransferable(type: Data.self), let image = UIImage(data: bytes) else {
                    error = "Не удалось открыть выбранное фото."
                    return
                }
                editing = EditablePhoto(image: image)
                error = nil
            }
            .photoEditor($editing) { data = $0.resized(1200).jpegData(compressionQuality: 0.78) }
        }
    }

    private func save() {
        guard let data else { return }
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Memories.addMemory(caption: caption.trimmingCharacters(in: .whitespacesAndNewlines), day: day, photo: data)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
            } catch { self.error = Oops.text(error) }
        }
    }
}

// MARK: - Планы

struct PlansView: View {
    @EnvironmentObject var store: Store
    @State private var items: [PairSpace.Item] = []
    @State private var drafts: [String: String] = [:]
    @State private var removing: PairSpace.Item?
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.pair == nil {
                    PairInvite()
                } else {
                    ForEach(Memories.planLists) { list in listCard(list) }
                }
            }
            .padding()
        }
        .themed()
        .task(id: store.pair) {
            while !Task.isCancelled {
                await load()
                do { try await Task.sleep(for: .seconds(10)) } catch { break }
            }
        }
        .refreshable { await load(report: true) }
        .confirmationDialog("Удалить «\(removing?.title ?? "")» у вас обоих?",
                            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                            titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                if let item = removing { run { try await Memories.delete(item) } }
            }
        }
        .failure($error)
    }

    private func listCard(_ list: Memories.PlanList) -> some View {
        let rows = items.filter { $0.kind == "plan_" + list.id }.sorted { !$0.checked && $1.checked }
        let draft = Binding(get: { drafts[list.id] ?? "" }, set: { drafts[list.id] = $0 })
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(list.title).font(.title3.bold())
                Spacer()
                if !rows.isEmpty {
                    Text("\(rows.filter(\.checked).count) из \(rows.count)").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                }
            }
            if rows.isEmpty {
                Label("Пока пусто — добавь первый пункт ниже", systemImage: "sparkles")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(rows) { item in
                HStack(spacing: 10) {
                    Button { run { try await Memories.toggle(item) } } label: {
                        Image(systemName: item.checked ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(Color.love)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(item.checked ? "Снять галочку" : "Отметить сделанным")
                    Text(verbatim: item.title)
                        .strikethrough(item.checked)
                        .foregroundStyle(item.checked ? .secondary : .primary)
                    Spacer()
                    if item.mine {
                        Button { removing = item } label: { Image(systemName: "trash").foregroundStyle(.secondary).frame(width: 44, height: 44) }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Удалить")
                    }
                }
            }
            HStack {
                TextField(list.empty, text: draft).cuteInput().submitLabel(.done)
                    .onSubmit { add(list, draft) }
                Button { add(list, draft) } label: { Image(systemName: "plus.circle.fill").font(.title) }
                    .buttonStyle(.borderless)
                    .disabled(draft.wrappedValue.trimmingCharacters(in: .whitespaces).isEmpty)
                    .accessibilityLabel("Добавить")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .disabled(busy)
    }

    private func add(_ list: Memories.PlanList, _ draft: Binding<String>) {
        let text = draft.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        run {
            try await Memories.addPlan(list.id, text: text)
            draft.wrappedValue = ""
        }
    }

    private func run(_ action: @escaping () async throws -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do { try await action(); await load() } catch { Oops.retry = { run(action) }; self.error = Oops.text(error) }
        }
    }

    private func load(report: Bool = false) async {
        guard store.pair != nil else { return }
        do { items = try await Memories.plans() } catch { if report { self.error = Oops.text(error) } }
    }
}
