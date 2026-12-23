import SwiftUI

/// v30, игры «Комнаты 18+»: «Позиция дня», «Аукцион желаний», «15 минут власти», «Тайная миссия», «Колода ночи».
/// Ответы Games: `pose.<n>` = want/done; `auction.<n>` (n = 0) = "желание:монеты,…" за круг аукциона;
/// `mission.<день>` = done, `missionguess.<день>` = номер выбранной миссии. Власть и колода — только на телефоне.
enum NightGames {
    // MARK: Позиция дня

    static let poses: [(name: String, text: String)] = [
        ("Ложечки", "Лёжа на боку, один обнимает другого сзади. Медленно, близко, можно целовать шею."),
        ("Наездник", "Один лежит на спине, второй сверху лицом к нему и задаёт темп."),
        ("Наездник наоборот", "Как «наездник», но верхний сидит спиной к партнёру."),
        ("Лотос", "Один сидит, скрестив ноги, второй садится сверху лицом к лицу и обнимает ногами. Много поцелуев, мало спешки."),
        ("Сзади на коленях", "Один стоит на коленях и опирается на руки, второй — сзади на коленях."),
        ("Ножницы", "Лёжа на боку лицом друг к другу, ноги переплетены. Можно смотреть в глаза."),
        ("На краю кровати", "Один лежит на спине у края кровати, второй стоит на полу между его ног."),
        ("Стоя у стены", "Один прислоняется спиной к стене, второй прижимается лицом к лицу."),
        ("Миссионерская с подушкой", "Классика, но под бёдра нижнего кладём подушку — меняется угол и ощущения."),
        ("Ноги на плечах", "Нижний лежит на спине и кладёт ноги на плечи верхнего."),
        ("Ленивая собачка", "Нижний лежит на животе, верхний — сверху сзади. Глубоко и медленно."),
        ("Качели", "Один сидит на краю кресла или дивана, второй садится сверху спиной к нему."),
        ("Мостик", "Нижний упирается ногами и приподнимает бёдра, верхний на коленях поддерживает его."),
        ("Лицом к лицу на стуле", "Один сидит на стуле без подлокотников, второй садится сверху лицом к нему."),
        ("Ласточка", "Нижний лежит на животе на краю кровати, верхний стоит сзади."),
        ("Перевёрнутые ложечки", "Как «ложечки», но обнимает тот, кто обычно обнимают его."),
        ("Душ", "Стоя под тёплой водой: один упирается руками в стену, второй сзади."),
        ("Свернувшийся котёнок", "Нижний лежит на спине и подтягивает колени к груди, верхний на коленях напротив."),
        ("Стол", "Один сидит на краю стола, второй стоит между его ног. Свет оставьте включённым."),
        ("69", "Лёжа друг на друге валетом — ласкать друг друга губами одновременно."),
        ("Королевский трон", "Один сидит в кресле, второй на коленях перед ним — только ласки губами и руками."),
        ("Медленный танец", "Стоя, обнявшись, под музыку — раздевать друг друга по одной вещи на каждую песню."),
        ("Колесо", "Верхний сидит сверху и медленно поворачивается по кругу, не разъединяясь."),
        ("Боком сверху", "Нижний лежит на боку, верхний сверху на коленях, держит его ногу на своём плече."),
        ("Утренняя", "Не открывая глаз, в ложечках, под одеялом — до будильника."),
        ("Зеркало", "Любая поза перед большим зеркалом, чтобы видеть друг друга."),
        ("Подушки горой", "Нижний лежит животом на горе подушек, верхний сзади. Удобно и глубоко."),
        ("Стоя сзади", "Один наклоняется, опираясь на стол или раковину, второй стоит сзади."),
        ("Лицом к лицу лёжа", "Оба лежат на боку, верхняя нога одного закинута на бедро другого."),
        ("Без рук", "Любая поза, но руки обоих за спиной. Только губы, бёдра и терпение."),
        ("Наездник с наклоном", "Верхний ложится грудью на нижнего и двигается только бёдрами. Много поцелуев, тело к телу."),
        ("Ракушка", "Оба стоят на коленях лицом друг к другу, крепко обнявшись. Медленно и очень близко."),
        ("Нога на ступеньке", "Стоя лицом к лицу, один ставит ногу на стул или ступеньку, второй придерживает за бедро."),
        ("Звезда", "Нижний лежит на спине, раскинув руки и ноги. Верхний ласкает всё тело по очереди — сверху вниз, без спешки."),
        ("На корточках", "Как «наездник», но верхний на корточках, а не на коленях. Держитесь за руки — так проще держать темп."),
        ("Крест-накрест", "Лёжа валетом, ласкать друг друга только руками. Кто первым сдастся и попросит большего?"),
        ("Ванна", "В тёплой ванне: нижний полулежит, верхний садится сверху спиной к нему. Вода, пена, медленно."),
        ("Тяни-толкай", "Сидя лицом к лицу, держась за руки, по очереди откидываться назад. Ритм — общий."),
        ("Буква Х", "Оба на спине головами в разные стороны, ноги переплетены. Минимум движений, максимум ощущений."),
        ("Вертикальные ложечки", "Оба стоят на коленях, верхний сзади обнимает за грудь и целует шею."),
        ("Ладонь в ладонь", "Миссионерская, пальцы переплетены над головой. Только поцелуи и медленный темп бёдрами."),
        ("Плед на полу", "Любая поза на полу на мягком пледе у кровати — когда до кровати не дошли."),
    ]

    static var dayNumber: Int { Int(Date.now.timeIntervalSince1970 / 86_400) }

    // MARK: Аукцион

    static let wishes = [
        "Массаж всего тела с маслом", "Ночь, где командую я", "Ночь, где командуешь ты", "Секс в душе", "Повязка на глаза",
        "Связанные руки", "Стриптиз под музыку", "Утро в постели до обеда", "Медленный секс целый час", "Секс в новом месте дома",
        "Ласки губами без спешки", "Фото в белье друг для друга", "Ролевая игра", "Игрушка", "Лёд и тёплые губы",
        "Секс перед зеркалом", "Никакой одежды весь вечер", "Дразнить и не давать кончить", "Ночь без сна", "Ванна со свечами вдвоём",
    ]
    static let lotCount = 6  // желаний на аукционе за круг
    static let bank = 100

    /// Желания текущего круга: у обоих одни и те же, в новом круге — другие.
    static func currentLots() -> [Int] { Array(Games.order("auction", count: wishes.count).prefix(lotCount)) }

    /// "3:40,7:60" → [3: 40, 7: 60]. Чужие номера и лишние монеты отбрасываем.
    static func parse(_ value: String?) -> [Int: Int] {
        var out: [Int: Int] = [:]
        for part in (value ?? "").split(separator: ",") {
            let pair = part.split(separator: ":").compactMap { Int($0) }
            guard pair.count == 2, wishes.indices.contains(pair[0]), pair[1] > 0 else { continue }
            out[pair[0]] = pair[1]
        }
        return out.values.reduce(0, +) <= bank ? out : [:]
    }

    static func encode(_ bids: [Int: Int]) -> String {
        bids.filter { $0.value > 0 }.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: ",")
    }

    // MARK: 15 минут власти

    static let commands = [
        "Сними с меня одну вещь — только зубами.", "Поцелуй меня туда, куда я покажу.", "Встань на колени и не двигайся, пока я не разрешу.",
        "Медленно разденься передо мной.", "Целуй мою шею ровно минуту.", "Закрой глаза и угадай, где я тебя касаюсь.",
        "Скажи на ухо, что ты хочешь со мной сделать.", "Руки за спину — трогать меня нельзя.", "Сделай мне массаж плеч, спускаясь ниже.",
        "Ляг и не шевелись, что бы я ни делал(а).", "Поцелуй каждый мой палец.", "Повтори за мной самую пошлую фразу.",
        "Встань у стены и смотри мне в глаза.", "Подуй мне на шею и живот.", "Ласкай меня только губами.",
        "Сядь ко мне на колени лицом ко мне.", "Опиши мне своё тело, как будто я его не видел(а).", "Стони, но тихо.",
        "Покажи, как ты любишь, чтобы тебя трогали.", "Целуй меня, но без языка, пока я не скажу.", "Сними с себя ещё одну вещь.",
        "Пройдись губами от уха до плеча.", "Обними меня сзади и не отпускай минуту.", "Скажи три вещи, которые тебя во мне заводят.",
        "Ляг на живот — я решаю, что будет дальше.", "Поцелуй меня там, где ещё ни разу не целовал(а).", "Шепчи моё имя, пока я тебя касаюсь.",
        "Не кончай, пока я не разрешу.", "Сделай со мной то, о чём я попрошу одним словом.", "Выбери следующий приказ сам(а) — но для себя.",
        "Расстегни мне рубашку одной рукой.",
        "Целуй меня от колена вверх — медленно.",
        "Раздень меня с закрытыми глазами.",
        "Держи руки на моих бёдрах и не отпускай.",
        "Подыши мне в ухо минуту.",
        "Ласкай себя, пока я смотрю.",
        "Говори «пожалуйста» перед каждым поцелуем.",
        "Поцелуй меня в спину между лопаток.",
        "Опусти взгляд и жди, пока я подойду.",
        "Прикуси мне губу — легко.",
        "Перенеси меня на кровать.",
        "Повернись спиной и наклонись.",
        "Целуй только мои ключицы, пока я не скажу «ниже».",
        "Положи голову мне на колени и не двигайся.",
        "Обними меня так крепко, как сможешь, на десять секунд.",
        "Медленно проведи ногтями по моей спине.",
        "Раздвинь мои колени поцелуями.",
        "Целуй меня, пока я считаю до двадцати.",
        "Положи руку себе между ног и замри, пока я считаю до десяти.",
        "Ласкай меня рукой так медленно, как только умеешь.",
        "Возьми мою руку и покажи ею нужный ритм.",
        "Остановись. Руки вверх. Продолжишь, когда я кивну.",
        "Гладь себя через бельё и рассказывай, что чувствуешь.",
        "Смени руку и не сбавляй темп.",
        "Оближи мои пальцы и направь их туда, куда хочешь.",
    ]

    // MARK: Тайная миссия

    static let missions = [
        "Трижды за день коснуться партнёра так, чтобы это выглядело случайно.", "Отправить партнёру сообщение с намёком, но без единого пошлого слова.",
        "Весь день называть партнёра новым ласковым словом.", "Надеть то, что партнёру особенно нравится на тебе.",
        "Шепнуть на ухо комплимент его телу.", "Посмотреть на партнёра долгим взглядом три раза за вечер.",
        "Поцеловать партнёра в шею, когда он(а) этого не ждёт.", "Оставить где-нибудь записку с намёком на ночь.",
        "Прикусить губу, глядя на партнёра.", "Обнять сзади и задержаться дольше обычного.",
        "Прислать фото с намёком (без лица — можно только плечо или руку).", "Рассказать партнёру, что тебе снилось, — даже если придумано.",
        "Невзначай поправить партнёру воротник или волосы.", "Сказать «я сегодня хочу тебя» в самый неподходящий момент.",
        "Включить вашу песню и потанцевать с партнёром.", "Сделать партнёру короткий массаж рук или плеч.",
        "Три раза за день сделать комплимент, каждый раз о другом.", "Отправить голосовое шёпотом.",
        "Сесть к партнёру ближе, чем нужно.", "Поцеловать партнёра в ладонь.", "Провести пальцем по его спине, проходя мимо.",
        "Спросить партнёра о его фантазии, глядя в глаза.", "Попросить партнёра выбрать тебе одежду на вечер.",
        "Улыбаться партнёру весь вечер так, будто знаешь секрет.", "Написать «скучаю по твоим губам».",
        "Подмигнуть партнёру при других людях.", "Целовать партнёра каждый раз, когда он(а) входит в комнату.",
        "Пригласить партнёра в душ «просто помыть спину».",
        "Весь вечер пить из стакана партнёра.",
        "Поправить на себе бельё так, чтобы партнёр это заметил.",
        "Приглушить свет, когда партнёр войдёт в комнату.",
        "Нанести духи туда, куда обычно не наносишь, и дать партнёру найти.",
        "Погладить партнёра по колену под столом.",
        "Прошептать партнёру одно слово: «позже».",
        "Переодеться при партнёре, не закрывая дверь.",
        "Что-то «уронить» и очень медленно поднять.",
        "Задержать руку на шее партнёра во время объятия.",
        "Попросить партнёра застегнуть тебе молнию или украшение.",
        "Сесть так, чтобы партнёр весь вечер видел твои ноги.",
        "Отправить партнёру одно эмодзи-намёк в середине дня.",
        "Поцеловать партнёра в плечо через одежду.",
        "Шепнуть, что на тебе новое бельё (даже если нет).",
        "Лечь в постель раньше партнёра — без одежды.",
    ]

    /// Миссия телефона на день: у «девушки» и у второго телефона разные.
    static func mission(day: Int, role: String) -> Int { (day * 2 + (role == "girl" ? 1 : 0)) % missions.count }

    /// Четыре варианта для угадывания: настоящая миссия партнёра и три чужие, порядок меняется по дням.
    static func options(day: Int, mine: Int, partner: Int) -> [Int] {
        let others = missions.indices.filter { $0 != mine && $0 != partner }
        var out = (0..<3).map { others[(day * 3 + $0 * 5) % others.count] }
        out.insert(partner, at: day % 4)
        return out
    }

    // MARK: Колода ночи

    /// Три уровня по 10 карт: тянутся по нарастающей.
    static let deck: [[String]] = [
        ["Поцелуй партнёра медленно, 30 секунд.", "Расскажи, что тебе в партнёре понравилось с первого взгляда.", "Сделай массаж рук.",
         "Поцелуй партнёра в шею.", "Шепни комплимент на ухо.", "Сними с партнёра одну вещь.", "Обнимитесь и помолчите минуту.",
         "Расскажи, о чём ты подумал(а), когда партнёр сегодня вошёл(вошла).", "Поцелуй подушечки пальцев партнёра и скажи, чем они хороши.", "Посмотрите друг другу в глаза 30 секунд, не смеясь.",
         "Поцелуй партнёра в висок и в уголок губ.", "Расскажи, какое движение партнёра тебе нравится больше всего.", "Проведи пальцами по лицу партнёра с закрытыми глазами.", "Сделай массаж головы минуту.", "Станцуйте медленно под одну песню.",
         "Положи руку партнёра себе на бедро и подержи минуту.", "Покажи на ладони партнёра, с каким нажимом тебе приятнее.", "Признайся, думал(а) ли ты сегодня о том, чтобы потрогать себя."],
        ["Сними с себя одну вещь — медленно.", "Поцелуй партнёра там, где он(а) выберет (выше пояса).", "Проведи языком от ключицы до уха.",
         "Расскажи, когда ты в последний раз ласкал(а) себя, — одним предложением.", "Сделай массаж спины, спускаясь ниже поясницы.", "Завяжи партнёру глаза до следующей карты.",
         "Целуй живот партнёра минуту.", "Сядь партнёру на колени лицом к нему.", "Сними с партнёра ещё одну вещь зубами.", "Скажи, что ты сделаешь, когда закончится колода.",
         "Поцелуй поясницу партнёра.", "Ляг на партнёра всем телом и полежи минуту.", "Пусть партнёр угадает, где ты коснёшься в следующий раз.", "Целуй бёдра партнёра минуту.", "Опиши вслух, что видишь, глядя на партнёра сейчас.",
         "Погладь партнёра поверх белья, считая до тридцати.", "Положи руку партнёра поверх своей и веди её по своему телу.", "Погладь себя через бельё, не отводя глаз от партнёра."],
        ["Ласкай партнёра только губами две минуты.", "Партнёр решает, где тебе его целовать, — без ограничений.", "Сними всё, что осталось, — оба.",
         "Ласкай себя минуту, пока партнёр смотрит.", "Пять минут: один ласкает, второму нельзя двигаться.", "Шепчи всё, что чувствуешь, не останавливаясь.",
         "Выберите позу из «Позиции дня» и начните.", "Доведи партнёра почти до конца — и остановись.", "Партнёр приказывает, ты исполняешь до конца колоды.",
         "Финал: делайте что хотите — и не торопитесь.",
         "Ласкай партнёра руками, пока он(а) не попросит губы.", "Ласкайте друг друга одновременно, глядя в глаза.", "Партнёр выбирает позу, ты выбираешь темп.", "Смените позу без пауз — три раза подряд.", "Включи свет ярче — и не отводите глаз.",
         "Оба ласкаете себя одну минуту. Касаться друг друга нельзя.", "Доведи партнёра рукой до края и дай остыть десять вдохов.", "Партнёр говорит «быстрее» и «медленнее», твоя рука слушается."],
    ]

    static func check() {
        assert(parse("3:40,7:60") == [3: 40, 7: 60] && parse("3:80,7:60").isEmpty && parse("99:10").isEmpty)
        assert(parse(encode([1: 30, 4: 0, 2: 70])) == [1: 30, 2: 70])
        for day in 0..<60 {
            let m = mission(day: day, role: "boy"), p = mission(day: day, role: "girl")
            let o = options(day: day, mine: m, partner: p)
            assert(m != p && o.count == 4 && Set(o).count == 4 && o.filter { $0 == p }.count == 1 && !o.contains(m))
        }
        assert(deck.allSatisfy { $0.count == 18 })
    }
}

// MARK: - Позиция дня

struct PoseGame: View {
    @State private var version = 0
    @State private var offset = 0
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Позиция дня", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                let count = NightGames.poses.count
                let n = ((NightGames.dayNumber + offset) % count + count) % count
                let pose = NightGames.poses[n]
                let key = "pose.\(n)"
                GameHeader(title: "Позиция дня", subtitle: "Каждый день новая. Отметьте, что хотите попробовать", icon: "figure.2")
                VStack(spacing: 12) {
                    Text(offset == 0 ? "ПОЗИЦИЯ ДНЯ" : "ПОЗИЦИЯ \(n + 1) ИЗ \(count)").font(.caption.weight(.heavy)).opacity(0.85)
                    Text(verbatim: pose.name).font(.title2.bold())
                    Text(verbatim: pose.text).font(.body).multilineTextAlignment(.center)
                }
                .foregroundStyle(.white)
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                VStack(spacing: 10) {
                    ChoiceRow {
                        choice("Хотим попробовать", picked: Games.mine[key] == "want") { send(key, "want") }
                        choice("Было 🔥", picked: Games.mine[key] == "done") { send(key, "done") }
                    }
                    Text(verbatim: partnerText(Games.partner[key])).font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .card()
                PagerButtons(back: { offset -= 1 }, next: { offset += 1 })
                list("Хотите оба 💞", NightGames.poses.indices.filter { Games.mine["pose.\($0)"] == "want" && Games.partner["pose.\($0)"] == "want" })
                list("Уже было 🔥", NightGames.poses.indices.filter { Games.mine["pose.\($0)"] == "done" || Games.partner["pose.\($0)"] == "done" })
            }
        }
        .modifier(Sender(error: $error))
    }

    private func partnerText(_ value: String?) -> String {
        switch value {
        case "want": return "\(Thoughts.pronoun) тоже хочет попробовать 😏"
        case "done": return "\(Thoughts.pronoun) отметил(а): было 🔥"
        default: return "\(Thoughts.pronoun) ещё не отметил(а)"
        }
    }

    @ViewBuilder private func list(_ title: String, _ items: [Int]) -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(verbatim: title).font(.headline)
                ForEach(items, id: \.self) { n in
                    Button { offset = n - NightGames.dayNumber % NightGames.poses.count } label: {
                        Label(NightGames.poses[n].name, systemImage: "heart.fill").font(.subheadline)
                    }
                    .buttonStyle(.plain)
                    .frame(minHeight: 32)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
    }

    private func send(_ key: String, _ value: String) {
        Task {
            do { try await Games.answer("pose", key: key, value: value); version += 1 }
            catch {
                Oops.retry = { send(key, value) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Аукцион желаний

struct AuctionGame: View {
    @State private var version = 0
    @State private var bids: [Int: Int] = [:]
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Аукцион желаний", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                let key = Games.key("auction", 0)
                let lots = NightGames.currentLots()
                let mine = Games.mine[key].map { NightGames.parse($0) }
                let partner = Games.partner[key].map { NightGames.parse($0) }
                GameHeader(title: "Аукцион желаний", subtitle: "У каждого \(NightGames.bank) монет. Ставь на желания — побеждает самая большая общая ставка",
                           icon: "dollarsign.circle.fill")
                if let mine, let partner {
                    result(lots, mine, partner)
                } else if mine != nil {
                    EmptyState(icon: "hourglass", text: "Твоя ставка сделана. Ждём ставку: \(Thoughts.pronoun). Чужие ставки откроются, когда поставите оба.")
                } else {
                    bidding(lots, key: key, partnerReady: partner != nil)
                }
                ResetButton(section: "auction", label: "Новый аукцион") { bids = [:]; version += 1 }
            }
        }
        .modifier(Sender(error: $error))
    }

    private var left: Int { NightGames.bank - bids.values.reduce(0, +) }

    @ViewBuilder private func bidding(_ lots: [Int], key: String, partnerReady: Bool) -> some View {
        VStack(spacing: 10) {
            Text("Осталось монет: \(left)").font(.headline).foregroundStyle(Color.love)
                .contentTransition(.numericText(value: Double(left)))
                .animation(.snappy, value: left)
            ForEach(lots, id: \.self) { n in
                HStack(spacing: 10) {
                    Text(verbatim: NightGames.wishes[n]).font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading)
                    Button { bids[n] = max(0, (bids[n] ?? 0) - 10) } label: { Image(systemName: "minus.circle.fill").font(.title2) }
                        .disabled((bids[n] ?? 0) == 0)
                        .accessibilityLabel("Меньше на 10")
                    Text("\(bids[n] ?? 0)").font(.headline.monospacedDigit()).frame(minWidth: 34)
                    Button { bids[n] = (bids[n] ?? 0) + 10 } label: { Image(systemName: "plus.circle.fill").font(.title2) }
                        .disabled(left < 10)
                        .accessibilityLabel("Больше на 10")
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.love)
                .frame(minHeight: 44)
            }
            if partnerReady {
                Text("\(Thoughts.pronoun) уже поставил(а) 🙈").font(.footnote).foregroundStyle(.secondary)
            }
            Button { place(key) } label: { Text("Сделать ставку").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
                .disabled(bids.values.reduce(0, +) == 0 || busy)
        }
        .frame(maxWidth: .infinity)
        .card()
    }

    @ViewBuilder private func result(_ lots: [Int], _ mine: [Int: Int], _ partner: [Int: Int]) -> some View {
        let total = lots.map { ($0, (mine[$0] ?? 0) + (partner[$0] ?? 0)) }.sorted { $0.1 > $1.1 }
        let best = total.first?.1 ?? 0
        let winners = total.filter { $0.1 == best && best > 0 }.map { NightGames.wishes[$0.0] }
        VStack(spacing: 8) {
            Text("🏆").font(.system(size: 44))
            Text(winners.count > 1 ? "Ничья! Значит, оба:" : "Желание на вечер:").font(.subheadline).foregroundStyle(.secondary)
            ForEach(winners, id: \.self) { Text(verbatim: $0).font(.title3.bold()).multilineTextAlignment(.center) }
        }
        .frame(maxWidth: .infinity)
        .card()
        VStack(alignment: .leading, spacing: 8) {
            Text("Ставки").font(.headline)
            ForEach(total.map { $0.0 }, id: \.self) { n in
                HStack {
                    Text(verbatim: NightGames.wishes[n]).font(.subheadline)
                    Spacer()
                    Text("ты \(mine[n] ?? 0) · \(Thoughts.pronoun) \(partner[n] ?? 0)").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func place(_ key: String) {
        busy = true
        let value = NightGames.encode(bids)
        Task {
            defer { busy = false }
            do {
                try await Games.answer("auction", key: key, value: value)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                version += 1
            } catch {
                Oops.retry = { place(key) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - 15 минут власти (рядом)

struct PowerGame: View {
    @State private var iLead = true
    @State private var left = 0
    @State private var running = false
    @State private var command: Int?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "15 минут власти", subtitle: "Один приказывает, второй выполняет. Потом меняетесь", icon: "crown.fill")
                    Picker("Кто ведёт", selection: $iLead) {
                        Text("Веду я").tag(true)
                        Text("Ведёт \(Thoughts.pronoun)").tag(false)
                    }
                    .pickerStyle(.segmented)
                    .disabled(running)
                    VStack(spacing: 14) {
                        Text(verbatim: clock(left > 0 ? left : 15 * 60))
                            .font(.system(size: 52, weight: .heavy, design: .rounded)).monospacedDigit()
                            .contentTransition(.numericText(countsDown: true))
                            .animation(.snappy, value: left)
                        if let command {
                            Text(verbatim: NightGames.commands[command]).font(.title3.bold()).multilineTextAlignment(.center)
                                .id(command)
                                .transition(.opacity.combined(with: .scale(scale: 0.95)))
                        } else {
                            Text(iLead ? "Ты главный(ая). Жми «Приказ» — или придумай свой." : "\(Thoughts.pronoun) главный(ая). Передай телефон.")
                                .font(.subheadline).multilineTextAlignment(.center)
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .animation(.snappy, value: command)
                    Button {
                        command = (command.map { $0 + 1 + Int.random(in: 0..<5) } ?? Int.random(in: NightGames.commands.indices)) % NightGames.commands.count
                    } label: { Label("Приказ", systemImage: "crown.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    Button {
                        if running { running = false } else { if left == 0 { left = 15 * 60 }; running = true }
                    } label: { Label(running ? "Пауза" : left > 0 ? "Продолжить" : "Старт 15 минут", systemImage: running ? "pause.fill" : "play.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle())
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("15 минут власти")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: running) {
            while running && left > 0 {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                left -= 1
            }
            if running && left == 0 {
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                running = false
                iLead.toggle()
                command = nil
            }
        }
    }

    private func clock(_ seconds: Int) -> String { String(format: "%d:%02d", seconds / 60, seconds % 60) }
}

// MARK: - Тайная миссия на день

struct MissionGame: View {
    @State private var version = 0
    @State private var shown = false
    @State private var error: String?

    var body: some View {
        GameScreen(title: "Тайная миссия", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                let day = NightGames.dayNumber
                let today = Store.key(.now)
                let mine = NightGames.mission(day: day, role: Store.role)
                let theirs = NightGames.mission(day: day, role: Thoughts.partnerRole ?? "")
                let guess = Games.mine["missionguess.\(today)"].flatMap { Int($0) }.flatMap { NightGames.missions.indices.contains($0) ? $0 : nil }
                GameHeader(title: "Тайная миссия", subtitle: "У каждого своё задание на день. Вечером угадайте миссию друг друга", icon: "theatermasks.fill")
                VStack(spacing: 12) {
                    Text("ТВОЯ МИССИЯ НА СЕГОДНЯ").font(.caption.weight(.heavy)).opacity(0.85)
                    if shown {
                        Text(verbatim: NightGames.missions[mine]).font(.title3.bold()).multilineTextAlignment(.center)
                    } else {
                        Button { shown = true } label: { Label("Показать — только мне", systemImage: "eye.fill").wideButton() }
                            .buttonStyle(GhostButtonStyle())
                    }
                    Text("Не говори партнёру, пока он(а) не угадает 🤫").font(.footnote).opacity(0.85)
                }
                .foregroundStyle(.white)
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                VStack(spacing: 8) {
                    if Games.mine["mission.\(today)"] == "done" {
                        verdict(true, yes: "Миссия выполнена ✅", no: "")
                    } else {
                        Button { send("mission", "mission.\(today)", "done") } label: { Text("Миссия выполнена ✅").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                    }
                    Text(verbatim: Games.partner["mission.\(today)"] == "done" ? "\(Thoughts.pronoun) говорит, что выполнил(а) свою 😏"
                                                                              : "\(Thoughts.pronoun) ещё выполняет свою")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .card()
                VStack(spacing: 10) {
                    Text("Какая миссия была у \(Thoughts.pronoun)?").font(.headline).multilineTextAlignment(.center)
                    if let guess {
                        verdict(guess == theirs, yes: "Угадал(а)! 🎯", no: "Мимо 🙈")
                        Text(verbatim: "Миссия: \(NightGames.missions[theirs])").font(.subheadline).multilineTextAlignment(.center)
                    } else {
                        Text("Угадывай вечером, когда миссия будет выполнена.").font(.footnote).foregroundStyle(.secondary)
                        ForEach(NightGames.options(day: day, mine: mine, partner: theirs), id: \.self) { o in
                            choice(NightGames.missions[o], picked: false) { send("missionguess", "missionguess.\(today)", String(o)) }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .card()
            }
        }
        .modifier(Sender(error: $error))
    }

    private func send(_ kind: String, _ key: String, _ value: String) {
        Task {
            do { try await Games.answer(kind, key: key, value: value); version += 1 }
            catch {
                Oops.retry = { send(kind, key, value) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Колода ночи (рядом)

struct DeckGame: View {
    @State private var order = DeckGame.shuffle()
    @State private var pos = -1
    @State private var iStart = true

    private static func shuffle() -> [String] { NightGames.deck.flatMap { $0.shuffled() } }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "Колода ночи", subtitle: "Тяните по очереди. От лёгкого к очень откровенному", icon: "rectangle.stack.fill",
                               done: pos + 1, total: order.count)
                    VStack(spacing: 14) {
                        if pos < 0 {
                            Text("🃏").font(.system(size: 56))
                            Text("54 карты, три уровня. Первая карта — тому, кто держит телефон.").font(.subheadline).multilineTextAlignment(.center)
                        } else if pos < order.count {
                            Text(verbatim: "Карта \(pos + 1) · уровень \(pos / 10 + 1) · ход: \((pos % 2 == 0) == iStart ? "ты" : Thoughts.pronoun)")
                                .font(.caption.weight(.heavy)).opacity(0.85)
                            Text(verbatim: order[pos]).font(.title3.bold()).multilineTextAlignment(.center)
                                .id(pos)
                                .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
                        } else {
                            Text("🔥").font(.system(size: 56))
                            Text("Колода закончилась. Дальше — без карт.").font(.headline).multilineTextAlignment(.center)
                        }
                    }
                    .foregroundStyle(.white)
                    .padding(20)
                    .frame(maxWidth: .infinity, minHeight: 200)
                    .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .animation(.snappy, value: pos)
                    if pos < order.count - 1 {
                        Button { pos += 1; UIImpactFeedbackGenerator(style: .medium).impactOccurred() } label: {
                            Label(pos < 0 ? "Тянуть первую карту" : "Следующая карта", systemImage: "hand.draw.fill").wideButton()
                        }
                        .buttonStyle(CuteButtonStyle(filled: true))
                    }
                    if pos >= 0 {
                        Button { order = Self.shuffle(); pos = -1; iStart.toggle() } label: {
                            Label("Перемешать и начать заново", systemImage: "arrow.counterclockwise").font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Колода ночи")
        .navigationBarTitleDisplayMode(.inline)
    }
}
