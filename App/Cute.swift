import SwiftUI

/// Кнопка-карточка: мягкий фон, тень в цвет темы, пружинит при нажатии.
struct CuteButtonStyle: ButtonStyle {
    var filled = false
    var compact = false  // узкие плитки в ряд: меньше боковой отступ, чтобы подписи помещались одинаково

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .padding(.vertical, 10).padding(.horizontal, compact ? 4 : 12)
            .foregroundStyle(filled ? Color.onLove : Color.primary)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(filled ? AnyShapeStyle(Theme.current.gradient) : .cardSurface)
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Highlight.border, lineWidth: 1))
                    .shadow(color: Color.love.opacity(pressed ? 0.12 : 0.25), radius: pressed ? 3 : 9, y: pressed ? 1 : 4)
            }
            .scaleEffect(pressed ? 0.96 : 1)
            .animation(.spring(duration: 0.25, bounce: 0.15), value: pressed)
            .modifier(RiseIn())  // кнопки и плитки выезжают каскадом во всех разделах
    }
}

extension View {
    /// Белая карточка с мягкой тенью.
    /// Объёмная карточка: светлый блик сверху, двойная мягкая тень, плавное появление.
    func card() -> some View {
        padding()
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.cardSurface)
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Highlight.border, lineWidth: 1))
                    .shadow(color: Color.love.opacity(0.10), radius: 2, y: 1)
                    .shadow(color: Color.love.opacity(0.16), radius: 14, y: 6)
            }
            .modifier(RiseIn())
    }
}

/// Тонкий блик по верхнему краю — карточки и кнопки выглядят объёмными.
enum Highlight {
    static let edge = LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0)], startPoint: .top, endPoint: .center)
    /// В «Комнате 18+» — красное свечение по краю тёмного стекла.
    static var border: AnyShapeStyle {
        Theme.roomMode ? AnyShapeStyle(LinearGradient(colors: [Color.love.opacity(0.7), Color.love.opacity(0.15)], startPoint: .top, endPoint: .bottom))
                       : AnyShapeStyle(edge)
    }
}

/// Плавное появление: проявляется и чуть поднимается, с небольшой случайной задержкой (лёгкая «волна» по экрану).
/// С «Уменьшением движения» — только проявление.
struct RiseIn: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 22)
            .scaleEffect(shown || reduceMotion ? 1 : 0.97)
            .background {
                // Каскад: чем ниже карточка на экране, тем позже она выезжает.
                GeometryReader { geo in
                    Color.clear.onAppear {
                        guard !shown else { return }
                        let y = geo.frame(in: .global).minY
                        let delay = reduceMotion ? 0 : min(max(Double(y) / 900, 0), 1) * 0.4
                        withAnimation(.spring(duration: 0.55, bounce: 0.22).delay(delay)) { shown = true }
                    }
                }
            }
    }
}

/// Сердечки, которые медленно всплывают на фоне.
struct FloatingHearts: View {
    var count = 14
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSinceReferenceDate
                let w = Double(size.width), h = Double(size.height)
                guard w > 0, h > 0 else { return }
                for i in 0..<count {
                    let seed = Double(i) * 1.37
                    let speed = 14 + Double(i % 5) * 5
                    let y = h + 30 - (t * speed + seed * 211).truncatingRemainder(dividingBy: h + 60)
                    let x = (seed * 97).truncatingRemainder(dividingBy: w) + sin(t * 0.6 + seed) * 16
                    context.opacity = 0.10 + Double(i % 3) * 0.05
                    let heart = Text(Image(systemName: "heart.fill"))
                        .font(.system(size: 10 + Double(i % 4) * 6))
                        .foregroundStyle(Color.love)
                    context.draw(heart, at: CGPoint(x: x, y: y))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Взрыв из эмодзи при отправке касания.
struct EmojiBurst: View {
    let emoji: String
    @State private var go = false

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8 * 2 * .pi
                Text(emoji).font(.title2)
                    .offset(x: go ? cos(angle) * 70 : 0, y: go ? sin(angle) * 70 - 40 : 0)
                    .scaleEffect(go ? 0.4 : 1.2)
                    .opacity(go ? 0 : 1)
            }
        }
        .allowsHitTesting(false)
        .onAppear { withAnimation(.easeOut(duration: 0.9)) { go = true } }
    }
}

/// Поле ввода по макету: белое, скруглённое, с розовой рамкой и подписью сверху.
struct CuteField<Field: View>: View {
    let title: String
    @ViewBuilder let field: Field

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.footnote.weight(.heavy)).foregroundStyle(.secondary).padding(.leading, 6)
            field
                .font(.body.weight(.semibold))
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .background(Color.cardFill, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.love.opacity(0.2), lineWidth: 2))
        }
    }
}

/// Полоска шагов знакомства: 1, 2, 3.
struct StepBar: View {
    let step: Int
    var total = 3

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...total, id: \.self) { i in
                Capsule().fill(i <= step ? Color.love : Color.love.opacity(0.18)).frame(height: 6)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Шаг \(step) из \(total)")
    }
}

extension View {
    /// Поле ввода внутри карточки: скруглённое, с рамкой в цвет темы (вместо системной рамки).
    func cuteInput() -> some View {
        padding(.horizontal, 12).padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(Color.pageTop.opacity(0.6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.love.opacity(0.25), lineWidth: 1.5))
    }

    /// Содержимое широкой кнопки во всю ширину.
    func wideButton() -> some View {
        font(.headline).frame(maxWidth: .infinity, minHeight: 34)
    }
}

/// Блок экрана: заголовок и содержимое на белой карточке (вместо строки списка).
struct CardSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.title3.bold())
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .buttonStyle(CuteButtonStyle())
        .card()
    }
}

/// Карточка «подключи свою половинку» вместо пустого экрана, пока пары нет.
struct PairInvite: View {
    @State private var showPair = false

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Circle().fill(Theme.current.gradient).frame(width: 54, height: 54)
                    .overlay(Image(systemName: "person.fill").font(.title2).foregroundStyle(Color.onLove))
                Image(systemName: "heart.fill").font(.title2).foregroundStyle(Color.love).symbolEffect(.pulse)
                Circle().fill(Color.cardFill).frame(width: 54, height: 54)
                    .overlay(Circle().strokeBorder(Color.love.opacity(0.45), style: StrokeStyle(lineWidth: 3, dash: [6, 5])))
                    .overlay(Text("?").font(.title2.weight(.heavy)).foregroundStyle(Color.love.opacity(0.55)))
            }
            .accessibilityHidden(true)
            Text("Подключи свою половинку").font(.title3.bold())
            Text("Здесь появятся нежности, настроение, послания и голосовые — для вас двоих.")
                .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            Button { showPair = true } label: { Text("Подключить пару 💞").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
        }
        .frame(maxWidth: .infinity)
        .card()
        .sheet(isPresented: $showPair) { PairView() }
    }
}
