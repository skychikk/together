import PhotosUI
import SwiftUI

/// Экран «Свидания»: рулетка идей, «Хочу с тобой», совпадения и наши прошедшие свидания.
struct DatesView: View {
    @EnvironmentObject var store: Store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var group: String?
    @State private var shown: Dates.Idea?
    @State private var spinning = false
    @State private var done: [PairSpace.Item] = []
    @State private var finishing: Dates.Idea?
    @State private var version = 0
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                let _ = version
                if store.pair == nil { PairInvite() }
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
                if let rows = await Dates.refresh() { done = rows }
                version += 1
                do { try await Task.sleep(for: .seconds(8)) } catch { break }
            }
        }
        .sheet(item: $finishing) { idea in
            DateDoneSheet(idea: idea) { if let rows = await Dates.refresh() { done = rows } }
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
        }
        .card()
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
                Text("Нажми «Было ✅» после свидания — оно сохранится здесь у вас обоих.")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
            ForEach(done) { item in DoneRow(item: item) }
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
                guard let bytes = try? await pick.loadTransferable(type: Data.self), let image = UIImage(data: bytes),
                      let jpeg = image.resized(1200).jpegData(compressionQuality: 0.78) else {
                    error = "Не удалось открыть выбранное фото."
                    return
                }
                data = jpeg
                error = nil
            }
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
