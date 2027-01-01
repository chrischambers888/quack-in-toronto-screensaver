import AppKit
import ScreenSaver

/// The user's choices, and where they are kept.
enum Settings {
    static var module = "local.screensaver.QuackSeasons"      // the test harness uses another, so as not to touch the real ones
    private(set) static var prefs = Preferences()

    /// The screen saver runs in a sandbox of its own, which is where these end up.
    static var store: UserDefaults? { ScreenSaverDefaults(forModuleWithName: module) }

    /// Used by the test harness, and by the options sheet before it saves.
    static func use(_ p: Preferences) { prefs = p }

    static func load() {
        guard let d = store else { return }
        d.synchronize()
        var p = Preferences()
        p.season = d.string(forKey: "season").flatMap { Season(rawValue: $0) }
        switch d.string(forKey: "holiday") {
        case "off"?: p.holiday = .off
        case let s?: p.holiday = Holiday(rawValue: s).map { .force($0) } ?? .calendar
        case nil: p.holiday = .calendar
        }
        p.daypart = d.string(forKey: "daypart").flatMap { Daypart(rawValue: $0) }
        p.weather = d.string(forKey: "weather").flatMap { Weather.preset($0) }
        if d.object(forKey: "showWord") != nil { p.showWord = d.bool(forKey: "showWord") }
        if d.object(forKey: "showWeather") != nil { p.showWeather = d.bool(forKey: "showWeather") }
        p.fahrenheit = d.bool(forKey: "fahrenheit")
        prefs = p
    }

    static func save(season: Season?, holiday: Preferences.HolidayChoice, daypart: Daypart?, weather: String?, showWord: Bool, showWeather: Bool, fahrenheit: Bool) {
        guard let d = store else { return }
        d.set(season?.rawValue, forKey: "season")
        switch holiday {
        case .calendar: d.removeObject(forKey: "holiday")
        case .off: d.set("off", forKey: "holiday")
        case .force(let h): d.set(h.rawValue, forKey: "holiday")
        }
        d.set(daypart?.rawValue, forKey: "daypart")
        d.set(weather, forKey: "weather")
        d.set(showWord, forKey: "showWord")
        d.set(showWeather, forKey: "showWeather")
        d.set(fahrenheit, forKey: "fahrenheit")
        d.synchronize()
        load()
    }
}

extension Weather {
    /// The kinds of weather that can be asked for by name, in the options and in the test harness.
    static let presets: [(id: String, title: String)] = [
        ("clear", "Clear"), ("partly", "Partly cloudy"), ("overcast", "Overcast"), ("drizzle", "Drizzle"), ("rain", "Rain"), ("storm", "Thunderstorm"),
        ("flurries", "Flurries"), ("snow", "Snow"), ("blizzard", "Blizzard"), ("sleet", "Freezing rain"), ("fog", "Fog"), ("windy", "Windy"),
    ]

    static func preset(_ id: String) -> Weather? {
        var w = Weather()
        switch id {
        case "clear": break
        case "partly": w.sky = .partly
        case "overcast": w.sky = .overcast
        case "drizzle": w.sky = .overcast; w.precip = .rain; w.intensity = 0.2
        case "rain": w.sky = .overcast; w.precip = .rain; w.intensity = 0.55; w.wind = 0.3
        case "storm": w.sky = .overcast; w.precip = .rain; w.intensity = 0.95; w.thunder = true; w.wind = 0.6
        case "flurries": w.sky = .partly; w.precip = .snow; w.intensity = 0.25
        case "snow": w.sky = .cloudy; w.precip = .snow; w.intensity = 0.5
        case "blizzard": w.sky = .overcast; w.precip = .snow; w.intensity = 1; w.wind = 0.85
        case "sleet": w.sky = .overcast; w.precip = .sleet; w.intensity = 0.5; w.wind = 0.3
        case "fog": w.sky = .overcast; w.fog = true; w.wind = 0.03
        case "windy": w.sky = .partly; w.wind = 0.8
        default: return nil
        }
        w.gust = min(1, w.wind * 1.5)
        return w
    }
}
