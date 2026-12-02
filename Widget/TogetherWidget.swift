import WidgetKit
import SwiftUI

struct Entry: TimelineEntry { let date: Date }

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> Entry { Entry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) { completion(Entry(date: .now)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        Task {
            await Thoughts.refresh()
            await Moods.refresh()
            await DayNotes.refresh()
            // Проверяем «думаю о тебе» раз в 15 минут (чаще iPhone всё равно не даст), счётчик — в полночь.
            let midnight = Calendar.current.startOfDay(for: .now.addingTimeInterval(86_400))
            let next = min(midnight, .now.addingTimeInterval(15 * 60))
            completion(Timeline(entries: [Entry(date: .now)], policy: .after(next)))
        }
    }
}

struct TogetherWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: Entry

    var body: some View {
        switch family {
        case .accessoryCircular, .accessoryRectangular, .accessoryInline:
            lockScreen.containerBackground(.clear, for: .widget)
        default:
            home
        }
    }

    // MARK: экран блокировки (iOS сам красит в цвет часов)

    @ViewBuilder private var lockScreen: some View {
        let start = Store.defaults.object(forKey: "start") as? Date
        let total = start.map { Together.parts(from: $0, to: entry.date).total }
        switch family {
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                VStack(spacing: 0) {
                    Image(systemName: "heart.fill").font(.caption2)
                    Text(total.map(String.init) ?? "?")
                        .font(.system(.title3, design: .rounded).bold())
                        .minimumScaleFactor(0.5)
                }
            }
        case .accessoryInline:
            if let total {
                Text("❤️ \(total) \(Together.word(total, "день", "дня", "дней")) вместе")
            } else {
                Text("❤️ Укажи дату в приложении")
            }
        default:   // прямоугольный
            VStack(alignment: .leading, spacing: 1) {
                if let total {
                    Text("❤️ \(total) \(Together.word(total, "день", "дня", "дней")) вместе").font(.headline)
                } else {
                    Text("❤️ Укажи дату в приложении").font(.headline)
                }
                if let meeting = Feelings.meetingText(now: entry.date) {
                    Text("✈️ До встречи: \(meeting)")
                }
                if let mood = Moods.today(Thoughts.partnerRole, now: entry.date) {
                    Text("\(Thoughts.pronoun): \(mood.emoji) \(mood.text(for: Thoughts.partnerRole))")
                }
                if let thought = Thoughts.recent(now: entry.date) {
                    Text("\(Thoughts.title) в ") + Text(thought, style: .time)
                } else if let start {
                    let m = Together.nextMilestone(from: start, now: entry.date)
                    Text("До «\(m.title)» — \(m.daysLeft) \(Together.word(m.daysLeft, "день", "дня", "дней"))")
                }
            }
            .font(.caption)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: главный экран

    private var home: some View {
        let start = Store.defaults.object(forKey: "start") as? Date
        return VStack(alignment: .leading, spacing: 2) {
            if let mood = Moods.today(Thoughts.partnerRole, now: entry.date) {
                Text("\(Thoughts.pronoun): \(mood.emoji) \(mood.text(for: Thoughts.partnerRole))")
                    .font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
            }
            if let thought = Thoughts.recent(now: entry.date) {
                Text(Thoughts.title).font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
                (Text("в ") + Text(thought, style: .time)).font(.caption2)
                    .padding(.bottom, 4)
            }
            if let start {
                let total = Together.parts(from: start, to: entry.date).total
                Text("❤️ вместе").font(.caption.bold())
                Text("\(total)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.5)
                Text(Together.word(total, "день", "дня", "дней")).font(.caption)
                let anniversary = Together.nextAnniversary(of: start, now: entry.date)
                Text(anniversary.daysLeft == 0 ? "💍 годовщина сегодня!" : "💍 годовщина через \(anniversary.daysLeft) д")
                    .font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7)
                if family == .systemMedium {
                    let info = [Feelings.status("partner")?.text(for: Thoughts.partnerRole),
                                Feelings.energy("partner", now: entry.date).map { "⚡️ \($0)/5" },
                                Feelings.distanceText.map { "📍 \($0)" }].compactMap { $0 }
                    if !info.isEmpty {
                        Text(verbatim: "\(Thoughts.pronoun): " + info.joined(separator: " · "))
                            .font(.caption2.bold()).lineLimit(1).minimumScaleFactor(0.7).padding(.top, 4)
                    }
                    if let note = DayNotes.today(Thoughts.partnerRole, now: entry.date) {
                        Text("✉️ «\(note)»").font(.caption2).lineLimit(2).padding(.top, 4)
                    }
                    // Ближайшее событие: круглая дата отношений или важная дата — что раньше.
                    let milestone = Together.nextMilestone(from: start, now: entry.date)
                    let m = ImportantDates.nearest(now: entry.date).flatMap { $0.daysLeft < milestone.daysLeft ? $0 : nil } ?? milestone
                    Text(verbatim: m.daysLeft == 0 ? "Сегодня: «\(m.title)» 🎉"
                         : "До «\(m.title)» — \(m.daysLeft) \(Together.word(m.daysLeft, "день", "дня", "дней"))")
                        .font(.caption2).padding(.top, 4)
                }
            } else if Store.groupDir == nil {
                // Подсказка для диагностики: подпись при установке потеряла App Group.
                Text("Виджет не видит данные приложения (App Group)").font(.caption)
            } else {
                Text("Открой приложение и укажи дату ❤️").font(.caption)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        .foregroundStyle(.white)
        .shadow(radius: 3)
        .containerBackground(for: .widget) {
            if let img = Store.widgetPhoto(now: entry.date) {
                Image(uiImage: img).resizable().scaledToFill()
                    .overlay(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
            } else {
                LinearGradient(colors: [Theme.current.accent, Theme.current.second], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
    }
}

struct TogetherWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "TogetherWidget", provider: Provider()) { TogetherWidgetView(entry: $0) }
            .configurationDisplayName("Мы вместе")
            .description("Сколько дней вы вместе и ваше фото")
            .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

/// Маленький виджет: сколько осталось до встречи.
struct MeetingWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MeetingWidget", provider: Provider()) { entry in
            VStack(alignment: .leading, spacing: 2) {
                Image(systemName: "airplane.departure").font(.title3)
                Spacer()
                Text("до встречи").font(.caption.bold())
                Text(verbatim: Feelings.meetingText(now: entry.date) ?? "—")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .lineLimit(1).minimumScaleFactor(0.5)
                if let date = Feelings.meeting, date > entry.date {
                    Text(date.formatted(.dateTime.day().month().hour().minute())).font(.caption2)
                } else {
                    Text("Назначь в приложении 💕").font(.caption2)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .containerBackground(for: .widget) {
                LinearGradient(colors: [Theme.current.accent, Theme.current.second], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .configurationDisplayName("До встречи")
        .description("Сколько осталось до вашей встречи")
        .supportedFamilies([.systemSmall])
    }
}
