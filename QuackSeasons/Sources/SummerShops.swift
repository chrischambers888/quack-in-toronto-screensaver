import AppKit
import QuartzCore
import CoreText

/// Shop windows with their summer stock in. Each window is about 26 units high and 25 to 75 wide.
enum SummerShops {

    static let extra: [ShopArt.Shop] = [
        .init(name: "KENSINGTON CONES", kind: .bakery, font: "Rockwell-Bold"), .init(name: "BEACHES SWIMWEAR", kind: .fashion, font: "Futura-Medium"),
        .init(name: "WARD'S ISLAND GELATO", kind: .bakery, font: "Didot-Bold"), .init(name: "SAND & SUNDRY", kind: .tree, font: "AmericanTypewriter-Bold"),
        .init(name: "The Kite Loft", kind: .toys, font: "SnellRoundhand-Black"),
    ]

    /// Draws the window for `kind`, or returns false to leave it as it usually is.
    static func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        var known = true
        SummerArt.plainly {
            switch kind {
            case .fashion: swimwear(ctx, rc, rng: &r)
            case .bakery: cones(ctx, rc, rng: &r)
            case .toys: toys(ctx, rc, rng: &r)
            case .tree: garden(ctx, rc, rng: &r)
            case .gifts: lanterns(ctx, rc, rng: &r)
            default: known = false
            }
        }
        return known
    }

    private static func back(_ ctx: CGContext, _ rc: CGRect, _ hex: UInt32, _ a: CGFloat = 0.3) {
        fillRect(ctx, R(rc.minX, rc.minY + rc.height * 0.5, rc.width, rc.height * 0.5), RGBA(hex, a))
    }

    // MARK: -

    private static func swimwear(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        back(ctx, rc, 0x3AB8C8, 0.34)
        fillRect(ctx, R(rc.minX, rc.minY, rc.width, 1.8), RGBA(0xF4DCA8))      // sand on the floor
        let n = max(2, Int(rc.width / 12.5))
        var last = -1
        for i in 0..<n {
            let x = rc.minX + rc.width * (CGFloat(i) + 0.5) / CGFloat(n), y = rc.minY + 0.8
            var what = r.int(0, 3)
            if what == last { what = (what + 1) % 4 }
            last = what
            switch what {
            case 0, 1: dummy(ctx, P(x, y), rc.height * 0.88, dress: what == 0, rng: &r)
            case 2:                                                         // swimming rings on a peg
                for (k, h) in [UInt32(0xF0444E), 0xFFC928, 0x2A9AE0].enumerated() {
                    let q = P(x + (k == 1 ? 1.2 : -0.6), y + 4.4 + CGFloat(k) * 6.6)
                    ctx.setLineWidth(2.5)
                    ctx.setStrokeColor(RGBA(h).cg)
                    ctx.strokeEllipse(in: R(q.x - 3.1, q.y - 3.1, 6.2, 6.2))
                    for s in 0..<4 {
                        let a = CGFloat(s) / 4 * 2 * .pi + 0.4
                        strokeLine(ctx, [P(q.x + cos(a) * 2, q.y + sin(a) * 2), P(q.x + cos(a) * 4.2, q.y + sin(a) * 4.2)], RGBA(0xFFFFFF), 1.1)
                    }
                }
            default:                                                        // straw hats on a stand, a pile of towels
                strokeLine(ctx, [P(x, y + 7), P(x, y + 20)], RGBA(0x6A4426), 0.6)
                for k in 0..<2 {
                    let hy = y + 12.6 + CGFloat(k) * 6.4
                    fillEllipse(ctx, R(x - 4.4, hy - 1, 8.8, 2.2), RGBA(0xE8C478))
                    fillRound(ctx, R(x - 2.2, hy - 0.1, 4.4, 3.2), 1.4, RGBA(0xF0D08A))
                    fillRect(ctx, R(x - 2.2, hy, 4.4, 0.9), RGBA([0xE8404A, 0x2A78C8][k]))
                }
                for k in 0..<4 { fillRound(ctx, R(x - 4, y + CGFloat(k) * 1.7, 8, 1.6), 0.7, RGBA([0xFF8AB0, 0xFFFFFF, 0x3AB8C8, 0xFFD23C][k])) }
            }
        }
    }

    private static func dummy(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, dress: Bool, rng r: inout RNG) {
        let u = h / 20, wood = RGBA(0xE8C8A0), hue = RGBA(r.pick([0xF0444E, 0x2AA8C8, 0xFF8A3C, 0x3E9A5A, 0xF06AA8])), pale = RGBA(0xFFF6E8)
        fillEllipse(ctx, R(b.x - 2.2 * u, b.y, 4.4 * u, 0.8 * u), RGBA(0x6A4426))
        strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 6 * u)], RGBA(0x6A4426), 0.55)
        for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * 2.1 * u, b.y + 13 * u), P(b.x + s * 3.2 * u, b.y + 8.4 * u)], wood, 1.1 * u) }
        if dress {
            let shape = [P(b.x - 4 * u, b.y + 4 * u), P(b.x + 4 * u, b.y + 4 * u), P(b.x + 1.5 * u, b.y + 10 * u), P(b.x + 2.1 * u, b.y + 13.4 * u), P(b.x - 2.1 * u, b.y + 13.4 * u), P(b.x - 1.5 * u, b.y + 10 * u)]
            fillPoly(ctx, shape, hue)
            clipped(ctx, to: shape) { for _ in 0..<14 { fillCircle(ctx, P(b.x + r.range(-4, 4) * u, b.y + r.range(4, 13) * u), 0.42 * u, pale) } }
            fillRect(ctx, R(b.x - 1.6 * u, b.y + 9.6 * u, 3.2 * u, 0.8 * u), pale)
        } else {
            fillRect(ctx, R(b.x - 2.1 * u, b.y + 9 * u, 4.2 * u, 4.6 * u), pale)
            for k in 0..<3 { fillRect(ctx, R(b.x - 2.1 * u, b.y + (9.5 + CGFloat(k) * 1.5) * u, 4.2 * u, 0.7 * u), hue) }
            fillPoly(ctx, [P(b.x - 2.5 * u, b.y + 5.4 * u), P(b.x - 0.3 * u, b.y + 5.4 * u), P(b.x, b.y + 7 * u), P(b.x + 0.3 * u, b.y + 5.4 * u), P(b.x + 2.5 * u, b.y + 5.4 * u), P(b.x + 2.1 * u, b.y + 9.2 * u), P(b.x - 2.1 * u, b.y + 9.2 * u)], hue.scaled(0.85))
        }
        fillEllipse(ctx, R(b.x - 1.4 * u, b.y + 13.9 * u, 2.8 * u, 3.3 * u), wood)
        fillRect(ctx, R(b.x - 1.4 * u, b.y + 15.3 * u, 2.8 * u, 0.7 * u), RGBA(0x16161E))           // dark glasses
        fillEllipse(ctx, R(b.x - 3.4 * u, b.y + 16.3 * u, 6.8 * u, 1.3 * u), RGBA(0xF0D08A))
        fillRound(ctx, R(b.x - 1.7 * u, b.y + 16.8 * u, 3.4 * u, 2.3 * u), 1 * u, RGBA(0xF0D08A))
        fillRect(ctx, R(b.x - 1.7 * u, b.y + 16.9 * u, 3.4 * u, 0.7 * u), hue)
    }

    /// Tarts and pies on the shelves, tubs of ice cream along the front, and a cone the size of a child.
    private static func cones(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        back(ctx, rc, 0xFF9AB8, 0.26)
        let flavours: [UInt32] = [0xFF9AB8, 0xFFF2D0, 0x8ED8B0, 0x8A5A3A, 0xFFD25A, 0xB898E8, 0xF0606A]
        let bigLeft = r.chance(0.5), bigX = bigLeft ? rc.minX + 6.5 : rc.maxX - 6.5
        for shelf in [0.42, 0.7] as [CGFloat] {
            let sy = rc.minY + rc.height * shelf
            fillRect(ctx, R(rc.minX, sy - 0.8, rc.width, 0.8), RGBA(0x8A5A34, 0.85))
            var x = rc.minX + r.range(3, 5)
            while x < rc.maxX - 3 {
                switch r.int(0, 3) {
                case 0: ShopArt.cake(ctx, P(x, sy), rng: &r)
                case 1:                                                     // a peach pie
                    fillPoly(ctx, [P(x - 2.6, sy), P(x + 2.6, sy), P(x + 3.3, sy + 1.6), P(x - 3.3, sy + 1.6)], RGBA(0xC8D0D8))
                    fillEllipse(ctx, R(x - 3.5, sy + 1, 7, 2.5), RGBA(0xE0A050))
                    for k in 0..<3 { strokeLine(ctx, [P(x - 1.8 + CGFloat(k) * 1.6, sy + 1.4), P(x - 1 + CGFloat(k) * 1.6, sy + 3.2)], RGBA(0xF8D088), 0.5) }
                case 2:                                                     // a berry tart
                    fillRound(ctx, R(x - 2.8, sy, 5.6, 1.7), 0.5, RGBA(0xD8984A))
                    for k in 0..<5 { fillCircle(ctx, P(x - 2 + CGFloat(k), sy + 2 + (k % 2 == 0 ? 0.3 : 0)), 0.72, RGBA(k % 2 == 0 ? 0xE8243A : 0x4A4AB0)) }
                default:                                                    // a sundae
                    fillPoly(ctx, [P(x - 0.5, sy + 1), P(x + 0.5, sy + 1), P(x + 1.9, sy + 4), P(x - 1.9, sy + 4)], RGBA(0xD8F0F8, 0.9))
                    fillRect(ctx, R(x - 1.2, sy, 2.4, 0.6), RGBA(0xD8F0F8))
                    fillCircle(ctx, P(x - 0.8, sy + 4.4), 1.2, RGBA(r.pick(flavours)))
                    fillCircle(ctx, P(x + 0.8, sy + 4.4), 1.2, RGBA(r.pick(flavours)))
                    fillCircle(ctx, P(x, sy + 6), 0.6, RGBA(0xE8243A))
                }
                x += r.range(7.5, 9.5)
            }
        }
        // the counter: a row of tubs, each with its scoop
        fillRect(ctx, R(rc.minX, rc.minY, rc.width, 4.6), RGBA(0xF4F6F8))
        fillRect(ctx, R(rc.minX, rc.minY + 1, rc.width, 1.2), RGBA(0xFF8AA8))
        var x = rc.minX + 1, i = r.int(0, 6)
        while x < rc.maxX - 4 {
            fillRound(ctx, R(x, rc.minY + 4, 5, 2.2), 0.5, RGBA(0xB8C4CC))
            fillEllipse(ctx, R(x + 0.3, rc.minY + 4.7, 4.4, 3), RGBA(flavours[i % flavours.count]))
            fillEllipse(ctx, R(x + 0.9, rc.minY + 6.3, 1.7, 0.8), RGBA(0xFFFFFF, 0.6))
            x += 5.7
            i += 1
        }
        if rc.width > 24 { SummerArt.cone(ctx, P(bigX, rc.minY + 1), height: 23, scoops: [flavours[i % 7], flavours[(i + 2) % 7]]) }
    }

    private static func toys(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        back(ctx, rc, 0x4AB0F0, 0.32)
        let kites = max(1, Int(rc.width / 20))                              // kites hang from the ceiling
        for i in 0..<kites {
            let p = P(rc.minX + rc.width * (CGFloat(i) + r.range(0.35, 0.65)) / CGFloat(kites), rc.maxY - 6.8), s = r.range(4.2, 5)
            kite(ctx, p, s, r.int(0, 2), tilt: r.range(-0.3, 0.3))
        }
        var x = rc.minX + 4.5, i = r.int(0, 4)
        while x < rc.maxX - 4 {
            let y = rc.minY + 0.6
            switch i % 5 {
            case 0: SummerArt.beachBall(ctx, P(x, y + 4), 4, daylit: false)
            case 1: pail(ctx, P(x, y), 6.6, r.pick([0xF0444E, 0x2A9AE0]))
            case 2: rubberDuck(ctx, P(x, y), 6)
            case 3: ShopArt.teddy(ctx, P(x, y), 4.8)
            default:
                fillRect(ctx, R(x - 0.3, y, 0.6, 8), RGBA(0xE8D8B8))
                pinwheel(ctx, P(x, y + 8.4), 3.4, turn: r.unit())
            }
            x += r.range(8.5, 10.5)
            i += 1
        }
    }

    private static func garden(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        back(ctx, rc, 0x8ED070, 0.3)
        fillRect(ctx, R(rc.minX, rc.minY, rc.width, 1.6), RGBA(0x5AA850))
        var x = rc.minX + 6, i = r.int(0, 4)
        while x < rc.maxX - 4.5 {
            let b = P(x, rc.minY + 1)
            switch i % 5 {
            case 0: SummerArt.sunflowerVase(ctx, b, height: 20, rng: &r); x += 1.5
            case 1: flamingo(ctx, b, 16)
            case 2:                                                         // a watering can
                let can = RGBA(r.pick([0x2AA8A8, 0xF0A030]))
                fillRound(ctx, R(b.x - 3, b.y, 6, 5.6), 0.8, can)
                strokeLine(ctx, [P(b.x + 2.6, b.y + 1.6), P(b.x + 6, b.y + 6.4)], can.scaled(0.85), 1.1)
                strokeLine(ctx, [P(b.x + 5, b.y + 6.9), P(b.x + 7, b.y + 5.8)], can, 1.2)
                strokeLine(ctx, [P(b.x - 2.8, b.y + 1.4), P(b.x - 5.2, b.y + 3.6), P(b.x - 3.4, b.y + 7.6), P(b.x + 1, b.y + 6)], can.scaled(0.8), 0.9)
            case 3: gnome(ctx, b, 12)
            default:                                                        // a parasol, furled
                strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 20)], RGBA(0x8A6238), 0.8)
                fillPoly(ctx, [P(b.x - 0.4, b.y + 19.6), P(b.x + 0.4, b.y + 19.6), P(b.x + 2.2, b.y + 8), P(b.x - 2.2, b.y + 8)], RGBA(0xF0444E))
                fillPoly(ctx, [P(b.x - 0.2, b.y + 19.6), P(b.x + 0.2, b.y + 19.6), P(b.x + 0.7, b.y + 8), P(b.x - 0.7, b.y + 8)], RGBA(0xFFF6E8))
            }
            x += r.range(10, 12)
            i += 1
        }
    }

    private static func lanterns(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        back(ctx, rc, 0xFF8A6A, 0.22)
        let hues: [UInt32] = [0xFF6A7A, 0xFFC23C, 0x3AC0B8, 0xB88AF0, 0xFFF2DC]
        let n = max(3, Int(rc.width / 8))
        for i in 0..<n {
            let x = rc.minX + rc.width * (CGFloat(i) + 0.5) / CGFloat(n), rad = r.range(2.3, 3.5), y = rc.maxY - r.range(2, 6) - rad
            let hue = RGBA(hues[(i * 2 + Int(r.next() % 2)) % hues.count])
            strokeLine(ctx, [P(x, rc.maxY), P(x, y)], RGBA(0x4A2A14), 0.3)
            drawGlow(ctx, at: P(x, y), radius: rad * 2.2, color: hue, alpha: 0.7)
            fillEllipse(ctx, R(x - rad, y - rad * 0.9, rad * 2, rad * 1.8), hue)
            for k in -1...1 { fillRect(ctx, R(x - rad * 0.96 + abs(CGFloat(k)) * rad * 0.14, y + CGFloat(k) * rad * 0.44, (rad * 0.96 - abs(CGFloat(k)) * rad * 0.14) * 2, 0.3), RGBA(0x4A2A14, 0.28)) }
            fillEllipse(ctx, R(x - rad * 0.5, y - rad * 0.1, rad * 0.6, rad * 0.8), RGBA(0xFFFFFF, 0.5))
        }
        var x = rc.minX + 4, i = r.int(0, 2)
        while x < rc.maxX - 4 {
            let y = rc.minY + 0.6
            switch i % 3 {
            case 0:                                                         // postcards on a rack
                fillRect(ctx, R(x - 0.3, y, 0.6, 11), RGBA(0x6A4426))
                for k in 0..<6 { fillRect(ctx, R(x - 2.9 + CGFloat(k % 2) * 3, y + 2 + CGFloat(k / 2) * 3, 2.7, 2), RGBA([0x4AA8E8, 0xFFB84A, 0x5AB868, 0xF0707A, 0xFFF2DC, 0x8A7AE0][k])) }
            case 1: ShopArt.gifts(ctx, x - 3, x + 5, y, rng: &r)
            default:
                for k in 0..<3 {
                    fillRect(ctx, R(x - 2.4 + CGFloat(k) * 2.4, y, 0.5, 6 + CGFloat(k % 2) * 2), RGBA(0xE8D8B8))
                    pinwheel(ctx, P(x - 2.2 + CGFloat(k) * 2.4, y + 6.4 + CGFloat(k % 2) * 2), 2.4, turn: CGFloat(k) * 0.3)
                }
            }
            x += r.range(10, 12)
            i += 1
        }
    }

    // MARK: - Things on the shelves

    static func kite(_ ctx: CGContext, _ p: CGPoint, _ s: CGFloat, _ look: Int, tilt: CGFloat) {
        let pair: [[UInt32]] = [[0xF0444E, 0xFFD23C], [0x2A9AE0, 0xFFFFFF], [0xF06AA8, 0x3AC0B8]]
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.rotate(by: tilt)
        let top = P(0, s), left = P(-s * 0.72, s * 0.2), right = P(s * 0.72, s * 0.2), foot = P(0, -s * 1.1), mid = P(0, s * 0.2)
        fillPoly(ctx, [top, left, mid], RGBA(pair[look][0]))
        fillPoly(ctx, [top, right, mid], RGBA(pair[look][1]))
        fillPoly(ctx, [foot, left, mid], RGBA(pair[look][1]))
        fillPoly(ctx, [foot, right, mid], RGBA(pair[look][0]).scaled(0.9))
        strokeLine(ctx, [foot, P(s * 0.3, -s * 1.5), P(-s * 0.2, -s * 1.9), P(s * 0.2, -s * 2.3)], RGBA(0x4A2A14, 0.8), 0.3)
        for (k, q) in [P(s * 0.3, -s * 1.5), P(-s * 0.2, -s * 1.9), P(s * 0.2, -s * 2.3)].enumerated() {
            fillPoly(ctx, [q, P(q.x - s * 0.2, q.y + s * 0.13), P(q.x - s * 0.2, q.y - s * 0.13)], RGBA(pair[look][k % 2]))
            fillPoly(ctx, [q, P(q.x + s * 0.2, q.y + s * 0.13), P(q.x + s * 0.2, q.y - s * 0.13)], RGBA(pair[look][k % 2]))
        }
        ctx.restoreGState()
    }

    static func pail(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ hex: UInt32) {
        let w = h * 0.52
        strokeLine(ctx, [P(b.x + w * 0.3, b.y + h * 0.5), P(b.x + w * 1.3, b.y + h * 1.5)], RGBA(0xFFC928), h * 0.13)           // the spade
        fillRound(ctx, R(b.x + w * 1.1, b.y + h * 1.4, h * 0.34, h * 0.2), h * 0.06, RGBA(0xFFC928))
        fillPoly(ctx, [P(b.x - w, b.y + h), P(b.x + w, b.y + h), P(b.x + w * 0.72, b.y), P(b.x - w * 0.72, b.y)], RGBA(hex))
        fillRect(ctx, R(b.x - w * 1.08, b.y + h * 0.9, w * 2.16, h * 0.15), RGBA(hex).scaled(1.15))
        fillPoly(ctx, starPoints(P(b.x, b.y + h * 0.45), h * 0.24, h * 0.1), RGBA(0xFFFFFF, 0.95))
        ctx.setStrokeColor(RGBA(0xFFFFFF, 0.9).cg)
        ctx.setLineWidth(h * 0.07)
        ctx.addArc(center: P(b.x, b.y + h * 0.96), radius: w * 0.94, startAngle: 0.2, endAngle: .pi - 0.2, clockwise: false)
        ctx.strokePath()
    }

    static func rubberDuck(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat) {
        let y = RGBA(0xFFD23C)
        fillEllipse(ctx, R(b.x - s * 0.7, b.y, s * 1.4, s * 0.8), y)
        fillPoly(ctx, [P(b.x - s * 0.6, b.y + s * 0.5), P(b.x - s * 0.92, b.y + s * 0.95), P(b.x - s * 0.2, b.y + s * 0.74)], y)
        fillCircle(ctx, P(b.x + s * 0.32, b.y + s * 1.0), s * 0.4, y)
        fillPoly(ctx, [P(b.x + s * 0.62, b.y + s * 1.1), P(b.x + s * 1.06, b.y + s * 0.92), P(b.x + s * 0.62, b.y + s * 0.8)], RGBA(0xFF7A2A))
        fillCircle(ctx, P(b.x + s * 0.42, b.y + s * 1.12), s * 0.08, RGBA(0x0A0A12))
        fillEllipse(ctx, R(b.x - s * 0.4, b.y + s * 0.3, s * 0.7, s * 0.3), RGBA(0xF0B020))
    }

    static func pinwheel(_ ctx: CGContext, _ p: CGPoint, _ s: CGFloat, turn: CGFloat) {
        let hues: [UInt32] = [0xF0444E, 0xFFD23C, 0x2A9AE0, 0x3AC08A]
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.rotate(by: turn * .pi)
        for h in hues {
            fillPoly(ctx, [.zero, P(s, 0), P(s * 0.62, s * 0.62)], RGBA(h))
            fillPoly(ctx, [.zero, P(s * 0.62, s * 0.62), P(s * 0.12, s * 0.5)], RGBA(h).scaled(0.75))
            ctx.rotate(by: .pi / 2)
        }
        fillCircle(ctx, .zero, s * 0.14, RGBA(0xFFFFFF))
        ctx.restoreGState()
    }

    /// The plastic kind.
    static func flamingo(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let pink = RGBA(0xFF6AA0)
        for dx: CGFloat in [-0.04, 0.06] { strokeLine(ctx, [P(b.x + dx * h, b.y), P(b.x + dx * h, b.y + h * 0.46)], RGBA(0xD8DCE4), h * 0.025) }
        fillEllipse(ctx, R(b.x - h * 0.24, b.y + h * 0.4, h * 0.42, h * 0.24), pink)
        fillPoly(ctx, [P(b.x - h * 0.16, b.y + h * 0.56), P(b.x - h * 0.34, b.y + h * 0.5), P(b.x - h * 0.16, b.y + h * 0.42)], pink.scaled(0.86))
        ctx.addPath(QuackArt.smooth([P(b.x + h * 0.12, b.y + h * 0.52), P(b.x + h * 0.24, b.y + h * 0.66), P(b.x + h * 0.14, b.y + h * 0.8), P(b.x + h * 0.2, b.y + h * 0.95), P(b.x + h * 0.3, b.y + h * 0.9)], closed: false))
        ctx.setStrokeColor(pink.cg)
        ctx.setLineWidth(h * 0.07)
        ctx.setLineCap(.round)
        ctx.strokePath()
        ctx.setLineCap(.butt)
        fillPoly(ctx, [P(b.x + h * 0.29, b.y + h * 0.94), P(b.x + h * 0.4, b.y + h * 0.8), P(b.x + h * 0.27, b.y + h * 0.86)], RGBA(0x1A1416))
    }

    static func gnome(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        fillRound(ctx, R(b.x - h * 0.24, b.y, h * 0.48, h * 0.44), h * 0.12, RGBA(0x2A6AC0))
        fillRect(ctx, R(b.x - h * 0.24, b.y + h * 0.14, h * 0.48, h * 0.06), RGBA(0x3A2414))
        fillCircle(ctx, P(b.x, b.y + h * 0.52), h * 0.14, RGBA(0xF0C4A0))
        fillPoly(ctx, [P(b.x - h * 0.17, b.y + h * 0.5), P(b.x + h * 0.17, b.y + h * 0.5), P(b.x, b.y + h * 0.2)], RGBA(0xFFFFFF))
        fillPoly(ctx, [P(b.x - h * 0.18, b.y + h * 0.58), P(b.x + h * 0.18, b.y + h * 0.58), P(b.x + h * 0.03, b.y + h)], RGBA(0xE0303A))
    }
}
