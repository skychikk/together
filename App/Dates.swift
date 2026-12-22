import Foundation

/// Свидания: банк идей, «Хочу с тобой» (лайки вслепую, видны только совпадения) и «Наши свидания».
/// Лайки — pair_space `date_like` (одна запись на идею у каждого телефона, ключ идеи в detail),
/// прошедшие свидания — `date_done` (новая запись на каждое, фото во вложении).
enum Dates {
    struct Group: Identifiable {
        let id: String
        let title: String
        let ideas: [String]
        var adult: Bool { id == "adult" }
    }

    struct Idea: Identifiable, Hashable {
        let id: String  // «idea.home.3»
        let group: String
        let title: String
    }

    static let groups = [
        Group(id: "home", title: "🏠 Дома", ideas: [
            "Ужин при свечах, который готовим вместе 🕯️",
            "Кинотеатр из одеял и подушек 🎬",
            "Вечер настолок или карточных игр 🎲",
            "Готовим блюдо кухни страны, где мы не были 🍜",
            "Спа-вечер: маски, массаж, ванна 🛁",
            "Рисуем портреты друг друга 🎨",
            "Караоке только для нас двоих 🎤",
            "Пикник на полу в гостиной 🧺",
            "Смотрим наши старые фото и видео 📸",
            "Печём что-то сладкое без рецепта 🧁",
            "Танцы под наш плейлист 💃",
            "Вечер вопросов из «Игр» с чаем ☕",
            "Строим планы на год на большом листе 🗺️",
            "Собираем пазл на 1000 деталей 🧩",
            "Марафон любимых мультиков детства 📺",
        ]),
        Group(id: "out", title: "🌆 На улице", ideas: [
            "Встречаем рассвет вдвоём 🌅",
            "Прогулка по незнакомому району 🚶",
            "Пикник в парке 🧺",
            "Каток или роллердром ⛸️",
            "Едем на день в соседний город 🚆",
            "Смотрим звёзды за городом ✨",
            "Мастер-класс: гончарка, рисование или кулинария 🏺",
            "Квест-комната на двоих 🔐",
            "Катаемся на велосипедах или самокатах 🚲",
            "Ужин в ресторане, где ещё не были 🍽️",
            "Фотопрогулка: снимаем друг друга 📷",
            "Аттракционы или парк развлечений 🎡",
            "Концерт или стендап 🎶",
            "Прогулка на лодке или катамаране 🚣",
            "Музей или выставка, а потом кофе ☕",
        ]),
        Group(id: "cheap", title: "💸 Бюджетно", ideas: [
            "Ищем самый красивый закат в городе 🌇",
            "Устраиваем дегустацию: 5 видов шоколада 🍫",
            "Пишем друг другу письма и читаем вслух 💌",
            "Бесплатная выставка или ярмарка 🖼️",
            "Готовим из того, что есть в холодильнике 🥘",
            "Кормим уток в парке 🦆",
            "Делаем общий плейлист и гуляем под него 🎧",
            "Устраиваем фотосессию дома 📸",
            "Пикник на крыше или балконе 🌃",
            "Смотрим город с самой высокой точки 🏙️",
            "Учимся новому танцу по видео 🕺",
            "Обмениваемся книгами и читаем вместе 📚",
            "Капсула времени: письма себе через год ⏳",
            "Игра «да-день»: весь день отвечаем друг другу «да» 🙌",
            "Велопрогулка до самого дальнего парка 🌳",
        ]),
        Group(id: "adult", title: "🔥 18+", ideas: [
            "Ночь желаний: сначала я выполняю всё, что скажешь, потом ты 😈",
            "Стриптиз друг для друга под наш плейлист 💃",
            "Связываем руки шёлковым шарфом и дразним по очереди 🎀",
            "Секс в новом месте дома — только не в спальне 🔥",
            "Ночь в отеле: заходим по отдельности, как незнакомцы 🏨",
            "Выбираем первую игрушку для двоих и тестируем 🎁",
            "Массаж с маслом, который перерастает в большее 🕯️",
            "Ванна вдвоём при свечах 🛁",
            "Ролевая игра: незнакомцы в баре 🍸",
            "Завязанные глаза: угадываешь, чем и где я тебя касаюсь 🙈",
            "Читаем вслух эротический рассказ и повторяем за героями 📖",
            "Фотосессия в белье — только для нас двоих 📷",
            "Кубик поз: бросаем и делаем то, что выпало 🎲",
            "Целая ночь без телефонов, одежды и планов 🌙",
        ]),
    ]

    static let builtIn: [Idea] = groups.flatMap { g in
        g.ideas.enumerated().map { Idea(id: "idea.\(g.id).\($0.offset)", group: g.id, title: $0.element) }
    }

    /// Свои идеи обоих (`date_idea`), группа «own».
    static var custom: [Idea] {
        guard let pair, let rows = d.array(forKey: "date.\(pair).custom") as? [[String]] else { return [] }
        return rows.compactMap { $0.count == 2 ? Idea(id: $0[0], group: "own", title: $0[1]) : nil }
    }

    static var all: [Idea] { builtIn + custom }

    /// Идеи, которые можно показывать: 18+ — только когда оба подтвердили возраст в «Играх».
    static func available(_ group: String? = nil) -> [Idea] {
        all.filter { (group == nil || $0.group == group) && ($0.group != "adult" || Games.adultUnlocked) }
    }

    static func idea(_ key: String) -> Idea? { all.first { $0.id == key } }

    // MARK: - Синхронизация

    private static let d = Store.defaults
    private static var pair: String? { d.string(forKey: "pair") }

    static var mine: [String: String] { pair.flatMap { d.dictionary(forKey: "date.\($0).likes.mine") as? [String: String] } ?? [:] }
    static var partner: [String: String] { pair.flatMap { d.dictionary(forKey: "date.\($0).likes.partner") as? [String: String] } ?? [:] }

    /// Обоим понравилось.
    static var matches: [Idea] { all.filter { mine[$0.id] == "yes" && partner[$0.id] == "yes" && ($0.group != "adult" || Games.adultUnlocked) } }

    /// Следующая идея для «Хочу с тобой», которую я ещё не оценил(а).
    static var nextToRate: Idea? { available().first { mine[$0.id] == nil } }

    static func like(_ idea: Idea, _ yes: Bool) async throws {
        guard let pair else { throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».") }
        let value = yes ? "yes" : "no"
        try await PairSpace.send("date_like", title: value, detail: idea.id,
                                 id: PairSpace.slot("date.like." + idea.id, in: pair), pair: pair)
        var all = mine
        all[idea.id] = value
        d.set(all, forKey: "date.\(pair).likes.mine")
    }

    /// Начать оценивать заново: стирает только мои «пропустить» локально, лайки остаются.
    static func rateSkippedAgain() {
        guard let pair else { return }
        d.set(mine.filter { $0.value == "yes" }, forKey: "date.\(pair).likes.mine")
    }

    static func addIdea(_ text: String) async throws {
        guard let pair else { throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».") }
        try await PairSpace.send("date_idea", title: String(text.prefix(1000)), pair: pair)
    }

    // MARK: Приглашение

    /// Моё приглашение одно на телефон (новое заменяет старое). detail — время свидания (секунды).
    static func invite(at date: Date, place: String, note: String) async throws {
        guard let pair else { throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».") }
        try await PairSpace.send("date_invite", title: String(place.prefix(1000)), body: String(note.prefix(3000)),
                                 detail: String(Int(date.timeIntervalSince1970)), id: PairSpace.slot("date.invite", in: pair), pair: pair)
    }

    static func inviteDate(_ invite: PairSpace.Item) -> Date? {
        Double(invite.detail).map { Date(timeIntervalSince1970: $0) }
    }

    /// Ключ ответа: конкретная версия приглашения.
    static func answerKey(_ invite: PairSpace.Item) -> String { "\(invite.id.uuidString):\(invite.created_ms)" }

    static func answer(_ invite: PairSpace.Item, yes: Bool) async throws {
        guard let pair else { throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».") }
        try await PairSpace.send("date_answer", title: yes ? "yes" : "no", detail: answerKey(invite),
                                 id: PairSpace.slot("date.answer", in: pair), pair: pair)
        if yes, let date = inviteDate(invite) { try await Feelings.setMeeting(date) }
    }

    /// Ответ на приглашение: «yes», «no» или nil (ещё не ответили).
    static func reply(to invite: PairSpace.Item, in rows: [PairSpace.Item]) -> String? {
        rows.first { $0.kind == "date_answer" && $0.mine != invite.mine && $0.detail == answerKey(invite) }?.title
    }

    static func markDone(_ idea: Idea, photo: Data?) async throws {
        guard let pair else { throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».") }
        try await PairSpace.send("date_done", title: String(idea.title.prefix(1000)), detail: idea.id, data: photo, pair: pair)
    }

    /// Обновляет лайки и свои идеи, возвращает все записи свиданий (свежие сверху).
    static func refresh() async -> [PairSpace.Item]? {
        guard let pair, UUID(uuidString: pair) != nil,
              let rows = try? await PairSpace.list("date", pair: pair), d.string(forKey: "pair") == pair else { return nil }
        // Список на сервере ограничен 120 записями — старые лайки партнёра не стираем, а дополняем.
        var own = mine, other = partner
        for row in rows.reversed() where row.kind == "date_like" && !row.detail.isEmpty {
            if row.mine { own[row.detail] = row.title } else { other[row.detail] = row.title }
        }
        d.set(own, forKey: "date.\(pair).likes.mine")
        d.set(other, forKey: "date.\(pair).likes.partner")
        let ideas = rows.filter { $0.kind == "date_idea" }.sorted { $0.created_ms < $1.created_ms }
        d.set(ideas.map { ["own.\($0.id.uuidString)", $0.title] }, forKey: "date.\(pair).custom")
        return rows.sorted { $0.created_ms > $1.created_ms }
    }
}
