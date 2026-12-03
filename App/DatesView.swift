import PhotosUI
import SwiftUI

/// Экран «Свидания»: рулетка идей, «Хочу с тобой», совпадения и наши прошедшие свидания.
struct DatesView: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var group: String?
    @State private var shown: Dates.Idea?
    @State private var spinning = false
    @State private var rows: [PairSpace.Item] = []
    @State private var inviting = false
    @State private var newIdea = ""
    @State private var addingIdea = false
    @State private var deleting: PairSpace.Item?
    @State private var finishing: Dates.Idea?
    @State private var version = 0
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                let _ = version
                if store.pair == nil { PairInvite() }
                inviteCard
                rouletteCard
                rateCard
                matchesCard
                historyCard
            }
            .padding()
        }
        .themed()
        .navigationTitle("Свидания 💞")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            while !Task.isCancelled {
                await reload()
                do { try await Task.sleep(for: .seconds(8)) } catch { break }
            }
        }
        .sheet(item: $finishing) { idea in
            DateDoneSheet(idea: idea) { await reload() }
        }
        .sheet(isPresented: $inviting, onDismiss: { Task { await reload() } }) { InviteSheet() }
        .alert("Своя идея свидания", isPresented: $addingIdea) {
            TextField("Например: ужин на крыше", text: $newIdea)
            Button("Отмена", role: .cancel) { newIdea = "" }
            Button("Добавить") {
                let text = newIdea.trimmingCharacters(in: .whitespacesAndNewlines)
                newIdea = ""
                guard !text.isEmpty else { return }
                run { try await Dates.addIdea(text); await reload() }
            }
        } message: { Text("Она появится в рулетке и в «Хочу с тобой» у вас обоих.") }
        .confirmationDialog("Удалить это свидание у вас обоих?",
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("Удалить", role: .destructive) {
                if let item = deleting { run { try await Memories.delete(item); await reload() } }
            }
        }
        .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: { Text(error ?? "") }
    }

    // MARK: Рулетка

    private var rouletteCard: some View {
        VStack(spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    chip("✨ Все", nil)
                    ForEach(Dates.groups.filter { !$0.adult || Games.adultUnlocked }) { chip($0.title, $0.id) }
                    if !Dates.custom.isEmpty { chip("✏️ Свои", "own") }
                }
            }
            Text(verbatim: shown?.title ?? "Нажми «Крутить», и я выберу вам свидание")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 90)
                .padding()
                .foregroundStyle(.white)
                .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .scaleEffect(spinning ? 0.97 : 1)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.08), value: shown)
            Button { spin() } label: { Text(spinning ? "Крутится…" : "Крутить 🎲").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
                .disabled(spinning)
            if let idea = shown, !spinning {
                HStack(spacing: 10) {
                    Button { like(idea) } label: {
                        Text(Dates.mine[idea.id] == "yes" ? "💗 Уже хочу" : "Хочу 💗").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity)
                    }
                    Button { finishing = idea } label: { Text("Было ✅").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity) }
                }
                .buttonStyle(CuteButtonStyle())
                .disabled(busy || store.pair == nil)
            }
            Button { addingIdea = true } label: { Label("Своя идея", systemImage: "plus") .font(.subheadline.weight(.bold)) }
                .buttonStyle(.borderless)
                .disabled(store.pair == nil)
        }
        .card()
    }

    // MARK: Приглашение

    private var done: [PairSpace.Item] { rows.filter { $0.kind == "date_done" } }

    private func reload() async {
        if let fresh = await Dates.refresh() { rows = fresh }
        version += 1
    }

    @ViewBuilder private var inviteCard: some View {
        let soon = Date.now.addingTimeInterval(-86_400)
        let incoming = rows.first { $0.kind == "date_invite" && !$0.mine && (Dates.inviteDate($0) ?? .distantPast) > soon }
        let outgoing = rows.first { $0.kind == "date_invite" && $0.mine && (Dates.inviteDate($0) ?? .distantPast) > soon }
        VStack(alignment: .leading, spacing: 12) {
            if let invite = incoming {
                Text("💌 Тебя приглашают на свидание").font(.title3.bold())
                inviteDetails(invite)
                switch Dates.reply(to: invite, in: rows) ?? "" {
                case "yes": Text("Ты ответил(а): «Да!» 💗 Дата уже в отсчёте до встречи").font(.subheadline.weight(.bold)).foregroundStyle(Color.love)
                case "no": Text("Ты предложил(а) другое время — договоритесь в «Посланиях»").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                default:
                    HStack(spacing: 10) {
                        Button { run { try await Dates.answer(invite, yes: false); await reload() } } label: {
                            Text("Другое время").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CuteButtonStyle())
                        Button { run { try await Dates.answer(invite, yes: true); await reload() } } label: {
                            Text("Да! 💗").font(.subheadline.weight(.bold)).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(CuteButtonStyle(filled: true))
                    }
                    .disabled(busy)
                }
            }
            if let invite = outgoing {
                if incoming != nil { Divider() }
                Text("Твоё приглашение").font(.headline)
                inviteDetails(invite)
                let reply = Dates.reply(to: invite, in: rows)
                Text(reply == "yes" ? "Ответ: «Да!» 💗" : reply == "no" ? "Ответ: давай в другое время" : "Ждём ответа…")
                    .font(.subheadline.weight(.bold)).foregroundStyle(reply == "yes" ? Color.love : .secondary)
            }
            Button { inviting = true } label: {
                Label(outgoing == nil ? "Пригласить на свидание" : "Новое приглашение", systemImage: "envelope.open.fill").wideButton()
            }
            .buttonStyle(CuteButtonStyle(filled: incoming == nil && outgoing == nil))
            .disabled(store.pair == nil)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func inviteDetails(_ invite: PairSpace.Item) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let date = Dates.inviteDate(invite) {
                Label { Text(date, format: .dateTime.weekday(.wide).day().month(.wide).hour().minute()) } icon: { Image(systemName: "calendar") }
            }
            if !invite.title.isEmpty { Label(invite.title, systemImage: "mappin.and.ellipse") }
            if !invite.body.isEmpty { Label(invite.body, systemImage: "tshirt.fill") }
        }
        .font(.subheadline.weight(.semibold))
    }

    private func chip(_ title: String, _ id: String?) -> some View {
        Button { group = id } label: { Text(verbatim: title).font(.subheadline.weight(.bold)) }
            .buttonStyle(CuteButtonStyle(filled: group == id))
    }

    private func spin() {
        let pool = Dates.available(group)
        guard !pool.isEmpty else { return }
        let final = pool.filter { $0 != shown }.randomElement() ?? pool[0]
        if reduceMotion { shown = final; return }
        spinning = true
        Task {
            let haptic = UISelectionFeedbackGenerator()
            // Идеи мелькают всё медленнее, как замедляющийся барабан.
            for step in 0..<16 {
                shown = pool.randomElement()
                haptic.selectionChanged()
                try? await Task.sleep(for: .milliseconds(50 + step * step * 2))
            }
            shown = final
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            spinning = false
        }
    }

    // MARK: Хочу с тобой

    private var rateCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Хочу с тобой").font(.title3.bold())
            Text("Отмечай идеи вслепую. Партнёр не увидит твои ответы — только то, что совпало у вас обоих.")
                .font(.footnote).foregroundStyle(.secondary)
            if let idea = Dates.nextToRate {
                Text(verbatim: idea.title)
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 70)
                    .padding(.horizontal, 12)
                    .multilineTextAlignment(.center)
                    .background(Color.love.opacity(0.1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .id(idea.id)
                    .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                                            removal: .move(edge: .leading).combined(with: .opacity)))
                HStack(spacing: 10) {
                    Button { rate(idea, false) } label: { Text("Пропустить").font(.headline).frame(maxWidth: .infinity, minHeight: 34) }
                        .buttonStyle(CuteButtonStyle())
                    Button { rate(idea, true) } label: { Text("💗 Хочу").font(.headline).frame(maxWidth: .infinity, minHeight: 34) }
                        .buttonStyle(CuteButtonStyle(filled: true))
                }
                .disabled(busy || store.pair == nil)
            } else {
                Text("Ты отметил(а) все идеи 🎉").font(.headline)
                Button { Dates.rateSkippedAgain(); version += 1 } label: { Text("Пересмотреть пропущенные").wideButton() }
                    .buttonStyle(CuteButtonStyle())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: Dates.nextToRate?.id)
    }

    private var matchesCard: some View {
        let matches = Dates.matches
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Совпало 💞").font(.title3.bold())
                Spacer()
                if !matches.isEmpty { Text("\(matches.count)").font(.headline).foregroundStyle(Color.love) }
            }
            if matches.isEmpty {
                Text("Когда вам обоим понравится одна идея, она появится здесь.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(matches) { idea in
                HStack {
                    Text(verbatim: idea.title).font(.subheadline.weight(.semibold))
                    Spacer()
                    Button("Было ✅") { finishing = idea }
                        .font(.caption.weight(.bold))
                        .buttonStyle(CuteButtonStyle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    // MARK: Наши свидания

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Наши свидания").font(.title3.bold())
            if done.isEmpty {
                Text("Нажми «Было ✅» после свидания — оно сохранится здесь у вас обоих. Удалить своё — долгое нажатие.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(done) { item in
                DoneRow(item: item)
                    .contextMenu {
                        if item.mine { Button("Удалить", systemImage: "trash", role: .destructive) { deleting = item } }
                    }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func like(_ idea: Dates.Idea) { run { try await Dates.like(idea, true) } }
    private func rate(_ idea: Dates.Idea, _ yes: Bool) { run { try await Dates.like(idea, yes) } }

    private func run(_ action: @escaping () async throws -> Void) {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await action()
                withAnimation { version += 1 }
            } catch { self.error = error.localizedDescription }
        }
    }
}

/// Строка прошедшего свидания: фото (если есть), название и дата.
private struct DoneRow: View {
    let item: PairSpace.Item
    @State private var photo: UIImage?

    var body: some View {
        HStack(spacing: 12) {
            Group {
                if let photo {
                    Image(uiImage: photo).resizable().scaledToFill()
                } else {
                    Text("💞").font(.title2).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.love.opacity(0.12))
                }
            }
            .frame(width: 56, height: 56)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: item.title).font(.subheadline.weight(.semibold)).lineLimit(2)
                Text(item.date, format: .dateTime.day().month(.wide).year()).font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .task(id: item.id) {
            guard item.attachment, photo == nil, let data = try? await PairSpace.file(item) else { return }
            photo = UIImage(data: data)
        }
    }
}

/// «Было ✅»: сохранить свидание с фото (по желанию) у обоих.
private struct DateDoneSheet: View {
    let idea: Dates.Idea
    let saved: () async -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var pick: PhotosPickerItem?
    @State private var data: Data?
    @State private var editing: EditablePhoto?
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    CardSection("Свидание") {
                        Text(verbatim: idea.title).font(.headline)
                    }
                    CardSection("Фото на память") {
                        if let data, let image = UIImage(data: data) {
                            Image(uiImage: image).resizable().scaledToFit()
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        PhotosPicker(selection: $pick, matching: .images) {
                            Label(data == nil ? "Выбрать фото" : "Другое фото", systemImage: "photo").wideButton()
                        }
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Было ✅")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) { Button("Сохранить", action: save).disabled(busy) }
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
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Dates.markDone(idea, photo: data)
                await saved()
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
            } catch { self.error = error.localizedDescription }
        }
    }
}

/// Открытка-приглашение: когда, где, во что одеться.
private struct InviteSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var date = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
    @State private var place = ""
    @State private var note = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    CardSection("Когда") {
                        DatePicker("Дата и время", selection: $date, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                    }
                    CardSection("Где") {
                        TextField("Например: кафе у набережной", text: $place).cuteInput()
                    }
                    CardSection("Во что одеться или что взять") {
                        TextField("Например: что-нибудь красное ❤️", text: $note, axis: .vertical).lineLimit(1...4).cuteInput()
                    }
                    if let error { Text(error).font(.footnote).foregroundStyle(.red) }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Приглашение 💌")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() }.disabled(busy) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Отправить", action: send).disabled(busy || place.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .overlay { if busy { ProgressView() } }
            .interactiveDismissDisabled(busy)
        }
    }

    private func send() {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Dates.invite(at: date, place: place.trimmingCharacters(in: .whitespacesAndNewlines),
                                       note: note.trimmingCharacters(in: .whitespacesAndNewlines))
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                dismiss()
            } catch { self.error = error.localizedDescription }
        }
    }
}
