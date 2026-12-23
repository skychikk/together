import SwiftUI
import PhotosUI

@main
struct TogetherApp: App {
    @StateObject private var account = TogetherAccount()
    @State private var splash = true
    @AppStorage(Theme.appearanceKey, store: Store.defaults) private var appearance = "system"

    init() {
        PairLog.note("Запуск: \(PairLog.state)")
        StateBackup.restoreIfNeeded()  // до TogetherAccount: он читает аккаунт из настроек
        Theme.hideKeyboard = { UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil) }
    }
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ZStack {
                if account.isActive {
                    TogetherHome().id(account.scope).transition(.opacity)
                } else {
                    WelcomeView().fontDesign(.rounded).tint(.love)
                        .preferredColorScheme(Theme.scheme)
                        .transition(.opacity)
                }
                if splash {
                    SplashView().transition(.opacity.combined(with: .scale(scale: 1.15))).zIndex(1)
                }
            }
            .animation(.easeInOut(duration: 0.45), value: account.isActive)
            .environmentObject(account)
            .task {
                try? await Task.sleep(for: .milliseconds(1700))
                withAnimation(.easeInOut(duration: 0.5)) { splash = false }
            }
            .task {
                await account.restore()
                while !Task.isCancelled {
                    if scenePhase == .active { await account.sync() }
                    StateBackup.save()
                    do { try await Task.sleep(for: .seconds(25)) } catch { break }
                }
            }
        }
    }
}

private struct TogetherHome: View {
    @StateObject private var store = Store()
    @State private var activeTab = 0
    @State private var widgetMessage: String?
    @State private var banner: String?
    @AppStorage(Theme.key, store: Store.defaults) private var themeID = "rose"
    @AppStorage(Theme.appearanceKey, store: Store.defaults) private var appearance = "system"  // чтобы смена сразу перерисовала
    @AppStorage("pairSpace.profile.name", store: Store.defaults) private var profileName = ""
    @Environment(\.scenePhase) private var scenePhase

    /// Смена вкладки: тема «Комнаты 18+» только на вкладке «Игры», пока комната открыта.
    private func select(_ tab: Int) {
        Theme.roomMode = tab == 2 && Theme.roomOpen
        activeTab = tab
    }

    var body: some View {
        TabView(selection: Binding(get: { activeTab }, set: { select($0) })) {
            CounterView().tabItem { Label("Мы", systemImage: "heart.fill") }.tag(0)
            TogetherView().tabItem { Label("Вместе", systemImage: "sparkles") }.tag(1)
            GamesView().tabItem { Label("Игры", systemImage: "gamecontroller.fill") }.tag(2)
            MemoryTab().tabItem { Label("Память", systemImage: "photo.stack.fill") }.tag(3)
            NavigationStack { PairMessages(fromWidget: $widgetMessage) }
                .tabItem { Label("Послания", systemImage: "envelope.fill") }.tag(4)
        }
        .id(themeID)  // новая тема — перерисовать все вкладки
        .fontDesign(.rounded)
        .preferredColorScheme(Theme.scheme)  // «Ночная» — тёмная, иначе как выбрано в «Оформлении» (по умолчанию как на iPhone)
        .sheet(isPresented: $store.showAppearance) { PairIcons().tint(.love).fontDesign(.rounded) }
        .onAppear { PairSpace.prepareDevice() }
        .onOpenURL { url in
            guard url.scheme == "together-couple", let action = url.host else { return }
            if action == "messages" { select(4) }
            if action == "voice" || action == "paired" || PairComposeKind(rawValue: action) != nil {
                widgetMessage = action
                select(4)
            }
        }
        .onChange(of: store.openTab) { _, tab in
            if let tab { select(tab); store.openTab = nil }
        }
        .environmentObject(store)
        .tint(.love)
        .fullScreenCover(isPresented: Binding(
            get: { profileName.isEmpty }, set: { _ in }
        )) {
            PairProfile(firstRun: true)
                .interactiveDismissDisabled()
                .tint(.love)
        }
        // Каждый раз, когда приложение открывают, подтягиваем изменения второго телефона.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await store.sync() } }
        }
        // Пока приложение открыто, раз в 8 секунд проверяем касания и профиль партнёра.
        .task {
            while !Task.isCancelled {
                if scenePhase == .active, store.pair != nil {
                    // Профиль партнёра первым, и у каждого шага свой предел: один зависший шаг не держит остальные.
                    _ = await PairSpace.syncProfiles()
                    _ = await withTimeout(20, "касания") { await Thoughts.refresh() }
                    if let kind = Thoughts.takeNew() { show(Thoughts.title, strong: kind.id == "buzz") }
                    store.partnerThought = Thoughts.recent()
                    let feelings = await withTimeout(25, "в сети и чувства") { await Feelings.refresh() }
                    if let alert = feelings.flatMap({ $0 }) { show(alert.text, strong: alert.strong) }
                    _ = await withTimeout(20, "геопозиция") { try? await Feelings.shareLocation() }
                    store.cloudVersion += 1
                }
                do { try await Task.sleep(for: .seconds(8)) } catch { break }
            }
        }
        .overlay(alignment: .top) {
            if let banner {
                Text(verbatim: banner)
                    .font(.headline)
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(.thinMaterial, in: Capsule())
                    .overlay(Capsule().stroke(Color.love.opacity(0.4)))
                    .shadow(color: .love.opacity(0.25), radius: 12, y: 4)
                    .padding(.top, 6)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onTapGesture { self.banner = nil }
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.75), value: banner)
    }

    /// Баннер и вибрация, когда партнёр прислал касание, комплимент или просит поддержки.
    private func show(_ text: String, strong: Bool) {
        banner = text
        if strong {
            Task {
                let haptic = UIImpactFeedbackGenerator(style: .heavy)
                for _ in 0..<4 {
                    haptic.impactOccurred()
                    try? await Task.sleep(for: .milliseconds(220))
                }
            }
        } else {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
        Task {
            try? await Task.sleep(for: .seconds(4))
            if banner == text { banner = nil }
        }
    }
}

// MARK: - Счётчик

struct CounterView: View {
    @EnvironmentObject var store: Store
    @State private var showPair = false
    @State private var showProfile = false
    @State private var showAccount = false
    @State private var sent: String?
    @State private var sending = false
    @State private var error: String?
    @State private var pickMood = false
    @State private var appeared = false
    @State private var burst: String?
    @State private var burstID = UUID()
    @State private var showMeeting = false
    @State private var showNear = false
    @State private var inbox: [Inbox.Event] = []
    @State private var inboxSeen = Inbox.seen
    @State private var showInbox = false
    @State private var showStart = false

    var body: some View {
        NavigationStack {
            ZStack {
                FloatingHearts().ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 18) {
                        CoupleHeader().padding(.top, 4)
                        counterCard
                        if let start = store.startDate, let title = Together.todayMilestone(from: start) {
                            MilestoneCard(title: title)
                        }
                        if store.pair != nil {
                            TodayStrip()
                            thoughtButton
                            moodRow
                        } else {
                            PairInvite()
                        }
                        if let start = store.startDate {
                            Button { showStart = true } label: {
                                HStack {
                                    Label("Вместе с \(start.formatted(date: .long, time: .omitted))", systemImage: "heart.fill")
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text("Изменить").font(.subheadline).foregroundStyle(Color.love)
                                }
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                            .card()
                        }
                    }
                    .multilineTextAlignment(.center)
                    .padding()
                }
            }
            .themed()
            .navigationTitle("Мы")
            .toolbar {
                Menu {
                    Button("Мой профиль", systemImage: "person.crop.circle") { showProfile = true }
                    Button("Аккаунт Together", systemImage: "person.badge.key") { showAccount = true }
                    Button("Оформление", systemImage: "paintpalette") { store.showAppearance = true }
                } label: { Label("Настройки", systemImage: "gearshape") }
                if store.pair != nil {
                    Button {
                        inboxSeen = Inbox.seen
                        showInbox = true
                        Inbox.markSeen()
                    } label: {
                        let unread = inbox.filter { $0.date > Inbox.seen }.count
                        Image(systemName: unread > 0 ? "bell.badge.fill" : "bell.fill")
                            .overlay(alignment: .topTrailing) {
                                if unread > 0 {
                                    Text(unread > 9 ? "9+" : "\(unread)")
                                        .font(.system(size: 10, weight: .heavy)).foregroundStyle(.white)
                                        .padding(.horizontal, 4).frame(minWidth: 16, minHeight: 16)
                                        .background(Color.red, in: Capsule())
                                        .offset(x: 9, y: -8)
                                }
                            }
                    }
                    .accessibilityLabel("Входящие")
                }
                Button { showPair = true } label: {
                    Image(systemName: store.pair == nil ? "person.2.slash" : "person.2.fill")
                }
                .accessibilityLabel("Пара")
            }
            .sheet(isPresented: $showPair) { PairView() }
            .sheet(isPresented: $showProfile) { PairProfile(firstRun: false) }
            .sheet(isPresented: $showAccount) { TogetherAccountView() }
            .sheet(isPresented: $pickMood) { MoodPicker() }
            .sheet(isPresented: $showMeeting) { MeetingSheet() }
            .sheet(isPresented: $showNear) { NearSheet() }
            .sheet(isPresented: $showInbox) { InboxView(events: inbox, seen: inboxSeen) }
            .sheet(isPresented: $showStart) { StartDateSheet() }
            .task(id: store.pair) {
                while !Task.isCancelled {
                    if store.pair != nil { inbox = await Inbox.load() }
                    do { try await Task.sleep(for: .seconds(20)) } catch { break }
                }
            }
            .modifier(Sender(error: $error))
            .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) { appeared = true } }
        }
    }

    @ViewBuilder private var counterCard: some View {
        VStack(spacing: 6) {
            if let start = store.startDate {
                let total = Together.parts(from: start).total
                let m = Together.nextMilestone(from: start)
                Text("вместе уже").font(.subheadline).foregroundStyle(.secondary)
                CountUpNumber(value: total)
                    .font(.system(size: 76, weight: .heavy, design: .rounded))
                    .foregroundStyle(Theme.current.gradient)
                    .scaleEffect(appeared ? 1 : 0.6)
                    .opacity(appeared ? 1 : 0)
                Text(Together.word(total, "день", "дня", "дней")).font(.title2.weight(.semibold))
                Text(Together.longText(from: start)).font(.headline).foregroundStyle(.secondary)
                Text("До «\(m.title)» — \(m.daysLeft) \(Together.word(m.daysLeft, "день", "дня", "дней"))")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                let anniversary = Together.nextAnniversary(of: start)
                HStack(spacing: 8) {
                    Button { showMeeting = true } label: {
                        tile("до встречи", Feelings.meetingText() ?? "назначить", Color.love)
                    }
                    tile("годовщина", anniversary.daysLeft == 0 ? "сегодня!" : "через \(anniversary.daysLeft) д", .purple)
                    Button { showNear = true } label: {
                        tile("между нами", Feelings.distanceText ?? "включить", .blue)
                    }
                }
                .buttonStyle(.plain)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 8)
                Text("«Между нами» — расстояние между вашими телефонами, когда оба включат геопозицию")
                    .font(.caption2).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Image(systemName: "heart.fill")
                    .font(.system(size: 70))
                    .foregroundStyle(Theme.current.gradient)
                    .symbolEffect(.pulse)
                Text("Когда всё началось?").font(.title3.bold())
                Text("Выбери дату — и я начну считать ваши дни 💕")
                    .font(.subheadline).foregroundStyle(.secondary)
                DatePicker("Дата", selection: Binding(get: { store.startDate ?? .now }, set: { store.startDate = $0 }),
                           in: ...Date.now, displayedComponents: .date)
                    .labelsHidden()
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    private func tile(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title).font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            Text(verbatim: value).font(.system(.subheadline, design: .rounded).weight(.bold))
                .foregroundStyle(color).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 8).padding(.horizontal, 4)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    @ViewBuilder private var moodRow: some View {
        let _ = store.cloudVersion
        let mine = Moods.today(Store.role)
        HStack(spacing: 10) {
            Button { pickMood = true } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("моё настроение").font(.caption2.weight(.bold)).opacity(0.9)
                    Text(mine.map { "\($0.emoji) \($0.text(for: Store.role))" } ?? "Выбрать ✨")
                        .font(.headline).fixedSize(horizontal: false, vertical: true)
                        .frame(minHeight: 30, alignment: .leading)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            }
            .buttonStyle(CuteButtonStyle(filled: true))
            energyCard
        }
        .fixedSize(horizontal: false, vertical: true)
        if let partner = Moods.today(Thoughts.partnerRole) {
            let energy = Feelings.energy("partner").map { " · энергия \($0)/5" } ?? ""
            Text("\(Thoughts.pronoun): \(partner.emoji) \(partner.text(for: Thoughts.partnerRole))\(energy)")
                .font(.subheadline)
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(Color.love.opacity(0.12), in: Capsule())
        }
    }

    /// Энергия 1…5: нажатие на полоску ставит значение, партнёр его видит.
    private var energyCard: some View {
        let value = Feelings.energy("mine") ?? 0
        return VStack(alignment: .leading, spacing: 6) {
            Text("энергия · видно партнёру").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { level in
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        setEnergy(level)
                    } label: {
                        Capsule().fill(level <= value ? Color.green : Color.secondary.opacity(0.2))
                            .frame(height: 12)
                            .frame(maxWidth: .infinity, minHeight: 30, maxHeight: 30)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Энергия \(level) из 5")
                }
            }
        }
        .padding(.vertical, 10).padding(.horizontal, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.love.opacity(0.18), radius: 8, y: 4)
    }

    private func setEnergy(_ level: Int) {
        Task {
            do { try await Feelings.setEnergy(level); store.cloudVersion += 1 }
            catch { Oops.retry = { setEnergy(level) }; self.error = Oops.text(error) }
        }
    }

    private func sendThought(_ kind: Thoughts.Kind) {
        sending = true
        Task {
            do {
                try await Thoughts.send(kind)
                withAnimation { sent = kind.id }
            } catch {
                Oops.retry = { sendThought(kind) }
                self.error = Oops.text(error)
            }
            sending = false
        }
    }

    @ViewBuilder private var thoughtButton: some View {
        VStack(spacing: 10) {
            Text("Пошли нежность 💌").font(.headline)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: Thoughts.kinds.count), spacing: 6) {
                ForEach(Thoughts.kinds, id: \.id) { kind in
                    Button {
                        burst = kind.id
                        burstID = UUID()
                        UIImpactFeedbackGenerator(style: kind.id == "buzz" ? .heavy : .medium).impactOccurred()
                        sendThought(kind)
                    } label: {
                        VStack(spacing: 4) {
                            Text(kind.emoji).font(.title2)
                            Text(sent == kind.id ? "💕" : kind.button)
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .fixedSize(horizontal: false, vertical: true)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity, minHeight: 58, maxHeight: .infinity)
                    }
                    .buttonStyle(CuteButtonStyle(compact: true))
                    .accessibilityLabel(kind.button)
                    .overlay { if burst == kind.id { ZStack { HeartBurst(); EmojiBurst(emoji: kind.emoji) }.id(burstID) } }
                }
            }
            .disabled(sending)
            if let thought = store.partnerThought {
                (Text("\(Thoughts.title) — в ") + Text(thought, style: .time))
                    .font(.subheadline).foregroundStyle(Color.love)
            }
        }
        .card()
    }
}

// MARK: - Выбор настроения

struct MoodPicker: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(Moods.all) { mood in
                        Button {
                            busy = true
                            Task {
                                do {
                                    try await Moods.set(mood)
                                    store.cloudVersion += 1
                                    dismiss()
                                } catch {
                                    self.error = Oops.text(error)
                                }
                                busy = false
                            }
                        } label: {
                            VStack(spacing: 4) {
                                Text(mood.emoji).font(.system(size: 36))
                                Text(mood.text(for: Store.role)).font(.subheadline)
                            }
                            .frame(maxWidth: .infinity, minHeight: 80)
                            .background(Color.love.opacity(Moods.today(Store.role) == mood ? 0.3 : 0.08),
                                        in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .themed()
            .disabled(busy)
            .overlay { if busy { ProgressView() } }
            .navigationTitle("Настроение дня")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
            .modifier(Sender(error: $error))
        }
    }
}

// MARK: - Пара: общий код для двух телефонов

struct PairView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var input = ""
    @State private var confirmLeave = false
    @AppStorage("pairSpace.profile.name", store: Store.defaults) private var myName = ""
    @AppStorage("pairSpace.profile.avatar", store: Store.defaults) private var myAvatar = Data()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    let _ = store.cloudVersion
                    HStack(spacing: 14) {
                        PairAvatar(name: myName, data: myAvatar, size: 78)
                            .overlay(Circle().stroke(.white, lineWidth: 4))
                        Image(systemName: "heart.fill").font(.title).foregroundStyle(Color.love)
                            .symbolEffect(.pulse, isActive: store.pair != nil)
                        if store.pair != nil, let partner = Store.defaults.string(forKey: "partner.name"), !partner.isEmpty {
                            PairAvatar(name: partner, data: Store.defaults.data(forKey: "partner.avatar") ?? Data(), size: 78)
                                .overlay(Circle().stroke(.white, lineWidth: 4))
                        } else {
                            Text("?").font(.title.bold()).foregroundStyle(Color.love.opacity(0.5))
                                .frame(width: 78, height: 78)
                                .background(Color.cardFill, in: Circle())
                                .overlay(Circle().strokeBorder(Color.love.opacity(0.4), style: StrokeStyle(lineWidth: 3, dash: [6, 5])))
                        }
                    }
                    .shadow(color: Color.love.opacity(0.2), radius: 10, y: 5)
                    .padding(.vertical, 6)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Я в паре").font(.title3.bold())
                        RolePicker()
                    }
                    .card()
                    if let pair = store.pair {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Ваш код пары").font(.title3.bold())
                            Text(pair).font(.footnote.monospaced().weight(.semibold)).textSelection(.enabled)
                                .frame(maxWidth: .infinity).padding(12)
                                .background(Color.love.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(Color.love.opacity(0.4), style: StrokeStyle(lineWidth: 2, dash: [6, 5])))
                            HStack(spacing: 10) {
                                ShareLink(item: pair) { Text("Отправить").wideButton() }
                                    .buttonStyle(CuteButtonStyle(filled: true))
                                Button { UIPasteboard.general.string = pair } label: { Text("Скопировать").wideButton() }
                                    .buttonStyle(CuteButtonStyle())
                            }
                            Text("Отправь код своей половинке — пусть введёт его у себя в этом же окне. Никому больше не показывай.")
                                .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        }
                        .card()
                        VStack(alignment: .leading, spacing: 10) {
                            if store.syncing {
                                HStack { ProgressView(); Text("Синхронизация…") }
                            } else if let error = store.syncError {
                                Text(error).foregroundStyle(.red)
                            } else {
                                Label("Синхронизировано", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                            }
                            if let status = Store.defaults.string(forKey: PairSpace.statusKey) {
                                Text(verbatim: status).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                            }
                            if let fix = Store.defaults.string(forKey: "pairSpace.lastFix") {
                                Text(verbatim: fix).font(.caption2).foregroundStyle(.secondary)
                            }
                            if let log = Store.defaults.stringArray(forKey: PairLog.key), !log.isEmpty {
                                DisclosureGroup("Журнал (для Claude)") {
                                    Text(verbatim: log.reversed().joined(separator: "\n"))
                                        .font(.caption2.monospaced()).foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity, alignment: .leading).textSelection(.enabled)
                                }
                                .font(.caption.weight(.semibold))
                            }
                            Button {
                                Task {
                                    await store.sync()
                                    _ = await PairSpace.syncProfiles()
                                    store.cloudVersion += 1
                                }
                            } label: { Text("Синхронизировать сейчас").wideButton() }
                                .buttonStyle(CuteButtonStyle())
                        }
                        .font(.subheadline.weight(.bold))
                        .card()
                        Button("Отключиться от пары", role: .destructive) { confirmLeave = true }.font(.headline)
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Соединяем вас").font(.title3.bold())
                            Text("Один из вас создаёт код, второй вводит его ниже.")
                                .font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                            Button {
                                store.pair = UUID().uuidString
                                Task { await store.sync() }
                            } label: { Text("Создать код пары").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                        }
                        .card()
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Уже есть код?").font(.title3.bold())
                            CuteField(title: "Код партнёра") {
                                TextField("Вставь код", text: $input)
                                    .textInputAutocapitalization(.characters)
                                    .autocorrectionDisabled()
                            }
                            Button {
                                store.pair = input.trimmingCharacters(in: .whitespacesAndNewlines)
                                Task { await store.sync() }
                            } label: { Text("Подключиться 💞").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                            .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).count < 20)
                        }
                        .card()
                    }
                }
                .padding(20)
            }
            .themed()
            .navigationTitle("Пара")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
            .confirmationDialog("Отключиться? Фото на этом телефоне останутся, но перестанут обновляться.",
                                isPresented: $confirmLeave, titleVisibility: .visible) {
                Button("Отключиться", role: .destructive) { store.pair = nil }
            }
        }
    }
}

/// Кто я в паре: две большие кнопки. Роль хранится только на этом телефоне: у каждого из пары своя.
struct RolePicker: View {
    @AppStorage("role", store: Store.defaults) private var role = ""

    var body: some View {
        HStack(spacing: 10) {
            option("boy", "🙋‍♂️ Парень")
            option("girl", "🙋‍♀️ Девушка")
        }
    }

    private func option(_ id: String, _ title: String) -> some View {
        Button {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
            role = id
        } label: { Text(title).wideButton() }
        .buttonStyle(CuteButtonStyle(filled: role == id))
        .accessibilityAddTraits(role == id ? .isSelected : [])
    }
}

// MARK: - Календарь

struct DayItem: Identifiable {
    let date: Date
    var id: String { Store.key(date) }
}

struct CalendarView: View {
    @EnvironmentObject var store: Store
    @State private var month = Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: .now))!
    @State private var selected: DayItem?
    @State private var dayPhotos: [String: PairSpace.Item] = [:]  // первое общее фото каждого дня месяца

    private let cal = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    /// Дни месяца; nil — пустые клетки до понедельника.
    private var days: [Date?] {
        let count = cal.range(of: .day, in: .month, for: month)!.count
        let offset = (cal.component(.weekday, from: month) + 5) % 7   // Пн = 0
        return Array(repeating: nil, count: offset)
            + (0..<count).map { cal.date(byAdding: .day, value: $0, to: month)! }
    }

    var body: some View {
        // Без своего NavigationStack: календарь живёт внутри вкладки «Память».
            ScrollView {
                HStack {
                    monthButton("chevron.left", "Прошлый месяц") { shift(-1) }
                    Spacer()
                    Text(month, format: .dateTime.month(.wide).year()).font(.title3.bold())
                    Spacer()
                    monthButton("chevron.right", "Следующий месяц") { shift(1) }
                }
                .padding(.vertical)

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"], id: \.self) {
                        Text($0).font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                        if let day {
                            DayCell(date: day, memory: store.memories[Store.key(day)], extra: dayPhotos[Store.key(day)])
                                .onTapGesture { selected = DayItem(date: day) }
                        } else {
                            Color.clear.frame(height: 52)
                        }
                    }
                }
                Label(monthIsEmpty ? "В этом месяце пока пусто — нажми на день, чтобы добавить фото"
                                   : "Нажми на день, чтобы добавить фото и заметку", systemImage: "hand.tap")
                    .font(.footnote).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .themed()
            .refreshable { await store.sync() }   // потянуть вниз — обновить
            .safeAreaInset(edge: .bottom) {
                if store.syncError != nil {
                    Text("Нет связи с сервером. Потяни экран вниз, чтобы обновить.")
                        .font(.caption.weight(.semibold)).foregroundStyle(.red)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(.thinMaterial, in: Capsule())
                        .padding(8)
                }
            }
            .sheet(item: $selected, onDismiss: { Task { await loadPhotos() } }) { DayView(date: $0.date) }
            .task(id: month) { await loadPhotos() }
    }

    private var monthIsEmpty: Bool {
        !days.compactMap { $0 }.contains { store.memories[Store.key($0)] != nil || dayPhotos[Store.key($0)] != nil }
    }

    private func monthButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.headline)
                .frame(width: 44, height: 44)
                .background(Color.cardFill, in: Circle())
                .shadow(color: Color.love.opacity(0.18), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.love)
        .accessibilityLabel(label)
    }

    private func loadPhotos() async {
        guard store.pair != nil, let end = cal.date(byAdding: DateComponents(month: 1, day: -1), to: month),
              let rows = try? await DayPhotos.list(from: month, to: end) else { return }
        var first: [String: PairSpace.Item] = [:]
        for row in rows where first[row.detail] == nil { first[row.detail] = row }
        dayPhotos = first
    }

    private func shift(_ n: Int) { month = cal.date(byAdding: .month, value: n, to: month)! }
}

struct DayCell: View {
    let date: Date
    let memory: Memory?
    var extra: PairSpace.Item?

    private var hasPhoto: Bool { memory?.hasPhoto == true || extra != nil }

    var body: some View {
        ZStack {
            if memory?.hasPhoto == true, let img = Store.thumb(for: date) {
                Image(uiImage: img).resizable().scaledToFill()
                    .overlay(Color.black.opacity(0.25))
            } else if let extra {
                Color.love.opacity(0.25)
                    .overlay { DayPhotoImage(item: extra).allowsHitTesting(false) }
                    .overlay(Color.black.opacity(0.25))
                    .clipped()
            } else if memory != nil {
                Color.love.opacity(0.25)
            } else {
                Color.cardFill
            }
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.callout.bold())
                .foregroundStyle(hasPhoto ? .white : .primary)
        }
        .frame(height: 52)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay {
            if Calendar.current.isDateInToday(date) {
                RoundedRectangle(cornerRadius: 10).stroke(.love, lineWidth: 2)
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Один день: фото + подпись

struct DayView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let date: Date

    @State private var caption = ""
    @State private var note = ""
    @AppStorage("role", store: Store.defaults) private var role = ""
    @State private var image: UIImage?
    @State private var pick: PhotosPickerItem?
    @State private var error: String?
    @State private var confirmDelete = false
    @State private var notice: String?
    @State private var busy = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    DayPhotosSection(date: date, legacy: image)
                    CardSection("Подпись") {
                        TextField("Что было в этот день?", text: $caption, axis: .vertical).cuteInput()
                    }
                    ForEach(["boy", "girl"], id: \.self) { who in
                        CardSection(who == "boy" ? "💙 Заметка парня" : "💗 Заметка девушки") {
                            if who == role {
                                TextField("Твоя заметка об этом дне", text: $note, axis: .vertical).cuteInput()
                            } else {
                                let text = (who == "boy" ? memory?.noteBoy : memory?.noteGirl) ?? ""
                                Text(text.isEmpty ? "Пока пусто" : text)
                                    .foregroundStyle(text.isEmpty ? Color.secondary : Color.primary)
                            }
                        }
                    }
                    if role.isEmpty {
                        Text("Чтобы писать свою заметку, выбери в окне «Пара», кто ты: парень или девушка.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    if store.memories[Store.key(date)] != nil {
                        Button { confirmDelete = true } label: {
                            Label("Удалить этот день", systemImage: "trash").wideButton().foregroundStyle(.red)
                        }
                        .buttonStyle(CuteButtonStyle())
                    }
                }
                .padding()
            }
            .themed()
            .navigationTitle(date.formatted(date: .long, time: .omitted))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        run {
                            if let message = try await store.save(date, caption: caption, note: note, image: image) {
                                notice = message
                                return false
                            }
                            return true
                        }
                    }
                    .disabled((caption.isEmpty && note.isEmpty && image == nil && memory == nil) || busy)
                }
            }
            .confirmationDialog("Удалить фото, подпись и обе заметки за этот день?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Удалить", role: .destructive) { run { try await store.remove(date); return true } }
            }
            .modifier(Sender(error: $error))
            .alert("Сохранено", isPresented: Binding(get: { notice != nil }, set: { if !$0 { notice = nil } })) {
                Button("OK") { dismiss() }
            } message: { Text(notice ?? "") }
            .overlay { if busy { ProgressView() } }
            .onAppear {
                caption = memory?.caption ?? ""
                note = (role == "boy" ? memory?.noteBoy : role == "girl" ? memory?.noteGirl : nil) ?? ""
                image = Store.photo(for: date)
            }
            .onChange(of: pick) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self) { image = UIImage(data: data) }
                }
            }
        }
    }

    private var memory: Memory? { store.memories[Store.key(date)] }

    /// action возвращает true, если окно можно сразу закрыть.
    private func run(_ action: @escaping () async throws -> Bool) {
        busy = true
        Task {
            defer { busy = false }
            do { if try await action() { dismiss() } } catch { self.error = Oops.text(error) }
        }
    }
}

struct PairProfile: View {
    let firstRun: Bool
    @Environment(\.dismiss) private var dismiss
    @AppStorage("pairSpace.profile.name", store: Store.defaults) private var savedName = ""
    @AppStorage("pairSpace.profile.avatar", store: Store.defaults) private var savedAvatar = Data()
    @State private var name = ""
    @State private var avatar = Data()
    @State private var selection: PhotosPickerItem?
    @State private var loading = false
    @State private var photoError = false
    @State private var showAccount = false
    @AppStorage(Sea.cheatKey, store: Store.defaults) private var cheats = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    if firstRun {
                        VStack(alignment: .leading, spacing: 8) {
                            StepBar(step: 1, total: 2)
                            Text("Давай знакомиться 💗").font(.system(.title, design: .rounded).bold()).padding(.top, 6)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    ProfilePhoto(name: name, avatar: avatar, selection: $selection, loading: loading)
                    if !avatar.isEmpty {
                        Button("Убрать фото, оставить букву") { avatar = Data() }.font(.footnote.weight(.heavy))
                    }
                    VStack(spacing: 14) {
                        CuteField(title: "Как тебя зовут?") {
                            TextField("Имя", text: $name)
                                .textContentType(.givenName)
                                .submitLabel(.done)
                        }
                        RolePicker()
                    }
                    .card()
                    Button {
                        savedAvatar = avatar
                        savedName = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
                        Task { await PairSpace.syncProfiles() }
                        if !firstRun { dismiss() }
                    } label: { Text(firstRun ? "Дальше →" : "Сохранить").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || loading)
                    if firstRun {
                        Button { showAccount = true } label: {
                            Label("У меня есть аккаунт — войти", systemImage: "person.crop.circle.fill").wideButton()
                        }
                        .buttonStyle(CuteButtonStyle())
                    }
                }
                .padding(20)
            }
            .themed()
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle(firstRun ? "" : "Мой профиль")
            .toolbar {
                if !firstRun {
                    ToolbarItem(placement: .topBarLeading) {
                        Menu {
                            Section("Морской бой: видно корабли партнёра. Партнёр увидит, что ты подглядываешь") {
                                Toggle("Использовать читы", isOn: $cheats)
                            }
                        } label: { Image(systemName: "ellipsis") }
                        .accessibilityLabel("Ещё")
                    }
                    ToolbarItem(placement: .topBarTrailing) { Button("Готово") { dismiss() } }
                }
            }
            .sheet(isPresented: $showAccount) { TogetherAccountView() }
            .onAppear { name = savedName; avatar = savedAvatar }
            .task(id: selection) {
                guard let selection else { loading = false; return }
                loading = true
                defer { if !Task.isCancelled { loading = false } }
                do {
                    let data = try await selection.loadTransferable(type: Data.self)
                    guard !Task.isCancelled else { return }
                    guard let data, let image = UIImage(data: data), let jpeg = image.resized(320).jpegData(compressionQuality: 0.82)
                    else { photoError = true; return }
                    avatar = jpeg
                } catch { if !Task.isCancelled { photoError = true } }
            }
            .alert("Не удалось открыть фото", isPresented: $photoError) { Button("OK") {} }
        }
    }
}

/// Шапка вкладки «Мы»: твоя аватарка, сердце и аватарка партнёра.
struct CoupleHeader: View {
    @EnvironmentObject var store: Store
    @AppStorage("pairSpace.profile.name", store: Store.defaults) private var myName = ""
    @AppStorage("pairSpace.profile.avatar", store: Store.defaults) private var myAvatar = Data()

    var body: some View {
        let _ = store.cloudVersion
        let partnerName = Store.defaults.string(forKey: "partner.name") ?? ""
        let partnerAvatar = Store.defaults.data(forKey: "partner.avatar") ?? Data()
        let partnerLine = [Feelings.status("partner")?.text(for: Thoughts.partnerRole), Feelings.partnerTime()]
            .compactMap { $0 }.joined(separator: " · ")
        HStack(spacing: 10) {
            person(myName.isEmpty ? "Я" : myName, myAvatar, Feelings.status("mine")?.text(for: Store.role) ?? "", online: false)
            HeartLink(online: store.pair != nil && Feelings.partnerOnline)
            person(partnerName.isEmpty ? (store.pair == nil ? "Пока никого" : "Ждём 💌") : partnerName, partnerAvatar, partnerLine,
                   online: store.pair != nil && Feelings.partnerOnline)
        }
    }

    private func person(_ name: String, _ avatar: Data, _ line: String, online: Bool) -> some View {
        VStack(spacing: 3) {
            if store.pair == nil && name == "Пока никого" {
                Circle().fill(Color.cardFill)
                    .overlay(Circle().strokeBorder(Color.love.opacity(0.45), style: StrokeStyle(lineWidth: 3, dash: [6, 5])))
                    .overlay(Text("?").font(.system(size: 26, weight: .heavy, design: .rounded)).foregroundStyle(Color.love.opacity(0.55)))
                    .frame(width: 60, height: 60)
            } else {
            PairAvatar(name: name, data: avatar, size: 60)
                .overlay(Circle().stroke(Color.cardFill, lineWidth: 3))
                .shadow(color: .love.opacity(0.3), radius: 6, y: 3)
                .overlay(alignment: .bottomTrailing) {
                    if online {
                        Circle().fill(Color.green).frame(width: 16, height: 16)
                            .overlay(Circle().stroke(Color.cardFill, lineWidth: 3))
                            .offset(x: -2, y: -2)
                            .transition(.scale.combined(with: .opacity))
                            .accessibilityLabel("В сети")
                    }
                }
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: online)
            }
            Text(verbatim: name).font(.subheadline.weight(.bold)).multilineTextAlignment(.center)
            Text(verbatim: line).font(.caption2.weight(.semibold)).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(width: 110)
    }
}

struct PairAvatar: View {
    let name: String
    let data: Data
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle().fill(Color.love.gradient)
            if let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                Text(name.trimmingCharacters(in: .whitespacesAndNewlines).first.map { String($0).uppercased() } ?? "♡")
                    .font(.system(size: size / 2.4, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}

/// Полоса «Сегодня» на главном: серия, до встречи, вопрос дня — чтобы главный экран не был пустым и вёл дальше.
private struct TodayStrip: View {
    @EnvironmentObject var store: Store
    @State private var streak: Int?
    @State private var games: Int?
    @State private var question = "ответить"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Сегодня", systemImage: "sun.max.fill").font(.headline).foregroundStyle(Color.love)
            HStack(spacing: 8) {
                chip("flame.fill", streak.map { "\($0) \(Together.word($0, "день", "дня", "дней"))" } ?? "…", "серия") { store.openTab = 3 }
                chip("gamecontroller.fill", games.map { $0 > 0 ? "\($0) \(Together.word($0, "игра", "игры", "игр"))" : "сыграть" } ?? "…",
                     games ?? 0 > 0 ? "ждут тебя" : "игры") { store.openTab = 2 }
                chip("questionmark.bubble.fill", question, "вопрос дня") { store.openTab = 1 }
            }
            .fixedSize(horizontal: false, vertical: true)
            Text(Questions.today()).font(.subheadline).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Серия — сколько дней подряд вы оба отвечаете на вопрос дня")
                .font(.caption2).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .multilineTextAlignment(.leading)
        .card()
        .task(id: store.pair) {
            streak = await Streak.days()
            while !Task.isCancelled, store.pair != nil {
                if let rows = await Games.refresh() {
                    games = GamesView.mainGames(rows).filter { $0.status?.needsYou == true }.count
                }
                if let answers = try? await Questions.load() {
                    let mine = answers.contains { $0.from_role == Store.role }
                    let theirs = answers.contains { $0.from_role == Thoughts.partnerRole }
                    question = mine ? "отвечено ✓" : theirs ? "ждёт тебя" : "ответить"
                }
                do { try await Task.sleep(for: .seconds(30)) } catch { break }
            }
        }
    }

    private func chip(_ icon: String, _ value: String, _ caption: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.title3).foregroundStyle(Color.love)
                Text(verbatim: value).font(.subheadline.weight(.bold)).fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.center)
                    .contentTransition(.numericText())
                Text(verbatim: caption).font(.caption2).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(CuteButtonStyle(compact: true))
    }
}

/// Дата начала отношений: меняется только здесь, кнопкой «Сохранить», чтобы случайное касание не сбило счётчик.
private struct StartDateSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var day = Date.now

    var body: some View {
        NavigationStack {
            ScrollView {
                CardSection("Когда всё началось?") {
                    DatePicker("Дата", selection: $day, in: ...Date.now, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                }
                .padding()
            }
            .themed()
            .navigationTitle("Начало отношений")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Сохранить") { store.startDate = day; dismiss() } }
            }
            .onAppear { day = store.startDate ?? .now }
        }
        .presentationDetents([.large])
    }
}

/// Праздничная карточка в круглый день: 100, 200… дней, годовщина, месяцы первого года (v29).
private struct MilestoneCard: View {
    let title: String
    @State private var bounce = false

    var body: some View {
        VStack(spacing: 6) {
            Text("🎉").font(.system(size: 44))
                .scaleEffect(bounce ? 1 : 0.7)
            Text("Сегодня \(title)!").font(.title3.bold()).multilineTextAlignment(.center)
            Text("Поздравьте друг друга — отправьте нежность или записку 💌")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .card()
        .overlay { Confetti().frame(height: 520).allowsHitTesting(false) }
        .onAppear { withAnimation(.spring(duration: 0.6, bounce: 0.5)) { bounce = true } }
    }
}
