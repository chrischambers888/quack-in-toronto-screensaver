import Foundation
import CoreGraphics

// What the world outside is like: the season, any holiday on top of it, the time of day and the
// weather. Everything drawn asks `Env` and never looks at the clock for itself.

enum Season: String, CaseIterable { case winter, spring, summer, fall }
enum Holiday: String, CaseIterable { case christmas, halloween, easter }
enum Daypart: String, CaseIterable { case night, dawn, day, dusk }

struct Weather: Equatable {
    enum Sky: String, CaseIterable { case clear, partly, cloudy, overcast }
    enum Precip: String, CaseIterable { case none, rain, sleet, snow }

    var sky = Sky.clear
    var precip = Precip.none
    var intensity: CGFloat = 0              // of the precipitation: 0.2 a drizzle or a flurry … 1 a downpour or a blizzard
    var fog = false
    var thunder = false
    var wind: CGFloat = 0.15                // 0 still … 1 a gale (60 km/h and up)
    var gust: CGFloat = 0.2
    var leftward = true                     // which way it blows things across the picture
    var temperature: Double? = nil          // °C; nil when nobody has told us
    var feelsLike: Double? = nil
    var live = false                        // true for a real reading, false for a seasonal guess

    /// How heavily clouded, 0…1.
    var cloud: CGFloat {
        switch sky {
        case .clear: return 0.08
        case .partly: return 0.4
        case .cloudy: return 0.75
        case .overcast: return 1
        }
    }

    /// "light rain", "clear", "a thunderstorm"…: lower case, to go in a sentence or a caption.
    func words(_ part: Daypart) -> String {
        let strong = intensity > 0.72, weak = intensity < 0.38
        if thunder { return "thunderstorm" }
        switch precip {
        case .snow: return strong ? "heavy snow" : (weak ? "light snow" : "snow")
        case .sleet: return "freezing rain"
        case .rain: return strong ? "heavy rain" : (intensity < 0.24 ? "drizzle" : (weak ? "light rain" : "rain"))
        case .none: break
        }
        if fog { return "fog" }
        switch sky {
        case .clear: return part == .day ? "sunny" : "clear"
        case .partly: return "partly cloudy"
        case .cloudy: return "mostly cloudy"
        case .overcast: return "overcast"
        }
    }

    /// The same in coarse steps: the scene is only redrawn when one of these changes.
    var key: String {
        let i = precip == .none ? 0 : (intensity < 0.38 ? 1 : (intensity <= 0.72 ? 2 : 3))
        return "\(sky.rawValue)-\(precip.rawValue)\(i)-\(fog ? "fog" : "")\(thunder ? "thunder" : "")-w\(Int(wind * 3))\(leftward ? "L" : "R")"
    }
}

struct Conditions: Equatable {
    var date = Date()
    var season = Season.winter
    var holiday: Holiday? = .christmas
    var daypart = Daypart.night
    var weather = Weather()
    /// How much snow is lying about: 0 none, about 0.5 a dusting, 1 a proper winter's worth.
    var snowCover: CGFloat = 1

    /// Everything the picture depends on, the day included, since the seasons creep on from one to the next.
    /// A new scene is only drawn when this changes.
    var key: String {
        let day = Almanack.calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return "\(season.rawValue)|\(holiday?.rawValue ?? "-")|\(daypart.rawValue)|\(weather.key)|\(Int(snowCover * 2 + 0.5))|\(day)"
    }
}

// MARK: - The calendar

enum Almanack {
    static let toronto = TimeZone(identifier: "America/Toronto")!
    static let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = toronto
        return c
    }()

    /// Winter 1 January – 31 March, spring 1 April – 1 July, summer 2 July – 1 September, fall the rest.
    static func season(month m: Int, day d: Int) -> Season {
        switch (m, d) {
        case (1...3, _): return .winter
        case (4...6, _), (7, 1): return .spring
        case (7...8, _), (9, 1): return .summer
        default: return .fall
        }
    }

    /// Easter Sunday in the western churches (the anonymous Gregorian computus).
    static func easter(year y: Int) -> (month: Int, day: Int) {
        let a = y % 19, b = y / 100, c = y % 100, d = b / 4, e = b % 4, f = (b + 8) / 25
        let g = (b - f + 1) / 3, h = (19 * a + b - d - g + 15) % 30, i = c / 4, k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7, m = (a + 11 * h + 22 * l) / 451
        let n = h + l - 7 * m + 114
        return (n / 31, n % 31 + 1)
    }

    /// Christmas 12 November – 1 January, Halloween the second half of October, Easter from two
    /// weeks before the Sunday until the Monday after it.
    static func holiday(on date: Date) -> Holiday? {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        guard let y = c.year, let m = c.month, let d = c.day else { return nil }
        if (m == 11 && d >= 12) || m == 12 || (m == 1 && d == 1) { return .christmas }
        if m == 10 && d >= 15 { return .halloween }
        let e = easter(year: y)
        if let sunday = calendar.date(from: DateComponents(year: y, month: e.month, day: e.day)) {
            let days = calendar.dateComponents([.day], from: sunday, to: calendar.startOfDay(for: date)).day ?? 999
            if days >= -14 && days <= 1 { return .easter }
        }
        return nil
    }

    // MARK: The sun over Toronto

    static let latitude = 43.65, longitude = -79.38

    /// Sunrise and sunset on the day containing `date`, good to a couple of minutes.
    static func sun(on date: Date) -> (rise: Date, set: Date) {
        let start = calendar.startOfDay(for: date)
        let n = Double(calendar.ordinality(of: .day, in: .year, for: date) ?? 1)
        let g = 2 * Double.pi / 365 * (n - 1 + 0.5)
        let eqTime = 229.18 * (0.000075 + 0.001868 * cos(g) - 0.032077 * sin(g) - 0.014615 * cos(2 * g) - 0.040849 * sin(2 * g))
        let decl = 0.006918 - 0.399912 * cos(g) + 0.070257 * sin(g) - 0.006758 * cos(2 * g) + 0.000907 * sin(2 * g)
            - 0.002697 * cos(3 * g) + 0.00148 * sin(3 * g)
        let lat = latitude * .pi / 180
        let ha = acos(max(-1, min(1, cos(90.833 * .pi / 180) / (cos(lat) * cos(decl)) - tan(lat) * tan(decl)))) * 180 / .pi
        let offset = Double(toronto.secondsFromGMT(for: start)) / 60
        func at(_ hour: Double) -> Date { start.addingTimeInterval((720 - 4 * (longitude + hour) - eqTime + offset) * 60) }
        return (at(ha), at(-ha))
    }

    static func daypart(at date: Date) -> Daypart {
        let (rise, set) = sun(on: date)
        if date < rise.addingTimeInterval(-35 * 60) || date > set.addingTimeInterval(35 * 60) { return .night }
        if date < rise.addingTimeInterval(45 * 60) { return .dawn }
        if date > set.addingTimeInterval(-45 * 60) { return .dusk }
        return .day
    }

    // MARK: Without a weather report

    /// Plausible weather for the time of year, the same all day long.
    static func typicalWeather(season: Season, holiday: Holiday?, on date: Date) -> Weather {
        let n = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        var r = RNG(UInt64(bitPattern: Int64(n)) &* 2654435761)
        var w = Weather()
        let roll = r.unit()
        w.wind = r.range(0.08, 0.35)
        switch season {
        case .winter:
            w.sky = .partly
            w.precip = .snow
            w.intensity = roll < 0.3 ? 0.3 : 0.5
        case .spring:
            if roll < 0.4 { w.sky = .overcast; w.precip = .rain; w.intensity = 0.3 } else { w.sky = roll < 0.75 ? .partly : .clear }
        case .summer:
            w.sky = roll < 0.6 ? .clear : .partly
        case .fall:
            w.wind = r.range(0.25, 0.5)
            if roll < 0.2 { w.sky = .overcast; w.precip = .rain; w.intensity = 0.3 } else { w.sky = roll < 0.6 ? .partly : .cloudy }
            if holiday == .halloween { w.fog = roll > 0.7 }
        }
        w.gust = min(1, w.wind * 1.5)
        return w
    }
}

// MARK: - Putting it together

extension Conditions {
    /// The state of things at `date`. `reading` is the real weather, if there is a recent one.
    static func current(at date: Date = Date(), reading: Weather?, snowDepth: Double = 0, prefs: Preferences = Preferences()) -> Conditions {
        var c = Conditions()
        c.date = date
        let d = Almanack.calendar.dateComponents([.month, .day], from: date)
        c.season = Almanack.season(month: d.month ?? 1, day: d.day ?? 1)
        c.holiday = Almanack.holiday(on: date)
        if let s = prefs.season {                       // somebody wants to see another time of year
            c.season = s
            c.holiday = nil
        }
        switch prefs.holiday {
        case .calendar: break
        case .off: c.holiday = nil
        case .force(let h):
            c.holiday = h
            if prefs.season == nil { c.season = h == .halloween ? .fall : (h == .easter && c.season != .winter ? .spring : c.season) }
        }
        // The Christmas lights go up in the middle of November, and the snow comes with them.
        if c.holiday == .christmas { c.season = .winter }
        c.daypart = prefs.daypart ?? Almanack.daypart(at: date)
        // A real reading only makes sense in the season it was taken in.
        let pretending = prefs.season != nil || (prefs.holiday.isForced && Almanack.holiday(on: date) != c.holiday)
        let typical = Almanack.typicalWeather(season: c.season, holiday: c.holiday, on: date)
        c.weather = prefs.weather ?? (pretending ? typical : (reading ?? typical))
        if c.season == .winter {
            c.snowCover = 1
        } else if c.weather.precip == .snow || (!pretending && prefs.weather == nil && snowDepth >= 0.02) {
            c.snowCover = 0.5
        } else {
            c.snowCover = 0
        }
        return c
    }
}

/// The user's choices. Everything defaults to following the real world.
struct Preferences: Equatable {
    enum HolidayChoice: Equatable {
        case calendar, off, force(Holiday)
        var isForced: Bool { if case .force = self { return true } else { return false } }
    }
    var season: Season? = nil
    var holiday = HolidayChoice.calendar
    var daypart: Daypart? = nil
    var weather: Weather? = nil
    var showWord = true
    var showWeather = true
    var fahrenheit = false
}

// MARK: - What everything drawn asks

enum Env {
    private(set) static var now = Conditions()
    private(set) static var dressing: Dressing = Dressing.make(Conditions())

    static func set(_ c: Conditions) {
        let changed = c.key != now.key
        now = c
        if changed || !ready {
            ready = true
            dressing = Dressing.make(c)
            Light.update(c)
            ArtCache.clear()
        }
    }
    private static var ready = false

    static var season: Season { now.season }
    static var holiday: Holiday? { now.holiday }
    static var daypart: Daypart { now.daypart }
    static var weather: Weather { now.weather }
    static var cover: CGFloat { now.snowCover }
    /// True when there is enough snow lying to draw it on things.
    static var snowy: Bool { now.snowCover > 0.3 }
    /// True in the dark: stars, fireflies, lit windows. Dawn and dusk are neither this nor `isDay`.
    static var isNight: Bool { now.daypart == .night }
    static var isDay: Bool { now.daypart == .day }
    /// Weather that people stay in for, unless they have an umbrella.
    static var foul: Bool { raining || now.weather.thunder }
    static var raining: Bool { now.weather.precip == .rain || now.weather.precip == .sleet }
}

/// Finished bitmaps that are used over and over. Emptied whenever the light or the season changes.
enum ArtCache {
    private static var store: [String: Bitmap] = [:]
    static func bitmap(_ key: String, _ make: () -> Bitmap) -> Bitmap {
        if let b = store[key] { return b }
        let b = make()
        store[key] = b
        return b
    }
    static func clear() {
        store.removeAll()
        QuackArt.forgetKits()
    }
}
