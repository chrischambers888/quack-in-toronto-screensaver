// Test harness: renders the saver off-screen to a PNG so the picture can be checked without
// installing it. Not part of the screen saver.
//
//   harness scene  OUT.png [--size WxH] [--backing N] [--seed N] [--wait S] [--timescale K] [--first NAME] [--act NAME,NAME]
//                          [--flyover] [--walker] [--tram] [--caption] [--model]
//   harness bundle PATH.saver OUT.png [--size WxH] [--wait S]
//   harness art    NAME OUT.png [--scale N] [--seed N] [--wait S]      one piece of art on its own
//   harness view   OUTDIR                                              the saver's own view: live weather, a change of season, the options sheet
//   harness check                                                      the calendar, the sun, the weather codes, the words
//   harness dates                                                      what season, holiday and light each day of 2024 to 2028 gets
//   harness crop   IN.png OUT.png X Y W H                              (pixels, origin top-left)
//
// What it is like outside, for scene and art (everything left out follows the date, which is today's unless given):
//   --date 2027-10-30T21:00   --season winter|spring|summer|fall   --holiday none|christmas|halloween|easter
//   --daypart night|dawn|day|dusk   --weather clear|partly|overcast|drizzle|rain|storm|flurries|snow|blizzard|sleet|fog|windy   --temp C

import AppKit
import QuartzCore
import ScreenSaver
import ImageIO
import UniformTypeIdentifiers

var args = Array(CommandLine.arguments.dropFirst())
func flag(_ name: String) -> Bool {
    if let i = args.firstIndex(of: name) { args.remove(at: i); return true }
    return false
}
func option(_ name: String) -> String? {
    guard let i = args.firstIndex(of: name), i + 1 < args.count else { return nil }
    let v = args[i + 1]
    args.removeSubrange(i...(i + 1))
    return v
}

var size = CGSize(width: 1728, height: 1117)
if let s = option("--size") {
    let p = s.split(separator: "x").compactMap { Double($0) }
    if p.count == 2 { size = CGSize(width: p[0], height: p[1]) }
}
var backing = CGFloat(Double(option("--backing") ?? "1") ?? 1)
let seed = UInt64(option("--seed") ?? "7") ?? 7
let wait = Double(option("--wait") ?? "0.6") ?? 0.6
let timeScale = Float(option("--timescale") ?? "1") ?? 1
let artScale = CGFloat(Double(option("--scale") ?? "3") ?? 3)
let first = option("--first")
let acts = (option("--act") ?? "").split(separator: ",").map { String($0) }
let flyover = flag("--flyover") || flag("--santa")
let walker = flag("--walker")
let wantsCaption = flag("--caption")
let tram = flag("--tram")
let modelOnly = flag("--model")
let show = flag("--show")          // put the window on screen (bottom-left) instead of off-screen

// What it is like outside.
var prefs = Preferences()
prefs.season = option("--season").flatMap { Season(rawValue: $0) }
if let h = option("--holiday") { prefs.holiday = Holiday(rawValue: h).map { .force($0) } ?? .off }
prefs.daypart = option("--daypart").flatMap { Daypart(rawValue: $0) }
let temperature = option("--temp").flatMap { Double($0) }
if let w = option("--weather") {
    guard let preset = Weather.preset(w) else { print("FAIL: no weather called \(w)"); exit(2) }
    prefs.weather = preset
    prefs.weather?.temperature = temperature
    prefs.weather?.live = true
}
var when = Date()
if let d = option("--date") {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.timeZone = Almanack.toronto
    f.dateFormat = d.contains("T") ? "yyyy-MM-dd'T'HH:mm" : "yyyy-MM-dd"
    guard let t = f.date(from: d) else { print("FAIL: cannot read the date \(d)"); exit(2) }
    when = t
}
Settings.use(prefs)
Env.set(Conditions.current(at: when, reading: nil, prefs: prefs))

if args.first == "dates" {
    var day = Almanack.calendar.date(from: DateComponents(year: 2024, month: 1, day: 1, hour: 12))!
    let end = Almanack.calendar.date(from: DateComponents(year: 2029, month: 1, day: 1, hour: 0))!
    let f = DateFormatter()
    f.timeZone = Almanack.toronto
    f.dateFormat = "yyyy-MM-dd"
    var last = ""
    while day < end {
        let c = Conditions.current(at: day, reading: nil)
        let now = "\(c.season) \(c.holiday?.rawValue ?? "-")"
        if now != last { print(f.string(from: day), now) }
        last = now
        day = Almanack.calendar.date(byAdding: .day, value: 1, to: day)!
    }
    exit(0)
}

if args.first == "check" { exit(runChecks()) }

guard args.count >= 2 else {
    FileHandle.standardError.write("usage: harness scene OUT.png [...] | harness bundle PATH.saver OUT.png [...] | harness art NAME OUT.png [...]\n".data(using: .utf8)!)
    exit(2)
}
let mode = args[0]

if mode == "crop", args.count >= 7 {
    let n = args[3...6].compactMap { Int($0) }
    guard n.count == 4,
          let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil),
          let full = CGImageSourceCreateImageAtIndex(src, 0, nil),
          let part = full.cropping(to: CGRect(x: n[0], y: n[1], width: n[2], height: n[3])),
          let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[2]) as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
    CGImageDestinationAddImage(dest, part, nil)
    exit(CGImageDestinationFinalize(dest) ? 0 : 1)
}

/// One piece of art, by name, as loose layers in design units.
func art(_ name: String, scale s: CGFloat, rng: inout RNG) -> [CALayer]? {
    func one(_ o: ArtOut) -> [CALayer] { [o.layer] }
    func all(_ p: Placed) -> [CALayer] { p.sorted { $0.plane < $1.plane }.map { $0.layer } }
    switch name {
    case "cn": return one(Landmarks.cnTower(scale: s, rng: &rng))
    case "dome": return one(Landmarks.rogersCentre(scale: s, rng: &rng))
    case "td": return one(Landmarks.tdTower(w: 56, metres: 223, sign: true, scale: s, rng: &rng))
    case "fcp": return one(Landmarks.firstCanadianPlace(scale: s, rng: &rng))
    case "scotia": return one(Landmarks.scotiaPlaza(scale: s, rng: &rng))
    case "ccw": return one(Landmarks.commerceCourtWest(scale: s, rng: &rng))
    case "ccn": return one(Landmarks.commerceCourtNorth(scale: s, rng: &rng))
    case "rbc": return one(Landmarks.royalBankPlaza(w: 60, metres: 180, sign: true, scale: s, rng: &rng))
    case "brookfield": return one(Landmarks.brookfieldTower(w: 58, metres: 261, crown: RGBA(0xFF3848), scale: s, rng: &rng))
    case "glass": return one(Landmarks.glassTower(w: 54, metres: 218, tint: RGBA(0x1C3F78), crownLit: true, scale: s, rng: &rng))
    case "ltower": return one(Landmarks.lTower(scale: s, rng: &rng))
    case "home": return one(Landmarks.esplanade25(scale: s, rng: &rng))
    case "quack", "quack-gear", "quack-season", "quack-buys":
        // every pose side by side; "quack-gear" dresses him and gives him something to carry, "quack-season" puts him in
        // what he wears all the time and then what the clothes shop sells, "quack-buys" has him hold what each shop sells
        let kit = QuackArt.kit(scale: s)
        var out: [CALayer] = []
        func add(_ kind: QuackPose.Kind, _ wear: [Wear], _ carry: Carry?) {
            let pose = QuackPose(kind, kit: kit)
            pose.wear(wear)
            pose.hold(carry)
            let holder = CALayer()
            holder.anchorPoint = .zero
            holder.bounds = CGRect(x: 0, y: 0, width: 62, height: 62)
            holder.position = P(CGFloat(out.count % 6) * 62, -CGFloat(out.count / 6) * 66)
            pose.layer.position = P(31, 5)
            holder.addSublayer(pose.layer)
            out.append(holder)
        }
        for (i, kind) in QuackPose.Kind.allCases.enumerated() {
            let item = QuackArt.Item.allCases[(i + Int(seed)) % QuackArt.Item.allCases.count]
            switch name {
            case "quack": add(kind, [], nil)
            case "quack-gear": add(kind, i % 2 == 0 ? [.toque, .scarf] : [.snowCap, .scarf], .item(item))
            case "quack-season": add(kind, Env.dressing.attire, Env.dressing.usual)
            default: break
            }
        }
        if name == "quack-season" {
            for kind in QuackPose.Kind.allCases { add(kind, Env.dressing.attire + (Env.dressing.outfit(rng: &rng) ?? [.toque, .scarf]), Env.dressing.treat) }
        }
        if name == "quack-buys" {
            for d in [ShopArt.Display.fashion, .bakery, .cafe, .books, .toys, .flowers, .hockey, .gifts, .pub, .tree] {
                if let c = Env.dressing.purchase(d) { add(.front, Env.dressing.attire, c); add(.walk, Env.dressing.attire, c) }
            }
            if let t = Env.dressing.treat { add(.front, Env.dressing.attire, t); add(.walk, Env.dressing.attire, t) }
        }
        return out
    case "quack-items":
        let kit = QuackArt.kit(scale: s)
        var out: [CALayer] = []
        for (i, item) in QuackArt.Item.allCases.enumerated() {
            let holder = CALayer()
            holder.anchorPoint = .zero
            holder.bounds = CGRect(x: 0, y: 0, width: 24, height: 46)
            holder.position = P(CGFloat(i) * 24, 0)
            if let p = kit.part(.item(item), .front) { holder.addSublayer(p.layer(at: P(12, 16))) }
            out.append(holder)
        }
        return out
    case "trees":
        return all((0..<3).flatMap { Env.dressing.tree(at: P(CGFloat($0) * 230, 0), scale: s, rng: &rng) })
    case "centrepiece":
        return all(Env.dressing.centrepiece(at: P(0, 0), height: 210, scale: s, rng: &rng))
    case "props":
        return all((0..<8).flatMap { Env.dressing.prop(at: P(CGFloat($0) * 95, 0), scale: s, rng: &rng)?.layers ?? [] })
    case "parkpieces":
        return all((0..<8).flatMap { Env.dressing.parkPiece(at: P(CGFloat($0) * 60, 0), scale: s, rng: &rng) })
    case "ground":
        // three tiles of the verge, and a stretch of the park
        return (0..<3).map { imageLayer(StreetArt.groundTile(absX: CGFloat($0) * 240, width: 240, scale: s, seed: 5), origin: P(CGFloat($0) * 240, 0)) }
    case "royalyork": return one(Civic.royalYork(scale: s, rng: &rng))
    case "oldcityhall": return one(Civic.oldCityHall(scale: s, rng: &rng))
    case "cityhall": return one(Civic.cityHall(scale: s, rng: &rng))
    case "arena": return one(ArenaArt.scotiabankArena(scale: s, rng: &rng))
    case "tram": return [TramArt.streetcar(westbound: true, scale: s, rng: &rng)]
    case "tram-east": return [TramArt.streetcar(westbound: false, scale: s, rng: &rng)]
    case "stall": return all(MarketArt.stall(at: 0, name: "HOT CHOCOLATE", scale: s, rng: &rng))
    case "arch": return all(MarketArt.arch(at: 0, scale: s, rng: &rng))
    case "gazebo": return all(ParkArt.gazebo(at: P(60, 0), scale: s, rng: &rng))
    case "sign": return all(SquareArt.torontoSign(at: 0, scale: s, rng: &rng).layers)
    case "rink": return all(SquareArt.rink(at: 0, width: 470, scale: s, rng: &rng))
    case "shops":
        var out: [CALayer] = []
        var x: CGFloat = 0
        for i in 0..<5 {
            let o = ShopArt.building(&rng, shop: ShopArt.shops[(Int(seed) * 5 + i) % ShopArt.shops.count], scale: s)
            o.layer.position = P(x - o.padX, 0)
            out.append(o.layer)
            x += o.width
        }
        return out
    default: return nil
    }
}

// harness stack OUT.png IN.png...   — piles frames one above the other, for looking at a sequence
if mode == "stack", args.count >= 3 {
    let images = args[2...].compactMap { path -> CGImage? in
        guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }
    let w = images.map { $0.width }.max() ?? 1, h = images.reduce(0) { $0 + $1.height + 4 }
    guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { exit(1) }
    var y = h
    for img in images {
        y -= img.height + 4
        ctx.draw(img, in: CGRect(x: 0, y: y + 4, width: img.width, height: img.height))
    }
    guard let out = ctx.makeImage(),
          let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
    CGImageDestinationAddImage(dest, out, nil)
    exit(CGImageDestinationFinalize(dest) ? 0 : 1)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)

/// Draws a layer tree as it is on screen at this instant.
func snapshot(_ l: CALayer, _ size: CGSize, to path: String) {
    guard let ctx = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                              bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { return }
    (l.presentation() ?? l).render(in: ctx)
    guard let img = ctx.makeImage(), let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(dest, img, nil)
    CGImageDestinationFinalize(dest)
}

// The view as the system would run it, with its choices kept apart from the real ones.
if mode == "view" {
    Settings.module = "local.screensaver.QuackSeasons.test"
    func clean() {
        guard let d = Settings.store else { return }            // the same one throughout, or it does not stick
        for k in ["season", "holiday", "daypart", "weather", "showWord", "showWeather", "fahrenheit", "lastWeather", "lastWeatherDate"] { d.removeObject(forKey: k) }
        d.synchronize()
    }
    clean()
    func run(_ s: Double) { let end = Date().addingTimeInterval(s); while Date() < end { RunLoop.current.run(until: Date().addingTimeInterval(0.05)) } }
    let size = CGSize(width: 1400, height: 586)
    let w = NSWindow(contentRect: NSRect(x: -30000, y: -30000, width: size.width, height: size.height), styleMask: .borderless, backing: .buffered, defer: false)
    w.isReleasedWhenClosed = false
    guard let v = QuackSeasonsView(frame: NSRect(origin: .zero, size: size), isPreview: false), let l = v.layer else { print("FAIL: no view"); exit(1) }
    w.contentView = v
    w.orderFrontRegardless()
    v.startAnimation()
    run(7)
    print("live:", WeatherService.shared.reading.map { "\($0.weather) snow \($0.snowDepth) m" } ?? "no reading", "| \(Env.now.key) | \(Caption.heading())")
    snapshot(l, size, to: args[1] + "/view-1-live.png")
    // the options sheet: choose summer, by day, and OK
    guard v.hasConfigureSheet, let sheet = v.configureSheet else { print("FAIL: no options"); exit(1) }
    sheet.setFrameOrigin(NSPoint(x: -30000, y: -30000))
    sheet.appearance = NSAppearance(named: .aqua)           // dark text, for a picture with no background of its own
    sheet.orderFrontRegardless()
    run(0.3)
    func all<T: NSView>(_ v: NSView, _ t: T.Type) -> [T] { (v as? T).map { [$0] } ?? v.subviews.flatMap { all($0, t) } }
    if let c = sheet.contentView, let rep = c.bitmapImageRepForCachingDisplay(in: c.bounds) {
        c.cacheDisplay(in: c.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: args[1] + "/view-2-options.png"))
        let menus = all(c, NSPopUpButton.self)
        menus[0].selectItem(withTitle: "Summer")
        menus[2].selectItem(withTitle: "Day")
        menus[4].selectItem(withTitle: "Fahrenheit")
        all(c, NSButton.self).first { $0.title == "OK" }?.performClick(nil)
    }
    print("after OK:", Settings.prefs, "| \(Env.now.key) | layers \(l.sublayers?.count ?? 0) (two while one fades into the other)")
    run(1.6)
    snapshot(l, size, to: args[1] + "/view-3-between.png")
    run(4)
    print("settled: layers \(l.sublayers?.count ?? 0)")
    snapshot(l, size, to: args[1] + "/view-4-after.png")
    v.stopAnimation()
    print("stopped: layers \(l.sublayers?.count ?? 0)")
    clean()
    exit(0)
}

var rootLayer: CALayer
var scene: TorontoScene?
var saverView: ScreenSaverView?
let outPath: String
var artLayers: [CALayer] = []

if mode == "art" {
    guard args.count >= 3 else { exit(2) }
    outPath = args[2]
    var rng = RNG(seed)
    guard let layers = art(args[1], scale: artScale, rng: &rng) else { print("FAIL: no art called \(args[1])"); exit(1) }
    var box = CGRect.null
    for l in layers { box = box.union(l.frame) }
    box = box.insetBy(dx: -12, dy: -12)
    size = CGSize(width: (box.width * artScale).rounded(.up), height: (box.height * artScale).rounded(.up))
    backing = 1
    artLayers = layers
    rootLayer = CALayer()
    rootLayer.anchorPoint = .zero
    rootLayer.bounds = CGRect(origin: .zero, size: size)
    rootLayer.backgroundColor = Env.isNight ? CGColor(srgbRed: 0.07, green: 0.10, blue: 0.24, alpha: 1) : CGColor(srgbRed: 0.62, green: 0.74, blue: 0.84, alpha: 1)
    let world = CALayer()
    world.anchorPoint = .zero
    world.transform = CATransform3DConcat(CATransform3DMakeTranslation(-box.minX, -box.minY, 0), CATransform3DMakeScale(artScale, artScale, 1))
    for l in layers { world.addSublayer(l) }
    rootLayer.addSublayer(world)
    print(String(format: "art %@: %.0f x %.0f units", args[1], Double(box.width - 24), Double(box.height - 24)))
} else if mode == "bundle" {
    guard args.count >= 3 else { exit(2) }
    outPath = args[2]
    rootLayer = CALayer()
} else {
    outPath = args[1]
    rootLayer = CALayer()
}

let corner = NSScreen.main?.visibleFrame.origin ?? .zero
let window = NSWindow(contentRect: NSRect(x: show ? corner.x + 40 : -30000, y: show ? corner.y + 40 : -30000,
                                          width: size.width, height: size.height),
                      styleMask: .borderless, backing: .buffered, defer: false)
window.isReleasedWhenClosed = false

if mode == "bundle" {
    guard let bundle = Bundle(path: args[1]) else { print("FAIL: cannot open bundle at \(args[1])"); exit(1) }
    guard let cls = bundle.principalClass as? ScreenSaverView.Type else {
        print("FAIL: principal class missing or not a ScreenSaverView (\(String(describing: bundle.principalClass)))")
        exit(1)
    }
    print("bundle id: \(bundle.bundleIdentifier ?? "?")  principal class: \(NSStringFromClass(cls))")
    guard let v = cls.init(frame: NSRect(origin: .zero, size: size), isPreview: false) else { print("FAIL: init returned nil"); exit(1) }
    window.contentView = v
    v.startAnimation()
    saverView = v
    guard let l = v.layer else { print("FAIL: view has no layer"); exit(1) }
    rootLayer = l
} else {
    let host = NSView(frame: NSRect(origin: .zero, size: size))
    host.layer = CALayer()
    host.wantsLayer = true
    window.contentView = host
    if mode == "art" {
        host.layer!.addSublayer(rootLayer)
    } else {
        let t0 = CFAbsoluteTimeGetCurrent()
        let s = TorontoScene(size: size, backingScale: backing,
                             options: SceneOptions(seed: seed, timeScale: timeScale, santaSoon: flyover, tramSoon: tram, first: first, acts: acts,
                                                   walkerSoon: walker, fadeIn: 0, caption: wantsCaption))
        print("outside: \(Env.now.key)")
        print(String(format: "scene built in %.2fs  (%.0f units wide, %d strips)", CFAbsoluteTimeGetCurrent() - t0, Double(s.wu), s.strips.count))
        s.root.anchorPoint = .zero
        s.root.position = .zero
        host.layer!.addSublayer(s.root)
        scene = s
        rootLayer = s.root
    }
}

window.orderFrontRegardless()
let end = Date().addingTimeInterval(wait)
var ticks = 0
var worst = 0.0
let cpu0 = clock()
while Date() < end {
    let a = CFAbsoluteTimeGetCurrent()
    scene?.tick()
    worst = max(worst, CFAbsoluteTimeGetCurrent() - a)
    ticks += 1
    RunLoop.current.run(until: Date().addingTimeInterval(0.1))
}
CATransaction.flush()
print(String(format: "process CPU while running: %.2fs over %.1fs of wall time", Double(clock() - cpu0) / Double(CLOCKS_PER_SEC), wait))
let renderStart = CFAbsoluteTimeGetCurrent()

if let s = scene {
    let t = s.now
    let report = s.strips.map { strip -> String in
        let px = strip.layer.presentation()?.position.x ?? .nan
        return String(format: "%.0f/%.0f(%d)", Double(-px), Double(strip.offset(at: t)), strip.itemCount)
    }
    print("strips shown/expected offset (items): " + report.joined(separator: "  "))
    print(String(format: "ticks: %d, slowest %.1f ms", ticks, worst * 1000))
    if ProcessInfo.processInfo.environment["QUACK_DEBUG"] != nil { print(s.quackState) }
}

let pres = modelOnly ? nil : rootLayer.presentation()
print("rendering \(pres == nil ? "model" : "presentation") tree")
let pw = Int(size.width * backing), ph = Int(size.height * backing)
guard let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue) else { exit(1) }
ctx.setFillColor(CGColor(gray: 0, alpha: 1))
ctx.fill(CGRect(x: 0, y: 0, width: pw, height: ph))
ctx.scaleBy(x: backing, y: backing)
(pres ?? rootLayer).render(in: ctx)
print(String(format: "software render of the frame took %.1fs (harness only; the real saver is composited on the GPU)", CFAbsoluteTimeGetCurrent() - renderStart))
guard let img = ctx.makeImage(),
      let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: outPath) as CFURL, UTType.png.identifier as CFString, 1, nil) else { exit(1) }
CGImageDestinationAddImage(dest, img, nil)
print(CGImageDestinationFinalize(dest) ? "wrote \(outPath) (\(pw)x\(ph))" : "FAIL: could not write \(outPath)")
saverView?.stopAnimation()
exit(0)
