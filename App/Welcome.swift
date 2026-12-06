import SwiftUI

/// Заставка при запуске: два сердца летят навстречу и сливаются в одно, потом экран плавно исчезает.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var meet = false     // два сердца летят навстречу
    @State private var merged = false   // слились в одно
    @State private var ring = false
    @State private var title = false

    var body: some View {
        ZStack {
            Theme.current.gradient.ignoresSafeArea()
            FloatingHearts(count: 10).opacity(0.6)
            VStack(spacing: 14) {
                ZStack {
                    // Волна от слияния.
                    Circle().stroke(.white.opacity(ring ? 0 : 0.8), lineWidth: 3)
                        .frame(width: 124, height: 124)
                        .scaleEffect(ring ? 2.2 : 0.6)
                    RoundedRectangle(cornerRadius: 38, style: .continuous).fill(.white)
                        .frame(width: 124, height: 124)
                        .shadow(color: .black.opacity(0.18), radius: 20, y: 10)
                        .scaleEffect(merged ? 1 : 0.4)
                        .opacity(merged ? 1 : 0)
                    if merged {
                        Image(systemName: "heart.fill").font(.system(size: 64)).foregroundStyle(Color.love)
                            .transition(.scale(scale: 0.5).combined(with: .opacity))
                    } else {
                        Image(systemName: "heart.fill").font(.system(size: 48)).foregroundStyle(.white)
                            .rotationEffect(.degrees(meet ? 0 : -25))
                            .offset(x: meet ? -6 : -130)
                        Image(systemName: "heart.fill").font(.system(size: 48)).foregroundStyle(.white.opacity(0.85))
                            .rotationEffect(.degrees(meet ? 0 : 25))
                            .offset(x: meet ? 6 : 130)
                    }
                }
                .frame(height: 140)
                Text("Мы")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .offset(y: title ? 0 : 16)
                    .opacity(title ? 1 : 0)
            }
        }
        .accessibilityHidden(true)
        .task {
            if reduceMotion { meet = true; merged = true; title = true; ring = true; return }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { meet = true }
            try? await Task.sleep(for: .milliseconds(560))
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.55)) { merged = true }
            withAnimation(.easeOut(duration: 0.7)) { ring = true }
            try? await Task.sleep(for: .milliseconds(200))
            withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) { title = true }
        }
    }
}

/// Стартовый экран без аккаунта: «Регистрация» или «Вход».
struct WelcomeView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var mode: Bool?  // true — регистрация, false — вход
    @State private var appeared = false

    var body: some View {
        ZStack {
            if let mode {
                TogetherAccountView(creating: mode) { withAnimation(flow) { self.mode = nil } }
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                choice.transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .animation(flow, value: mode)
    }

    private var flow: Animation { reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.85) }

    private var choice: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "heart.fill")
                .font(.system(size: 52))
                .foregroundStyle(Color.onLove)
                .frame(width: 104, height: 104)
                .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 32, style: .continuous))
                .shadow(color: Color.love.opacity(0.35), radius: 16, y: 8)
                .symbolEffect(.pulse)
                .accessibilityHidden(true)
            Text("Мы").font(.system(size: 40, weight: .heavy, design: .rounded))
            Text("Ваше маленькое место на двоих")
                .font(.headline).foregroundStyle(.secondary)
            Spacer()
            VStack(spacing: 12) {
                Button { mode = true } label: { Text("Регистрация ✨").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                Button { mode = false } label: { Text("У меня есть аккаунт — войти").wideButton() }
                    .buttonStyle(CuteButtonStyle())
            }
            .offset(y: appeared || reduceMotion ? 0 : 40)
            .opacity(appeared ? 1 : 0)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .themed()
        .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.8).delay(0.15)) { appeared = true } }
    }
}
