import SwiftUI

/// Вкладка «Вместе»: записка дня, вопрос дня, важные даты.
struct TogetherView: View {
    @EnvironmentObject var store: Store
    @State private var note = ""
    @State private var answer = ""
    @State private var answers: [Questions.Answer] = []
    @State private var addDate = false
    @State private var deleting: ImportantDate?
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Form {
                let _ = store.cloudVersion
                if store.pair == nil {
                    Section { Text("Сначала подключитесь друг к другу: вкладка «Мы» → значок двух человечков.") }
                } else if Store.role.isEmpty {
                    Section { Text("Выбери в окне «Пара» (вкладка «Мы»), кто ты: парень или девушка.") }
                }
                noteSection
                questionSection
                datesSection
            }
            .themed()
            .navigationTitle("Вместе")
            .disabled(busy)
            .overlay { if busy { ProgressView() } }
            .refreshable {
                await store.sync()
                await loadAnswers()
            }
            .task { await loadAnswers() }
            .sheet(isPresented: $addDate) { AddDateView() }
            .confirmationDialog("Удалить «\(deleting?.title ?? "")» у вас обоих?",
                                isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                                titleVisibility: .visible) {
                Button("Удалить", role: .destructive) {
                    if let d = deleting { run { try await ImportantDates.delete(d) } }
                }
            }
            .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") {}
            } message: { Text(error ?? "") }
        }
    }

    // MARK: записка дня

    private var noteSection: some View {
        Section {
            if let theirs = DayNotes.today(Thoughts.partnerRole) {
                Text("\(Thoughts.pronoun): «\(theirs)»").font(.headline)
            } else {
                Text("\(Thoughts.pronoun) пока ничего не \(Thoughts.partner("написал", "написала"))")
                    .foregroundStyle(.secondary)
            }
            TextField("Твоя записка", text: $note)
                .onChange(of: note) { _, new in
                    if new.count > DayNotes.limit { note = String(new.prefix(DayNotes.limit)) }
                }
            Button("Отправить записку") {
                let text = note
                run {
                    try await DayNotes.set(text)
                    note = ""
                }
            }
            .disabled(note.trimmingCharacters(in: .whitespaces).isEmpty)
            if let mine = DayNotes.today(Store.role) {
                Text("Ты: «\(mine)»").font(.footnote).foregroundStyle(.secondary)
            }
        } header: {
            Text("✉️ Записка дня")
        } footer: {
            Text("До \(DayNotes.limit) символов. Второй увидит её в приложении и на виджете, завтра она исчезнет.")
        }
    }

    // MARK: вопрос дня

    private var questionSection: some View {
        Section("❓ Вопрос дня") {
            Text(Questions.today()).font(.headline)
            let mine = answers.first { $0.from_role == Store.role }?.body
            let theirs = answers.first { $0.from_role == Thoughts.partnerRole }
            if let mine {
                Text("Ты: \(mine)")
            }
            TextField(mine == nil ? "Твой ответ" : "Изменить ответ", text: $answer, axis: .vertical)
            Button(mine == nil ? "Ответить" : "Сохранить ответ") {
                let text = answer
                run {
                    try await Questions.save(text)
                    answer = ""
                    answers = try await Questions.load()
                }
            }
            .disabled(answer.trimmingCharacters(in: .whitespaces).isEmpty)
            if let theirs {
                if let body = theirs.body {
                    Text("\(Thoughts.pronoun): \(body)").foregroundStyle(.love)
                } else {
                    Text("\(Thoughts.pronoun) уже \(Thoughts.partner("ответил", "ответила")). Ответь сам(а), чтобы увидеть 🙈")
                        .foregroundStyle(.secondary)
                }
            } else {
                Text("\(Thoughts.pronoun) ещё не \(Thoughts.partner("ответил", "ответила"))")
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: важные даты

    private var datesSection: some View {
        Section("📅 Важные даты") {
            ForEach(ImportantDates.all) { d in
                HStack {
                    VStack(alignment: .leading) {
                        Text(d.title)
                        if let date = d.date {
                            Text(date.formatted(date: .long, time: .omitted))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text(ImportantDates.label(d)).font(.caption).foregroundStyle(.love)
                        .multilineTextAlignment(.trailing)
                }
                .swipeActions {
                    Button("Удалить", role: .destructive) { deleting = d }
                }
            }
            Button { addDate = true } label: { Label("Добавить дату", systemImage: "plus") }
        }
    }

    private func loadAnswers() async {
        if let list = try? await Questions.load() { answers = list }
    }

    private func run(_ action: @escaping () async throws -> Void) {
        busy = true
        Task {
            do {
                try await action()
                store.cloudVersion += 1
            } catch {
                self.error = error.localizedDescription
            }
            busy = false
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
            Form {
                Section("Что это за день?") {
                    TextField("Например: первое свидание", text: $title)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(ImportantDates.presets, id: \.self) { p in
                                Button(p) { title = p }.buttonStyle(.bordered).tint(.love)
                            }
                        }
                    }
                }
                Section("Когда это было?") {
                    DatePicker("Дата", selection: $day, displayedComponents: .date)
                        .datePickerStyle(.graphical)
                }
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
                                self.error = error.localizedDescription
                            }
                            busy = false
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") {}
            } message: { Text(error ?? "") }
        }
    }
}
