import SwiftUI

/// «Входящие»: всё, что прислал партнёр, одной лентой. Новое — то, что пришло после последнего просмотра.
enum Inbox {
    struct Event: Identifiable {
        let id: String
        let icon: String
        let text: String
        let date: Date
        let tab: Int  // куда вести по нажатию
    }

    private static let d = Store.defaults
    private static let seenKey = "inbox.seen"

    static var seen: Date { Date(timeIntervalSince1970: d.double(forKey: seenKey)) }
    static func markSeen() { d.set(Date.now.timeIntervalSince1970, forKey: seenKey) }

    static func load() async -> [Event] {
        guard let pair = d.string(forKey: "pair"), UUID(uuidString: pair) != nil else { return [] }
        async let signal = try? PairSpace.list("signal", pair: pair)
        async let feel = try? PairSpace.list("feel", pair: pair)
        async let play = try? PairSpace.list("play", pair: pair)
        async let dates = try? PairSpace.list("date", pair: pair)
        async let memory = try? PairSpace.list("memory", pair: pair)
        async let plan = try? PairSpace.list("plan", pair: pair)
        async let gift = try? PairSpace.list("gift", pair: pair)
        async let answers = try? Questions.load()
        let (s, f, p, m, a) = await (signal ?? [], feel ?? [], play ?? [], memory ?? [], answers ?? [])
        let (dt, pl, gf) = await (dates ?? [], plan ?? [], gift ?? [])
        guard d.string(forKey: "pair") == pair else { return [] }

        var events: [Event] = []
        func add(_ item: PairSpace.Item, _ icon: String, _ text: String, tab: Int) {
            events.append(Event(id: item.id.uuidString + "\(item.created_ms)", icon: icon, text: text, date: item.arrival > item.date ? item.arrival : item.date, tab: tab))
        }
        func who(_ item: PairSpace.Item) -> String { item.name.isEmpty ? "Партнёр" : item.name }

        for item in s where !item.mine {
            switch item.kind {
            case "signal_voice": add(item, "waveform", "\(who(item)) прислал(а) голосовое", tab: 4)
            case "signal_openwhen": add(item, "envelope.open.fill", "Письмо: «\(item.title)»", tab: 4)
            case "signal_secret": add(item, "lock.fill", "\(who(item)) прислал(а) секретное послание", tab: 4)
            case "signal_photo": add(item, "photo", "\(who(item)) прислал(а) фото", tab: 4)
            case "signal_drawing": add(item, "scribble", "\(who(item)) прислал(а) рисунок", tab: 4)
            case "signal_letter": add(item, "envelope.fill", "\(who(item)) прислал(а) записку", tab: 4)
            default: break
            }
        }
        for item in f where !item.mine {
            if item.kind == "feel_compliment" { add(item, "heart.text.square.fill", "Комплимент: «\(item.title)»", tab: 1) }
            if item.kind == "feel_flirt" { add(item, "flame.fill", "Флирт: «\(item.title)»", tab: 2) }
            if item.kind == "feel_tease" { add(item, "sparkles", "Тизер: «\(item.title)»", tab: 2) }
            if item.kind == "feel_support" { add(item, "hands.and.sparkles.fill", "\(who(item)) просит поддержки 🫂", tab: 1) }
        }
        // Ответы в играх не раскрываем: только факт ответа.
        for item in p where !item.mine && item.detail != "adult" {
            switch item.kind {
            case "play_sketch": add(item, "pencil.and.scribble", "\(who(item)) нарисовал(а) загадку — угадай!", tab: 2)
            case "play_try": add(item, "pencil.and.scribble", "\(who(item)) пробует угадать твой рисунок", tab: 2)
            case "play_truth": add(item, "quote.bubble.fill", "\(who(item)) ответил(а) на правду: «\(item.title)»", tab: 2)
            case "play_dare": add(item, "flame.fill", "\(who(item)) выполнил(а) действие: «\(item.title)»", tab: 2)
            case "play_xo": add(item, "number", "\(who(item)) зовёт в крестики-нолики", tab: 2)
            case "play_four": add(item, "circle.grid.3x3.fill", "\(who(item)) зовёт в «Четыре в ряд»", tab: 2)
            case "play_sea", "play_seax": add(item, "scope", "\(who(item)) зовёт в морской бой", tab: 2)
            case "play_seaxpeek": add(item, "eye.fill", "\(who(item)) подглядывал(а) за твоими кораблями 👀", tab: 2)
            case "play_quiz": add(item, "brain.head.profile", "Новый вопрос викторины: «\(item.title)»", tab: 2)
            case "play_hotcold": add(item, "thermometer.sun.fill", "\(who(item)) загадал(а) место — найди!", tab: 2)
            case "play_hcguess": add(item, "thermometer.sun.fill", "\(who(item)) ищет загаданное место", tab: 2)
            case "play_coupon": add(item, "ticket.fill", "\(who(item)) подарил(а) купон: «\(item.title)»", tab: 2)
            case "play_couponuse": add(item, "ticket.fill", "\(who(item)) хочет погасить купон 😏", tab: 2)
            case "play_dice": add(item, "dice.fill", "\(who(item)) бросил(а) кубики: \(item.title)", tab: 2)
            case "play_xomove", "play_fourmove", "play_seaboard", "play_seashot", "play_seaxboard", "play_seaxshot", "play_quizans", "play_round": break
            case "play_verdict": add(item, "checkmark.seal.fill", item.title == "yes" ? "Рисунок угадан верно ✅" : "Ответ к рисунку неверный ❌", tab: 2)
            case "play_want": add(item, "heart.fill", "«Хочу тебя»: \(item.title)/10", tab: 2)
            case "play_diary": add(item, "book.closed.fill", "\(who(item)) записал(а) ночь в дневник", tab: 2)
            default: add(item, "gamecontroller.fill", "\(who(item)) ответил(а) в «Играх»", tab: 2)
            }
        }
        for item in dt where !item.mine {
            switch item.kind {
            case "date_invite": add(item, "envelope.open.fill", "Приглашение на свидание: \(item.title)", tab: 1)
            case "date_answer": add(item, "calendar.badge.checkmark", item.title == "yes" ? "Ответ на приглашение: «Да!» 💗" : "Просит перенести свидание", tab: 1)
            case "date_done": add(item, "heart.circle.fill", "Свидание в альбоме: \(item.title)", tab: 3)
            case "date_idea": add(item, "lightbulb.fill", "Новая идея свидания: \(item.title)", tab: 1)
            default: break
            }
        }
        // Совпадения «Хочу с тобой»: чужие лайки без пары не показываем.
        let myLikes = Dictionary(dt.filter { $0.kind == "date_like" && $0.mine && $0.title == "yes" }.map { ($0.detail, $0) }, uniquingKeysWith: { a, _ in a })
        for item in dt where item.kind == "date_like" && !item.mine && item.title == "yes" {
            guard let own = myLikes[item.detail], let idea = Dates.idea(item.detail) else { continue }
            let later = own.created_ms > item.created_ms ? own : item
            add(later, "sparkles", "Совпало: \(idea.title)", tab: 1)
        }
        for item in m where !item.mine {
            switch item.kind {
            case "memory_photo": add(item, "photo.stack.fill", item.title.isEmpty ? "Новое воспоминание" : "Воспоминание: \(item.title)", tab: 3)
            case "memory_capsule": add(item, "hourglass", "Открылась капсула времени: «\(item.title)»", tab: 3)
            case "memory_place": add(item, "mappin.circle.fill", "Новое место на карте: \(item.title)", tab: 3)
            case "memory_song": add(item, "music.note", "Новая песня в плейлисте: \(item.title)", tab: 3)
            case "memory_first": add(item, "sparkles", "Новый «первый раз»: \(item.title)", tab: 3)
            default: break
            }
        }
        // «Куплю» к своим желаниям не показываем — это сюрприз.
        for item in gf where !item.mine && item.kind == "gift_wish" {
            add(item, "gift.fill", "Новое желание в подарках: \(item.title)", tab: 3)
        }
        for item in pl where !item.mine && item.kind.hasPrefix("plan_") {
            if item.kind == "plan_promise" {
                add(item, "hand.raised.fingers.spread.fill", "Новая договорённость: \(item.title)", tab: 3)
            } else if item.kind == "plan_watch" || item.kind == "plan_food" {
                add(item, item.kind == "plan_watch" ? "film.fill" : "fork.knife", "В «Что посмотреть / поесть»: \(item.title)", tab: 1)
            } else if item.kind == "plan_like" {
                continue
            } else {
                add(item, "checklist", "Новый план: \(item.title)", tab: 3)
            }
        }
        let day = Store.key(.now)
        if a.contains(where: { $0.from_role == Thoughts.partnerRole && !($0.body ?? "").isEmpty }) {
            // У ответа нет времени: запоминаем, когда впервые увидели.
            let key = "inbox.question.\(day)"
            if d.object(forKey: key) == nil { d.set(Date.now.timeIntervalSince1970, forKey: key) }
            events.append(Event(id: "q.\(day)", icon: "questionmark.bubble.fill", text: "Ответ на вопрос дня",
                                date: Date(timeIntervalSince1970: d.double(forKey: key)), tab: 1))
        }
        return Array(events.sorted { $0.date > $1.date }.prefix(80))
    }
}

struct InboxView: View {
    let events: [Inbox.Event]
    let seen: Date
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 10) {
                    if events.isEmpty {
                        Text("Пока пусто. Здесь появится всё, что пришлёт партнёр 💌")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity).card()
                    }
                    ForEach(events) { event in
                        Button {
                            store.openTab = event.tab
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: event.icon).font(.title3).foregroundStyle(Color.love)
                                    .frame(width: 40, height: 40)
                                    .background(Color.love.opacity(0.12), in: Circle())
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(verbatim: event.text).font(.subheadline.weight(.semibold))
                                        .multilineTextAlignment(.leading).lineLimit(3)
                                    Text(event.date, format: .relative(presentation: .named)).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 0)
                                if event.date > seen { Circle().fill(Color.love).frame(width: 10, height: 10).accessibilityLabel("Новое") }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(CuteButtonStyle())
                    }
                }
                .padding()
            }
            .themed()
            .navigationTitle("Входящие")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Готово") { dismiss() } }
        }
        .tint(.love)
    }
}
