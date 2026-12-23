import SwiftUI

/// 18+ из v24 (выбор Влада):
/// «Тайное совпадение» (ответы `secret.<n>`: yes/no), «Вспомни» (`recall.<n>`, текст), «Подробнее о фантазиях» (`dream.<n>`, текст),
/// «Горячо — холодно» (`play_hotcold` title = номер зоны, `play_hcguess` title = зона, body = id раунда),
/// «Купоны» (`play_coupon` title = купон, `play_couponuse` body = id купона), «Тизер дня» (`feel_tease`, баннер у партнёра),
/// «Таймер» — только на этом телефоне.
enum AdultMore {
    static let secretWishes = [
        "Заняться любовью в новом для нас месте",
        "Завязать тебе глаза на весь вечер",
        "Чтобы ты завязал(а) глаза мне",
        "Попробовать лёгкое связывание",
        "Снять номер в отеле только ради ночи",
        "Смотреть друг на друга в зеркало во время секса",
        "Медленный стриптиз для тебя",
        "Чтобы ты станцевал(а) для меня",
        "Ролевая игра с костюмами",
        "Игрушка для двоих",
        "Получить от тебя расписание: когда мне можно, а когда нельзя",
        "Тантрический вечер без спешки",
        "Чтобы ты командовал(а) мной всю ночь",
        "Командовать тобой всю ночь",
        "Массаж с маслом по всему телу",
        "Секстинг весь день перед встречей",
        "Записать голосовое с фантазией",
        "Фото только для тебя",
        "Показать тебе мой тайник с игрушками",
        "Признаться, сколько раз на этой неделе я трогал(а) себя",
        "Попросить тебя мастурбировать для меня",
        "Воск от массажной свечи",
        "Надеть на твою руку мягкую перчатку и попросить ласкать меня",
        "Попробовать новую позу каждый раз в течение недели",
        "Дразнить друг друга весь вечер без секса",
        "Послушать, как ты кончаешь, по телефону",
        "Впервые включить незнакомую игрушку при тебе",
        "Ночь с запретом на руки",
        "Бельё, которое выберу для тебя я",
        "Целоваться на людях дольше, чем прилично",
        "Шептать пошлости в общественном месте",
        "Секс при свечах под нашу музыку",
        "Еда на теле: шоколад, клубника, сливки",
        "Уйти в другую комнату, ласкать себя и писать тебе об этом",
        "Чтобы ты похвалил(а) меня, пока я ласкаю себя",
        "Обменяться самыми стыдными фантазиями для мастурбации",
        "Чтобы ты рассказал(а) мне свою фантазию вслух",
        "Сыграть в «незнакомцев», которые встретились в баре",
        "Чтобы ты застал(а) меня за мастурбацией и остался(лась) смотреть",
        "Целую ночь не спать",
        "Фотосессия, где ты фотограф, а я модель, которая раздевается",
        "Десять минут поцелуев только ушей и шеи",
        "Ночь с одним правилом: всё вдвое медленнее",
        "Чтобы ты написал(а) мне откровенное письмо от руки",
        "Вместе выбрать игрушку в магазине для взрослых",
        "Ласки во время фильма — кто первым сдастся",
        "Чтобы ты пришёл(пришла) в образе, который я загадаю",
        "Поцелуи с мятой во рту, а потом с тёплым чаем",
        "Массаж головы и шеи, переходящий в поцелуи",
        "Карты, где проигравший целует, куда скажут",
        "Аудиорассказ о нашей ночи, записанный для тебя",
        "Я полностью одет(а), ты полностью раздет(а)",
        "Ночь на новом белье, которое мы выберем вместе",
        "Рисовать пальцем слова на спине, а другой угадывает",
        "Ночь в гостинице под чужими именами",
        "Подарить друг другу по одному запретному желанию на день",
        "Повторить наш первый поцелуй на том же месте",
        "Тайный знак, после которого мы сразу уходим домой",
        "Ночь, где касаемся друг друга только кончиками пальцев",
        "Чтобы ты поцеловал(а) каждый пальчик на моих ногах",
        "Чтобы ты не дал(а) мне закончить самому(ой)",
        "Кончить тебе в ладонь",
        "Вымазать руки маслом и ласкать друг друга в полной темноте",
        "Мастурбировать, сидя в кресле напротив твоего кресла",
        "Носить под одеждой игрушку на нашем свидании",
        "Ласкать себя твоей рубашкой или футболкой",
        "Записать для тебя звук без слов",
        "Чтобы ты считал(а) вслух движения моей руки",
        "Просить тебя о финале, пока ты не согласишься",
        "Вечер «только руки»: никакого секса, даже если очень хочется",
        "Поменяться игрушками на одну ночь",
        "Чтобы ты вытирал(а) меня тёплым полотенцем после",
        "Стоять у стены, пока ты ласкаешь меня одной рукой",
        "Ласкать себя и слышать, как ты делаешь то же самое за стеной",
        "Составить общий список способов довести друг друга рукой",
        "Чтобы ты угадал(а) по моему лицу, трогал(а) ли я себя сегодня",
        "Встать над тобой и ласкать себя, пока ты лежишь",
        "Получить открытку с заданием для одинокого вечера",
        "Чтобы ты ласкал(а) меня вибратором, а сам(а) не раздевался(лась)",
        "Довести тебя, сидя у тебя за спиной и держа крепко",
        "Кончить без рук, только от твоего голоса",
        "Ласкать себя в ванне, пока ты сидишь рядом на краю",
        "Взять тебя за руку и молча положить её туда, где хочется",
        "Неделя, когда мы каждый вечер доводим друг друга только руками",
        "Мастурбировать при свете дня, не прячась под одеяло",
    ]

    static let recall = [
        "Что ты почувствовал(а) во время нашего первого поцелуя?",
        "Какая наша ночь запомнилась тебе больше всего?",
        "Когда ты впервые захотел(а) меня?",
        "Что на мне свело тебя с ума сильнее всего?",
        "Самый неожиданный момент, когда ты меня захотел(а)?",
        "Где было наше самое смелое место?",
        "Какой мой взгляд ты помнишь до сих пор?",
        "Какое моё сообщение тебя завело сильнее всего?",
        "Что я сделал(а) в постели, о чём ты вспоминаешь?",
        "Наш самый долгий поцелуй — где это было?",
        "Когда ты понял(а), что я тебе по-настоящему нравлюсь?",
        "Какой наш день ты хотел(а) бы прожить ещё раз?",
        "Что я сказал(а) тебе на ухо и ты не забыл(а)?",
        "Самый смешной момент в нашей постели?",
        "Когда тебе было сложнее всего держать руки при себе?",
        "Какое моё прикосновение ты помнишь лучше всего?",
        "Наше лучшее утро вместе — какое оно было?",
        "Какая моя одежда тебе запомнилась?",
        "Когда ты ревновал(а) и это было даже приятно?",
        "Какой момент нашей близости был самым нежным?",
        "Что тебя удивило во мне в первую ночь?",
        "Где ты хотел(а) меня, но было нельзя?",
        "Когда ты впервые ласкал(а) себя, думая обо мне?",
        "Какая наша поездка была самой страстной?",
        "Какой мой запах ты помнишь?",
        "Когда ты впервые остался(лась) у меня — что запомнилось?",
        "Какой наш поцелуй был самым неожиданным?",
        "Когда ты впервые кончил(а) от моей руки — что почувствовал(а)?",
        "Что я сделал(а), после чего ты не мог(ла) уснуть?",
        "Помнишь, как моя рука впервые оказалась у тебя под бельём?",
        "Где мы целовались так, что на нас оглядывались?",
        "Какой наш вечер начался со ссоры, а закончился в постели?",
        "Какую мою привычку ты заметил(а) только в постели?",
        "Какое место в городе для тебя теперь «горячее» из-за нас?",
        "Какой наш секс был самым коротким и самым ярким?",
        "Какую песню ты теперь не можешь слушать спокойно из-за нас?",
        "Когда ты впервые решился(лась) попросить меня о чём-то в постели?",
        "Когда ты впервые увидел(а) меня без одежды — о чём подумал(а)?",
        "Какая наша ночь закончилась смехом?",
        "Какой наш совместный душ ты помнишь лучше всего?",
        "Когда ты почувствовал(а), что мы идеально подходим друг другу в постели?",
        "Наша самая тихая ночь — почему пришлось молчать?",
        "Какой мой подарок для тебя был самым горячим?",
        "Когда мы опоздали куда-то из-за поцелуев?",
        "Какое наше утро было лучше любой ночи?",
        "Какое наше воспоминание чаще всего помогает тебе наедине с собой?",
        "Был ли раз, когда мы ласкали себя одновременно? Как это началось?",
        "Когда ты впервые увидел(а), как я трогаю себя, или когда хотел(а) бы увидеть?",
        "В какой нашей разлуке тебе было труднее всего без моих рук?",
        "Какая наша переписка закончилась тем, что ты ласкал(а) себя?",
        "Когда моя рука довела тебя быстрее, чем ты ожидал(а)?",
        "Вспомни раз, когда нам пришлось обойтись только руками. Почему?",
        "Когда ты впервые показал(а) мне, как тебя правильно трогать?",
        "Какой оргазм от рук со мной запомнился тебе сильнее всего?",
        "Когда мы впервые заговорили о мастурбации — кто начал и было ли неловко?",
        "Был ли раз, когда ты хотел(а) попросить мою руку, но промолчал(а)?",
        "Какая наша первая игрушка тебе запомнилась — или какую мы так и не купили?",
    ]

    static let dreams = [
        "Опиши идеальную ночь со мной от начала до конца.",
        "Где бы ты хотел(а) заняться любовью хотя бы раз в жизни?",
        "Что ты хочешь, чтобы я сделал(а) с тобой медленно?",
        "Какая ролевая игра тебе интересна и кем бы ты был(а)?",
        "Что бы ты сделал(а) со мной, если бы я не мог(ла) двигаться?",
        "Опиши комнату, созданную только для твоей мастурбации: свет, звуки, запахи.",
        "О чём ты фантазируешь, но стесняешься сказать?",
        "Опиши фантазию, которая всегда работает, когда ты ласкаешь себя.",
        "Как бы ты меня разбудил(а), если бы можно было всё?",
        "Что бы ты хотел(а) услышать от меня в постели?",
        "Какое место на твоём теле я недооцениваю?",
        "Что бы ты попробовал(а) с повязкой на глазах?",
        "Опиши, как бы ты меня раздевал(а).",
        "Каким был бы наш идеальный уикенд в отеле?",
        "Что бы ты хотел(а) попробовать в душе?",
        "Придумай сцену, где мы ласкаем себя в одной комнате и делаем вид, что не замечаем друг друга.",
        "Какое сообщение ты хотел(а) бы получить от меня днём?",
        "Что тебе нравится, когда ведёшь ты?",
        "Что тебе нравится, когда веду я?",
        "Представь: я сижу в темноте и смотрю, как ты мастурбируешь. Что ты делаешь иначе?",
        "Какую фантазию ты хотел(а) бы исполнить в этом месяце?",
        "Что бы ты сделал(а) со мной в лифте, если бы никто не видел?",
        "Какая музыка подошла бы для нашей ночи?",
        "Что тебя заводит в прелюдии больше всего?",
        "Каким был бы вечер, где ты управляешь моей рукой, как режиссёр?",
        "Что бы ты сделал(а), если бы я пришёл(ла) к тебе в одном пальто?",
        "Какой наш секрет ты хотел(а) бы создать?",
        "Чего ты хочешь от меня прямо сегодня?",
        "Как бы ты описал(а) меня в постели тремя словами?",
        "Какую черту в нашей близости ты хочешь усилить?",
        "Опиши, как бы ты хотел(а), чтобы я тебя встретил(а) после долгой разлуки.",
        "Какую ночь в другой стране ты себе представляешь?",
        "Какой у нас был бы идеальный медовый месяц — только про ночи?",
        "Что бы ты хотел(а) сделать со мной, вернувшись домой с чужой свадьбы?",
        "Как бы ты хотел(а), чтобы я соблазнил(а) тебя в обычный будний вечер?",
        "Что бы ты сделал(а), если бы я весь вечер сидел(а) напротив в расстёгнутой рубашке?",
        "Как бы ты провёл(провела) со мной ночь в старинной усадьбе?",
        "Что бы ты хотел(а) сделать со мной в палатке под звук дождя?",
        "Опиши, как ты хочешь целовать меня от ступней вверх.",
        "Какой запах на мне тебя заведёт сильнее всего?",
        "Как бы ты хотел(а) провести со мной ночь в отдельном купе поезда?",
        "Что бы ты сделал(а), если бы я лёг(легла) перед тобой и сказал(а) «я весь(вся) твой(твоя)»?",
        "Как бы ты устроил(а) мне сюрприз-ночь у нас дома?",
        "Что тебе хочется сделать со мной, когда я засыпаю у тебя на плече?",
        "Если бы мы снимали короткий эротический фильм о нас — какой был бы сюжет?",
        "Представь, что я твой личный учитель мастурбации. Каким был бы первый урок?",
        "Опиши, как бы ты довёл(довела) меня рукой в пустом ночном вагоне, где есть только мы.",
        "Если бы твоя фантазия наедине с собой стала письмом мне, какой была бы первая строчка?",
        "Представь, что тебе разрешён один оргазм в месяц. Как бы ты его потратил(а)?",
        "Опиши идеальную игрушку, которой ещё не придумали.",
        "Представь, что мы неделю в разных городах. Как бы мы ласкали себя вместе каждую ночь?",
        "Что произошло бы, если бы ты нашёл(нашла) мой дневник о мастурбации?",
        "Опиши нашу дуэль: каждый ласкает другого рукой, проигрывает тот, кто кончит первым.",
        "Представь утро, когда ты просыпаешься и видишь, что я уже ласкаю себя. Что дальше?",
        "Какой приказ для твоей руки ты мечтаешь услышать моим голосом?",
        "Опиши массаж, который незаметно становится мастурбацией.",
    ]

    static let coupons = [
        "Массаж всего тела 20 минут",
        "Ночь, которую планируешь ты",
        "Одно желание без вопросов",
        "Стриптиз под твою песню",
        "Завтрак в постель и всё, что после",
        "Поцелуи там, где скажешь",
        "Вечер, когда командуешь ты",
        "Совместный душ",
        "Утро без будильника, только поцелуи",
        "Ванна с пеной на двоих",
        "Свидание в одном белье дома",
        "Фото только для тебя",
        "10 минут, когда я не могу трогать тебя руками",
        "Массаж ступней с продолжением",
        "Ролевая игра на твой выбор",
        "Повязка на глаза — на тебе",
        "Повязка на глаза — на мне",
        "Медленный танец и раздевание",
        "Целая ночь в твоём ритме",
        "Голосовое с фантазией",
        "Без одежды весь вечер",
        "Новая поза на твой выбор",
        "Разбудить тебя так, как захочешь",
        "Ужин при свечах и десерт на мне",
        "Час нежности без спешки",
        "Отменить любую ссору поцелуем",
        "Секстинг весь день",
        "Ты выбираешь бельё на мне",
        "Ночь в отеле",
        "Сделаю всё, что прошепчешь",
        "Поцелуи от шеи до бёдер без спешки",
        "Ласки пёрышком и кончиками пальцев 15 минут",
        "Сеанс «покажи, как тебе нравится»",
        "Душ, где я мою тебя сам(а)",
        "Секс в месте на твой выбор (в пределах «Границ»)",
        "Завтрак, приготовленный в одном фартуке",
        "Ночь, где я молчу и только делаю",
        "Пять откровенных фото в течение дня",
        "Массаж головы и плеч с поцелуями",
        "Целый вечер у тебя на коленях",
        "Свидание-сюрприз, которое придумаю я",
        "Полчаса ласк без продолжения — а потом продолжение",
        "Письмо от руки со всем, что я с тобой сделаю",
        "Фотосессия для тебя дома",
        "Мой плейлист для нашей ночи",
        "Доведу тебя рукой, а взамен ничего",
        "Сеанс мастурбации для одного зрителя",
        "Пульт от моей игрушки на целый вечер",
        "Одно «кончай» в любой момент по твоему выбору",
        "Час твоего уединения: не постучу и не спрошу",
        "Урок: ты учишь мою руку, пока я не сдам экзамен",
    ]

    static let teases = [
        "Я думаю о тебе и о том, что сделаю вечером",
        "Я сегодня ещё не трогал(а) себя. Берегу для тебя",
        "Сегодня ночью ты в моей власти",
        "Не могу перестать вспоминать нашу прошлую ночь",
        "Приходи домой пораньше. Я жду",
        "У меня для тебя сюрприз. Подсказка: он кружевной",
        "Хочу тебя. Прямо сейчас. Но придётся подождать до вечера",
        "Вечером — без телефона. Только ты и я",
        "Я придумал(а) кое-что новое. Узнаешь ночью",
        "Сегодня твоя очередь получать удовольствие",
        "Целую тебя туда, куда ты подумал(а)",
        "Свободен(на) вечером? Освободи и ночь",
        "Я сегодня очень непослушный(ая)",
        "Душ на двоих сегодня обязателен",
        "Сегодня можно всё. Ну, почти",
        "Хочу услышать, как ты произносишь моё имя",
        "Мне не хватает твоих рук",
        "Вечером сыграем. Ставки высокие 😈",
        "Ты знаешь, как на меня действуешь?",
        "Надень сегодня то, что я люблю",
        "Пишу тебе с одной мыслью — и это не работа",
        "Через пару часов ты будешь мой(моя)",
        "Сегодня медленно. Очень медленно",
        "Готовься: сегодня я веду",
        "Скучаю по твоей коже",
        "Хочу проснуться завтра без сил",
        "Секрет: я уже всё спланировал(а)",
        "Сегодня тебе нельзя трогать меня руками. Справишься?",
        "Вспомни нашу лучшую ночь. Сегодня будет лучше",
        "Я хочу услышать твою фантазию вечером",
        "Сделай вид, что не знаешь, что тебя ждёт",
        "Сегодня тебе завяжут глаза",
        "Свечи уже купил(а) 🕯️",
        "Ты — моё любимое отвлечение",
        "Хочу тебя до мурашек",
        "Не планируй ничего на ночь",
        "Сегодня я твой подарок",
        "Скажу одно слово: массаж",
        "Мне нравится, как ты целуешь мою шею",
        "До вечера ещё долго, а я уже думаю о тебе",
        "Сегодня я без белья. Просто чтобы ты знал(а)",
        "Я выбрал(а) позу на вечер. Догадаешься?",
        "Вечером начну с твоей шеи",
        "Закрой глаза и представь мои губы. Вечером будет лучше",
        "Меня сегодня заводит всё, что напоминает о тебе",
        "Я помню, как ты дышишь, когда тебе хорошо",
        "У тебя три часа, чтобы придумать, что сделать со мной",
        "Сегодня я буду громким(ой). Предупреди соседей 😏",
        "Сегодня музыку выбираю я. И всё остальное тоже",
        "Я уже согрел(а) масло 😏",
        "Пока ты работаешь, я думаю о твоих руках",
        "Сегодня проверим, сколько ты продержишься",
        "Приходи — и не включай свет",
        "Ты сегодня моё главное желание",
        "Я нашёл(нашла) новое место в квартире. Покажу вечером",
        "Мне не хватает твоего веса на мне",
        "Сегодня я выбираю, где. Подсказка: не спальня",
        "Хочу, чтобы ты прижал(а) меня к себе и не отпускал(а)",
        "Мысли о тебе мешают работать. Это твоя вина",
        "Вечером не будет ни одной закрытой двери",
        "Моя рука уже под одеялом. Угадай, о ком я думаю",
        "Тебе сегодня нельзя трогать себя. Проверю вечером",
        "Только что остановил(а) себя за секунду до. Это из-за тебя",
        "Вечером покажу, чем я занимаюсь, когда тебя нет",
        "Сегодня работают только руки. Разомни пальцы 😏",
    ]

    /// Задание и время в секундах.
    static let timers: [(String, Int)] = [
        ("Только поцелуи. Руки за спиной", 120),
        ("Медленный массаж плеч и шеи", 300),
        ("Смотрите друг другу в глаза и не смейтесь", 60),
        ("Целуй шею — и никуда больше", 90),
        ("Раздевай партнёра — но очень медленно", 180),
        ("Глаза закрыты, угадывай, где тебя целуют", 120),
        ("Массаж ступней", 240),
        ("Шепчи на ухо всё, что хочешь сделать", 90),
        ("Касайся только кончиками пальцев", 150),
        ("Медленный танец в обнимку", 180),
        ("Целуйтесь, не касаясь друг друга руками", 120),
        ("Партнёр лежит, ты делаешь, что хочешь (без раздевания)", 180),
        ("Поцелуи от шеи к животу и обратно", 150),
        ("Массаж спины с маслом", 300),
        ("Только дыхание и лёгкие касания губами", 90),
        ("Говорите комплименты по очереди без пауз", 60),
        ("Ласкай партнёра через одежду", 120),
        ("Обнимайтесь голыми и не делайте больше ничего", 180),
        ("Дразни, но не давай себя поцеловать", 90),
        ("Целуй каждый палец партнёра", 60),
        ("Поменяйтесь: теперь ведёт другой", 180),
        ("Массаж головы и затылка", 180),
        ("Поцелуи только в губы — медленно и глубоко", 120),
        ("Лёд: проведи кубиком по коже партнёра", 90),
        ("Всё, что захочет партнёр, — но без слов", 300),
    ]

    /// Места на силуэте (вид спереди). x — доля ширины, y — доля высоты (силуэт 1:2).
    static let zones: [(name: String, x: CGFloat, y: CGFloat)] = [
        ("Ушко", 0.33, 0.06),
        ("Губы", 0.50, 0.095),
        ("Шея", 0.50, 0.165),
        ("Ключицы", 0.62, 0.20),
        ("Плечо", 0.30, 0.21),
        ("Грудь", 0.42, 0.28),
        ("Талия", 0.66, 0.36),
        ("Живот", 0.50, 0.40),
        ("Запястье", 0.17, 0.49),
        ("Самое интимное 😏", 0.50, 0.52),
        ("Пальцы", 0.86, 0.56),
        ("Внутренняя сторона бедра", 0.44, 0.60),
        ("Колено", 0.60, 0.74),
        ("Щиколотка", 0.38, 0.92),
    ]

    /// Расстояние между местами (высота силуэта вдвое больше ширины).
    static func distance(_ a: Int, _ b: Int) -> CGFloat {
        hypot(zones[a].x - zones[b].x, (zones[a].y - zones[b].y) * 2)
    }

    /// Насколько близко попытка к загаданному месту.
    static func heat(_ guess: Int, _ target: Int) -> (text: String, color: Color) {
        if guess == target { return ("Нашёл(ла)! 🎉", .green) }
        switch distance(guess, target) {
        case ..<0.2: return ("Обжигает 🔥🔥", .red)
        case ..<0.4: return ("Горячо 🔥", .orange)
        case ..<0.7: return ("Тепло", .yellow)
        default: return ("Холодно ❄️", .blue)
        }
    }

    static var teaseOfDay: Int { Int(Date.now.timeIntervalSince1970 / 86_400) % teases.count }

    static func check() {
        assert(zones.indices.allSatisfy { a in zones.indices.allSatisfy { b in a == b || distance(a, b) > 0.1 } })
        assert(heat(1, 1).text.hasPrefix("Нашёл") && heat(1, 2).color == .red && heat(0, 13).color == .blue)
        assert(Set(secretWishes).count == secretWishes.count && Set(coupons).count == coupons.count)
    }
}

// MARK: - Тайное совпадение

struct SecretGame: View {
    var body: some View {
        RoundGame(title: "Тайное совпадение", subtitle: "Видно только то, что хотите оба", icon: "eye.slash.fill",
                  section: "secret", kind: "secret", count: AdultMore.secretWishes.count, adult: true, matchTitle: "Хотите оба 🔥",
                  match: { n, m, p in m == "yes" && p == "yes" ? AdultMore.secretWishes[n] : nil }) { n, mine, partner, send in
            Text(AdultMore.secretWishes[n]).font(.title3.bold()).multilineTextAlignment(.center)
            ChoiceRow {
                choice("Хочу 🔥", picked: mine == "yes") { send("yes") }
                choice("Не сейчас", picked: mine == "no") { send("no") }
            }
            if mine == "yes" && partner == "yes" {
                verdict(true, yes: "Совпало! Вы оба хотите 💞", no: "")
            } else if mine != nil {
                Text("Ответ партнёра откроется, только если вы оба выберете «Хочу».")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        }
    }
}

// MARK: - Вспомни / Подробнее о фантазиях

struct RecallGame: View {
    var body: some View {
        RoundGame(title: "Вспомни", subtitle: "Ваши моменты. Ответ партнёра — после твоего", icon: "clock.arrow.circlepath",
                  section: "recall", kind: "recall", count: AdultMore.recall.count, adult: true) { n, mine, partner, send in
            TextAnswerCard(question: AdultMore.recall[n], mine: mine, partner: partner, send: send)
        }
    }
}

struct DreamGame: View {
    var body: some View {
        RoundGame(title: "Подробнее о фантазиях", subtitle: "Открытые вопросы. Ответ партнёра — после твоего", icon: "cloud.moon.fill",
                  section: "dream", kind: "dream", count: AdultMore.dreams.count, adult: true) { n, mine, partner, send in
            TextAnswerCard(question: AdultMore.dreams[n], mine: mine, partner: partner, send: send)
        }
    }
}

/// Вопрос с ответом текстом: ответ партнёра виден только после своего.
struct TextAnswerCard: View {
    let question: String
    let mine: String?
    let partner: String?
    let send: (String) -> Void
    @State private var text = ""
    @State private var editing = false

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 12) {
            Text(question).font(.title3.bold()).multilineTextAlignment(.center)
            if let mine, !editing {
                answer("Ты", mine)
                if let partner {
                    answer(Thoughts.pronoun, partner)
                } else {
                    Text("Ждём ответа: \(Thoughts.pronoun)").font(.subheadline).foregroundStyle(.secondary)
                }
                Button("Изменить ответ") { text = mine; editing = true }
                    .font(.footnote.weight(.semibold))
                    .frame(minHeight: 44)
            } else {
                TextField("Напиши ответ…", text: $text, axis: .vertical)
                    .lineLimit(3...6)
                    .cuteInput()
                Button {
                    send(String(trimmed.prefix(1000)))
                    editing = false
                } label: { Text("Ответить").wideButton() }
                .buttonStyle(CuteButtonStyle(filled: true))
                .disabled(trimmed.isEmpty)
                if mine == nil && partner != nil {
                    Text("\(Thoughts.pronoun) уже ответил(а). Ответь, чтобы увидеть 🙈")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
        }
    }

    private func answer(_ who: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: who).font(.caption.weight(.bold)).foregroundStyle(Color.love)
            Text(verbatim: text).font(.body)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Горячо — холодно

struct HotColdGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var picking = false
    @State private var confirmNew = false

    var body: some View {
        TurnScreen(title: "Горячо — холодно", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Горячо — холодно", subtitle: "Один загадывает место, второй ищет", icon: "thermometer.sun.fill")
                let game = TurnPlay.latest("play_hotcold", in: rows)
                if picking {
                    VStack(spacing: 12) {
                        Text("Нажми на место, которое загадываешь").font(.headline).multilineTextAlignment(.center)
                        BodyMap { zone in
                            picking = false
                            act($rows, $error) { try await TurnPlay.send("play_hotcold", title: String(zone)) }
                        }
                        Button("Отмена") { picking = false }.frame(minHeight: 44)
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                } else if let game {
                    board(game)
                } else {
                    EmptyState(icon: "hand.point.up.left.fill", text: "Загадай место на теле — партнёр будет искать касаниями, а приложение подскажет: горячо или холодно.")
                }
                if !picking {
                    Button {
                        // Свой незаконченный раунд партнёра не обрываем молча.
                        if let game, !found(game) { confirmNew = true } else { picking = true }
                    } label: {
                        Label(game == nil ? "Загадать место" : "Загадать новое", systemImage: "hand.point.up.left.fill").wideButton()
                    }
                    .buttonStyle(CuteButtonStyle(filled: game.map(found) ?? true))
                }
                ResetButton(section: "hotcold", label: "Очистить историю")
            }
        }
        .onAppear { AdultMore.check() }
        .confirmationDialog("Оборвать текущий раунд?", isPresented: $confirmNew, titleVisibility: .visible) {
            Button("Загадать новое", role: .destructive) { picking = true }
            Button("Отмена", role: .cancel) {}
        } message: {
            Text("Место ещё не нашли. Если загадать новое, этот раунд закончится.")
        }
    }

    private func guesses(_ game: PairSpace.Item) -> [Int] {
        TurnPlay.moves("play_hcguess", of: game, in: rows).compactMap { Int($0.title) }
    }

    private func found(_ game: PairSpace.Item) -> Bool {
        guesses(game).contains(Int(game.title) ?? -1)
    }

    @ViewBuilder private func board(_ game: PairSpace.Item) -> some View {
        let target = Int(game.title) ?? 0
        let tries = guesses(game)
        let done = tries.contains(target)
        let marks = Dictionary(tries.map { ($0, AdultMore.heat($0, target).color) }, uniquingKeysWith: { a, _ in a })
        VStack(spacing: 12) {
            if game.mine {
                Text(verbatim: "Ты загадал(а): \(AdultMore.zones[target].name)").font(.headline)
                BodyMap(marks: marks.merging([target: Color.love]) { a, _ in a })
                Text(verbatim: done ? "\(Thoughts.pronoun) нашёл(ла) за \(tries.count) \(Together.word(tries.count, "попытку", "попытки", "попыток")) 🎉"
                     : tries.isEmpty ? "Ждём, пока \(Thoughts.pronoun) начнёт искать" : "\(Thoughts.pronoun) ищет… попыток: \(tries.count)")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
            } else {
                if let last = tries.last {
                    let heat = AdultMore.heat(last, target)
                    let trend = tries.count > 1 && !done
                        ? (AdultMore.distance(last, target) < AdultMore.distance(tries[tries.count - 2], target) ? " · теплее" : " · холоднее") : ""
                    Text(verbatim: heat.text + trend).font(.title3.bold())
                        .padding(.horizontal, 16).padding(.vertical, 8)
                        .background(heat.color.opacity(0.2), in: Capsule())
                        .modifier(RiseIn())
                        .id(tries.count)
                } else {
                    Text(verbatim: "\(Thoughts.pronoun) загадал(а) место. Нажимай на точки!").font(.headline).multilineTextAlignment(.center)
                }
                BodyMap(marks: marks, tap: done ? nil : { zone in
                    act($rows, $error) { try await TurnPlay.send("play_hcguess", title: String(zone), body: game.id.uuidString) }
                })
                if done {
                    Text(verbatim: "Место: \(AdultMore.zones[target].name). Теперь твоя очередь загадывать!")
                        .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                } else if !tries.isEmpty {
                    Text(verbatim: "Попыток: \(tries.count)").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .card()
    }
}

/// Простой силуэт с точками-местами. tap == nil — только показ.
struct BodyMap: View {
    var marks: [Int: Color] = [:]
    var tap: ((Int) -> Void)?

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                silhouette(w, h)
                ForEach(AdultMore.zones.indices, id: \.self) { i in
                    Button { tap?(i) } label: {
                        Circle().fill(marks[i] ?? Color.love.opacity(0.35))
                            .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 2))
                            .frame(width: 22, height: 22)
                            .frame(width: 40, height: 40)
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .allowsHitTesting(tap != nil)
                    .accessibilityLabel(AdultMore.zones[i].name)
                    .position(x: AdultMore.zones[i].x * w, y: AdultMore.zones[i].y * h)
                }
            }
        }
        .aspectRatio(0.5, contentMode: .fit)
        .frame(maxWidth: 280)
        .frame(maxWidth: .infinity)
    }

    private func silhouette(_ w: CGFloat, _ h: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: CGPoint(x: 0.30 * w, y: 0.19 * h)); p.addLine(to: CGPoint(x: 0.16 * w, y: 0.52 * h))
                p.move(to: CGPoint(x: 0.70 * w, y: 0.19 * h)); p.addLine(to: CGPoint(x: 0.85 * w, y: 0.55 * h))
            }
            .stroke(Color.love, style: StrokeStyle(lineWidth: 0.1 * w, lineCap: .round))
            Path { p in
                p.move(to: CGPoint(x: 0.41 * w, y: 0.5 * h)); p.addLine(to: CGPoint(x: 0.38 * w, y: 0.95 * h))
                p.move(to: CGPoint(x: 0.59 * w, y: 0.5 * h)); p.addLine(to: CGPoint(x: 0.62 * w, y: 0.95 * h))
            }
            .stroke(Color.love, style: StrokeStyle(lineWidth: 0.16 * w, lineCap: .round))
            RoundedRectangle(cornerRadius: 0.1 * w, style: .continuous).fill(Color.love)
                .frame(width: 0.42 * w, height: 0.36 * h).position(x: 0.5 * w, y: 0.34 * h)
            Capsule().fill(Color.love).frame(width: 0.1 * w, height: 0.06 * h).position(x: 0.5 * w, y: 0.15 * h)
            Ellipse().fill(Color.love).frame(width: 0.26 * w, height: 0.13 * h).position(x: 0.5 * w, y: 0.075 * h)
        }
        .compositingGroup()
        .opacity(0.16)
        .accessibilityHidden(true)
    }
}

// MARK: - Купоны

struct CouponGame: View {
    @State private var rows: [PairSpace.Item] = []
    @State private var error: String?
    @State private var giving = false
    @State private var using: PairSpace.Item?

    var body: some View {
        TurnScreen(title: "Купоны", rows: $rows, error: $error) {
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                GameHeader(title: "Купоны", subtitle: "Подари — партнёр погасит, когда захочет", icon: "ticket.fill")
                Button { giving = true } label: { Label("Подарить купон", systemImage: "gift.fill").wideButton() }
                    .buttonStyle(CuteButtonStyle(filled: true))
                let coupons = TurnPlay.games("play_coupon", in: rows).sorted { $0.created_ms > $1.created_ms }
                let used = Set(rows.filter { $0.kind == "play_couponuse" }.map(\.body))
                if coupons.isEmpty {
                    EmptyState(icon: "ticket", text: "Купонов пока нет. Подари первый!")
                }
                let forMe = coupons.filter { !$0.mine }
                let fromMe = coupons.filter(\.mine)
                if !forMe.isEmpty { list("Твои купоны", forMe, used: used, canUse: true) }
                if !fromMe.isEmpty { list("Ты подарил(а)", fromMe, used: used, canUse: false) }
                ResetButton(section: "coupon", label: "Очистить купоны")
            }
        }
        .onAppear { Store.defaults.set(Date.now.timeIntervalSince1970 * 1000, forKey: GameStatus.seenCoupons) }
        .onDisappear { Store.defaults.set(Date.now.timeIntervalSince1970 * 1000, forKey: GameStatus.seenCoupons) }
        .sheet(isPresented: $giving) {
            CouponSheet { text in
                act($rows, $error) { try await TurnPlay.send("play_coupon", title: String(text.prefix(1000))) }
            }
        }
        .confirmationDialog("Погасить купон?", isPresented: Binding(get: { using != nil }, set: { if !$0 { using = nil } }),
                            titleVisibility: .visible, presenting: using) { item in
            Button("Погасить") {
                act($rows, $error) { try await TurnPlay.send("play_couponuse", title: "used", body: item.id.uuidString) }
            }
            Button("Отмена", role: .cancel) {}
        } message: { item in
            Text(verbatim: "«\(item.title)» — партнёр увидит, что ты хочешь его сейчас.")
        }
    }

    private func list(_ title: String, _ items: [PairSpace.Item], used: Set<String>, canUse: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            ForEach(items) { item in
                let done = used.contains(item.id.uuidString)
                HStack(spacing: 12) {
                    Image(systemName: done ? "checkmark.seal.fill" : "ticket.fill")
                        .font(.title3).foregroundStyle(done ? Color.secondary : Color.love)
                    Text(verbatim: item.title).font(.subheadline.weight(.semibold))
                        .strikethrough(done)
                        .foregroundStyle(done ? Color.secondary : Color.primary)
                    Spacer(minLength: 0)
                    if done {
                        Text("Погашен").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                    } else if canUse {
                        Button("Погасить") { using = item }
                            .font(.footnote.weight(.bold))
                            .buttonStyle(CuteButtonStyle(filled: true))
                    } else {
                        Text("Ждёт").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                    }
                }
                .frame(minHeight: 44)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

private struct CouponSheet: View {
    let give: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var own = ""

    private var trimmed: String { own.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            List {
                Section("Свой купон") {
                    TextField("Например: ужин, который готовлю я", text: $own)
                    Button("Подарить свой") { give(trimmed); dismiss() }.disabled(trimmed.isEmpty)
                }
                Section("Готовые") {
                    ForEach(AdultMore.coupons, id: \.self) { coupon in
                        Button { give(coupon); dismiss() } label: {
                            Label(coupon, systemImage: "ticket").foregroundStyle(Color.primary)
                        }
                    }
                }
            }
            .navigationTitle("Подарить купон")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } } }
        }
    }
}

// MARK: - Тизер дня

struct TeaseGame: View {
    @EnvironmentObject var store: Store
    @State private var offset = 0
    @State private var items: [PairSpace.Item] = []
    @State private var error: String?
    @State private var sent = false
    @State private var sending = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else if store.pair == nil {
                    PairInvite()
                } else {
                    GameHeader(title: "Тизер дня", subtitle: "Намёк, чтобы подогреть вечер", icon: "sparkles")
                    let text = AdultMore.teases[(AdultMore.teaseOfDay + offset) % AdultMore.teases.count]
                    VStack(spacing: 14) {
                        Text(offset == 0 ? "ТИЗЕР НА СЕГОДНЯ" : "ДРУГОЙ ВАРИАНТ").font(.caption.weight(.heavy)).opacity(0.85)
                        Text(text).font(.title3.bold()).multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.white)
                    .padding(18)
                    .frame(maxWidth: .infinity)
                    .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    Button { send(text) } label: {
                        Label(sent ? "Отправлено" : "Отправить", systemImage: sent ? "checkmark" : "paperplane.fill").wideButton()
                    }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(sent || sending)
                    Button { offset += 1; sent = false } label: {
                        Label("Другой тизер", systemImage: "arrow.triangle.2.circlepath").wideButton()
                    }
                    .buttonStyle(CuteButtonStyle())
                    Text("Партнёр увидит тизер во «Входящих», а если приложение открыто — сразу баннером.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    if !items.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Недавние тизеры").font(.headline)
                            ForEach(items.prefix(15)) { row in
                                HStack(alignment: .top) {
                                    Text(verbatim: row.mine ? "Ты:" : (row.name.isEmpty ? "Партнёр:" : row.name + ":"))
                                        .font(.subheadline.weight(.bold)).foregroundStyle(Color.love)
                                    Text(verbatim: row.title).font(.subheadline)
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    }
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Тизер дня")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: store.pair) { await load() }
        .refreshable { await load() }
        .modifier(Sender(error: $error))
        .onAppear { Store.defaults.set(Date.now.timeIntervalSince1970 * 1000, forKey: GameStatus.seenTease) }
        .onDisappear { Store.defaults.set(Date.now.timeIntervalSince1970 * 1000, forKey: GameStatus.seenTease) }
    }

    private func load() async {
        guard let pair = store.pair, let list = try? await PairSpace.list("feel", pair: pair) else { return }
        items = list.filter { $0.kind == "feel_tease" }.sorted { $0.created_ms > $1.created_ms }
    }

    private func send(_ text: String) {
        sending = true
        Task {
            defer { sending = false }
            do {
                try await PairSpace.send("feel_tease", title: text, pair: store.pair)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                sent = true
                await load()
            } catch {
                Oops.retry = { send(text) }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Таймер

struct TimerGame: View {
    @State private var index = Int.random(in: 0..<AdultMore.timers.count)
    @State private var left = 0
    @State private var running = false
    @State private var finished = false
    @State private var ticker: Task<Void, Never>?

    private var task: (String, Int) { AdultMore.timers[index] }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "Таймер", subtitle: "Задание на время — до вибрации", icon: "timer")
                    VStack(spacing: 18) {
                        Text(task.0).font(.title3.bold()).multilineTextAlignment(.center)
                        ZStack {
                            Circle().stroke(Color.white.opacity(0.25), lineWidth: 10)
                            Circle()
                                .trim(from: 0, to: progress)
                                .stroke(Color.white, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                                .animation(.linear(duration: 1), value: left)
                            Text(verbatim: finished ? "Время!" : clock(left > 0 ? left : task.1))
                                .font(.system(size: 44, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .contentTransition(.numericText(countsDown: true))
                        }
                        .frame(width: 180, height: 180)
                    }
                    .foregroundStyle(.white)
                    .padding(20)
                    .frame(maxWidth: .infinity)
                    .background(Theme.current.gradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    if running {
                        Button { pause() } label: { Label("Пауза", systemImage: "pause.fill").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                    } else {
                        Button { start() } label: {
                            Label(left > 0 ? "Продолжить" : "Старт", systemImage: "play.fill").wideButton()
                        }
                        .buttonStyle(CuteButtonStyle(filled: true))
                        if left > 0 {
                            Button { reset() } label: { Label("Сначала", systemImage: "arrow.counterclockwise").wideButton() }
                                .buttonStyle(CuteButtonStyle())
                        }
                    }
                    Button { next() } label: { Label("Другое задание", systemImage: "shuffle").wideButton() }
                        .buttonStyle(CuteButtonStyle())
                        .disabled(running)
                    Text("Таймер идёт только на этом телефоне. Когда время выйдет, телефон завибрирует.")
                        .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Таймер")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { pause() }
    }

    private var progress: CGFloat {
        if finished { return 0 }
        return left > 0 ? CGFloat(left) / CGFloat(task.1) : 1
    }

    private func clock(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }

    private func start() {
        if left == 0 { left = task.1 }
        finished = false
        running = true
        UIApplication.shared.isIdleTimerDisabled = true
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        ticker = Task {
            while left > 0 {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { return }
                left -= 1
            }
            finish()
        }
    }

    private func pause() {
        ticker?.cancel()
        ticker = nil
        running = false
        UIApplication.shared.isIdleTimerDisabled = false
    }

    private func reset() {
        pause()
        left = 0
        finished = false
    }

    private func next() {
        reset()
        if AdultMore.timers.count > 1 {
            var n = index
            while n == index { n = Int.random(in: 0..<AdultMore.timers.count) }
            index = n
        }
    }

    private func finish() {
        pause()
        finished = true
        Task {
            let haptic = UIImpactFeedbackGenerator(style: .heavy)
            for _ in 0..<5 {
                haptic.impactOccurred()
                try? await Task.sleep(for: .milliseconds(250))
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}
