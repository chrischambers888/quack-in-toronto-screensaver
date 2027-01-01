import AppKit
import QuartzCore
import CoreText

/// What Halloween is drawn from: pumpkins, bats, cats, cobwebs, ghosts and bones, each small enough to go
/// anywhere. Everything larger is put together out of these. Spooky, but the kind a small duck would enjoy.
enum HalloweenArt {

    static let black = RGBA(0x130D1E)                   // the black of cats, bats and twigs: never quite black
    static let bone = RGBA(0xF4EEDC)
    static let slime = RGBA(0x86FF5E)
    static let candle = RGBA(0xFF9C34)

    /// A colour known from daylight, for something that stands by a lamp or a lit window: it is
    /// dimmed after dark, but not as much as `Light.daylit` would dim a tree.
    static func paint(_ c: RGBA) -> RGBA {
        switch Env.daypart {
        case .night: return c.mix(RGBA(0x0A1434), 0.24).with(c.a)
        case .dawn, .dusk: return c.mix(RGBA(0x2A2444), 0.14).with(c.a)
        case .day: return Light.daylit(c)
        }
    }
    static func paint(_ hex: UInt32, _ a: CGFloat = 1) -> RGBA { paint(RGBA(hex, a)) }

    /// How brightly a candle shows through a hole: fully once the light goes, and only as an ember at noon.
    static var ember: CGFloat { Light.lamp > 0.4 ? 1 : 0.3 + Light.lamp }

    static func curve(_ pts: [CGPoint], closed: Bool = true) -> CGPath { QuackArt.smooth(pts, closed: closed) }

    static func fill(_ ctx: CGContext, _ p: CGPath, _ c: RGBA) {
        ctx.addPath(p)
        ctx.setFillColor(c.cg)
        ctx.fillPath()
    }

    /// Fills a path with a gradient from `low` at the foot of its box to `high` at the top.
    static func shade(_ ctx: CGContext, _ p: CGPath, _ low: RGBA, _ high: RGBA) {
        let b = p.boundingBox
        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        ctx.drawLinearGradient(makeGradient([(0, low), (1, high)]), start: P(b.midX, b.minY), end: P(b.midX, b.maxY), options: [])
        ctx.restoreGState()
    }

    static func stroke(_ ctx: CGContext, _ p: CGPath, _ c: RGBA, _ w: CGFloat) {
        ctx.addPath(p)
        ctx.setStrokeColor(c.cg)
        ctx.setLineWidth(w)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.strokePath()
        ctx.setLineCap(.butt)
    }

    // MARK: - Pumpkins

    static let skins: [UInt32] = [0xF57E1A, 0xF08A22, 0xE86C14, 0xF79A32]

    /// A pumpkin `w` wide and four fifths as tall, standing on `foot`. `c` is its colour as it is to be drawn.
    static func pumpkin(_ ctx: CGContext, _ foot: CGPoint, w: CGFloat, _ c: RGBA, stem: Bool = true, lean: CGFloat = 1) {
        let h = w * 0.8, m = P(foot.x, foot.y + h * 0.48)
        let edge = max(0.22, w * 0.02)
        if stem {
            let t = m.y + h * 0.42
            let s = curve([P(m.x - w * 0.07, t - h * 0.03), P(m.x - w * 0.045, t + h * 0.1), P(m.x + lean * w * 0.05, t + h * 0.24), P(m.x + lean * w * 0.13, t + h * 0.21),
                           P(m.x + w * 0.05, t + h * 0.08), P(m.x + w * 0.08, t - h * 0.03)])
            stroke(ctx, s, QuackArt.ink.with(0.85), edge * 2)
            fill(ctx, s, paint(0x6E7A34))
        }
        let lobes: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(-0.325, 0.175, 0.84, 0.86), (0.325, 0.175, 0.84, 0.68), (-0.165, 0.185, 0.95, 1.0), (0.165, 0.185, 0.95, 0.82), (0, 0.165, 1, 0.95)]
        for l in lobes { fillEllipse(ctx, R(m.x + (l.0 - l.1) * w - edge, m.y - h * 0.5 * l.2 - edge, l.1 * 2 * w + edge * 2, h * l.2 + edge * 2), QuackArt.ink.with(0.85)) }
        for l in lobes {
            let e = CGPath(ellipseIn: R(m.x + (l.0 - l.1) * w, m.y - h * 0.5 * l.2, l.1 * 2 * w, h * l.2), transform: nil)
            shade(ctx, e, c.scaled(l.3 * 0.66).with(1), c.scaled(l.3 * 1.08).with(1))
        }
        for (x0, x1) in [(CGFloat(-0.10), CGFloat(-0.12)), (0.10, 0.12), (-0.2, -0.27), (0.2, 0.27)] {
            stroke(ctx, curve([P(m.x + x0 * w * 0.7, m.y + h * 0.42), P(m.x + x1 * w, m.y), P(m.x + x0 * w * 0.8, m.y - h * 0.42)], closed: false), c.scaled(0.5).with(0.5), max(0.15, w * 0.014))
        }
        drawGlow(ctx, at: P(m.x - w * 0.2, m.y + h * 0.24), radius: w * 0.17, color: .white, alpha: 0.34, additive: false)
    }

    static let faces = 10

    /// What has been cut out of a pumpkin: all the holes as one path. 5 is a certain duck, 6 a maple leaf, 8 the CN Tower and 9 a bat.
    static func face(_ i: Int, _ foot: CGPoint, w: CGFloat) -> CGPath {
        let sx = w * 0.5, sy = w * 0.4, m = P(foot.x, foot.y + w * 0.4 * 0.96)
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(m.x + x * sx, m.y + y * sy) }
        let out = CGMutablePath()
        func poly(_ pts: [(CGFloat, CGFloat)]) {
            out.addLines(between: pts.map { q($0.0, $0.1) })
            out.closeSubpath()
        }
        func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) { out.addEllipse(in: R(m.x + (x - rx) * sx, m.y + (y - ry) * sy, rx * 2 * sx, ry * 2 * sy)) }
        /// A grin: two curves, with square teeth left standing at the given places along it.
        func grin(_ half: CGFloat, y: CGFloat, curl: CGFloat, deep: CGFloat, top: [CGFloat], bottom: [CGFloat]) {
            var a: [CGPoint] = [], b: [CGPoint] = []
            for k in 0...40 {
                let t = CGFloat(k) / 20 - 1, up = y + curl * t * t, down = up - deep * (1 - t * t)
                let mid = (up - down) * 0.52
                a.append(q(t * half, up - (top.contains { abs($0 - t) < 0.11 } ? mid : 0)))
                b.append(q(t * half, down + (bottom.contains { abs($0 - t) < 0.11 } ? mid : 0)))
            }
            out.addLines(between: a + b.reversed())
            out.closeSubpath()
        }
        switch i {
        case 0:                                                                 // the classic
            poly([(-0.56, 0.1), (-0.16, 0.1), (-0.34, 0.52)])
            poly([(0.56, 0.1), (0.16, 0.1), (0.34, 0.52)])
            poly([(-0.09, -0.1), (0.09, -0.1), (0, 0.08)])
            grin(0.66, y: -0.34, curl: 0.22, deep: 0.42, top: [-0.4, 0.3], bottom: [0])
        case 1:                                                                 // astonished
            oval(-0.34, 0.26, 0.17, 0.22)
            oval(0.34, 0.26, 0.17, 0.22)
            oval(0, -0.4, 0.2, 0.26)
        case 2:                                                                 // a wink
            poly([(-0.58, 0.08), (-0.16, 0.14), (-0.38, 0.5)])
            poly([(0.14, 0.2), (0.56, 0.3), (0.58, 0.2), (0.16, 0.08)])
            grin(0.6, y: -0.32, curl: 0.24, deep: 0.38, top: [0.34], bottom: [-0.3])
        case 3:                                                                 // a cat
            poly([(-0.62, 0.36), (-0.36, 0.1), (-0.14, 0.2), (-0.34, 0.42)])
            poly([(0.62, 0.36), (0.36, 0.1), (0.14, 0.2), (0.34, 0.42)])
            poly([(-0.1, -0.06), (0.1, -0.06), (0, -0.2)])
            grin(0.34, y: -0.36, curl: 0.16, deep: 0.16, top: [], bottom: [])
            for s: CGFloat in [-1, 1] {
                poly([(s * 0.36, -0.14), (s * 0.78, -0.04), (s * 0.78, -0.1), (s * 0.36, -0.2)])
                poly([(s * 0.36, -0.3), (s * 0.76, -0.34), (s * 0.74, -0.4), (s * 0.36, -0.36)])
            }
        case 4:                                                                 // up to no good
            poly([(-0.66, 0.5), (-0.12, 0.12), (-0.46, 0.06)])
            poly([(0.66, 0.5), (0.12, 0.12), (0.46, 0.06)])
            poly([(-0.7, -0.16), (-0.46, -0.34), (-0.3, -0.18), (-0.14, -0.36), (0, -0.2), (0.14, -0.36), (0.3, -0.18), (0.46, -0.34), (0.7, -0.16),
                  (0.5, -0.62), (0.32, -0.44), (0.16, -0.66), (0, -0.46), (-0.16, -0.66), (-0.32, -0.44), (-0.5, -0.62)])
        case 5:                                                                 // somebody we know
            oval(-0.36, 0.42, 0.1, 0.15)
            oval(0.36, 0.38, 0.1, 0.15)
            // the bill, wound one way and its nostrils the other, so that they are left standing; and the lower lip
            poly([(-0.3, 0.16), (-0.44, 0.02), (-0.6, -0.24), (-0.56, -0.36), (-0.3, -0.42), (0, -0.44), (0.32, -0.42), (0.58, -0.36), (0.62, -0.24), (0.46, 0.02), (0.32, 0.16), (0, 0.2)])
            for s: CGFloat in [-1, 1] { poly([(s * 0.13 - 0.05, -0.04), (s * 0.13 + 0.05, -0.04), (s * 0.13 + 0.05, 0.06), (s * 0.13 - 0.05, 0.06)]) }
            out.addPath(curve([q(-0.44, -0.52), q(0, -0.6), q(0.46, -0.52), q(0.28, -0.76), q(0, -0.82), q(-0.26, -0.76)]))
        case 6: out.addLines(between: mapleLeaf(q(0, -0.72), w * 0.56)); out.closeSubpath()
        case 7:                                                                 // delighted
            for s: CGFloat in [-1, 1] { out.addPath(curve([q(s * 0.56, 0.16), q(s * 0.36, 0.46), q(s * 0.14, 0.16), q(s * 0.36, 0.28)])) }
            grin(0.64, y: -0.18, curl: 0.16, deep: 0.52, top: [-0.16, 0.12], bottom: [])
        case 8:                                                                 // the tower
            poly([(-0.1, -0.76), (0.1, -0.76), (0.045, 0.22), (-0.045, 0.22)])
            oval(0, 0.3, 0.19, 0.1)
            poly([(-0.03, 0.42), (0.03, 0.42), (0.008, 0.9), (-0.008, 0.9)])
            for (x, y) in [(CGFloat(-0.5), CGFloat(0.3)), (0.46, 0.44), (0.5, -0.12), (-0.46, -0.24)] { oval(x, y, 0.045, 0.06) }
        default: out.addPath(bat(q(0, 0.02), w * 0.36))
        }
        return out
    }

    /// Cuts a face in a pumpkin already drawn, with the candle showing through it.
    static func carve(_ ctx: CGContext, _ foot: CGPoint, w: CGFloat, face i: Int, lit: CGFloat? = nil) {
        let p = face(i, foot, w: w), m = P(foot.x, foot.y + w * 0.3)
        let k = lit ?? ember
        ctx.saveGState()                                        // the thickness of the rind
        ctx.translateBy(x: w * 0.014, y: -w * 0.014)
        fill(ctx, p, RGBA(0x5A2206))
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(p)
        ctx.clip()
        let dark = RGBA(0x401A08)
        ctx.drawRadialGradient(makeGradient([(0, dark.mix(RGBA(0xFFF6B4), k)), (0.5, dark.mix(RGBA(0xFFD048), k)), (1, dark.mix(RGBA(0xFF9420), k))]),
                               startCenter: m, startRadius: 0, endCenter: m, endRadius: w * 0.5, options: [.drawsAfterEndLocation])
        ctx.restoreGState()
    }

    static func jack(_ ctx: CGContext, _ foot: CGPoint, w: CGFloat, face i: Int, skin: UInt32 = 0xF57E1A, lean: CGFloat = 1, stem: Bool = true) {
        pumpkin(ctx, foot, w: w, paint(skin), stem: stem, lean: lean)
        carve(ctx, foot, w: w, face: i)
    }

    /// The candle in a jack-o'-lantern: the light in its face and the glow about it, flickering. nil in broad daylight, when it would hardly show.
    static func flame(_ i: Int, _ foot: CGPoint, w: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        let phase = r.unit(), beat = CFTimeInterval(r.range(1.7, 3.4))
        guard Light.lamp > 0.3 else { return nil }
        let u: CGFloat = w > 20 ? 36 : 12                       // drawn at one of two sizes, and fitted
        let bmp = ArtCache.bitmap("halloween-flame-\(i)-\(Int(u))-\(Int(scale * 100))") {
            makeBitmap(u * 3, u * 2.8, scale: w > 20 ? min(scale, 2.5) : scale) { ctx in
                let f = P(u * 1.5, u)
                drawGlow(ctx, at: P(f.x, f.y + u * 0.34), radius: u * 1.4, color: candle, alpha: 0.62)
                drawPool(ctx, at: P(f.x, f.y - u * 0.1), rx: u * 1.1, ry: u * 0.24, color: RGBA(0xFFB050), alpha: 0.55)
                let p = face(i, f, w: u)
                fill(ctx, p, RGBA(0xFFF8C8, 0.85))
            }
        }
        let l = imageLayer(bmp, origin: .zero), k = w / u
        l.bounds = CGRect(x: 0, y: 0, width: bmp.size.width * k, height: bmp.size.height * k)
        l.position = P(foot.x - w * 1.5, foot.y - w)
        flicker(l, period: beat, phase: phase, top: Light.lamp)
        return l
    }

    /// Candlelight: never quite steady.
    static func flicker(_ l: CALayer, period: CFTimeInterval, phase: CGFloat, top: CGFloat = 1, low: CGFloat = 0.45) {
        let v: [CGFloat] = [0.8, 1, 0.72, 0.94, 0.5, 0.88, 1, 0.66, 0.98, 0.8]
        Anim.keyframes(l, values: v.map { max(low, $0) * top }, keyTimes: [0, 0.1, 0.19, 0.31, 0.38, 0.47, 0.62, 0.74, 0.87, 1], duration: period, phase: phase)
    }

    // MARK: - Creatures

    /// A bat with its wings out: `s` from its middle to the tip of a wing.
    static func bat(_ c: CGPoint, _ s: CGFloat) -> CGPath {
        let p = CGMutablePath()
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(c.x + x * s, c.y + y * s) }
        p.move(to: q(0, 0.13))
        for k: CGFloat in [1, -1] {
            // up over the ear, out along the wing and back underneath; then the same the other way
            let fwd: [(CGPoint, CGPoint?)] = [(q(k * 0.07, 0.31), nil), (q(k * 0.14, 0.13), nil), (q(k * 0.2, 0.06), nil), (q(k * 0.5, 0.36), q(k * 0.3, 0.1)), (q(k * 1, 0.12), q(k * 0.84, 0.36)),
                                              (q(k * 0.72, -0.1), q(k * 0.78, 0.1)), (q(k * 0.42, -0.19), q(k * 0.52, 0.03)), (q(k * 0.15, -0.2), q(k * 0.27, -0.02)), (q(0, -0.36), q(k * 0.08, -0.17))]
            if k > 0 {
                for (to, via) in fwd { if let via { p.addQuadCurve(to: to, control: via) } else { p.addLine(to: to) } }
            } else {
                var at = fwd.count - 1
                while at > 0 {
                    let to = fwd[at - 1].0
                    if let via = fwd[at].1 { p.addQuadCurve(to: to, control: via) } else { p.addLine(to: to) }
                    at -= 1
                }
            }
        }
        p.closeSubpath()
        return p
    }

    /// A cat sitting up with its back to us, or facing us if it has eyes. `h` is its height to the tips of the ears.
    static func cat(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA, eyes: RGBA? = nil, flip: CGFloat = 1) {
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + flip * x * h, b.y + y * h) }
        fill(ctx, curve([q(-0.24, 0), q(-0.27, 0.16), q(-0.19, 0.4), q(-0.1, 0.58), q(0.1, 0.58), q(0.19, 0.4), q(0.27, 0.16), q(0.24, 0)]), c)
        stroke(ctx, curve([q(0.18, 0.04), q(0.42, 0.06), q(0.5, 0.24), q(0.4, 0.4), q(0.48, 0.5)], closed: false), c, h * 0.085)
        fillEllipse(ctx, R(b.x - h * 0.2, b.y + h * 0.52, h * 0.4, h * 0.34), c)
        for s: CGFloat in [-1, 1] { fillPoly(ctx, [q(s * 0.19, 0.72), q(s * 0.18, 1), q(s * 0.03, 0.82)], c) }
        if let eyes {
            for s: CGFloat in [-1, 1] {
                fillEllipse(ctx, R(b.x + s * h * 0.09 - h * 0.05, b.y + h * 0.67, h * 0.1, h * 0.085), eyes)
                fillRect(ctx, R(b.x + s * h * 0.09 - h * 0.011, b.y + h * 0.675, h * 0.022, h * 0.075), black)
            }
        }
    }

    /// A cat who has seen something: back up, tail up, on the tips of its toes. Facing right.
    static func archedCat(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA, flip: CGFloat = 1, eye: RGBA? = nil) {
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + flip * x * h, b.y + y * h) }
        fill(ctx, curve([q(-0.5, 0.36), q(-0.42, 0.66), q(-0.06, 0.86), q(0.26, 0.68), q(0.4, 0.5), q(0.3, 0.34), q(0.04, 0.5), q(-0.3, 0.3)]), c)
        for (x0, x1) in [(CGFloat(-0.42), CGFloat(-0.5)), (-0.34, -0.3), (0.24, 0.2), (0.32, 0.38)] { strokeLine(ctx, [q(x0, 0.42), q(x1, 0)], c, h * 0.075) }
        stroke(ctx, curve([q(-0.46, 0.5), q(-0.66, 0.72), q(-0.58, 1.0), q(-0.66, 1.14)], closed: false), c, h * 0.085)
        fillEllipse(ctx, R(q(0.44, 0).x - h * 0.16, b.y + h * 0.46, h * 0.32, h * 0.27), c)
        fillPoly(ctx, [q(0.3, 0.62), q(0.31, 0.86), q(0.43, 0.71)], c)
        fillPoly(ctx, [q(0.46, 0.7), q(0.57, 0.84), q(0.58, 0.6)], c)
        if let eye { fillEllipse(ctx, R(q(0.49, 0).x - h * 0.045, b.y + h * 0.58, h * 0.09, h * 0.07), eye) }
    }

    /// A ghost of the bedsheet kind, `w` wide, hanging from `top`.
    static func ghost(_ top: CGPoint, w: CGFloat, h: CGFloat, waves: Int = 3, lean: CGFloat = 0) -> CGPath {
        let p = CGMutablePath(), x0 = top.x - w / 2, y0 = top.y - h
        p.move(to: P(x0 + lean, y0 + h * 0.12))
        p.addCurve(to: P(top.x, top.y), control1: P(x0 + w * 0.06, y0 + h * 0.66), control2: P(x0 + w * 0.08, top.y))
        p.addCurve(to: P(x0 + w + lean, y0 + h * 0.12), control1: P(x0 + w * 0.92, top.y), control2: P(x0 + w * 0.94, y0 + h * 0.66))
        for i in 0..<waves {
            let a = x0 + lean + w * (1 - CGFloat(i) / CGFloat(waves)), b = x0 + lean + w * (1 - CGFloat(i + 1) / CGFloat(waves)), mid = (a + b) / 2
            p.addQuadCurve(to: P(mid, y0 + h * 0.07), control: P(lerp(a, mid, 0.5), y0 - h * 0.07))
            p.addQuadCurve(to: P(b, i == waves - 1 ? y0 + h * 0.12 : y0 + h * 0.07), control: P(lerp(mid, b, 0.5), y0 + h * 0.17))
        }
        p.closeSubpath()
        return p
    }

    /// Two eyes and a mouth, for a ghost of that size.
    static func ghostFace(_ ctx: CGContext, _ top: CGPoint, w: CGFloat, h: CGFloat, _ c: RGBA, happy: Bool = false) {
        let y = top.y - h * 0.34
        for s: CGFloat in [-1, 1] { fillEllipse(ctx, R(top.x + s * w * 0.17 - w * 0.075, y, w * 0.15, w * 0.21), c) }
        if happy {
            fill(ctx, curve([P(top.x - w * 0.19, y - w * 0.08), P(top.x, y - w * 0.14), P(top.x + w * 0.19, y - w * 0.08), P(top.x + w * 0.08, y - w * 0.27), P(top.x - w * 0.08, y - w * 0.27)]), c)
        } else {
            fillEllipse(ctx, R(top.x - w * 0.085, y - w * 0.26, w * 0.17, w * 0.2), c)
        }
    }

    static func spider(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ col: RGBA = black, eyes: Bool = true) {
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        for k: CGFloat in [-1, 1] {
            for (i, (kx, ky, fx, fy)) in [(CGFloat(1.3), CGFloat(1.5), CGFloat(1.9), CGFloat(0.9)), (1.6, 0.9, 2.4, 0), (1.6, 0.3, 2.3, -1.0), (1.2, -0.3, 1.7, -1.8)].enumerated() {
                strokeLine(ctx, [P(c.x + k * s * 0.3, c.y + s * (0.3 - CGFloat(i) * 0.14)), P(c.x + k * kx * s, c.y + ky * s), P(c.x + k * fx * s, c.y + fy * s)], col, max(0.16, s * 0.17))
            }
        }
        ctx.setLineCap(.butt)
        fillEllipse(ctx, R(c.x - s * 0.78, c.y - s * 1.1, s * 1.56, s * 1.5), col)
        fillCircle(ctx, P(c.x, c.y + s * 0.62), s * 0.5, col)
        if eyes { for k: CGFloat in [-1, 1] { fillCircle(ctx, P(c.x + k * s * 0.2, c.y + s * 0.7), s * 0.15, RGBA(0xFFE680)) } }
    }

    /// A cobweb spun out of a corner. Angles in turns: 0 is to the right and 0.25 straight up.
    static func web(_ ctx: CGContext, _ c: CGPoint, _ rad: CGFloat, from a0: CGFloat, to a1: CGFloat, spokes n: Int = 5, rings: Int = 4, _ col: RGBA, _ w: CGFloat = 0.3) {
        func at(_ i: Int, _ d: CGFloat) -> CGPoint {
            let a = lerp(a0, a1, CGFloat(i) / CGFloat(max(1, n - 1))) * 2 * .pi
            let reach = rad * (i % 2 == 0 ? 1 : 0.86) * d
            return P(c.x + cos(a) * reach, c.y + sin(a) * reach)
        }
        for i in 0..<n { strokeLine(ctx, [c, at(i, 1)], col, w) }
        for k in 1...max(1, rings) {
            let d = CGFloat(k) / CGFloat(rings) * 0.9
            for i in 0..<(n - 1) {
                let a = at(i, d), b = at(i + 1, d), mid = lerp(a, b, 0.5)
                ctx.move(to: a)
                ctx.addQuadCurve(to: b, control: lerp(mid, c, 0.24))
                ctx.setStrokeColor(col.cg)
                ctx.setLineWidth(w * 0.85)
                ctx.strokePath()
            }
        }
    }

    /// A witch's hat. `b` is the middle of the brim, `w` its width.
    static func hat(_ ctx: CGContext, _ b: CGPoint, w: CGFloat, _ c: RGBA, band: RGBA, outline: CGFloat = 0, bend: CGFloat = 1) {
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + bend * x * w, b.y + y * w) }
        let cone = curve([q(-0.27, 0.02), q(-0.19, 0.3), q(-0.07, 0.56), q(0.05, 0.72), q(0.25, 0.7), q(0.13, 0.57), q(0.16, 0.36), q(0.27, 0.02), q(0, -0.03)])
        let brim = curve([q(-0.52, 0.03), q(-0.3, 0.07), q(0.3, 0.07), q(0.52, 0.0), q(0.3, -0.08), q(-0.3, -0.08)])
        if outline > 0 { QuackArt.outline(ctx, [cone, brim], width: outline) }
        shade(ctx, cone, c.scaled(0.8), c.scaled(1.35))
        ctx.saveGState()
        ctx.addPath(cone)
        ctx.clip()
        fillRect(ctx, R(b.x - w * 0.4, b.y + w * 0.05, w * 0.8, w * 0.13), band)
        ctx.restoreGState()
        fill(ctx, brim, c.scaled(1.1))
        stroke(ctx, curve([q(-0.44, 0.03), q(-0.26, 0.05), q(0.26, 0.05), q(0.44, 0.01)], closed: false), c.mix(.white, 0.3).with(0.6), max(0.14, w * 0.016))
        ctx.setStrokeColor(RGBA(0xF2C84A).cg)
        ctx.setLineWidth(max(0.2, w * 0.03))
        ctx.stroke(R(b.x - w * 0.055, b.y + w * 0.065, w * 0.11, w * 0.1))
    }

    // MARK: - Bones

    /// A bone, or a limb of several, with knobs at the joints.
    static func limb(_ ctx: CGContext, _ pts: [CGPoint], _ w: CGFloat, _ c: RGBA = bone, outline o: CGFloat = 0.4) {
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        if o > 0 {
            strokeLine(ctx, pts, QuackArt.ink, w + o * 2)
            for p in pts { fillCircle(ctx, p, w * 0.8 + o, QuackArt.ink) }
        }
        strokeLine(ctx, pts, c, w)
        for p in pts { fillCircle(ctx, p, w * 0.8, c) }
        ctx.setLineCap(.butt)
    }

    /// A skull, grinning amiably. `c` is the middle of the cranium; `turn` is how far it looks to the right (-1…1).
    static func skull(_ ctx: CGContext, _ c: CGPoint, _ rad: CGFloat, turn: CGFloat = 0, outline o: CGFloat = 0.4, _ col: RGBA = bone) {
        let top = CGPath(ellipseIn: R(c.x - rad, c.y - rad * 0.86, rad * 2, rad * 1.8), transform: nil)
        let jaw = CGPath(roundedRect: R(c.x - rad * 0.58 + turn * rad * 0.26, c.y - rad * 1.34, rad * 1.16, rad * 0.9), cornerWidth: rad * 0.28, cornerHeight: rad * 0.28, transform: nil)
        if o > 0 { QuackArt.outline(ctx, [top, jaw], width: o) }
        fill(ctx, jaw, col.scaled(0.9))
        shade(ctx, top, col.scaled(0.84), col)
        let t = turn * rad * 0.24, ink = RGBA(0x1C1626)
        for s: CGFloat in [-1, 1] { fillEllipse(ctx, R(c.x + t + s * rad * 0.42 - rad * 0.27, c.y - rad * 0.36, rad * 0.54, rad * 0.62), ink) }
        fillPoly(ctx, [P(c.x + t - rad * 0.1, c.y - rad * 0.56), P(c.x + t + rad * 0.1, c.y - rad * 0.56), P(c.x + t, c.y - rad * 0.36)], ink)
        stroke(ctx, curve([P(c.x + t - rad * 0.42, c.y - rad * 0.78), P(c.x + t, c.y - rad * 0.94), P(c.x + t + rad * 0.42, c.y - rad * 0.78)], closed: false), ink, rad * 0.1)
        for k in -1...1 { strokeLine(ctx, [P(c.x + t + CGFloat(k) * rad * 0.22, c.y - rad * 0.76), P(c.x + t + CGFloat(k) * rad * 0.22, c.y - rad * 1.06)], ink, rad * 0.075) }
    }

    /// Spine, ribs and hips, from `hip` up to `neck`.
    static func ribs(_ ctx: CGContext, hip: CGPoint, neck: CGPoint, half: CGFloat, outline o: CGFloat = 0.4, _ col: RGBA = bone) {
        let w = half * 0.3
        limb(ctx, [hip, neck], w, col, outline: o)
        for i in 0..<3 {
            let p = lerp(neck, hip, 0.12 + CGFloat(i) * 0.19), k = half * (1 - CGFloat(i) * 0.14)
            let rib = curve([P(p.x - k, p.y - k * 0.34), P(p.x - k * 0.72, p.y + k * 0.06), P(p.x, p.y + k * 0.1), P(p.x + k * 0.72, p.y + k * 0.06), P(p.x + k, p.y - k * 0.34)], closed: false)
            if o > 0 { stroke(ctx, rib, QuackArt.ink, w + o * 2) }
            stroke(ctx, rib, col, w)
        }
        let pelvis = curve([P(hip.x - half * 0.66, hip.y + half * 0.3), P(hip.x, hip.y + half * 0.16), P(hip.x + half * 0.66, hip.y + half * 0.3), P(hip.x + half * 0.34, hip.y - half * 0.36), P(hip.x - half * 0.34, hip.y - half * 0.36)])
        if o > 0 { QuackArt.outline(ctx, [pelvis], width: o) }
        fill(ctx, pelvis, col.scaled(0.94))
    }

    // MARK: - Sweets

    static let sugar = [RGBA(0xFF8A1E), RGBA(0x9A4DE8), RGBA(0x5FD24A), RGBA(0xFF5A8A), RGBA(0xFFD23A), RGBA(0x3FB8F0)]

    /// A sweet in a twist of paper.
    static func sweet(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ col: RGBA, rot: CGFloat = 0) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: rot)
        for k: CGFloat in [-1, 1] { fillPoly(ctx, [P(k * s * 0.5, 0), P(k * s * 1.25, s * 0.5), P(k * s * 1.25, -s * 0.5)], col.scaled(0.8)) }
        fillCircle(ctx, .zero, s * 0.66, col)
        fillCircle(ctx, P(-s * 0.2, s * 0.22), s * 0.18, RGBA(0xFFFFFF, 0.8))
        ctx.restoreGState()
    }

    static func lollipop(_ ctx: CGContext, _ foot: CGPoint, _ h: CGFloat, _ col: RGBA, lean: CGFloat = 0) {
        let t = P(foot.x + lean, foot.y + h)
        strokeLine(ctx, [foot, t], RGBA(0xF4EEDC), h * 0.07)
        fillCircle(ctx, t, h * 0.28, col)
        ctx.addArc(center: t, radius: h * 0.15, startAngle: 0.4, endAngle: 4.4, clockwise: false)
        ctx.setStrokeColor(RGBA(0xFFFFFF, 0.85).cg)
        ctx.setLineWidth(h * 0.07)
        ctx.strokePath()
    }

    static func candyCorn(_ ctx: CGContext, _ foot: CGPoint, _ h: CGFloat, rot: CGFloat = 0) {
        ctx.saveGState()
        ctx.translateBy(x: foot.x, y: foot.y)
        ctx.rotate(by: rot)
        let p = curve([P(-h * 0.42, h * 0.06), P(0, h), P(h * 0.42, h * 0.06), P(0, -h * 0.04)])
        ctx.addPath(p)
        ctx.clip()
        fillRect(ctx, R(-h, -h * 0.1, h * 2, h * 0.45), RGBA(0xFFD23A))
        fillRect(ctx, R(-h, h * 0.32, h * 2, h * 0.34), RGBA(0xFF8A1E))
        fillRect(ctx, R(-h, h * 0.64, h * 2, h * 0.5), RGBA(0xFFF6E6))
        ctx.restoreGState()
    }

    static func toffeeApple(_ ctx: CGContext, _ foot: CGPoint, _ h: CGFloat, _ col: RGBA = RGBA(0xC81E2C)) {
        strokeLine(ctx, [P(foot.x, foot.y + h * 0.5), P(foot.x, foot.y + h)], RGBA(0xE8D2A4), h * 0.08)
        fill(ctx, curve([P(foot.x - h * 0.3, foot.y + h * 0.32), P(foot.x - h * 0.18, foot.y + h * 0.6), P(foot.x, foot.y + h * 0.55), P(foot.x + h * 0.18, foot.y + h * 0.6), P(foot.x + h * 0.3, foot.y + h * 0.32), P(foot.x + h * 0.14, foot.y + h * 0.02), P(foot.x - h * 0.14, foot.y + h * 0.02)]), col)
        fillCircle(ctx, P(foot.x - h * 0.12, foot.y + h * 0.42), h * 0.06, RGBA(0xFFFFFF, 0.85))
    }

    // MARK: - Hung on things

    /// A wreath of black twigs, with a spider at home in the middle of it.
    static func wreath(_ ctx: CGContext, at c: CGPoint, radius rad: CGFloat, rng r: inout RNG) {
        let twig = [RGBA(0x1A1126), RGBA(0x2A1C36), RGBA(0x100A18)]
        if rad > 6 { web(ctx, c, rad * 0.9, from: 0, to: 1, spokes: 9, rings: 4, RGBA(0xE8E6F4, 0.75), max(0.25, rad * 0.028)) }
        for i in 0..<30 {
            let a = CGFloat(i) / 30 * 2 * .pi + r.range(-0.1, 0.1), b = a + r.range(0.5, 1.0)
            let d0 = rad * r.range(0.84, 1.12), d1 = rad * r.range(0.9, 1.34)
            strokeLine(ctx, [P(c.x + cos(a) * d0, c.y + sin(a) * d0), P(c.x + cos((a + b) / 2) * rad * 1.1, c.y + sin((a + b) / 2) * rad * 1.1), P(c.x + cos(b) * d1, c.y + sin(b) * d1)],
                       twig[i % 3], max(0.3, rad * 0.11))
        }
        for i in 0..<7 {
            let a = CGFloat(i) / 7 * 2 * .pi + 0.9
            fillCircle(ctx, P(c.x + cos(a) * rad, c.y + sin(a) * rad), rad * 0.13, i % 2 == 0 ? RGBA(0xFF8A1E) : RGBA(0xA65CFF))
        }
        spider(ctx, P(c.x, c.y - rad * 0.06), rad * (rad > 6 ? 0.24 : 0.3), black, eyes: rad > 6)
        let b = P(c.x, c.y - rad), col = RGBA(0xF07A18)
        for s: CGFloat in [-1, 1] {
            fillPoly(ctx, [b, P(b.x + s * rad * 0.62, b.y + rad * 0.36), P(b.x + s * rad * 0.62, b.y - rad * 0.34)], col)
            fillPoly(ctx, [b, P(b.x + s * rad * 0.36, b.y - rad * 0.9), P(b.x + s * rad * 0.05, b.y - rad * 0.76)], col.scaled(0.8))
        }
        fillCircle(ctx, b, rad * 0.17, RGBA(0x6A2AA8))
    }

    /// Where a swag is tied: a scrap of cobweb, and something that lives in it.
    static func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) {
        web(ctx, c, s * 3.1, from: 0.54, to: 0.96, spokes: 6, rings: 3, RGBA(0xEDEBFA, 0.8), max(0.16, s * 0.1))
        switch Int(hash01(Int(c.x * 3), 1031) * 5) {
        case 0, 1:
            strokeLine(ctx, [c, P(c.x, c.y - s * 1.9)], RGBA(0xEDEBFA, 0.8), s * 0.09)
            spider(ctx, P(c.x, c.y - s * 2.4), s * 0.52)
        case 2: fill(ctx, bat(c, s * 1.7), black)
        default:
            pumpkin(ctx, P(c.x, c.y - s * 0.8), w: s * 1.9, paint(0xF57E1A))
        }
    }

    /// Small flat shapes cut from paper: bats for the most part, and now and then a cat, a ghost or a pumpkin.
    static func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        switch hash01(Int(c.x * 7) &+ Int(c.y * 31), 977) {
        case ..<0.58: fill(ctx, bat(c, s * 1.25), color)
        case ..<0.74: cat(ctx, P(c.x, c.y - s), s * 2, color)
        case ..<0.9:
            let g = CGMutablePath(), top = P(c.x, c.y + s)
            g.addPath(ghost(top, w: s * 1.5, h: s * 2))
            for k: CGFloat in [-1, 1] { g.addEllipse(in: R(c.x + k * s * 0.28 - s * 0.14, c.y + s * 0.2, s * 0.28, s * 0.4)) }
            ctx.addPath(g)
            ctx.setFillColor(color.cg)
            ctx.fillPath(using: .evenOdd)
        default:
            let p = CGMutablePath(), w = s * 2.2
            p.addEllipse(in: R(c.x - s * 1.1, c.y - s * 0.9, w, s * 1.7))
            p.addRect(R(c.x - s * 0.12, c.y + s * 0.78, s * 0.26, s * 0.4))
            p.addPath(face(0, P(c.x, c.y - s * 0.9), w: w))
            ctx.addPath(p)
            ctx.setFillColor(color.cg)
            ctx.fillPath(using: .evenOdd)
        }
    }

    // MARK: - Animation

    /// Opens and shuts a pair of eyes, or the wings of a bat: a quick change of scale, over and over.
    static func squeeze(_ l: CALayer, _ axis: String, to low: CGFloat, period: CFTimeInterval, phase: CGFloat) {
        QuackPose.loop(l, "transform.scale.\(axis)", [1, low, 1], period: period, phase: phase)
    }

    /// Blinks: open for most of the time, shut for an instant.
    static func blink(_ l: CALayer, period: CFTimeInterval, phase: CGFloat) {
        let a = CAKeyframeAnimation(keyPath: "transform.scale.y")
        a.values = [1, 1, 0.08, 1, 1]
        a.keyTimes = [0, 0.9, 0.93, 0.96, 1]
        a.duration = period
        a.repeatCount = .infinity
        a.timeOffset = period * CFTimeInterval(phase)
        l.add(a, forKey: "blink")
    }

    /// A bat on the wing, `s` from its middle to a wing tip, centred on `c`.
    static func flyingBat(_ c: CGPoint, _ s: CGFloat, scale: CGFloat, rng r: inout RNG, tone: Tone? = nil) -> CALayer {
        let u: CGFloat = s > 8 ? 16 : 6, tone = tone ?? Light.figure
        let bmp = ArtCache.bitmap("halloween-bat-\(Int(u))-\(Int(scale * 100))") {
            makeBitmap(u * 2.3, u * 1.1, scale: scale, tone: tone) { ctx in
                let p = bat(P(u * 1.15, u * 0.56), u)
                stroke(ctx, p, RGBA(0x6E5A96, 0.5), u * 0.05)
                fill(ctx, p, black)
                if u > 8 { for k: CGFloat in [-1, 1] { fillCircle(ctx, P(u * 1.15 + k * u * 0.06, u * 0.63), u * 0.024, RGBA(0xFFE07A)) } }
            }
        }
        let l = centeredImageLayer(bmp, center: c)
        l.bounds = CGRect(x: 0, y: 0, width: bmp.size.width * s / u, height: bmp.size.height * s / u)
        squeeze(l, "x", to: 0.34, period: CFTimeInterval(r.range(0.24, 0.36)), phase: r.unit())
        return l
    }
}
