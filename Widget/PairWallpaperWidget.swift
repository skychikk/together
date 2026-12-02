import SwiftUI
import UIKit
import WidgetKit

struct PairWallpaperEntry: TimelineEntry {
    let date: Date
    var image: UIImage?
    var hasSecret = false
}

struct PairWallpaperProvider: TimelineProvider {
    private struct RemoteItem: Decodable {
        let id: UUID
        let kind: String
        let attachment: Bool
        let mine: Bool
        let created_ms: Int64
    }

    func placeholder(in context: Context) -> PairWallpaperEntry { PairWallpaperEntry(date: .now) }

    func getSnapshot(in context: Context, completion: @escaping (PairWallpaperEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PairWallpaperEntry>) -> Void) {
        Task {
            var entry = PairWallpaperEntry(date: .now)
            let defaults = Store.defaults
            if let code = defaults.string(forKey: "pair"), let pair = UUID(uuidString: code),
                let device = defaults.string(forKey: "pairSpace.device") {
                let args: [String: Any?] = ["p_pair": pair.uuidString, "p_device": device]
                if let rows: [RemoteItem] = try? await Cloud.call("pair_space_list", args.merging(["p_category": "theme"]) { _, rhs in rhs }),
                   let row = rows.first(where: { $0.kind == "theme_wallpaper" && $0.attachment }),
                   let encoded: String = try? await Cloud.call("pair_space_file", args.merging(["p_id": row.id.uuidString]) { _, rhs in rhs }),
                   let bytes = Data(base64Encoded: encoded) {
                    entry.image = UIImage(data: bytes)
                }
                if let messages: [RemoteItem] = try? await Cloud.call("pair_space_list", args.merging(["p_category": "signal"]) { _, rhs in rhs }) {
                    entry.hasSecret = messages.contains {
                        $0.kind == "signal_secret" && !$0.mine &&
                            Date.now.timeIntervalSince1970 - Double($0.created_ms) / 1000 < 86400
                    }
                }
            }
            completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(15 * 60))))
        }
    }
}

struct PairWallpaperWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PairWallpaper", provider: PairWallpaperProvider()) { entry in
            VStack(alignment: .leading, spacing: 6) {
                Image(systemName: entry.hasSecret ? "envelope.badge.fill" : "heart.fill").font(.title2)
                    .contentTransition(.symbolEffect(.replace))
                Text(entry.hasSecret ? "Секретное послание" : "Наши обои")
                    .font(.caption.bold()).lineLimit(2)
                Link("Коснуться вместе", destination: URL(string: "together-couple://paired")!)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .foregroundStyle(.white)
            .widgetURL(URL(string: entry.hasSecret ? "together-couple://messages" : "together-couple://paired"))
            .containerBackground(for: .widget) {
                if let image = entry.image {
                    Image(uiImage: image).resizable().scaledToFill()
                        .overlay(LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom))
                } else {
                    LinearGradient(colors: [Theme.current.accent, Theme.current.second], startPoint: .topLeading, endPoint: .bottomTrailing)
                }
            }
        }
        .configurationDisplayName("Общие обои")
        .description("Фото, которое можно менять вдвоём, и секретное послание.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
