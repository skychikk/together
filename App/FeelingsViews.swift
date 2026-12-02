import SwiftUI

/// Когда увидимся: дата и время встречи, видны обоим и на виджете.
struct MeetingSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var date = Feelings.meeting ?? Calendar.current.date(byAdding: .day, value: 1, to: .now)!
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "airplane.departure")
                        .font(.system(size: 44))
                        .foregroundStyle(Theme.current.gradient)
                        .symbolEffect(.bounce, value: date)
                    Text("Когда увидимся?").font(.title2.bold())
                    DatePicker("Встреча", selection: $date, in: Date.now..., displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.graphical)
                        .card()
                    Button {
                        save(date)
                    } label: {
                        Text("Сохранить встречу 💕").font(.headline).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    if Feelings.meeting != nil {
                        Button("Убрать встречу", role: .destructive) { save(nil) }
                    }
                }
                .padding()
            }
            .themed()
            .disabled(busy)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
            .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") {}
            } message: { Text(error ?? "") }
        }
    }

    private func save(_ value: Date?) {
        busy = true
        Task {
            do {
                try await Feelings.setMeeting(value)
                store.cloudVersion += 1
                dismiss()
            } catch { self.error = error.localizedDescription }
            busy = false
        }
    }
}

/// «Где мы»: по желанию делимся примерным местом, чтобы видеть расстояние, время и погоду друг друга.
struct NearSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var on = Feelings.sharingLocation
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "location.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(Theme.current.gradient)
                    Text("Где мы").font(.title2.bold())
                    Toggle("Показывать партнёру, где я", isOn: Binding(get: { on }, set: { change($0) }))
                        .font(.headline)
                        .card()
                    VStack(alignment: .leading, spacing: 10) {
                        row("ruler", "Расстояние", Feelings.distanceText ?? "—")
                        row("building.2", "Город партнёра", Feelings.partnerCity ?? "—")
                        row("clock", "Время у партнёра", Feelings.partnerTime() ?? "как у тебя")
                        row("cloud.sun", "Погода у партнёра", Feelings.partnerWeather ?? "—")
                    }
                    .card()
                    Text("Расстояние видно, когда это включили вы оба. Место округляется примерно до километра, точный адрес никто не видит. Погоду приложение берёт с open-meteo.com — туда уходят только эти примерные координаты.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding()
            }
            .themed()
            .disabled(busy)
            .overlay { if busy { ProgressView() } }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
            .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") {}
            } message: { Text(error ?? "") }
        }
    }

    private func row(_ symbol: String, _ title: String, _ value: String) -> some View {
        HStack {
            Image(systemName: symbol).foregroundStyle(Color.love).frame(width: 24)
            Text(title)
            Spacer()
            Text(verbatim: value).bold()
        }
    }

    private func change(_ value: Bool) {
        busy = true
        Task {
            do {
                try await Feelings.setSharing(value)
                on = value
                _ = await Feelings.refresh()
                store.cloudVersion += 1
            } catch {
                Store.defaults.set(on, forKey: "near.enabled")
                self.error = error.localizedDescription
            }
            busy = false
        }
    }
}
