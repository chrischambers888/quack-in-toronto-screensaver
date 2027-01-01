import AppKit
import QuartzCore
import CoreText

/// Everything painted for Easter: eggs above all, and the flowers, sweets and animals that go with them.
enum EasterArt {

    // MARK: - Colours, as they look on a sunny day

    static let pink = RGBA(0xF48FB6), butter = RGBA(0xFFDB63), mint = RGBA(0x86DBB2), sky = RGBA(0x85C4F2), lilac = RGBA(0xBA9AEC)
    static let coral = RGBA(0xFFA184), cream = RGBA(0xFFF7E8), gold = RGBA(0xEDB52E), leaf = RGBA(0x62AC50), straw = RGBA(0xE4C078)
    static let chocolate = RGBA(0x7A4426), chocolateDark = RGBA(0x4E2816), wicker = RGBA(0xC08A4A)
    static let pastels = [pink, butter, mint, sky, lilac]

    /// How a daylight colour is put down in a picture that is going to be re-lit afterwards.
    typealias Tint = (RGBA) -> RGBA
    /// Out on the street. Fresh paint shows up rather better after dark than leaves and grass do.
    static func outdoors(_ c: RGBA) -> RGBA { Env.isNight ? c.mix(RGBA(0x0A1434), 0.24).with(c.a) : Light.daylit(c) }
    /// Behind a lit shop window, which is just as bright at night.
    static func indoors(_ c: RGBA) -> RGBA {
        switch Env.daypart {
        case .night: return c.scaled(0.97)
        case .day: return Light.daylit(c)
        case .dawn, .dusk: return RGBA(r: max(0, c.r - 0.03) / 1.2, g: max(0, c.g - 0.02) / 1.1, b: max(0, c.b - 0.03) / 1.05, a: c.a)
        }
    }
    /// For characters and whatever they hold, which are drawn in their true colours.
    static func asIs(_ c: RGBA) -> RGBA { c }

    /// Fills `paths` with a gradient, lighter at the top.
    static func soft(_ ctx: CGContext, _ paths: [CGPath], _ top: RGBA, _ bottom: RGBA) {
        var box = CGRect.null
        for p in paths { box = box.union(p.boundingBoxOfPath) }
        guard !box.isNull, box.height > 0.01 else { return }
        ctx.saveGState()
        for p in paths { ctx.addPath(p) }
        ctx.clip()
        ctx.drawLinearGradient(makeGradient([(0, bottom), (1, top)]), start: P(0, box.minY), end: P(0, box.maxY),
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    static func fill(_ ctx: CGContext, _ p: CGPath, _ c: RGBA) {
        ctx.addPath(p)
        ctx.setFillColor(c.cg)
        ctx.fillPath()
    }

    // MARK: - Eggs

    /// An egg, blunt end down: `h` tall and about three quarters as wide.
    static func eggPath(_ c: CGPoint, _ h: CGFloat, rot: CGFloat = 0) -> CGPath {
        let p = CGMutablePath(), w = h * 0.385
        p.move(to: P(0, -h * 0.5))
        p.addCurve(to: P(w, -h * 0.09), control1: P(w * 0.6, -h * 0.5), control2: P(w, -h * 0.33))
        p.addCurve(to: P(0, h * 0.5), control1: P(w, h * 0.19), control2: P(w * 0.52, h * 0.5))
        p.addCurve(to: P(-w, -h * 0.09), control1: P(-w * 0.52, h * 0.5), control2: P(-w, h * 0.19))
        p.addCurve(to: P(0, -h * 0.5), control1: P(-w, -h * 0.33), control2: P(-w * 0.6, -h * 0.5))
        p.closeSubpath()
        var t = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: rot)
        return p.copy(using: &t) ?? p
    }

    enum Look: CaseIterable { case stripes, spots, zigzag, bands, daisies, dipped, diamonds, wavy, gold }

    struct Coat {
        var look: Look
        var base: RGBA, a: RGBA, b: RGBA
        static let golden = Coat(look: .gold, base: EasterArt.gold, a: RGBA(0xFFE9A0), b: RGBA(0xB87A14))
    }

    /// A coat of paint for one egg. About one in fifteen is gold.
    static func coat(_ r: inout RNG, golden: CGFloat = 0.065) -> Coat {
        if r.chance(golden) { return .golden }
        let i = r.int(0, pastels.count - 1)
        let j = (i + r.int(1, pastels.count - 1)) % pastels.count
        let looks: [Look] = [.stripes, .spots, .zigzag, .bands, .daisies, .dipped, .diamonds, .wavy]
        let pale = r.chance(0.3)
        return Coat(look: r.pick(looks), base: pale ? cream : pastels[i], a: pale ? pastels[i] : cream, b: pastels[j].mix(RGBA(0x7A2A6A), 0.08))
    }

    /// The same, for something that must look the same every time it is drawn.
    static func coat(_ i: Int, _ seed: UInt64) -> Coat {
        var r = RNG(UInt64(hash01(i, seed) * 1_000_000) &+ 17)
        return coat(&r)
    }

    /// Paints an egg centred on `c`. `edge` adds the dark outline that characters have.
    static func egg(_ ctx: CGContext, _ c: CGPoint, _ h: CGFloat, _ coat: Coat, rot: CGFloat = 0, tint: Tint = outdoors, edge: CGFloat = 0) {
        let shape = eggPath(c, h, rot: rot)
        if edge > 0 { QuackArt.outline(ctx, [shape], width: edge) }
        ctx.saveGState()
        ctx.addPath(shape)
        ctx.clip()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: rot)
        fillRect(ctx, R(-h, -h, h * 2, h * 2), tint(coat.base))
        pattern(ctx, h, coat, tint)
        shade(ctx, h)
        ctx.restoreGState()
    }

    /// The roundness of an egg, over whatever is painted on it. The origin is its centre.
    static func shade(_ ctx: CGContext, _ h: CGFloat) {
        let k: CGFloat = Env.isNight ? 0.62 : 1
        drawGlow(ctx, at: P(h * 0.34, -h * 0.4), radius: h * 0.78, color: RGBA(0x4A2A62), alpha: 0.42, additive: false)
        drawGlow(ctx, at: P(-h * 0.13, h * 0.17), radius: h * 0.42, color: .white, alpha: 0.5 * k, additive: false)
        if h > 4 {
            ctx.saveGState()
            ctx.translateBy(x: -h * 0.17, y: h * 0.21)
            ctx.rotate(by: -0.45)
            fillEllipse(ctx, R(-h * 0.045, -h * 0.095, h * 0.09, h * 0.19), RGBA(0xFFFFFF, 0.72 * k))
            ctx.restoreGState()
        }
    }

    /// A stripe round the egg between two heights, dipping in the middle as it comes round the near side.
    static func band(_ ctx: CGContext, _ h: CGFloat, _ y0: CGFloat, _ y1: CGFloat, _ c: RGBA) {
        let w = h * 0.42, dip = h * 0.09
        let p = CGMutablePath()
        p.move(to: P(-w, y0 * h))
        p.addQuadCurve(to: P(w, y0 * h), control: P(0, y0 * h - dip))
        p.addLine(to: P(w, y1 * h))
        p.addQuadCurve(to: P(-w, y1 * h), control: P(0, y1 * h - dip))
        p.closeSubpath()
        fill(ctx, p, c)
    }

    /// Where a point `u` of the way across (-1…1) at height `y` comes, allowing for the curve of the shell.
    private static func round(_ u: CGFloat, _ y: CGFloat, _ h: CGFloat) -> CGPoint {
        P(sin(u * .pi / 2) * h * 0.385, y * h - h * 0.045 * (1 - u * u))
    }

    private static func zig(_ ctx: CGContext, _ h: CGFloat, _ y: CGFloat, _ amp: CGFloat, _ n: Int, _ c: RGBA, _ width: CGFloat) {
        var pts: [CGPoint] = []
        for i in 0...(n * 2) { pts.append(round(-1.05 + 2.1 * CGFloat(i) / CGFloat(n * 2), y + (i % 2 == 0 ? -amp : amp), h)) }
        ctx.setLineJoin(.miter)
        strokeLine(ctx, pts, c, width * h)
    }

    static func pattern(_ ctx: CGContext, _ h: CGFloat, _ coat: Coat, _ tint: Tint) {
        let a = tint(coat.a), b = tint(coat.b)
        switch coat.look {
        case .stripes:
            for y: CGFloat in [-0.34, -0.1, 0.14, 0.36] { band(ctx, h, y, y + 0.11, a) }
            band(ctx, h, -0.2, -0.155, b)
            band(ctx, h, 0.28, 0.32, b)
        case .spots:
            for (k, y) in [CGFloat(-0.36), -0.17, 0.03, 0.22, 0.38].enumerated() {
                for i in -2...2 {
                    let u = (CGFloat(i) + (k % 2 == 0 ? 0 : 0.5)) * 0.48
                    guard abs(u) < 1.1 else { continue }
                    let p = round(max(-1, min(1, u)), y, h), rr = h * 0.056 * (1 - 0.35 * abs(u))
                    fillEllipse(ctx, R(p.x - rr * (1 - 0.3 * abs(u)), p.y - rr, rr * 2 * (1 - 0.3 * abs(u)), rr * 2), (i + k) % 2 == 0 ? a : b)
                }
            }
        case .zigzag:
            zig(ctx, h, -0.24, 0.05, 4, a, 0.06)
            zig(ctx, h, 0.0, 0.07, 4, b, 0.075)
            zig(ctx, h, 0.24, 0.05, 4, a, 0.06)
        case .bands:
            band(ctx, h, -0.13, 0.17, a)
            band(ctx, h, -0.17, -0.13, b)
            band(ctx, h, 0.17, 0.21, b)
            for i in -2...2 {
                let p = round(CGFloat(i) * 0.46, 0.025, h)
                fillCircle(ctx, p, h * 0.055, b)
            }
        case .daisies:
            for (i, q) in [(-0.45, -0.2), (0.42, -0.26), (-0.05, 0.05), (0.62, 0.12), (-0.62, 0.15), (0.12, 0.33)].enumerated() {
                let p = round(CGFloat(q.0), CGFloat(q.1), h), s = h * 0.085
                for k in 0..<5 {
                    let t = CGFloat(k) / 5 * 2 * .pi + CGFloat(i)
                    fillCircle(ctx, P(p.x + cos(t) * s * 0.72, p.y + sin(t) * s * 0.72), s * 0.5, i % 2 == 0 ? a : b)
                }
                fillCircle(ctx, p, s * 0.42, tint(coat.base.key == butter.key ? coral : butter))
            }
        case .dipped:
            band(ctx, h, 0.06, 0.7, a)
            band(ctx, h, 0.0, 0.05, b)
            band(ctx, h, -0.1, -0.06, b)
        case .diamonds:
            band(ctx, h, -0.12, 0.16, b)
            for i in -2...2 {
                let p = round(CGFloat(i) * 0.5, 0.02, h), s = h * 0.1
                fillPoly(ctx, [P(p.x, p.y + s), P(p.x + s * 0.72, p.y), P(p.x, p.y - s), P(p.x - s * 0.72, p.y)], a)
            }
            band(ctx, h, 0.24, 0.28, a)
            band(ctx, h, -0.26, -0.22, a)
        case .wavy:
            for (k, y) in [CGFloat(-0.28), -0.04, 0.2].enumerated() {
                var pts: [CGPoint] = []
                for i in 0...24 {
                    let u = -1.05 + 2.1 * CGFloat(i) / 24
                    pts.append(round(u, y + 0.045 * sin(u * 9 + CGFloat(k)), h))
                }
                ctx.setLineJoin(.round)
                strokeLine(ctx, pts, k == 1 ? b : a, h * 0.07)
            }
        case .gold:
            vGradient(ctx, R(-h * 0.5, -h * 0.5, h, h), [(0, b), (0.45, tint(coat.base)), (0.7, a), (1, tint(coat.base))])
            zig(ctx, h, 0.0, 0.05, 5, a.with(0.8), 0.035)
            band(ctx, h, 0.14, 0.17, b.with(0.6))
            band(ctx, h, -0.17, -0.14, b.with(0.6))
        }
    }

    /// The edge of a broken shell: `n` teeth between `x0` and `x1` at height `y`.
    static func cracks(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ amp: CGFloat, _ n: Int) -> [CGPoint] {
        (0...(n * 2)).map { i in
            let t = CGFloat(i) / CGFloat(n * 2)
            return P(lerp(x0, x1, t), y + (i % 2 == 0 ? -amp : amp) * (0.7 + 0.5 * hash01(i, 4711)))
        }
    }

    /// Part of an egg: what is above or below a jagged crack at height `cut` (measured from its centre, as a share of `h`).
    /// The origin is the egg's centre.
    static func shell(_ ctx: CGContext, _ h: CGFloat, _ coat: Coat, cut: CGFloat, upper: Bool, tint: Tint, edge: CGFloat) {
        let crack = cracks(-h * 0.5, h * 0.5, cut * h, h * 0.05, 5)
        let region = CGMutablePath()
        region.addLines(between: crack + (upper ? [P(h, h), P(-h, h)] : [P(h, -h), P(-h, -h)]))
        region.closeSubpath()
        ctx.saveGState()
        ctx.addPath(region)
        ctx.clip()
        egg(ctx, .zero, h, coat, tint: tint, edge: edge)
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(eggPath(.zero, h))
        ctx.clip()
        ctx.setLineJoin(.round)
        strokeLine(ctx, crack, edge > 0 ? QuackArt.ink : tint(RGBA(0x6A4A5A)), edge > 0 ? edge * 1.6 : h * 0.02)
        strokeLine(ctx, crack.map { P($0.x, $0.y + (upper ? h * 0.022 : -h * 0.022)) }, tint(.white), h * 0.022)
        ctx.restoreGState()
    }

    // MARK: - Ribbons

    static func bow(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        for d: CGFloat in [-1, 1] {
            fill(ctx, QuackArt.smooth([P(c.x, c.y), P(c.x + d * s * 0.5, c.y + s * 0.62), P(c.x + d * s * 1.1, c.y + s * 0.42), P(c.x + d * s * 1.06, c.y - s * 0.36), P(c.x + d * s * 0.5, c.y - s * 0.34)]), color)
            fillPoly(ctx, [c, P(c.x + d * s * 0.72, c.y - s * 1.35), P(c.x + d * s * 0.16, c.y - s * 1.15)], color.scaled(0.84))
        }
        fillCircle(ctx, c, s * 0.3, color.scaled(0.9))
    }

    // MARK: - Flowers. `b` is where they come out of the ground or the pot, `h` how tall they are.

    private static func blade(_ ctx: CGContext, _ b: CGPoint, _ dx: CGFloat, _ h: CGFloat, _ w: CGFloat, _ c: RGBA) {
        let tip = P(b.x + dx, b.y + h)
        let p = CGMutablePath()
        p.move(to: P(b.x - w, b.y))
        p.addQuadCurve(to: tip, control: P(b.x - w + dx * 0.1, b.y + h * 0.7))
        p.addQuadCurve(to: P(b.x + w, b.y), control: P(b.x + w + dx * 0.3, b.y + h * 0.55))
        p.closeSubpath()
        fill(ctx, p, c)
    }

    static func hyacinth(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ color: RGBA, tint: Tint) {
        let g = tint(leaf), dark = tint(leaf.scaled(0.72))
        for dx: CGFloat in [-0.3, 0.3] { blade(ctx, b, dx * h, h * 0.66, h * 0.07, dark) }
        for dx: CGFloat in [-0.14, 0.15] { blade(ctx, b, dx * h, h * 0.56, h * 0.06, g) }
        strokeLine(ctx, [b, P(b.x, b.y + h * 0.5)], g, h * 0.05)
        for row in 0..<7 {
            let y = b.y + h * (0.36 + 0.095 * CGFloat(row)), half = h * 0.15 * (1 - pow(CGFloat(row) / 7.5, 2.2))
            for i in -1...1 {
                let p = P(b.x + CGFloat(i) * half * 0.9 + (row % 2 == 0 ? 0 : h * 0.02), y)
                fillCircle(ctx, p, h * 0.066, tint(color.scaled(i == 1 ? 0.84 : 0.96)))
                fillCircle(ctx, P(p.x - h * 0.02, p.y + h * 0.02), h * 0.026, tint(color.mix(.white, 0.6)))
            }
        }
    }

    static func tulip(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ color: RGBA, tint: Tint) {
        let g = tint(leaf)
        strokeLine(ctx, [b, P(b.x, b.y + h * 0.68)], g, h * 0.045)
        blade(ctx, b, -h * 0.24, h * 0.58, h * 0.06, tint(leaf.scaled(0.8)))
        blade(ctx, b, h * 0.2, h * 0.5, h * 0.055, g)
        let c = P(b.x, b.y + h * 0.66), w = h * 0.15
        fill(ctx, QuackArt.smooth([P(c.x - w * 0.5, c.y), P(c.x - w, c.y + h * 0.13), P(c.x - w * 0.86, c.y + h * 0.33), P(c.x - w * 0.3, c.y + h * 0.24),
                                   P(c.x, c.y + h * 0.35), P(c.x + w * 0.3, c.y + h * 0.24), P(c.x + w * 0.86, c.y + h * 0.33), P(c.x + w, c.y + h * 0.13), P(c.x + w * 0.5, c.y)]), tint(color))
        fillEllipse(ctx, R(c.x - w * 0.42, c.y + h * 0.02, w * 0.84, h * 0.3), tint(color.mix(.white, 0.25)))
    }

    static func daffodil(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, tint: Tint) {
        let g = tint(leaf)
        strokeLine(ctx, [b, P(b.x, b.y + h * 0.74)], g, h * 0.045)
        blade(ctx, b, -h * 0.18, h * 0.66, h * 0.045, tint(leaf.scaled(0.8)))
        blade(ctx, b, h * 0.16, h * 0.56, h * 0.045, g)
        daffodilHead(ctx, P(b.x, b.y + h * 0.8), h * 0.2, tint: tint)
    }

    static func daffodilHead(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, tint: Tint) {
        for k in 0..<6 {
            ctx.saveGState()
            ctx.translateBy(x: c.x, y: c.y)
            ctx.rotate(by: CGFloat(k) / 6 * 2 * .pi + 0.3)
            fill(ctx, QuackArt.smooth([P(0, 0), P(s * 0.5, s * 0.34), P(s * 1.1, 0), P(s * 0.5, -s * 0.34)]), tint(RGBA(0xFFE27A).scaled(k % 2 == 0 ? 1 : 0.93)))
            ctx.restoreGState()
        }
        fillCircle(ctx, c, s * 0.44, tint(RGBA(0xF59A2E)))
        fillCircle(ctx, c, s * 0.22, tint(RGBA(0xC8661A)))
    }

    static func lily(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, tint: Tint) {
        let g = tint(leaf.scaled(0.8))
        strokeLine(ctx, [b, P(b.x, b.y + h * 0.74)], g, h * 0.04)
        for i in 0..<6 { blade(ctx, P(b.x, b.y + h * 0.09 * CGFloat(i)), (i % 2 == 0 ? -1 : 1) * h * 0.24, h * 0.14, h * 0.035, tint(leaf.scaled(i % 2 == 0 ? 0.74 : 0.95))) }
        for (c, a) in [(P(b.x - h * 0.15, b.y + h * 0.73), CGFloat(2.5)), (P(b.x + h * 0.15, b.y + h * 0.7), CGFloat(0.6)), (P(b.x + h * 0.01, b.y + h * 0.86), CGFloat(1.5))] {
            ctx.saveGState()                                            // three white trumpets, each looking its own way
            ctx.translateBy(x: c.x, y: c.y)
            ctx.rotate(by: a)
            let s = h * 0.17
            fill(ctx, QuackArt.smooth([P(-s * 0.9, 0), P(0, s * 0.3), P(s * 0.9, s * 0.86), P(s * 0.7, s * 0.2), P(s * 1.15, 0), P(s * 0.7, -s * 0.2), P(s * 0.9, -s * 0.86), P(0, -s * 0.3)]), tint(RGBA(0xFBF8F0)))
            fillEllipse(ctx, R(s * 0.1, -s * 0.2, s * 0.6, s * 0.4), tint(RGBA(0xD8E4B8)))
            strokeLine(ctx, [P(s * 0.3, 0), P(s * 1.05, 0)], tint(RGBA(0xF0A830)), s * 0.1)
            ctx.restoreGState()
        }
    }

    static func crocus(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ color: RGBA, tint: Tint) {
        for dx: CGFloat in [-0.5, 0.45, 0.2] { strokeLine(ctx, [b, P(b.x + dx * h, b.y + h * 0.62)], tint(leaf.scaled(0.85)), h * 0.07) }
        let w = h * 0.26
        fill(ctx, QuackArt.smooth([P(b.x, b.y + h * 0.2), P(b.x - w, b.y + h * 0.5), P(b.x - w * 0.9, b.y + h * 0.98), P(b.x - w * 0.3, b.y + h * 0.7), P(b.x, b.y + h),
                                   P(b.x + w * 0.3, b.y + h * 0.7), P(b.x + w * 0.9, b.y + h * 0.98), P(b.x + w, b.y + h * 0.5)]), tint(color))
        fillEllipse(ctx, R(b.x - w * 0.24, b.y + h * 0.62, w * 0.48, h * 0.3), tint(RGBA(0xF5A52E)))
    }

    static func daisy(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ petal: RGBA, tint: Tint) {
        for k in 0..<7 {
            let t = CGFloat(k) / 7 * 2 * .pi
            fillCircle(ctx, P(c.x + cos(t) * s * 0.62, c.y + sin(t) * s * 0.62), s * 0.36, tint(petal))
        }
        fillCircle(ctx, c, s * 0.4, tint(RGBA(0xF7B733)))
    }

    /// One wand of pussy willow, from `a` to `b`, its catkins on alternate sides.
    static func willow(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, size s: CGFloat, tint: Tint) {
        strokeLine(ctx, [a, b], tint(RGBA(0x7A4A34)), s * 0.3)
        let len = hypot(b.x - a.x, b.y - a.y), n = max(2, Int(len / (s * 1.7))), ang = atan2(b.y - a.y, b.x - a.x)
        for i in 1...n {
            let p = lerp(a, b, CGFloat(i) / CGFloat(n)), side: CGFloat = i == n ? 0 : (i % 2 == 0 ? 1 : -1)
            ctx.saveGState()
            ctx.translateBy(x: p.x, y: p.y)
            ctx.rotate(by: ang + side * 0.6)
            fillEllipse(ctx, R(0, -s * 0.36, s * 1.15, s * 0.72), tint(RGBA(0xC9CCD2)))
            fillEllipse(ctx, R(s * 0.16, -s * 0.06, s * 0.84, s * 0.4), tint(RGBA(0xF6F6F4)))
            ctx.restoreGState()
        }
    }

    /// A glazed pot with a band round it.
    static func flowerpot(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, _ h: CGFloat, _ color: RGBA, tint: Tint) {
        let c = tint(color)
        fillPoly(ctx, [P(b.x - w * 0.5, b.y + h), P(b.x + w * 0.5, b.y + h), P(b.x + w * 0.38, b.y), P(b.x - w * 0.38, b.y)], c)
        fillPoly(ctx, [P(b.x + w * 0.16, b.y + h), P(b.x + w * 0.5, b.y + h), P(b.x + w * 0.38, b.y), P(b.x + w * 0.14, b.y)], c.scaled(0.8))
        fillRect(ctx, R(b.x - w * 0.56, b.y + h * 0.8, w * 1.12, h * 0.24), tint(color.mix(.white, 0.35)))
        fillRect(ctx, R(b.x - w * 0.42, b.y + h * 0.38, w * 0.84, h * 0.14), tint(cream))
    }

    /// Any one of the flowers, at random.
    static func anyFlower(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, tint: Tint, rng r: inout RNG) {
        switch r.int(0, 3) {
        case 0: hyacinth(ctx, b, h, r.pick([pink, lilac, sky, cream]), tint: tint)
        case 1: tulip(ctx, b, h, r.pick([pink, coral, butter, lilac]), tint: tint)
        case 2: daffodil(ctx, b, h, tint: tint)
        default: lily(ctx, b, h * 1.08, tint: tint)
        }
    }

    // MARK: - Rabbits in outline

    /// A rabbit sitting up, facing right, `h` tall with its ears: the shape of every chocolate one there ever was.
    static func sittingRabbit(_ b: CGPoint, _ h: CGFloat, flip: Bool = false) -> [CGPath] {
        let pts: [(CGFloat, CGFloat)] = [(-0.22, 0), (0.02, -0.005), (0.22, 0), (0.27, 0.04), (0.19, 0.085), (0.155, 0.2), (0.19, 0.32), (0.165, 0.42), (0.225, 0.455), (0.295, 0.52),
                                         (0.262, 0.59), (0.19, 0.645), (0.12, 0.66), (0.02, 0.62), (-0.035, 0.53), (-0.09, 0.45), (-0.21, 0.36), (-0.29, 0.24), (-0.305, 0.15),
                                         (-0.37, 0.15), (-0.38, 0.07), (-0.3, 0.03)]
        let d: CGFloat = flip ? -1 : 1
        return [QuackArt.smooth(pts.map { P(b.x + d * $0.0 * h, b.y + $0.1 * h) }),
                QuackArt.ellipse(P(b.x + d * 0.045 * h, b.y + h * 0.81), h * 0.052, h * 0.19, rot: d * 0.24),
                QuackArt.ellipse(P(b.x + d * 0.145 * h, b.y + h * 0.82), h * 0.05, h * 0.18, rot: d * -0.02)]
    }

    /// A rabbit's face, seen from the front, as a flat shape. `s` is half its height, ears and all.
    static func rabbitFace(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        fill(ctx, QuackArt.ellipse(P(c.x, c.y - s * 0.42), s * 0.58, s * 0.52), color)
        fill(ctx, QuackArt.ellipse(P(c.x - s * 0.27, c.y + s * 0.42), s * 0.17, s * 0.56, rot: 0.14), color)
        fill(ctx, QuackArt.ellipse(P(c.x + s * 0.27, c.y + s * 0.42), s * 0.17, s * 0.56, rot: -0.14), color)
    }

    /// The motif of the season, in one colour: a rabbit, an egg or a daisy, depending on where it is.
    static func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        let dark = color.mix(RGBA(0x3A2050), 0.45)
        switch s > 4 ? 0 : abs(Int(c.x * 7 + c.y * 13)) % 3 {
        case 0:
            rabbitFace(ctx, c, s, color)
            if s > 1.8 {
                for d: CGFloat in [-1, 1] { fillCircle(ctx, P(c.x + d * s * 0.22, c.y - s * 0.3), s * 0.075, dark) }
                fillPoly(ctx, [P(c.x - s * 0.09, c.y - s * 0.46), P(c.x + s * 0.09, c.y - s * 0.46), P(c.x, c.y - s * 0.57)], dark)
            }
        case 1:
            fill(ctx, eggPath(c, s * 2), color)
            ctx.saveGState()
            ctx.addPath(eggPath(c, s * 2))
            ctx.clip()
            ctx.translateBy(x: c.x, y: c.y)
            zig(ctx, s * 2, 0.0, 0.06, 4, dark, 0.07)
            ctx.restoreGState()
        default:
            for k in 0..<6 {
                let t = CGFloat(k) / 6 * 2 * .pi
                fillCircle(ctx, P(c.x + cos(t) * s * 0.58, c.y + sin(t) * s * 0.58), s * 0.34, color)
            }
            fillCircle(ctx, c, s * 0.3, dark)
        }
    }

    // MARK: - Baskets

    /// A wicker basket of eggs in green straw. `b` is the middle of its foot, `w` its width at the rim. Anything in `also` is drawn behind the rim.
    static func basket(_ ctx: CGContext, _ b: CGPoint, width w: CGFloat, eggs: [Coat], handle: Bool = true, ribbon: RGBA = pink, tint: Tint, edge: CGFloat = 0, also: (() -> Void)? = nil) {
        let h = w * 0.52, rim = b.y + h
        let cane = tint(wicker), dark = tint(wicker.scaled(0.66)), pale = tint(wicker.mix(.white, 0.3))
        let body = QuackArt.smooth([P(b.x - w * 0.38, b.y + h * 0.05), P(b.x, b.y), P(b.x + w * 0.38, b.y + h * 0.05), P(b.x + w * 0.5, rim), P(b.x, rim - h * 0.04), P(b.x - w * 0.5, rim)])
        func arc(_ c: RGBA, _ width: CGFloat) {
            ctx.beginPath()
            ctx.move(to: P(b.x - w * 0.46, rim))
            ctx.addCurve(to: P(b.x + w * 0.46, rim), control1: P(b.x - w * 0.44, rim + w * 0.84), control2: P(b.x + w * 0.44, rim + w * 0.84))
            ctx.setStrokeColor(c.cg)
            ctx.setLineWidth(width)
            ctx.strokePath()
        }
        if handle {
            if edge > 0 { arc(QuackArt.ink, w * 0.085 + edge * 2) }
            arc(dark, w * 0.085)
            arc(pale.with(0.8), w * 0.03)
        }
        also?()
        let n = eggs.count                                              // the eggs, heaped up
        for (i, coat) in eggs.enumerated() {
            let back = i < n / 2, row = back ? i : i - n / 2, count = back ? n / 2 : n - n / 2
            let x = b.x + (CGFloat(row) + 0.5 - CGFloat(count) / 2) * w * 0.8 / CGFloat(max(3, count))
            egg(ctx, P(x, rim + (back ? w * 0.15 : w * 0.05)), w * 0.3, coat, rot: (CGFloat(row) + 0.5 - CGFloat(count) / 2) * -0.28, tint: tint, edge: edge)
        }
        if edge > 0 { QuackArt.outline(ctx, [body], width: edge) }
        ctx.setLineCap(.round)
        for i in 0..<9 {                                                // straw over the edge
            let x = b.x + (CGFloat(i) - 4) / 4 * w * 0.45
            strokeLine(ctx, [P(x, rim - w * 0.03), P(x + (i % 2 == 0 ? -1 : 1) * w * 0.05, rim + w * 0.1)], tint(i % 2 == 0 ? leaf : mint), w * 0.03)
        }
        ctx.setLineCap(.butt)
        ctx.saveGState()
        ctx.addPath(body)
        ctx.clip()
        fillRect(ctx, R(b.x - w, b.y - 1, w * 2, h * 1.3), cane)
        let rows = 5
        for k in 0..<rows {                                             // the weave
            let y = b.y + h * CGFloat(k) / CGFloat(rows), rh = h / CGFloat(rows)
            for i in 0..<11 {
                let x = b.x - w * 0.55 + w * 0.1 * CGFloat(i) + (k % 2 == 0 ? 0 : w * 0.05)
                fillEllipse(ctx, R(x, y + rh * 0.12, w * 0.085, rh * 0.76), i % 2 == 0 ? pale : cane.scaled(0.9))
            }
            fillRect(ctx, R(b.x - w, y - h * 0.012, w * 2, h * 0.03), dark)
        }
        drawGlow(ctx, at: P(b.x + w * 0.5, b.y), radius: w * 0.7, color: RGBA(0x2A1420), alpha: 0.4, additive: false)
        ctx.restoreGState()
        ctx.beginPath()
        ctx.move(to: P(b.x - w * 0.5, rim))
        ctx.addQuadCurve(to: P(b.x + w * 0.5, rim), control: P(b.x, rim - h * 0.1))
        ctx.setStrokeColor(pale.cg)
        ctx.setLineWidth(w * 0.055)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.setLineCap(.butt)
        bow(ctx, P(b.x, b.y + h * 0.66), w * 0.13, tint(ribbon))
    }

    // MARK: - Sweets

    /// A chocolate rabbit with a ribbon and a bell. Somebody may have been at the ears already.
    static func chocolateRabbit(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, ribbon: RGBA, flip: Bool = false, bitten: Bool = false, dark: Bool = false, tint: Tint, edge: CGFloat = 0) {
        let d: CGFloat = flip ? -1 : 1
        let paths = sittingRabbit(b, h, flip: flip)
        let c = dark ? chocolateDark : chocolate
        ctx.saveGState()
        if bitten {                                                     // two scalloped mouthfuls gone
            ctx.clip(to: R(b.x - h, b.y - h * 0.2, h * 2, h * 1.07))
            let keep = CGMutablePath()
            keep.addRect(R(b.x - h, b.y - h * 0.2, h * 2, h * 1.5))
            for dx: CGFloat in [-0.12, 0.05, 0.22] { keep.addEllipse(in: R(b.x + d * dx * h - h * 0.084, b.y + h * 0.8, h * 0.168, h * 0.2)) }
            ctx.addPath(keep)
            ctx.clip(using: .evenOdd)
        }
        if edge > 0 { QuackArt.outline(ctx, paths, width: edge) }
        soft(ctx, paths, tint(c.mix(RGBA(0xE0A070), 0.34)), tint(c))
        ctx.restoreGState()
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + d * x * h, b.y + y * h) }
        let line = tint(c.scaled(0.55))
        QuackArt.crease(ctx, [q(-0.02, 0.06), q(0.05, 0.2), q(-0.05, 0.31), q(-0.18, 0.28)], line, h * 0.02)
        QuackArt.crease(ctx, [q(-0.17, 0.33), q(-0.24, 0.24), q(-0.25, 0.14)], tint(RGBA(0xE8B48A)).with(0.7), h * 0.022)
        fillCircle(ctx, q(0.17, 0.55), h * 0.022, tint(RGBA(0xFFF4E0)))
        fillCircle(ctx, q(0.173, 0.548), h * 0.012, line)
        let r = tint(ribbon)
        strokeLine(ctx, [q(-0.07, 0.44), q(0.17, 0.41)], r, h * 0.05)
        bow(ctx, q(0.06, 0.42), h * 0.07, r)
        fillCircle(ctx, q(0.15, 0.36), h * 0.035, tint(gold))
    }

    static func hotCrossBun(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, tint: Tint) {
        let bun = QuackArt.smooth([P(b.x - w * 0.48, b.y + w * 0.06), P(b.x - w * 0.42, b.y + w * 0.34), P(b.x, b.y + w * 0.5), P(b.x + w * 0.42, b.y + w * 0.34), P(b.x + w * 0.48, b.y + w * 0.06), P(b.x, b.y)])
        soft(ctx, [bun], tint(RGBA(0xB8692C)), tint(RGBA(0xE2AE6A)))
        ctx.saveGState()
        ctx.addPath(bun)
        ctx.clip()
        strokeLine(ctx, [P(b.x - w * 0.5, b.y + w * 0.27), P(b.x, b.y + w * 0.33), P(b.x + w * 0.5, b.y + w * 0.27)], tint(cream), w * 0.09)
        strokeLine(ctx, [P(b.x - w * 0.02, b.y + w * 0.12), P(b.x + w * 0.02, b.y + w * 0.52)], tint(cream), w * 0.1)
        ctx.restoreGState()
    }

    /// The tall sweet Easter loaf, iced and sprinkled.
    static func paska(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, tint: Tint) {
        let w = h * 0.34
        vGradient(ctx, R(b.x - w, b.y, w * 2, h * 0.66), [(0, tint(RGBA(0x9A5A26))), (1, tint(RGBA(0xD08A3E)))])
        fillRect(ctx, R(b.x + w * 0.5, b.y, w * 0.5, h * 0.66), tint(RGBA(0x6A3410)).with(0.25))
        fill(ctx, QuackArt.smooth([P(b.x - w * 1.2, b.y + h * 0.62), P(b.x - w * 1.1, b.y + h * 0.86), P(b.x, b.y + h), P(b.x + w * 1.1, b.y + h * 0.86), P(b.x + w * 1.2, b.y + h * 0.62),
                                   P(b.x + w * 0.7, b.y + h * 0.5), P(b.x + w * 0.3, b.y + h * 0.62), P(b.x - w * 0.2, b.y + h * 0.46), P(b.x - w * 0.7, b.y + h * 0.62)]), tint(RGBA(0xFFFCF4)))
        for i in 0..<9 { fillCircle(ctx, P(b.x + (hash01(i, 5) - 0.5) * w * 1.8, b.y + h * (0.7 + 0.2 * hash01(i, 6))), h * 0.024, tint(pastels[i % 5].scaled(0.92))) }
    }

    // MARK: - Hats

    /// A straw bonnet heaped with flowers, as broad as `w`. `c` is the middle of the brim.
    static func bonnet(_ ctx: CGContext, _ c: CGPoint, _ w: CGFloat, band: RGBA, tint: Tint, edge: CGFloat = 0, rng r: inout RNG) {
        let crown = QuackArt.smooth([P(c.x - w * 0.27, c.y), P(c.x - w * 0.27, c.y + w * 0.2), P(c.x - w * 0.14, c.y + w * 0.32), P(c.x + w * 0.14, c.y + w * 0.32), P(c.x + w * 0.27, c.y + w * 0.2), P(c.x + w * 0.27, c.y)])
        let brim = QuackArt.ellipse(P(c.x, c.y), w * 0.5, w * 0.1)
        if edge > 0 { QuackArt.outline(ctx, [crown, brim], width: edge) }
        soft(ctx, [crown], tint(straw.mix(.white, 0.25)), tint(straw.scaled(0.85)))
        ctx.saveGState()
        ctx.addPath(crown)
        ctx.clip()
        fillRect(ctx, R(c.x - w * 0.4, c.y + w * 0.02, w * 0.8, w * 0.1), tint(band))
        ctx.restoreGState()
        soft(ctx, [brim], tint(straw.mix(.white, 0.3)), tint(straw.scaled(0.74)))
        QuackArt.crease(ctx, [P(c.x - w * 0.42, c.y - w * 0.02), P(c.x, c.y - w * 0.065), P(c.x + w * 0.42, c.y - w * 0.02)], tint(straw.scaled(0.6)).with(0.7), w * 0.012)
        for i in 0..<5 {                                                // the more the better
            let x = c.x + (CGFloat(i) - 2) * w * 0.115
            let p = P(x, c.y + w * (0.07 + (i % 2 == 0 ? 0 : 0.075)))
            switch (i + r.int(0, 2)) % 3 {
            case 0: daisy(ctx, p, w * 0.1, r.pick([cream, pink]), tint: tint)
            case 1:
                fillCircle(ctx, p, w * 0.075, tint(r.pick([pink, coral, lilac])))
                QuackArt.crease(ctx, [P(p.x - w * 0.03, p.y), P(p.x, p.y + w * 0.03), P(p.x + w * 0.03, p.y - w * 0.01), P(p.x, p.y - w * 0.025)], tint(RGBA(0xA83A6A)).with(0.6), w * 0.014)
            default: daffodilHead(ctx, p, w * 0.085, tint: tint)
            }
        }
        for d: CGFloat in [-1, 1] { fill(ctx, QuackArt.ellipse(P(c.x + d * w * 0.29, c.y + w * 0.07), w * 0.07, w * 0.03, rot: d * 0.5), tint(leaf)) }
    }
}
