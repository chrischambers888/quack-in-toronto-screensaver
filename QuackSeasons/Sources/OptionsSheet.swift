import AppKit

/// The sheet behind the Options… button in System Settings. Everything starts out following the real
/// world; anything here can be fixed instead, which is also how to see Halloween in June.
final class OptionsSheet: NSObject {
    private let changed: () -> Void
    private var window: NSWindow?

    private let season = NSPopUpButton(), holiday = NSPopUpButton(), weather = NSPopUpButton(), daypart = NSPopUpButton(), units = NSPopUpButton()
    private let word = NSButton(checkboxWithTitle: "Word of the day", target: nil, action: nil)
    private let report = NSButton(checkboxWithTitle: "Date, temperature and weather", target: nil, action: nil)

    private static let seasons: [(String, Season?)] = [("Follow the calendar", nil), ("Winter", .winter), ("Spring", .spring), ("Summer", .summer), ("Fall", .fall)]
    private static let holidays: [(String, Preferences.HolidayChoice)] = [("Follow the calendar", .calendar), ("None", .off), ("Christmas", .force(.christmas)),
                                                                          ("Halloween", .force(.halloween)), ("Easter", .force(.easter))]
    private static let dayparts: [(String, Daypart?)] = [("Follow the sun", nil), ("Night", .night), ("Dawn", .dawn), ("Day", .day), ("Dusk", .dusk)]
    private static let weathers: [(String, String?)] = [("Live from Toronto", nil)] + Weather.presets.map { ($0.title, $0.id) }

    init(changed: @escaping () -> Void) {
        self.changed = changed
        super.init()
    }

    /// The sheet, showing the choices as they stand.
    func open() -> NSWindow {
        Settings.load()
        let w = window ?? build()
        window = w
        let p = Settings.prefs
        season.selectItem(at: OptionsSheet.seasons.firstIndex { $0.1 == p.season } ?? 0)
        holiday.selectItem(at: OptionsSheet.holidays.firstIndex { $0.1 == p.holiday } ?? 0)
        daypart.selectItem(at: OptionsSheet.dayparts.firstIndex { $0.1 == p.daypart } ?? 0)
        let id = Settings.store?.string(forKey: "weather")
        weather.selectItem(at: OptionsSheet.weathers.firstIndex { $0.1 == id } ?? 0)
        word.state = p.showWord ? .on : .off
        report.state = p.showWeather ? .on : .off
        units.selectItem(at: p.fahrenheit ? 1 : 0)
        return w
    }

    private func build() -> NSWindow {
        for (menu, titles) in [(season, OptionsSheet.seasons.map { $0.0 }), (holiday, OptionsSheet.holidays.map { $0.0 }), (daypart, OptionsSheet.dayparts.map { $0.0 }),
                               (weather, OptionsSheet.weathers.map { $0.0 }), (units, ["Celsius", "Fahrenheit"])] {
            menu.removeAllItems()
            menu.addItems(withTitles: titles)
            menu.widthAnchor.constraint(greaterThanOrEqualToConstant: 190).isActive = true
        }
        func label(_ s: String) -> NSTextField {
            let l = NSTextField(labelWithString: s)
            l.alignment = .right
            return l
        }
        let title = NSTextField(labelWithString: "Quack in Toronto Seasons")
        title.font = .boldSystemFont(ofSize: 14)
        let note = NSTextField(wrappingLabelWithString: "Left alone, the picture follows the date, the sun and the weather in downtown Toronto. Weather comes from open-meteo.com; without a connection, or in a season you have chosen yourself, it is whatever is usual for the time of year.")
        note.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        note.textColor = .secondaryLabelColor
        note.preferredMaxLayoutWidth = 360

        let grid = NSGridView(views: [
            [label("Season:"), season], [label("Holiday:"), holiday], [label("Time of day:"), daypart], [label("Weather:"), weather],
            [label("Show:"), word], [NSGridCell.emptyContentView, report], [label("Temperature:"), units],
        ])
        grid.rowSpacing = 9
        grid.columnSpacing = 10
        grid.column(at: 0).xPlacement = .trailing
        grid.rowAlignment = .firstBaseline

        let cancel = NSButton(title: "Cancel", target: self, action: #selector(cancelled))
        cancel.keyEquivalent = "\u{1b}"
        let ok = NSButton(title: "OK", target: self, action: #selector(accepted))
        ok.keyEquivalent = "\r"
        for b in [cancel, ok] { b.widthAnchor.constraint(greaterThanOrEqualToConstant: 84).isActive = true }
        let buttons = NSStackView()
        buttons.addView(cancel, in: .trailing)
        buttons.addView(ok, in: .trailing)
        buttons.spacing = 10

        let stack = NSStackView(views: [title, grid, note, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 16
        stack.edgeInsets = NSEdgeInsets(top: 20, left: 24, bottom: 18, right: 24)
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = NSView()
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor), stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor), stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            buttons.trailingAnchor.constraint(equalTo: stack.trailingAnchor, constant: -24),
        ])
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 408, height: 380), styleMask: [.titled], backing: .buffered, defer: true)
        w.title = "Options"
        w.isReleasedWhenClosed = false
        w.contentView = content
        content.layoutSubtreeIfNeeded()
        w.setContentSize(content.fittingSize)
        return w
    }

    @objc private func cancelled() { close() }

    @objc private func accepted() {
        func at<T>(_ list: [(String, T)], _ menu: NSPopUpButton) -> T { list[max(0, min(list.count - 1, menu.indexOfSelectedItem))].1 }
        Settings.save(season: at(OptionsSheet.seasons, season), holiday: at(OptionsSheet.holidays, holiday), daypart: at(OptionsSheet.dayparts, daypart),
                      weather: at(OptionsSheet.weathers, weather), showWord: word.state == .on, showWeather: report.state == .on, fahrenheit: units.indexOfSelectedItem == 1)
        close()
        changed()
    }

    private func close() {
        guard let w = window else { return }
        if let parent = w.sheetParent { parent.endSheet(w) } else { w.close() }
    }
}
