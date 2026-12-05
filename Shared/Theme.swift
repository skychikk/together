import SwiftUI

/// Тема оформления: главный цвет, второй цвет градиента, тёмная ли она. Читают и приложение, и виджеты.
struct Theme: Identifiable, Equatable {
    let id: String
    let name: String
    let emoji: String
    let accent: Color
    let second: Color
    let dark: Bool
    /// Свой набор цветов градиента (радужная); иначе — accent → second.
    var colors: [Color]? = nil
    /// Свой фон экранов сверху вниз (пастельная); иначе — accent → second.
    var page: [Color]? = nil

    static let key = "theme"
    /// Светлая/тёмная: "system" — как на iPhone, "light", "dark". Тема «Ночная» всегда тёмная.
    static let appearanceKey = "appearance"

    static var scheme: ColorScheme? {
        if current.dark { return .dark }
        switch Store.defaults.string(forKey: appearanceKey) {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    /// Чем закрыть клавиатуру — задаёт приложение (в виджете клавиатуры нет).
    static var hideKeyboard: (() -> Void)?

    static let all = [
        Theme(id: "rose", name: "Розовая", emoji: "🌸", accent: Color(red: 1.0, green: 0.37, blue: 0.56),
              second: Color(red: 0.56, green: 0.36, blue: 0.97), dark: false),
        Theme(id: "lavender", name: "Лавандовая", emoji: "💜", accent: Color(red: 0.6, green: 0.45, blue: 0.95),
              second: Color(red: 0.95, green: 0.6, blue: 0.85), dark: false),
        Theme(id: "mint", name: "Мятная", emoji: "🌿", accent: Color(red: 0.18, green: 0.72, blue: 0.6),
              second: Color(red: 0.45, green: 0.6, blue: 0.95), dark: false),
        Theme(id: "peach", name: "Персиковая", emoji: "🍑", accent: Color(red: 1.0, green: 0.48, blue: 0.4),
              second: Color(red: 1.0, green: 0.74, blue: 0.42), dark: false),
        Theme(id: "sky", name: "Небесная", emoji: "☁️", accent: Color(red: 0.27, green: 0.58, blue: 1.0),
              second: Color(red: 0.62, green: 0.48, blue: 0.97), dark: false),
        Theme(id: "night", name: "Ночная", emoji: "🌙", accent: Color(red: 0.98, green: 0.5, blue: 0.75),
              second: Color(red: 0.3, green: 0.22, blue: 0.6), dark: true),
        Theme(id: "rainbow", name: "Радужная", emoji: "🌈", accent: Color(red: 0.93, green: 0.3, blue: 0.55),
              second: Color(red: 0.58, green: 0.36, blue: 0.92), dark: false,
              colors: [Color(red: 0.94, green: 0.3, blue: 0.36), Color(red: 0.97, green: 0.56, blue: 0.22),
                       Color(red: 0.93, green: 0.74, blue: 0.16), Color(red: 0.27, green: 0.74, blue: 0.45),
                       Color(red: 0.26, green: 0.56, blue: 0.95), Color(red: 0.58, green: 0.36, blue: 0.92)]),
        Theme(id: "cherry", name: "Вишнёвая", emoji: "🍒", accent: Color(red: 0.86, green: 0.16, blue: 0.32),
              second: Color(red: 0.98, green: 0.45, blue: 0.5), dark: false),
        Theme(id: "sunset", name: "Закат", emoji: "🌅", accent: Color(red: 0.98, green: 0.45, blue: 0.3),
              second: Color(red: 0.72, green: 0.3, blue: 0.75), dark: false),
        Theme(id: "ocean", name: "Океан", emoji: "🌊", accent: Color(red: 0.1, green: 0.6, blue: 0.75),
              second: Color(red: 0.16, green: 0.3, blue: 0.7), dark: false),
        // Кнопки — тёмно-розовый → лавандовый (белый текст читается), фон — пастельная радуга.
        Theme(id: "pastel", name: "Пастельная", emoji: "🦄", accent: Color(red: 0.76, green: 0.09, blue: 0.36),
              second: Color(red: 0.6, green: 0.4, blue: 0.85), dark: false,
              page: [Color(red: 1.0, green: 0.78, blue: 0.87), Color(red: 1.0, green: 0.84, blue: 0.65),
                     Color(red: 0.99, green: 1.0, blue: 0.71), Color(red: 0.79, green: 1.0, blue: 0.75),
                     Color(red: 0.63, green: 0.77, blue: 1.0), Color(red: 0.8, green: 0.71, blue: 1.0)]),
    ]

    static var current: Theme { all.first { $0.id == Store.defaults.string(forKey: key) } ?? all[0] }

    var gradient: LinearGradient {
        LinearGradient(colors: colors ?? [accent, second], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    /// Нежный фон экранов.
    var soft: LinearGradient {
        if let page {
            // Днём пастель ярче, в тёмной теме iPhone — лёгкий оттенок на тёмном фоне.
            let tinted = page.map { c in
                Color(uiColor: UIColor { UIColor(c).withAlphaComponent($0.userInterfaceStyle == .dark ? 0.12 : 0.45) })
            }
            return LinearGradient(colors: tinted, startPoint: .top, endPoint: .bottom)
        }
        return LinearGradient(colors: [accent.opacity(dark ? 0.22 : 0.13), second.opacity(dark ? 0.18 : 0.1)],
                       startPoint: .top, endPoint: .bottom)
    }
}

private func dynamic(light: UIColor, dark hex: UInt32) -> Color {
    let d = UIColor(red: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
    return Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? d : light })
}

extension Color {
    /// Карточки и поля: белые днём, сливовые в тёмной теме iPhone (макет «Тёмная тема iPhone»).
    static let cardFill = dynamic(light: .white, dark: 0x2A1A2B)
    /// Фон экрана сверху и снизу.
    static let pageTop = dynamic(light: .systemBackground, dark: 0x1E1220)
    static let pageBottom = dynamic(light: .systemBackground, dark: 0x140E22)

    /// Главный цвет выбранной темы (раньше везде был розовый).
    static var love: Color { Theme.current.accent }
}

extension ShapeStyle where Self == Color {
    static var love: Color { Theme.current.accent }
}

/// Фон виджетов: градиент темы, в тёмной теме iPhone чуть темнее (как в тёмном макете).
struct ThemeGradientBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Theme.current.gradient.overlay(Color.black.opacity(scheme == .dark ? 0.28 : 0))
    }
}

extension View {
    /// Мягкий фон темы вместо серого фона списков.
    func themed() -> some View {
        scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)  // смахни список вниз — клавиатура спрячется
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Готово") { Theme.hideKeyboard?() }.fontWeight(.semibold)
                }
            }
            .background(LivingBackdrop().ignoresSafeArea())
            .background(Theme.current.soft.ignoresSafeArea())
            .background(LinearGradient(colors: [.pageTop, .pageBottom], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
    }
}

/// Живой фон экранов: большие мягкие пятна цветов темы медленно плывут, редкие сердечки всплывают.
/// С «Уменьшением движения» всё стоит на месте. Радиальные градиенты вместо размытия — дёшево для батареи.
struct LivingBackdrop: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let theme = Theme.current
                let glow = scheme == .dark ? 0.28 : 0.20
                let blobs: [(Color, CGFloat, CGFloat, CGFloat)] = [
                    (theme.accent, 0.15, 0.12, 0.95), (theme.second, 0.9, 0.38, 0.8), (theme.accent, 0.35, 0.85, 1.05),
                ]
                for (i, blob) in blobs.enumerated() {
                    let r = max(size.width, size.height) * 0.42 * blob.3
                    let x = size.width * blob.1 + CGFloat(sin(t * 0.08 + Double(i) * 2.1)) * size.width * 0.12
                    let y = size.height * blob.2 + CGFloat(cos(t * 0.06 + Double(i) * 1.3)) * size.height * 0.07
                    context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                                 with: .radialGradient(Gradient(colors: [blob.0.opacity(glow), blob.0.opacity(0)]),
                                                       center: CGPoint(x: x, y: y), startRadius: 0, endRadius: r))
                }
                let w = Double(size.width), h = Double(size.height)
                guard w > 0, h > 0 else { return }
                for i in 0..<7 {
                    let seed = Double(i) * 1.73
                    let y = h + 30 - (t * (10 + Double(i % 3) * 4) + seed * 233).truncatingRemainder(dividingBy: h + 60)
                    let x = (seed * 113).truncatingRemainder(dividingBy: w) + sin(t * 0.5 + seed) * 14
                    context.opacity = 0.08 + Double(i % 3) * 0.04
                    context.draw(Text(Image(systemName: "heart.fill")).font(.system(size: 9 + Double(i % 4) * 5)).foregroundStyle(theme.accent),
                                 at: CGPoint(x: x, y: y))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
