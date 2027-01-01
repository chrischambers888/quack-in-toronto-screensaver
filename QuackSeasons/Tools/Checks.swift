// The parts that can be checked without looking at a picture: the calendar, the sun, the weather codes, the word list.
//   harness check

import AppKit

func runChecks() -> Int32 {
    var failures = 0, passed = 0
    func expect(_ ok: Bool, _ what: @autoclosure () -> String) {
        if ok { passed += 1 } else { failures += 1; print("FAIL:", what()) }
    }
    let cal = Almanack.calendar
    func day(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12, _ min: Int = 0) -> Date { cal.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))! }
    func at(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> String {
        let c = Conditions.current(at: day(y, m, d, h), reading: nil)
        return "\(c.season.rawValue) \(c.holiday?.rawValue ?? "-")"
    }

    // The seasons and holidays as they were asked for, at both ends of each.
    for (y, m, d, want) in [(2027, 1, 1, "winter christmas"), (2027, 1, 2, "winter -"), (2027, 3, 13, "winter -"), (2027, 3, 31, "winter -"), (2027, 4, 1, "spring -"), (2027, 7, 1, "spring -"),
                            (2027, 7, 2, "summer -"), (2027, 9, 1, "summer -"), (2027, 9, 2, "fall -"), (2027, 10, 14, "fall -"), (2027, 10, 15, "fall halloween"), (2027, 10, 31, "fall halloween"),
                            (2027, 11, 1, "fall -"), (2027, 11, 11, "fall -"), (2027, 11, 12, "winter christmas"), (2027, 12, 31, "winter christmas"), (2028, 2, 29, "winter -"),
                            (2027, 3, 14, "winter easter"), (2027, 3, 28, "winter easter"), (2027, 3, 29, "winter easter"), (2027, 3, 30, "winter -"), (2028, 4, 16, "spring easter")] {
        for h in [0, 12, 23] { expect(at(y, m, d, h) == want, "\(y)-\(m)-\(d) at \(h):00 is \(at(y, m, d, h)), not \(want)") }
    }
    // Easter Sundays from the published tables, the extremes among them.
    for (y, m, d) in [(1818, 3, 22), (1943, 4, 25), (2000, 4, 23), (2008, 3, 23), (2011, 4, 24), (2016, 3, 27), (2019, 4, 21), (2024, 3, 31), (2025, 4, 20), (2026, 4, 5),
                      (2027, 3, 28), (2028, 4, 16), (2029, 4, 1), (2030, 4, 21), (2035, 3, 25), (2038, 4, 25), (2285, 3, 22)] {
        let e = Almanack.easter(year: y)
        expect(e.month == m && e.day == d, "Easter \(y) came out as \(e)")
    }
    // The sun over Toronto, against published times, to within five minutes.
    for (date, rise, set) in [(day(2026, 12, 31), (7, 50), (16, 50)), (day(2027, 6, 21), (5, 36), (21, 3)), (day(2027, 3, 20), (7, 21), (19, 30)), (day(2027, 9, 22), (7, 2), (19, 13))] {
        let s = Almanack.sun(on: date)
        for (got, want, name) in [(s.rise, rise, "sunrise"), (s.set, set, "sunset")] {
            let c = cal.dateComponents([.hour, .minute], from: got)
            let off = abs((c.hour! * 60 + c.minute!) - (want.0 * 60 + want.1))
            expect(off <= 5, "\(name) on \(date) is \(c.hour!):\(c.minute!), \(off) minutes out")
        }
    }
    for (h, want) in [(3, Daypart.night), (8, .dawn), (12, .day), (17, .dusk), (22, .night)] {
        expect(Almanack.daypart(at: day(2026, 12, 31, h)) == want, "the light at \(h):00 on 31 December is \(Almanack.daypart(at: day(2026, 12, 31, h)))")
    }
    // The sun takes no notice of the clocks changing: it is never more than a few minutes off a day after the last time.
    for k in 0..<366 {
        let noon = day(2027, 1, 1).addingTimeInterval(Double(k) * 86400), a = Almanack.sun(on: noon), b = Almanack.sun(on: noon.addingTimeInterval(86400))
        for (d, name) in [(b.rise.timeIntervalSince(a.rise), "sunrise"), (b.set.timeIntervalSince(a.set), "sunset")] {
            expect(abs(d - 86400) < 300, "\(name) jumps by \(Int((d - 86400) / 60)) minutes after \(noon)")
        }
    }
    // Every minute of two days on which the clocks change has some kind of light, and they come in order.
    for (m, d) in [(3, 14), (11, 7)] {
        var order: [Daypart] = []
        for k in 0..<(24 * 4) {
            let p = Almanack.daypart(at: cal.startOfDay(for: day(2027, m, d)).addingTimeInterval(Double(k) * 900))
            if order.last != p { order.append(p) }
        }
        expect(order == [.night, .dawn, .day, .dusk, .night], "the light on 2027-\(m)-\(d) goes \(order)")
    }

    // The weather.
    for code in [0, 1, 2, 3, 45, 48, 51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 71, 73, 75, 77, 80, 81, 82, 85, 86, 95, 96, 99] {
        let w = WeatherService.weather(code: code, cloudCover: 50)
        let want: Weather.Precip = [51, 53, 55, 61, 63, 65, 80, 81, 82, 95, 96, 99].contains(code) ? .rain : ([56, 57, 66, 67].contains(code) ? .sleet : ([71, 73, 75, 77, 85, 86].contains(code) ? .snow : .none))
        expect(w.precip == want && (want == .none) == (w.intensity == 0), "weather code \(code) came out as \(w)")
        expect(w.thunder == (code >= 95) && w.fog == (code == 45 || code == 48), "weather code \(code) came out as \(w)")
    }
    let sample = """
    {"latitude":43.65,"longitude":-79.38,"current":{"time":"2026-12-31T15:00","interval":900,"temperature_2m":-4.2,"apparent_temperature":-10.6,"precipitation":0.3,"snow_depth":0.07,"weather_code":73,"cloud_cover":100,"wind_speed_10m":30.0,"wind_direction_10m":70,"wind_gusts_10m":72.5}}
    """
    if let (w, depth) = WeatherService.parse(Data(sample.utf8)) {
        expect(w.precip == .snow && w.live && w.temperature == -4.2 && w.leftward && abs(w.wind - 0.5) < 0.01 && w.gust == 1 && depth == 0.07, "the sample report was read as \(w)")
    } else { expect(false, "the sample report could not be read") }
    for bad in ["", "{}", "<html>Sign in to this network</html>", "{\"current\":{}}", "{\"error\":true,\"reason\":\"busy\"}"] {
        expect(WeatherService.parse(Data(bad.utf8)) == nil, "nonsense was taken for a weather report: \(bad)")
    }
    if let (w, _) = WeatherService.parse(Data("{\"current\":{\"weather_code\":0,\"temperature_2m\":1e30,\"apparent_temperature\":-1e30}}".utf8)) {
        expect(w.temperature == nil && w.feelsLike == nil, "an impossible temperature was believed")
    } else { expect(false, "a report with an impossible temperature was thrown away whole") }
    for p in Weather.presets { expect(Weather.preset(p.id) != nil, "no weather called \(p.id)") }
    // Snow on the ground: always in winter, a dusting when it snows or has snowed in other seasons, never otherwise.
    var snowing = Weather()
    snowing.precip = .snow
    expect(Conditions.current(at: day(2027, 2, 1), reading: Weather()).snowCover == 1, "no snow in February")
    expect(Conditions.current(at: day(2027, 4, 10), reading: snowing).snowCover == 0.5, "April snow does not settle")
    expect(Conditions.current(at: day(2027, 11, 5), reading: Weather(), snowDepth: 0.06).snowCover == 0.5, "November snow has vanished")
    expect(Conditions.current(at: day(2027, 7, 10), reading: Weather()).snowCover == 0, "snow in July")
    // A real reading is not used for a season somebody is only pretending it is.
    var hot = Weather()
    hot.temperature = 31
    hot.live = true
    var prefs = Preferences()
    prefs.season = .winter
    expect(!Conditions.current(at: day(2027, 7, 10), reading: hot, prefs: prefs).weather.live, "a July reading was used for a pretended winter")
    prefs = Preferences()
    prefs.holiday = .force(.halloween)
    expect(Conditions.current(at: day(2027, 7, 10), reading: hot, prefs: prefs).season == .fall, "Halloween was not put in the fall")
    prefs.holiday = .off
    expect(Conditions.current(at: day(2026, 12, 20), reading: nil, prefs: prefs).season == .fall, "20 December without Christmas should be fall, by the calendar asked for")

    // The words.
    var words = Set<String>()
    var d = day(2028, 1, 1)
    while cal.component(.year, from: d) == 2028 {
        let c = cal.dateComponents([.month, .day], from: d)
        let key = String(format: "%02d-%02d", c.month!, c.day!)
        if let w = WordOfTheDay.table[key] {
            expect(words.insert(w.word.lowercased()).inserted, "\(key): \(w.word) is used twice")
            expect(!w.say.isEmpty && !w.part.isEmpty && w.meaning.hasSuffix(".") && w.word.count <= 22 && w.meaning.count <= 105 && w.example.count <= 120, "\(key): \(w.word) is not complete, or too long")
        } else { expect(false, "no word for \(key)") }
        d = cal.date(byAdding: .day, value: 1, to: d)!
    }
    expect(wordList.split(separator: "\n").count == WordOfTheDay.table.count, "some lines of the word list could not be read")

    // The dressing: nothing that is picked from may be empty, in any season or holiday.
    for season in Season.allCases {
        for holiday in [nil] + Holiday.allCases.map(Optional.some) {
            for part in Daypart.allCases {
                var c = Conditions()
                c.season = season
                c.holiday = holiday
                c.daypart = part
                c.snowCover = season == .winter ? 1 : 0
                Env.set(c)
                let g = Env.dressing, n = "\(season) \(holiday?.rawValue ?? "-") \(part)"
                expect(!g.lights.festive.isEmpty && !g.lights.pair.isEmpty && !g.lights.warm.isEmpty, "\(n): a string of lights with no bulbs")
                expect(!g.tower.isEmpty && g.flood.count >= 3 && !g.uppers.isEmpty && !g.boards.isEmpty, "\(n): something to pick from is empty")
                expect(!g.market.wares.isEmpty && !g.market.accents.isEmpty && !g.route.isEmpty, "\(n): the market or the route is empty")
                let names = (g.acts + QuackDirector.weatherActs).map { $0.name }
                expect(Set(names).count == names.count, "\(n): two acts share a name: \(names.filter { a in names.filter { $0 == a }.count > 1 })")
            }
        }
    }
    print(failures == 0 ? "all \(passed) checks passed" : "\(failures) of \(passed + failures) checks failed")
    return failures == 0 ? 0 : 1
}
