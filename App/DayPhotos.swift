import PhotosUI
import SwiftUI

/// Общая подборка фото дня календаря: сколько угодно фото от обоих, `memory_day` с датой в detail.
/// Загружается по дням через pair_space_days (supabase-v18.sql).
enum DayPhotos {
    static let kind = "memory_day"
    private static let cache = NSCache<NSString, UIImage>()

    private static var pair: String {
        get throws {
            guard let pair = Store.defaults.string(forKey: "pair") else {
                throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
            }
            return pair
        }
    }

    static func list(from: Date, to: Date) async throws -> [PairSpace.Item] {
        try await PairSpace.days(kind, from: Store.key(from), to: Store.key(to), pair: try pair)
    }

    static func add(_ image: UIImage, day: Date, id: UUID = UUID()) async throws {
        guard let jpeg = image.resized(1600).jpegData(compressionQuality: 0.8) else { throw CocoaError(.fileWriteUnknown) }
        try await PairSpace.send(kind, detail: Store.key(day), data: jpeg, id: id, pair: try pair)
        cache.removeObject(forKey: id.uuidString as NSString)
    }

    static func delete(_ item: PairSpace.Item) async throws {
        try await PairSpace.update(item, checked: nil, pair: try pair)
        cache.removeObject(forKey: item.id.uuidString as NSString)
    }

    static func image(_ item: PairSpace.Item) async -> UIImage? {
        let key = "\(item.id.uuidString)-\(item.created_ms)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let data = try? await PairSpace.file(item), let image = UIImage(data: data) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }
}

/// Блок «Фото дня» в окне дня: сетка всех фото (старое фото дня + подборка обоих), добавление, обрезка, удаление своих.
struct DayPhotosSection: View {
    let date: Date
    let legacy: UIImage?
    @EnvironmentObject var store: Store
    @State private var items: [PairSpace.Item] = []
    @State private var picks: [PhotosPickerItem] = []
    @State private var editing: EditablePhoto?
    @State private var replacing: PairSpace.Item?
    @State private var viewing: Int?
    @State private var busy = false
    @State private var error: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 3)

    var body: some View {
        CardSection("Фото дня") {
            if legacy != nil || !items.isEmpty {
                LazyVGrid(columns: columns, spacing: 6) {
                    if let legacy {
                        tile { Image(uiImage: legacy).resizable().scaledToFill() }
                            .onTapGesture { viewing = 0 }
                    }
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        tile { DayPhotoImage(item: item) }
                            .onTapGesture { viewing = index + (legacy == nil ? 0 : 1) }
                            .contextMenu {
                                if item.mine {
                                    Button("Обрезать", systemImage: "crop") { crop(item) }
                                    Button("Удалить", systemImage: "trash", role: .destructive) {
                                        run { try await DayPhotos.delete(item) }
                                    }
                                }
                            }
                    }
                }
                Text("Нажми на фото, чтобы открыть. Своё фото можно обрезать или удалить долгим нажатием.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if store.pair == nil {
                Text("Общая подборка фото появится, когда вы подключитесь друг к другу.").font(.footnote).foregroundStyle(.secondary)
            } else {
                PhotosPicker(selection: $picks, maxSelectionCount: 30, matching: .images) {
                    Label(busy ? "Загружаю…" : "Добавить фото", systemImage: "photo.badge.plus").wideButton()
                }
                .disabled(busy)
            }
            if let error { Text(error).font(.footnote).foregroundStyle(.red) }
        }
        .task(id: store.pair) { await load() }
        .onChange(of: picks) { _, chosen in
            guard !chosen.isEmpty else { return }
            picks = []
            Task { await add(chosen) }
        }
        .photoEditor($editing) { edited in
            let target = replacing
            replacing = nil
            run { try await DayPhotos.add(edited, day: date, id: target?.id ?? UUID()) }
        }
        .fullScreenCover(item: Binding(get: { viewing.map { ViewerIndex(id: $0) } }, set: { viewing = $0?.id })) { start in
            DayPhotoViewer(legacy: legacy, items: items, start: start.id)
        }
    }

    private struct ViewerIndex: Identifiable { let id: Int }

    private func tile<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        Color.cardFill
            .aspectRatio(1, contentMode: .fit)
            .overlay { content() }
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .contentShape(Rectangle())
    }

    /// Одно фото — сначала обрезка; несколько — загружаем сразу (обрезать можно потом).
    private func add(_ chosen: [PhotosPickerItem]) async {
        var images: [UIImage] = []
        for item in chosen {
            if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) { images.append(image) }
        }
        if images.count == 1 {
            editing = EditablePhoto(image: images[0])
        } else if !images.isEmpty {
            run { for image in images { try await DayPhotos.add(image, day: date) } }
        } else {
            error = "Не удалось открыть выбранные фото."
        }
    }

    private func crop(_ item: PairSpace.Item) {
        Task {
            guard let image = await DayPhotos.image(item) else { return }
            replacing = item
            editing = EditablePhoto(image: image)
        }
    }

    private func run(_ action: @escaping () async throws -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do { try await action(); error = nil; await load() } catch { self.error = error.localizedDescription }
        }
    }

    private func load() async {
        guard store.pair != nil else { return }
        do { items = try await DayPhotos.list(from: date, to: date) }
        catch { self.error = "Фото не загрузились. Если вы ещё не запускали supabase-v18.sql в Supabase — запусти его." }
    }
}

struct DayPhotoImage: View {
    let item: PairSpace.Item
    var fit = false
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                if fit { Image(uiImage: image).resizable().scaledToFit() } else { Image(uiImage: image).resizable().scaledToFill() }
            } else {
                ProgressView()
            }
        }
        .task(id: "\(item.id)\(item.created_ms)") { image = await DayPhotos.image(item) }
    }
}

/// Просмотр подборки на весь экран, листается свайпом.
private struct DayPhotoViewer: View {
    let legacy: UIImage?
    let items: [PairSpace.Item]
    @State var start: Int
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TabView(selection: $start) {
                if let legacy {
                    Image(uiImage: legacy).resizable().scaledToFit().tag(0)
                }
                ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                    VStack(spacing: 8) {
                        DayPhotoImage(item: item, fit: true)
                        Text(verbatim: item.mine ? "Добавил(а) ты" : "Добавил(а) " + (item.name.isEmpty ? "партнёр" : item.name))
                            .font(.caption).foregroundStyle(.white.opacity(0.7))
                    }
                    .tag(index + (legacy == nil ? 0 : 1))
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .automatic))
            .background(Color.black.ignoresSafeArea())
            .toolbar { Button("Готово") { dismiss() } }
            .toolbarColorScheme(.dark, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
    }
}
