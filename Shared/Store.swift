import SwiftUI
import UIKit
import WidgetKit

struct Memory: Codable {
    var caption: String
    var hasPhoto: Bool
    /// nil/false — ещё не отправлено на сервер (старые записи тоже уйдут при первой синхронизации).
    var synced: Bool?
    /// Версия с сервера: по ней понимаем, что запись поменялась.
    var ver: Int64?
    /// Личные заметки: каждый пишет только свою (роль выбирается в окне «Пара»).
    var noteBoy: String?
    var noteGirl: String?
}

/// Все данные лежат в общей папке App Group, чтобы их видел и виджет.
/// Сервер — общая копия для двоих; телефон хранит свою копию, поэтому всё работает и без интернета.
final class Store: ObservableObject {
    static let group = "group.com.vlad.together"
    static let groupDir = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    static var dir: URL { groupDir ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    static var defaults: UserDefaults { UserDefaults(suiteName: group) ?? .standard }
    /// "boy", "girl" или "" — у каждого телефона своя.
    static var role: String { defaults.string(forKey: "role") ?? "" }

    @Published var startDate: Date? {
        didSet {
            Store.defaults.set(startDate, forKey: "start")
            WidgetCenter.shared.reloadAllTimelines()
            if !applyingRemote, let pair, let startDate {
                Task { _ = try? await Cloud.call("set_start", ["p_pair": pair, "p_date": Store.key(startDate)]) as String? }
            }
        }
    }
    /// Секретный код пары: у обоих телефонов одинаковый.
    @Published var pair: String? {
        didSet {
            Store.defaults.set(pair, forKey: "pair")
            // Новая пара: всё своё отправить туда заново, иначе синхронизация сочтёт эти дни удалёнными.
            if pair != oldValue {
                try? commit(memories.mapValues { var m = $0; m.synced = false; m.ver = nil; return m })
            }
        }
    }
    /// Ключ — "yyyy-MM-dd"
    @Published var memories: [String: Memory] = [:]
    @Published var syncing = false
    @Published var syncError: String?
    /// Когда второй последний раз нажал «Думаю о тебе» (за последние сутки).
    @Published var partnerThought: Date? = Thoughts.recent()
    /// Меняется после синхронизации настроений, записок и дат, чтобы экраны перерисовались.
    @Published var cloudVersion = 0
    private var applyingRemote = false

    init() {
        startDate = Store.defaults.object(forKey: "start") as? Date
        pair = Store.defaults.string(forKey: "pair")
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

    private func commit(_ next: [String: Memory]) throws {
        try JSONEncoder().encode(next).write(to: Store.memoriesURL, options: .atomic)
        memories = next
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func removeFiles(_ k: String) {
        try? FileManager.default.removeItem(at: url("photos", k))
        try? FileManager.default.removeItem(at: url("thumbs", k))
    }

    // MARK: изменения

    /// Сохраняет на телефон, потом пробует отправить. Возвращает текст, если отправить не вышло.
    @MainActor
    func save(_ date: Date, caption: String, note: String, image: UIImage?) async throws -> String? {
        let k = Store.key(date)
        if let image {
            guard let full = image.resized(1600).jpegData(compressionQuality: 0.8),
                  let thumb = image.resized(500).jpegData(compressionQuality: 0.8) else { throw CocoaError(.fileWriteUnknown) }
            try full.write(to: Store.url("photos", k), options: .atomic)
            try thumb.write(to: Store.url("thumbs", k), options: .atomic)
        }
        var next = memories
        let old = memories[k]
        let memory = Memory(caption: caption, hasPhoto: image != nil, synced: false, ver: old?.ver,
                            noteBoy: Store.role == "boy" ? note : old?.noteBoy,
                            noteGirl: Store.role == "girl" ? note : old?.noteGirl)
        next[k] = memory
        try commit(next)

        guard let pair else { return nil }
        do {
            next[k] = try await push(k, memory, pair)
            try commit(next)
            return nil
        } catch {
            return "Сохранено на телефоне. На сервер отправится при следующей синхронизации."
        }
    }

    /// Удаляет и на сервере, и на телефоне. Без интернета не удаляет, чтобы день не «воскрес» при синхронизации.
    @MainActor
    func remove(_ date: Date) async throws {
        let k = Store.key(date)
        if let pair, memories[k]?.synced == true {
            let _: Int = try await Cloud.call("delete_memory", ["p_pair": pair, "p_day": k])
        }
        var next = memories
        next[k] = nil
        try commit(next)
        Store.removeFiles(k)
    }

    private func push(_ k: String, _ m: Memory, _ pair: String) async throws -> Memory {
        let thumb = m.hasPhoto ? (try? Data(contentsOf: Store.url("thumbs", k)))?.base64EncodedString() : nil
        let photo = m.hasPhoto ? (try? Data(contentsOf: Store.url("photos", k)))?.base64EncodedString() : nil
        let ver: Int64 = try await Cloud.call("save_memory", [
            "p_pair": pair, "p_day": k, "p_caption": m.caption, "p_thumb": thumb, "p_photo": photo,
            // Отправляем только свою заметку; null не трогает заметку второго.
            "p_note_boy": Store.role == "boy" ? m.noteBoy ?? "" : nil,
            "p_note_girl": Store.role == "girl" ? m.noteGirl ?? "" : nil,
        ])
        var out = m
        out.synced = true
        out.ver = ver
        return out
    }

    // MARK: синхронизация

    @MainActor
    func sync() async {
        guard let pair, !syncing else { return }
        syncing = true
        defer { syncing = false }
        await Thoughts.refresh()
        await Moods.refresh()
        await DayNotes.refresh()
        await ImportantDates.refresh()
        partnerThought = Thoughts.recent()
        cloudVersion += 1
        WidgetCenter.shared.reloadAllTimelines()
        do {
            var next = memories

            // 1. Отправить то, что ещё не ушло.
            for (k, m) in next where m.synced != true {
                next[k] = try await push(k, m, pair)
                try commit(next)
            }

            // 2. Дата начала: у кого есть — та и общая.
            let remoteStart: String? = try await Cloud.call("get_start", ["p_pair": pair])
            if let remoteStart, let d = Store.fmt.date(from: remoteStart) {
                if startDate.map(Store.key) != remoteStart {
                    applyingRemote = true
                    startDate = d
                    applyingRemote = false
                }
            } else if let startDate {
                let _: String? = try await Cloud.call("set_start", ["p_pair": pair, "p_date": Store.key(startDate)])
            }

            // 3. Скачать изменения от второго телефона.
            let rows: [Cloud.Row] = try await Cloud.call("list_memories", ["p_pair": pair])
            let remoteKeys = Set(rows.map(\.day))
            for (k, m) in next where m.synced == true && !remoteKeys.contains(k) {
                next[k] = nil   // удалили на другом телефоне
                Store.removeFiles(k)
            }
            for r in rows where next[r.day]?.ver != r.ver {
                if r.has_photo {
                    for (kind, folder) in [("thumb", "thumbs"), ("photo", "photos")] {
                        let b64: String? = try await Cloud.call("get_photo", ["p_pair": pair, "p_day": r.day, "p_kind": kind])
                        if let b64, let data = Data(base64Encoded: b64) {
                            try data.write(to: Store.url(folder, r.day), options: .atomic)
                        }
                    }
                } else {
                    Store.removeFiles(r.day)
                }
                next[r.day] = Memory(caption: r.caption, hasPhoto: r.has_photo, synced: true, ver: r.ver,
                                     noteBoy: r.note_boy, noteGirl: r.note_girl)
            }
            try commit(next)
            syncError = nil
        } catch {
            syncError = error.localizedDescription
        }
    }

    // MARK: чтение для экранов и виджета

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
