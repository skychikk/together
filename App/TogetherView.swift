import SwiftUI

/// Вкладка «Вместе»: поддержка, статус, комплименты, записка дня, вопрос дня, важные даты.
struct TogetherView: View {
    @EnvironmentObject var store: Store
    @State private var note = ""
    @State private var answer = ""
    @State private var compliment = ""
    @State private var answers: [Questions.Answer] = []
    @State private var addDate = false
    @State private var deleting: ImportantDate?
    @State private var busy: String?             // какая карточка сейчас отправляет — блокируется только она
    @State private var say = 0                   // 0 статус, 1 комплимент, 2 записка
    @State private var allDates = false
    @State private var error: String?
    @State private var done: String?
    @State private var pending: String?           // комплимент ждёт 3 секунды — можно отменить
    @State private var pendingTask: Task<Void, Never>?
    @State private var heartBurst: UUID?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    let _ = store.cloudVersion
                    if store.pair == nil {
                        hint("Сначала подключитесь друг к другу: вкладка «Мы» → значок двух человечков.")
                    } else if Store.role.isEmpty {
                        hint("Выбери в окне «Пара» (вкладка «Мы»), кто ты: парень или девушка.")
                    }
                    datesLink
                    picksLink
                    supportButton
                    sayCard
                    questionCard
                    datesCard
                }
                .padding()
            }
            .themed()
            .navigationTitle("Вместе")
            .overlay(alignment: .bottom) {
                if let pending {
                    HStack(spacing: 12) {
                        Text("Отправлю «\(pending)»").font(.subheadline.weight(.semibold))
                        Button("Отменить") {
                            pendingTask?.cancel()
                            self.pending = nil
                        }
                        .font(.subheadline.weight(.bold))
                    }
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(.thinMaterial, in: Capsule())
                    .padding(.horizontal).padding(.bottom, 12)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                } else if let done {
                    Text(verbatim: done).font(.headline)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .background(.thinMaterial, in: Capsule())
                        .padding(.bottom, 12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: done)
            .animation(.spring(response: 0.4, dampingFraction: 0.7), value: pending)
            .refreshable {
                await store.sync()
                _ = await Feelings.refresh()
                await loadAnswers()
            }
            .task { await loadAnswers() }
            .sheet(isPresented: $addDate) { AddDateView() }
            .confirmationDialog("Удалить «\(deleting?.title ?? "")» у вас обоих?",
                                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                                titleVisibility: .visible) {
                Button("Удалить", role: .destructive) {
                    if let d = deleting { run("dates") { try await ImportantDates.delete(d) } }
                }
            }
            .modifier(Sender(error: $error))
        }
    }

    private var datesLink: some View {
        NavigationLink { DatesView() } label: {
            HStack(spacing: 12) {
                Text("💞").font(.largeTitle)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Свидания").font(.title3.bold())
                    Text(Dates.matches.isEmpty ? "Рулетка идей и «Хочу с тобой»" : "Совпало идей: \(Dates.matches.count)")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.headline).foregroundStyle(Color.love)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(6)
        }
        .buttonStyle(CuteButtonStyle())
    }

    private var picksLink: some View {
        NavigationLink { PicksView() } label: {
            HStack(spacing: 12) {
                Text("🍿").font(.largeTitle)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Что посмотреть / поесть").font(.title3.bold())
                    Text("Общий список и колесо выбора").font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.headline).foregroundStyle(Color.love)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(6)
        }
        .buttonStyle(CuteButtonStyle())
    }

    private func hint(_ text: String) -> some View {
        Text(text).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading).card()
    }

    private func header(_ title: String, _ trailing: String? = nil) -> some View {
        HStack {
            Text(title).font(.title3.bold())
            Spacer()
            if let trailing { Text(verbatim: trailing).font(.caption.weight(.bold)).foregroundStyle(.secondary) }
        }
    }

    // MARK: поддержка

    private var supportButton: some View {
        Button {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
            run("support", done: "🫂 \(Thoughts.pronoun) уже знает") { try await Feelings.askSupport() }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "hand.raised.fill")
                    .font(.title2)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.25), in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text("Мне нужна поддержка").font(.headline)
                    Text("\(Thoughts.pronoun) увидит баннер и вибрацию").font(.caption.weight(.semibold)).opacity(0.9)
                }
                Spacer()
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(CuteButtonStyle(filled: true))
        .sending(busy == "support")
    }

    // MARK: сказать партнёру — статус, комплимент, записка в одной карточке

    private var sayCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Сказать партнёру").font(.title3.bold())
            Picker("Что отправить", selection: $say) {
                Text("Статус").tag(0)
                Text("Комплимент").tag(1)
                Text("Записка").tag(2)
            }
            .pickerStyle(.segmented)
            switch say {
            case 1: complimentCard.overlay { if let heartBurst { HeartBurst().id(heartBurst) } }
            case 2: noteCard
            default: statusCard
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .sending(busy == "say")
    }

    private var statusCard: some View {
        let mine = Feelings.status("mine")?.id
        let partner = Feelings.status("partner").map { "\(Thoughts.pronoun): \($0.text(for: Thoughts.partnerRole))" }
        return VStack(alignment: .leading, spacing: 10) {
            if let partner { Text(verbatim: partner).font(.subheadline.weight(.semibold)).foregroundStyle(Color.love) }
            Text("\(Thoughts.pronoun) видит твой статус").font(.caption).foregroundStyle(.secondary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                ForEach(Feelings.statuses) { status in
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        run("say") { try await Feelings.setStatus(status) }
                    } label: {
                        Label(status.text(for: Store.role), systemImage: status.symbol)
                            .font(.subheadline.weight(.bold))
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 6).padding(.vertical, 8)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .foregroundStyle(mine == status.id ? Color.onLove : Color.primary)
                            .background(mine == status.id ? AnyShapeStyle(Theme.current.gradient) : AnyShapeStyle(Color.love.opacity(0.1)),
                                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var complimentCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let last = Store.defaults.string(forKey: "feel.compliment.partner") {
                Text("\(Thoughts.pronoun): «\(last)»").font(.subheadline.weight(.semibold)).foregroundStyle(Color.love)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Feelings.compliments, id: \.self) { text in
                        Button { send(compliment: text) } label: {
                            Text(text).font(.subheadline.weight(.semibold))
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(width: 150, alignment: .leading)
                                .frame(minHeight: 52, maxHeight: .infinity)
                        }
                        .buttonStyle(CuteButtonStyle())
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.vertical, 8).padding(.horizontal, 2)
            }
            HStack {
                TextField("Свой комплимент…", text: $compliment)
                    .cuteInput()
                Button {
                    send(compliment: compliment)
                    compliment = ""
                } label: { Image(systemName: "paperplane.fill").frame(width: 30, height: 30) }
                .buttonStyle(CuteButtonStyle(filled: true, compact: true))
                .disabled(compliment.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Отправить комплимент")
            }
        }
    }

    /// Комплимент уходит через 3 секунды: случайное касание можно отменить.
    private func send(compliment text: String) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        heartBurst = UUID()
        pendingTask?.cancel()
        pending = text
        pendingTask = Task {
            do { try await Task.sleep(for: .seconds(3)) } catch { return }
            guard pending == text else { return }
            pending = nil
            run("say", done: "💌 Комплимент отправлен") { try await Feelings.sendCompliment(text) }
        }
    }

    // MARK: записка дня

    private var noteCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Одна записка на день, до \(DayNotes.limit) символов").font(.caption).foregroundStyle(.secondary)
            if let theirs = DayNotes.today(Thoughts.partnerRole) {
                Text("\(Thoughts.pronoun): «\(theirs)»").font(.headline)
            } else {
                Text("\(Thoughts.pronoun) пока ничего не \(Thoughts.partner("написал", "написала"))")
                    .foregroundStyle(.secondary)
            }
            HStack {
                TextField("Твоя записка", text: $note)
                    .cuteInput()
                    .onChange(of: note) { _, new in
                        if new.count > DayNotes.limit { note = String(new.prefix(DayNotes.limit)) }
                    }
                Button {
                    let text = note
                    run("say") {
                        try await DayNotes.set(text)
                        note = ""
                    }
                } label: { Image(systemName: "paperplane.fill").frame(width: 30, height: 30) }
                .buttonStyle(CuteButtonStyle(filled: true, compact: true))
                .disabled(note.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Отправить записку")
            }
            if let mine = DayNotes.today(Store.role) {
                Text("Ты: «\(mine)»").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    // MARK: вопрос дня

    private var questionCard: some View {
        let mine = answers.first { $0.from_role == Store.role }?.body
        let theirs = answers.first { $0.from_role == Thoughts.partnerRole }
        return VStack(alignment: .leading, spacing: 10) {
            header("❓ Вопрос дня", mine != nil && theirs?.body != nil ? "оба ответили" : nil)
            Text(Questions.today()).font(.headline)
            if let mine {
                Text(mine)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Color.love.opacity(0.15), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            if let theirs {
                if let body = theirs.body {
                    Text("\(Thoughts.pronoun): \(body)")
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Color.purple.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text("\(Thoughts.pronoun) уже \(Thoughts.partner("ответил", "ответила")). Ответь \(Store.role == "boy" ? "сам" : "сама"), чтобы увидеть 🙈")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
            } else {
                Text("\(Thoughts.pronoun) ещё не \(Thoughts.partner("ответил", "ответила"))")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            TextField(mine == nil ? "Твой ответ" : "Изменить ответ", text: $answer, axis: .vertical)
                .cuteInput()
            Button(mine == nil ? "Ответить" : "Сохранить ответ") {
                let text = answer
                run("question") {
                    try await Questions.save(text)
                    answer = ""
                    answers = try await Questions.load()
                }
            }
            .buttonStyle(CuteButtonStyle(filled: true))
            .disabled(answer.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .card()
        .sending(busy == "question")
    }

    // MARK: важные даты

    private var datesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            let dates = ImportantDates.all.sorted {
                ($0.date.map { Together.nextAnniversary(of: $0).daysLeft } ?? .max) < ($1.date.map { Together.nextAnniversary(of: $0).daysLeft } ?? .max)
            }
            header("📅 Важные даты", dates.count > 1 ? "\(dates.count)" : nil)
            ForEach(allDates ? dates : Array(dates.prefix(1))) { d in
                HStack {
                    VStack(alignment: .leading) {
                        Text(d.title).font(.subheadline.weight(.semibold))
                        if let date = d.date {
                            Text(date.formatted(date: .long, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text(ImportantDates.label(d)).font(.caption.weight(.bold)).foregroundStyle(.love)
                        .multilineTextAlignment(.trailing)
                    Button { deleting = d } label: { Image(systemName: "trash").foregroundStyle(.secondary) }
                        .buttonStyle(.borderless)
                        .accessibilityLabel("Удалить")
                }
                .padding(.vertical, 2)
            }
            HStack {
                if dates.count > 1 {
                    Button { withAnimation(.snappy) { allDates.toggle() } } label: {
                        Label(allDates ? "Свернуть" : "Все даты", systemImage: allDates ? "chevron.up" : "chevron.down").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CuteButtonStyle())
                }
                Button { addDate = true } label: { Label("Добавить", systemImage: "plus").frame(maxWidth: .infinity) }
                    .buttonStyle(CuteButtonStyle())
            }
        }
        .card()
        .sending(busy == "dates")
    }

    private func loadAnswers() async {
        if let list = try? await Questions.load() { answers = list }
    }

    private func run(_ card: String, done message: String? = nil, _ action: @escaping () async throws -> Void) {
        busy = card
        Task {
            do {
                try await action()
                store.cloudVersion += 1
                if let message {
                    done = message
                    try? await Task.sleep(for: .seconds(2))
                    if done == message { done = nil }
                }
            } catch {
                Oops.retry = { run(card, done: message, action) }
                self.error = Oops.text(error)
            }
            busy = nil
        }
    }
}

/// Новая важная дата: название и день в календаре.
struct AddDateView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var day = Date.now
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    CardSection("Что это за день?") {
                        TextField("Например: первое свидание", text: $title).cuteInput()
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(ImportantDates.presets, id: \.self) { p in
                                    Button(p) { title = p }.font(.subheadline.weight(.semibold))
                                }
                            }
                            .padding(.vertical, 8).padding(.horizontal, 4)
                        }
                    }
                    CardSection("Когда это было?") {
                        DatePicker("Дата", selection: $day, displayedComponents: .date)
                            .datePickerStyle(.graphical)
                    }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Важная дата")
            .navigationBarTitleDisplayMode(.inline)
            .disabled(busy)
            .overlay { if busy { ProgressView() } }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        busy = true
                        Task {
                            do {
                                try await ImportantDates.add(title: String(title.prefix(60)), day: day)
                                store.cloudVersion += 1
                                dismiss()
                            } catch {
                                self.error = Oops.text(error)
                            }
                            busy = false
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .modifier(Sender(error: $error))
        }
    }
}

private extension View {
    /// Карточка, которая сейчас отправляет: неактивна и со спиннером, остальной экран работает.
    func sending(_ on: Bool) -> some View {
        disabled(on).overlay { if on { ProgressView() } }
    }
}
