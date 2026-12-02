import SwiftUI
import UIKit
import WidgetKit

struct Memory: Codable {
    var caption: String
    var hasPhoto: Bool
}

/// Все данные лежат в общей папке App Group, чтобы их видел и виджет.
final class Store: ObservableObject {
    static let group = "group.com.vlad.together"
    static let groupDir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    static var dir: URL { groupDir ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }

    @Published var startDate: Date? {
        didSet { Store.defaults.set(startDate, forKey: "start"); WidgetCenter.shared.reloadAllTimelines() }
    }
    /// Ключ — "yyyy-MM-dd"
    @Published var memories: [String: Memory] = [:]

    init() {
        startDate = Store.defaults.object(forKey: "start") as? Date
        memories = Store.loadMemories()
    }

    // MARK: файлы

    static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
    static func key(_ d: Date) -> String { fmt.string(from: d) }

    static func url(_ folder: String, _ key: String) -> URL {
        let d = dir.appendingPathComponent(folder)
        try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
        return d.appendingPathComponent(key + ".jpg")
    }
    static var memoriesURL: URL { dir.appendingPathComponent("memories.json") }

    static func loadMemories() -> [String: Memory] {
        guard let data = try? Data(contentsOf: memoriesURL) else { return [:] }
        return (try? JSONDecoder().decode([String: Memory].self, from: data)) ?? [:]
    }

    func save(_ date: Date, caption: String, image: UIImage?) throws {
        let k = Store.key(date)
        if let image {
            guard let full = image.resized(1600).jpegData(compressionQuality: 0.85),
                  let thumb = image.resized(500).jpegData(compressionQuality: 0.8) else { throw CocoaError(.fileWriteUnknown) }
            try full.write(to: Store.url("photos", k), options: .atomic)
            try thumb.write(to: Store.url("thumbs", k), options: .atomic)
        }
        var next = memories
        next[k] = Memory(caption: caption, hasPhoto: image != nil)
        try JSONEncoder().encode(next).write(to: Store.memoriesURL, options: .atomic)
        memories = next
        WidgetCenter.shared.reloadAllTimelines()
    }

    func remove(_ date: Date) throws {
        let k = Store.key(date)
        var next = memories
        next[k] = nil
        try JSONEncoder().encode(next).write(to: Store.memoriesURL, options: .atomic)
        try? FileManager.default.removeItem(at: Store.url("photos", k))
        try? FileManager.default.removeItem(at: Store.url("thumbs", k))
        memories = next
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func thumb(for d: Date) -> UIImage? { UIImage(contentsOfFile: url("thumbs", key(d)).path) }
    static func photo(for d: Date) -> UIImage? { UIImage(contentsOfFile: url("photos", key(d)).path) }

    /// Фото для виджета: этот же день в прошлые годы, иначе — новое каждый день по кругу.
    static func widgetPhoto(now: Date) -> UIImage? {
        let folder = dir.appendingPathComponent("thumbs").path
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [])
            .filter { $0.hasSuffix(".jpg") }.sorted()
        guard !names.isEmpty else { return nil }
        let monthDay = String(key(now).suffix(6)) + ".jpg"   // "-MM-dd.jpg"
        let dayIndex = Calendar.current.ordinality(of: .day, in: .era, for: now) ?? 0
        let name = names.last { $0.hasSuffix(monthDay) } ?? names[dayIndex % names.count]
        return UIImage(contentsOfFile: folder + "/" + name)
    }
}

extension UIImage {
    func resized(_ maxSide: CGFloat) -> UIImage {
        let s = min(1, maxSide / max(size.width, size.height))
        let newSize = CGSize(width: size.width * s, height: size.height * s)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: newSize))
        }
    }
}
