import Foundation

/// Fetches the weather in downtown Toronto from Open-Meteo (open-meteo.com), which needs no account or key.
///
/// The request is the same for everybody: the coordinates of the city and nothing else. The latest answer is
/// kept, so that the saver opens with it the next time; if there is no answer, or it has grown old, the caller
/// makes do with what is usual for the time of year.
final class WeatherService {
    static let shared = WeatherService()

    struct Reading: Equatable {
        var weather: Weather
        var snowDepth: Double           // metres of snow on the ground
        var taken: Date
    }

    private(set) var reading: Reading?
    private(set) var fetching = false
    private var nextTry = Date.distantPast
    private var restored = false
    private var failures = 0

    static let refreshEvery: TimeInterval = 15 * 60
    /// Weather does not keep: after this long it is no better than a guess.
    static let staleAfter: TimeInterval = 3 * 3600

    private static let cacheKey = "lastWeather", cacheDateKey = "lastWeatherDate"

    static let url: URL = {
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            URLQueryItem(name: "latitude", value: "43.65"), URLQueryItem(name: "longitude", value: "-79.38"),
            URLQueryItem(name: "current", value: "temperature_2m,apparent_temperature,precipitation,snow_depth,weather_code,cloud_cover,wind_speed_10m,wind_direction_10m,wind_gusts_10m"),
            URLQueryItem(name: "timezone", value: "America/Toronto"), URLQueryItem(name: "forecast_days", value: "1"),
        ]
        return c.url!
    }()

    private lazy var session: URLSession = {
        let c = URLSessionConfiguration.ephemeral               // no cookies, nothing written to disk
        c.timeoutIntervalForRequest = 10
        c.timeoutIntervalForResource = 20
        c.waitsForConnectivity = false
        c.httpAdditionalHeaders = ["Accept-Language": "en-CA", "User-Agent": "ScreenSaver"]      // instead of the Mac's own languages and versions
        return URLSession(configuration: c)
    }()

    /// The latest reading, if it is recent enough to believe.
    func current(at now: Date = Date()) -> Reading? {
        restore()
        guard let r = reading, abs(now.timeIntervalSince(r.taken)) < WeatherService.staleAfter else { return nil }
        return r
    }

    /// Asks for the weather if it is time to. Call it as often as you like, on the main thread.
    func poll(at now: Date = Date()) {
        restore()
        // a time further off than that means the clock has been put back
        guard !fetching, now >= nextTry || nextTry.timeIntervalSince(now) > WeatherService.refreshEvery else { return }
        if let r = reading, now.timeIntervalSince(r.taken) < WeatherService.refreshEvery, now >= r.taken {
            nextTry = r.taken.addingTimeInterval(WeatherService.refreshEvery)
            return
        }
        fetching = true
        session.dataTask(with: WeatherService.url) { [weak self] data, response, _ in
            let ok = (response as? HTTPURLResponse)?.statusCode == 200
            let parsed = ok ? data.flatMap { WeatherService.parse($0) } : nil
            DispatchQueue.main.async { self?.finish(parsed, data) }
        }.resume()
    }

    private func finish(_ parsed: (Weather, Double)?, _ data: Data?) {
        fetching = false
        let now = Date()
        guard let (weather, depth) = parsed else {
            failures += 1
            nextTry = now.addingTimeInterval(min(WeatherService.refreshEvery, 30 * pow(2, Double(min(failures, 6)))))     // a minute, two, four…
            return
        }
        failures = 0
        reading = Reading(weather: weather, snowDepth: depth, taken: now)
        nextTry = now.addingTimeInterval(WeatherService.refreshEvery)
        if let d = Settings.store {
            d.set(data, forKey: WeatherService.cacheKey)
            d.set(now, forKey: WeatherService.cacheDateKey)
        }
    }

    private func restore() {
        guard !restored else { return }
        restored = true
        guard let d = Settings.store, let data = d.data(forKey: WeatherService.cacheKey), let taken = d.object(forKey: WeatherService.cacheDateKey) as? Date,
              let (weather, depth) = WeatherService.parse(data) else { return }
        reading = Reading(weather: weather, snowDepth: depth, taken: taken)
    }

    // MARK: Reading the answer

    private struct Answer: Decodable {
        struct Current: Decodable {
            var temperature_2m: Double?
            var apparent_temperature: Double?
            var snow_depth: Double?
            var weather_code: Int?
            var cloud_cover: Double?
            var wind_speed_10m: Double?
            var wind_direction_10m: Double?
            var wind_gusts_10m: Double?
        }
        var current: Current
    }

    static func parse(_ data: Data) -> (Weather, Double)? {
        guard let a = try? JSONDecoder().decode(Answer.self, from: data), let code = a.current.weather_code else { return nil }
        let c = a.current
        var w = weather(code: code, cloudCover: c.cloud_cover ?? 50)
        w.temperature = c.temperature_2m.flatMap { abs($0) < 100 ? $0 : nil }
        w.feelsLike = c.apparent_temperature.flatMap { abs($0) < 100 ? $0 : nil }
        w.wind = CGFloat(max(0, min(1, (c.wind_speed_10m ?? 8) / 60)))
        w.gust = CGFloat(max(0, min(1, (c.wind_gusts_10m ?? c.wind_speed_10m ?? 10) / 60)))
        // We look north across the city, so a wind from the east blows things to the left.
        w.leftward = sin((c.wind_direction_10m ?? 90) * .pi / 180) >= 0
        w.live = true
        return (w, max(0, c.snow_depth ?? 0))
    }

    /// The World Meteorological Organization's weather codes, as Open-Meteo uses them.
    static func weather(code: Int, cloudCover: Double) -> Weather {
        var w = Weather()
        func wet(_ p: Weather.Precip, _ intensity: CGFloat, showers: Bool = false) {
            w.precip = p
            w.intensity = intensity
            w.sky = showers ? .cloudy : .overcast
        }
        switch code {
        case 0: w.sky = .clear
        case 1: w.sky = cloudCover < 30 ? .clear : .partly
        case 2: w.sky = cloudCover < 65 ? .partly : .cloudy
        case 3: w.sky = cloudCover < 88 ? .cloudy : .overcast
        case 45, 48: w.sky = .overcast; w.fog = true
        case 51: wet(.rain, 0.18)
        case 53: wet(.rain, 0.22)
        case 55: wet(.rain, 0.35)
        case 56, 57: wet(.sleet, 0.3)
        case 61: wet(.rain, 0.32)
        case 63: wet(.rain, 0.55)
        case 65: wet(.rain, 0.9)
        case 66: wet(.sleet, 0.35)
        case 67: wet(.sleet, 0.75)
        case 71: wet(.snow, 0.3)
        case 73: wet(.snow, 0.5)
        case 75: wet(.snow, 0.95)
        case 77: wet(.snow, 0.22)
        case 80: wet(.rain, 0.32, showers: true)
        case 81: wet(.rain, 0.6, showers: true)
        case 82: wet(.rain, 0.95)
        case 85: wet(.snow, 0.35, showers: true)
        case 86: wet(.snow, 0.9)
        case 95: wet(.rain, 0.75); w.thunder = true
        case 96, 99: wet(.rain, 0.95); w.thunder = true
        default: w.sky = cloudCover < 25 ? .clear : (cloudCover < 60 ? .partly : (cloudCover < 88 ? .cloudy : .overcast))
        }
        return w
    }
}

/// Keeps `Env` in step with the world: the clock, the calendar, the weather and the user's choices.
/// There is one of these however many screens there are; each view asks it to look again now and then,
/// and draws its scene afresh when it finds that `Env.now.key` has changed.
final class Outlook {
    static let shared = Outlook()
    private var nextLook = Date.distantPast
    /// How many times it has looked, so that every screen can tell when there is something new to show.
    private(set) var looks = 0

    /// Whether the weather shown is supposed to be the real one.
    var wantsWeather: Bool {
        let p = Settings.prefs
        return p.weather == nil && p.season == nil
    }

    /// True if it would be worth waiting a moment for the first report.
    var waiting: Bool { wantsWeather && WeatherService.shared.current() == nil && WeatherService.shared.fetching }

    /// Looks at the world again, if it is a while since the last time.
    func look(force: Bool = false) {
        let now = Date()
        if wantsWeather { WeatherService.shared.poll(at: now) }
        guard force || now >= nextLook || nextLook.timeIntervalSince(now) > 5 else { return }
        nextLook = now.addingTimeInterval(5)
        looks += 1
        let r = wantsWeather ? WeatherService.shared.current(at: now) : nil
        Env.set(Conditions.current(at: now, reading: r?.weather, snowDepth: r?.snowDepth ?? 0, prefs: Settings.prefs))
    }
}
