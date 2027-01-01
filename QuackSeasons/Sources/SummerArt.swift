import AppKit
import QuartzCore
import CoreText

/// What summer is made of: flowers, hanging baskets, parasols, fruit, and the things that stand about on the grass.
/// Everything here is drawn in the colours it has at noon, through `c`, so that it dims properly after dark.
enum SummerArt {

    static let ink = RGBA(0x06070F)

    /// A colour as it looks on a sunny day.
    static func c(_ hex: UInt32, _ a: CGFloat = 1) -> RGBA { lit ? RGBA(hex, a) : Light.daylit(hex, a) }

    /// Draws things in their true colours instead: behind a lit window, or on a figure.
    static func plainly(_ draw: () -> Void) {
        let was = lit
        lit = true
        draw()
        lit = was
    }
    private static var lit = false

    static func cached(_ name: String, _ scale: CGFloat, _ make: () -> Bitmap) -> Bitmap {
        ArtCache.bitmap("summer-\(name)-\(Int(scale * 100))", make)
    }

    // MARK: - Leaves and flowers

    static let greens: [UInt32] = [0x2F7A3E, 0x3F944A, 0x55A852, 0x7CC25C]

    static func leaf(_ ctx: CGContext, _ p: CGPoint, _ a: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ color: RGBA) {
        let tip = P(p.x + cos(a) * len, p.y + sin(a) * len), m = lerp(p, tip, 0.45)
        let nx = -sin(a) * wid, ny = cos(a) * wid
        ctx.beginPath()
        ctx.move(to: p)
        ctx.addQuadCurve(to: tip, control: P(m.x + nx, m.y + ny))
        ctx.addQuadCurve(to: p, control: P(m.x - nx, m.y - ny))
        ctx.setFillColor(color.cg)
        ctx.fillPath()
    }

    static func petals(_ ctx: CGContext, _ p: CGPoint, n: Int, from: CGFloat, len: CGFloat, wid: CGFloat, turn: CGFloat = 0, squash: CGFloat = 1, _ color: (Int) -> RGBA) {
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.scaleBy(x: 1, y: squash)
        ctx.rotate(by: turn)
        for i in 0..<n {
            fillEllipse(ctx, R(from, -wid / 2, len, wid), color(i))
            ctx.rotate(by: 2 * .pi / CGFloat(n))
        }
        ctx.restoreGState()
    }

    static func daisy(_ ctx: CGContext, _ p: CGPoint, _ r: CGFloat, petal: UInt32 = 0xFFFFFF, eye: UInt32 = 0xFFC62E, turn: CGFloat = 0, squash: CGFloat = 0.8) {
        petals(ctx, p, n: 9, from: r * 0.2, len: r * 0.84, wid: r * 0.46, turn: turn, squash: squash) { c(petal).scaled($0 % 3 == 0 ? 0.9 : 1) }
        fillEllipse(ctx, R(p.x - r * 0.33, p.y - r * 0.33 * squash, r * 0.66, r * 0.66 * squash), c(eye))
        fillCircle(ctx, P(p.x - r * 0.08, p.y + r * 0.08), r * 0.13, c(0xFFE680))
    }

    static func sunflower(_ ctx: CGContext, _ p: CGPoint, _ r: CGFloat, turn: CGFloat = 0, squash: CGFloat = 0.94) {
        petals(ctx, p, n: 15, from: r * 0.3, len: r * 0.72, wid: r * 0.3, turn: turn + 0.2, squash: squash) { _ in c(0xE88E14) }
        petals(ctx, p, n: 15, from: r * 0.28, len: r * 0.68, wid: r * 0.26, turn: turn, squash: squash) { i in c(i % 2 == 0 ? 0xFFC928 : 0xFFD84A) }
        fillEllipse(ctx, R(p.x - r * 0.44, p.y - r * 0.44 * squash, r * 0.88, r * 0.88 * squash), c(0x6A3C16))
        fillEllipse(ctx, R(p.x - r * 0.3, p.y - r * 0.3 * squash, r * 0.6, r * 0.6 * squash), c(0x3E2210))
        for i in 0..<9 {
            let a = CGFloat(i) / 9 * 2 * .pi
            fillCircle(ctx, P(p.x + cos(a) * r * 0.36, p.y + sin(a) * r * 0.36 * squash), r * 0.045, c(0xC88A34))
        }
    }

    /// A round head of small blossoms, such as a hydrangea or a geranium.
    static func mophead(_ ctx: CGContext, _ p: CGPoint, _ r: CGFloat, _ hex: UInt32, rng: inout RNG) {
        fillCircle(ctx, p, r, c(hex).scaled(0.72))
        for _ in 0..<13 {
            let a = rng.range(0, 2 * .pi), d = r * rng.unit().squareRoot() * 0.86
            let q = P(p.x + cos(a) * d, p.y + sin(a) * d)
            let sun = 0.84 + 0.16 * (q.y - p.y) / r - 0.1 * (q.x - p.x) / r
            fillCircle(ctx, q, r * 0.27, c(hex).mix(c(0xFFFFFF), rng.range(0, 0.35)).scaled(sun))
        }
    }

    static let blooms: [UInt32] = [0xFF5C7A, 0xFF8AC0, 0xB36AE0, 0xFF7A3C, 0xFFFFFF, 0xF03A4A, 0xFFD23C]

    /// A hanging basket, brimming over, filling a circle of radius `r`.
    static func basket(_ ctx: CGContext, _ p: CGPoint, _ r: CGFloat, rng: inout RNG) {
        for dx: CGFloat in [-0.78, 0, 0.78] { strokeLine(ctx, [P(p.x, p.y + r * 1.25), P(p.x + dx * r, p.y)], ink.with(0.9), max(0.3, r * 0.06)) }
        ctx.saveGState()
        ctx.clip(to: R(p.x - r, p.y - r, r * 2, r))
        fillEllipse(ctx, R(p.x - r * 0.84, p.y - r * 0.66, r * 1.68, r * 1.32), c(0x8E6238))
        fillEllipse(ctx, R(p.x - r * 0.1, p.y - r * 0.7, r * 1.1, r * 1.3), c(0x5E3E22, 0.5))
        ctx.restoreGState()
        for i in 0..<20 {
            let a = CGFloat(i) / 20 * 2 * .pi
            fillCircle(ctx, P(p.x + cos(a) * r * rng.range(0.5, 0.86), p.y + r * 0.16 + sin(a) * r * 0.42), r * rng.range(0.2, 0.3), c(greens[i % 4]))
        }
        let a = rng.pick(blooms), b = rng.pick(blooms)
        for i in 0..<5 {                                                    // what trails over the edge
            let x = p.x + (CGFloat(i) / 4 - 0.5) * r * 1.7, len = r * rng.range(0.7, 1.15)
            strokeLine(ctx, [P(x, p.y), P(x + rng.range(-0.1, 0.1) * r, p.y - len)], c(0x3F944A), max(0.4, r * 0.09))
            for k in 0..<4 { fillCircle(ctx, P(x + rng.range(-0.14, 0.14) * r, p.y - len * CGFloat(k + 1) / 4), r * rng.range(0.1, 0.16), c(k % 2 == 0 ? a : 0x55A852)) }
        }
        for _ in 0..<19 {
            let q = P(p.x + rng.range(-0.9, 0.9) * r, p.y + rng.range(-0.28, 0.62) * r)
            let rr = r * rng.range(0.13, 0.2)
            fillCircle(ctx, q, rr, c(rng.chance(0.6) ? a : b).scaled(rng.range(0.88, 1.05)))
            fillCircle(ctx, q, rr * 0.34, c(0xFFF3B0))
        }
    }

    /// A ring of daisies and leaves, for a door.
    static func daisyRing(_ ctx: CGContext, _ p: CGPoint, _ r: CGFloat, rng: inout RNG) {
        for i in 0..<16 {
            let a = CGFloat(i) / 16 * 2 * .pi
            fillCircle(ctx, P(p.x + cos(a) * r, p.y + sin(a) * r), r * 0.34, c(greens[i % 2]))
        }
        for i in 0..<20 {
            let a = CGFloat(i) / 20 * 2 * .pi
            leaf(ctx, P(p.x + cos(a) * r, p.y + sin(a) * r), a + (i % 2 == 0 ? 0.9 : 2.3), r * 0.62, r * 0.2, c(greens[1 + i % 2]))
        }
        for i in 0..<6 {
            let a = CGFloat(i) / 6 * 2 * .pi + 0.5, q = P(p.x + cos(a) * r, p.y + sin(a) * r)
            if i % 2 == 0 { daisy(ctx, q, r * 0.36, turn: a, squash: 1) } else { mophead(ctx, q, r * 0.2, 0xFF6A8C, rng: &rng) }
        }
        sunflower(ctx, P(p.x, p.y - r), r * 0.56, turn: 0.1)
    }

    static func terracotta(_ ctx: CGContext, _ b: CGPoint, w: CGFloat, h: CGFloat, _ hex: UInt32 = 0xC8683C) {
        fillPoly(ctx, [P(b.x - w * 0.44, b.y + h * 0.8), P(b.x + w * 0.44, b.y + h * 0.8), P(b.x + w * 0.33, b.y), P(b.x - w * 0.33, b.y)], c(hex))
        fillPoly(ctx, [P(b.x + w * 0.16, b.y + h * 0.8), P(b.x + w * 0.44, b.y + h * 0.8), P(b.x + w * 0.33, b.y), P(b.x + w * 0.12, b.y)], c(hex).scaled(0.74))
        fillRect(ctx, R(b.x - w * 0.5, b.y + h * 0.74, w, h * 0.26), c(hex).scaled(1.08))
        fillRect(ctx, R(b.x + w * 0.16, b.y + h * 0.74, w * 0.34, h * 0.26), c(hex).scaled(0.8))
    }

    /// One of several things in a pot, `height` tall all told.
    static func potted(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        let ph = h * 0.28
        switch r.int(0, 3) {
        case 0:                                                             // geraniums
            for _ in 0..<9 { fillCircle(ctx, P(b.x + r.range(-0.24, 0.24) * h, b.y + h * r.range(0.3, 0.6)), h * 0.12, c(r.pick(greens))) }
            let red = r.pick([UInt32(0xF0364A), 0xFF6A8C, 0xFF7A3C])
            for i in 0..<6 { mophead(ctx, P(b.x + (CGFloat(i % 3) - 1) * h * 0.19 + r.range(-0.04, 0.04) * h, b.y + h * (i < 3 ? 0.6 : 0.82) + r.range(-0.05, 0.05) * h), h * 0.105, red, rng: &r) }
        case 1:                                                             // lavender
            for i in 0..<13 {
                let a = CGFloat.pi * (0.24 + 0.52 * CGFloat(i) / 12), len = h * r.range(0.56, 0.74)
                let t = P(b.x + cos(a) * len * 0.8, b.y + ph * 0.8 + sin(a) * len)
                strokeLine(ctx, [P(b.x, b.y + ph * 0.8), t], c(0x6E9A6A), h * 0.02)
                for k in 0..<5 { fillCircle(ctx, lerp(P(b.x, b.y + ph * 0.8), t, 0.62 + 0.1 * CGFloat(k)), h * 0.032, c(k % 2 == 0 ? 0x8E6AD8 : 0xB49AF0)) }
            }
        case 2:                                                             // a little lemon tree
            fillRect(ctx, R(b.x - h * 0.02, b.y + ph * 0.8, h * 0.04, h * 0.3), c(0x7A5534))
            let q = P(b.x, b.y + h * 0.72)
            fillCircle(ctx, q, h * 0.25, c(0x2F7A3E))
            for _ in 0..<16 { fillCircle(ctx, P(q.x + r.range(-0.19, 0.17) * h, q.y + r.range(-0.17, 0.2) * h), h * r.range(0.04, 0.07), c(r.pick(greens))) }
            for i in 0..<5 {
                let a = CGFloat(i) * 1.3 + 0.4
                fillEllipse(ctx, R(q.x + cos(a) * h * 0.16 - h * 0.035, q.y + sin(a) * h * 0.15 - h * 0.045, h * 0.07, h * 0.09), c(0xFFDC3A))
            }
        default:                                                            // a hydrangea
            for _ in 0..<10 { leaf(ctx, P(b.x, b.y + h * 0.34), r.range(0, .pi), h * r.range(0.26, 0.36), h * 0.09, c(r.pick(greens))) }
            let blue = r.pick([UInt32(0x6C8CF0), 0xE87AB8, 0xA87AE8])
            for (dx, dy, rr) in [(CGFloat(-0.2), CGFloat(0.52), CGFloat(0.15)), (0.2, 0.5, 0.145), (0, 0.72, 0.17)] { mophead(ctx, P(b.x + dx * h, b.y + dy * h), h * rr, blue, rng: &r) }
        }
        terracotta(ctx, b, w: h * 0.34, h: ph, r.pick([0xC8683C, 0xC8683C, 0x3E7C94, 0xE8DCC4]))
    }

    /// Sunflowers in a glass or a pot.
    static func sunflowerVase(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        let heads: [(CGFloat, CGFloat, CGFloat)] = [(-0.22, 0.66, 0.15), (0.21, 0.62, 0.145), (-0.03, 0.84, 0.165)]
        for (dx, dy, _) in heads {
            strokeLine(ctx, [P(b.x, b.y + h * 0.26), P(b.x + dx * h * 0.7, b.y + dy * h * 0.8), P(b.x + dx * h, b.y + dy * h)], c(0x4C8E44), max(0.4, h * 0.026))
            leaf(ctx, P(b.x + dx * h * 0.5, b.y + dy * h * 0.62), dx < 0 ? 2.5 : 0.6, h * 0.2, h * 0.06, c(0x4C9A4A))
        }
        for (i, f) in heads.enumerated() { sunflower(ctx, P(b.x + f.0 * h, b.y + f.1 * h), f.2 * h, turn: CGFloat(i)) }
        let v = r.pick([UInt32(0x3E8CA8), 0xE85C5C, 0xF0E4CC])
        fillPoly(ctx, [P(b.x - h * 0.09, b.y + h * 0.3), P(b.x + h * 0.09, b.y + h * 0.3), P(b.x + h * 0.13, b.y + h * 0.12), P(b.x + h * 0.08, b.y), P(b.x - h * 0.08, b.y), P(b.x - h * 0.13, b.y + h * 0.12)], c(v))
        fillRect(ctx, R(b.x - h * 0.08, b.y + h * 0.06, h * 0.03, h * 0.2), c(0xFFFFFF, 0.45))
    }

    static func palm(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        strokeLine(ctx, [P(b.x, b.y + h * 0.2), P(b.x + h * 0.03, b.y + h * 0.56)], c(0x9A7448), h * 0.05)
        let top = P(b.x + h * 0.03, b.y + h * 0.56)
        for i in 0..<9 {
            let a = CGFloat.pi * (-0.1 + 1.2 * CGFloat(i) / 8)
            let mid = P(top.x + cos(a) * h * 0.2, top.y + sin(a) * h * 0.26 + h * 0.08), tip = P(top.x + cos(a) * h * 0.38, top.y + sin(a) * h * 0.26 - h * 0.03)
            ctx.beginPath()
            ctx.move(to: top)
            ctx.addQuadCurve(to: tip, control: P(mid.x, mid.y + h * 0.05))
            ctx.addQuadCurve(to: top, control: P(mid.x, mid.y - h * 0.05))
            ctx.setFillColor(c(greens[i % 3]).cg)
            ctx.fillPath()
        }
        terracotta(ctx, b, w: h * 0.26, h: h * 0.24, 0xF0E4CC)
    }

    /// A cone with one, two or three scoops. `b` is its point.
    static func cone(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, scoops: [UInt32], cherry: Bool = true) {
        let w = h * 0.2, ch = h * 0.46
        fillPoly(ctx, [b, P(b.x - w, b.y + ch), P(b.x + w, b.y + ch)], c(0xE0A458))
        clipped(ctx, to: [b, P(b.x - w, b.y + ch), P(b.x + w, b.y + ch)]) {
            for i in -4..<8 {
                let x = b.x + CGFloat(i) * w * 0.42
                strokeLine(ctx, [P(x, b.y + ch), P(x - w * 1.2, b.y)], c(0xB87830, 0.8), h * 0.012)
                strokeLine(ctx, [P(x - w * 1.2, b.y + ch), P(x, b.y)], c(0xB87830, 0.8), h * 0.012)
            }
            fillRect(ctx, R(b.x + w * 0.35, b.y, w, ch), c(0x8A5420, 0.3))
        }
        let step = (h * 0.54 - h * 0.12) / CGFloat(max(1, scoops.count))
        for (i, s) in scoops.enumerated() {
            let y = b.y + ch + step * (CGFloat(i) + 0.4), rr = w * (1.12 - 0.1 * CGFloat(i))
            fillCircle(ctx, P(b.x, y), rr, c(s))
            for k in 0..<4 { fillCircle(ctx, P(b.x + (CGFloat(k) - 1.5) * rr * 0.56, y - rr * 0.55), rr * 0.32, c(s)) }
            fillCircle(ctx, P(b.x + rr * 0.3, y - rr * 0.1), rr * 0.66, c(s).scaled(0.9))
            fillCircle(ctx, P(b.x - rr * 0.32, y + rr * 0.34), rr * 0.3, c(0xFFFFFF, 0.5))
        }
        if cherry { fillCircle(ctx, P(b.x, b.y + h * 0.95), h * 0.05, c(0xE8243A)) }
    }

    // MARK: - Shade

    /// The canopy of a parasol: six panels, lit from the left. `top` is its peak, `w` half its width.
    static func canopy(_ ctx: CGContext, top: CGPoint, half w: CGFloat, height h: CGFloat, colors: [RGBA], scallop: CGFloat = 0) {
        let n = 6, base = top.y - h
        let edge = (0...n).map { -cos(.pi * CGFloat($0) / CGFloat(n)) * w }
        for i in 0..<n {
            let a = P(top.x + edge[i], base), b = P(top.x + edge[i + 1], base)
            let col = colors[i % colors.count].scaled(1.06 - 0.36 * CGFloat(i) / CGFloat(n - 1))
            if scallop > 0 {
                ctx.saveGState()
                ctx.clip(to: R(a.x, base - scallop, b.x - a.x, scallop + 0.2))
                fillEllipse(ctx, R(a.x, base - scallop, b.x - a.x, scallop * 2), col.scaled(0.86))
                ctx.restoreGState()
            }
            ctx.beginPath()
            ctx.move(to: a)
            if scallop > 0 { ctx.addLine(to: b) } else { ctx.addQuadCurve(to: b, control: P((a.x + b.x) / 2, base + h * 0.16)) }
            ctx.addQuadCurve(to: top, control: P(top.x + edge[i + 1] * 0.74, top.y - h * 0.16))
            ctx.addQuadCurve(to: a, control: P(top.x + edge[i] * 0.74, top.y - h * 0.16))
            ctx.setFillColor(col.cg)
            ctx.fillPath()
        }
        strokeLine(ctx, [P(top.x - w * 0.62, top.y - h * 0.44), P(top.x - w * 0.3, top.y - h * 0.16)], c(0xFFFFFF, 0.4), max(0.5, h * 0.05))
    }

    /// An Adirondack chair, which up here is called a Muskoka chair, from the front. Its back is `h` high.
    static func muskoka(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, _ hex: UInt32) {
        let u = h / 36, col = c(hex)
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + x * u, b.y + y * u) }
        func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ hh: CGFloat, _ k: CGFloat, _ rad: CGFloat = 0.6) { fillRound(ctx, R(b.x + x * u, b.y + y * u, w * u, hh * u), rad * u, col.scaled(k)) }
        box(-14.5, 0, 3, 18, 0.66)                                          // back legs, in shadow
        box(11.5, 0, 3, 18, 0.6)
        for i in -3...3 {                                                   // the fanned back
            let x = CGFloat(i), top = 36 - x * x * 0.62
            fillPoly(ctx, [q(x * 3.1 - 1.4, 11), q(x * 3.1 + 1.4, 11), q(x * 3.9 + 1.75, top - 1.4), q(x * 3.9, top), q(x * 3.9 - 1.75, top - 1.4)], col.scaled(1.02 - 0.05 * (x + 3)))
            strokeLine(ctx, [q(x * 3.1 - 1.3, 11.5), q(x * 3.9 - 1.6, top - 2)], c(0xFFFFFF, 0.35), 0.4 * u)
        }
        fillRect(ctx, R(b.x - 12 * u, b.y + 23 * u, 24 * u, 1.4 * u), col.scaled(0.6).with(0.5))
        fillPoly(ctx, [q(-10.5, 15), q(10.5, 15), q(13, 9.5), q(-13, 9.5)], col.scaled(0.9))     // the seat, and the board in front of it
        for k in 0..<3 { fillRect(ctx, R(b.x - 12.6 * u, b.y + (10.8 + CGFloat(k) * 1.6) * u, 25 * u, 0.35 * u), col.scaled(0.5).with(0.7)) }
        box(-13.4, 7, 26.8, 3, 0.8)
        box(-15, 0, 3.2, 18.4, 1)
        box(11.8, 0, 3.2, 18.4, 0.84)
        box(-18.6, 17.6, 9.4, 2.4, 1.1, 1.1)
        box(9.2, 17.6, 9.4, 2.4, 0.98, 1.1)
    }

    static func beachBall(_ ctx: CGContext, _ p: CGPoint, _ r: CGFloat, daylit: Bool = true) {
        func k(_ h: UInt32) -> RGBA { daylit ? c(h) : RGBA(h) }
        ctx.saveGState()
        ctx.addEllipse(in: R(p.x - r, p.y - r, r * 2, r * 2))
        ctx.clip()
        let cols: [UInt32] = [0xF03A4A, 0xFFFFFF, 0xFFC928, 0xFFFFFF, 0x2A8CE0, 0xFFFFFF]
        let hub = P(p.x - r * 0.24, p.y + r * 0.34)
        for i in 0..<6 {
            let a0 = CGFloat(i) / 6 * 2 * .pi + 0.3, a1 = a0 + .pi / 3
            ctx.beginPath()
            ctx.move(to: hub)
            ctx.addLine(to: P(hub.x + cos(a0) * r * 3, hub.y + sin(a0) * r * 3))
            ctx.addLine(to: P(hub.x + cos(a1) * r * 3, hub.y + sin(a1) * r * 3))
            ctx.closePath()
            ctx.setFillColor(k(cols[i]).cg)
            ctx.fillPath()
        }
        fillCircle(ctx, hub, r * 0.17, k(0xFFFFFF))
        ctx.drawRadialGradient(makeGradient([(0, RGBA(0x10143A, 0)), (0.66, RGBA(0x10143A, 0.04)), (1, RGBA(0x10143A, 0.42))]), startCenter: P(p.x - r * 0.3, p.y + r * 0.36), startRadius: 0,
                               endCenter: P(p.x - r * 0.1, p.y + r * 0.1), endRadius: r * 1.2, options: [.drawsAfterEndLocation])
        ctx.restoreGState()
        fillEllipse(ctx, R(p.x - r * 0.56, p.y + r * 0.34, r * 0.36, r * 0.26), RGBA(0xFFFFFF, 0.6))
    }

    /// A wedge of watermelon, rind down. `b` is the middle of the rind.
    static func melon(_ ctx: CGContext, _ b: CGPoint, half w: CGFloat, daylit: Bool = true) {
        func k(_ h: UInt32) -> RGBA { daylit ? c(h) : RGBA(h) }
        func slice(_ s: CGFloat, _ y: CGFloat, _ col: RGBA) {
            ctx.beginPath()
            ctx.move(to: P(b.x - w * s, b.y + w * 0.62))
            ctx.addQuadCurve(to: P(b.x + w * s, b.y + w * 0.62), control: P(b.x, b.y + y))
            ctx.closePath()
            ctx.setFillColor(col.cg)
            ctx.fillPath()
        }
        slice(1, -w * 0.62, k(0x2E8A42))
        slice(0.92, -w * 0.46, k(0xE8F4C8))
        slice(0.84, -w * 0.3, k(0xF0444E))
        for (x, y) in [(CGFloat(-0.44), CGFloat(0.46)), (-0.16, 0.34), (0.14, 0.44), (0.4, 0.5), (0.02, 0.2)] { fillEllipse(ctx, R(b.x + x * w - w * 0.03, b.y + y * w - w * 0.05, w * 0.06, w * 0.1), k(0x2A1210)) }
    }

    /// A small sun, for banners, paper cut-outs and video boards.
    static func sun(_ ctx: CGContext, _ p: CGPoint, _ s: CGFloat, _ color: RGBA) {
        fillCircle(ctx, p, s * 0.56, color)
        for i in 0..<8 {
            let a = CGFloat(i) / 8 * 2 * .pi, b: CGFloat = 0.3
            fillPoly(ctx, [P(p.x + cos(a - b) * s * 0.66, p.y + sin(a - b) * s * 0.66), P(p.x + cos(a) * s, p.y + sin(a) * s), P(p.x + cos(a + b) * s * 0.66, p.y + sin(a + b) * s * 0.66)], color)
        }
    }

    // MARK: - On the grass

    /// Daisies, dandelions and clover in drifts, over one tile of the verge or the park.
    static func wildflowers(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        let key = Int(absX)
        func h(_ i: Int, _ k: UInt64) -> CGFloat { hash01(i &+ key &* 7, seed &+ k) }
        ctx.setLineCap(.round)
        for i in 0..<Int(width / (park ? 9 : 7)) {                           // tufts along the skyline of the bank
            let x = 3 + h(i, 21) * (width - 6), y = surface(x) - 0.6, tall = (park ? 2.2 : 3.6) * (0.6 + 0.8 * h(i, 22))
            for k in 0..<3 {
                let lean = (CGFloat(k) - 1) * 0.5 + h(i, 23) * 0.4 - 0.2
                strokeLine(ctx, [P(x + CGFloat(k) * 0.7, y), P(x + CGFloat(k) * 0.7 + lean * tall, y + tall)], c(k == 1 ? 0x6FB24E : 0x4E9440), 0.5)
            }
        }
        ctx.setLineCap(.butt)
        for i in 0..<Int(width / (park ? 2.6 : 1.5)) {
            let x = 5 + h(i, 31) * (width - 10), top = surface(x)
            // they grow in drifts, each of mostly one kind
            let drift = noise1((absX + x) / 64, seed &+ 41)
            guard h(i, 32) < drift * 1.7 - 0.45 else { continue }
            let low: CGFloat = park ? 5 : 8
            let t = pow(h(i, 33), 0.8)                                       // 0 at our feet … 1 at the far edge
            let y = lerp(low, top - 1.5, t)
            let r = lerp(park ? 1.7 : 3.1, park ? 1.1 : 1.35, t) * (0.8 + 0.4 * h(i, 34))
            let kind = (noise1((absX + x) / 110, seed &+ 51) * 0.8 + h(i, 35) * 0.35)
            strokeLine(ctx, [P(x, y), P(x + 0.3, y - r * 1.7)], c(0x4E9440, 0.9), max(0.35, r * 0.2))
            if kind < 0.53 {
                daisy(ctx, P(x, y), r, turn: h(i, 36) * 3, squash: 0.7)
            } else if kind < 0.73 {
                if h(i, 37) < 0.3 {                                          // gone to seed
                    fillCircle(ctx, P(x, y + r * 0.8), r * 1.05, c(0xF4F6F0, 0.34))
                    for k in 0..<9 {
                        let a = CGFloat(k) / 9 * 2 * .pi
                        strokeLine(ctx, [P(x, y + r * 0.8), P(x + cos(a) * r, y + r * 0.8 + sin(a) * r)], c(0xFFFFFF, 0.75), 0.25)
                    }
                    fillCircle(ctx, P(x, y + r * 0.8), r * 0.2, c(0x8A9A6A))
                } else {
                    petals(ctx, P(x, y), n: 11, from: 0, len: r * 0.9, wid: r * 0.34, squash: 0.66) { c($0 % 2 == 0 ? 0xFFCB1E : 0xFFE04A) }
                    fillEllipse(ctx, R(x - r * 0.4, y - r * 0.26, r * 0.8, r * 0.6), c(0xFFE468))
                }
            } else if kind < 0.9 {
                for k in 0..<3 { fillCircle(ctx, P(x + (CGFloat(k) - 1) * r * 0.7, y - r * 1.5 + (k == 1 ? r * 0.5 : 0)), r * 0.5, c(0x4FA050)) }
                fillCircle(ctx, P(x, y), r * 0.72, c(0xE8A6D0))
                fillCircle(ctx, P(x - r * 0.15, y + r * 0.2), r * 0.44, c(0xFAE0F0))
            } else {
                daisy(ctx, P(x, y), r * 0.8, petal: 0xB79CF4, eye: 0xFFE468, turn: h(i, 36) * 3, squash: 0.7)
            }
        }
    }

    // MARK: - Standing on the verge

    /// Puts a picture on the ground. `sink` is how much of it is buried in the grass.
    private static func stand(_ b: Bitmap, _ g: CGPoint, sink: CGFloat = 5, plane: Int = 0) -> Placed {
        [(plane, imageLayer(b, origin: P(g.x - b.size.width / 2, g.y - sink)))]
    }

    static let shades: [[UInt32]] = [[0xFF6A5A, 0xFFF4E0], [0x2AA8A8, 0xFFF4E0], [0xFFC02E, 0xFFF8EC], [0xF472A8, 0xFFF0F4], [0x3A78D8, 0xFFFFFF]]

    /// A café table under a parasol, and a chair drawn up on either side.
    static func patio(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let pick = rng.int(0, shades.count - 1)
        let bmp = cached("patio\(pick)", scale) {
            makeBitmap(92, 88, scale: scale, tone: Light.near) { ctx in
                let x: CGFloat = 46, iron = c(0x3A4250)
                fillRect(ctx, R(x - 1, 6, 2, 76), c(0xD8C4A0))
                fillRect(ctx, R(x + 0.2, 6, 0.8, 76), c(0x8A7450))
                for s: CGFloat in [-1, 1] {                                  // bistro chairs, side on
                    let cx = x + s * 31
                    strokeLine(ctx, [P(cx + s * 8, 2), P(cx + s * 6.4, 20), P(cx + s * 9.4, 42)], iron, 1.5)
                    strokeLine(ctx, [P(cx - s * 6, 2), P(cx - s * 5, 20)], iron, 1.5)
                    strokeLine(ctx, [P(cx + s * 7.6, 30), P(cx - s * 1.5, 21)], iron, 1)
                    fillRound(ctx, R(cx - 8, 19.4, 16, 2.8), 1.2, c(shades[pick][0]))
                    fillRound(ctx, R(cx - 8, 19.4, 16, 1), 0.5, c(shades[pick][0]).scaled(0.7))
                    fillPoly(ctx, [P(cx + s * 7.2, 29), P(cx + s * 8.6, 29), P(cx + s * 10.2, 42), P(cx + s * 8.6, 42)], c(shades[pick][0]))
                }
                fillRect(ctx, R(x - 1.7, 3, 3.4, 23), iron)
                fillRound(ctx, R(x - 11, 1, 22, 3.4), 1.5, iron)
                fillEllipse(ctx, R(x - 19, 25.4, 38, 4.6), c(0xB8C0C8))
                fillEllipse(ctx, R(x - 19, 26.4, 38, 4.4), c(0xF4F6F4))
                // a jug of something cold, two glasses and a plate
                fillRound(ctx, R(x - 12.5, 29, 6.4, 9), 1.4, c(0xFFE27A, 0.92))
                fillRect(ctx, R(x - 12.5, 36, 6.4, 2.4), c(0xFFFFFF, 0.8))
                fillCircle(ctx, P(x - 9.6, 33), 1.3, c(0xFFC21E))
                strokeLine(ctx, [P(x - 6.2, 36), P(x - 4, 35), P(x - 4.4, 31), P(x - 6.2, 30.4)], c(0xFFFFFF, 0.9), 0.8)
                for gx: CGFloat in [4, 11] {
                    fillRect(ctx, R(x + gx, 29, 3.4, 5.4), c(0xFFE27A, 0.95))
                    strokeLine(ctx, [P(x + gx + 1.6, 30), P(x + gx + 3.4, 38)], c(0xF03A4A), 0.7)
                }
                canopy(ctx, top: P(x, 83), half: 40, height: 20, colors: shades[pick].map { c($0) }, scallop: 4.4)
                fillCircle(ctx, P(x, 84), 1.5, c(0xD8C4A0))
            }
        }
        return stand(bmp, g, sink: 6)
    }

    static func sunflowers(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let pick = rng.int(0, 1)
        let bmp = cached("sunflowers\(pick)", scale) {
            makeBitmap(66, 80, scale: scale, tone: Light.near) { ctx in
                var r = RNG(pick == 0 ? 31 : 47)
                let stems: [(CGFloat, CGFloat, CGFloat)] = pick == 0 ? [(17, 50, 8.4), (49, 46, 8), (34, 66, 10)] : [(14, 44, 7.6), (28, 64, 9.6), (43, 53, 8.6), (55, 38, 7)]
                for (i, s) in stems.enumerated() {
                    let foot = P(33 + (s.0 - 33) * 0.55, 0), top = P(s.0, s.1)
                    ctx.beginPath()
                    ctx.move(to: foot)
                    ctx.addQuadCurve(to: top, control: P(foot.x, s.1 * 0.6))
                    ctx.setStrokeColor(c(i % 2 == 0 ? 0x4C8E44 : 0x3F7E3E).cg)
                    ctx.setLineWidth(1.9)
                    ctx.strokePath()
                    var y: CGFloat = 9
                    var side: CGFloat = i % 2 == 0 ? 1 : -1
                    while y < s.1 - 12 {
                        let x = lerp(foot.x, top.x, pow(y / s.1, 2))
                        leaf(ctx, P(x, y), side > 0 ? r.range(0.1, 0.6) : .pi - r.range(0.1, 0.6), r.range(11, 15), 4.2, c(greens[r.int(0, 2)]))
                        side = -side
                        y += r.range(6, 8.5)
                    }
                }
                for (i, s) in stems.enumerated() { sunflower(ctx, P(s.0, s.1), s.2, turn: CGFloat(i) * 0.7) }
            }
        }
        return stand(bmp, g)
    }

    /// Half a barrel, full of petunias.
    static func barrel(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let pick = rng.int(0, 2)
        let bmp = cached("barrel\(pick)", scale) {
            makeBitmap(50, 42, scale: scale, tone: Light.near) { ctx in
                var r = RNG(UInt64(pick) &* 17 &+ 5)
                fillPoly(ctx, [P(9, 2), P(41, 2), P(44, 20), P(6, 20)], c(0x9A6A3C))
                for i in 0..<7 { fillRect(ctx, R(8 + CGFloat(i) * 5.2, 2, 0.7, 18), c(0x5E3E20, 0.7)) }
                fillPoly(ctx, [P(32, 2), P(41, 2), P(44, 20), P(33.5, 20)], c(0x3A2410, 0.35))
                for y: CGFloat in [5, 14.5] { fillRect(ctx, R(7, y, 36, 2), c(0x5A626E)) }
                for _ in 0..<40 { fillCircle(ctx, P(25 + r.range(-20, 20), 21 + r.range(-3, 11)), r.range(2.4, 4), c(r.pick(greens))) }
                let sets: [[UInt32]] = [[0xF03A78, 0xFFFFFF, 0xB36AE0], [0xFF6A3C, 0xFFD23C, 0xFFF4E0], [0x8C6AF0, 0xFF9AC8, 0xFFFFFF]]
                for _ in 0..<44 {
                    let q = P(25 + r.range(-21, 21), 21 + r.range(-7, 14) * (1 - 0.2 * r.unit())), rr = r.range(1.6, 2.5)
                    petals(ctx, q, n: 5, from: 0, len: rr, wid: rr * 0.95, turn: r.unit() * 3) { _ in c(sets[pick][Int(q.x + q.y) % 3]) }
                    fillCircle(ctx, q, rr * 0.28, c(0xFFF0A0))
                }
            }
        }
        return stand(bmp, g)
    }

    static func hydrangea(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let pick = rng.int(0, 2)
        let bmp = cached("hydrangea\(pick)", scale) {
            makeBitmap(64, 44, scale: scale, tone: Light.near) { ctx in
                var r = RNG(UInt64(pick) &* 13 &+ 9)
                for _ in 0..<60 {
                    let a = r.range(0, .pi), d = r.unit().squareRoot()
                    leaf(ctx, P(32 + cos(a) * 24 * d, 3 + sin(a) * 28 * d), a + r.range(-0.6, 0.6), r.range(7, 10), 3.4, c(r.pick(greens)).scaled(0.7 + 0.35 * d))
                }
                let hue: UInt32 = [0x6C8CF0, 0xE87AB8, 0xA884EC][pick]
                for (x, y, rr) in [(CGFloat(13), CGFloat(13), CGFloat(6.2)), (26, 11, 5.8), (41, 12, 6.4), (52, 15, 5.6), (19, 24, 6.4), (34, 25, 7), (47, 26, 6), (28, 35, 5.8), (40, 35, 5.4)] {
                    mophead(ctx, P(x, y), rr, hue, rng: &r)
                }
            }
        }
        return stand(bmp, g)
    }

    /// Somebody's lemonade stand. Nobody is minding it: there is a jar.
    static func lemonade(at g: CGPoint, scale: CGFloat) -> Placed {
        let bmp = cached("lemonade", scale) {
            makeBitmap(66, 72, scale: scale, tone: Light.near) { ctx in
                let wood = c(0xD8A86A)
                for x: CGFloat in [9, 54.4] {
                    fillRect(ctx, R(x, 0, 2.6, 62), c(0xB4824A))
                    fillRect(ctx, R(x + 1.6, 0, 1, 62), c(0x7E5628, 0.6))
                }
                fillRect(ctx, R(7, 4, 52, 22), wood)
                for y: CGFloat in [4, 11.3, 18.6] { fillRect(ctx, R(7, y, 52, 0.6), c(0x7E5628, 0.8)) }
                fillRect(ctx, R(4, 26, 58, 3), c(0xEBC48C))
                fillRect(ctx, R(4, 26, 58, 0.9), c(0x8E6434))
                // the price, in somebody's best lettering
                fillRound(ctx, R(18, 7.5, 30, 14), 1.4, c(0xFFFBEA))
                drawLabel(ctx, "25¢", font: makeFont("MarkerFelt-Wide", 11), center: P(33, 14.4), color: c(0xE83A4A))
                // a jug, a stack of cups, a jar of coins, lemons
                fillRound(ctx, R(13, 29, 11, 15), 2.4, c(0xFFE469))
                fillRect(ctx, R(13, 40, 11, 4), c(0xFFFFFF, 0.72))
                strokeLine(ctx, [P(24, 41), P(28, 39.5), P(27.4, 32.6), P(24, 32)], c(0xFFFFFF, 0.9), 1.3)
                fillCircle(ctx, P(17, 34.6), 2, c(0xFFC81E))
                fillCircle(ctx, P(20.6, 37), 1.6, c(0xFFF6D0))
                for k in 0..<4 { fillPoly(ctx, [P(32, 29 + CGFloat(k) * 2.2), P(37, 29 + CGFloat(k) * 2.2), P(37.6, 32.6 + CGFloat(k) * 2.2), P(31.4, 32.6 + CGFloat(k) * 2.2)], c(k % 2 == 0 ? 0xF03A4A : 0xFFFFFF)) }
                fillRound(ctx, R(50, 29, 6, 7.4), 1.2, c(0xCFE8F0, 0.8))
                fillRect(ctx, R(50.6, 29.4, 4.8, 3), c(0xD89A3A))
                for (x, y) in [(CGFloat(42), CGFloat(30.8)), (46, 30.8), (44, 33.6)] { fillEllipse(ctx, R(x - 2.2, y - 1.8, 4.4, 3.6), c(0xFFDC3A)) }
                // the board overhead, and a strip of bunting
                let board = R(3, 55, 60, 13)
                fillRound(ctx, board, 2, c(0xFFD93A))
                fillRound(ctx, board.insetBy(dx: 1.2, dy: 1.2), 1.4, c(0xFFF3B8))
                drawLabel(ctx, "LEMONADE", font: fittedFont("MarkerFelt-Wide", "LEMONADE", maxWidth: 53, maxSize: 13), center: P(33, 61.6), color: c(0x2E8A42))
                for i in 0..<9 { fillPoly(ctx, [P(6 + CGFloat(i) * 6, 54.6), P(11.4 + CGFloat(i) * 6, 54.6), P(8.7 + CGFloat(i) * 6, 49)], c([0xF03A4A, 0xFFFFFF, 0x2AA8A8][i % 3])) }
            }
        }
        return stand(bmp, g, sink: 4)
    }

    static func chairs(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let sets: [[UInt32]] = [[0xE8404A, 0x2AA0B0], [0xFFC02E, 0xF4F4EE], [0x3E9A5A, 0xFF7A4A]]
        let pick = rng.int(0, sets.count - 1)
        let bmp = cached("chairs\(pick)", scale) {
            makeBitmap(86, 42, scale: scale, tone: Light.near) { ctx in
                muskoka(ctx, P(21, 2), height: 38, sets[pick][0])
                muskoka(ctx, P(65, 1), height: 38, sets[pick][1])
                fillRect(ctx, R(40.4, 1, 5.2, 12), c(0xB4824A))              // a stump to put a glass on
                fillEllipse(ctx, R(38.4, 11.4, 9.2, 3.2), c(0xE8C890))
                fillRect(ctx, R(41.4, 13.4, 3, 5), c(0xFFE27A))
                strokeLine(ctx, [P(43, 14), P(44.8, 21)], c(0xF03A4A), 0.7)
            }
        }
        return stand(bmp, g, sink: 6)
    }

    static func bicycle(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let hues: [UInt32] = [0x2AA89A, 0xF0584A, 0x3A78D8]
        let pick = rng.int(0, hues.count - 1)
        let bmp = cached("bicycle\(pick)", scale) {
            makeBitmap(78, 52, scale: scale, tone: Light.near) { ctx in
                var r = RNG(19)
                let frame = c(hues[pick]), a = P(17, 15), b = P(60, 15), crank = P(36, 14), seat = P(30, 34), head = P(53, 36)
                for w in [a, b] {
                    ctx.setStrokeColor(c(0x20242C).cg)
                    ctx.setLineWidth(1.9)
                    ctx.strokeEllipse(in: R(w.x - 13, w.y - 13, 26, 26))
                    ctx.setStrokeColor(c(0xD0D8E0).cg)
                    ctx.setLineWidth(0.6)
                    ctx.strokeEllipse(in: R(w.x - 11.8, w.y - 11.8, 23.6, 23.6))
                    for i in 0..<8 {
                        let t = CGFloat(i) / 8 * .pi
                        strokeLine(ctx, [P(w.x - cos(t) * 12, w.y - sin(t) * 12), P(w.x + cos(t) * 12, w.y + sin(t) * 12)], c(0xC8D0D8, 0.55), 0.3)
                    }
                }
                ctx.setLineCap(.round)
                strokeLine(ctx, [a, crank, seat, a], frame, 1.9)
                strokeLine(ctx, [crank, head], frame, 2.1)
                strokeLine(ctx, [P(31, 31), P(52, 33)], frame.scaled(1.1), 1.9)
                strokeLine(ctx, [b, head, P(51.6, 42)], frame.scaled(0.9), 1.9)
                strokeLine(ctx, [P(51.6, 42), P(46, 43.4)], c(0x20242C), 1.8)
                strokeLine(ctx, [P(30, 34), P(28.6, 39)], c(0xD0D8E0), 1.5)
                strokeLine(ctx, [P(24, 39.6), P(33.6, 39.2)], c(0x6A3C22), 2.8)
                fillCircle(ctx, crank, 3, c(0xC8D0D8))
                strokeLine(ctx, [P(38, 11), P(35, 18)], c(0x20242C), 1.4)
                strokeLine(ctx, [crank, P(30, 1)], c(0x20242C), 1.2)
                ctx.setLineCap(.butt)
                // the basket, full of whatever was in flower
                fillPoly(ctx, [P(55, 41), P(70, 41), P(67.6, 31), P(56.6, 31)], c(0xC8965A))
                for k in 0..<4 { strokeLine(ctx, [P(56, 33 + CGFloat(k) * 2.4), P(69, 33 + CGFloat(k) * 2.4)], c(0x8A5E30, 0.8), 0.5) }
                for _ in 0..<8 { leaf(ctx, P(62.5, 40), r.range(0.3, 2.8), r.range(7, 10), 2.4, c(r.pick(greens))) }
                for i in 0..<6 { daisy(ctx, P(56 + CGFloat(i) * 2.7, 43.6 + CGFloat(i % 3) * 2), 2.7, petal: [0xFFFFFF, 0xFFB03C, 0xFF8AB8][i % 3], squash: 1) }
            }
        }
        return stand(bmp, g, sink: 5)
    }

    /// A checked cloth on the grass with lunch on it, and a line of ants leaving with the crumbs.
    static func picnic(at g: CGPoint, scale: CGFloat, plane: Int) -> Placed {
        let bmp = cached("picnic", scale) {
            makeBitmap(92, 40, scale: scale, tone: Light.near) { ctx in
                let cloth = [P(6, 2), P(72, 2), P(82, 17), P(18, 17)]
                fillPoly(ctx, cloth.map { P($0.x + 1, $0.y - 1.2) }, c(0x1E4A22, 0.5))
                clipped(ctx, to: cloth) {
                    fillRect(ctx, R(0, 0, 92, 20), c(0xFFF6EE))
                    for i in 0..<12 { fillPoly(ctx, [P(CGFloat(i) * 8 - 2, 2), P(CGFloat(i) * 8 + 2, 2), P(CGFloat(i) * 7.6 + 14, 17), P(CGFloat(i) * 7.6 + 10.2, 17)], c(0xF0444E, 0.62)) }
                    for (y, h) in [(CGFloat(3), CGFloat(2.6)), (8, 2.2), (12.6, 1.8)] { fillRect(ctx, R(0, y, 92, h), c(0xF0444E, 0.5)) }
                }
                // the hamper
                fillRound(ctx, R(22, 11, 21, 12), 1.6, c(0xC8965A))
                for k in 0..<4 { fillRect(ctx, R(22, 12.8 + CGFloat(k) * 2.7, 21, 0.5), c(0x8A5E30, 0.8)) }
                for k in 0..<6 { fillRect(ctx, R(24 + CGFloat(k) * 3.4, 11, 0.5, 12), c(0x8A5E30, 0.5)) }
                fillPoly(ctx, [P(21, 23), P(44, 23), P(41, 28), P(19, 27)], c(0xB4804A))
                fillPoly(ctx, [P(30, 22), P(43, 23), P(45, 19), P(37, 17.4)], c(0xFFF6EE))
                ctx.setStrokeColor(c(0x8A5E30).cg)
                ctx.setLineWidth(1.4)
                ctx.strokeEllipse(in: R(25, 20, 15, 13))
                melon(ctx, P(55, 7.4), half: 8.6)
                fillRect(ctx, R(66, 9, 4.4, 7), c(0xFFE27A, 0.95))
                strokeLine(ctx, [P(68.4, 10), P(70.8, 20)], c(0xF03A4A), 0.8)
                for (i, x) in [CGFloat(75), 78, 81, 84, 87, 90].enumerated() { // the ants
                    fillEllipse(ctx, R(x - 0.9, 5.2 + sin(CGFloat(i) * 1.3) * 0.7, 1.8, 0.9), c(0x2A1A12))
                    fillCircle(ctx, P(x, 6.6 + sin(CGFloat(i) * 1.3) * 0.7), 0.7, c(i % 2 == 0 ? 0xF4D8A0 : 0xF0444E))
                }
            }
        }
        return stand(bmp, g, sink: plane == 2 ? 24 : 5, plane: plane)
    }

    /// A Canada goose, grazing as though it owned the place.
    static func goose(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let holder = plainLayer(), w: CGFloat = 54
        let body = gooseBody(scale: scale), neck = gooseNeck(scale: scale)
        let n = neck.layer(at: P(37, 21))
        holder.addSublayer(n)
        holder.addSublayer(body.layer(at: P(22, 0)))
        QuackPose.loop(n, "transform.rotation.z", [0, 0.06, 0, -2.05, -1.95, -2.1, -2, 0], period: CFTimeInterval(rng.range(8, 12)), phase: rng.unit())
        holder.bounds = R(0, 0, w, 48)
        holder.position = P(g.x - w / 2, g.y - 2)
        if rng.chance(0.5) {
            holder.transform = CATransform3DMakeScale(-1, 1, 1)
            holder.position.x = g.x + w / 2
        }
        return [(0, holder)]
    }

    static func gooseBody(scale: CGFloat) -> QuackArt.Part {
        QuackArt.part(R(-22, -1, 46, 32), scale: scale) { ctx in
            let ink = QuackArt.ink
            ctx.setLineCap(.round)
            for x: CGFloat in [-2, 4] {
                strokeLine(ctx, [P(x, 9), P(x + 0.6, 1)], ink, 2.2)
                fillPoly(ctx, [P(x - 0.6, 0), P(x + 5.6, 0), P(x + 1.2, 2.8)], ink)
            }
            ctx.setLineCap(.butt)
            let trunk = QuackArt.smooth([P(-20, 15.6), P(-12, 21), P(0, 25), P(12, 25.6), P(18.6, 20), P(17, 12.4), P(8, 7.6), P(-6, 7.4), P(-15, 11)])
            QuackArt.outline(ctx, [trunk], width: 0.7)
            ctx.saveGState()
            ctx.addPath(trunk)
            ctx.clip()
            vGradient(ctx, R(-22, 6, 46, 21), [(0, RGBA(0xB8A48C)), (0.5, RGBA(0xA08A70)), (1, RGBA(0x8A7258))])
            fillEllipse(ctx, R(8, 9, 14, 17), RGBA(0xD8C8B0))                // the pale breast
            fillEllipse(ctx, R(-20, 6, 15, 8), RGBA(0xF4F0E8))               // white underneath
            fillPoly(ctx, [P(-22, 13), P(-22, 20), P(-12.6, 17.4)], RGBA(0x221C1A))
            let wing = QuackArt.smooth([P(-16, 16.4), P(-8, 21.6), P(4, 23.6), P(10, 20), P(6, 14), P(-4, 12.4)])
            ctx.addPath(wing)
            ctx.setFillColor(RGBA(0x6E5842).cg)
            ctx.fillPath()
            for k in 0..<5 { QuackArt.crease(ctx, [P(8 - CGFloat(k) * 4.4, 20.4), P(5 - CGFloat(k) * 4.4, 17), P(4 - CGFloat(k) * 4.6, 14)], RGBA(0xB09878, 0.9), 0.7) }
            ctx.restoreGState()
        }
    }

    /// Hinged at the breast, standing straight up.
    static func gooseNeck(scale: CGFloat) -> QuackArt.Part {
        QuackArt.part(R(-8, -6, 20, 32), scale: scale) { ctx in
            let neck = QuackArt.smooth([P(-5, -2), P(-3, 7), P(-3.2, 14), P(-2.2, 20), P(2, 22.6), P(6, 21.2), P(6.4, 17.8), P(2.6, 15.8), P(2.2, 9), P(3.6, 1), P(1, -3.6)])
            let bill = QuackArt.smooth([P(5.4, 20.8), P(10.4, 18.6), P(10.2, 17.2), P(5.4, 17.4)])
            QuackArt.outline(ctx, [bill, neck], width: 0.7)
            ctx.setFillColor(RGBA(0x1C1A1E).cg)
            ctx.addPath(bill)
            ctx.addPath(neck)
            ctx.fillPath()
            ctx.saveGState()
            ctx.addPath(neck)
            ctx.clip()
            fillEllipse(ctx, R(-1.4, 13.6, 4, 7.4), RGBA(0xF8F6F0))
            fillRect(ctx, R(-8, -6, 20, 5), RGBA(0xD8C8B0))
            ctx.restoreGState()
            fillCircle(ctx, P(3.6, 20), 0.75, RGBA(0xF8F6F0))
            fillCircle(ctx, P(3.7, 20), 0.45, RGBA(0x000000))
        }
    }

    /// The water from a lawn sprinkler, thrown to the right; `second` is the same a moment later.
    static func spray(scale: CGFloat, second: Bool) -> Bitmap {
        cached("spray\(second)", scale) {
            makeBitmap(64, 48, scale: scale, tone: Light.near) { ctx in
                for jet in 0..<7 {
                    let vx = 26 + CGFloat(jet) * 5.4, vy = 70 - CGFloat(jet) * 2.6
                    var t: CGFloat = second ? 0.07 : 0.025
                    while t < 1.3 {
                        let x = 2 + vx * t * 0.78, y = 4 + vy * t - 62 * t * t
                        if y < 0 || x > 62 { break }
                        let far = t / 1.2
                        fillCircle(ctx, P(x, y), 0.55 + 0.5 * far, c(0xFFFFFF, 0.85 - 0.3 * far))
                        t += 0.062 + 0.03 * far
                    }
                }
                ctx.saveGState()
                ctx.translateBy(x: 30, y: 14)
                ctx.scaleBy(x: 1, y: 0.6)
                drawGlow(ctx, at: .zero, radius: 28, color: c(0xEAF6FF), alpha: 0.3, additive: false)
                ctx.restoreGState()
            }
        }
    }

    /// A sprinkler swinging to and fro, and the bit of rainbow that comes with it.
    static func sprinkler(at g: CGPoint, scale: CGFloat, big k: CGFloat = 1) -> Placed {
        let holder = plainLayer(), W: CGFloat = 130
        holder.bounds = R(0, 0, W, 50)
        let foot = cached("sprinkler", scale) {
            makeBitmap(26, 12, scale: scale, tone: Light.near) { ctx in
                strokeLine(ctx, [P(0, 1.6), P(8, 2), P(14, 3.6)], c(0x2E8A42), 1.5)      // the hose
                fillRound(ctx, R(6, 0, 15, 2.2), 1, c(0xFFC21E))
                fillRect(ctx, R(11, 2, 4, 3.4), c(0xE8A010))
                fillRound(ctx, R(7.6, 5, 11, 2.4), 1.1, c(0xE8EEF2))
            }
        }
        let bow = cached("rainbow", scale) {
            makeBitmap(100, 46, scale: scale) { ctx in
                for (i, h) in [UInt32(0xFF5A5A), 0xFFA03C, 0xFFE24A, 0x5AD87A, 0x4AA8FF, 0xA070F0].enumerated() {
                    ctx.setStrokeColor(RGBA(h, 0.2).cg)
                    ctx.setLineWidth(1.5)
                    ctx.strokeEllipse(in: R(8 + CGFloat(i) * 1.4, -38 + CGFloat(i) * 1.4, 84 - CGFloat(i) * 2.8, 78 - CGFloat(i) * 2.8))
                }
            }
        }
        if Env.isDay && Env.weather.cloud < 0.6 {
            let b = imageLayer(bow, origin: P(W / 2 - 50, 2))
            Anim.pulse(b, lo: 0.25, hi: 0.9, period: 5.2, phase: 0)
            holder.addSublayer(b)
        }
        let fan = plainLayer()
        fan.position = P(W / 2, 4)
        for second in [false, true] {
            let l = imageLayer(spray(scale: scale, second: second), origin: P(-2, 0))
            QuackPose.loop(l, "opacity", second ? [0.15, 1, 0.15] : [1, 0.15, 1], period: 0.3)
            fan.addSublayer(l)
        }
        QuackPose.loop(fan, "transform.scale.x", [1, -1, 1], period: 5.2)
        holder.addSublayer(fan)
        holder.addSublayer(imageLayer(foot, origin: P(W / 2 - 13, 0)))
        holder.position = P(g.x - W / 2 * k, g.y - 3)
        if k != 1 { holder.transform = CATransform3DMakeScale(k, k, 1) }
        return [(0, holder)]
    }
}
