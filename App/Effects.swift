import SwiftUI

/// Анимации v33. Все уважают «Уменьшение движения»: там вместо полёта — простое появление или ничего.

/// Псевдослучайное число 0…1 по номеру — одинаковое при каждой перерисовке.
private func noise(_ n: Double) -> Double {
    let x = sin(n * 12.9898) * 43758.5453
    return x - x.rounded(.down)
}

// MARK: 1. Взрыв сердечек

struct HeartBurst: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var go = false
    @State private var parts: [(angle: Double, distance: Double, size: Double, spin: Double)] = (0..<14).map { i in
        (Double(i) / 14 * 2 * .pi + .random(in: -0.25...0.25), .random(in: 60...130), .random(in: 10...24), .random(in: -50...50))
    }

    var body: some View {
        ZStack {
            if !reduceMotion {
                ForEach(parts.indices, id: \.self) { i in
                    let p = parts[i]
                    Image(systemName: "heart.fill")
                        .font(.system(size: p.size))
                        .foregroundStyle(i % 4 == 0 ? AnyShapeStyle(Color.white) : AnyShapeStyle(Theme.current.gradient))
                        .shadow(color: .love.opacity(0.4), radius: 3)
                        .offset(x: go ? cos(p.angle) * p.distance : 0, y: go ? sin(p.angle) * p.distance - 60 : 0)
                        .rotationEffect(.degrees(go ? p.spin : 0))
                        .scaleEffect(go ? 0.35 : 1)
                        .opacity(go ? 0 : 1)
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { withAnimation(.easeOut(duration: 1.1)) { go = true } }
    }
}

// MARK: 2. Салют (конфетти)

struct Confetti: View {
    var count = 70
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now
    @State private var finished = false
    private let colors: [Color] = [.pink, .orange, .yellow, .green, .cyan, .purple, .red]

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: finished || reduceMotion)) { timeline in
            Canvas { context, size in
                let t = timeline.date.timeIntervalSince(start)
                guard t < 3.2, !reduceMotion else { return }
                for i in 0..<count {
                    let seed = Double(i) * 7.31
                    let vx = (noise(seed) - 0.5) * size.width * 1.1
                    let vy = -(220 + noise(seed + 1) * 320)
                    let x = size.width / 2 + vx * t
                    let y = size.height * 0.35 + vy * t + 420 * t * t
                    let spin = (noise(seed + 2) - 0.5) * 14
                    var c = context
                    c.opacity = t > 2.4 ? max(0, (3.2 - t) / 0.8) : 1
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(spin * t))
                    let w = 6 + noise(seed + 3) * 5
                    let h = (4 + noise(seed + 4) * 5) * abs(cos(t * spin))
                    c.fill(Path(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: max(h, 1)), cornerRadius: 1.5),
                           with: .color(colors[i % colors.count]))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            try? await Task.sleep(for: .seconds(3.3))
            finished = true
        }
    }
}

// MARK: 3. Счётчик-табло

struct CountUpNumber: View {
    let value: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0

    var body: some View {
        Text(verbatim: "\(shown)")
            .contentTransition(.numericText(value: Double(shown)))
            .accessibilityLabel(Text(verbatim: "\(value)"))
            .task(id: value) {
                guard !reduceMotion, value > 0 else { shown = value; return }
                let steps = 16
                for i in 1...steps {
                    let p = Double(i) / Double(steps)
                    let eased = 1 - pow(1 - p, 3)
                    withAnimation(.snappy(duration: 0.14)) { shown = Int((Double(value) * eased).rounded()) }
                    try? await Task.sleep(for: .milliseconds(60))
                }
                shown = value
            }
    }
}

// MARK: 4. Сердце между аватарками

struct HeartLink: View {
    let online: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var heart: some View {
        Image(systemName: "heart.fill").font(.title).foregroundStyle(Theme.current.gradient)
    }

    var body: some View {
        ZStack {
            if online && !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    let phase = t.truncatingRemainder(dividingBy: 1.2) / 1.2
                    ZStack {
                        // «Связь» между вами мерцает.
                        Capsule().fill(Theme.current.gradient)
                            .frame(width: 96, height: 3)
                            .opacity(0.25 + 0.35 * (0.5 + 0.5 * sin(t * 3)))
                        ForEach(0..<2, id: \.self) { k in
                            let p = (phase + Double(k) * 0.5).truncatingRemainder(dividingBy: 1)
                            Circle().stroke(Color.love.opacity(0.55 * (1 - p)), lineWidth: 2)
                                .frame(width: 30 + 46 * p, height: 30 + 46 * p)
                        }
                        heart.scaleEffect(Self.beat(phase))
                    }
                }
            } else {
                heart.symbolEffect(.pulse)
            }
        }
        .frame(width: 44, height: 44)
        .accessibilityLabel(online ? "Партнёр в сети" : "Сердце")
    }

    /// Двойной удар: тук-тук, пауза.
    static func beat(_ p: Double) -> Double {
        if p < 0.12 { return 1 + 0.25 * sin(p / 0.12 * .pi) }
        if p > 0.2 && p < 0.32 { return 1 + 0.15 * sin((p - 0.2) / 0.12 * .pi) }
        return 1
    }
}

// MARK: 7. Конверт «Открой, когда…»

struct EnvelopeReveal: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flap = false
    @State private var letter = false

    var body: some View {
        if reduceMotion || letter {
            Text(text)
                .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .opacity), removal: .opacity))
        } else {
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: 10).fill(Color.love.opacity(0.18)).frame(height: 90)
                RoundedRectangle(cornerRadius: 10).strokeBorder(Color.love.opacity(0.5), lineWidth: 1.5).frame(height: 90)
                FlapShape()
                    .fill(Color.love.opacity(0.45))
                    .frame(height: 50)
                    .rotation3DEffect(.degrees(flap ? 180 : 0), axis: (x: 1, y: 0, z: 0), anchor: .top, perspective: 0.6)
                Text("💌").font(.largeTitle).offset(y: 30)
            }
            .frame(maxWidth: 220)
            .frame(maxWidth: .infinity)
            .task {
                withAnimation(.easeInOut(duration: 0.5)) { flap = true }
                try? await Task.sleep(for: .milliseconds(550))
                withAnimation(.spring(duration: 0.5, bounce: 0.25)) { letter = true }
            }
        }
    }

    private struct FlapShape: Shape {
        func path(in rect: CGRect) -> Path {
            Path { p in
                p.move(to: CGPoint(x: rect.minX, y: rect.minY))
                p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
                p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
                p.closeSubpath()
            }
        }
    }
}

// MARK: 9. Переворот карточки

struct FlipIn: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .rotation3DEffect(.degrees(shown || reduceMotion ? 0 : -90), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
            .opacity(shown ? 1 : 0)
            .onAppear { withAnimation(.spring(duration: 0.6, bounce: 0.3)) { shown = true } }
    }
}

// MARK: «Комната 18+»: вход

/// На секунду темнеет и проступает «Только для вас двоих».
struct RoomEntrance: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = 0  // 0 — тьма, 1 — надпись, 2 — ушло

    var body: some View {
        ZStack {
            if phase < 2 {
                Color.black.ignoresSafeArea().transition(.opacity)
                VStack(spacing: 10) {
                    Image(systemName: "flame.fill").font(.system(size: 44))
                    Text("Только для вас двоих").font(.title2.bold())
                }
                .foregroundStyle(Color(red: 1, green: 0.3, blue: 0.4))
                .shadow(color: .red.opacity(0.8), radius: 18)
                .opacity(phase == 1 ? 1 : 0)
                .scaleEffect(phase == 1 ? 1 : 0.92)
            }
        }
        .allowsHitTesting(phase < 2)
        .accessibilityHidden(true)
        .task {
            if reduceMotion { phase = 2; return }
            withAnimation(.easeOut(duration: 0.5)) { phase = 1 }
            try? await Task.sleep(for: .milliseconds(1100))
            withAnimation(.easeInOut(duration: 0.5)) { phase = 2 }
        }
    }
}
