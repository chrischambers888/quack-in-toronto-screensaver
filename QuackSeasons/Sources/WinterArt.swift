import AppKit
import QuartzCore

/// The small things of winter: what hangs on the doors, stands on the steps and fills the shop
/// windows from New Year to the end of March. Everything here draws into somebody else's picture.
enum WinterArt {

    static let snow = ShopArt.snow
    static let ice = RGBA(0xE6F3FF), pale = RGBA(0x9CCBFF), aqua = RGBA(0x7CE8E4), violet = RGBA(0xB6A6FF)
    static let wood = RGBA(0xB98A54), ink = RGBA(0x0C0E1A)

    // MARK: The time of winter

    /// The month and the day, or the middle of January if somebody is looking at winter in July.
    static var today: (month: Int, day: Int) {
        let c = Almanack.calendar.dateComponents([.month, .day], from: Env.now.date)
        guard let m = c.month, let d = c.day, m <= 3 else { return (1, 15) }
        return (m, d)
    }
    /// 0 until the first days of March, 1 by the end of it: the snow is tired, and there are snowdrops.
    static var thaw: CGFloat { today.month == 3 ? smooth(4, 31, CGFloat(today.day)) : 0 }
    static var valentine: Bool { today.month == 2 && (8...14).contains(today.day) }
    static var patrick: Bool { today.month == 3 && (14...17).contains(today.day) }

    // MARK: Snowflakes and hearts

    /// A six-armed flake. Large enough to see properly, it grows branches.
    static func flake(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        let w = max(0.3, s * (s > 2.2 ? 0.12 : 0.17))
        ctx.saveGState()
        ctx.setLineCap(.round)
        for i in 0..<6 {
            let a = CGFloat(i) / 6 * 2 * .pi + .pi / 2
            let d = P(cos(a), sin(a))
            strokeLine(ctx, [c, P(c.x + d.x * s, c.y + d.y * s)], color, w)
            guard s > 2.2 else { continue }
            for (at, len) in [(CGFloat(0.46), CGFloat(0.32)), (CGFloat(0.72), CGFloat(0.22))] {
                let q = P(c.x + d.x * s * at, c.y + d.y * s * at)
                for side: CGFloat in [-1, 1] {
                    let b = a + side * .pi / 3.2
                    strokeLine(ctx, [q, P(q.x + cos(b) * s * len, q.y + sin(b) * s * len)], color, w * 0.8)
                }
            }
        }
        ctx.restoreGState()
    }

    static func heart(_ c: CGPoint, _ s: CGFloat) -> [CGPoint] {
        (0..<24).map { i in
            let t = CGFloat(i) / 24 * 2 * .pi
            let x = 16 * pow(sin(t), 3), y = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
            return P(c.x + x / 17 * s, c.y + (y + 2) / 17 * s)
        }
    }

    // MARK: On doors, lamp posts and façades

    /// Twigs bent into a ring, with red berries in it and snow along the top.
    static func twigWreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) {
        let browns = [RGBA(0x5A3A26), RGBA(0x7A5236), RGBA(0x48301F), RGBA(0x8A6444)]
        let rad = radius * 0.86
        ctx.saveGState()
        ctx.setLineCap(.round)
        for i in 0..<30 {
            let a = CGFloat(i) / 30 * 2 * .pi + r.range(-0.1, 0.1), k = rad * r.range(0.84, 1.16), turn = r.range(0.34, 0.6)
            strokeLine(ctx, [P(c.x + cos(a) * k, c.y + sin(a) * k), P(c.x + cos(a + turn) * rad * r.range(0.86, 1.2), c.y + sin(a + turn) * rad * r.range(0.86, 1.2))],
                       browns[i % browns.count], max(0.35, radius * 0.1))
        }
        for i in 0..<11 {
            let a = CGFloat(i) / 11 * 2 * .pi + r.range(-0.2, 0.2), k = rad * r.range(0.82, 1.2)
            let p = P(c.x + cos(a) * k, c.y + sin(a) * k)
            fillCircle(ctx, p, radius * 0.125, RGBA(0xE0343C))
            fillCircle(ctx, P(p.x - radius * 0.03, p.y + radius * 0.04), radius * 0.04, RGBA(0xFFB0A8))
        }
        ctx.restoreGState()
        drawSnow(ctx, along: [P(c.x - rad * 0.8, c.y + rad * 0.72), P(c.x, c.y + rad * 1.14), P(c.x + rad * 0.8, c.y + rad * 0.72)], thick: radius * 0.24, color: snow, seed: r.next())
    }

    /// A pair of old skates hung up by their laces.
    static func hungSkates(_ ctx: CGContext, at c: CGPoint, radius s: CGFloat, white: Bool) {
        let nail = P(c.x, c.y + s * 1.05)
        for (dx, dy, f) in [(-s * 0.44, -s * 0.1, CGFloat(-1)), (s * 0.44, -s * 0.42, CGFloat(1))] {
            strokeLine(ctx, [nail, P(c.x + dx - f * s * 0.12, c.y + dy + s * 0.3)], RGBA(0xF4EEDC), max(0.25, s * 0.07))
            boot(ctx, P(c.x + dx, c.y + dy - s * 0.7), s * 1.08, facing: f, white: white)
        }
        fillCircle(ctx, nail, max(0.35, s * 0.1), RGBA(0xE8C060))
    }

    /// One skate, standing on `b`.
    static func boot(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, facing f: CGFloat, white: Bool) {
        let leather = white ? RGBA(0xF4F6FA) : RGBA(0x16161C), steel = RGBA(0xD8E0EC)
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + f * x * s, b.y + y * s) }
        strokeLine(ctx, [q(-0.5, 0.05), q(0.5, 0.05), q(0.6, 0.12)], steel, max(0.35, s * 0.09))
        strokeLine(ctx, [q(-0.3, 0.1), q(-0.3, 0.26)], steel, max(0.3, s * 0.08))
        strokeLine(ctx, [q(0.28, 0.1), q(0.28, 0.26)], steel, max(0.3, s * 0.08))
        fillPoly(ctx, [q(-0.46, 0.24), q(0.5, 0.24), q(0.52, 0.42), q(0.32, 0.54), q(0.1, 0.6), q(0.12, 1), q(-0.36, 1), q(-0.4, 0.5)], leather)
        fillPoly(ctx, [q(-0.36, 0.88), q(0.12, 0.88), q(0.12, 1), q(-0.36, 1)], white ? RGBA(0xBCC8DC) : RGBA(0xF4F4F4))
        for k in 0..<3 { strokeLine(ctx, [q(0.0, 0.62 + CGFloat(k) * 0.1), q(0.13, 0.6 + CGFloat(k) * 0.1)], white ? RGBA(0x8A9AB4) : RGBA(0xF4F4F4), s * 0.045) }
    }

    static func mitten(_ ctx: CGContext, _ top: CGPoint, _ s: CGFloat, _ c: RGBA, _ trim: RGBA, flip: CGFloat = 1) {
        // hangs from its cuff at `top`; `s` is its length
        let thumb = QuackArt.ellipse(P(top.x + flip * s * 0.3, top.y - s * 0.46), s * 0.13, s * 0.22, rot: flip * 0.5)
        ctx.addPath(thumb)
        ctx.setFillColor(c.scaled(0.86).cg)
        ctx.fillPath()
        fillRound(ctx, R(top.x - s * 0.24, top.y - s, s * 0.48, s * 0.86), s * 0.22, c)
        fillRect(ctx, R(top.x - s * 0.24, top.y - s * 0.58, s * 0.48, s * 0.12), trim)
        fillRound(ctx, R(top.x - s * 0.27, top.y - s * 0.26, s * 0.54, s * 0.26), s * 0.08, trim)
    }

    /// A bracket on a lamp post, and a banner for the city in winter hanging either side of it.
    static func lampBanners(_ ctx: CGContext, at c: CGPoint) {
        for (sx, a, b) in [(CGFloat(-1), RGBA(0x1B5E92), RGBA(0x2E9CB4)), (CGFloat(1), RGBA(0x4A459E), RGBA(0x8274D8))] {
            let x0 = c.x + sx * 2.6, w: CGFloat = 9.2, top = c.y + 12
            strokeLine(ctx, [P(c.x, top + 0.6), P(x0 + sx * (w + 0.8), top + 0.6)], StreetArt.ink, 1.0)
            let rc = R(sx > 0 ? x0 : x0 - w, top - 23, w, 23)
            let tail = [P(rc.minX, rc.minY + 3), P(rc.midX, rc.minY), P(rc.maxX, rc.minY + 3), P(rc.maxX, rc.maxY), P(rc.minX, rc.maxY)]
            clipped(ctx, to: tail) { vGradient(ctx, rc, [(0, a), (1, b)]) }
            flake(ctx, P(rc.midX, rc.midY + 2.6), 3.5, RGBA(0xF4FAFF))
            fillRect(ctx, R(rc.minX + 1.6, rc.minY + 5.2, w - 3.2, 0.8), RGBA(0xF4FAFF, 0.8))
            fillRect(ctx, R(rc.minX + 2.6, rc.minY + 3.7, w - 5.2, 0.6), RGBA(0xF4FAFF, 0.6))
            drawSnow(ctx, along: [P(rc.minX, top + 1), P(rc.maxX, top + 1)], thick: 1.3, color: StreetArt.snowTop, seed: sx > 0 ? 31 : 32)
        }
    }

    /// The badge either side of the arena's doors: crossed sticks on a disc of ice.
    static func sticksBadge(_ ctx: CGContext, at c: CGPoint, radius rad: CGFloat) {
        fillCircle(ctx, c, rad, RGBA(0x143C78))
        fillCircle(ctx, c, rad * 0.9, RGBA(0xEAF5FF))
        fillCircle(ctx, c, rad * 0.82, RGBA(0xB9DBF6))
        ctx.saveGState()
        ctx.addEllipse(in: R(c.x - rad * 0.82, c.y - rad * 0.82, rad * 1.64, rad * 1.64))
        ctx.clip()
        for i in 0..<5 { strokeLine(ctx, [P(c.x - rad, c.y - rad * 0.7 + CGFloat(i) * rad * 0.36), P(c.x + rad, c.y - rad * 0.4 + CGFloat(i) * rad * 0.3)], RGBA(0xFFFFFF, 0.5), 0.35) }
        ctx.restoreGState()
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        for sx: CGFloat in [-1, 1] {
            let top = P(c.x - sx * rad * 0.62, c.y + rad * 0.98), heel = P(c.x + sx * rad * 0.42, c.y - rad * 0.66), toe = P(c.x + sx * rad * 0.9, c.y - rad * 0.72)
            strokeLine(ctx, [top, heel, toe], RGBA(0x2A1A10), 2.5)
            strokeLine(ctx, [top, heel], RGBA(0xE2B878), 1.5)
            strokeLine(ctx, [heel, toe], RGBA(0x1A1A22), 1.9)
            strokeLine(ctx, [top, lerp(top, heel, 0.16)], RGBA(0xF4F4F4), 1.6)
        }
        ctx.restoreGState()
        fillEllipse(ctx, R(c.x - rad * 0.24, c.y - rad * 0.62, rad * 0.48, rad * 0.24), RGBA(0x0A0A10))
        fillEllipse(ctx, R(c.x - rad * 0.24, c.y - rad * 0.56, rad * 0.48, rad * 0.2), RGBA(0x30323E))
        drawSnow(ctx, along: (0...8).map { let a = .pi * (0.2 + 0.6 * (1 - CGFloat($0) / 8)); return P(c.x + cos(a) * rad, c.y + sin(a) * rad) }, thick: rad * 0.17, color: snow, seed: 77, highlight: true)
    }

    /// A great snowflake of lamps, for the front of a grand hotel.
    static func litFlake(_ ctx: CGContext, at c: CGPoint, radius: CGFloat) {
        drawGlow(ctx, at: c, radius: radius * 1.9, color: RGBA(0x9CD0FF), alpha: 0.55)
        flake(ctx, c, radius, RGBA(0x5A7CB8))
        flake(ctx, c, radius, RGBA(0xF2FAFF).with(0.25 + 0.75 * Light.lamp))
    }

    // MARK: By the doors

    /// A planter as Toronto fills them in January: red dogwood, a couple of birch logs, a cedar, or a few lit branches.
    static func planter(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, fx: FX, rng r: inout RNG) {
        let clay = r.pick([RGBA(0x39415A), RGBA(0x5A4A46), RGBA(0x2C4A58)])
        let top = b.y + 4.8
        let kind = r.int(0, 2)
        ctx.saveGState()
        ctx.setLineCap(.round)
        switch kind {
        case 0:                                                                  // dogwood and birch logs
            for i in 0..<11 {
                let a = CGFloat.pi * (0.5 + 0.17 * (CGFloat(i) / 10 - 0.5) * 2) + r.range(-0.04, 0.04), len = (h - 5) * r.range(0.72, 1)
                strokeLine(ctx, [P(b.x + (CGFloat(i) - 5) * 0.28, top), P(b.x + cos(a) * len, top + sin(a) * len)], r.pick([RGBA(0xC8342E), RGBA(0xA82A2C), RGBA(0xE0503E)]), 0.5)
            }
            for (dx, len) in [(CGFloat(-1.2), CGFloat(6.2)), (CGFloat(0.9), CGFloat(4.6))] {
                fillRect(ctx, R(b.x + dx - 0.75, top, 1.5, len), RGBA(0xE8E6E0))
                for k in 0..<3 { fillRect(ctx, R(b.x + dx - 0.75 + CGFloat(k % 2) * 0.6, top + 1 + CGFloat(k) * 1.5, 0.8, 0.3), RGBA(0x2A2428)) }
                drawSnow(ctx, along: [P(b.x + dx - 0.9, top + len), P(b.x + dx + 0.9, top + len)], thick: 0.9, color: snow, seed: r.next())
            }
            for i in 0..<5 { fillEllipse(ctx, R(b.x - 3.4 + CGFloat(i) * 1.2, top - 0.5, 2, 1.9), i % 2 == 0 ? RGBA(0x1F4A38) : RGBA(0x2C5E46)) }
            for _ in 0..<4 { fx.bulb(P(b.x + r.range(-3, 3), top + r.range(0.2, 1.6)), r.pick(FX.warmWhite), rad: 0.55) }
        case 1:                                                                  // a slim cedar, rimed on one side
            let w = h * 0.2
            let shape = QuackArt.smooth([P(b.x - w, top + 1.4), P(b.x - w * 0.82, top + (h - 5) * 0.5), P(b.x, b.y + h), P(b.x + w * 0.82, top + (h - 5) * 0.5), P(b.x + w, top + 1.4), P(b.x, top)])
            ctx.addPath(shape)
            ctx.setFillColor(RGBA(0x1C4438).cg)
            ctx.fillPath()
            ctx.saveGState()
            ctx.addPath(shape)
            ctx.clip()
            for _ in 0..<34 {
                let t = r.unit(), q = P(b.x + r.range(-1, 1) * w, top + t * (h - 5))
                fillEllipse(ctx, R(q.x - 0.9, q.y, 1.8, 0.8), q.x < b.x + 0.6 ? RGBA(0xDCE8FB, 0.85) : RGBA(0x2E6450))
            }
            ctx.restoreGState()
            for i in 0..<7 {
                let t = CGFloat(i) / 7
                fx.bulb(P(b.x + sin(t * 11) * w * (1 - t * 0.8) * 0.9, top + 1 + t * (h - 7)), i % 3 == 0 ? pale : ice, rad: 0.55)
            }
        default:                                                                 // bare branches wound with lights
            for i in 0..<7 {
                let a = CGFloat.pi * (0.5 + 0.2 * (CGFloat(i) / 6 - 0.5) * 2) + r.range(-0.05, 0.05), len = (h - 5) * r.range(0.74, 1)
                let tip = P(b.x + cos(a) * len, top + sin(a) * len), fork = lerp(P(b.x, top), tip, 0.55)
                strokeLine(ctx, [P(b.x, top), tip], RGBA(0xD4D6E2), 0.5)
                strokeLine(ctx, [fork, P(fork.x + cos(a + 0.5) * len * 0.3, fork.y + sin(a + 0.5) * len * 0.3)], RGBA(0xD4D6E2), 0.35)
                fx.bulb(lerp(P(b.x, top), tip, r.range(0.5, 0.7)), ice, rad: 0.5)
                fx.bulb(tip, i % 2 == 0 ? pale : ice, rad: 0.5)
            }
        }
        ctx.restoreGState()
        fillPoly(ctx, [P(b.x - 3.1, top), P(b.x + 3.1, top), P(b.x + 2.3, b.y), P(b.x - 2.3, b.y)], clay)
        fillPoly(ctx, [P(b.x + 1.1, top), P(b.x + 3.1, top), P(b.x + 2.3, b.y), P(b.x + 0.9, b.y)], RGBA(0x000008, 0.24))
        fillRect(ctx, R(b.x - 3.5, top - 0.9, 7, 1.2), clay.scaled(1.35))
        drawSnow(ctx, along: [P(b.x - 3.6, top + 0.3), P(b.x + 3.6, top + 0.3)], thick: 1.3, color: snow, seed: r.next())
    }

    // MARK: Centrepieces for windows, a bandstand and a roof

    /// Bare branches in a tall jar, wound with cold little lights and hung with paper snowflakes.
    static func branches(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, fx: FX, rng r: inout RNG) {
        let bark = RGBA(0x5A4A50)
        let neck = P(b.x, b.y + h * 0.24)
        ctx.saveGState()
        ctx.setLineCap(.round)
        var tips: [CGPoint] = []
        func grow(_ p: CGPoint, _ a: CGFloat, _ len: CGFloat, _ w: CGFloat, _ depth: Int) {
            let q = P(p.x + cos(a) * len, min(b.y + h, p.y + sin(a) * len))
            strokeLine(ctx, [p, q], bark, max(0.28, w))
            if w > 0.3 { strokeLine(ctx, [P(p.x - w * 0.3, p.y + w * 0.3), P(q.x - w * 0.3, q.y + w * 0.3)], RGBA(0xF4F8FF, 0.75), max(0.2, w * 0.4)) }
            tips.append(q)
            guard depth > 0 else { return }
            grow(q, a + r.range(0.2, 0.55), len * r.range(0.6, 0.8), w * 0.7, depth - 1)
            grow(q, a - r.range(0.2, 0.55), len * r.range(0.6, 0.8), w * 0.7, depth - 1)
        }
        for k in -1...1 { grow(neck, .pi / 2 + CGFloat(k) * 0.34 + r.range(-0.08, 0.08), h * 0.3, h * 0.034, 2) }
        ctx.restoreGState()
        for (i, t) in tips.enumerated() {
            if i % 5 == 2 {
                let c = P(t.x, t.y - h * 0.1)
                strokeLine(ctx, [t, c], RGBA(0xFFFFFF, 0.6), 0.2)
                if valentine { fillPoly(ctx, heart(c, h * 0.055), RGBA(0xE8405A)) } else { flake(ctx, c, h * 0.06, RGBA(0xFFFFFF)) }
            } else {
                fx.bulb(t, i % 3 == 0 ? pale : ice, rad: max(0.45, h * 0.026))
            }
        }
        let jar = QuackArt.smooth([P(b.x - h * 0.07, b.y), P(b.x - h * 0.11, b.y + h * 0.1), P(b.x - h * 0.05, b.y + h * 0.21), P(b.x - h * 0.065, b.y + h * 0.25),
                                   P(b.x + h * 0.065, b.y + h * 0.25), P(b.x + h * 0.05, b.y + h * 0.21), P(b.x + h * 0.11, b.y + h * 0.1), P(b.x + h * 0.07, b.y)])
        ctx.addPath(jar)
        ctx.setFillColor(RGBA(0x2E62A8).cg)
        ctx.fillPath()
        fillEllipse(ctx, R(b.x - h * 0.085, b.y + h * 0.05, h * 0.05, h * 0.1), RGBA(0xFFFFFF, 0.45))
    }

    /// A snow globe with the tower in it.
    static func globe(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        let rad = h * 0.38, c = P(b.x, b.y + h * 0.58)
        fillPoly(ctx, [P(b.x - h * 0.3, b.y), P(b.x + h * 0.3, b.y), P(b.x + h * 0.24, b.y + h * 0.26), P(b.x - h * 0.24, b.y + h * 0.26)], RGBA(0x6A3A22))
        fillRect(ctx, R(b.x - h * 0.3, b.y, h * 0.6, h * 0.05), RGBA(0x9A6238))
        ctx.saveGState()
        ctx.addEllipse(in: R(c.x - rad, c.y - rad, rad * 2, rad * 2))
        ctx.clip()
        vGradient(ctx, R(c.x - rad, c.y - rad, rad * 2, rad * 2), [(0, RGBA(0x6FA8DC)), (1, RGBA(0x234A8C))])
        for (dx, hh) in [(CGFloat(-0.56), CGFloat(0.5)), (CGFloat(-0.3), CGFloat(0.72)), (CGFloat(0.32), CGFloat(0.66)), (CGFloat(0.58), CGFloat(0.42))] {
            fillRect(ctx, R(c.x + dx * rad - rad * 0.12, c.y - rad * 0.6, rad * 0.24, hh * rad), RGBA(0x1B3468))
        }
        fillPoly(ctx, [P(c.x - rad * 0.09, c.y - rad * 0.6), P(c.x + rad * 0.09, c.y - rad * 0.6), P(c.x + rad * 0.03, c.y + rad * 0.9), P(c.x - rad * 0.03, c.y + rad * 0.9)], RGBA(0xE8EEF8))
        fillEllipse(ctx, R(c.x - rad * 0.2, c.y + rad * 0.22, rad * 0.4, rad * 0.17), RGBA(0xE8EEF8))
        fillEllipse(ctx, R(c.x - rad * 1.1, c.y - rad * 1.1, rad * 2.2, rad * 0.72), .white)
        for _ in 0..<12 {
            let a = r.range(0, 2 * .pi), k = rad * r.range(0.1, 0.9)
            fillCircle(ctx, P(c.x + cos(a) * k, c.y + sin(a) * k), max(0.22, rad * 0.055), .white)
        }
        ctx.restoreGState()
        ctx.setStrokeColor(RGBA(0xFFFFFF, 0.7).cg)
        ctx.setLineWidth(max(0.3, h * 0.02))
        ctx.strokeEllipse(in: R(c.x - rad, c.y - rad, rad * 2, rad * 2))
        fillEllipse(ctx, R(c.x - rad * 0.66, c.y + rad * 0.24, rad * 0.3, rad * 0.44), RGBA(0xFFFFFF, 0.5))
    }

    /// Red trumpets on tall stems: what people give each other in January to have something in flower.
    static func amaryllis(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) {
        fillPoly(ctx, [P(b.x - s * 0.55, b.y + s * 0.8), P(b.x + s * 0.55, b.y + s * 0.8), P(b.x + s * 0.4, b.y), P(b.x - s * 0.4, b.y)], r.pick([RGBA(0x2E62A8), RGBA(0xE8ECF4), RGBA(0x6A7488)]))
        ctx.saveGState()
        ctx.setLineCap(.round)
        for sx: CGFloat in [-1, 1] {
            strokeLine(ctx, [P(b.x, b.y + s * 0.8), P(b.x + sx * s * 0.42, b.y + s * 1.5), P(b.x + sx * s * 0.78, b.y + s * 1.62)], RGBA(0x2E7A46), s * 0.15)
        }
        strokeLine(ctx, [P(b.x, b.y + s * 0.7), P(b.x, b.y + s * 2.1)], RGBA(0x4C9A54), s * 0.14)
        ctx.restoreGState()
        fillCircle(ctx, P(b.x, b.y + s * 0.84), s * 0.24, RGBA(0x9A6A3A))
        let c = r.pick([RGBA(0xE0263A), RGBA(0xF2606E), RGBA(0xFFF2F0)])
        for (dx, a) in [(CGFloat(-0.34), CGFloat(2.6)), (CGFloat(0.34), CGFloat(0.54))] {
            let at = P(b.x + dx * s, b.y + s * 2.22)
            for k in 0..<5 {
                let b2 = a + (CGFloat(k) - 2) * 0.62
                ctx.saveGState()
                ctx.translateBy(x: at.x, y: at.y)
                ctx.rotate(by: b2)
                fillEllipse(ctx, R(-s * 0.05, -s * 0.15, s * 0.62, s * 0.3), k % 2 == 0 ? c : c.scaled(0.84))
                ctx.restoreGState()
            }
            fillCircle(ctx, at, s * 0.11, RGBA(0xFFE08A))
        }
    }

    // MARK: At upstairs windows

    static func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) -> Bool {
        let u = rc.height, dark = RGBA(0x1A0F0A, 0.78)
        switch r.int(0, 4) {
        case 0:                                                                  // the cat, watching the snow
            let x = rc.minX + rc.width * r.range(0.32, 0.68), f: CGFloat = r.chance(0.5) ? 1 : -1
            fillEllipse(ctx, R(x - u * 0.13, rc.minY, u * 0.26, u * 0.3), dark)
            fillCircle(ctx, P(x + f * u * 0.03, rc.minY + u * 0.35), u * 0.1, dark)
            fillPoly(ctx, [P(x + f * u * 0.03 - u * 0.1, rc.minY + u * 0.37), P(x + f * u * 0.03 - u * 0.08, rc.minY + u * 0.52), P(x + f * u * 0.03 - u * 0.01, rc.minY + u * 0.43)], dark)
            fillPoly(ctx, [P(x + f * u * 0.03 + u * 0.1, rc.minY + u * 0.37), P(x + f * u * 0.03 + u * 0.08, rc.minY + u * 0.52), P(x + f * u * 0.03 + u * 0.01, rc.minY + u * 0.43)], dark)
            strokeLine(ctx, [P(x - f * u * 0.1, rc.minY + u * 0.03), P(x - f * u * 0.26, rc.minY + u * 0.06), P(x - f * u * 0.3, rc.minY + u * 0.2)], dark, max(0.5, u * 0.045))
            return true
        case 1:                                                                  // somebody with a mug, steaming
            let x = rc.minX + rc.width * 0.42
            fillRound(ctx, R(x - u * 0.16, rc.minY, u * 0.32, u * 0.36), u * 0.1, RGBA(0x5A2A30, 0.85))
            fillCircle(ctx, P(x, rc.minY + u * 0.46), u * 0.11, RGBA(0x3A2016, 0.85))
            fillRect(ctx, R(x + u * 0.17, rc.minY + u * 0.2, u * 0.1, u * 0.1), RGBA(0xF4F4F4))
            strokeLine(ctx, [P(x + u * 0.22, rc.minY + u * 0.33), P(x + u * 0.26, rc.minY + u * 0.42), P(x + u * 0.2, rc.minY + u * 0.52)], RGBA(0xFFFFFF, 0.7), 0.35)
            return true
        case 2:                                                                  // paper snowflakes stuck to the glass
            for (fx, fy, s) in [(CGFloat(0.28), CGFloat(0.66), CGFloat(0.13)), (0.7, 0.44, 0.1), (0.36, 0.24, 0.08)] {
                let c = P(rc.minX + rc.width * fx, rc.minY + u * fy)
                if valentine { fillPoly(ctx, heart(c, u * s * 0.9), RGBA(0xD8304A)) } else { flake(ctx, c, max(1.2, u * s), RGBA(0xFFFFFF, 0.95)) }
            }
            return true
        default: return false                                                    // or just a lamp on a table
        }
    }

    /// Icicles along a sill, and now and then a candle on it.
    static func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) {
        var x = p.x - width / 2 - 1.8
        while x < p.x + width / 2 + 1.6 {
            let len = r.range(0.8, 4.2), w = r.range(0.5, 0.9)
            fillPoly(ctx, [P(x, p.y - 2.5), P(x + w, p.y - 2.5), P(x + w * 0.5, p.y - 2.5 - len)], RGBA(0xD4E8FF, 0.9))
            x += w + r.range(0.2, 1.1)
        }
        guard r.chance(0.4) else { return }
        fillRect(ctx, R(p.x - 0.45, p.y, 0.9, 3.6), RGBA(0xFFF6E0))
        drawGlow(ctx, at: P(p.x, p.y + 4.6), radius: 5.5, color: RGBA(0xFFE08A), alpha: 0.95)
        fillCircle(ctx, P(p.x, p.y + 4.5), 0.7, RGBA(0xFFF8D8))
    }

    // MARK: In the shop windows

    static func steam(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ alpha: CGFloat = 0.7) {
        ctx.addPath(QuackArt.smooth([b, P(b.x + h * 0.18, b.y + h * 0.35), P(b.x - h * 0.12, b.y + h * 0.68), P(b.x + h * 0.1, b.y + h)], closed: false))
        ctx.setStrokeColor(RGBA(0xFFFFFF, alpha).cg)
        ctx.setLineWidth(max(0.35, h * 0.09))
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.setLineCap(.butt)
    }

    static func mug(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, _ c: RGBA) {
        ctx.setStrokeColor(c.scaled(0.8).cg)
        ctx.setLineWidth(s * 0.16)
        ctx.strokeEllipse(in: R(b.x + s * 0.3, b.y + s * 0.26, s * 0.42, s * 0.48))
        fillRound(ctx, R(b.x - s * 0.44, b.y, s * 0.88, s), s * 0.12, c)
        fillEllipse(ctx, R(b.x - s * 0.4, b.y + s * 0.84, s * 0.8, s * 0.26), RGBA(0x4A2414))
        fillRound(ctx, R(b.x - s * 0.24, b.y + s * 0.92, s * 0.24, s * 0.2), s * 0.05, .white)
        fillRound(ctx, R(b.x + s * 0.04, b.y + s * 0.94, s * 0.22, s * 0.18), s * 0.05, .white)
        steam(ctx, P(b.x, b.y + s * 1.2), s * 1.2)
    }

    /// A wooden toboggan stood on end, its curl at the top.
    static func toboggan(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, lean: CGFloat = 0.1) {
        ctx.saveGState()
        ctx.translateBy(x: b.x, y: b.y)
        ctx.rotate(by: -lean)
        let w = h * 0.24
        for k in 0..<3 { fillRect(ctx, R(-w / 2 + CGFloat(k) * w / 3, 0, w / 3 - 0.18, h * 0.86), k % 2 == 0 ? wood : wood.scaled(0.86)) }
        fillRound(ctx, R(-w / 2, h * 0.82, w, h * 0.16), h * 0.06, wood.scaled(1.16))
        fillRect(ctx, R(-w / 2, h * 0.84, w, h * 0.03), wood.scaled(0.6))
        for y: CGFloat in [0.16, 0.42, 0.68] { fillRect(ctx, R(-w / 2 - 0.3, h * y, w + 0.6, max(0.4, h * 0.035)), RGBA(0xB02A30)) }
        ctx.addPath(QuackArt.smooth([P(-w * 0.3, h * 0.84), P(-w * 0.72, h * 0.56), P(-w * 0.34, h * 0.3)], closed: false))
        ctx.setStrokeColor(RGBA(0xF4EEDC).cg)
        ctx.setLineWidth(max(0.3, h * 0.022))
        ctx.strokePath()
        ctx.restoreGState()
    }

    static func snowshoe(_ ctx: CGContext, _ c: CGPoint, _ h: CGFloat, rot: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: rot)
        let frame = QuackArt.smooth([P(0, -h * 0.5), P(-h * 0.07, -h * 0.26), P(-h * 0.17, h * 0.12), P(-h * 0.13, h * 0.38), P(0, h * 0.48), P(h * 0.13, h * 0.38), P(h * 0.17, h * 0.12), P(h * 0.07, -h * 0.26)])
        ctx.saveGState()
        ctx.addPath(frame)
        ctx.clip()
        fillRect(ctx, R(-h, -h, h * 2, h * 2), RGBA(0xF0E0B8, 0.55))
        for k in -5...5 {
            strokeLine(ctx, [P(-h * 0.3, CGFloat(k) * h * 0.11), P(h * 0.3, CGFloat(k) * h * 0.11 + h * 0.3)], RGBA(0x8A6238), 0.28)
            strokeLine(ctx, [P(h * 0.3, CGFloat(k) * h * 0.11), P(-h * 0.3, CGFloat(k) * h * 0.11 + h * 0.3)], RGBA(0x8A6238), 0.28)
        }
        ctx.restoreGState()
        ctx.addPath(frame)
        ctx.setStrokeColor(RGBA(0x7A4A24).cg)
        ctx.setLineWidth(max(0.5, h * 0.055))
        ctx.strokePath()
        ctx.restoreGState()
    }

    static func shovel(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA, lean: CGFloat = 0) {
        ctx.saveGState()
        ctx.translateBy(x: b.x, y: b.y)
        ctx.rotate(by: -lean)
        fillRect(ctx, R(-h * 0.02, h * 0.2, h * 0.04, h * 0.74), wood)
        fillRound(ctx, R(-h * 0.08, h * 0.92, h * 0.16, h * 0.07), h * 0.02, RGBA(0x20242E))
        fillPoly(ctx, [P(-h * 0.15, 0), P(h * 0.15, 0), P(h * 0.14, h * 0.26), P(h * 0.04, h * 0.32), P(-h * 0.04, h * 0.32), P(-h * 0.14, h * 0.26)], c)
        fillRect(ctx, R(-h * 0.05, h * 0.05, h * 0.02, h * 0.2), c.scaled(0.7))
        fillRect(ctx, R(h * 0.03, h * 0.05, h * 0.02, h * 0.2), c.scaled(0.7))
        ctx.restoreGState()
    }

    static func lantern(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        drawGlow(ctx, at: P(b.x, b.y + h * 0.42), radius: h * 1.3, color: RGBA(0xFFD890), alpha: 0.6)
        fillRect(ctx, R(b.x - h * 0.26, b.y, h * 0.52, h * 0.12), RGBA(0x20242E))
        fillRect(ctx, R(b.x - h * 0.2, b.y + h * 0.12, h * 0.4, h * 0.5), RGBA(0xFFF2CC))
        fillRect(ctx, R(b.x - h * 0.05, b.y + h * 0.12, h * 0.1, h * 0.26), RGBA(0xFF9A3A))
        for dx: CGFloat in [-0.22, 0.17] { fillRect(ctx, R(b.x + dx * h, b.y + h * 0.1, h * 0.05, h * 0.54), RGBA(0x20242E)) }
        fillPoly(ctx, [P(b.x - h * 0.28, b.y + h * 0.62), P(b.x + h * 0.28, b.y + h * 0.62), P(b.x + h * 0.08, b.y + h * 0.8), P(b.x - h * 0.08, b.y + h * 0.8)], RGBA(0x20242E))
        ctx.setStrokeColor(RGBA(0x20242E).cg)
        ctx.setLineWidth(max(0.3, h * 0.05))
        ctx.strokeEllipse(in: R(b.x - h * 0.1, b.y + h * 0.78, h * 0.2, h * 0.2))
    }

    /// A knitted hat on a stand.
    static func toque(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, _ c: RGBA, _ trim: RGBA) {
        fillRect(ctx, R(b.x - s * 0.06, b.y, s * 0.12, s * 0.4), RGBA(0x4A2E1C))
        ctx.saveGState()
        ctx.clip(to: R(b.x - s, b.y + s * 0.34, s * 2, s * 1.2))
        fillEllipse(ctx, R(b.x - s * 0.5, b.y - s * 0.24, s, s * 1.3), c)
        ctx.restoreGState()
        fillRound(ctx, R(b.x - s * 0.56, b.y + s * 0.3, s * 1.12, s * 0.28), s * 0.1, trim)
        fillCircle(ctx, P(b.x, b.y + s * 1.12), s * 0.19, trim)
    }

    static func penguin(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        fillEllipse(ctx, R(b.x - h * 0.3, b.y + h * 0.04, h * 0.6, h * 0.86), RGBA(0x1C2438))
        fillEllipse(ctx, R(b.x - h * 0.2, b.y + h * 0.06, h * 0.4, h * 0.62), RGBA(0xF4F6FA))
        fillEllipse(ctx, R(b.x - h * 0.16, b.y + h * 0.56, h * 0.32, h * 0.26), RGBA(0xF4F6FA))
        fillPoly(ctx, [P(b.x - h * 0.07, b.y + h * 0.66), P(b.x + h * 0.07, b.y + h * 0.66), P(b.x, b.y + h * 0.55)], RGBA(0xF09A30))
        for dx: CGFloat in [-0.09, 0.09] { fillCircle(ctx, P(b.x + dx * h, b.y + h * 0.74), max(0.25, h * 0.035), ink) }
        for dx: CGFloat in [-0.13, 0.13] { fillEllipse(ctx, R(b.x + dx * h - h * 0.11, b.y, h * 0.22, h * 0.09), RGBA(0xF09A30)) }
        fillRect(ctx, R(b.x - h * 0.24, b.y + h * 0.5, h * 0.48, h * 0.09), RGBA(0xD8242F))
    }

    private static func pie(_ ctx: CGContext, _ b: CGPoint) {
        fillPoly(ctx, [P(b.x - 3.4, b.y + 1.8), P(b.x + 3.4, b.y + 1.8), P(b.x + 2.6, b.y), P(b.x - 2.6, b.y)], RGBA(0xB0B8C8))
        fillEllipse(ctx, R(b.x - 3.5, b.y + 0.9, 7, 2.6), RGBA(0xD89A4E))
        fillEllipse(ctx, R(b.x - 2.6, b.y + 1.5, 5.2, 1.7), RGBA(0xF0C070))
        for dx: CGFloat in [-1, 0, 1] { strokeLine(ctx, [P(b.x + dx - 0.3, b.y + 2), P(b.x + dx + 0.3, b.y + 2.8)], RGBA(0x9A5A24), 0.3) }
    }

    private static func doughnuts(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        for (dx, dy) in [(CGFloat(-2.1), CGFloat(0)), (2.1, 0), (0, 1.9)] {
            let c = P(b.x + dx, b.y + dy + 1.1)
            fillEllipse(ctx, R(c.x - 2, c.y - 1.1, 4, 2.2), RGBA(0xC88A44))
            fillEllipse(ctx, R(c.x - 1.9, c.y - 0.5, 3.8, 1.7), r.pick([RGBA(0xF29AB4), RGBA(0x5A2E1C), RGBA(0xFFF6EA), RGBA(0x9CCBFF)]))
            fillEllipse(ctx, R(c.x - 0.6, c.y - 0.1, 1.2, 0.7), RGBA(0x8A5A2A))
        }
    }

    /// Fills a shop window for the winter. False if the usual display will do.
    static func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        let x0 = rc.minX, y0 = rc.minY, w = rc.width, h = rc.height, floorY = y0 + 0.6
        let knits = [RGBA(0xC8303A), RGBA(0x2E62A8), RGBA(0x2A8A8A), RGBA(0x6A56B0), RGBA(0xE0A840), RGBA(0xF2F2F2), RGBA(0x1F6A45)]
        func back() { fillRect(ctx, R(x0, y0 + h * 0.6, w, h * 0.4), RGBA(0xB05A20, 0.16)) }
        func hang(_ n: Int, _ f: (CGPoint) -> Void) {
            for i in 0..<n {
                let p = P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n) + r.range(-0.9, 0.9), rc.maxY - r.range(3, h * 0.42))
                strokeLine(ctx, [P(p.x, rc.maxY), p], RGBA(0x5A3A14, 0.55), 0.25)
                f(p)
            }
        }
        switch kind {
        case .tree:                                                              // the hardware store: everything for the snow
            back()
            var x = x0 + 5, i = r.int(0, 5)
            while x < rc.maxX - 3.5 {
                switch i % 6 {
                case 0: toboggan(ctx, P(x, floorY), h * r.range(0.78, 0.9), lean: r.range(-0.1, 0.1))
                case 1:
                    snowshoe(ctx, P(x - 1.6, y0 + h * 0.52), h * 0.62, rot: 0.2)
                    snowshoe(ctx, P(x + 2, y0 + h * 0.5), h * 0.62, rot: -0.2)
                    x += 2
                case 2:
                    shovel(ctx, P(x - 1.6, floorY), h * 0.8, r.pick([RGBA(0xC8303A), RGBA(0x2E62A8)]), lean: 0.06)
                    shovel(ctx, P(x + 2.4, floorY), h * 0.74, RGBA(0x3A4256), lean: -0.05)
                case 3: lantern(ctx, P(x, floorY), h * 0.4)
                case 4:
                    boot(ctx, P(x, floorY), h * 0.34, facing: 1, white: r.chance(0.5))
                    boot(ctx, P(x + 3.4, floorY), h * 0.34, facing: 1, white: false)
                    x += 2
                default: Env.dressing.windowPiece(ctx, P(x, floorY), height: h * r.range(0.66, 0.84), fx: fx, rng: &r)
                }
                x += r.range(8.5, 11)
                i += 1
            }
            hang(max(2, Int(w / 13))) { flake(ctx, $0, r.range(1.5, 2.3), RGBA(0xFFFFFF, 0.92)) }

        case .hockey:                                                            // skates by the rack, sharpened while you wait
            guard r.chance(0.7) else { return false }
            back()
            for rail in [y0 + h * 0.95, y0 + h * 0.62] {
                fillRect(ctx, R(x0, rail, w, 0.6), RGBA(0x6A3A1A, 0.85))
                var x = x0 + r.range(3, 5)
                while x < rc.maxX - 4 {
                    let white = r.chance(0.35)
                    strokeLine(ctx, [P(x - 1, rail - 1.6), P(x + 0.6, rail + 0.5), P(x + 2.4, rail - 2.4)], RGBA(0xF4EEDC), 0.35)
                    boot(ctx, P(x - 0.4, rail - h * 0.25), h * 0.21, facing: 1, white: white)
                    boot(ctx, P(x + 2.8, rail - h * 0.28), h * 0.21, facing: 1, white: white)
                    x += r.range(7.6, 9.4)
                }
            }
            var x = x0 + 6, i = r.int(0, 2)
            while x < rc.maxX - 5 {
                switch i % 3 {
                case 0:                                                          // the wheel, throwing sparks
                    fillPoly(ctx, [P(x - 3, floorY), P(x + 3, floorY), P(x + 1.6, floorY + h * 0.2), P(x - 1.6, floorY + h * 0.2)], RGBA(0x4A566E))
                    fillCircle(ctx, P(x, floorY + h * 0.25), 3, RGBA(0x8A93A4))
                    fillCircle(ctx, P(x, floorY + h * 0.25), 2.1, RGBA(0xC4CCD8))
                    fillCircle(ctx, P(x, floorY + h * 0.25), 0.7, RGBA(0x3A4256))
                    for k in 0..<6 {
                        let a = 0.15 + CGFloat(k) * 0.16, d = r.range(3.6, 6.4)
                        strokeLine(ctx, [P(x + 2.6, floorY + h * 0.27), P(x + 2.6 + cos(a) * d, floorY + h * 0.27 + sin(a) * d)], RGBA(0xFF8A1E, 0.9), 0.35)
                    }
                case 1:                                                          // sticks, and a stack of pucks
                    for (dx, lean) in [(CGFloat(-1.6), CGFloat(2.6)), (1.4, -2.2)] {
                        strokeLine(ctx, [P(x + dx, floorY + 0.8), P(x + dx + lean, floorY + h * 0.36)], RGBA(0xB87A3A), 0.8)
                        strokeLine(ctx, [P(x + dx, floorY + 0.8), P(x + dx - lean * 1.1, floorY + 0.6)], RGBA(0x14141A), 1.2)
                    }
                    for k in 0..<3 { fillEllipse(ctx, R(x + 5, floorY + CGFloat(k) * 0.9, 3.2, 1.1), RGBA(0x0C0C12)) }
                default: boot(ctx, P(x, floorY), h * 0.3, facing: 1, white: true)
                }
                x += r.range(11, 14)
                i += 1
            }

        case .toys:
            back()
            var x = x0 + 4.5, i = r.int(0, 4)
            while x < rc.maxX - 3.5 {
                switch i % 5 {
                case 0: ShopArt.teddy(ctx, P(x, floorY), h * 0.2)
                case 1: penguin(ctx, P(x, floorY), h * r.range(0.46, 0.6))
                case 2:
                    ShopArt.toyTrain(ctx, P(x - 2, floorY), rng: &r)
                    x += 9
                case 3: globe(ctx, P(x, floorY), height: h * 0.52, rng: &r)
                default: toboggan(ctx, P(x, floorY), h * 0.66, lean: 0.14)
                }
                x += r.range(8.5, 11)
                i += 1
            }
            hang(max(2, Int(w / 12))) { c in
                if r.chance(0.3) { mitten(ctx, c, 3.4, r.pick(knits), RGBA(0xF4EEDC)) } else { flake(ctx, c, r.range(1.5, 2.2), RGBA(0xFFFFFF, 0.92)) }
            }

        case .bakery:
            back()
            for (i, sy) in [floorY, y0 + h * 0.36, y0 + h * 0.67].enumerated() {
                if i > 0 { fillRect(ctx, R(x0, sy - 0.8, w, 0.8), RGBA(0x6A3A1A, 0.8)) }
                var x = x0 + r.range(3, 5)
                while x < rc.maxX - 3 {
                    switch r.int(0, 5) {
                    case 0: ShopArt.cake(ctx, P(x, sy), rng: &r)
                    case 1:                                                      // a crusty loaf, slashed on top
                        fillEllipse(ctx, R(x - 3.2, sy, 6.4, 3.3), RGBA(0xB0702C))
                        for dx: CGFloat in [-1.4, 0, 1.4] { strokeLine(ctx, [P(x + dx - 0.5, sy + 1.9), P(x + dx + 0.5, sy + 2.9)], RGBA(0xF0C88A), 0.45) }
                    case 2: pie(ctx, P(x, sy))
                    case 3: doughnuts(ctx, P(x, sy), rng: &r)
                    case 4: mug(ctx, P(x, sy), 2.9, r.pick(knits))
                    default:                                                     // butter tarts
                        for dx: CGFloat in [-2.2, 0.2, 2.6] {
                            fillPoly(ctx, [P(x + dx - 1.2, sy + 1.2), P(x + dx + 1.2, sy + 1.2), P(x + dx + 0.8, sy), P(x + dx - 0.8, sy)], RGBA(0xE0AC60))
                            fillEllipse(ctx, R(x + dx - 1, sy + 0.8, 2, 0.8), RGBA(0x9A5218))
                        }
                    }
                    x += r.range(8, 10.5)
                }
            }

        case .gifts:                                                             // chocolates and records; no baubles until November
            back()
            hang(max(3, Int(w / 7))) { c in
                if valentine { fillPoly(ctx, heart(c, r.range(1.6, 2.6)), r.pick([RGBA(0xE0304A), RGBA(0xF27A90), RGBA(0xFFFFFF)])) } else { flake(ctx, c, r.range(1.6, 3.2), RGBA(0xFFFFFF, 0.95)) }
            }
            var x = x0 + 4.5, i = r.int(0, 3)
            while x < rc.maxX - 3.5 {
                switch i % 4 {
                case 0: globe(ctx, P(x, floorY), height: h * r.range(0.44, 0.56), rng: &r)
                case 1:                                                          // a box of chocolates, standing open
                    let box = r.pick([RGBA(0xA02436), RGBA(0x5A2E1C), RGBA(0x2E4A8C)])
                    fillRect(ctx, R(x - 4, floorY, 8, 2), box)
                    fillRect(ctx, R(x - 4, floorY + 2, 8, 5), box.scaled(1.25))
                    fillPoly(ctx, heart(P(x, floorY + 4.6), 1.5), RGBA(0xF8E0B0))
                    for k in 0..<5 { fillCircle(ctx, P(x - 3 + CGFloat(k) * 1.5, floorY + 2.2), 0.65, k % 2 == 0 ? RGBA(0x4A2212) : RGBA(0xF0D8B0)) }
                case 2: lantern(ctx, P(x, floorY), h * 0.38)
                default:                                                         // records, face out
                    fillRect(ctx, R(x - 3.4, floorY, 6.8, 6.8), r.pick([RGBA(0x2E62A8), RGBA(0x2A8A8A), RGBA(0xE0A840)]))
                    fillCircle(ctx, P(x, floorY + 3.4), 2.6, RGBA(0x0C0C12))
                    fillCircle(ctx, P(x, floorY + 3.4), 0.9, RGBA(0xE0505A))
                }
                x += r.range(9, 11)
                i += 1
            }

        case .fashion:
            guard r.chance(0.62) else { return false }
            back()
            // mittens pegged out along a line, never quite the right number of them
            var line: [CGPoint] = []
            for k in 0...12 {
                let t = CGFloat(k) / 12
                line.append(P(x0 + w * t, rc.maxY - 2.4 - 3.4 * 4 * t * (1 - t)))
            }
            strokeLine(ctx, line, RGBA(0x5A3A14, 0.8), 0.35)
            let n = max(3, Int(w / 5))
            for k in 0..<n {
                let t = (CGFloat(k) + 0.5) / CGFloat(n), c = knits[(k / 2 + Int(x0)) % knits.count]
                if k == n - 1 && n % 2 == 0 { continue }
                mitten(ctx, P(x0 + w * t, rc.maxY - 2.4 - 3.4 * 4 * t * (1 - t)), h * 0.27, c, c.key == 0xF2F2F2 ? RGBA(0xC8303A) : RGBA(0xF4EEDC), flip: k % 2 == 0 ? 1 : -1)
            }
            var x = x0 + 4.5, i = r.int(0, 2)
            while x < rc.maxX - 3.5 {
                let c = r.pick(knits)
                if i % 3 == 1 {                                                  // jumpers, folded and piled
                    for k in 0..<4 { fillRound(ctx, R(x - 3.6, floorY + CGFloat(k) * 1.9, 7.2, 1.8), 0.7, r.pick(knits)) }
                } else {
                    toque(ctx, P(x, floorY), h * 0.3, c, c.key == 0xF2F2F2 ? RGBA(0x2E62A8) : RGBA(0xF4EEDC))
                }
                x += r.range(8, 9.5)
                i += 1
            }

        default: return false
        }
        // frost in the corners of the glass
        for cx in [x0, rc.maxX] { drawGlow(ctx, at: P(cx, y0), radius: 8, color: .white, alpha: 0.5, additive: false) }
        return true
    }
}
