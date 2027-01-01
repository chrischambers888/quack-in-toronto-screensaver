import AppKit
import QuartzCore

/// What spring hangs on the doors, stands by them, grows on the sills and puts in the shop windows.
/// All of it is drawn into somebody else's picture, which is re-lit afterwards.
enum SpringDecor {

    static func lit(_ c: UInt32, _ k: CGFloat = 1) -> RGBA { SpringFlora.lit(c, k) }

    /// Colours of whatever is being used for bows, bunting and ribbon.
    static var ribbons: [UInt32] { SpringTime.nearlyCanadaDay ? [0xD8202C, 0xF8F6F0] : [0xF48AB0, 0xF8D45A, 0x8CC878, 0x86B8EC, 0xC49AE0] }

    // MARK: On doors and lamp posts

    /// A ring of willow twigs with flowers on it.
    static func wreath(_ ctx: CGContext, at c: CGPoint, radius q: CGFloat, rng r: inout RNG) {
        for i in 0..<5 {
            let o = q * (0.86 + 0.07 * CGFloat(i))
            ctx.setStrokeColor(lit(i % 2 == 0 ? 0x8A6440 : 0xA88054).cg)
            ctx.setLineWidth(q * 0.07)
            ctx.strokeEllipse(in: R(c.x - o + r.range(-0.05, 0.05) * q, c.y - o + r.range(-0.05, 0.05) * q, o * 2, o * 2))
        }
        for i in 0..<20 {
            let a = CGFloat(i) / 20 * 2 * .pi + r.range(-0.1, 0.1), m = q * r.range(0.86, 1.1), p = P(c.x + cos(a) * m, c.y + sin(a) * m)
            SpringFlora.blade(ctx, p, P(p.x + cos(a + 1.1) * q * 0.4, p.y + sin(a + 1.1) * q * 0.4), q * 0.2, lit([0x5A9E46, 0x74B458, 0x46843C][i % 3]))
        }
        let colors: [UInt32] = SpringTime.stage == .green ? [0xF2A0BC, 0xFBF2F0, 0xE0507A] : (SpringTime.stage == .buds ? [0xF9DE4E, 0xFBF6E2, 0xA884E4] : [0xF6B6CC, 0xFFF2F6, 0xF08AB0])
        for i in 0..<9 {
            // heavier at the bottom, as they are
            let a = -.pi / 2 + (CGFloat(i) - 4) * 0.46, big = q * (0.36 - 0.035 * abs(CGFloat(i) - 4))
            SpringFlora.blossom(ctx, P(c.x + cos(a) * q * 0.98, c.y + sin(a) * q * 0.98), big, petal: lit(colors[i % 3]), heart: lit(0xF2BE3A), turn: CGFloat(i))
        }
    }

    /// A pair of flower baskets hung either side of a lamp post.
    static func baskets(_ ctx: CGContext, at c: CGPoint, rng r: inout RNG) {
        let iron = RGBA(0x10121E), y = c.y + 9
        ctx.setLineCap(.round)
        strokeLine(ctx, [P(c.x - 19, y), P(c.x + 19, y)], iron, 1.1)
        for s: CGFloat in [-1, 1] {
            ctx.addArc(center: P(c.x + s * 8, y - 5), radius: 5, startAngle: .pi / 2, endAngle: s > 0 ? .pi : 0, clockwise: s < 0)
            ctx.setStrokeColor(iron.cg)
            ctx.setLineWidth(0.8)
            ctx.strokePath()
            fillCircle(ctx, P(c.x + s * 19.4, y), 1, iron)
            let b = P(c.x + s * 17, y - 15)
            for dx: CGFloat in [-6, 0, 6] { strokeLine(ctx, [P(b.x, y), P(b.x + dx, b.y + 1)], iron.with(0.8), 0.35) }
            basket(ctx, b, 7.2, rng: &r)
        }
        ctx.setLineCap(.butt)
    }

    /// A round hanging basket `q` in radius, its rim at `b`, full to overflowing.
    static func basket(_ ctx: CGContext, _ b: CGPoint, _ q: CGFloat, rng r: inout RNG) {
        ctx.saveGState()
        ctx.clip(to: R(b.x - q * 1.2, b.y - q * 1.2, q * 2.4, q * 1.2))
        fillEllipse(ctx, R(b.x - q * 0.9, b.y - q * 0.95, q * 1.8, q * 1.9), lit(0x7A5A34))
        for i in 0..<16 {
            let a = .pi * (1 + CGFloat(i) / 15), m = q * r.range(0.3, 0.86)
            fillCircle(ctx, P(b.x + cos(a) * m, b.y + sin(a) * m), q * 0.16, lit(i % 2 == 0 ? 0x5C7A36 : 0x8A6E40))
        }
        ctx.restoreGState()
        let leaf = lit(0x5A9E46)
        for i in 0..<7 { SpringFlora.trail(ctx, P(b.x + (CGFloat(i) - 3) / 3 * q * 0.95, b.y + r.range(-0.1, 0.1) * q), q * r.range(0.7, 1.7), i % 2 == 0 ? leaf : lit(0x86BC58), rng: &r) }
        for _ in 0..<16 {
            let a = r.range(0, .pi), m = q * r.range(0.3, 1.02)
            fillCircle(ctx, P(b.x + cos(a) * m, b.y + sin(a) * m * 0.62), q * 0.24, lit(r.pick([0x4C8E3E, 0x5FA24A, 0x3E7A38])))
        }
        let sets: [[UInt32]] = [[0xE8508A, 0xF8C0D4, 0xFBF4F6], [0x8A5AC8, 0xF6D24A, 0xFBF4F6], [0xE23848, 0xFBF4F6, 0xF6D24A]]
        let colors = SpringTime.nearlyCanadaDay ? [0xE02836, 0xFBF8F4] as [UInt32] : sets[SpringTime.stage == .buds ? 1 : (SpringTime.stage == .blossom ? 0 : 2)]
        for i in 0..<22 {
            let a = r.range(0, .pi), m = q * r.range(0.1, 1.05), low = i % 5 == 0
            let p = low ? P(b.x + r.range(-0.9, 0.9) * q, b.y - q * r.range(0.1, 0.7)) : P(b.x + cos(a) * m, b.y + sin(a) * m * 0.66)
            SpringFlora.blossom(ctx, p, q * r.range(0.16, 0.23), petal: lit(colors[i % colors.count]), heart: lit(0xF4C83C), turn: CGFloat(i))
        }
        if SpringFlora.plain { return }
        drawSnow(ctx, along: [P(b.x - q * 0.8, b.y + q * 0.3), P(b.x, b.y + q * 0.68), P(b.x + q * 0.8, b.y + q * 0.3)], thick: q * 0.4, color: StreetArt.snowTop, seed: 8)
    }

    // MARK: By the door

    static let clay: [UInt32] = [0xC06A42, 0xD8C8A8, 0x5E8E9A, 0xB85A4A, 0x8C9AA0]

    static func flowerpot(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, _ h: CGFloat, _ c: RGBA) {
        fillPoly(ctx, [P(b.x - w * 0.5, b.y + h), P(b.x + w * 0.5, b.y + h), P(b.x + w * 0.37, b.y), P(b.x - w * 0.37, b.y)], c)
        fillPoly(ctx, [P(b.x + w * 0.16, b.y + h), P(b.x + w * 0.5, b.y + h), P(b.x + w * 0.37, b.y), P(b.x + w * 0.12, b.y)], c.scaled(0.78))
        fillRect(ctx, R(b.x - w * 0.56, b.y + h * 0.78, w * 1.12, h * 0.24), c.scaled(1.1))
        fillRect(ctx, R(b.x + w * 0.16, b.y + h * 0.78, w * 0.4, h * 0.24), c.scaled(0.86))
        fillRect(ctx, R(b.x - w * 0.5, b.y + h * 0.72, w, h * 0.07), RGBA(0x10081A, 0.25))
    }

    /// Flowers in a pot, `height` from the ground to the tallest.
    static func pot(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        let ph = h * 0.34, w = h * 0.42, rim = P(b.x - w * 0.42, b.y + ph * 0.94), c = lit(r.pick(clay))
        if SpringTime.stage == .green && r.chance(0.45) {                   // a little standard rose
            flowerpot(ctx, b, w * 0.9, ph, c)
            strokeLine(ctx, [P(b.x, b.y + ph), P(b.x, b.y + h * 0.62)], lit(0x7A5A3C), 0.9)
            let q = h * 0.27, m = P(b.x, b.y + h * 0.78), rose = RGBA(r.pick(SpringFlora.roses))
            for i in 0..<14 {
                let a = r.range(0, 2 * .pi), d = q * r.range(0.1, 0.8)
                fillCircle(ctx, P(m.x + cos(a) * d, m.y + sin(a) * d), q * 0.4, lit([0x3E7C3C, 0x4E9244, 0x62A850][i % 3]))
            }
            for i in 0..<9 {
                let a = CGFloat(i) * 2.4, d = q * (CGFloat(i) / 9).squareRoot()
                SpringFlora.ball(ctx, P(m.x + cos(a) * d, m.y + sin(a) * d), q * 0.2, rose)
            }
            return
        }
        for s: CGFloat in [-1, 1] { SpringFlora.tuft(ctx, P(b.x + s * w * 0.2, rim.y), h * 0.3, lit(0x4E8E40), blades: 4, rng: &r) }
        let kind = r.pick(SpringFlora.bedding)
        for i in 0..<5 { SpringFlora.flower(ctx, kind, P(rim.x + w * 0.84 * (CGFloat(i) + 0.5) / 5, rim.y), (h - ph) * (i % 2 == 0 ? 0.84 : 1) * (kind == .crocus ? 0.55 : 1), rng: &r) }
        flowerpot(ctx, b, w, ph, c)
        drawSnow(ctx, along: [P(b.x - w * 0.56, b.y + ph), P(b.x + w * 0.56, b.y + ph)], thick: 1.1, color: StreetArt.snowTop, seed: 6)
    }

    /// A box of flowers along a window sill. `p` is the middle of the sill.
    static func windowBox(_ ctx: CGContext, _ p: CGPoint, width w: CGFloat, rng r: inout RNG) {
        let box = R(p.x - w * 0.56, p.y - 2.6, w * 1.12, 3.4), paint = lit(r.pick([0xF2ECDC, 0x4E8078, 0x8A5A3A, 0xC8D8D0]))
        let sets: [[UInt32]] = SpringTime.stage == .green ? [[0xE03444, 0xF06A84], [0xF6EEF0, 0xE884AC], [0x8A5AC8, 0xF2D04A]] : [[0xF2CC34, 0xFBF6EA], [0xF08CB4, 0xFBF0F4], [0x8A5AC8, 0xF4D24A]]
        let colors = SpringTime.nearlyCanadaDay ? [0xE02836, 0xFBF8F4] as [UInt32] : r.pick(sets)
        let n = Int(w / 1.5)
        for i in 0..<n { fillCircle(ctx, P(box.minX + w * 1.12 * (CGFloat(i) + 0.5) / CGFloat(n), box.maxY + r.range(0, 1)), r.range(1, 1.5), lit(r.pick([0x4C8E3E, 0x62A64C, 0x3E7A38]))) }
        for i in 0..<n {
            let x = box.minX + w * 1.12 * (CGFloat(i) + r.range(0.2, 0.8)) / CGFloat(n), y = box.maxY + r.range(0.6, 2.9)
            SpringFlora.blossom(ctx, P(x, y), r.range(0.75, 1.1), petal: lit(colors[i % colors.count]), heart: lit(0xF4C23A), turn: CGFloat(i))
        }
        fillRect(ctx, box, paint)
        fillRect(ctx, R(box.minX, box.minY, box.width, 0.8), paint.scaled(0.72))
        fillRect(ctx, R(box.minX, box.maxY - 0.5, box.width, 0.5), paint.scaled(1.14))
        for i in 0..<4 { SpringFlora.trail(ctx, P(box.minX + box.width * (0.12 + 0.25 * CGFloat(i)) + r.range(-0.6, 0.6), box.maxY - 0.2), r.range(2.4, 5), lit(i % 2 == 0 ? 0x6CAC50 : 0x4C8A40), rng: &r) }
        drawSnow(ctx, along: [P(box.minX, box.maxY + 0.6), P(box.maxX, box.maxY + 0.6)], thick: 1.3, color: StreetArt.snowTop, seed: 12)
    }

    /// Upstairs, somebody has put flowers in a jug; or the cat is waiting for the robins to come back.
    static func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let x = rc.minX + rc.width * r.range(0.34, 0.66), u = rc.height
        if r.chance(0.34) {
            let fur = RGBA(0x1A1210, 0.92), h = u * 0.5
            fillEllipse(ctx, R(x - h * 0.3, rc.minY - h * 0.1, h * 0.6, h * 0.76), fur)
            fillCircle(ctx, P(x + h * 0.03, rc.minY + h * 0.74), h * 0.22, fur)
            for s: CGFloat in [-1, 1] { fillPoly(ctx, [P(x + h * 0.03 + s * h * 0.2, rc.minY + h * 0.78), P(x + h * 0.03 + s * h * 0.16, rc.minY + h * 1.08), P(x + h * 0.03, rc.minY + h * 0.92)], fur) }
            strokeLine(ctx, [P(x - h * 0.24, rc.minY + h * 0.06), P(x - h * 0.5, rc.minY + h * 0.1), P(x - h * 0.56, rc.minY + h * 0.34)], fur, h * 0.1)
            return
        }
        fillRound(ctx, R(x - u * 0.09, rc.minY, u * 0.18, u * 0.28), 0.8, RGBA(0x3A6A8A, 0.95))
        let colors = r.pick([[RGBA(0xE0405A), RGBA(0xF08AA4)], [RGBA(0xF4C828), RGBA(0xF8E070)], [RGBA(0xF0F0F0), RGBA(0xF0A0C0)]])
        for i in 0..<5 {
            let a = .pi * (0.28 + 0.11 * CGFloat(i)), tip = P(x + cos(a) * u * 0.34, rc.minY + u * 0.24 + sin(a) * u * 0.38)
            strokeLine(ctx, [P(x, rc.minY + u * 0.24), tip], RGBA(0x2A6A34, 0.95), 0.4)
            fillEllipse(ctx, R(tip.x - u * 0.06, tip.y - u * 0.05, u * 0.12, u * 0.15), colors[i % 2])
        }
    }

    // MARK: In shop windows. These are lit from inside, so the colours are not daylight ones.

    /// A tall jar of blossom in spring, a great bunch of something later on.
    static func arrangement(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        let china = r.pick([RGBA(0xF4F0E8), RGBA(0x3E6E9E), RGBA(0x8CB8B0)])
        let w = h * 0.2, vh = h * 0.34
        let branchy = SpringTime.stage != .green
        for i in 0..<(branchy ? 5 : 9) {
            let a = .pi * (0.24 + 0.52 * CGFloat(i) / (branchy ? 4 : 8)), reach = h * (branchy ? r.range(0.5, 0.64) : r.range(0.34, 0.5))
            let from = P(b.x, b.y + vh), tip = P(from.x + cos(a) * reach * 0.8, from.y + sin(a) * reach)
            if branchy {
                SpringFlora.stem(ctx, from, tip, max(0.4, h * 0.016), RGBA(0x5A3E34), bend: cos(a) * h * 0.1)
                for j in 2..<9 {
                    let t = CGFloat(j) / 8, q = P(lerp(from.x, tip.x, t) + cos(a) * h * 0.05 * sin(t * .pi) + r.range(-0.03, 0.03) * h, lerp(from.y, tip.y, t) + r.range(-0.02, 0.03) * h)
                    SpringFlora.blossom(ctx, q, h * r.range(0.035, 0.055), petal: r.pick([RGBA(0xF9B8D0), RGBA(0xFFE2EC), RGBA(0xF48CB2)]), heart: RGBA(0xD83C70), turn: CGFloat(j))
                }
            } else {
                strokeLine(ctx, [from, tip], RGBA(0x3A7A3A), max(0.4, h * 0.016))
                fillEllipse(ctx, R(lerp(from.x, tip.x, 0.6) - h * 0.04, lerp(from.y, tip.y, 0.6), h * 0.09, h * 0.05), RGBA(0x4E9A48))
                let c = r.pick([RGBA(0xF090B4), RGBA(0xFBF0F0), RGBA(0xD8447C)])
                for k in 0..<6 { fillCircle(ctx, P(tip.x + cos(CGFloat(k)) * h * 0.035, tip.y + sin(CGFloat(k)) * h * 0.03), h * 0.045, c.scaled(0.88 + 0.03 * CGFloat(k))) }
            }
        }
        ctx.addPath(QuackArt.smooth([P(b.x - w * 0.34, b.y + vh), P(b.x - w * 0.62, b.y + vh * 0.5), P(b.x - w * 0.36, b.y), P(b.x + w * 0.36, b.y), P(b.x + w * 0.62, b.y + vh * 0.5), P(b.x + w * 0.34, b.y + vh)]))
        ctx.setFillColor(china.cg)
        ctx.fillPath()
        fillEllipse(ctx, R(b.x - w * 0.42, b.y + vh * 0.3, w * 0.16, vh * 0.44), RGBA(0xFFFFFF, 0.55))
        fillEllipse(ctx, R(b.x - w * 0.36, b.y + vh * 0.93, w * 0.72, vh * 0.12), china.scaled(0.7))
    }

    /// A pot or a bucket of something for sale. `s` is about a third of its height.
    static func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) {
        let kinds: [SpringFlora.Kind] = SpringTime.stage == .buds ? [.daffodil, .hyacinth, .tulip, .pansy] : (SpringTime.stage == .blossom ? [.tulip, .tulip, .hyacinth, .pansy] : [.peony, .rose, .geranium, .lupin])
        let kind = r.pick(kinds), tin = r.chance(0.5)
        for i in 0..<5 { raw(ctx, kind, P(b.x + (CGFloat(i) - 2) * s * 0.24, b.y + s * 0.7), s * (i % 2 == 0 ? 1.95 : 2.3), rng: &r) }
        let c = tin ? RGBA(0xA8B8C0) : RGBA(0xB05A34)
        fillPoly(ctx, [P(b.x - s * 0.62, b.y + s * 0.95), P(b.x + s * 0.62, b.y + s * 0.95), P(b.x + s * 0.44, b.y), P(b.x - s * 0.44, b.y)], c)
        fillPoly(ctx, [P(b.x + s * 0.2, b.y + s * 0.95), P(b.x + s * 0.62, b.y + s * 0.95), P(b.x + s * 0.44, b.y), P(b.x + s * 0.16, b.y)], c.scaled(0.8))
        fillRect(ctx, R(b.x - s * 0.66, b.y + s * 0.82, s * 1.32, s * 0.16), c.scaled(1.2))
    }

    /// A flower in its own colours, for places that are lit from inside or re-lit as figures are.
    static func raw(_ ctx: CGContext, _ kind: SpringFlora.Kind, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        let was = SpringFlora.plain
        SpringFlora.plain = true
        SpringFlora.flower(ctx, kind, b, h, rng: &r)
        SpringFlora.plain = was
    }

    /// A little flower at each swag of a garland.
    static func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) {
        for side: CGFloat in [-1, 1] { SpringFlora.blade(ctx, c, P(c.x + side * s * 1.25, c.y - s * 0.3), s * 0.6, lit(0x5FA24A)) }
        let i = Int(abs(c.x) / 9), petal = lit(ribbons[i % ribbons.count])
        SpringFlora.blossom(ctx, c, s * 0.8, petal: petal, heart: lit(0xF6CE46), turn: 0.3)
    }

    /// Strings of little flags from one point to another, sagging between.
    static func bunting(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, sag: CGFloat, flag: CGFloat) {
        let n = max(3, Int(hypot(b.x - a.x, b.y - a.y) / (flag * 1.12)))
        func at(_ t: CGFloat) -> CGPoint { P(lerp(a.x, b.x, t), lerp(a.y, b.y, t) - sag * 4 * t * (1 - t)) }
        strokeLine(ctx, (0...24).map { at(CGFloat($0) / 24) }, lit(0xF6F2E6), max(0.3, flag * 0.07))
        for i in 0..<n {
            let p = at((CGFloat(i) + 0.1) / CGFloat(n)), q = at((CGFloat(i) + 0.9) / CGFloat(n)), m = P((p.x + q.x) / 2, (p.y + q.y) / 2)
            let c = lit(ribbons[i % ribbons.count]), tip = P(m.x + (q.y - p.y) * 0.3, m.y - flag * 1.16)
            fillPoly(ctx, [p, q, tip], c)
            fillPoly(ctx, [m, q, tip], c.scaled(0.87))
        }
    }

    /// Pinwheel, for shop windows, gardens and Quack.
    static func pinwheel(_ ctx: CGContext, _ c: CGPoint, _ q: CGFloat, _ colors: [RGBA], turn: CGFloat = 0.2) {
        for i in 0..<4 {
            let a = turn + CGFloat(i) * .pi / 2, tip = P(c.x + cos(a) * q, c.y + sin(a) * q), side = P(c.x + cos(a + 0.78) * q * 0.72, c.y + sin(a + 0.78) * q * 0.72)
            fillPoly(ctx, [c, tip, side], colors[i % colors.count])
            fillPoly(ctx, [c, side, P(c.x + cos(a + 0.9) * q * 0.34, c.y + sin(a + 0.9) * q * 0.34)], colors[i % colors.count].scaled(0.72))
        }
        fillCircle(ctx, c, q * 0.13, RGBA(0xF8E27A))
    }

    // MARK: Window displays

    static func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, rng r: inout RNG) -> Bool {
        let x0 = rc.minX, y0 = rc.minY, w = rc.width, h = rc.height, floorY = y0 + 0.6
        SpringFlora.plain = true
        defer { SpringFlora.plain = false }
        func back() { fillRect(ctx, R(x0, y0 + h * 0.6, w, h * 0.4), RGBA(0xB05A20, 0.14)) }
        func along(_ step: ClosedRange<CGFloat>, _ f: (Int, CGFloat) -> Void) {
            var x = x0 + step.lowerBound * 0.6, i = 0
            while x < rc.maxX - step.lowerBound * 0.4 {
                f(i, x)
                x += r.range(step)
                i += 1
            }
        }
        switch kind {
        case .flowers:                                                      // buckets on steps, and baskets overhead
            back()
            fillRect(ctx, R(x0, y0 + h * 0.3, w, 1), RGBA(0x6A4A2A))
            fillRect(ctx, R(x0, y0, w, h * 0.3), RGBA(0x3A5A3A, 0.5))
            along(6...8) { _, x in bloom(ctx, P(x, y0 + h * 0.34), 3.4, rng: &r) }
            along(7...9) { _, x in bloom(ctx, P(x + 2, floorY), 3.8, rng: &r) }
            let n = max(1, Int(w / 24))
            for i in 0..<n {
                let p = P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n), rc.maxY - 5.4)
                strokeLine(ctx, [P(p.x, rc.maxY), P(p.x - 2.4, p.y), P(p.x + 2.4, p.y), P(p.x, rc.maxY)], RGBA(0x3A2A1A), 0.3)
                basket(ctx, p, 2.9, rng: &r)
            }
            return true

        case .fashion:                                                      // for April: macs, wellingtons and umbrellas; for June, straw hats and frocks
            back()
            let wet = SpringTime.stage != .green
            let n = max(2, Int(w / 13))
            for i in 0..<n {
                let x = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n)
                if i % 3 == 1 && wet { umbrella(ctx, P(x, y0 + h * 0.56), h * 0.3, r.pick([RGBA(0xE0405A), RGBA(0x3A7AC0), RGBA(0x4A9A5A), RGBA(0xF0A0C0)])); boots(ctx, P(x, floorY), h * 0.26, r.pick([RGBA(0xE03A44), RGBA(0x3A6AB0), RGBA(0xF2C22E)])) }
                else { outfit(ctx, P(x, floorY), h * 0.86, wet: wet, rng: &r) }
            }
            return true

        case .tree:                                                         // everything for the garden
            back()
            fillRect(ctx, R(x0, y0 + h * 0.56, w, 0.8), RGBA(0x6A4A2A))
            var x = x0 + 2
            while x < rc.maxX - 4 {                                         // seed packets, all in a row
                let c = r.pick([RGBA(0xE0505A), RGBA(0xF2C83A), RGBA(0x7AB04A), RGBA(0xF09AC0), RGBA(0x8A6AC8)])
                fillRect(ctx, R(x, y0 + h * 0.6, 3.6, 5), RGBA(0xF8F2E0))
                fillRect(ctx, R(x, y0 + h * 0.6 + 3.7, 3.6, 1.3), c)
                SpringFlora.blossom(ctx, P(x + 1.8, y0 + h * 0.6 + 2), 1.2, petal: c, heart: RGBA(0xF8E060))
                x += 4.6
            }
            along(10...12.5) { i, x in
                switch i % 4 {
                case 0: can(ctx, P(x, floorY), 7.4, r.pick([RGBA(0x4E8E6A), RGBA(0xB8C4CA), RGBA(0xD84A50)]))
                case 1: bloom(ctx, P(x, floorY), 3.9, rng: &r)
                case 2:                                                     // a fork and a spade
                    for (dx, flat) in [(CGFloat(-2), true), (2, false)] {
                        strokeLine(ctx, [P(x + dx, floorY + 4), P(x + dx * 0.4, floorY + h * 0.5)], RGBA(0xC89A5A), 0.8)
                        strokeLine(ctx, [P(x + dx * 0.4 - 1.2, floorY + h * 0.5), P(x + dx * 0.4 + 1.2, floorY + h * 0.5)], RGBA(0x3A2A1A), 0.8)
                        if flat { fillRound(ctx, R(x + dx - 1.5, floorY, 3, 4.6), 1, RGBA(0x9AA8B4)) } else { for t: CGFloat in [-1.2, 0, 1.2] { strokeLine(ctx, [P(x + dx + t, floorY), P(x + dx + t, floorY + 4)], RGBA(0x9AA8B4), 0.5) } }
                    }
                default:                                                    // a tray of seedlings
                    fillRect(ctx, R(x - 4, floorY, 8, 2.2), RGBA(0x8A5A34))
                    for j in 0..<5 { for s: CGFloat in [-1, 1] { SpringFlora.blade(ctx, P(x - 3.2 + CGFloat(j) * 1.6, floorY + 2.1), P(x - 3.2 + CGFloat(j) * 1.6 + s * 1, floorY + 4.6), 0.8, RGBA(0x6AB04A)) } }
                }
            }
            return true

        case .toys:                                                         // kites, pinwheels, and a bear to look after them
            back()
            let n = max(1, Int(w / 20))
            for i in 0..<n {
                let c = P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n), y0 + h * 0.72)
                kite(ctx, c, 5.4, r.pick([[RGBA(0xE8404E), RGBA(0xF8D040)], [RGBA(0x3A8AD8), RGBA(0xF8F2E0)], [RGBA(0x8A5AC8), RGBA(0xF49AC0)]]), tail: true)
            }
            along(8.5...11) { i, x in
                switch i % 4 {
                case 0: ShopArt.teddy(ctx, P(x, floorY), h * 0.19)
                case 1:
                    strokeLine(ctx, [P(x, floorY), P(x, floorY + h * 0.34)], RGBA(0xE8D8B0), 0.5)
                    pinwheel(ctx, P(x, floorY + h * 0.36), 3.4, [RGBA(0xE8404E), RGBA(0xF8D040), RGBA(0x3A9AD8), RGBA(0x5AB060)], turn: r.range(0, 1.5))
                case 2: ball(ctx, P(x, floorY + 3), 3)
                default:                                                    // a yellow duck on wheels
                    fillEllipse(ctx, R(x - 3, floorY + 1.4, 6, 4), RGBA(0xF8CE30))
                    fillCircle(ctx, P(x + 2, floorY + 6), 1.9, RGBA(0xF8CE30))
                    fillPoly(ctx, [P(x + 3.5, floorY + 6.6), P(x + 5.6, floorY + 5.8), P(x + 3.5, floorY + 5.1)], RGBA(0xF08A2A))
                    fillCircle(ctx, P(x + 2.5, floorY + 6.4), 0.35, RGBA(0x10101A))
                    for dx: CGFloat in [-1.8, 1.8] { fillCircle(ctx, P(x + dx, floorY + 1.1), 1.1, RGBA(0xD8404A)) }
                }
            }
            return true

        case .bakery:                                                       // rhubarb and strawberries instead of gingerbread
            back()
            for (i, sy) in [floorY, y0 + h * 0.36, y0 + h * 0.67].enumerated() {
                if i > 0 { fillRect(ctx, R(x0, sy - 0.8, w, 0.8), RGBA(0x6A3A1A, 0.8)) }
                along(7.5...10) { _, x in
                    switch r.int(0, 4) {
                    case 0: shortcake(ctx, P(x, sy))
                    case 1: tart(ctx, P(x, sy), 3.4, r.pick([RGBA(0xE0607A), RGBA(0xF2C64A), RGBA(0xC83044)]))
                    case 2: for k in 0..<3 { macaroon(ctx, P(x + [-1.7, 1.7, 0][k], sy + [0, 0, 1.8][k]), [RGBA(0xF4A8C0), RGBA(0xBCDC94), RGBA(0xF6DE8A)][k]) }
                    case 3: fillEllipse(ctx, R(x - 3, sy, 6, 3), RGBA(0xB8742E)); fillEllipse(ctx, R(x - 2.2, sy + 1.3, 4.4, 1.2), RGBA(0xE0A860, 0.7))
                    default: ShopArt.cake(ctx, P(x, sy), rng: &r)
                    }
                }
            }
            return true

        case .gifts:                                                        // paper cranes and blossom on threads
            back()
            let n = max(4, Int(w / 5.5))
            for i in 0..<n {
                let x = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n) + r.range(-0.8, 0.8), y = rc.maxY - r.range(3.5, h * 0.55), c = r.pick([RGBA(0xF48CB0), RGBA(0xF8D050), RGBA(0x8AC878), RGBA(0x80B8EC), RGBA(0xF8F4EC)])
                strokeLine(ctx, [P(x, rc.maxY), P(x, y)], RGBA(0x5A3A14, 0.7), 0.25)
                if i % 3 == 1 {
                    fillPoly(ctx, [P(x - 2.4, y - 0.6), P(x + 0.4, y + 1.6), P(x + 0.8, y - 1.4)], c)
                    fillPoly(ctx, [P(x - 0.4, y - 1.2), P(x + 3, y + 0.8), P(x + 0.8, y - 1.6)], c.scaled(0.8))
                    fillPoly(ctx, [P(x - 1.2, y - 1), P(x - 3.4, y + 0.5), P(x - 0.6, y - 1.6)], c.scaled(0.9))
                } else { SpringFlora.blossom(ctx, P(x, y - 1.4), r.range(1.6, 2.5), petal: c, heart: RGBA(0xE0507A), turn: r.unit()) }
            }
            along(8...11) { i, x in
                switch i % 3 {
                case 0: arrangement(ctx, P(x, floorY), height: h * 0.52, rng: &r)
                case 1:                                                     // a hatbox tied with ribbon
                    let c = r.pick([RGBA(0xF4B8CC), RGBA(0xB8D8C0), RGBA(0xF6E4A4)])
                    fillRect(ctx, R(x - 3, floorY, 6, 4.2), c)
                    fillRect(ctx, R(x - 3.4, floorY + 3.8, 6.8, 1.3), c.scaled(0.9))
                    fillRect(ctx, R(x - 0.4, floorY, 0.8, 5.1), RGBA(0xFBF8F0))
                    for s: CGFloat in [-1, 1] { fillEllipse(ctx, R(x + (s < 0 ? -2.1 : 0.1), floorY + 5, 2, 1.3), RGBA(0xFBF8F0)) }
                default: bloom(ctx, P(x, floorY), 3.2, rng: &r)
                }
            }
            return true

        case .hockey:                                                       // the play-offs on one side, baseball on the other
            back()
            let n = max(1, Int(w / 18))
            for i in 0..<n {
                let c = P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n), y0 + h * 0.5)
                if i % 2 == 0 { ShopArt.jersey(ctx, c, 10.5, RGBA(0x1B4FB0), RGBA(0xF4F4F4)) } else { ShopArt.jersey(ctx, c, 10.5, RGBA(0xF4F4F4), RGBA(0x2A5FC8)) }
            }
            along(10.5...13.5) { i, x in
                switch i % 4 {
                case 0:                                                     // bats and a ball
                    for s: CGFloat in [-1, 1] { fillPoly(ctx, [P(x + s * 3.4 - 0.3, floorY + 0.4), P(x + s * 3.4 + 0.3, floorY + 0.4), P(x - s * 2.2 + 0.9, floorY + h * 0.42), P(x - s * 2.2 - 0.9, floorY + h * 0.42)], RGBA(s < 0 ? 0xC88A4A : 0xD8A868)) }
                    fillCircle(ctx, P(x, floorY + 1.4), 1.4, RGBA(0xF8F4EC))
                    strokeLine(ctx, [P(x - 0.8, floorY + 0.5), P(x - 0.3, floorY + 1.4), P(x - 0.8, floorY + 2.3)], RGBA(0xD8303C), 0.3)
                case 1:                                                     // a glove
                    for k in 0..<4 { fillRound(ctx, R(x - 2.8 + CGFloat(k) * 1.35, floorY + 1.6, 1.25, 4.2 - 0.4 * abs(CGFloat(k) - 1.5)), 0.6, RGBA(0x9A5A2A)) }
                    fillEllipse(ctx, R(x - 3, floorY, 5.8, 3.8), RGBA(0x8A4E24))
                    fillEllipse(ctx, R(x + 1.6, floorY + 1.4, 2.4, 1.7), RGBA(0x9A5A2A))
                case 2: ShopArt.trophy(ctx, P(x, floorY), 8.5)
                default: ShopArt.skate(ctx, P(x, floorY), 6)
                }
            }
            return true

        default: return false
        }
    }

    // MARK: Goods

    static func umbrella(_ ctx: CGContext, _ c: CGPoint, _ q: CGFloat, _ color: RGBA) {
        strokeLine(ctx, [P(c.x, c.y + q * 0.9), P(c.x, c.y - q * 1.1), P(c.x + q * 0.2, c.y - q * 1.3), P(c.x + q * 0.38, c.y - q * 1.1)], RGBA(0x5A3A20), 0.5)
        ctx.saveGState()
        ctx.clip(to: R(c.x - q * 1.1, c.y, q * 2.2, q))
        fillEllipse(ctx, R(c.x - q, c.y - q * 0.8, q * 2, q * 1.6), color)
        fillEllipse(ctx, R(c.x - q * 0.42, c.y - q * 0.8, q * 0.84, q * 1.6), color.mix(.white, 0.3))
        ctx.restoreGState()
    }

    static func boots(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        for dx in [-h * 0.34, h * 0.24] {
            let k: CGFloat = dx < 0 ? 0.82 : 1
            fillRect(ctx, R(b.x + dx - h * 0.16, b.y + h * 0.1, h * 0.34, h * 0.86), c.scaled(k))
            fillRound(ctx, R(b.x + dx - h * 0.18, b.y, h * 0.66, h * 0.32), h * 0.14, c.scaled(k))
            fillRect(ctx, R(b.x + dx - h * 0.2, b.y + h * 0.86, h * 0.42, h * 0.12), c.mix(.white, 0.5))
        }
    }

    private static func outfit(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, wet: Bool, rng r: inout RNG) {
        let u = h / 20
        strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 5 * u)], RGBA(0x3A2A1A), 0.6)
        fillEllipse(ctx, R(b.x - 2.4 * u, b.y, 4.8 * u, 0.9 * u), RGBA(0x3A2A1A))
        fillEllipse(ctx, R(b.x - 1.5 * u, b.y + 14 * u, 3 * u, 3.4 * u), RGBA(0xF0E4D0))
        if wet {
            let c = r.pick([RGBA(0xF4C62C), RGBA(0xD8404A), RGBA(0x3A78B8), RGBA(0x5A9A6A)])
            fillPoly(ctx, [P(b.x - 4.4 * u, b.y + 4 * u), P(b.x + 4.4 * u, b.y + 4 * u), P(b.x + 2.5 * u, b.y + 14 * u), P(b.x - 2.5 * u, b.y + 14 * u)], c)
            fillRect(ctx, R(b.x - 0.25 * u, b.y + 4 * u, 0.5 * u, 10 * u), c.scaled(0.7))
            for k in 0..<3 { fillCircle(ctx, P(b.x + 0.9 * u, b.y + (6.5 + 2.6 * CGFloat(k)) * u), 0.4 * u, RGBA(0xF8F4E8)) }
            ctx.saveGState()                                                // the hood, up
            ctx.clip(to: R(b.x - 3 * u, b.y + 15 * u, 6 * u, 5 * u))
            fillEllipse(ctx, R(b.x - 2.2 * u, b.y + 12.8 * u, 4.4 * u, 5.8 * u), c.scaled(0.92))
            ctx.restoreGState()
        } else {
            let c = r.pick([RGBA(0xF4A8BC), RGBA(0x8CC4E0), RGBA(0xF6DE7A), RGBA(0xB8DCA0)])
            fillPoly(ctx, [P(b.x - 4.8 * u, b.y + 4 * u), P(b.x + 4.8 * u, b.y + 4 * u), P(b.x + 1.3 * u, b.y + 10 * u), P(b.x + 2.2 * u, b.y + 14 * u), P(b.x - 2.2 * u, b.y + 14 * u), P(b.x - 1.3 * u, b.y + 10 * u)], c)
            for _ in 0..<9 { let t = r.unit(); fillCircle(ctx, P(b.x + r.range(-1, 1) * lerp(4, 1.2, t) * u, b.y + lerp(4.6, 9.6, t) * u), 0.4 * u, RGBA(0xFBF8F0)) }
            fillRect(ctx, R(b.x - 1.5 * u, b.y + 9.7 * u, 3 * u, 0.8 * u), c.scaled(0.7))
            fillEllipse(ctx, R(b.x - 3.6 * u, b.y + 16.2 * u, 7.2 * u, 1.3 * u), RGBA(0xE8C878))
            fillEllipse(ctx, R(b.x - 1.8 * u, b.y + 16.4 * u, 3.6 * u, 2.8 * u), RGBA(0xE8C878))
            fillRect(ctx, R(b.x - 1.8 * u, b.y + 17 * u, 3.6 * u, 0.6 * u), RGBA(0xD84A60))
        }
    }

    /// A watering can, `h` tall, its spout to the right.
    static func can(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        ctx.setLineCap(.round)
        strokeLine(ctx, [P(b.x + h * 0.3, b.y + h * 0.16), P(b.x + h * 0.84, b.y + h * 0.78)], c.scaled(0.8), h * 0.1)
        fillPoly(ctx, [P(b.x + h * 0.72, b.y + h * 0.86), P(b.x + h * 0.98, b.y + h * 0.66), P(b.x + h * 0.86, b.y + h * 0.68)], c)
        ctx.addArc(center: P(b.x - h * 0.14, b.y + h * 0.6), radius: h * 0.34, startAngle: 0.5, endAngle: 3.5, clockwise: false)
        ctx.setStrokeColor(c.scaled(0.72).cg)
        ctx.setLineWidth(h * 0.07)
        ctx.strokePath()
        ctx.setLineCap(.butt)
        let body = R(b.x - h * 0.42, b.y, h * 0.78, h * 0.58)
        fillRound(ctx, body, h * 0.06, c)
        fillRect(ctx, R(body.minX + body.width * 0.7, body.minY, body.width * 0.3, body.height), c.scaled(0.8))
        fillRect(ctx, R(body.minX + body.width * 0.14, body.minY + h * 0.05, body.width * 0.09, body.height - h * 0.1), c.mix(.white, 0.5))
        for y in [0.1, 0.46] as [CGFloat] { fillRect(ctx, R(body.minX - h * 0.01, body.minY + h * y, body.width + h * 0.02, h * 0.04), c.scaled(0.68)) }
    }

    static func ball(_ ctx: CGContext, _ c: CGPoint, _ q: CGFloat) {
        ctx.saveGState()
        ctx.addEllipse(in: R(c.x - q, c.y - q, q * 2, q * 2))
        ctx.clip()
        for (i, k) in [RGBA(0xE8404E), RGBA(0xF8F4EC), RGBA(0x3A8AD8), RGBA(0xF8D040), RGBA(0x5AB060), RGBA(0xF8F4EC)].enumerated() {
            let a = CGFloat(i) / 6 * 2 * .pi
            fillPoly(ctx, [P(c.x - q * 0.2, c.y + q * 0.3), P(c.x + cos(a) * q * 2, c.y + sin(a) * q * 2), P(c.x + cos(a + 1.06) * q * 2, c.y + sin(a + 1.06) * q * 2)], k)
        }
        fillCircle(ctx, P(c.x + q * 0.5, c.y - q * 0.6), q * 0.9, RGBA(0x10102A, 0.14))
        ctx.restoreGState()
    }

    static func kite(_ ctx: CGContext, _ c: CGPoint, _ q: CGFloat, _ colors: [RGBA], tail: Bool) {
        let top = P(c.x + q * 0.24, c.y + q), low = P(c.x - q * 0.36, c.y - q * 1.1), l = P(c.x - q * 0.74, c.y + q * 0.42), rt = P(c.x + q * 0.86, c.y + q * 0.04), m = P(c.x + q * 0.1, c.y + q * 0.28)
        fillPoly(ctx, [top, l, m], colors[0])
        fillPoly(ctx, [top, rt, m], colors[1])
        fillPoly(ctx, [low, l, m], colors[1].scaled(0.92))
        fillPoly(ctx, [low, rt, m], colors[0].scaled(0.84))
        guard tail else { return }
        ctx.addPath(QuackArt.smooth([low, P(low.x - q * 0.3, low.y - q * 0.4), P(low.x + q * 0.1, low.y - q * 0.9)], closed: false))
        ctx.setStrokeColor(colors[0].cg)
        ctx.setLineWidth(q * 0.07)
        ctx.strokePath()
    }

    static func tart(_ ctx: CGContext, _ b: CGPoint, _ q: CGFloat, _ filling: RGBA) {
        fillPoly(ctx, [P(b.x - q, b.y + q * 0.62), P(b.x + q, b.y + q * 0.62), P(b.x + q * 0.76, b.y), P(b.x - q * 0.76, b.y)], RGBA(0xD89A4A))
        for i in 0..<6 { fillCircle(ctx, P(b.x + (CGFloat(i) - 2.5) * q * 0.37, b.y + q * 0.64), q * 0.2, RGBA(0xE8B468)) }
        fillEllipse(ctx, R(b.x - q * 0.82, b.y + q * 0.5, q * 1.64, q * 0.5), filling)
        for i in 0..<3 { strokeLine(ctx, [P(b.x + (CGFloat(i) - 1.3) * q * 0.45, b.y + q * 0.6), P(b.x + (CGFloat(i) - 0.7) * q * 0.45, b.y + q * 0.92)], RGBA(0xF0C47A), q * 0.11) }
    }

    static func macaroon(_ ctx: CGContext, _ b: CGPoint, _ c: RGBA) {
        fillRound(ctx, R(b.x - 1.6, b.y, 3.2, 0.9), 0.45, c.scaled(0.86))
        fillRect(ctx, R(b.x - 1.4, b.y + 0.7, 2.8, 0.5), RGBA(0xFBF6EA))
        fillRound(ctx, R(b.x - 1.6, b.y + 1, 3.2, 1), 0.5, c)
    }

    static func shortcake(_ ctx: CGContext, _ b: CGPoint) {
        fillRect(ctx, R(b.x - 3, b.y, 6, 1.6), RGBA(0xC07E3C))
        fillRect(ctx, R(b.x - 3, b.y + 1.6, 6, 0.9), RGBA(0xF2A8B4))
        fillRect(ctx, R(b.x - 3, b.y + 2.5, 6, 1.5), RGBA(0xC88A46))
        fillRound(ctx, R(b.x - 3.2, b.y + 3.7, 6.4, 1.3), 0.6, RGBA(0xFFFCF8))
        for dx: CGFloat in [-1.9, 0, 1.9] { berry(ctx, P(b.x + dx, b.y + 4.7), 1) }
    }

    /// A strawberry standing on its point's other end. `q` is half its width.
    static func berry(_ ctx: CGContext, _ b: CGPoint, _ q: CGFloat) {
        SpringFlora.blade(ctx, P(b.x, b.y - q * 0.2), P(b.x, b.y + q * 2), q * 1.9, RGBA(0xE0283A))
        for (dx, dy) in [(CGFloat(-0.3), CGFloat(0.6)), (0.3, 0.7), (0, 1.1)] { fillCircle(ctx, P(b.x + dx * q, b.y + dy * q), q * 0.09, RGBA(0xF8DC8A)) }
    }
}
