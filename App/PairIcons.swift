import SwiftUI
import UIKit
import WidgetKit

/// «Оформление»: тема (цвета приложения и виджетов) и иконка приложения.
struct PairIcons: View {
    private struct Icon: Identifiable {
        let label: String
        let name: String?
        var id: String { name ?? "original" }
        var preview: String { "Preview" + (name ?? "Original") }
    }

    private let icons = [
        Icon(label: "Розовая", name: nil),
        Icon(label: "Лаванда", name: "LavenderHearts"),
        Icon(label: "Мята", name: "MintHearts"),
        Icon(label: "Персик", name: "PeachHearts"),
        Icon(label: "Небо", name: "SkyHearts"),
        Icon(label: "Ночь", name: "NightHearts"),
        Icon(label: "Послания", name: "BerryLetters"),
        Icon(label: "Радуга", name: "RainbowHearts"),
        Icon(label: "Вишня", name: "CherryHearts"),
        Icon(label: "Закат", name: "SunsetHearts"),
        Icon(label: "Океан", name: "OceanHearts"),
        Icon(label: "Пастель", name: "PastelHearts"),
        Icon(label: "Пастель 🖤", name: "PastelNoirHearts"),
    ]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 3)

    @Environment(\.dismiss) private var dismiss
    @AppStorage(Theme.key, store: Store.defaults) private var themeID = "rose"
    @AppStorage(Theme.appearanceKey, store: Store.defaults) private var appearance = "system"
    @State private var activeIcon = UIApplication.shared.alternateIconName
    @State private var changing = false
    @State private var problem = false
    @State private var tapPoint = CGPoint.zero
    @State private var wave: (id: UUID, colors: [Color])?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Тема 🎨").font(.title3.bold())
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(Theme.all) { theme in
                            Button {
                                if themeID != theme.id { wave = (UUID(), theme.page ?? theme.colors ?? [theme.accent, theme.second]) }
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { themeID = theme.id }
                                WidgetCenter.shared.reloadAllTimelines()
                            } label: {
                                VStack(spacing: 6) {
                                    Circle().fill(theme.page.map { LinearGradient(colors: $0, startPoint: .topLeading, endPoint: .bottomTrailing) } ?? theme.gradient)
                                        .frame(width: 58, height: 58)
                                        .overlay(Text(theme.emoji).font(.title2))
                                        .padding(4)
                                        .overlay(Circle().stroke(theme.accent, lineWidth: themeID == theme.id ? 3 : 0))
                                        .scaleEffect(themeID == theme.id ? 1.08 : 1)
                                    Text(theme.name).font(.caption)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                            .simultaneousGesture(SpatialTapGesture(coordinateSpace: .named("look")).onEnded { tapPoint = $0.location })
                        }
                    }
                    .card()

                    Text("Светлая или тёмная 🌗").font(.title3.bold()).padding(.top, 8)
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Светлая или тёмная", selection: $appearance) {
                            Text("Как на iPhone").tag("system")
                            Text("Светлая").tag("light")
                            Text("Тёмная").tag("dark")
                        }
                        .pickerStyle(.segmented)
                        .disabled(Theme.current.dark)
                        if Theme.current.dark {
                            Text("Тема «Ночная» всегда тёмная.").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                    .card()

                    Text("Иконка приложения 💞").font(.title3.bold()).padding(.top, 8)
                    if UIApplication.shared.supportsAlternateIcons {
                        LazyVGrid(columns: columns, spacing: 14) {
                            ForEach(icons) { icon in
                                Button { change(to: icon) } label: {
                                    VStack(spacing: 6) {
                                        Image(icon.preview).resizable().scaledToFit()
                                            .frame(width: 64, height: 64)
                                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                            .padding(3)
                                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .stroke(Color.love, lineWidth: activeIcon == icon.name ? 3 : 0))
                                        Text(icon.label).font(.caption)
                                    }
                                    .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.plain)
                                .disabled(changing || activeIcon == icon.name)
                            }
                        }
                        .card()
                    } else {
                        Text("В этой установке iOS не разрешает менять иконку.").foregroundStyle(.secondary)
                    }
                    Text("Виджеты тоже перекрасятся в цвет темы (может занять минуту).")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                .padding()
            }
            .coordinateSpace(name: "look")
            .overlay {
                // Новая тема разливается кругом от нажатого кружка.
                if let wave { ThemeWave(colors: wave.colors, center: tapPoint).id(wave.id) }
            }
            .themed()
            .navigationTitle("Оформление")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
            .alert("Не удалось поменять иконку", isPresented: $problem) { Button("OK") {} }
        }
    }

    private func change(to icon: Icon) {
        changing = true
        Task { @MainActor in
            defer { changing = false }
            do {
                try await UIApplication.shared.setAlternateIconName(icon.name)
                activeIcon = UIApplication.shared.alternateIconName
            } catch { problem = true }
        }
    }
}

private struct ThemeWave: View {
    let colors: [Color]
    let center: CGPoint
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var go = false

    var body: some View {
        GeometryReader { geo in
            let r = hypot(geo.size.width, geo.size.height) * 1.1
            Circle()
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: r * 2, height: r * 2)
                .scaleEffect(go ? 1 : 0.02)
                .opacity(go ? 0 : 0.85)
                .position(center)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            if reduceMotion { go = true } else { withAnimation(.easeOut(duration: 0.8)) { go = true } }
        }
    }
}
