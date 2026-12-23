import SwiftUI

/// v29: «Без стеснения», «Ассоциации», «Крокодил», «Раздевающий квиз», «Горячая записка».
/// pair_space: ответы Games (`wild.<n>`, `assoc.<n>`), согласие `wild.ready` (play_ready),
/// горячая записка — обычное послание `signal_letter` с заголовком «🔥 Горячая записка».
enum MoreGames {
    /// Самые откровенные вопросы: открываются, только когда оба нажали «Готов(а)».
    static let wild = [
        "Опиши свой самый горячий сон обо мне — с подробностями.",
        "Какую фразу ты хочешь услышать от меня в постели?",
        "Где самое рискованное место, где ты хотел(а) бы заняться со мной сексом?",
        "Что тебя заводит, но ты стеснялся(лась) мне сказать?",
        "Опиши движение за движением, как ты мастурбируешь.",
        "Опиши, как бы ты раздел(а) меня, если бы у нас было десять минут.",
        "Что ты делаешь, когда думаешь обо мне один(одна) ночью?",
        "Опиши свой оргазм от собственной руки так, чтобы я его почувствовал(а).",
        "Куда ты хочешь, чтобы я кончил(а), пока ты ласкаешь себя?",
        "Расскажи свою самую стыдную фантазию — я не буду смеяться.",
        "Как ты хочешь, чтобы я тебя довёл(а) до конца в следующий раз?",
        "Что бы ты сделал(а) со мной, если бы я был(а) связан(а) и не мог(ла) сопротивляться?",
        "Какой самый грязный текст ты бы мне отправил(а) прямо сейчас?",
        "Как ты хочешь, чтобы я тебя будил(а) — опиши по шагам.",
        "Чего ты хочешь от меня, но боишься, что это слишком?",
        "Опиши идеальный оральный секс для тебя.",
        "Где на тебе есть место, от касания к которому ты теряешь контроль?",
        "Хочешь, чтобы я командовал(а) тобой всю ночь? Какие приказы ты бы выполнил(а)?",
        "Что самое грязное ты делал(а) наедине с собой?",
        "Что ты хочешь попробовать со мной, чего никогда не пробовал(а) ни с кем?",
        "Опиши, что ты сделаешь со мной в первые пять минут нашей следующей встречи.",
        "Какую позу ты хочешь, чтобы я тебе предложил(а) без слов?",
        "Какое видео со мной ты бы хотел(а) иметь только для себя?",
        "Что тебя возбуждает в том, как я кончаю?",
        "Где бы ты хотел(а), чтобы я оставил(а) следы — и какие?",
        "Какую игрушку ты хочешь, чтобы я использовал(а) на тебе?",
        "Что тебе хочется сказать мне во время секса, но ты сдерживаешься?",
        "Опиши нашу самую дикую ночь, которой ещё не было.",
        "Как долго ты готов(а) терпеть, если я буду дразнить и не давать кончить?",
        "Что ты хочешь, чтобы я прислал(а) тебе сегодня перед сном?",
        "Опиши, как ты хочешь, чтобы я тебя ласкал(а) пальцами — медленно, по шагам.",
        "Что ты чувствуешь в момент, когда мы соединяемся, — опиши словами.",
        "Каким должен быть мой поцелуй после работы, чтобы ты забыл(а) про ужин?",
        "Что тебе хочется сделать со мной, пока я лежу лицом в подушку?",
        "Что ты хочешь, чтобы я сделал(а), если ты разбудишь меня среди ночи?",
        "Что ты хочешь, чтобы я сделал(а) с тобой, когда ты на четвереньках?",
        "Какое самое откровенное место на моём теле ты хочешь рассмотреть при ярком свете?",
        "Как ты хочешь, чтобы я тебя раздевал(а), если мы оба очень торопимся?",
        "Что тебя заводит в том, как я двигаюсь сверху?",
        "Опиши самый грязный сценарий утра со мной.",
        "О чём ты подумаешь, если я пришлю фото без лица — только тело?",
        "Как сильно и где ты хочешь, чтобы я тебя сжимал(а)?",
        "Чего ты хочешь от меня на кухне в два часа ночи?",
        "Что тебе хочется сделать со мной, когда на мне только носки? 😏",
        "Какую одну смелую вещь ты разрешишь мне сделать с тобой сегодня?",
        "Какие слова ты хочешь слышать, пока моя рука не даёт тебе кончить?",
        "Что ты вводишь в поиск, когда хочешь ласкать себя?",
        "Опиши, как ты просишь меня разрешить тебе кончить.",
        "Как выглядят, звучат и пахнут твои руки сразу после мастурбации?",
        "Какой силы должен быть мой захват и где ровно, чтобы ты сорвался(лась)?",
        "Что ты сделаешь, если я привяжу твои руки и буду ласкать себя прямо перед тобой?",
        "Опиши, как ты хочешь, чтобы я ласкал(а) тебя сразу двумя руками.",
        "Сколько пальцев, где и в каком ритме — напиши точную формулу своего оргазма.",
        "Чего ты стыдишься в своей мастурбации, но от этого заводишься ещё сильнее?",
        "Хочешь попробовать вкус моих пальцев после того, как я ласкал(а) себя? Опиши.",
        "Как бы ты довёл(довела) меня рукой, если бы мы поспорили, что я продержусь?",
        "Опиши, что ты чувствуешь, когда рука уже не может остановиться.",
    ]

    /// Слова для «Ассоциаций».
    static let words = [
        "Море", "Поцелуй", "Зима", "Кофе", "Дом", "Ночь", "Путешествие", "Подарок", "Музыка", "Детство",
        "Свидание", "Утро", "Шоколад", "Звёзды", "Кино", "Дождь", "Счастье", "Огонь", "Кот", "Лето",
        "Свадьба", "Сон", "Танец", "Праздник", "Солнце", "Книга", "Цветы", "Тепло", "Смех", "Мечта",
        "Город", "Объятия", "Секрет", "Вкусно", "Лес", "Песня", "Тайна", "Нежность", "Фото", "Мы",
    ]

    /// Слова для «Крокодила»: показывать жестами, без слов.
    static let crocodile = [
        "Пингвин", "Зубная щётка", "Фотограф", "Жираф", "Пицца", "Самолёт", "Обнимашки", "Рыбалка", "Будильник", "Дирижёр",
        "Снеговик", "Утюг", "Серфинг", "Вампир", "Кенгуру", "Селфи", "Балерина", "Попкорн", "Лифт", "Шпион",
        "Велосипед", "Зонт", "Боксёр", "Медуза", "Свадьба", "Хирург", "Каток", "Йога", "Бабочка", "Пират",
        "Водопад", "Робот", "Повар", "Поцелуй", "Лошадь", "Космонавт", "Фокусник", "Гитара", "Пылесос", "Курица",
        "Мороженое", "Футбол", "Змея", "Дождь", "Скалолаз", "Обезьяна", "Принцесса", "Стиральная машина", "Ниндзя", "Кофеварка",
        "Сёрфер", "Дракон", "Фонтан", "Слон", "Парикмахер", "Летучая мышь", "Телефонный звонок", "Сноуборд", "Зомби", "Пожарный",
        "Медведь", "Кассир", "Барабанщик", "Рыба", "Ковбой", "Ёжик", "Кузнечик", "Оркестр", "Морской бой", "Ветер",
    ]

    /// Заготовки горячих записок: «…» заменяется твоими словами.
    static let hotTemplates = [
        "Сегодня вечером я хочу …",
        "Не могу перестать думать о том, как ты …",
        "Когда увидимся, первым делом я …",
        "Мне до сих пор жарко от того, как ты …",
        "Надень сегодня … — и не спрашивай зачем.",
        "У меня есть план на ночь: …",
        "Хочу, чтобы ты прямо сейчас представил(а), как я …",
        "Самое горячее, что я помню о нас, — это …",
        "Сегодня ты главный(ая). Приказывай: …",
        "Я соскучился(лась) по твоим …",
        "Угадай, что на мне сейчас надето: …",
        "Обещаю, что сегодня ночью я …",
        "Мне нравится, когда ты шепчешь …",
        "Хочу проснуться завтра от того, что ты …",
        "Если бы ты был(а) рядом, я бы уже …",
    ]

    /// Свой ответ «Ассоциаций» совпал с партнёром? Регистр, пробелы и «ё» не важны.
    static func same(_ a: String, _ b: String) -> Bool {
        func norm(_ s: String) -> String {
            s.lowercased().replacingOccurrences(of: "ё", with: "е")
                .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        }
        return !norm(a).isEmpty && norm(a) == norm(b)
    }

    static func check() {
        assert(same(" Ёлка!", "елка") && !same("кот", "кит") && !same("", ""))
        assert(hotTemplates.allSatisfy { $0.contains("…") })
    }
}

// MARK: - Без стеснения 🔥🔥

struct WildGame: View {
    @State private var version = 0
    @State private var busy = false
    @State private var error: String?

    private static func ready(_ answers: [String: String]) -> Bool { answers["wild.ready"] == "yes" }

    var body: some View {
        let _ = version
        if Games.adultUnlocked && Self.ready(Games.mine) && Self.ready(Games.partner) {
            RoundGame(title: "Без стеснения", subtitle: "Очень откровенно. Ответ партнёра — после твоего", icon: "flame.fill",
                      section: "wild", kind: "wild", count: MoreGames.wild.count, adult: true) { n, mine, partner, send in
                TextAnswerCard(question: MoreGames.wild[n], mine: mine, partner: partner, send: send)
            }
        } else {
            GameScreen(title: "Без стеснения", version: $version) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    VStack(spacing: 12) {
                        Text("🔥🔥").font(.system(size: 44))
                        Text("Здесь самые откровенные вопросы").font(.headline).multilineTextAlignment(.center)
                        Text("Раздел откроется, когда вы оба нажмёте «Я готов(а)». Отвечать можно не на всё — листайте дальше.")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        if Self.ready(Games.mine) {
                            Text("Ты готов(а). Ждём: \(Thoughts.pronoun)").font(.subheadline.weight(.semibold)).foregroundStyle(Color.love)
                        } else {
                            if Self.ready(Games.partner) {
                                Text("\(Thoughts.pronoun) уже готов(а) 😏").font(.subheadline.weight(.semibold)).foregroundStyle(Color.love)
                            }
                            Button { agree() } label: { Text("Я готов(а)").wideButton() }
                                .buttonStyle(CuteButtonStyle(filled: true))
                                .disabled(busy)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                }
            }
            .modifier(Sender(error: $error))
        }
    }

    private func agree() {
        busy = true
        Task {
            defer { busy = false }
            do {
                try await Games.answer("ready", key: "wild.ready", value: "yes")
                version += 1
            } catch {
                Oops.retry = { agree() }
                self.error = Oops.text(error)
            }
        }
    }
}

// MARK: - Ассоциации

struct AssociationGame: View {
    var body: some View {
        RoundGame(title: "Ассоциации", subtitle: "Первое слово, что пришло в голову. Совпало — очко!", icon: "link",
                  section: "assoc", kind: "assoc", count: MoreGames.words.count, matchTitle: "Совпало у вас 💞",
                  match: { n, m, p in MoreGames.same(m, p) ? "\(MoreGames.words[n]) → \(m)" : nil }) { n, mine, partner, send in
            VStack(spacing: 12) {
                TextAnswerCard(question: "«\(MoreGames.words[n])»", mine: mine, partner: partner, send: send)
                if let mine, let partner {
                    verdict(MoreGames.same(mine, partner), yes: "Совпало! +1 💞", no: "Не совпало — бывает 🙂")
                }
            }
        }
    }
}

// MARK: - Крокодил (рядом)

struct CrocodileGame: View {
    @State private var order = MoreGames.crocodile.indices.shuffled()
    @State private var pos = 0
    @State private var shown = false
    @State private var left = 0
    @State private var score = 0
    @State private var skipped = 0

    private var word: String { MoreGames.crocodile[order[pos % order.count]] }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                GameHeader(title: "Крокодил", subtitle: "Один показывает слово жестами, другой угадывает. Говорить нельзя!", icon: "figure.wave")
                VStack(spacing: 14) {
                    if left > 0 {
                        Text("\(left)").font(.system(size: 56, weight: .heavy, design: .rounded))
                            .foregroundStyle(left <= 10 ? Color.red : Color.love)
                            .contentTransition(.numericText(countsDown: true))
                            .animation(.snappy, value: left)
                    }
                    if shown {
                        Text(verbatim: word).font(.largeTitle.bold()).multilineTextAlignment(.center)
                        Text("Показывай! Телефон держи так, чтобы партнёр не видел.").font(.footnote).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        HStack(spacing: 10) {
                            Button { next(guessed: false) } label: { Text("Пропустить").wideButton() }
                                .buttonStyle(CuteButtonStyle())
                            Button { next(guessed: true) } label: { Text("Угадали! 🎉").wideButton() }
                                .buttonStyle(CuteButtonStyle(filled: true))
                        }
                    } else {
                        Text(left == 0 && score + skipped > 0 ? "Время вышло! Угадано: \(score)" : "Готов(а) показывать?")
                            .font(.headline).multilineTextAlignment(.center)
                        Button { start() } label: { Label("Показать слово · 60 с", systemImage: "eye.fill").wideButton() }
                            .buttonStyle(CuteButtonStyle(filled: true))
                    }
                }
                .frame(maxWidth: .infinity)
                .card()
                Text("Угадано: \(score) · Пропущено: \(skipped)").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
            .padding()
        }
        .themed()
        .navigationTitle("Крокодил")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: shown) {
            while shown && left > 0 {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                left -= 1
            }
            if shown && left == 0 {
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
                shown = false
            }
        }
    }

    private func start() {
        score = 0; skipped = 0; left = 60; pos += 1; shown = true
    }

    private func next(guessed: Bool) {
        if guessed { score += 1; UIImpactFeedbackGenerator(style: .medium).impactOccurred() } else { skipped += 1 }
        pos += 1
    }
}

// MARK: - Раздевающий квиз (рядом, 18+)

/// Вопросы — те, на которые партнёр уже ответил про себя в «Угадай ответ» и «Угадай ответ — в постели».
/// Угадал — раздевается партнёр, ошибся — раздеваешься ты. Ничего не отправляет на сервер.
struct StripQuizGame: View {
    private struct Question { let guess: Games.Guess; let answer: Int }

    @State private var version = 0
    @State private var seed = Int.random(in: 0...Int.max)
    @State private var pos = 0
    @State private var picked: Int?
    @State private var me = 0
    @State private var them = 0

    private var questions: [Question] {
        [("hotguess", Games.hotGuesses), ("guess", Games.guesses)].flatMap { section, list in
            list.indices.compactMap { n -> Question? in
                guard let own = GuessCard.parse(Games.partner[Games.key(section, n)])?.own else { return nil }
                return Question(guess: list[n], answer: own)
            }
        }
    }

    var body: some View {
        GameScreen(title: "Раздевающий квиз", version: $version) {
            let _ = version
            if !Games.adultUnlocked {
                AdultGate()
            } else {
                let all = questions
                GameHeader(title: "Раздевающий квиз", subtitle: "Угадал(а) ответ партнёра — раздевается партнёр. Ошибся(лась) — снимаешь вещь ты.",
                           icon: "tshirt.fill")
                if all.isEmpty {
                    EmptyState(icon: "questionmark.bubble.fill",
                               text: "Пусть \(Thoughts.pronoun) сначала ответит про себя в «Угадай ответ» — оттуда возьмутся вопросы.")
                } else {
                    let q = all[current(all.count)]
                    VStack(spacing: 12) {
                        Text("Как ответил(а) \(Thoughts.pronoun)?").font(.caption.weight(.heavy)).foregroundStyle(.secondary)
                        Text(q.guess.question).font(.title3.bold()).multilineTextAlignment(.center)
                        ForEach(q.guess.options.indices, id: \.self) { o in
                            choice(q.guess.options[o], picked: picked == o || (picked != nil && o == q.answer)) { pick(o, answer: q.answer) }
                                .disabled(picked != nil)
                        }
                        if let picked {
                            verdict(picked == q.answer, yes: "Угадал(а)! Пусть \(Thoughts.pronoun) снимет одну вещь 😏",
                                    no: "Мимо! Снимай одну вещь 🙈")
                            Button { pos += 1; self.picked = nil } label: { Label("Следующий вопрос", systemImage: "chevron.right").wideButton() }
                                .buttonStyle(CuteButtonStyle(filled: true))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .card()
                    HStack {
                        Label("Ты снял(а): \(me)", systemImage: "person.fill")
                        Spacer()
                        Label("\(Thoughts.pronoun): \(them)", systemImage: "heart.fill")
                    }
                    .font(.subheadline.weight(.semibold))
                    .card()
                    Button { me = 0; them = 0; pos = 0; picked = nil; seed = Int.random(in: 0...Int.max) } label: {
                        Label("Начать заново", systemImage: "arrow.counterclockwise").font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary).frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    /// Случайный, но устойчивый порядок на эту игру (зерно — seed), без записи состояния во время отрисовки.
    private func current(_ count: Int) -> Int {
        func mix(_ i: Int) -> Int { var h = Hasher(); h.combine(seed); h.combine(i); return h.finalize() }
        return Array(0..<count).sorted { mix($0) < mix($1) }[pos % count]
    }

    private func pick(_ o: Int, answer: Int) {
        picked = o
        if o == answer { them += 1 } else { me += 1 }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }
}

// MARK: - Горячая записка (18+)

struct HotNoteGame: View {
    @EnvironmentObject private var store: Store
    @State private var template = 0
    @State private var text = ""
    @State private var busy = false
    @State private var sent = false
    @State private var error: String?

    private var filled: String {
        MoreGames.hotTemplates[template].replacingOccurrences(of: "…", with: text.trimmingCharacters(in: .whitespacesAndNewlines))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if !Games.adultUnlocked {
                    AdultGate()
                } else {
                    GameHeader(title: "Горячая записка", subtitle: "Выбери начало, допиши своё — уйдёт в «Послания» с 🔥", icon: "flame.fill")
                    CardSection("Начало") {
                        Picker("Начало", selection: $template) {
                            ForEach(MoreGames.hotTemplates.indices, id: \.self) { Text(MoreGames.hotTemplates[$0]).tag($0) }
                        }
                        .pickerStyle(.wheel)
                        .frame(height: 140)
                        Button { template = Int.random(in: MoreGames.hotTemplates.indices) } label: {
                            Label("Случайное", systemImage: "dice.fill").wideButton()
                        }
                        .buttonStyle(CuteButtonStyle())
                    }
                    CardSection("Твои слова вместо «…»") {
                        TextField("Например: раздеть тебя медленно", text: $text, axis: .vertical)
                            .lineLimit(2...5)
                            .cuteInput()
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Как увидит \(Thoughts.pronoun)").font(.caption.weight(.bold)).foregroundStyle(Color.love)
                        Text(verbatim: filled).font(.body)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                    Button { send() } label: {
                        Label(sent ? "Отправлено 💗" : "Отправить", systemImage: sent ? "checkmark" : "paperplane.fill").wideButton()
                    }
                    .buttonStyle(CuteButtonStyle(filled: true))
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || busy)
                }
            }
            .padding()
        }
        .themed()
        .navigationTitle("Горячая записка")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(Sender(error: $error))
    }

    private func send() {
        guard let pair = store.pair else { return }
        busy = true
        let message = filled
        Task {
            defer { busy = false }
            do {
                try await PairSpace.send("signal_letter", title: "🔥 Горячая записка", body: String(message.prefix(3000)), pair: pair)
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                text = ""
                sent = true
                try? await Task.sleep(for: .seconds(2))
                sent = false
            } catch {
                Oops.retry = { send() }
                self.error = Oops.text(error)
            }
        }
    }
}
