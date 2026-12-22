import CoreLocation
import Foundation
import WidgetKit

/// Отправка и загрузка статуса, энергии, комплиментов, «нужна поддержка», встречи и места.
/// Всё хранится в pair_space: у каждого телефона одна запись каждого вида (перезаписывается).
extension Feelings {
    struct Alert: Equatable {
        let text: String
        let strong: Bool
    }

    private static func put(_ kind: String, title: String, body: String = "", detail: String = "") async throws {
        guard let pair = d.string(forKey: "pair") else {
            throw Cloud.Failure(errorDescription: "Сначала подключитесь друг к другу в окне «Пара».")
        }
        try await PairSpace.send(kind, title: title, body: body, detail: detail, id: PairSpace.slot(kind, in: pair), pair: pair)
    }

    static func setStatus(_ status: Status) async throws {
        try await put("feel_status", title: status.id)
        d.set(status.id, forKey: "feel.status.mine")
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func setEnergy(_ value: Int) async throws {
        try await put("feel_energy", title: String(value))
        d.set(value, forKey: "feel.energy.mine")
        d.set(Date.now, forKey: "feel.energyAt.mine")
    }

    static func sendCompliment(_ text: String) async throws {
        try await put("feel_compliment", title: String(text.prefix(1000)))
    }

    static func askSupport() async throws {
        try await put("feel_support", title: "support")
    }

    static func setMeeting(_ date: Date?) async throws {
        try await put("date_meeting", title: date.map { String(Int($0.timeIntervalSince1970)) } ?? "")
        if let date { d.set(date.timeIntervalSince1970, forKey: "meeting.date") } else { d.removeObject(forKey: "meeting.date") }
        d.set(Double(Date.now.timeIntervalSince1970 * 1000), forKey: "meeting.ms")
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Новое событие от партнёра, которое ещё не показывали. Первый запуск старое не выдаёт за новое.
    private static func fresh(_ item: PairSpace.Item, _ key: String) -> Bool {
        let seen = d.double(forKey: key)
        guard Double(item.created_ms) > seen else { return false }
        d.set(Double(item.created_ms), forKey: key)
        return seen > 0 || Date.now.timeIntervalSince(item.date) < 120
    }

    /// Скачивает всё от партнёра. Возвращает баннер, если пришёл комплимент или просьба о поддержке.
    static func refresh() async -> Alert? {
        guard let pair = d.string(forKey: "pair"), UUID(uuidString: pair) != nil else { return nil }
        // «В сети»: пока приложение открыто, раз в 30 секунд отмечаемся.
        if Date.now.timeIntervalSince1970 - d.double(forKey: "near.onlineSentAt") > 30,
           (try? await put("near_online", title: "")) != nil {
            d.set(Date.now.timeIntervalSince1970, forKey: "near.onlineSentAt")
        }
        async let feel = try? PairSpace.list("feel", pair: pair)
        async let near = try? PairSpace.list("near", pair: pair)
        async let dates = try? PairSpace.list("date", pair: pair)
        let (f, n, m) = await (feel, near, dates)
        guard d.string(forKey: "pair") == pair else { return nil }
        var alert: Alert?
        for item in f ?? [] where !item.mine {
            switch item.kind {
            case "feel_status":
                d.set(item.title, forKey: "feel.status.partner")
            case "feel_energy":
                d.set(Int(item.title) ?? 0, forKey: "feel.energy.partner")
                d.set(item.date, forKey: "feel.energyAt.partner")
            case "feel_compliment":
                d.set(item.title, forKey: "feel.compliment.partner")
                if fresh(item, "feel.compliment.seen") { alert = Alert(text: "💌 \(Thoughts.pronoun): «\(item.title)»", strong: false) }
            case "feel_tease":
                d.set(max(d.double(forKey: GameStatus.partnerTease), Double(item.created_ms)), forKey: GameStatus.partnerTease)
                if fresh(item, "feel.tease.seen") { alert = Alert(text: "😏 \(Thoughts.pronoun): «\(item.title)»", strong: false) }
            case "feel_flirt":
                if fresh(item, "feel.flirt.seen") { alert = Alert(text: "🔥 \(Thoughts.pronoun): «\(item.title)»", strong: false) }
            case "feel_support":
                if fresh(item, "feel.support.seen") {
                    alert = Alert(text: "🫂 \(Thoughts.pronoun) просит поддержки", strong: true)
                }
            default: break
            }
        }
        // Встречу может назначить любой из вас: берём самую свежую запись.
        if let meeting = (m ?? []).filter({ $0.kind == "date_meeting" }).max(by: { $0.created_ms < $1.created_ms }),
           Double(meeting.created_ms) >= d.double(forKey: "meeting.ms") {
            if let t = Double(meeting.title), t > 0 { d.set(t, forKey: "meeting.date") } else { d.removeObject(forKey: "meeting.date") }
            d.set(Double(meeting.created_ms), forKey: "meeting.ms")
        }
        if let place = (n ?? []).first(where: { $0.kind == "near_location" && !$0.mine }) {
            d.set(place.title, forKey: "near.coords.partner")
            d.set(place.body, forKey: "near.city.partner")
            d.set(place.detail, forKey: "near.tz.partner")
        }
        if let online = (n ?? []).first(where: { $0.kind == "near_online" && !$0.mine }) {
            d.set(online.date.timeIntervalSince1970, forKey: "near.online.partner")
        }
        await refreshWeather()
        return alert
    }

    /// Партнёр в сети: отмечался меньше 75 секунд назад (отметка раз в 30 с, проверка раз в 8 с).
    static var partnerOnline: Bool {
        Date.now.timeIntervalSince1970 - d.double(forKey: "near.online.partner") < 75
    }

    // MARK: где мы

    /// Включить или выключить «Где мы». Выключение стирает моё место у партнёра.
    @MainActor static func setSharing(_ on: Bool) async throws {
        d.set(on, forKey: "near.enabled")
        if on {
            try await shareLocation(force: true)
        } else {
            d.removeObject(forKey: "near.coords.mine")
            try await put("near_location", title: "")
        }
    }

    /// Отправляет моё примерное место (округлено до ~1 км) не чаще раза в 30 минут.
    @MainActor static func shareLocation(force: Bool = false) async throws {
        guard sharingLocation else { return }
        let last = d.double(forKey: "near.sentAt")
        guard force || Date.now.timeIntervalSince1970 - last > 1800 else { return }
        let location = try await LocationOnce().fetch()
        let lat = (location.coordinate.latitude * 100).rounded() / 100
        let lon = (location.coordinate.longitude * 100).rounded() / 100
        let city = (try? await CLGeocoder().reverseGeocodeLocation(location))?.first?.locality ?? ""
        let coords = "\(lat),\(lon)"
        try await put("near_location", title: coords, body: city, detail: TimeZone.current.identifier)
        d.set(coords, forKey: "near.coords.mine")
        d.set(Date.now.timeIntervalSince1970, forKey: "near.sentAt")
    }

    /// Погода у партнёра с open-meteo.com (без ключа), не чаще раза в 30 минут.
    static func refreshWeather() async {
        guard sharingLocation, let place = place("partner"),
              Date.now.timeIntervalSince1970 - d.double(forKey: "near.weatherAt") > 1800 else { return }
        struct Answer: Decodable {
            struct Current: Decodable { let temperature_2m: Double; let weather_code: Int }
            let current: Current
        }
        var url = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        url.queryItems = [
            .init(name: "latitude", value: String(place.coordinate.latitude)),
            .init(name: "longitude", value: String(place.coordinate.longitude)),
            .init(name: "current", value: "temperature_2m,weather_code"),
        ]
        guard let (data, _) = try? await URLSession.shared.data(from: url.url!),
              let answer = try? JSONDecoder().decode(Answer.self, from: data) else { return }
        let t = Int(answer.current.temperature_2m.rounded())
        d.set("\(weatherEmoji(answer.current.weather_code)) \(t > 0 ? "+" : "")\(t)°", forKey: "near.weather.partner")
        d.set(Date.now.timeIntervalSince1970, forKey: "near.weatherAt")
    }
}

/// Одно определение места: спрашивает разрешение и ждёт ответа.
@MainActor
final class LocationOnce: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var continuation: CheckedContinuation<CLLocation, Error>?

    func fetch() async throws -> CLLocation {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            manager.delegate = self
            manager.desiredAccuracy = kCLLocationAccuracyKilometer
            switch manager.authorizationStatus {
            case .notDetermined: manager.requestWhenInUseAuthorization()
            case .denied, .restricted: finish(.failure(Self.denied))
            default: manager.requestLocation()
            }
        }
    }

    private static let denied = Cloud.Failure(errorDescription: "Разреши доступ к геопозиции в Настройках → «Мы».")

    private func finish(_ result: Result<CLLocation, Error>) {
        continuation?.resume(with: result)
        continuation = nil
        manager.delegate = nil
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard continuation != nil else { return }
            switch status {
            case .notDetermined: break
            case .denied, .restricted: finish(.failure(Self.denied))
            default: self.manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        Task { @MainActor in finish(.success(location)) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in finish(.failure(error)) }
    }
}
