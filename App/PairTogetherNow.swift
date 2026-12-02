import PhotosUI
import SwiftUI
import UIKit
import WidgetKit

struct PairTogetherNow: View {
    @EnvironmentObject private var store: Store
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wallpaper: UIImage?
    @State private var wallpaperID: UUID?
    @State private var wallpaperTimestamp: Int64?
    @State private var picker: PhotosPickerItem?
    @State private var holding = false
    @State private var otherHolding = false
    @State private var lastTouchWrite = Date.distantPast
    @State private var sentHolding = false
    @State private var saving = false
    @State private var error: String?

    var body: some View {
        ScrollView {
        VStack(spacing: 14) {
            if store.pair == nil {
                ContentUnavailableView("Подключи партнёра", systemImage: "person.2",
                    description: Text("Открой окно «Пара» на вкладке «Мы»."))
            } else {
                CardSection("Коснись экрана вместе") {
                    touchPad
                    Text("Откройте этот экран на обоих телефонах и удерживайте сердце.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                CardSection("Общие обои") {
                    if let wallpaper {
                        let image = Image(uiImage: wallpaper)
                        image.resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 16))
                        ShareLink(item: image, preview: SharePreview("Ваши обои", image: image)) {
                            Label("Поделиться обоями", systemImage: "square.and.arrow.up")
                        }
                    }
                    PhotosPicker(selection: $picker, matching: .images) {
                        Label("Установить фото в парном виджете", systemImage: "photo")
                    }
                    .disabled(saving)
                    if saving { ProgressView() }
                }
            }
        }
        .padding()
        }
        .themed()
        .navigationTitle("Сейчас вдвоём")
        .task(id: store.pair) { await connect() }
        .task(id: picker) { await setWallpaper() }
        .onChange(of: phase) { _, value in
            if value != .active { holding = false; otherHolding = false }
        }
        .onDisappear { holding = false; otherHolding = false }
        .alert("Не получилось", isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })) {
            Button("OK") {}
        } message: { Text(error ?? "") }
    }

    private var touchPad: some View {
        let together = holding && otherHolding
        let shape = RoundedRectangle(cornerRadius: 24)
        return VStack(spacing: 10) {
            Image(systemName: together ? "heart.circle.fill" : "heart.fill")
                .font(.system(size: 62, weight: .semibold))
                .scaleEffect(together && !reduceMotion ? 1.22 : 1)
            Text(together ? "Вы коснулись вместе!" : otherHolding ? "Партнёр уже здесь" : "Удерживай сердце")
                .font(.headline)
        }
        .frame(maxWidth: .infinity, minHeight: 165)
        .foregroundStyle(.white)
        .background(together ? Color.purple.gradient : Color.love.gradient, in: shape)
        .contentShape(shape)
        .animation(reduceMotion ? nil : .spring(response: 0.4), value: together)
        .sensoryFeedback(.success, trigger: together) { _, newValue in newValue }
        .gesture(DragGesture(minimumDistance: 0).onChanged { _ in holding = true }
            .onEnded { _ in holding = false })
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Удерживай сердце")
        .accessibilityAction {
            holding = true
            Task { try? await Task.sleep(for: .seconds(5)); holding = false }
        }
    }

    private func connect() async {
        wallpaper = nil
        wallpaperID = nil
        wallpaperTimestamp = nil
        holding = false
        otherHolding = false
        sentHolding = false
        guard let pair = store.pair else { return }
        await refreshWallpaper(pair)
        var cycles = 0
        while !Task.isCancelled, store.pair == pair {
            if phase == .active {
                await updateTouch(pair)
                if cycles % 9 == 0 { await refreshWallpaper(pair) }
                cycles += 1
            }
            do { try await Task.sleep(for: .seconds(1.3)) } catch { break }
        }
    }

    private func updateTouch(_ pair: String) async {
        let desired = holding
        let time = Date.now
        if desired != sentHolding || (desired && time.timeIntervalSince(lastTouchWrite) >= 3) {
            do {
                try await PairSpace.send("room_touch", body: desired ? "on" : "off",
                    id: PairSpace.slot("touch", in: pair), pair: pair)
                lastTouchWrite = time
                sentHolding = desired
            } catch { return }
        }
        guard let rows = try? await PairSpace.list("room", pair: pair), !Task.isCancelled, store.pair == pair else { return }
        otherHolding = rows.contains {
            !$0.mine && $0.kind == "room_touch" && $0.body == "on" && abs(Date.now.timeIntervalSince($0.date)) < 8
        }
    }

    private func refreshWallpaper(_ pair: String) async {
        guard let rows = try? await PairSpace.list("theme", pair: pair),
              let current = rows.first(where: { $0.kind == "theme_wallpaper" && $0.attachment }),
              current.id != wallpaperID || current.created_ms != wallpaperTimestamp,
              let bytes = try? await PairSpace.file(current, pair: pair), let image = UIImage(data: bytes),
              !Task.isCancelled, store.pair == pair else { return }
        wallpaper = image
        wallpaperID = current.id
        wallpaperTimestamp = current.created_ms
    }

    private func setWallpaper() async {
        guard let picker, let pair = store.pair else { return }
        saving = true
        defer { saving = false }
        do {
            guard let raw = try await picker.loadTransferable(type: Data.self),
                  let source = UIImage(data: raw),
                  let data = source.resized(800).jpegData(compressionQuality: 0.78)
            else { throw CocoaError(.fileReadCorruptFile) }
            guard !Task.isCancelled, store.pair == pair else { return }
            try await PairSpace.send("theme_wallpaper", data: data, id: PairSpace.slot("wallpaper", in: pair), pair: pair)
            await refreshWallpaper(pair)
            WidgetCenter.shared.reloadTimelines(ofKind: "PairWallpaper")
        } catch { if !Task.isCancelled { self.error = error.localizedDescription } }
    }
}
