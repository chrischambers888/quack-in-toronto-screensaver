import AppKit
import QuartzCore
import CoreText

/// Where everything stands, in design units (the screen is always 1000 units tall).
enum Layout {
    static let skyBase: CGFloat = 60            // far towers and the skyline stand here
    static let midBase: CGFloat = 84            // the middle distance
    static let landmarkGround: CGFloat = 256    // height, within the skyline strip, at which landmarks "start";
                                                // everything below is hidden behind nearer rows of buildings
    static let nearBase: CGFloat = 100          // the sidewalk the storefronts stand on
    static let nearZoom: CGFloat = 1.25         // the storefront layer is drawn this much larger than its design size
    static let railY: CGFloat = 80              // streetcar tracks
    static let metre: CGFloat = 1.18            // skyline units per metre of real building
}

/// A finished piece of art: a layer whose bottom-left is the canvas corner.
struct ArtOut {
    let layer: CALayer
    let width: CGFloat          // footprint, without the transparent margin
    let padX: CGFloat           // transparent margin left and right
    var doors: [CGFloat] = []   // centres of doors, measured from the left of the footprint
    var windows: [CGFloat] = [] // centres of shop windows, likewise
}

typealias Placed = [(plane: Int, layer: CALayer)]

// MARK: - Drawing shorthands

@inline(__always) func R(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> CGRect {
    CGRect(x: x, y: y, width: w, height: h)
}

func fillRect(_ ctx: CGContext, _ r: CGRect, _ c: RGBA) {
    ctx.setFillColor(c.cg)
    ctx.fill(r)
}

func fillRound(_ ctx: CGContext, _ r: CGRect, _ rad: CGFloat, _ c: RGBA) {
    guard r.width > 0.01, r.height > 0.01 else { return }
    let k = max(0, min(rad, min(r.width, r.height) / 2))
    ctx.addPath(CGPath(roundedRect: r, cornerWidth: k, cornerHeight: k, transform: nil))
    ctx.setFillColor(c.cg)
    ctx.fillPath()
}

func fillEllipse(_ ctx: CGContext, _ r: CGRect, _ c: RGBA) {
    ctx.setFillColor(c.cg)
    ctx.fillEllipse(in: r)
}

/// Fills `rect` with a bottom-to-top gradient.
func vGradient(_ ctx: CGContext, _ rect: CGRect, _ stops: [(CGFloat, RGBA)]) {
    ctx.saveGState()
    ctx.clip(to: rect)
    ctx.drawLinearGradient(makeGradient(stops), start: P(rect.minX, rect.minY), end: P(rect.minX, rect.maxY),
                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.restoreGState()
}

/// Fills `rect` with a left-to-right gradient.
func hGradient(_ ctx: CGContext, _ rect: CGRect, _ stops: [(CGFloat, RGBA)]) {
    ctx.saveGState()
    ctx.clip(to: rect)
    ctx.drawLinearGradient(makeGradient(stops), start: P(rect.minX, rect.minY), end: P(rect.maxX, rect.minY),
                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    ctx.restoreGState()
}

func clipped(_ ctx: CGContext, to pts: [CGPoint], _ body: () -> Void) {
    guard pts.count > 2 else { return }
    ctx.saveGState()
    ctx.beginPath()
    ctx.addLines(between: pts)
    ctx.closePath()
    ctx.clip()
    body()
    ctx.restoreGState()
}

/// A glow squashed into an ellipse: light pooled on the ground, or spilling from a wide window.
func drawPool(_ ctx: CGContext, at p: CGPoint, rx: CGFloat, ry: CGFloat, color: RGBA, alpha: CGFloat, additive: Bool = true) {
    guard rx > 0.1, ry > 0.1 else { return }
    ctx.saveGState()
    ctx.translateBy(x: p.x, y: p.y)
    ctx.scaleBy(x: 1, y: ry / rx)
    drawGlow(ctx, at: .zero, radius: rx, color: color, alpha: alpha, additive: additive)
    ctx.restoreGState()
}

func starPoints(_ c: CGPoint, _ outer: CGFloat, _ inner: CGFloat, points: Int = 5) -> [CGPoint] {
    var out: [CGPoint] = []
    for i in 0..<(points * 2) {
        let a = CGFloat(i) / CGFloat(points * 2) * 2 * .pi + .pi / 2
        let rad = i % 2 == 0 ? outer : inner
        out.append(P(c.x + cos(a) * rad, c.y + sin(a) * rad))
    }
    return out
}

/// The eleven-point leaf. `base` is the foot of the stem, `size` the overall height.
func mapleLeaf(_ base: CGPoint, _ size: CGFloat) -> [CGPoint] {
    let half: [(CGFloat, CGFloat)] = [
        (0, 1.0), (0.10, 0.80), (0.20, 0.86), (0.16, 0.56), (0.32, 0.70), (0.36, 0.62), (0.50, 0.66),
        (0.44, 0.50), (0.52, 0.44), (0.28, 0.24), (0.31, 0.14), (0.035, 0.19), (0.035, 0),
    ]
    var pts = half.map { P(base.x + $0.0 * size, base.y + $0.1 * size) }
    pts += half.reversed().dropLast().map { P(base.x - $0.0 * size, base.y + $0.1 * size) }
    return pts
}

// MARK: - Text

func makeFont(_ name: String, _ size: CGFloat) -> CTFont { CTFontCreateWithName(name as CFString, size, nil) }

func textWidth(_ s: String, _ font: CTFont, kern: CGFloat = 0) -> CGFloat {
    var attrs: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): font]
    if kern != 0 { attrs[NSAttributedString.Key(kCTKernAttributeName as String)] = kern }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    return CGFloat(CTLineGetTypographicBounds(line, nil, nil, nil))
}

/// The largest size of `name`, up to `maxSize`, at which `s` fits in `maxWidth`.
func fittedFont(_ name: String, _ s: String, maxWidth: CGFloat, maxSize: CGFloat, kern: CGFloat = 0) -> CTFont {
    let w = max(0.1, textWidth(s, makeFont(name, 10), kern: kern * 10 / maxSize))
    return makeFont(name, min(maxSize, 10 * maxWidth / w))
}

func drawLabel(_ ctx: CGContext, _ s: String, font: CTFont, center: CGPoint, color: RGBA, kern: CGFloat = 0) {
    var attrs: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color.cg,
    ]
    if kern != 0 { attrs[NSAttributedString.Key(kCTKernAttributeName as String)] = kern }
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    let b = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(x: center.x - b.midX, y: center.y - b.midY)
    CTLineDraw(line, ctx)
}

/// Lettering that gives off light: a soft halo in `color` under a near-white core. By day it is only painted
/// letters, in their own colour; give the tone of the bitmap they are in, so that they come out of it as they went in.
func drawLitLabel(_ ctx: CGContext, _ s: String, font: CTFont, center: CGPoint, color: RGBA, blur: CGFloat,
                  core: CGFloat = 0.7, kern: CGFloat = 0, tone: Tone = .none) {
    if Env.isDay {
        let shade = CTFontGetSize(font) * 0.045
        drawLabel(ctx, s, font: font, center: P(center.x + shade, center.y - shade), color: RGBA(0x04060E, 0.5), kern: kern)
        drawLabel(ctx, s, font: font, center: center, color: tone.undo(color.scaled(0.93)), kern: kern)
        return
    }
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: blur, color: color.with(0.95 * Light.lamp).cg)
    drawLabel(ctx, s, font: font, center: center, color: color, kern: kern)
    drawLabel(ctx, s, font: font, center: center, color: color, kern: kern)
    ctx.restoreGState()
    drawLabel(ctx, s, font: font, center: center, color: color.mix(.white, core * (0.35 + 0.65 * Light.lamp)), kern: kern)
}

// MARK: - Daylight

extension Tone {
    /// The colour to draw with so that it comes out of this tone as `c`, or as near to it as it can.
    func undo(_ c: RGBA) -> RGBA {
        if identity { return c }
        let w = (r: (c.r - lift.0) / max(0.01, gain.0), g: (c.g - lift.1) / max(0.01, gain.1), b: (c.b - lift.2) / max(0.01, gain.2))
        let l = 0.2126 * w.r + 0.7152 * w.g + 0.0722 * w.b
        func f(_ v: CGFloat) -> CGFloat { max(0, min(1, l + (v - l) / max(0.05, saturation))) }
        return RGBA(r: f(w.r), g: f(w.g), b: f(w.b), a: c.a)
    }
}

/// What things look like in the sun. The night picture is drawn in night colours, and for most things lifting those is
/// enough; but brick, stone, copper and window glass are another colour altogether by day. Each of these takes the
/// colour of the night picture and the one to be seen on a sunny day, and gives the one to draw with now, in a bitmap
/// that will be given the tone of that depth. Cloud and dusk then dim it along with everything else.
enum Daylit {
    /// None of the daytime colours at night, all of them by day.
    static var amount: CGFloat {
        switch Env.daypart {
        case .night: return 0
        case .dusk: return 0.5
        case .dawn: return 0.6
        case .day: return 1
        }
    }
    private static func pick(_ night: RGBA, _ day: RGBA, _ sun: Tone, low: CGFloat) -> RGBA {
        switch Env.daypart {
        case .night: return night
        case .day: return sun.undo(day)
        case .dawn, .dusk: return night.mix(day.mix(RGBA(0x2A2444), low).with(day.a), amount)
        }
    }
    static func near(_ night: RGBA, _ day: RGBA) -> RGBA { pick(night, day, Light.sunNear, low: 0.34) }
    static func mid(_ night: RGBA, _ day: RGBA) -> RGBA { pick(night, day, Light.sunMid, low: 0.5) }
    static func skyline(_ night: RGBA, _ day: RGBA) -> RGBA { pick(night, day, Light.sunSkyline, low: 0.5) }
    static func far(_ night: RGBA, _ day: RGBA) -> RGBA { pick(night, day, Light.sunFar, low: 0.5) }

    /// What a window or a lamp that is lit at night looks like with the sun on it: dark glass with a little sky.
    static let glass = RGBA(0x5E7E9C)

    /// The sky in a wall of glass: slanting bands of it across the panes, none of it at night. `panes` are in the
    /// drawing's coordinates, `rect` the whole wall. Draw it after the unlit panes and before anything lit.
    static func sky(_ ctx: CGContext, in panes: [CGRect], of rect: CGRect, strength: CGFloat = 1, seed: CGFloat) {
        let k = strength * (Env.isDay ? 1 : amount * 0.45)
        guard k > 0.01, !panes.isEmpty, rect.width > 1, rect.height > 1 else { return }
        let c = Env.isDay ? RGBA(0xE8F4FF) : RGBA(0xFFC8B0)
        ctx.saveGState()
        ctx.clip(to: panes)
        vGradient(ctx, rect, [(0, c.with(0)), (0.5, c.with(0.04 * k)), (1, c.with(0.15 * k))])
        let n = 2 + Int(hash01(Int(seed * 7), 31) * 2.9)
        for i in 0..<n {                                            // a few broad bands, all leaning the same way
            let y = rect.minY + rect.height * hash01(i + Int(seed * 13), 32)
            let h = rect.width * (0.25 + 0.7 * hash01(i + Int(seed * 17), 33))
            let lean = rect.width * 0.55
            fillPoly(ctx, [P(rect.minX, y), P(rect.maxX, y + lean), P(rect.maxX, y + lean + h), P(rect.minX, y + h)],
                     c.with((0.07 + 0.09 * hash01(i + Int(seed * 19), 34)) * k))
        }
        ctx.restoreGState()
    }

    /// The street and the sky mirrored in a shop window or a glass door, over whatever is inside. Nothing at night.
    static func shine(_ ctx: CGContext, _ rect: CGRect, seed: CGFloat, strength: CGFloat = 1) {
        let k = strength * (Env.isDay ? 1 : amount * 0.5)
        guard k > 0.01, rect.width > 1, rect.height > 1 else { return }
        ctx.saveGState()
        ctx.clip(to: rect)
        vGradient(ctx, rect, [(0, RGBA(0xDDEEFF, 0)), (0.45, RGBA(0xDDEEFF, 0.03 * k)), (1, RGBA(0xDDEEFF, 0.28 * k))])
        var x = rect.minX - rect.height * 0.4 + 9 * hash01(Int(seed * 5), 51), i = 0
        while x < rect.maxX {
            let w = 2.4 + 6.5 * hash01(i + Int(seed * 3), 52), lean = rect.height * 0.62
            fillPoly(ctx, [P(x, rect.minY), P(x + w, rect.minY), P(x + w + lean, rect.maxY), P(x + lean, rect.maxY)], RGBA(0xF2F8FF, 0.13 * k))
            x += w + 13 + 26 * hash01(i + Int(seed * 9), 53)
            i += 1
        }
        ctx.restoreGState()
    }

    /// A single pane close to, filling `rect`: `night` is its colour after dark.
    static func pane(_ ctx: CGContext, _ rect: CGRect, night: RGBA, seed: CGFloat) {
        guard !Env.isNight else {
            fillRect(ctx, rect, night)
            return
        }
        let low = near(night, RGBA(0x4A6482)), high = near(night, Env.isDay ? RGBA(0xA9CBE6) : RGBA(0xE8A08C))
        vGradient(ctx, rect, [(0, low), (0.35, low.mix(high, 0.35)), (1, high)])
        ctx.saveGState()
        ctx.clip(to: rect)
        let x = rect.minX + rect.width * (0.1 + 0.6 * hash01(Int(seed * 11), 41)), w = rect.width * 0.3
        fillPoly(ctx, [P(x, rect.minY), P(x + w, rect.minY), P(x + w + rect.height * 0.5, rect.maxY), P(x + rect.height * 0.5, rect.maxY)],
                 RGBA(0xFFFFFF, 0.16 * amount))
        ctx.restoreGState()
    }
}

// MARK: - Things that move

/// Collects the parts of a picture that animate (bulbs, windows that switch on and off, beacons)
/// while the still part is being drawn, then stacks them on top of it as separate layers.
/// Positions are given in the same coordinates the drawing uses; `offset` is where that
/// drawing's origin sits on the canvas.
final class FX {
    var offset = CGPoint.zero
    private(set) var toggles: [(CGRect, RGBA)] = []
    private(set) var screens: [CGRect] = []
    private(set) var beacons: [(CGPoint, CGFloat)] = []
    private(set) var bulbs: [(p: CGPoint, c: RGBA, g: Int, rad: CGFloat)] = []
    private var overlays: [CALayer] = []
    private var counter = 0

    static var festive: [RGBA] { Env.dressing.lights.festive }
    static var pair: [RGBA] { Env.dressing.lights.pair }
    static var warmWhite: [RGBA] { Env.dressing.lights.warm }
    static let iceWhite = [RGBA(0xDCEBFF)]
    /// What garlands are made of, or a bare wire.
    static var garland: RGBA { Env.dressing.lights.garland ?? RGBA(0x05050C, 0.75) }
    /// The thickness of a garland, or of the bare wire there is instead of one.
    static func garlandWidth(_ w: CGFloat) -> CGFloat { Env.dressing.lights.garland == nil ? 0.45 : w }

    var hasBulbs: Bool { !bulbs.isEmpty }

    /// The colour of a window with somebody at home, in a layer of its own: pale against the daylight.
    static func window(_ c: RGBA) -> RGBA { Env.isDay ? c.mix(RGBA(0xFFF0D0), 0.6).with(0.45 * c.a) : c }

    func toggle(_ rc: CGRect, _ c: RGBA) { toggles.append((rc.offsetBy(dx: offset.x, dy: offset.y), c)) }
    func screen(_ rc: CGRect) { screens.append(rc.offsetBy(dx: offset.x, dy: offset.y)) }
    func beacon(_ p: CGPoint, size: CGFloat) { beacons.append((P(p.x + offset.x, p.y + offset.y), size)) }

    func bulb(_ p: CGPoint, _ c: RGBA, rad: CGFloat = 1.15) {
        bulbs.append((P(p.x + offset.x, p.y + offset.y), c, counter % 3, rad))
        counter += 1
    }

    /// Adds a ready-made layer whose position is in drawing coordinates.
    func overlay(_ l: CALayer) {
        l.position = P(l.position.x + offset.x, l.position.y + offset.y)
        overlays.append(l)
    }

    /// A string of lights along a polyline, sagging between supports. Draws the wire and the
    /// unlit bulbs now; the glow is added as animated layers by `finish`.
    func string(_ ctx: CGContext, _ line: [CGPoint], sag: CGFloat, spacing: CGFloat = 6.2, span: CGFloat = 44,
                colors: [RGBA], rad: CGFloat = 1.15, wire: RGBA? = RGBA(0x05050C, 0.75), wireWidth: CGFloat = 0.45) {
        guard line.count > 1 else { return }
        var pts: [CGPoint] = []
        var placed: [(CGPoint, RGBA)] = []
        for i in 0..<(line.count - 1) {
            let a = line[i], b = line[i + 1]
            let len = hypot(b.x - a.x, b.y - a.y)
            let spans = max(1, Int((len / span).rounded()))
            for sp in 0..<spans {
                let p0 = lerp(a, b, CGFloat(sp) / CGFloat(spans)), p1 = lerp(a, b, CGFloat(sp + 1) / CGFloat(spans))
                let n = max(2, Int(hypot(p1.x - p0.x, p1.y - p0.y) / spacing))
                for j in 0...n {
                    let t = CGFloat(j) / CGFloat(n)
                    var p = lerp(p0, p1, t)
                    p.y -= sag * 4 * t * (1 - t)
                    pts.append(p)
                    if j > 0 && j < n {
                        placed.append((P(p.x, p.y - rad), colors[(counter + placed.count) % colors.count]))
                    }
                }
            }
        }
        if let wire {
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)
            strokeLine(ctx, pts, wire, wireWidth)
            ctx.setLineCap(.butt)
        }
        for (p, c) in placed {
            fillCircle(ctx, p, rad * 0.95, c.with(0.5))
            bulb(p, c, rad: rad)
        }
    }

    /// 0 chases, 1 breathes, 2 stays on, 3 twinkles at random.
    func finish(_ bmp: Bitmap, scale: CGFloat, rng r: inout RNG, pattern: Int? = nil) -> CALayer {
        let container = plainLayer()
        container.bounds = CGRect(origin: .zero, size: bmp.size)
        container.addSublayer(imageLayer(bmp, origin: .zero))

        for (rc, c) in toggles where Light.lit >= 0.99 || r.chance(Light.lit) {
            let l = plainLayer()
            l.bounds = CGRect(origin: .zero, size: rc.size)
            l.position = rc.origin
            l.backgroundColor = FX.window(c).cg
            let onFirst = r.chance(0.5)
            let v: [CGFloat] = onFirst ? [1, 1, 0, 0, 1] : [0, 0, 1, 1, 0]
            let split = r.range(0.3, 0.7)
            Anim.keyframes(l, values: v, keyTimes: [0, split - 0.012, split, 0.988, 1], duration: CFTimeInterval(r.range(24, 80)), phase: r.unit())
            container.addSublayer(l)
        }
        for rc in screens where !Env.isDay {
            let l = plainLayer()
            l.bounds = CGRect(origin: .zero, size: rc.size)
            l.position = rc.origin
            l.backgroundColor = RGBA(0x86B6FF).cg
            var vals: [CGFloat] = [], times: [CGFloat] = []
            let n = 26
            for i in 0...n {
                vals.append(i == n ? 0.6 : r.range(0.35, 0.95))
                times.append(CGFloat(i) / CGFloat(n))
            }
            vals[0] = 0.6
            Anim.keyframes(l, values: vals, keyTimes: times, duration: CFTimeInterval(r.range(7, 11)), phase: r.unit())
            container.addSublayer(l)
        }
        if !bulbs.isEmpty {
            var box = CGRect(origin: bulbs[0].p, size: .zero)
            var big: CGFloat = 1
            for b in bulbs {
                box = box.union(CGRect(origin: b.p, size: .zero))
                big = max(big, b.rad)
            }
            let pad = big * 6.5 + 1
            box = box.insetBy(dx: -pad, dy: -pad)
            let pat = pattern ?? r.int(0, 3)
            let all = bulbs
            for g in 0..<3 {
                let gb = makeBitmap(box.width, box.height, scale: scale) { ctx in
                    for b in all where b.g == g {
                        let q = P(b.p.x - box.minX, b.p.y - box.minY)
                        drawGlow(ctx, at: q, radius: b.rad * 6, color: b.c, alpha: 0.6)
                        fillCircle(ctx, q, b.rad * 1.08, b.c.mix(.white, 0.45))
                    }
                }
                let l = imageLayer(gb, origin: box.origin)
                let dim = plainLayer()                                  // by day the bulbs hardly show
                dim.opacity = Float(Light.bulbs)
                dim.addSublayer(l)
                switch pat {
                case 0:
                    Anim.keyframes(l, values: [1, 1, 0.1, 0.1, 1], keyTimes: [0, 0.30, 0.37, 0.93, 1], duration: 1.8, phase: CGFloat(g) / 3)
                case 1:
                    Anim.pulse(l, lo: 0.2, hi: 1, period: CFTimeInterval(r.range(2.6, 4.2)), phase: CGFloat(g) / 3)
                case 3:
                    var vals: [CGFloat] = [], times: [CGFloat] = []
                    let n = 12
                    for i in 0...n {
                        vals.append(r.chance(0.3) ? r.range(0.15, 0.5) : r.range(0.8, 1))
                        times.append(CGFloat(i) / CGFloat(n))
                    }
                    vals[n] = vals[0]
                    Anim.keyframes(l, values: vals, keyTimes: times, duration: CFTimeInterval(r.range(5, 9)), phase: r.unit())
                default:
                    break
                }
                container.addSublayer(dim)
            }
        }
        for l in overlays { container.addSublayer(l) }
        if !beacons.isEmpty {
            let b = BuildingArt.beacon(scale: scale)
            for (p, size) in beacons {
                let l = centeredImageLayer(b, center: p)
                l.bounds = CGRect(x: 0, y: 0, width: size, height: size)
                Anim.pulse(l, lo: 0.12, hi: Env.isDay ? 0.6 : 1, period: CFTimeInterval(r.range(1.9, 2.8)), phase: r.unit())
                container.addSublayer(l)
            }
        }
        return container
    }
}
