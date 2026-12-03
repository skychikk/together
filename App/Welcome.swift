import SwiftUI

/// Заставка при запуске: сердце появляется, дважды «бьётся», потом экран плавно исчезает.
struct SplashView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    @State private var beat = false

    var body: some View {
        ZStack {
            Theme.current.gradient.ignoresSafeArea()
            FloatingHearts(count: 10).opacity(0.6)
            VStack(spacing: 14) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(Color.love)
                    .frame(width: 124, height: 124)
                    .background(.white, in: RoundedRectangle(cornerRadius: 38, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 20, y: 10)
                    .scaleEffect(shown ? (beat ? 1.08 : 1) : 0.6)
                Text("Мы")
                    .font(.system(size: 44, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .offset(y: shown ? 0 : 16)
            }
            .opacity(shown ? 1 : 0)
        }
        .accessibilityHidden(true)
        .task {
            if reduceMotion { shown = true; return }
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) { shown = true }
            try? await Task.sleep(for: .milliseconds(500))
            for _ in 0..<2 {
                withAnimation(.easeOut(duration: 0.14)) { beat = true }
                try? await Task.sleep(for: .milliseconds(150))
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) { beat = false }
                try? await Task.sleep(for: .milliseconds(260))
            }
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
                .foregroundStyle(.white)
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
