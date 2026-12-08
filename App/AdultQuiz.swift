import SwiftUI

/// 18+ из v25 (выбор Влада): игры с вопросами.
/// «Это или то 18+» (`hottot.<n>`: 0/1), «Продолжи фразу» (`phrase.<n>`, текст), «Хочу чаще» (`more.<n>`, текст),
/// «Блиц» (`blitz.<n>`: yes/no/skip, круг — 20 из 60), «Ставки» (`bet.<n>`: «мой:угадал», как «Угадай ответ»),
/// «Расставь по местам» (`rank.<n>`: порядок «2,0,4,1,3» — от «больше всего» к «меньше всего»).
enum AdultQuiz {
    static let thisOrThat: [(String, String)] = [
        ("Утро", "Ночь"), ("Медленно", "Страстно"), ("Свет", "Темнота"), ("Душ", "Ванна"),
        ("Кровать", "Диван"), ("Шёпот", "Стоны"), ("Поцелуи в шею", "Поцелуи в губы"), ("Бельё", "Ничего"),
        ("Ты ведёшь", "Я веду"), ("Нежно", "Смело"), ("Дома", "В отеле"), ("Музыка", "Тишина"),
        ("Свечи", "Гирлянда"), ("Массаж", "Сразу к делу"), ("Долгая прелюдия", "Без прелюдии"), ("Раздеть", "Раздеться самому(ой)"),
        ("Повязка на глаза", "Смотреть в глаза"), ("Кусать", "Целовать"), ("Спонтанно", "По плану"), ("Один раз долго", "Много раз быстро"),
        ("Сверху", "Снизу"), ("Лицом к лицу", "Сзади"), ("Пошлые слова", "Молча"), ("Шоколад", "Клубника"),
        ("Чулки", "Голые ноги"), ("Рубашка партнёра", "Кружево"), ("Перед сном", "Вместо будильника"), ("Лёд", "Тёплое масло"),
        ("Засосы", "Без следов"), ("Зеркало", "Только мы"), ("Секстинг", "Голосовые"), ("Дразнить", "Сразу дать"),
        ("Природа", "Машина"), ("Медленный танец", "Стриптиз"), ("Обниматься после", "Сразу ещё раз"), ("Ролевая игра", "Просто мы"),
        ("Связать", "Быть связанным(ой)"), ("Шлепок", "Поглаживание"), ("Пена в ванне", "Струи душа"), ("Выходной в постели", "Ночь в городе"),
        ("Поцелуи в плечо", "Поцелуи в спину"),
        ("Ключицы", "Поясница"),
        ("Глаза открыты", "Глаза закрыты"),
        ("Простыни", "Плед на полу"),
        ("Тёплый душ", "Прохладная комната"),
        ("Шёлк", "Кожа к коже"),
        ("Укус за ухо", "Поцелуй в запястье"),
        ("Ласки сзади", "Ласки спереди"),
        ("Сидя", "Стоя"),
        ("Подушка под бёдра", "Край кровати"),
        ("Твой запах", "Твой голос"),
        ("Ночь у тебя", "Ночь у меня"),
        ("Прижать к стене", "Уложить на спину"),
        ("Финал вместе", "Сначала ты"),
        ("Лёгкое касание", "Крепкие объятия"),
        ("Пальцы во рту", "Поцелуй с языком"),
        ("Сзади у зеркала", "Лицом к окну"),
        ("Держать за руки", "Держать за бёдра"),
        ("Дыхание в шею", "Шёпот в ухо"),
        ("Секс после ссоры", "Секс после свидания"),
    ]

    static let phrases = [
        "Больше всего меня заводит, когда ты",
        "Я бы хотел(а) хоть раз",
        "Когда ты смотришь на меня так, я",
        "Моё самое чувствительное место — это",
        "Я никогда не говорил(а) тебе, что",
        "Идеальный вечер для меня начинается с",
        "Мне до сих пор снится, как мы",
        "Если бы у нас была целая ночь, я бы",
        "Твоё тело я люблю больше всего за",
        "Меня сводит с ума твой",
        "Я хочу, чтобы ты прошептал(а) мне",
        "Самое смелое, что я хочу попробовать, —",
        "Когда ты меня целуешь в шею, я",
        "Я хочу проснуться от того, что ты",
        "В постели мне не хватает",
        "Я хочу увидеть тебя в",
        "Однажды я хочу, чтобы мы занялись любовью в",
        "Ты не знаешь, но когда ты рядом, я",
        "Мне нравится, когда ты командуешь и",
        "Мне нравится, когда я веду и",
        "Самый горячий момент с тобой был, когда",
        "Я фантазирую о тебе, когда",
        "Если бы ты завязал(а) мне глаза, я бы хотел(а)",
        "Лучший комплимент моему телу —",
        "Я хочу, чтобы этой ночью ты",
        "Меня мгновенно возбуждает твой голос, когда",
        "Я бы купил(а) тебе бельё цвета",
        "Если бы я мог(ла) остановить время в постели, это было бы, когда",
        "После близости я больше всего люблю",
        "Тебе стоит знать, что я давно хочу",
        "Когда ты снимаешь с меня одежду, я думаю",
        "Больше всего я люблю твои руки, когда они",
        "Если бы ты разбудил(а) меня ночью поцелуем, я бы",
        "Мне хочется, чтобы ты целовал(а) меня ниже, пока",
        "Самое чувствительное место у меня, о котором ты не знаешь, —",
        "Мой любимый звук от тебя — это",
        "Я бы разрешил(а) тебе сделать со мной что угодно, если",
        "Утром, когда ты ещё спишь, мне хочется",
        "Я хочу, чтобы в следующий раз ты не останавливался(лась), пока",
        "Мне нравится смотреть на тебя, когда ты",
        "В душе с тобой я хочу",
        "Когда ты обнимаешь меня сзади, мне хочется",
        "Твоя кожа на вкус как",
        "Я хочу, чтобы ты держал(а) меня за",
        "Когда ты стонешь, мне хочется",
    ]

    static let more = [
        "Что мне делать чаще?",
        "Что тебе особенно понравилось на этой неделе?",
        "Какое прикосновение тебе хочется получать чаще?",
        "Чего тебе хочется больше: нежности или страсти?",
        "Что я делаю, от чего тебе особенно хорошо?",
        "Какой поцелуй тебе нравится больше всего?",
        "Когда тебе больше всего хочется близости — в какое время?",
        "Что помогает тебе расслабиться рядом со мной?",
        "Что я могу делать днём, чтобы ты ждал(а) вечера?",
        "Есть ли что-то, чего тебе хочется реже?",
        "Какие слова тебе приятно слышать в постели?",
        "Что тебе хочется попробовать в ближайший месяц?",
        "Как тебе больше нравится начинать: с разговоров или сразу с поцелуев?",
        "Где на теле тебе приятнее всего мои руки?",
        "Сколько времени тебе нравится на прелюдию?",
        "Что тебе приятно после близости?",
        "Когда ты чувствуешь, что я тебя очень хочу?",
        "Какой момент нашей близости тебе хочется повторить?",
        "Что тебе нравится видеть на мне?",
        "Как часто тебе хотелось бы близости?",
        "Что тебя смущает, но хочется обсудить?",
        "Чем я могу удивить тебя на этой неделе?",
        "Что тебе важно, чтобы чувствовать себя желанным(ой)?",
        "Какую фантазию ты хочешь, чтобы мы обсудили?",
        "За что ты хочешь сказать мне спасибо в нашей близости?",
        "Что тебе хочется, чтобы я делал(а) медленнее?",
        "Каких ласк тебе не хватает в последнее время?",
        "Хочешь, чтобы мы чаще были близки не в спальне?",
        "Где тебе хочется больше поцелуев?",
        "Что тебе хочется чаще слышать от меня во время близости?",
        "Хочешь, чтобы я чаще трогал(а) тебя просто так, днём?",
        "Какую позу тебе хочется повторять чаще?",
        "Чего тебе хочется больше: долгих ночей или коротких страстных минут?",
        "Хочешь, чтобы я чаще присылал(а) откровенные сообщения?",
        "Хочешь больше игр или больше нежности?",
        "Что тебе хочется, чтобы я делал(а) губами чаще?",
        "Хочешь чаще засыпать голыми в обнимку?",
        "Хочешь, чтобы я чаще говорил(а), как сильно тебя хочу?",
        "Какой из наших экспериментов хочется повторить чаще?",
        "Хочешь чаще смотреть друг другу в глаза во время близости?",
    ]

    static let blitz = [
        "Хочешь меня прямо сейчас?", "Любишь целоваться дольше минуты?", "Пробовал(а) бы игрушку?", "Секс утром лучше, чем вечером?",
        "Нравится, когда я кусаюсь?", "Хотел(а) бы видео только для нас?", "Любишь, когда я веду?", "Стесняешься при свете?",
        "Хочешь в душ вместе?", "Повязка на глаза — да?", "Секс в машине — да?", "Любишь грязные словечки?",
        "Хочешь массаж сегодня?", "Нравится моё бельё?", "Готов(а) к ролевой игре?", "Любишь засосы?",
        "Хочешь сегодня без одежды весь вечер?", "Думал(а) обо мне сегодня в этом смысле?", "Любишь медленно?", "Любишь страстно?",
        "Пробовал(а) бы связывание?", "Нравятся шлепки?", "Хочешь стриптиз от меня?", "Станцевал(а) бы для меня?",
        "Нравится, когда я шепчу на ухо?", "Хочешь секс на природе?", "Хочешь ночь в отеле?", "Любишь смотреть мне в глаза?",
        "Хочешь меня разбудить поцелуями?", "Любишь обниматься после?", "Нравится лёд на коже?", "Хочешь попробовать новую позу?",
        "Любишь, когда я командую?", "Хочешь командовать мной?", "Нравится секстинг?", "Пришлёшь фото сегодня?",
        "Хочешь, чтобы я дразнил(а) весь вечер?", "Любишь при свечах?", "Хочешь целую ночь без сна?", "Нравится в зеркале?",
        "Хочешь секс прямо на кухне?", "Любишь, когда я раздеваю тебя?", "Хочешь раздеть меня зубами?", "Любишь шею целовать?",
        "Хочешь ванну с пеной вдвоём?", "Нравятся мои стоны?", "Хочешь тише или громче?", "Хочешь попробовать воск?",
        "Любишь быстро и неожиданно?", "Хочешь утром до работы?", "Нравится, когда я сверху?", "Нравится, когда ты сверху?",
        "Хочешь секс без рук?", "Готов(а) рассказать фантазию?", "Хочешь сегодня?", "Любишь, когда я в твоей рубашке?",
        "Нравится на диване?", "Хочешь меня завтра утром?", "Любишь тантрический темп?", "Сделаешь мне массаж ног?",
        "Хочешь, чтобы я поцеловал(а) тебя ниже пояса прямо сейчас?",
        "Любишь, когда я обнимаю тебя сзади ночью?",
        "Хочешь секс на подоконнике?",
        "Нравится, когда я целую тебе пальцы?",
        "Хочешь меня в своей постели этой ночью?",
        "Любишь, когда я глажу тебя по волосам?",
        "Хочешь, чтобы я был(а) сверху всю ночь?",
        "Нравится, когда я сижу у тебя на коленях?",
        "Хочешь меня у стены?",
        "Любишь, когда я кусаю тебя за плечо?",
        "Хочешь, чтобы я накормил(а) тебя ягодами с губ?",
        "Нравится, когда я дышу тебе в шею?",
        "Хочешь заснуть, не разжимая объятий?",
        "Нравится, когда я целую тебя за ухом?",
        "Хочешь секс в кресле?",
        "Любишь, когда я прижимаю твои руки?",
        "Хочешь, чтобы я шептал(а), как ты меня заводишь?",
        "Нравится, когда я смотрю на тебя в этот момент?",
        "Хочешь массаж маслом, который не закончится массажем?",
        "Любишь, когда я весь(вся) в масле?",
        "Нравится, когда я царапаю тебе спину?",
        "Нравится секс в полумраке?",
        "Хочешь два раза за вечер?",
        "Любишь, когда я тороплюсь от желания?",
        "Хочешь, чтобы я ласкал(а) тебя, пока ты в душе?",
        "Нравится, когда я сжимаю тебя сильнее?",
        "Хочешь стоя?",
        "Любишь, когда я замираю в самый горячий момент?",
        "Хочешь, чтобы я выбрал(а) позу за тебя?",
        "Нравится, когда я целую тебе живот?",
    ]

    static let bets: [Games.Guess] = [
        .init(question: "Что я выберу на вечер?", options: ["Массаж", "Ванна вдвоём", "Фильм и обнимашки", "Сразу в постель"]),
        .init(question: "Где я хочу больше всего?", options: ["Кровать", "Душ", "Диван", "Отель"]),
        .init(question: "Что мне надеть сегодня?", options: ["Кружево", "Твою рубашку", "Ничего", "Пижаму"]),
        .init(question: "Сколько я выдержу без поцелуя?", options: ["1 минуту", "5 минут", "Полчаса", "Весь вечер"]),
        .init(question: "Какой темп я люблю?", options: ["Очень медленно", "Медленно", "Страстно", "По-разному"]),
        .init(question: "Что меня заводит больше всего?", options: ["Взгляд", "Шёпот", "Прикосновения", "Поцелуи в шею"]),
        .init(question: "Моё любимое время для близости?", options: ["Утро", "День", "Вечер", "Ночь"]),
        .init(question: "Что я выберу из игрушек?", options: ["Повязка", "Наручники", "Масло", "Лёд"]),
        .init(question: "Как я хочу, чтобы ты меня разбудил(а)?", options: ["Поцелуями", "Кофе", "Объятиями", "Чем-то смелее"]),
        .init(question: "Что я люблю после близости?", options: ["Обниматься", "Болтать", "Поесть", "Ещё раз"]),
        .init(question: "Какая ролевая игра мне ближе?", options: ["Незнакомцы", "Начальник и сотрудник", "Массажист", "Никакая"]),
        .init(question: "Сколько длится моя идеальная прелюдия?", options: ["5 минут", "15 минут", "Полчаса", "Час и больше"]),
        .init(question: "Куда меня приятнее всего целовать?", options: ["Шея", "Губы", "Ушко", "Живот"]),
        .init(question: "Что я скажу на «давай прямо сейчас»?", options: ["Да!", "Через 5 минут", "Только вечером", "Сначала поймай"]),
        .init(question: "Какой подарок 18+ меня обрадует?", options: ["Бельё", "Игрушка", "Ночь в отеле", "Массаж"]),
        .init(question: "Где я хочу попробовать в этом году?", options: ["На природе", "В машине", "В отеле", "На балконе"]),
        .init(question: "Как я люблю раздеваться?", options: ["Сам(а) и быстро", "Медленно для тебя", "Чтобы ты раздевал(а)", "Под музыку"]),
        .init(question: "Что для меня лучший комплимент?", options: ["Ты красивый(ая)", "Я тебя хочу", "Ты лучший(ая)", "Без слов — взглядом"]),
        .init(question: "Какой у меня любимый звук в постели?", options: ["Твой шёпот", "Твои стоны", "Музыка", "Тишина"]),
        .init(question: "Сколько раз за ночь — мой идеал?", options: ["1, но долго", "2", "3", "Сколько получится"]),
        .init(question: "Что я выберу: свет или темноту?", options: ["Яркий свет", "Полумрак", "Свечи", "Полная темнота"]),
        .init(question: "Как я хочу начать вечер?", options: ["Ужин", "Душ", "Танец", "Поцелуи у двери"]),
        .init(question: "Что я чаще всего вспоминаю о нашей близости?", options: ["Первую ночь", "Отпуск", "Утро", "Неожиданный раз"]),
        .init(question: "Что мне больше нравится делать тебе?", options: ["Целовать", "Массаж", "Раздевать", "Дразнить"]),
        .init(question: "Какой мой любимый цвет белья на тебе?", options: ["Чёрный", "Красный", "Белый", "Без белья"]),
        .init(question: "Как я отреагирую на стриптиз от тебя?", options: ["Засмеюсь", "Засмущаюсь", "Наброшусь", "Попрошу ещё"]),
        .init(question: "Где я люблю твои руки?", options: ["На талии", "На шее", "В волосах", "Ниже"]),
        .init(question: "Чего мне хочется прямо сейчас?", options: ["Обнять", "Поцеловать", "Тебя", "Спать"]),
        .init(question: "Что я выберу для ночи в отеле?", options: ["Джакузи", "Вид на город", "Огромная кровать", "Завтрак в номер"]),
        .init(question: "Какое сообщение меня заведёт днём?", options: ["Фото", "Голосовое", "Одно слово", "План на вечер"]),
        .init(question: "Какую музыку я выберу для нашей ночи?", options: ["Медленную", "Ритмичную", "Без музыки", "Нашу песню"]),
        .init(question: "Где я поцелую тебя первым делом?", options: ["Шея", "Губы", "Плечо", "Живот"]),
        .init(question: "Что я попрошу, если ты скажешь «загадай что угодно»?", options: ["Массаж", "Стриптиз", "Ночь без сна", "Ласки губами"]),
        .init(question: "Сколько я продержусь, если ты будешь меня дразнить?", options: ["2 минуты", "10 минут", "Полчаса", "Сколько скажешь"]),
        .init(question: "Что я сделаю, если ты поцелуешь меня при всех?", options: ["Покраснею", "Отвечу тем же", "Шепну пошлость", "Утащу домой"]),
        .init(question: "Что я сделаю, если ты укусишь меня за ухо?", options: ["Засмеюсь", "Застону", "Укушу в ответ", "Утащу в постель"]),
        .init(question: "Сколько поцелуев мне нужно, чтобы завестись?", options: ["Один", "Пять", "Двадцать", "Хватит взгляда"]),
        .init(question: "Сколько свечей я зажгу для нашей ночи?", options: ["Ни одной", "Одну", "Пять", "Все, что есть"]),
        .init(question: "Куда я положу твою руку под одеялом?", options: ["На грудь", "На бедро", "На живот", "Ниже"]),
        .init(question: "Как я люблю, чтобы ты меня трогал(а)?", options: ["Нежно", "Крепко", "Ногтями", "Едва касаясь"]),
        .init(question: "Чем я удивлю тебя ночью на годовщину?", options: ["Бельём", "Отелем", "Игрушкой", "Танцем"]),
        .init(question: "Какое слово меня заводит сильнее всего?", options: ["Хочу", "Сейчас", "Обожаю", "Ещё"]),
        .init(question: "Где я хочу проснуться с тобой?", options: ["Дома", "В отеле", "На даче", "В палатке"]),
        .init(question: "Что я делаю сразу после оргазма?", options: ["Обнимаю", "Смеюсь", "Целую", "Засыпаю"]),
        .init(question: "Что я делаю, когда очень хочу, но нельзя?", options: ["Пишу намёки", "Смотрю молча", "Трогаю незаметно", "Терплю до дома"]),
    ]

    static let rankSets: [(String, [String])] = [
        ("Что важнее всего в прелюдии?", ["Поцелуи", "Массаж", "Шёпот", "Раздевание", "Взгляд"]),
        ("Где лучше всего?", ["Кровать", "Душ", "Диван", "Отель", "Природа"]),
        ("Что надеть на вечер?", ["Кружево", "Рубашка партнёра", "Ничего", "Чулки", "Пижама"]),
        ("Какое время самое горячее?", ["Утро", "Обед", "Вечер", "Ночь", "Когда захочется"]),
        ("Что добавить в нашу ночь?", ["Свечи", "Музыка", "Масло", "Повязка", "Лёд"]),
        ("Куда приятнее поцелуи?", ["Шея", "Губы", "Ушко", "Живот", "Ключицы"]),
        ("Что попробовать первым?", ["Ролевая игра", "Связывание", "Игрушка", "Новая поза", "Новое место"]),
        ("Что заводит сильнее?", ["Голос", "Запах", "Взгляд", "Прикосновение", "Слова"]),
        ("Что после близости?", ["Обнимашки", "Разговоры", "Душ", "Еда", "Сон"]),
        ("Идеальный подарок 18+", ["Бельё", "Ночь в отеле", "Игрушка", "Массажное масло", "Фотосессия"]),
        ("Какой темп нравится?", ["Очень медленно", "Медленно", "Меняется", "Быстро", "Очень страстно"]),
        ("Как начать вечер?", ["Ужин", "Ванна", "Танец", "Фильм", "Поцелуи у двери"]),
    ]

    /// Похожесть двух порядков в процентах: 100 — одинаково, 0 — наоборот.
    static func similarity(_ a: [Int], _ b: [Int]) -> Int {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        let posB = Dictionary(uniqueKeysWithValues: b.enumerated().map { ($1, $0) })
        let diff = a.enumerated().reduce(0) { $0 + abs($1.offset - (posB[$1.element] ?? 0)) }
        let worst = (0..<a.count).reduce(0) { $0 + abs($1 - (a.count - 1 - $1)) }
        return worst == 0 ? 100 : Int((1 - Double(diff) / Double(worst)) * 100)
    }

    static func parseRank(_ value: String?) -> [Int]? {
        let items = (value ?? "").split(separator: ",").compactMap { Int($0) }
        return items.count == 5 && Set(items) == Set(0..<5) ? items : nil
    }

    /// Вопросы текущего круга «Блица»: 20 из 60, одинаковые у обоих.
    static var blitzRound: [Int] { Array(Games.order("blitz", count: blitz.count).prefix(20)) }

    static func check() {
        assert(similarity([0, 1, 2, 3, 4], [0, 1, 2, 3, 4]) == 100 && similarity([0, 1, 2, 3, 4], [4, 3, 2, 1, 0]) == 0)
        assert(parseRank("2,0,4,1,3") == [2, 0, 4, 1, 3] && parseRank("1,1,2,3,4") == nil)
        assert(bets.allSatisfy { $0.options.count == 4 } && rankSets.allSatisfy { $0.1.count == 5 })
        assert(Set(blitz).count == blitz.count && blitzRound.count == 20)
    }
}

extension GameStatus {
    /// «Блиц»: считаем только вопросы текущего круга.
    static var blitz: GameStatus { .keys(AdultQuiz.blitzRound.map { Games.key("blitz", $0) }) }
}

// MARK: - Это или то 18+

struct HotThisGame: View {
    var body: some View {
        RoundGame(title: "Это или то 18+", subtitle: "Быстрый выбор из двух", icon: "arrow.left.arrow.right.circle.fill",
                  section: "hottot", kind: "hottot", count: AdultQuiz.thisOrThat.count, adult: true, matchTitle: "Вы выбрали одно и то же 🔥",
                  match: { n, m, p in m == p ? (m == "0" ? AdultQuiz.thisOrThat[n].0 : AdultQuiz.thisOrThat[n].1) : nil }) { n, mine, partner, send in
            let pair = AdultQuiz.thisOrThat[n]
            ChoiceRow {
                choice(pair.0, picked: mine == "0") { send("0") }
                Text("или").font(.subheadline.weight(.bold)).foregroundStyle(.secondary)
                choice(pair.1, picked: mine == "1") { send("1") }
            }
            partnerLine(mine: mine, partner: partner, match: mine == partner,
                        shown: "\(Thoughts.pronoun) выбрал(а) «\(partner == "0" ? pair.0 : pair.1)»")
            Text(verbatim: score).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
        }
    }

    private var score: String {
        let keys = AdultQuiz.thisOrThat.indices.map { Games.key("hottot", $0) }
        let both = keys.filter { Games.mine[$0] != nil && Games.partner[$0] != nil }
        let same = both.filter { Games.mine[$0] == Games.partner[$0] }.count
        guard !both.isEmpty else { return "Совпадения появятся, когда ответите оба" }
        return "Совпало \(same) из \(both.count) — \(same * 100 / both.count)%"
    }
}

// MARK: - Продолжи фразу / Хочу чаще

struct PhraseGame: View {
    var body: some View {
        RoundGame(title: "Продолжи фразу", subtitle: "Допиши сам(а). Ответ партнёра — после твоего", icon: "text.cursor",
                  section: "phrase", kind: "phrase", count: AdultQuiz.phrases.count, adult: true) { n, mine, partner, send in
            TextAnswerCard(question: AdultQuiz.phrases[n] + "…", mine: mine, partner: partner, send: send)
        }
    }
}

struct MoreOftenGame: View {
    var body: some View {
        RoundGame(title: "Хочу чаще", subtitle: "Мягкие вопросы о вашей близости", icon: "heart.text.square.fill",
                  section: "more", kind: "more", count: AdultQuiz.more.count, adult: true) { n, mine, partner, send in
            TextAnswerCard(question: AdultQuiz.more[n], mine: mine, partner: partner, send: send)
        }
    }
}

// MARK: - Ставки

struct BetGame: View {
    var body: some View {
        RoundGame(title: "Ставки", subtitle: "Не угадал(а) — выполняешь действие", icon: "suit.diamond.fill",
                  section: "bet", kind: "bet", count: AdultQuiz.bets.count, adult: true) { n, mine, partner, send in
            let me = GuessCard.parse(mine), other = GuessCard.parse(partner)
            GuessCard(g: AdultQuiz.bets[n], mine: me, partner: other, send: send)
            if let me, let other {
                if me.guess != other.own {
                    dare("Ставка проиграна. Твоё действие:", Games.hotDares[n % Games.hotDares.count])
                }
                if other.guess != me.own {
                    dare("\(Thoughts.pronoun) проиграл(а) ставку и должен(на):", Games.hotDares[(n + 17) % Games.hotDares.count])
                }
            }
        }
    }

    private func dare(_ title: String, _ text: String) -> some View {
        VStack(spacing: 6) {
            Text(verbatim: title).font(.caption.weight(.heavy)).opacity(0.85)
            Text(verbatim: text).font(.headline).multilineTextAlignment(.center)
        }
        .foregroundStyle(.white)
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .modifier(RiseIn())
    }
}

// MARK: - Расставь по местам

struct RankGame: View {
    var body: some View {
        RoundGame(title: "Расставь по местам", subtitle: "От «больше всего» к «меньше всего»", icon: "list.number",
                  section: "rank", kind: "rank", count: AdultQuiz.rankSets.count, adult: true, matchTitle: "Почти одинаково (80%+) 💞",
                  match: { n, m, p in
                      guard let a = AdultQuiz.parseRank(m), let b = AdultQuiz.parseRank(p) else { return nil }
                      let s = AdultQuiz.similarity(a, b)
                      return s >= 80 ? "\(AdultQuiz.rankSets[n].0) — \(s)%" : nil
                  }) { n, mine, partner, send in
            RankCard(set: AdultQuiz.rankSets[n], mine: AdultQuiz.parseRank(mine), partner: AdultQuiz.parseRank(partner), send: send)
        }
    }
}

private struct RankCard: View {
    let set: (String, [String])
    let mine: [Int]?
    let partner: [Int]?
    let send: (String) -> Void
    @State private var picked: [Int] = []
    @State private var editing = false

    var body: some View {
        VStack(spacing: 12) {
            Text(set.0).font(.title3.bold()).multilineTextAlignment(.center)
            if let mine, !editing {
                column("Ты", mine)
                if let partner {
                    column(Thoughts.pronoun, partner)
                    verdict(true, yes: "Похоже на \(AdultQuiz.similarity(mine, partner))%", no: "")
                } else {
                    Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
                }
                Button("Расставить заново") { picked = []; editing = true }
                    .font(.footnote.weight(.semibold)).frame(minHeight: 44)
            } else {
                Text("Нажимай по порядку: сначала то, что нравится больше всего")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                ForEach(set.1.indices, id: \.self) { i in
                    let place = picked.firstIndex(of: i)
                    Button { tap(i) } label: {
                        HStack(spacing: 12) {
                            Text(verbatim: place.map { "\($0 + 1)" } ?? "")
                                .font(.headline.monospacedDigit())
                                .frame(width: 30, height: 30)
                                .background(place == nil ? Color.primary.opacity(0.08) : Color.love, in: Circle())
                                .foregroundStyle(Color.white)
                            Text(verbatim: set.1[i]).font(.headline)
                            Spacer(minLength: 0)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                if !picked.isEmpty {
                    Button("Сбросить выбор") { picked = [] }.font(.footnote.weight(.semibold)).frame(minHeight: 44)
                }
                if mine == nil && partner != nil {
                    Text("\(Thoughts.pronoun) уже расставил(а). Расставь, чтобы увидеть 🙈")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
        }
        .animation(.snappy, value: picked)
    }

    private func tap(_ i: Int) {
        if let at = picked.firstIndex(of: i) {
            picked.removeSubrange(at...)  // нажал на уже выбранное — выбор с этого места заново
            return
        }
        picked.append(i)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        if picked.count == set.1.count {
            send(picked.map(String.init).joined(separator: ","))
            editing = false
        }
    }

    private func column(_ who: String, _ order: [Int]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: who).font(.caption.weight(.bold)).foregroundStyle(Color.love)
            ForEach(order.indices, id: \.self) { k in
                Text(verbatim: "\(k + 1). \(set.1[order[k]])").font(.subheadline)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Блиц

struct BlitzGame: View {
    @State private var version = 0
    @State private var error: String?
    @State private var running = false
    @State private var local: [String: String] = [:]  // ответы, ещё не дошедшие до Games.mine
    @State private var timer: Task<Void, Never>?

    private var round: [Int] { AdultQuiz.blitzRound }
    private func answer(_ n: Int) -> String? { local[Games.key("blitz", n)] ?? Games.mine[Games.key("blitz", n)] }
    private var current: Int? { round.first { answer($0) == nil } }

    var body: some View {
        GameScreen(title: "Блиц", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                let done = round.filter { answer($0) != nil }.count
                GameHeader(title: "Блиц", subtitle: "20 вопросов, на каждый 5 секунд", icon: "bolt.heart.fill", done: done, total: round.count)
                if running, let n = current {
                    question(n, number: done + 1)
                } else if current != nil {
                    VStack(spacing: 12) {
                        Text(done == 0 ? "Отвечай «да» или «нет», не думая. Не успел(а) — пропуск." : "Осталось \(round.count - done) из \(round.count)")
                            .font(.subheadline).multilineTextAlignment(.center)
                        Button { start() } label: {
                            Label(done == 0 ? "Старт" : "Продолжить", systemImage: "bolt.fill").wideButton()
                        }
                        .buttonStyle(CuteButtonStyle(filled: true))
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                } else {
                    results
                }
                ResetButton(section: "blitz", label: "Новый круг") { local = [:]; version += 1 }
            }
        }
        .onAppear { AdultQuiz.check() }
        .onDisappear { timer?.cancel(); running = false }
        .modifier(Sender(error: $error))
    }

    private func question(_ n: Int, number: Int) -> some View {
        VStack(spacing: 16) {
            Text("ВОПРОС \(number) ИЗ \(round.count)").font(.caption.weight(.heavy)).opacity(0.85)
            Text(AdultQuiz.blitz[n]).font(.title2.bold()).multilineTextAlignment(.center)
            Countdown().id(n)
            HStack(spacing: 12) {
                Button { pick(n, "yes") } label: { Text("Да").wideButton() }
                    .buttonStyle(GhostButtonStyle())
                Button { pick(n, "no") } label: { Text("Нет").wideButton() }
                    .buttonStyle(GhostButtonStyle())
            }
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    @ViewBuilder private var results: some View {
        let partnerDone = round.allSatisfy { Games.partner[Games.key("blitz", $0)] != nil }
        let same = round.filter {
            let m = answer($0), p = Games.partner[Games.key("blitz", $0)]
            return m != nil && m != "skip" && m == p
        }
        VStack(alignment: .leading, spacing: 10) {
            Text(partnerDone ? "Совпало \(same.count) из \(round.count) 🔥" : "Ты прошёл(ла) блиц! Ждём: \(Thoughts.pronoun)")
                .font(.headline)
            ForEach(round, id: \.self) { n in
                let p = Games.partner[Games.key("blitz", n)]
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: same.contains(n) ? "heart.fill" : "circle")
                        .foregroundStyle(same.contains(n) ? Color.love : Color.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(AdultQuiz.blitz[n]).font(.subheadline.weight(.semibold))
                        Text(verbatim: "Ты: \(word(answer(n)))" + (p == nil ? "" : " · \(Thoughts.pronoun): \(word(p))"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func word(_ value: String?) -> String {
        switch value {
        case "yes": return "да"
        case "no": return "нет"
        case "skip": return "пропуск"
        default: return "—"
        }
    }

    private func start() {
        running = true
        arm()
    }

    /// 5 секунд на текущий вопрос, потом пропуск.
    private func arm() {
        timer?.cancel()
        guard let n = current else { running = false; return }
        timer = Task {
            try? await Task.sleep(for: .seconds(5))
            if Task.isCancelled { return }
            pick(n, "skip")
        }
    }

    private func pick(_ n: Int, _ value: String) {
        let key = Games.key("blitz", n)
        guard local[key] == nil else { return }
        local[key] = value
        UIImpactFeedbackGenerator(style: value == "skip" ? .rigid : .light).impactOccurred()
        arm()
        Task {
            do {
                try await Games.answer("blitz", key: key, value: value)
                version += 1
            } catch {
                local[key] = nil
                running = false
                timer?.cancel()
                Oops.retry = { start() }
                self.error = Oops.text(error)
            }
        }
    }
}

/// Полоска 5 секунд, тает слева направо.
private struct Countdown: View {
    @State private var left: CGFloat = 1

    var body: some View {
        GeometryReader { geo in
            Capsule().fill(Color.white.opacity(0.25))
                .overlay(alignment: .leading) {
                    Capsule().fill(Color.white).frame(width: geo.size.width * left)
                }
        }
        .frame(height: 8)
        .onAppear { withAnimation(.linear(duration: 5)) { left = 0 } }
        .accessibilityHidden(true)
    }
}
