// Test harness: renders the saver off-screen to a PNG so the picture can be checked without
// installing it. Not part of the screen saver.
//
//   harness scene  OUT.png [--size WxH] [--backing N] [--seed N] [--wait S] [--timescale K] [--santa] [--tram] [--first NAME] [--model]
//   harness bundle PATH.saver OUT.png [--size WxH] [--wait S]
//   harness art    NAME OUT.png [--scale N] [--seed N] [--wait S]      one piece of art on its own
//   harness crop   IN.png OUT.png X Y W H                              (pixels, origin top-left)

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
let santa = flag("--santa")
let tram = flag("--tram")
let modelOnly = flag("--model")
let show = flag("--show")          // put the window on screen (bottom-left) instead of off-screen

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
    case "quack", "quack-gear":
        // every pose side by side; "quack-gear" dresses him and gives him something to carry
        let kit = QuackArt.kit(scale: s)
        var out: [CALayer] = []
        for (i, kind) in QuackPose.Kind.allCases.enumerated() {
            let pose = QuackPose(kind, kit: kit)
            if name == "quack-gear" {
                pose.setGear(toque: i % 2 == 0, scarf: true, snow: i % 2 == 1)
                let item = QuackArt.Item.allCases[(i + Int(seed)) % QuackArt.Item.allCases.count]
                pose.hold(kit.item(item), kind: item)
            }
            let holder = CALayer()
            holder.anchorPoint = .zero
            holder.bounds = CGRect(x: 0, y: 0, width: 52, height: 52)
            holder.position = P(CGFloat(i) * 52, 0)
            pose.layer.position = P(26, 5)
            holder.addSublayer(pose.layer)
            out.append(holder)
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
            holder.addSublayer(kit.item(item).layer(at: P(12, 16)))
            out.append(holder)
        }
        return out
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
    rootLayer.backgroundColor = CGColor(srgbRed: 0.07, green: 0.10, blue: 0.24, alpha: 1)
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
                             options: SceneOptions(seed: seed, timeScale: timeScale, santaSoon: santa, tramSoon: tram, first: first, acts: acts))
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
