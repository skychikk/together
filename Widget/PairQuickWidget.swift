import AppIntents
import SwiftUI
import WidgetKit

enum QuickReaction: String, AppEnum, CaseIterable {
    case heart, kiss, hug, miss, buzz

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Касание")
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .heart: "Сердце", .kiss: "Поцелуй", .hug: "Объятие", .miss: "Скучаю", .buzz: "Вибрация"
    ]

    var title: String {
        switch self {
        case .heart: return "Сердце"
        case .kiss: return "Поцелуй"
        case .hug: return "Объятие"
        case .miss: return "Скучаю"
        case .buzz: return "Вибрация"
        }
    }

    var emoji: String {
        switch self {
        case .heart: return "💗"
        case .kiss: return "😘"
        case .hug: return "🫂"
        case .miss: return "🥺"
        case .buzz: return "✨"
        }
    }
}

struct SendQuickReaction: AppIntent {
    static var title: LocalizedStringResource = "Отправить касание"
    static var openAppWhenRun = false

    @Parameter(title: "Касание")
    var reaction: QuickReaction

    init() {}
    init(_ reaction: QuickReaction) { self.reaction = reaction }

    func perform() async throws -> some IntentResult {
        // Та же система, что и кнопки в приложении: партнёр увидит касание на своём виджете.
        guard let kind = Thoughts.kinds.first(where: { $0.id == reaction.rawValue }) else { return .result() }
        try await Thoughts.send(kind)
        return .result()
    }
}

struct PairQuickWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PairQuickWidget", provider: Provider()) { _ in
            VStack(alignment: .leading, spacing: 10) {
                Text("Для тебя 💌").font(.headline)
                HStack(spacing: 8) {
                    ForEach(QuickReaction.allCases, id: \.self) { reaction in
                        Button(intent: SendQuickReaction(reaction)) {
                            Text(reaction.emoji).font(.title2).frame(maxWidth: .infinity, minHeight: 34)
                        }
                        .buttonStyle(.bordered)
                        .tint(.white)
                        .accessibilityLabel(reaction.title)
                    }
                }
                HStack(spacing: 14) {
                    route("letter", "envelope.fill", "Записка")
                    route("photo", "photo.fill", "Фото")
                    route("drawing", "scribble", "Рисунок")
                    route("voice", "waveform", "Голос")
                }
            }
            .foregroundStyle(.white)
            .containerBackground(for: .widget) {
                LinearGradient(colors: [Theme.current.accent, Theme.current.second], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .configurationDisplayName("Послания для двоих")
        .description("Отправьте касание или откройте нужное послание.")
        .supportedFamilies([.systemMedium])
    }

    private func route(_ action: String, _ symbol: String, _ title: String) -> some View {
        Link(destination: URL(string: "together-couple://" + action)!) {
            VStack(spacing: 3) {
                Image(systemName: symbol).font(.body)
                Text(title).font(.caption2).lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

@main
struct TogetherWidgets: WidgetBundle {
    var body: some Widget {
        TogetherWidget()
        MeetingWidget()
        PairQuickWidget()
        PairWallpaperWidget()
    }
}
