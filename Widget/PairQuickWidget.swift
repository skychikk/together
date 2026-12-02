import AppIntents
import SwiftUI
import WidgetKit

enum QuickReaction: String, AppEnum, CaseIterable {
    case heart, kiss, hug, buzz

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Касание")
    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .heart: "Сердце", .kiss: "Поцелуй", .hug: "Объятие", .buzz: "Вибрация"
    ]

    var title: String {
        switch self {
        case .heart: return "Сердце"
        case .kiss: return "Поцелуй"
        case .hug: return "Объятие"
        case .buzz: return "Вибрация"
        }
    }

    var emoji: String {
        switch self {
        case .heart: return "💗"
        case .kiss: return "😘"
        case .hug: return "🫂"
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
        let defaults = Store.defaults
        guard let code = defaults.string(forKey: "pair"), let pair = UUID(uuidString: code),
              let device = defaults.string(forKey: "pairSpace.device") else {
            throw Cloud.Failure(errorDescription: "Открой «Мы» и подключи пару.")
        }
        let _: UUID = try await Cloud.call("pair_space_send", [
            "p_pair": pair.uuidString,
            "p_device": device,
            "p_id": UUID().uuidString,
            "p_kind": "signal_" + reaction.rawValue,
            "p_name": defaults.string(forKey: "pairSpace.profile.name") ?? "",
            "p_title": reaction.title,
            "p_body": reaction.emoji,
            "p_detail": "",
            "p_payload": nil,
            "p_visible_ms": Int64(Date.now.timeIntervalSince1970 * 1000)
        ])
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
                LinearGradient(colors: [.pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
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
        PairQuickWidget()
        PairWallpaperWidget()
    }
}
