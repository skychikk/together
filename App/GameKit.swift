import SwiftUI

/// Общий вид игр (v20): шапка с прогрессом, ровные кнопки, «Начать заново», новый круг.

/// Градиентная шапка игры: большая иконка, название, подсказка и полоска прогресса.
struct GameHeader: View {
    let title: String
    let subtitle: String
    let icon: String
    var done = 0
    var total = 0

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 26, weight: .bold))
                .frame(width: 56, height: 56)
                .background(.white.opacity(0.22), in: Circle())
            VStack(alignment: .leading, spacing: 6) {
                Text(verbatim: title).font(.headline)
                Text(verbatim: subtitle).font(.caption).opacity(0.9)
                if total > 0 {
                    ProgressView(value: Double(min(done, total)), total: Double(total))
                        .tint(.white)
                        .animation(.easeOut(duration: 0.4), value: done)
                    Text("Отвечено \(min(done, total)) из \(total)").font(.caption2.weight(.bold)).opacity(0.9)
                        .contentTransition(.numericText(value: Double(done)))
                        .animation(.snappy, value: done)
                }
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Color.onLove)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Image(systemName: "sparkles").font(.title3).foregroundStyle(.white.opacity(0.35)).padding(12)
                .accessibilityHidden(true)
        }
        .shadow(color: Color.love.opacity(0.3), radius: 12, y: 6)
    }
}

/// Заглушка вместо пустого места: иконка и пара слов.
struct EmptyState: View {
    let icon: String
    let text: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 38)).foregroundStyle(Color.love.opacity(0.7))
                .accessibilityHidden(true)
            Text(verbatim: text).font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
        .card()
    }
}

/// Замок для 18+ игр, пока оба не подтвердили возраст.
struct AdultGate: View {
    var body: some View {
        EmptyState(icon: "lock.heart.fill", text: "Эта игра откроется, когда вы оба подтвердите 18+ на вкладке «Игры».")
    }
}

/// Кнопка «Начать заново» с подтверждением. Сбрасывает раздел у обоих.
struct ResetButton: View {
    let section: String
    var label = "Начать заново"
    var done: () -> Void = {}
    @State private var asking = false
    @State private var error: String?

    var body: some View {
        // Сброс — редкое действие с подтверждением, поэтому тихая текстовая кнопка, а не плитка рядом с главными.
        Button { asking = true } label: {
            Label(label, systemImage: "arrow.counterclockwise").font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .confirmationDialog("Сбросить ответы в этом разделе у вас обоих?", isPresented: $asking, titleVisibility: .visible) {
            Button("Сбросить", role: .destructive) {
                Task {
                    do { try await Games.reset(section); done() } catch { self.error = Oops.text(error) }
                }
            }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Начнётся новый круг: вопросы в новом порядке, старые ответы спрячутся.")
        }
        .modifier(Sender(error: $error))
    }
}

/// «Назад» и «Дальше» одной ширины и высоты.
struct PagerButtons: View {
    let back: () -> Void
    let next: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: back) { Label("Назад", systemImage: "chevron.left").wideButton() }
                .buttonStyle(CuteButtonStyle())
            Button(action: next) { Label("Дальше", systemImage: "chevron.right").labelStyle(TrailingIcon()).wideButton() }
                .buttonStyle(CuteButtonStyle())
        }
    }
}

private struct TrailingIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) { configuration.title; configuration.icon }
    }
}

/// Игра с вопросами кругами. Карточка получает номер вопроса, свой ответ, ответ партнёра и `send` для ответа.
/// Ответ можно менять — просто ответить ещё раз. Когда оба ответили на всё, открывается итог и новый круг;
/// если вернуться в игру с пройденным кругом, новый начнётся сам.
struct RoundGame<Card: View>: View {
    let title: String
    let subtitle: String
    let icon: String
    let section: String  // начало ключа ответа
    let kind: String     // вид записи: play_<kind>
    let count: Int
    var adult = false
    var matchTitle = "Совпало у вас 💞"
    /// Что показать в списке совпадений для вопроса n (nil — не совпало).
    var match: ((_ n: Int, _ mine: String, _ partner: String) -> String?)?
    @ViewBuilder let card: (_ n: Int, _ mine: String?, _ partner: String?, _ send: @escaping (String) -> Void) -> Card

    @State private var pos = 0
    @State private var version = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: title, version: $version) {
            let _ = version
            if adult && !Games.adultUnlocked {
                AdultGate()
            } else {
                let progress = Games.progress(section, count: count)
                GameHeader(title: title, subtitle: subtitle, icon: icon, done: progress.mine, total: count)
                matches
                if progress.both == count {
                    VStack(spacing: 12) {
                        Text("🎉").font(.system(size: 48))
                        Text("Круг пройден! Вы оба ответили на всё.").font(.headline).multilineTextAlignment(.center)
                        Button { newRound() } label: { Label("Новый круг", systemImage: "sparkles").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                } else {
                    let order = Games.order(section, count: count)
                    let n = order[((pos % count) + count) % count]
                    let key = Games.key(section, n)
                    VStack(spacing: 14) {
                        Text("ВОПРОС \(((pos % count) + count) % count + 1) ИЗ \(count)")
                            .font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                        card(n, Games.mine[key], Games.partner[key]) { value in send(key, value) }
                        if Games.mine[key] != nil {
                            Text("Ответ можно изменить.").font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                    .id(key)
                    PagerButtons(back: { pos -= 1 }, next: { pos += 1 })
                }
                ResetButton(section: section) { pos = 0; version += 1 }
            }
        }
        .task {
            await Games.refresh()
            // Сам новый круг заводит один телефон: два сброса одновременно прятали бы свежие ответы. Второму — кнопка «Новый круг».
            if Store.role != "girl", Games.progress(section, count: count).both == count, !(adult && !Games.adultUnlocked) { newRound() }
        }
        .modifier(Sender(error: $error))
    }

    @ViewBuilder private var matches: some View {
        if let match {
            let found = (0..<count).compactMap { n -> String? in
                let key = Games.key(section, n)
                guard let m = Games.mine[key], let p = Games.partner[key] else { return nil }
                return match(n, m, p)
            }
            if !found.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text(verbatim: matchTitle).font(.headline)
                    ForEach(found, id: \.self) { line in
                        Label { Text(verbatim: line).font(.subheadline) } icon: {
                            Image(systemName: "heart.fill").foregroundStyle(Color.love)
                                .symbolEffect(.bounce, value: found.count)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
            }
        }
    }

    private func send(_ key: String, _ value: String) {
        Task {
            do {
                try await Games.answer(kind, key: key, value: value)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                version += 1
            } catch {
                Oops.retry = { send(key, value) }
                self.error = Oops.text(error)
            }
        }
    }

    private func newRound() {
        Task {
            do { try await Games.reset(section); pos = 0; version += 1 }
            catch { self.error = Oops.text(error) }
        }
    }
}

/// Ряд кнопок-вариантов одинаковой высоты.
struct ChoiceRow<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        HStack(spacing: 10) { content }.fixedSize(horizontal: false, vertical: true)
    }
}

/// Ответ партнёра под вопросом: ждём, спрятан до своего ответа или показан.
@ViewBuilder func partnerLine(mine: String?, partner: String?, match: Bool, shown: String) -> some View {
    if mine != nil {
        if partner != nil {
            verdict(match, yes: "Совпало 💞", no: shown)
        } else {
            Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
        }
    } else if partner != nil {
        Text("\(Thoughts.pronoun) уже ответил(а). Ответь, чтобы увидеть 🙈")
            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
    }
}
