import SwiftUI
import PhotosUI

@main
struct TogetherApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup {
            TabView {
                CounterView().tabItem { Label("Мы", systemImage: "heart.fill") }
                CalendarView().tabItem { Label("Календарь", systemImage: "calendar") }
            }
            .environmentObject(store)
            .tint(.pink)
        }
    }
}

// MARK: - Счётчик

struct CounterView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Spacer()
                if let start = store.startDate {
                    let total = Together.parts(from: start).total
                    let m = Together.nextMilestone(from: start)
                    Text("Мы вместе").font(.title3).foregroundStyle(.secondary)
                    Text("\(total)")
                        .font(.system(size: 88, weight: .bold, design: .rounded))
                        .foregroundStyle(.pink)
                    Text(Together.word(total, "день", "дня", "дней")).font(.title2)
                    Text(Together.longText(from: start)).font(.headline)
                    Text("До «\(m.title)» — \(m.daysLeft) \(Together.word(m.daysLeft, "день", "дня", "дней"))")
                        .font(.subheadline).foregroundStyle(.secondary)
                        .padding(.top, 8)
                } else {
                    Text("❤️").font(.system(size: 80))
                    Text("Укажи дату, когда всё началось").font(.headline)
                }
                Spacer()
                DatePicker(
                    "Начало отношений",
                    selection: Binding(get: { store.startDate ?? .now }, set: { store.startDate = $0 }),
                    in: ...Date.now,
                    displayedComponents: .date
                )
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
            .multilineTextAlignment(.center)
            .padding()
            .navigationTitle("Мы")
        }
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
        NavigationStack {
            ScrollView {
                HStack {
                    Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                    Spacer()
                    Text(month, format: .dateTime.month(.wide).year()).font(.title3.bold())
                    Spacer()
                    Button { shift(1) } label: { Image(systemName: "chevron.right") }
                }
                .padding(.vertical)

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"], id: \.self) {
                        Text($0).font(.caption).foregroundStyle(.secondary)
                    }
                    ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                        if let day {
                            DayCell(date: day, memory: store.memories[Store.key(day)])
                                .onTapGesture { selected = DayItem(date: day) }
                        } else {
                            Color.clear.frame(height: 52)
                        }
                    }
                }
            }
            .padding(.horizontal)
            .navigationTitle("Календарь")
            .sheet(item: $selected) { DayView(date: $0.date) }
        }
    }

    private func shift(_ n: Int) { month = cal.date(byAdding: .month, value: n, to: month)! }
}

struct DayCell: View {
    let date: Date
    let memory: Memory?

    var body: some View {
        ZStack {
            if memory?.hasPhoto == true, let img = Store.thumb(for: date) {
                Image(uiImage: img).resizable().scaledToFill()
                    .overlay(Color.black.opacity(0.25))
            } else if memory != nil {
                Color.pink.opacity(0.25)
            } else {
                Color.secondary.opacity(0.08)
            }
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.callout.bold())
                .foregroundStyle(memory?.hasPhoto == true ? .white : .primary)
        }
        .frame(height: 52)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay {
            if Calendar.current.isDateInToday(date) {
                RoundedRectangle(cornerRadius: 10).stroke(.pink, lineWidth: 2)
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
    @State private var image: UIImage?
    @State private var pick: PhotosPickerItem?
    @State private var error: String?
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if let image {
                        Image(uiImage: image).resizable().scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    PhotosPicker(image == nil ? "Добавить фото" : "Заменить фото", selection: $pick, matching: .images)
                }
                Section("Подпись") {
                    TextField("Что было в этот день?", text: $caption, axis: .vertical)
                }
                if store.memories[Store.key(date)] != nil {
                    Button("Удалить этот день", role: .destructive) { confirmDelete = true }
                }
            }
            .navigationTitle(date.formatted(date: .long, time: .omitted))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { run { try store.save(date, caption: caption, image: image) } }
                        .disabled(caption.isEmpty && image == nil)
                }
            }
            .confirmationDialog("Удалить фото и подпись за этот день?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Удалить", role: .destructive) { run { try store.remove(date) } }
            }
            .alert("Не получилось сохранить", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
                Button("OK") {}
            } message: { Text(error ?? "") }
            .onAppear {
                caption = store.memories[Store.key(date)]?.caption ?? ""
                image = Store.photo(for: date)
            }
            .onChange(of: pick) { _, item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self) { image = UIImage(data: data) }
                }
            }
        }
    }

    private func run(_ action: () throws -> Void) {
        do { try action(); dismiss() } catch { self.error = error.localizedDescription }
    }
}
