import MapKit
import PhotosUI
import SwiftUI

/// v21, раздел «Наше» во вкладке «Память»: серия, капсула времени, карта мест, челлендж 30 дней, подарки, плейлист.
/// pair_space: `memory_capsule` (visible_at = день открытия), `memory_place` (detail = "широта,долгота"),
/// `memory_song` (detail = ссылка), `gift_wish`, `gift_claim` (detail = id желания; автору желания не показываем),
/// челлендж — ответы Games `challenge.<n>` и старт = круг `challenge`.
enum Ours {
    static var pair: String {
        get throws {
            guard let pair = Store.defaults.string(forKey: "pair") else {
                throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
            }
            return pair
        }
    }

    static func list(_ category: String) async -> [PairSpace.Item]? {
        guard let pair = try? pair else { return nil }
        return try? await PairSpace.list(category, pair: pair)
    }

    static func send(_ kind: String, title: String, body: String = "", detail: String = "", data: Data? = nil, date: Date = .now) async throws {
        try await PairSpace.send(kind, title: String(title.prefix(1000)), body: String(body.prefix(3000)),
                                 detail: String(detail.prefix(600)), data: data, date: date, pair: try pair)
    }

    static func delete(_ item: PairSpace.Item) async throws {
        try await PairSpace.update(item, checked: nil, pair: try pair)
    }

    static func who(_ item: PairSpace.Item) -> String {
        item.mine ? "Ты" : (item.name.isEmpty ? "Партнёр" : item.name)
    }
}

/// Серия: сколько дней подряд вы оба отвечали на вопрос дня. Сегодня ещё можно успеть — тогда считаем со вчера.
enum Streak {
    static func days() async -> Int {
        guard let pair = Store.defaults.string(forKey: "pair") else { return 0 }
        var count = 0
        for offset in 0..<60 {
            guard let day = Calendar.current.date(byAdding: .day, value: -offset, to: .now) else { break }
            let cache = "streak.\(pair).\(Store.key(day))"
            var both = Store.defaults.bool(forKey: cache)
            if !both {
                guard let answers = try? await Questions.load(now: day) else { break }
                both = Set(answers.map(\.from_role)).count >= 2
                if both && offset > 0 { Store.defaults.set(true, forKey: cache) }  // прошлые дни уже не меняются
            }
            if both { count += 1 } else if offset > 0 { break }
        }
        return count
    }
}

// MARK: - Раздел «Наше»

struct OurHub: View {
    @EnvironmentObject var store: Store
    @State private var streak: Int?

    private let grid = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if store.pair == nil {
                    PairInvite()
                } else {
                    let n = streak ?? 0
                    GameHeader(title: streak == nil ? "Серия считается…" : "Серия: \(n) \(Together.word(n, "день", "дня", "дней")) 🔥",
                               subtitle: n == 0 ? "Отвечайте оба на вопрос дня каждый день — серия будет расти"
                                                : "Столько дней подряд вы оба отвечали на вопрос дня", icon: "flame.fill")
                    LazyVGrid(columns: grid, spacing: 10) {
                        tile("Капсула времени", "Откроется в нужный день", "hourglass") { CapsuleView() }
                        tile("Карта наших мест", "Где мы были вместе", "map.fill") { PlacesView() }
                        tile("Челлендж 30 дней", "Задание на каждый день", "checkmark.seal.fill") { ChallengeView() }
                        tile("Список подарков", "Желания и тайные «куплю»", "gift.fill") { GiftsView() }
                        tile("Наш плейлист", "Песни про нас", "music.note.list") { PlaylistView() }
                        tile("Договорённости", "Что мы обещаем друг другу", "hand.raised.fingers.spread.fill") { PromisesView() }
                        tile("Наши первые разы", "Лента первых событий", "sparkles") { FirstsView() }
                        tile("Курсы для двоих", "Задание на 5–7 дней", "graduationcap.fill") { CoursesView() }
                        tile("Соревнование", "Кто больше за неделю", "trophy.fill") { HabitsView() }
                    }
                }
            }
            .padding()
        }
        .themed()
        .task(id: store.pair) { streak = await Streak.days() }
        .refreshable { streak = await Streak.days() }
    }

    private func tile<Destination: View>(_ title: String, _ subtitle: String, _ icon: String,
                                         @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink { destination() } label: {
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: icon).font(.title3.weight(.semibold)).foregroundStyle(Color.onLove)
                    .frame(width: 40, height: 40)
                    .background(Theme.current.gradient, in: Circle())
                Spacer(minLength: 0)
                Text(title).font(.subheadline.weight(.bold)).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                Text(subtitle).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .topLeading)
            .frame(minHeight: 124)
        }
        .buttonStyle(CuteButtonStyle())
    }
}

/// Общий экран раздела: шапка, список, обновление раз в 10 секунд, ошибка в алерте.
private struct OurScreen<Content: View>: View {
    let title: String
    let category: String
    @Binding var items: [PairSpace.Item]
    @Binding var error: String?
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(spacing: 14) { content }.padding()
        }
        .themed()
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            while !Task.isCancelled {
                if let fresh = await Ours.list(category) { items = fresh }
                do { try await Task.sleep(for: .seconds(10)) } catch { break }
            }
        }
        .refreshable { if let fresh = await Ours.list(category) { items = fresh } }
        .modifier(Sender(error: $error))
    }
}

/// Действие с перечитыванием списка.
@MainActor private func run(_ category: String, _ items: Binding<[PairSpace.Item]>, _ failure: Binding<String?>,
                            _ action: @escaping () async throws -> Void) {
    Task {
        do {
            try await action()
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            if let fresh = await Ours.list(category) { items.wrappedValue = fresh }
        } catch { failure.wrappedValue = Oops.text(error) }
    }
}

private func addButton(_ title: String, action: @escaping () -> Void) -> some View {
    Button(action: action) { Label(title, systemImage: "plus").wideButton() }
        .buttonStyle(CuteButtonStyle(filled: true))
}

/// Шторка с формой: «Отмена» / «Сохранить».
private struct FormSheet<Content: View>: View {
    let title: String
    let ready: Bool
    let save: () async throws -> Void
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    content
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }
                .padding()
            }
            .themed()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        busy = true
                        Task {
                            defer { busy = false }
                            do { try await save(); dismiss() } catch { self.error = Oops.text(error) }
                        }
                    }
                    .disabled(!ready || busy)
                }
            }
            .overlay { if busy { ProgressView() } }
            .interactiveDismissDisabled(busy)
        }
    }
}

private func trimmed(_ text: String) -> String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

// MARK: - Капсула времени

struct CapsuleView: View {
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var writing = false

    var body: some View {
        OurScreen(title: "Капсула времени", category: "memory", items: $items, error: $error) {
            GameHeader(title: "Капсула времени", subtitle: "Письмо или фото откроется в выбранный день. До этого партнёр его не увидит.", icon: "hourglass")
            addButton("Новая капсула") { writing = true }
            let caps = items.filter { $0.kind == "memory_capsule" }.sorted { $0.visible_ms < $1.visible_ms }
            if caps.isEmpty { EmptyState(icon: "hourglass.bottomhalf.filled", text: "Капсул пока нет. Напиши письмо в будущее 💌") }
            ForEach(caps) { item in capsule(item) }
        }
        .sheet(isPresented: $writing, onDismiss: { Task { if let fresh = await Ours.list("memory") { items = fresh } } }) { NewCapsuleSheet() }
    }

    private func capsule(_ item: PairSpace.Item) -> some View {
        let sealed = item.arrival > .now
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: sealed ? "lock.fill" : "envelope.open.fill").foregroundStyle(Color.love)
                Text(verbatim: sealed ? "Запечатано до \(item.arrival.formatted(date: .long, time: .omitted))"
                                      : "Открыто \(item.arrival.formatted(date: .long, time: .omitted)) · от: \(Ours.who(item))")
                    .font(.caption.weight(.heavy)).foregroundStyle(.secondary)
            }
            Text(verbatim: item.title).font(.headline)
            if sealed {
                Text("Содержимое откроется в этот день — и для тебя тоже 🤫").font(.subheadline).foregroundStyle(.secondary)
            } else {
                if !item.body.isEmpty { Text(verbatim: item.body).font(.body) }
                if item.attachment {
                    DayPhotoImage(item: item, fit: true).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .contextMenu {
            if item.mine {
                Button("Удалить", systemImage: "trash", role: .destructive) {
                    run("memory", $items, $error) { try await Ours.delete(item) }
                }
            }
        }
    }
}

private struct NewCapsuleSheet: View {
    @State private var title = ""
    @State private var text = ""
    @State private var open = Calendar.current.date(byAdding: .month, value: 1, to: .now) ?? .now
    @State private var pick: PhotosPickerItem?
    @State private var editing: EditablePhoto?
    @State private var photo: Data?

    var body: some View {
        FormSheet(title: "Новая капсула", ready: !trimmed(title).isEmpty && (!trimmed(text).isEmpty || photo != nil), save: {
            try await Ours.send("memory_capsule", title: trimmed(title), body: trimmed(text), data: photo,
                                date: Calendar.current.startOfDay(for: open))
        }) {
            CardSection("Заголовок") { TextField("Например: Открой в нашу годовщину", text: $title).cuteInput() }
            CardSection("Письмо") { TextField("Что ты хочешь сказать в будущее?", text: $text, axis: .vertical).lineLimit(4...12).cuteInput() }
            CardSection("Когда открыть") {
                DatePicker("Дата", selection: $open, in: (Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now)..., displayedComponents: .date)
            }
            CardSection("Фото (по желанию)") {
                if let photo, let image = UIImage(data: photo) {
                    Image(uiImage: image).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                PhotosPicker(selection: $pick, matching: .images) {
                    Label(photo == nil ? "Выбрать фото" : "Другое фото", systemImage: "photo").wideButton()
                }
                .buttonStyle(CuteButtonStyle())
            }
        }
        .onChange(of: pick) { _, item in
            Task {
                if let data = try? await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    editing = EditablePhoto(image: image)
                }
            }
        }
        .photoEditor($editing) { photo = $0.resized(1200).jpegData(compressionQuality: 0.78) }
    }
}

// MARK: - Карта наших мест

private struct Place: Identifiable {
    let item: PairSpace.Item
    let coordinate: CLLocationCoordinate2D
    var id: UUID { item.id }

    init?(_ item: PairSpace.Item) {
        let parts = item.detail.split(separator: ",").compactMap { Double($0) }
        guard item.kind == "memory_place", parts.count == 2, (-90...90).contains(parts[0]), (-180...180).contains(parts[1]) else { return nil }
        self.item = item
        coordinate = CLLocationCoordinate2D(latitude: parts[0], longitude: parts[1])
    }
}

struct PlacesView: View {
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var adding = false
    @State private var camera = MapCameraPosition.automatic

    var body: some View {
        OurScreen(title: "Карта наших мест", category: "memory", items: $items, error: $error) {
            let places = items.compactMap(Place.init).sorted { $0.item.created_ms > $1.item.created_ms }
            GameHeader(title: "Карта наших мест", subtitle: "\(places.count) \(Together.word(places.count, "место", "места", "мест")) на карте", icon: "map.fill")
            Map(position: $camera) {
                ForEach(places) { place in
                    Annotation(place.item.title, coordinate: place.coordinate) {
                        Image(systemName: "heart.circle.fill").font(.title).foregroundStyle(.white, Color.love)
                    }
                }
            }
            .frame(height: 320)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            addButton("Добавить место") { adding = true }
            if places.isEmpty { EmptyState(icon: "mappin.and.ellipse", text: "Отметь первое место, где вы были вместе 📍") }
            ForEach(places) { place in
                Button {
                    withAnimation { camera = .region(MKCoordinateRegion(center: place.coordinate, latitudinalMeters: 2000, longitudinalMeters: 2000)) }
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.circle.fill").font(.title2).foregroundStyle(Color.love)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(verbatim: place.item.title).font(.headline)
                            if !place.item.body.isEmpty { Text(verbatim: place.item.body).font(.subheadline).foregroundStyle(.secondary) }
                            Text(verbatim: "\(Ours.who(place.item)) · \(place.item.date.formatted(date: .abbreviated, time: .omitted))")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(CuteButtonStyle())
                .contextMenu {
                    if place.item.mine {
                        Button("Удалить", systemImage: "trash", role: .destructive) {
                            run("memory", $items, $error) { try await Ours.delete(place.item) }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $adding, onDismiss: { Task { if let fresh = await Ours.list("memory") { items = fresh } } }) { AddPlaceSheet() }
    }
}

private struct AddPlaceSheet: View {
    @State private var query = ""
    @State private var results: [MKMapItem] = []
    @State private var name = ""
    @State private var note = ""
    @State private var coordinate: CLLocationCoordinate2D?
    @State private var searching = false
    @State private var message: String?

    var body: some View {
        FormSheet(title: "Новое место", ready: coordinate != nil && !trimmed(name).isEmpty, save: {
            guard let c = coordinate else { return }
            try await Ours.send("memory_place", title: trimmed(name), body: trimmed(note), detail: "\(c.latitude),\(c.longitude)")
        }) {
            CardSection("Найти место") {
                HStack {
                    TextField("Кафе, парк, город…", text: $query).cuteInput().submitLabel(.search).onSubmit(search)
                    Button(action: search) { Image(systemName: "magnifyingglass").font(.title3) }
                        .buttonStyle(CuteButtonStyle(filled: true))
                        .accessibilityLabel("Искать")
                }
                Button { here() } label: { Label("Где я сейчас", systemImage: "location.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle())
                if searching { ProgressView() }
                if let message { Text(message).font(.footnote).foregroundStyle(.secondary) }
                ForEach(results, id: \.self) { item in
                    Button {
                        coordinate = item.placemark.coordinate
                        name = item.name ?? query
                        results = []
                        message = "Выбрано: \(name)"
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: item.name ?? "Место").font(.subheadline.weight(.semibold))
                            Text(verbatim: item.placemark.title ?? "").font(.caption).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(CuteButtonStyle())
                }
            }
            CardSection("Название") { TextField("Например: Наше первое свидание", text: $name).cuteInput() }
            CardSection("Заметка") { TextField("Что тут было?", text: $note, axis: .vertical).lineLimit(2...5).cuteInput() }
        }
    }

    private func search() {
        let text = trimmed(query)
        guard !text.isEmpty else { return }
        searching = true
        Task {
            defer { searching = false }
            let request = MKLocalSearch.Request()
            request.naturalLanguageQuery = text
            let found = (try? await MKLocalSearch(request: request).start().mapItems) ?? []
            results = Array(found.prefix(8))
            message = found.isEmpty ? "Ничего не нашлось. Попробуй по-другому." : nil
        }
    }

    private func here() {
        Task {
            do {
                let location = try await LocationOnce().fetch()
                coordinate = location.coordinate
                if trimmed(name).isEmpty { name = "Здесь" }
                message = "Выбрано твоё место (примерно, до километра)."
            } catch { message = Oops.text(error) }
        }
    }
}

// MARK: - Челлендж 30 дней

enum Challenge {
    static let tasks = [
        "Скажите друг другу три вещи, за которые благодарны сегодня",
        "Пришлите друг другу фото из детства",
        "Приготовьте вместе ужин",
        "Напишите друг другу короткое письмо от руки",
        "Прогуляйтесь 30 минут без телефонов",
        "Вспомните ваше первое свидание и расскажите, что помните",
        "Сделайте друг другу массаж",
        "Посмотрите фильм, который выбрал партнёр",
        "Обнимитесь на целую минуту",
        "Сделайте совместное селфи в новом месте",
        "Скажите, что вам больше всего нравится в характере друг друга",
        "Сделайте маленький сюрприз без повода",
        "Потанцуйте под любимую песню",
        "Составьте список из 5 мест, куда хотите поехать",
        "Завтрак в постель для партнёра",
        "Весь день — только комплименты, никакой критики",
        "Расскажите друг другу о своей мечте",
        "Поиграйте вместе в настольную или мобильную игру",
        "Пришлите голосовое с признанием в любви",
        "Устройте вечер при свечах",
        "Выучите что-то новое вместе (рецепт, слово, трюк)",
        "Напишите 10 причин, почему вы вместе",
        "Сделайте уборку вместе под музыку",
        "Пересмотрите ваши старые фото и выберите лучшее",
        "Спросите партнёра, чем вы можете помочь на этой неделе",
        "Устройте пикник (хоть на полу дома)",
        "Загадайте желание на следующий год вместе",
        "Сделайте что-то, что давно откладывали",
        "Подарите друг другу по маленькому подарку до 300 ₽",
        "Отпразднуйте окончание челленджа — вы молодцы! 🎉",
    ]
}

struct ChallengeView: View {
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Челлендж 30 дней", version: $version) {
            let _ = version
            let start = Games.round("challenge")
            let done = (0..<30).filter { Games.mine[Games.key("challenge", $0)] != nil }.count
            GameHeader(title: "Челлендж 30 дней", subtitle: "Каждый день одно задание для двоих", icon: "checkmark.seal.fill",
                       done: start == 0 ? 0 : done, total: 30)
            if start == 0 {
                EmptyState(icon: "flag.checkered", text: "30 дней — 30 маленьких заданий для пары. Отмечайте каждый день, что выполнили.")
                Button { begin() } label: { Label("Начать челлендж", systemImage: "play.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
            } else {
                let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date(timeIntervalSince1970: Double(start) / 1000)),
                                                           to: Calendar.current.startOfDay(for: .now)).day ?? 0
                let today = min(max(days, 0), 29)
                let key = Games.key("challenge", today)
                VStack(spacing: 12) {
                    Text("ДЕНЬ \(today + 1) ИЗ 30").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                    Text(Challenge.tasks[today]).font(.title3.bold()).multilineTextAlignment(.center)
                    if Games.mine[key] == nil {
                        Button { mark(key) } label: { Text("Выполнено ✅").wideButton() }.buttonStyle(CuteButtonStyle(filled: true))
                    } else {
                        verdict(true, yes: "Ты отметил(а) ✅", no: "")
                    }
                    Text(verbatim: Games.partner[key] == nil ? "\(Thoughts.pronoun) ещё не отметил(а)" : "\(Thoughts.pronoun) тоже выполнил(а) 💞")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .card()
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                    ForEach(0..<30, id: \.self) { n in
                        let k = Games.key("challenge", n)
                        let marks = (Games.mine[k] != nil ? 1 : 0) + (Games.partner[k] != nil ? 1 : 0)
                        Text("\(n + 1)")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .foregroundStyle(marks == 2 ? Color.onLove : Color.primary)
                            .background(marks == 2 ? AnyShapeStyle(Theme.current.gradient)
                                        : AnyShapeStyle(marks == 1 ? Color.love.opacity(0.3) : Color.cardFill),
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay { if n == today { RoundedRectangle(cornerRadius: 10).stroke(Color.love, lineWidth: 2) } }
                            .accessibilityLabel("День \(n + 1): \(marks == 2 ? "оба выполнили" : marks == 1 ? "выполнил один" : "не выполнен")")
                    }
                }
                .card()
                Text("Розовое — выполнил один, яркое — вы оба.").font(.caption).foregroundStyle(.secondary)
                ResetButton(section: "challenge", label: "Начать челлендж заново") { version += 1 }
            }
        }
        .modifier(Sender(error: $error))
    }

    private func begin() {
        Task {
            do { try await Games.reset("challenge"); version += 1 } catch { self.error = Oops.text(error) }
        }
    }

    private func mark(_ key: String) {
        Task {
            do { try await Games.answer("challenge", key: key, value: "done"); version += 1 } catch { self.error = Oops.text(error) }
        }
    }
}

// MARK: - Список подарков

struct GiftsView: View {
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var adding = false

    var body: some View {
        OurScreen(title: "Список подарков", category: "gift", items: $items, error: $error) {
            GameHeader(title: "Список подарков", subtitle: "Пиши, что хочешь. Партнёр тайно отметит «куплю» — ты не увидишь 🤫", icon: "gift.fill")
            addButton("Добавить желание") { adding = true }
            let wishes = items.filter { $0.kind == "gift_wish" }.sorted { $0.created_ms > $1.created_ms }
            let mine = wishes.filter(\.mine)
            let theirs = wishes.filter { !$0.mine }
            Text("Желания: \(Thoughts.pronoun)").font(.title3.bold()).frame(maxWidth: .infinity, alignment: .leading)
            if theirs.isEmpty { EmptyState(icon: "gift", text: "\(Thoughts.pronoun) пока ничего не добавил(а).") }
            ForEach(theirs) { wish in
                let claim = items.first { $0.kind == "gift_claim" && $0.mine && $0.detail == wish.id.uuidString }
                wishCard(wish) {
                    Button {
                        if let claim { run("gift", $items, $error) { try await Ours.delete(claim) } }
                        else { run("gift", $items, $error) { try await Ours.send("gift_claim", title: "yes", detail: wish.id.uuidString) } }
                    } label: { Text(claim == nil ? "Куплю 🎁" : "Отмечено: куплю ✅").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: claim == nil))
                }
            }
            Text("Мои желания").font(.title3.bold()).frame(maxWidth: .infinity, alignment: .leading)
            if mine.isEmpty { EmptyState(icon: "sparkles", text: "Добавь, что хотел(а) бы получить.") }
            ForEach(mine) { wish in
                wishCard(wish) { EmptyView() }
                    .contextMenu {
                        Button("Удалить", systemImage: "trash", role: .destructive) {
                            run("gift", $items, $error) { try await Ours.delete(wish) }
                        }
                    }
            }
        }
        .sheet(isPresented: $adding, onDismiss: { Task { if let fresh = await Ours.list("gift") { items = fresh } } }) { AddWishSheet() }
    }

    private func wishCard<Extra: View>(_ wish: PairSpace.Item, @ViewBuilder extra: () -> Extra) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: wish.title).font(.headline)
            if !wish.body.isEmpty { Text(verbatim: wish.body).font(.subheadline).foregroundStyle(.secondary) }
            if let url = URL(string: wish.detail), url.scheme?.hasPrefix("http") == true {
                Link(destination: url) { Label("Открыть ссылку", systemImage: "link").font(.subheadline.weight(.semibold)) }
                    .tint(Color.love)
            }
            extra()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct AddWishSheet: View {
    @State private var title = ""
    @State private var note = ""
    @State private var link = ""

    var body: some View {
        FormSheet(title: "Новое желание", ready: !trimmed(title).isEmpty, save: {
            try await Ours.send("gift_wish", title: trimmed(title), body: trimmed(note), detail: trimmed(link))
        }) {
            CardSection("Что хочешь?") { TextField("Например: духи, книга, поездка", text: $title).cuteInput() }
            CardSection("Подробности") { TextField("Размер, цвет, где купить…", text: $note, axis: .vertical).lineLimit(2...5).cuteInput() }
            CardSection("Ссылка (по желанию)") {
                TextField("https://…", text: $link).cuteInput().keyboardType(.URL).textInputAutocapitalization(.never)
            }
        }
    }
}

// MARK: - Наш плейлист

struct PlaylistView: View {
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var adding = false

    var body: some View {
        OurScreen(title: "Наш плейлист", category: "memory", items: $items, error: $error) {
            let songs = items.filter { $0.kind == "memory_song" }.sorted { $0.created_ms > $1.created_ms }
            GameHeader(title: "Наш плейлист", subtitle: "\(songs.count) \(Together.word(songs.count, "песня", "песни", "песен")), которые напоминают друг о друге", icon: "music.note.list")
            addButton("Добавить песню") { adding = true }
            if songs.isEmpty { EmptyState(icon: "music.note", text: "Добавь песню, которая напоминает тебе о вас 🎶") }
            ForEach(songs) { song in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: "music.note").font(.title3).foregroundStyle(Color.onLove)
                        .frame(width: 40, height: 40).background(Theme.current.gradient, in: Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: song.title).font(.headline)
                        if !song.body.isEmpty { Text(verbatim: "«\(song.body)»").font(.subheadline).foregroundStyle(.secondary) }
                        Text(verbatim: "Добавил(а): \(Ours.who(song))").font(.caption).foregroundStyle(.secondary)
                        if let url = URL(string: song.detail), url.scheme?.hasPrefix("http") == true {
                            Link(destination: url) { Label("Слушать", systemImage: "play.circle.fill").font(.subheadline.weight(.bold)) }
                                .tint(Color.love)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
                .contextMenu {
                    if song.mine {
                        Button("Удалить", systemImage: "trash", role: .destructive) {
                            run("memory", $items, $error) { try await Ours.delete(song) }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $adding, onDismiss: { Task { if let fresh = await Ours.list("memory") { items = fresh } } }) { AddSongSheet() }
    }
}

private struct AddSongSheet: View {
    @State private var song = ""
    @State private var artist = ""
    @State private var why = ""
    @State private var link = ""

    var body: some View {
        FormSheet(title: "Новая песня", ready: !trimmed(song).isEmpty, save: {
            let title = trimmed(artist).isEmpty ? trimmed(song) : "\(trimmed(song)) — \(trimmed(artist))"
            try await Ours.send("memory_song", title: title, body: trimmed(why), detail: trimmed(link))
        }) {
            CardSection("Песня") {
                TextField("Название", text: $song).cuteInput()
                TextField("Исполнитель", text: $artist).cuteInput()
            }
            CardSection("Почему она про нас?") { TextField("Например: играла на нашем первом свидании", text: $why, axis: .vertical).lineLimit(2...4).cuteInput() }
            CardSection("Ссылка (по желанию)") {
                TextField("Ссылка на Яндекс Музыку, Spotify, YouTube…", text: $link).cuteInput().keyboardType(.URL).textInputAutocapitalization(.never)
            }
        }
    }
}

// MARK: - Договорённости (v29)

/// `plan_promise`: обещания друг другу. Отметку «Держим» ставят оба, удаляет автор.
struct PromisesView: View {
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var adding = false

    var body: some View {
        OurScreen(title: "Договорённости", category: "plan", items: $items, error: $error) {
            let promises = items.filter { $0.kind == "plan_promise" }.sorted { $0.created_ms > $1.created_ms }
            GameHeader(title: "Наши договорённости", subtitle: "Что мы обещаем друг другу. Отмечайте, что держите", icon: "hand.raised.fingers.spread.fill")
            addButton("Новая договорённость") { adding = true }
            if promises.isEmpty {
                EmptyState(icon: "hand.raised.fill", text: "Например: «Не ложимся спать в ссоре» или «Свидание раз в неделю» 💞")
            }
            ForEach(promises) { promise in
                HStack(alignment: .top, spacing: 12) {
                    Button {
                        run("plan", $items, $error) { try await PairSpace.update(promise, checked: !promise.checked, pair: try Ours.pair) }
                    } label: {
                        Image(systemName: promise.checked ? "checkmark.circle.fill" : "circle")
                            .font(.title2).foregroundStyle(Color.love)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(promise.checked ? "Держим" : "Отметить: держим")
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: promise.title).font(.headline)
                        Text(verbatim: "\(Ours.who(promise)) · \(promise.checked ? "держим ✓" : "пока не отмечено")")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
                .contextMenu {
                    if promise.mine {
                        Button("Удалить", systemImage: "trash", role: .destructive) {
                            run("plan", $items, $error) { try await Ours.delete(promise) }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $adding, onDismiss: { Task { if let fresh = await Ours.list("plan") { items = fresh } } }) { AddPromiseSheet() }
    }
}

private struct AddPromiseSheet: View {
    @State private var text = ""

    var body: some View {
        FormSheet(title: "Договорённость", ready: !trimmed(text).isEmpty, save: {
            try await Ours.send("plan_promise", title: trimmed(text))
        }) {
            CardSection("Мы договорились…") {
                TextField("Например: обнимаемся перед сном", text: $text, axis: .vertical).lineLimit(2...4).cuteInput()
            }
        }
    }
}

// MARK: - Что посмотреть / что поесть (v31)

/// `plan_watch` / `plan_food` — общий список; `plan_like` — сердечко телефона (detail = id пункта, title = yes/no,
/// одна запись на телефон и пункт). Колесо чаще выбирает то, что понравилось обоим.
struct PicksView: View {
    @EnvironmentObject private var store: Store
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var list = "watch"
    @State private var draft = ""
    @State private var shown: String?
    @State private var spinning = false

    private var kind: String { "plan_" + list }

    var body: some View {
        OurScreen(title: "Что посмотреть / поесть", category: "plan", items: $items, error: $error) {
            let rows = items.filter { $0.kind == kind }.sorted { score($0) == score($1) ? $0.created_ms > $1.created_ms : score($0) > score($1) }
            Picker("Список", selection: $list) {
                Label("Посмотреть", systemImage: "film.fill").tag("watch")
                Label("Поесть", systemImage: "fork.knife").tag("food")
            }
            .pickerStyle(.segmented)
            .onChange(of: list) { shown = nil }
            VStack(spacing: 12) {
                Text(list == "watch" ? "Что смотрим сегодня?" : "Что едим сегодня?").font(.caption.weight(.heavy)).opacity(0.85)
                Text(verbatim: shown ?? (rows.isEmpty ? "Добавьте варианты ниже" : "Крутите колесо 🎡"))
                    .font(.title2.bold()).multilineTextAlignment(.center)
                    .contentTransition(.opacity)
                    .animation(.easeOut(duration: 0.08), value: shown)
                Button { spin(rows) } label: { Label("Крутить", systemImage: "arrow.triangle.2.circlepath").wideButton() }
                    .buttonStyle(GhostButtonStyle())
                    .disabled(rows.isEmpty || spinning)
                Text("Что нравится обоим, выпадает чаще").font(.caption).opacity(0.85)
            }
            .foregroundStyle(Color.onLove)
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            HStack(spacing: 10) {
                TextField(list == "watch" ? "Фильм или сериал" : "Блюдо или место", text: $draft).cuteInput()
                    .submitLabel(.done)
                    .onSubmit(add)
                Button(action: add) {
                    Image(systemName: "plus.circle.fill").font(.system(size: 34)).foregroundStyle(Color.love)
                }
                .disabled(trimmed(draft).isEmpty)
                .accessibilityLabel("Добавить")
            }
            if rows.isEmpty {
                EmptyState(icon: list == "watch" ? "film" : "fork.knife", text: "Добавляйте, что хочется, и ставьте сердечки 💞")
            }
            ForEach(rows) { item in
                let mine = like(item, mine: true), theirs = like(item, mine: false)
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(verbatim: item.title).font(.headline)
                        Text(verbatim: theirs ? "\(Thoughts.pronoun) тоже хочет 💞" : "Добавил(а): \(Ours.who(item))")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Button { toggle(item, now: !mine) } label: {
                        Image(systemName: mine ? "heart.fill" : "heart").font(.title2).foregroundStyle(Color.love)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(mine ? "Убрать сердечко" : "Хочу")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
                .contextMenu {
                    if item.mine {
                        Button("Удалить", systemImage: "trash", role: .destructive) {
                            run("plan", $items, $error) { try await Ours.delete(item) }
                        }
                    }
                }
            }
        }
    }

    private func like(_ item: PairSpace.Item, mine: Bool) -> Bool {
        items.contains { $0.kind == "plan_like" && $0.mine == mine && $0.detail == item.id.uuidString && $0.title == "yes" }
    }

    private func score(_ item: PairSpace.Item) -> Int { (like(item, mine: true) ? 1 : 0) + (like(item, mine: false) ? 1 : 0) }

    private func add() {
        let text = trimmed(draft)
        guard !text.isEmpty else { return }
        draft = ""
        run("plan", $items, $error) { try await Ours.send(kind, title: text) }
    }

    private func toggle(_ item: PairSpace.Item, now: Bool) {
        guard let pair = store.pair else { return }
        run("plan", $items, $error) {
            try await PairSpace.send("plan_like", title: now ? "yes" : "no", detail: item.id.uuidString,
                                     id: PairSpace.slot("like." + item.id.uuidString, in: pair), pair: pair)
        }
    }

    /// Колесо: быстро перебирает варианты и замедляется. Оба «хочу» — вес 4, один — 2, никто — 1.
    private func spin(_ rows: [PairSpace.Item]) {
        let bag = rows.flatMap { item in Array(repeating: item.title, count: [1, 2, 4][score(item)]) }
        guard let final = bag.randomElement() else { return }
        spinning = true
        Task {
            for step in 0..<16 {
                shown = rows.randomElement()?.title
                UISelectionFeedbackGenerator().selectionChanged()
                try? await Task.sleep(for: .milliseconds(50 + step * 14))
            }
            shown = final
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            spinning = false
        }
    }
}

// MARK: - Наши первые разы (v31)

/// `memory_first`: событие (title), дата (detail = yyyy-MM-dd), пара слов (body). Лента по датам, удаляет автор.
struct FirstsView: View {
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var adding = false

    static let format: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var body: some View {
        OurScreen(title: "Наши первые разы", category: "memory", items: $items, error: $error) {
            let firsts = items.filter { $0.kind == "memory_first" }.sorted { ($0.detail, $0.created_ms) < ($1.detail, $1.created_ms) }
            GameHeader(title: "Наши первые разы", subtitle: "Первое свидание, первое «люблю», первая поездка…", icon: "sparkles")
            addButton("Добавить «первый раз»") { adding = true }
            if firsts.isEmpty {
                EmptyState(icon: "sparkles", text: "Начните с первого свидания — когда оно было? 💞")
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(firsts) { item in
                    HStack(alignment: .top, spacing: 12) {
                        VStack(spacing: 0) {
                            Circle().fill(Theme.current.gradient).frame(width: 16, height: 16).padding(.top, 4)
                            if item.id != firsts.last?.id { Rectangle().fill(Color.love.opacity(0.3)).frame(width: 2).frame(maxHeight: .infinity) }
                        }
                        .frame(width: 16)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: Self.format.date(from: item.detail)?.formatted(date: .long, time: .omitted) ?? item.detail)
                                .font(.caption.weight(.bold)).foregroundStyle(Color.love)
                            Text(verbatim: item.title).font(.headline)
                            if !item.body.isEmpty { Text(verbatim: item.body).font(.subheadline).foregroundStyle(.secondary) }
                        }
                        .padding(.bottom, 18)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                    .contextMenu {
                        if item.mine {
                            Button("Удалить", systemImage: "trash", role: .destructive) {
                                run("memory", $items, $error) { try await Ours.delete(item) }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
            .opacity(firsts.isEmpty ? 0 : 1)
        }
        .sheet(isPresented: $adding, onDismiss: { Task { if let fresh = await Ours.list("memory") { items = fresh } } }) { AddFirstSheet() }
    }
}

private struct AddFirstSheet: View {
    @State private var title = ""
    @State private var day = Date.now
    @State private var note = ""
    private let ideas = ["Первое свидание", "Первый поцелуй", "Первое «люблю»", "Первая поездка", "Первый подарок", "Первая ночь вместе", "Первая ссора", "Первое фото вдвоём"]

    var body: some View {
        FormSheet(title: "Первый раз", ready: !trimmed(title).isEmpty, save: {
            try await Ours.send("memory_first", title: trimmed(title), body: trimmed(note), detail: FirstsView.format.string(from: day))
        }) {
            CardSection("Что было впервые?") {
                TextField("Например: первое свидание", text: $title).cuteInput()
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(ideas, id: \.self) { idea in
                            Button(idea) { title = idea }
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12).frame(minHeight: 36)
                                .background(Color.love.opacity(0.15), in: Capsule())
                                .buttonStyle(.plain)
                        }
                    }
                }
            }
            CardSection("Когда") {
                DatePicker("Дата", selection: $day, in: ...Date.now, displayedComponents: .date)
            }
            CardSection("Пара слов (по желанию)") {
                TextField("Как это было?", text: $note, axis: .vertical).lineLimit(2...4).cuteInput()
            }
        }
    }
}
