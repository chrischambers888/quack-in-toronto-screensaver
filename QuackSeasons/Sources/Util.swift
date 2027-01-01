import AppKit
import QuartzCore
import CoreText

// MARK: - Deterministic randomness

/// SplitMix64. Every scene is grown from one seed, so a given seed always draws the same city.
struct RNG {
    private var s: UInt64
    init(_ seed: UInt64) { s = seed ^ 0x5DEECE66D }

    mutating func next() -> UInt64 {
        s &+= 0x9E3779B97F4A7C15
        var z = s
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
    mutating func unit() -> CGFloat { CGFloat(next() >> 11) * (1.0 / 9007199254740992.0) }
    mutating func range(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * unit() }
    mutating func range(_ r: ClosedRange<CGFloat>) -> CGFloat { range(r.lowerBound, r.upperBound) }
    mutating func int(_ a: Int, _ b: Int) -> Int { b <= a ? a : a + Int(next() % UInt64(b - a + 1)) }
    mutating func chance(_ p: CGFloat) -> Bool { unit() < p }
    mutating func pick<T>(_ a: [T]) -> T { a[Int(next() % UInt64(a.count))] }
    /// Roughly normal, standard deviation 1.
    mutating func gauss() -> CGFloat { (unit() + unit() + unit() + unit() - 2) * 1.732 }
    mutating func fork() -> RNG { RNG(next()) }
}

func hash01(_ i: Int, _ seed: UInt64) -> CGFloat {
    var z = UInt64(bitPattern: Int64(i)) &* 0x9E3779B97F4A7C15 &+ seed
    z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
    z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
    z ^= z >> 31
    return CGFloat(z >> 11) * (1.0 / 9007199254740992.0)
}

/// Smooth 1-D value noise in 0…1.
func noise1(_ x: CGFloat, _ seed: UInt64) -> CGFloat {
    let i = x.rounded(.down)
    let f = x - i
    let u = f * f * (3 - 2 * f)
    return hash01(Int(i), seed) * (1 - u) + hash01(Int(i) + 1, seed) * u
}

// MARK: - Small maths helpers

@inline(__always) func P(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
@inline(__always) func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
@inline(__always) func lerp(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
    P(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
}
func smooth(_ e0: CGFloat, _ e1: CGFloat, _ x: CGFloat) -> CGFloat {
    let t = max(0, min(1, (x - e0) / (e1 - e0)))
    return t * t * (3 - 2 * t)
}

// MARK: - Colour

let sRGBSpace = CGColorSpace(name: CGColorSpace.sRGB)!

struct RGBA {
    var r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat

    init(r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat = 1) { self.r = r; self.g = g; self.b = b; self.a = a }
    init(_ hex: UInt32, _ alpha: CGFloat = 1) {
        r = CGFloat((hex >> 16) & 0xFF) / 255
        g = CGFloat((hex >> 8) & 0xFF) / 255
        b = CGFloat(hex & 0xFF) / 255
        a = alpha
    }
    var cg: CGColor { CGColor(colorSpace: sRGBSpace, components: [r, g, b, a])! }
    func with(_ alpha: CGFloat) -> RGBA { RGBA(r: r, g: g, b: b, a: alpha) }
    func mix(_ o: RGBA, _ t: CGFloat) -> RGBA {
        RGBA(r: lerp(r, o.r, t), g: lerp(g, o.g, t), b: lerp(b, o.b, t), a: lerp(a, o.a, t))
    }
    func scaled(_ k: CGFloat) -> RGBA { RGBA(r: min(1, r * k), g: min(1, g * k), b: min(1, b * k), a: a) }
    var key: UInt32 { (UInt32(r * 255) << 16) | (UInt32(g * 255) << 8) | UInt32(b * 255) }

    static let white = RGBA(0xFFFFFF)
    static let black = RGBA(0x000000)
}

func makeGradient(_ stops: [(CGFloat, RGBA)]) -> CGGradient {
    CGGradient(colorsSpace: sRGBSpace,
               colors: stops.map { $0.1.cg } as CFArray,
               locations: stops.map { $0.0 })!
}

/// Soft radial falloff gradients, cached per colour (they are drawn thousands of times).
enum GlowCache {
    private static var cache: [UInt32: CGGradient] = [:]
    static func gradient(for c: RGBA) -> CGGradient {
        if let g = cache[c.key] { return g }
        let g = makeGradient([(0, c.with(1)), (0.22, c.with(0.52)), (0.55, c.with(0.14)), (1, c.with(0))])
        cache[c.key] = g
        return g
    }
}

/// Additive glows are taken to come from lamps, so they fade by day; pass `lamp: false` for
/// light that does not (the sun, the moon, a firework). Glows that are not additive are paint.
func drawGlow(_ ctx: CGContext, at p: CGPoint, radius: CGFloat, color: RGBA, alpha: CGFloat, additive: Bool = true, lamp: Bool = true) {
    let alpha = additive && lamp ? alpha * Light.lamp : alpha
    guard alpha > 0.004 else { return }
    ctx.saveGState()
    if additive { ctx.setBlendMode(.plusLighter) }
    ctx.setAlpha(max(0, min(1, alpha)))
    ctx.drawRadialGradient(GlowCache.gradient(for: color), startCenter: p, startRadius: 0,
                           endCenter: p, endRadius: radius, options: [])
    ctx.restoreGState()
}

func fillCircle(_ ctx: CGContext, _ c: CGPoint, _ r: CGFloat, _ color: RGBA) {
    ctx.setFillColor(color.cg)
    ctx.fillEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
}

func fillPoly(_ ctx: CGContext, _ pts: [CGPoint], _ color: RGBA) {
    guard pts.count > 2 else { return }
    ctx.beginPath()
    ctx.addLines(between: pts)
    ctx.closePath()
    ctx.setFillColor(color.cg)
    ctx.fillPath()
}

func strokeLine(_ ctx: CGContext, _ pts: [CGPoint], _ color: RGBA, _ width: CGFloat) {
    guard pts.count > 1 else { return }
    ctx.beginPath()
    ctx.addLines(between: pts)
    ctx.setStrokeColor(color.cg)
    ctx.setLineWidth(width)
    ctx.strokePath()
}

// MARK: - Bitmaps and layers

struct Bitmap {
    let image: CGImage?
    let size: CGSize          // in design units
    static let empty = Bitmap(image: nil, size: .zero)
}

let bitmapInfo = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue

/// Draws into a transparent bitmap. `w`/`h` are design units; `scale` is pixels per unit.
/// `tone` re-lights the finished picture for the time of day: pass `Light.near` for anything on
/// the street, `Light.mid`, `Light.skyline` or `Light.far` for things further off, and leave it
/// out for anything that gives off its own light.
func makeBitmap(_ w: CGFloat, _ h: CGFloat, scale: CGFloat, tone: Tone = .none, _ draw: (CGContext) -> Void) -> Bitmap {
    var s = scale
    let longest = max(w, h) * s
    if longest > 8192 { s *= 8192 / longest }
    let pw = max(1, Int((w * s).rounded(.up))), ph = max(1, Int((h * s).rounded(.up)))
    guard let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0,
                              space: sRGBSpace, bitmapInfo: bitmapInfo) else { return .empty }
    ctx.scaleBy(x: s, y: s)
    draw(ctx)
    tone.apply(to: ctx, width: pw, height: ph)
    guard let img = ctx.makeImage() else { return .empty }
    return Bitmap(image: img, size: CGSize(width: CGFloat(pw) / s, height: CGFloat(ph) / s))
}

/// Implicit animations are never wanted here: everything that moves has an explicit animation.
let noActions: [String: CAAction] = [
    "position": NSNull(), "bounds": NSNull(), "opacity": NSNull(), "contents": NSNull(),
    "sublayers": NSNull(), "transform": NSNull(), "hidden": NSNull(), "backgroundColor": NSNull(),
]

func plainLayer() -> CALayer {
    let l = CALayer()
    l.actions = noActions
    l.anchorPoint = .zero
    return l
}

/// A layer showing `bmp`, with its bottom-left corner at `origin`.
func imageLayer(_ bmp: Bitmap, origin: CGPoint) -> CALayer {
    let l = plainLayer()
    l.contents = bmp.image
    l.bounds = CGRect(origin: .zero, size: bmp.size)
    l.position = origin
    l.contentsGravity = .resize
    l.minificationFilter = .linear
    l.magnificationFilter = .linear
    return l
}

/// Same, but anchored at its centre.
func centeredImageLayer(_ bmp: Bitmap, center: CGPoint) -> CALayer {
    let l = imageLayer(bmp, origin: .zero)
    l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
    l.position = center
    return l
}

// MARK: - Looping opacity animations (all run in the render server, not on a timer)

enum Anim {
    static func keyframes(_ l: CALayer, values: [CGFloat], keyTimes: [CGFloat], duration: CFTimeInterval, phase: CGFloat) {
        let a = CAKeyframeAnimation(keyPath: "opacity")
        a.values = values.map { NSNumber(value: Double($0)) }
        a.keyTimes = keyTimes.map { NSNumber(value: Double($0)) }
        a.duration = duration
        a.repeatCount = .infinity
        a.timeOffset = duration * CFTimeInterval(phase)
        l.opacity = Float(values[0])
        l.add(a, forKey: "blink")
    }

    static func pulse(_ l: CALayer, lo: CGFloat, hi: CGFloat, period: CFTimeInterval, phase: CGFloat) {
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = NSNumber(value: Double(lo))
        a.toValue = NSNumber(value: Double(hi))
        a.duration = period / 2
        a.autoreverses = true
        a.repeatCount = .infinity
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        a.timeOffset = period * CFTimeInterval(phase)
        l.opacity = Float(hi)
        l.add(a, forKey: "pulse")
    }
}

// MARK: - Shared drawing: snow resting on an edge

/// Lays a lumpy blanket of snow on top of a polyline (a roofline, a ledge, a branch): as much of
/// it as is lying about at the moment, and none at all out of season.
func drawSnow(_ ctx: CGContext, along pts: [CGPoint], thick: CGFloat, color: RGBA, seed: UInt64, highlight: Bool = false) {
    guard pts.count > 1, Env.snowy else { return }
    let thick = thick * lerp(0.1, 1, Env.cover)
    var lens: [CGFloat] = []
    var total: CGFloat = 0
    for i in 0..<(pts.count - 1) {
        let l = hypot(pts[i + 1].x - pts[i].x, pts[i + 1].y - pts[i].y)
        lens.append(l)
        total += l
    }
    guard total > 0.5 else { return }
    let step = max(1.0, min(3.0, thick * 0.6))
    let n = max(2, Int(total / step))
    var base: [CGPoint] = [], top: [CGPoint] = []
    base.reserveCapacity(n + 1)
    top.reserveCapacity(n + 1)
    for k in 0...n {
        let d = total * CGFloat(k) / CGFloat(n)
        var acc: CGFloat = 0
        var p = pts[pts.count - 1]
        for i in 0..<lens.count {
            if d <= acc + lens[i] || i == lens.count - 1 {
                let t = lens[i] > 0 ? max(0, min(1, (d - acc) / lens[i])) : 0
                p = lerp(pts[i], pts[i + 1], t)
                break
            }
            acc += lens[i]
        }
        let edge = min(d, total - d)
        let taper = min(1, edge / (thick * 1.4)).squareRoot()
        let bump = 0.58 + 0.42 * noise1(d / (thick * 2.4), seed)
        base.append(p)
        top.append(P(p.x, p.y + thick * bump * taper))
    }
    ctx.beginPath()
    ctx.addLines(between: base + top.reversed())
    ctx.closePath()
    ctx.setFillColor(color.cg)
    ctx.fillPath()
    if highlight {
        ctx.setLineJoin(.round)
        strokeLine(ctx, top, color.mix(.white, 0.7).with(0.7), max(0.5, thick * 0.12))
    }
}

// MARK: - Text (neon signs)

func drawText(_ ctx: CGContext, _ s: String, font: CTFont, center: CGPoint, color: RGBA) {
    let attrs: [NSAttributedString.Key: Any] = [
        NSAttributedString.Key(kCTFontAttributeName as String): font,
        NSAttributedString.Key(kCTForegroundColorAttributeName as String): color.cg,
    ]
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    let b = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
    ctx.textPosition = CGPoint(x: center.x - b.midX, y: center.y - b.midY)
    CTLineDraw(line, ctx)
}
