import Foundation

/// Воспоминания (альбом) и общие планы. Всё в pair_space:
/// `memory_photo` — фото с подписью, дата воспоминания в detail (yyyy-MM-dd);
/// `plan_task` / `plan_wish` / `plan_goal` — пункты списков, галочку ставят оба (pair_space_update),
/// удалить может только автор.
enum Memories {
    struct PlanList: Identifiable {
        let id: String  // kind без «plan_»
        let title: String
        let empty: String
    }

    static let planLists = [
        PlanList(id: "task", title: "Сделать вместе", empty: "Например: «Сходить в новый ресторан»"),
        PlanList(id: "wish", title: "Мечты", empty: "Например: «Увидеть северное сияние»"),
        PlanList(id: "goal", title: "Цели", empty: "Например: «Накопить на поездку»"),
    ]

    private static var pair: String {
        get throws {
            guard let pair = Store.defaults.string(forKey: "pair") else {
                throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
            }
            return pair
        }
    }

    static let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// Дата воспоминания: из detail, иначе — когда добавили.
    static func day(_ item: PairSpace.Item) -> Date {
        dayFormat.date(from: item.detail) ?? item.date
    }

    static func addMemory(caption: String, day: Date, photo: Data) async throws {
        try await PairSpace.send("memory_photo", title: String(caption.prefix(1000)), detail: dayFormat.string(from: day),
                                 data: photo, pair: try pair)
    }

    /// Альбом: воспоминания и прошедшие свидания, свежие по дате сверху.
    static func album() async throws -> [PairSpace.Item] {
        let pair = try pair
        async let memories = PairSpace.list("memory", pair: pair)
        async let dates = PairSpace.list("date", pair: pair)
        let all = try await memories.filter { $0.kind == "memory_photo" } + dates.filter { $0.kind == "date_done" }
        return all.sorted { day($0) > day($1) }
    }

    static func plans() async throws -> [PairSpace.Item] {
        try await PairSpace.list("plan", pair: try pair).filter { ["plan_task", "plan_wish", "plan_goal"].contains($0.kind) }
    }

    static func addPlan(_ list: String, text: String) async throws {
        try await PairSpace.send("plan_" + list, title: String(text.prefix(1000)), pair: try pair)
    }

    static func toggle(_ item: PairSpace.Item) async throws {
        try await PairSpace.update(item, checked: !item.checked, pair: try pair)
    }

    /// Удаляет запись автора (pair_space_update с checked = nil).
    static func delete(_ item: PairSpace.Item) async throws {
        try await PairSpace.update(item, checked: nil, pair: try pair)
    }
}
