import AppKit
import QuartzCore
import CoreText

/// Shop windows at Easter. `rc` is the glass, already clipped to and painted with the light inside.
enum EasterWindows {

    private static let lit: EasterArt.Tint = EasterArt.indoors

    /// Returns false for the shops whose usual window will do.
    static func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        let x0 = rc.minX, y0 = rc.minY, w = rc.width, h = rc.height, floor = y0 + 0.6
        switch kind {
        case .gifts:                                                    // the chocolatier
            back(ctx, rc, RGBA(0xF3B7CC))
            shelf(ctx, rc, y0 + h * 0.56)
            var x = x0 + 4, i = r.int(0, 4)
            while x < rc.maxX - 3 {
                if i % 3 == 0 { foilEgg(ctx, P(x, y0 + h * 0.56), h * 0.3, EasterArt.pastels[i % 5]) }
                else { EasterArt.chocolateRabbit(ctx, P(x, y0 + h * 0.56), h * 0.32, ribbon: EasterArt.pastels[i % 5], flip: i % 2 == 0, dark: i % 4 == 1, tint: lit) }
                x += r.range(7, 8.6)
                i += 1
            }
            let big = x0 + w * r.range(0.35, 0.65)                      // the one everybody stops to look at
            x = x0 + 4.5
            while x < rc.maxX - 3.5 {
                if abs(x - big) > 8.5 {
                    if i % 2 == 0 { EasterArt.basket(ctx, P(x, floor), width: 8.4, eggs: (0..<6).map { EasterArt.coat($0 + i * 6, 3) }, ribbon: EasterArt.pastels[i % 5], tint: lit) }
                    else { EasterArt.chocolateRabbit(ctx, P(x, floor), h * 0.42, ribbon: EasterArt.pastels[(i + 1) % 5], flip: x > big, dark: i % 4 == 3, tint: lit) }
                }
                x += r.range(8.4, 10)
                i += 1
            }
            EasterArt.chocolateRabbit(ctx, P(big, floor), h * 0.74, ribbon: EasterArt.gold, flip: big > rc.midX, tint: lit)
        case .bakery:
            back(ctx, rc, RGBA(0xFBE0A0))
            for (i, sy) in [floor, y0 + h * 0.36, y0 + h * 0.67].enumerated() {
                if i > 0 { shelf(ctx, rc, sy) }
                var x = x0 + r.range(3.5, 5.5)
                while x < rc.maxX - 3.5 {
                    switch r.int(0, 5) {
                    case 0, 1:                                          // a dozen hot cross buns, on a tray
                        fillRect(ctx, R(x - 4.4, sy, 8.8, 0.5), lit(RGBA(0xD8DCE8)))
                        for (dx, dy) in [(CGFloat(-2.9), CGFloat(0.4)), (0, 0.4), (2.9, 0.4), (-1.5, 1.7), (1.4, 1.7)] { EasterArt.hotCrossBun(ctx, P(x + dx, sy + dy), 3.2, tint: lit) }
                    case 2: EasterArt.paska(ctx, P(x, sy), h * 0.27, tint: lit)
                    case 3: nestCake(ctx, P(x, sy), rng: &r)
                    case 4:                                             // chicks, in marzipan
                        for dx: CGFloat in [-2.3, 0.3, 2.9] { marzipan(ctx, P(x + dx, sy), 2.9) }
                    default: EasterArt.chocolateRabbit(ctx, P(x, sy), h * 0.26, ribbon: r.pick(EasterArt.pastels), flip: r.chance(0.5), tint: lit)
                    }
                    x += r.range(9, 11)
                }
            }
        case .fashion:                                                  // hats, hats and hats
            back(ctx, rc, RGBA(0xCDB8F0))
            let n = max(2, Int(w / 13.5))
            for i in 0..<n {
                let x = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n), tall = h * (i % 2 == 0 ? 0.56 : 0.36)
                strokeLine(ctx, [P(x, floor), P(x, floor + tall)], lit(RGBA(0xB88A4A)), 0.7)
                fillEllipse(ctx, R(x - 2.6, floor, 5.2, 1.1), lit(RGBA(0xB88A4A)))
                fillEllipse(ctx, R(x - 1.9, floor + tall - 2.6, 3.8, 5), lit(RGBA(0xF4E6D4)))
                if i % 2 == 1 { fill(ctx, QuackArt.smooth([P(x - 2.8, floor + tall - 2.4), P(x + 2.8, floor + tall - 2.4), P(x + 4.2, floor + tall * 0.25), P(x - 4.2, floor + tall * 0.25)]), EasterArt.pastels[(i + 1) % 5]) }
                EasterArt.bonnet(ctx, P(x, floor + tall + 0.8), r.range(11, 13), band: EasterArt.pastels[(i * 2 + n) % 5], tint: lit, rng: &r)
            }
        case .toys:
            back(ctx, rc, RGBA(0xB6DDF6))
            var x = x0 + 5, i = r.int(0, 3)
            while x < rc.maxX - 4 {
                switch i % 4 {
                case 0: plush(ctx, P(x, floor), h * 0.66, [EasterArt.pink, EasterArt.cream, EasterArt.sky][i / 4 % 3])
                case 1:                                                 // a chick on wheels, with a string
                    fillRect(ctx, R(x - 3.4, floor + 1.2, 6.8, 1), lit(EasterArt.coral))
                    for d: CGFloat in [-2.3, 2.3] { fillCircle(ctx, P(x + d, floor + 1), 1, lit(EasterArt.mint)) }
                    marzipan(ctx, P(x, floor + 2.2), 6.6)
                    strokeLine(ctx, [P(x + 3.4, floor + 1.7), P(x + 6, floor + 0.3)], lit(RGBA(0x8A5A3A)), 0.3)
                case 2: EasterArt.egg(ctx, P(x, floor + h * 0.25), h * 0.5, EasterArt.coat(&r), tint: lit); EasterArt.bow(ctx, P(x, floor + h * 0.25), 2.2, lit(r.pick(EasterArt.pastels)))
                default: ShopArt.teddy(ctx, P(x, floor), h * 0.2)
                }
                x += r.range(9, 11)
                i += 1
            }
        case .hockey:                                                   // every egg in town is trying out for goal
            guard r.chance(0.6) else { return false }
            back(ctx, rc, RGBA(0xC6DCF4))
            let jerseys: [(RGBA, RGBA)] = [(RGBA(0x1B4FB0), RGBA(0xF4F4F4)), (RGBA(0xF4F4F4), RGBA(0x1B4FB0))]
            let m = max(1, Int(w / 20))
            for i in 0..<m { ShopArt.jersey(ctx, P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(m), y0 + h * 0.72), 8.4, lit(jerseys[i % 2].0), lit(jerseys[i % 2].1)) }
            var x = x0 + 5.5, i = 0
            while x < rc.maxX - 4.5 {
                goalie(ctx, P(x, floor), h * 0.46, EasterArt.coat(i + Int(w), 33))
                x += r.range(11, 13)
                i += 1
            }
        case .tree:                                                     // a bit of everything
            back(ctx, rc, RGBA(0xBFE8CE))
            let left = r.chance(0.5), tx = x0 + w * (left ? 0.3 : 0.7)
            vaseTree(ctx, P(tx, floor), h * 0.94, rng: &r)
            var x = left ? tx + h * 0.4 : x0 + 5
            let end = left ? rc.maxX - 4 : tx - h * 0.4
            var i = r.int(0, 3)
            while x < end {
                switch i % 3 {
                case 0: EasterArt.basket(ctx, P(x, floor), width: 9.6, eggs: (0..<6).map { EasterArt.coat($0 + i * 7, 5) }, ribbon: EasterArt.pastels[i % 5], tint: lit)
                case 1: bigBowEgg(ctx, P(x, floor), h * 0.42, rng: &r)
                default: EasterArt.hyacinth(ctx, P(x, floor + 2.6), h * 0.42, r.pick([EasterArt.pink, EasterArt.lilac, EasterArt.sky]), tint: lit); EasterArt.flowerpot(ctx, P(x, floor), 4.6, 3.4, EasterArt.cream, tint: lit)
                }
                x += r.range(9, 11)
                i += 1
            }
        default: return false
        }
        // a garland of little eggs across the top of the glass
        eggGarland(ctx, from: P(x0, rc.maxY - 0.4), to: P(rc.maxX, rc.maxY - 0.4), sag: 2.4, span: 17, size: 3.4, seed: r.int(0, 500), tint: lit)
        if Env.season == .winter {
            drawGlow(ctx, at: P(x0, y0), radius: 7, color: .white, alpha: 0.4, additive: false)
            drawGlow(ctx, at: P(rc.maxX, y0), radius: 7, color: .white, alpha: 0.4, additive: false)
        }
        return true
    }

    /// Eggs threaded on a ribbon, in swags.
    static func eggGarland(_ ctx: CGContext, from a: CGPoint, to b: CGPoint, sag: CGFloat, span: CGFloat, size: CGFloat, seed: Int, tint: EasterArt.Tint) {
        let n = max(1, Int((hypot(b.x - a.x, b.y - a.y) / span).rounded()))
        for s in 0..<n {
            let p = lerp(a, b, CGFloat(s) / CGFloat(n)), q = lerp(a, b, CGFloat(s + 1) / CGFloat(n))
            func at(_ t: CGFloat) -> CGPoint { let m = lerp(p, q, t); return P(m.x, m.y - sag * 4 * t * (1 - t)) }
            strokeLine(ctx, (0...10).map { at(CGFloat($0) / 10) }, tint(EasterArt.leaf), size * 0.14)
            for (i, t) in [CGFloat(0.2), 0.5, 0.8].enumerated() { let c = at(t); EasterArt.egg(ctx, P(c.x, c.y - size * 0.42), size, EasterArt.coat(seed + s * 3 + i, 7), tint: tint) }
        }
    }

    /// Something for any window, standing on `b`: a branch in a vase hung with eggs, a great egg in a bow, or a rabbit in a ribbon.
    static func piece(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        switch r.int(0, 3) {
        case 0, 1: vaseTree(ctx, b, h, rng: &r)
        case 2: bigBowEgg(ctx, b, h * 0.8, rng: &r)
        default:
            let paths = EasterArt.sittingRabbit(b, h * 0.9, flip: r.chance(0.5)), c = r.pick([RGBA(0xFBF6F0), RGBA(0xD2A478), EasterArt.pink])
            EasterArt.soft(ctx, paths, lit(c.mix(.white, 0.4)), lit(c.scaled(0.8)))
            EasterArt.bow(ctx, P(b.x, b.y + h * 0.37), h * 0.07, lit(EasterArt.lilac))
        }
    }

    static func vaseTree(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        let vase = h * 0.24, twig = lit(RGBA(0x7A5040))
        ctx.setLineCap(.round)
        var tips: [CGPoint] = []
        for i in 0..<5 {
            let a = CGFloat.pi / 2 + (CGFloat(i) - 2) * 0.3 + r.range(-0.05, 0.05), len = h * r.range(0.6, 0.74) * (1 - 0.07 * abs(CGFloat(i) - 2))
            let root = P(b.x, b.y + vase * 0.9), end = P(root.x + cos(a) * len, root.y + sin(a) * len), mid = lerp(root, end, 0.52)
            strokeLine(ctx, [root, mid, end], twig, h * 0.022)
            tips.append(end)
            for s: CGFloat in [-1, 1] {
                let q = P(mid.x + cos(a + s * 0.62) * len * 0.34, mid.y + sin(a + s * 0.62) * len * 0.34)
                strokeLine(ctx, [mid, q], twig, h * 0.016)
                if i % 2 == (s > 0 ? 0 : 1) { tips.append(q) }
                for t: CGFloat in [0.4, 0.8] { fillCircle(ctx, lerp(mid, q, t), h * 0.016, lit(RGBA(0xA4D46A))) }
            }
            for t: CGFloat in [0.66, 0.84] { fillCircle(ctx, lerp(root, end, t), h * 0.018, lit(RGBA(0xA4D46A))) }
        }
        ctx.setLineCap(.butt)
        for t in tips {
            strokeLine(ctx, [t, P(t.x, t.y - h * 0.04)], lit(EasterArt.cream), h * 0.01)
            EasterArt.egg(ctx, P(t.x, t.y - h * 0.1), h * 0.135, EasterArt.coat(&r), tint: lit)
        }
        EasterArt.fill(ctx, QuackArt.smooth([P(b.x - h * 0.08, b.y), P(b.x - h * 0.13, b.y + vase * 0.5), P(b.x - h * 0.06, b.y + vase), P(b.x + h * 0.06, b.y + vase), P(b.x + h * 0.13, b.y + vase * 0.5), P(b.x + h * 0.08, b.y)]), lit(r.pick(EasterArt.pastels)))
        fillRect(ctx, R(b.x - h * 0.115, b.y + vase * 0.4, h * 0.23, vase * 0.14), lit(EasterArt.cream))
    }

    private static func bigBowEgg(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        EasterArt.egg(ctx, P(b.x, b.y + h * 0.5), h, EasterArt.coat(&r), tint: lit)
        let c = lit(r.pick([EasterArt.pink, EasterArt.butter, EasterArt.lilac, EasterArt.sky]))
        strokeLine(ctx, [P(b.x - h * 0.37, b.y + h * 0.5), P(b.x, b.y + h * 0.43), P(b.x + h * 0.37, b.y + h * 0.5)], c, h * 0.06)
        EasterArt.bow(ctx, P(b.x, b.y + h * 0.44), h * 0.15, c)
    }

    private static func back(_ ctx: CGContext, _ rc: CGRect, _ c: RGBA) {
        vGradient(ctx, rc, [(0, lit(c).with(0.62)), (1, lit(c).with(0.3))])
    }
    private static func shelf(_ ctx: CGContext, _ rc: CGRect, _ y: CGFloat) { fillRect(ctx, R(rc.minX, y - 0.8, rc.width, 0.8), lit(RGBA(0xFFFDF8))); fillRect(ctx, R(rc.minX, y - 1.1, rc.width, 0.35), lit(RGBA(0xB08AA8)).with(0.7)) }
    private static func fill(_ ctx: CGContext, _ p: CGPath, _ c: RGBA) { EasterArt.fill(ctx, p, lit(c)) }

    /// An egg wrapped in foil, the ends gathered at the top.
    private static func foilEgg(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        EasterArt.egg(ctx, P(b.x, b.y + h * 0.42), h * 0.84, EasterArt.Coat(look: .diamonds, base: c, a: c.mix(.white, 0.7), b: c.scaled(0.8)), tint: lit)
        fillPoly(ctx, [P(b.x, b.y + h * 0.78), P(b.x - h * 0.13, b.y + h), P(b.x, b.y + h * 0.94), P(b.x + h * 0.13, b.y + h)], lit(c.mix(.white, 0.35)))
        fillRect(ctx, R(b.x - h * 0.07, b.y + h * 0.77, h * 0.14, h * 0.05), lit(EasterArt.gold))
    }

    private static func marzipan(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        fillEllipse(ctx, R(b.x - h * 0.44, b.y, h * 0.88, h * 0.62), lit(EasterFolk.chickBottom))
        fillCircle(ctx, P(b.x + h * 0.12, b.y + h * 0.7), h * 0.3, lit(EasterFolk.chickTop))
        fillPoly(ctx, [P(b.x + h * 0.38, b.y + h * 0.78), P(b.x + h * 0.62, b.y + h * 0.66), P(b.x + h * 0.38, b.y + h * 0.58)], lit(EasterFolk.beak))
        fillCircle(ctx, P(b.x + h * 0.2, b.y + h * 0.76), h * 0.055, lit(RGBA(0x14101E)))
    }

    private static func nestCake(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        strokeLine(ctx, [b, P(b.x, b.y + 1.6)], lit(RGBA(0xD8DCE8)), 0.6)
        fillRect(ctx, R(b.x - 3.8, b.y + 1.6, 7.6, 0.6), lit(RGBA(0xF0F2F8)))
        fillRound(ctx, R(b.x - 3.2, b.y + 2.2, 6.4, 3), 0.8, lit(r.pick([EasterArt.pink, EasterArt.butter, EasterArt.chocolate])))
        fillRound(ctx, R(b.x - 3.3, b.y + 4.3, 6.6, 1.2), 0.6, lit(EasterArt.cream))
        fillEllipse(ctx, R(b.x - 2.6, b.y + 4.9, 5.2, 1.6), lit(RGBA(0x8A5A34)))
        for (i, dx) in [CGFloat(-1.3), 0, 1.3].enumerated() { EasterArt.egg(ctx, P(b.x + dx, b.y + 6.5), 2, EasterArt.Coat(look: .spots, base: EasterArt.pastels[(i * 2 + 2) % 5], a: EasterArt.cream, b: EasterArt.cream), tint: lit) }
    }

    /// A soft rabbit, sitting with its feet out.
    private static func plush(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        let pale = lit(c.mix(.white, 0.6)), body = lit(c), s = h * 0.3
        for d: CGFloat in [-1, 1] {
            EasterArt.fill(ctx, QuackArt.ellipse(P(b.x + d * s * 0.34, b.y + h * 0.8), s * 0.2, h * 0.2, rot: d * -0.2), body)
            EasterArt.fill(ctx, QuackArt.ellipse(P(b.x + d * s * 0.34, b.y + h * 0.79), s * 0.09, h * 0.14, rot: d * -0.2), pale)
            fillCircle(ctx, P(b.x + d * s * 0.66, b.y + s * 0.3), s * 0.36, body)
            fillCircle(ctx, P(b.x + d * s * 0.66, b.y + s * 0.28), s * 0.2, pale)
            EasterArt.fill(ctx, QuackArt.ellipse(P(b.x + d * s * 0.68, b.y + h * 0.3), s * 0.2, s * 0.44, rot: d * 0.5), body)
        }
        fillEllipse(ctx, R(b.x - s * 0.6, b.y, s * 1.2, h * 0.44), body)
        fillEllipse(ctx, R(b.x - s * 0.34, b.y + h * 0.05, s * 0.68, h * 0.28), pale)
        fillCircle(ctx, P(b.x, b.y + h * 0.53), s * 0.56, body)
        fillEllipse(ctx, R(b.x - s * 0.28, b.y + h * 0.42, s * 0.56, s * 0.4), pale)
        for d: CGFloat in [-1, 1] { fillCircle(ctx, P(b.x + d * s * 0.22, b.y + h * 0.56), s * 0.07, lit(RGBA(0x1A1020))) }
        fillCircle(ctx, P(b.x, b.y + h * 0.5), s * 0.07, lit(RGBA(0xE0588C)))
        EasterArt.bow(ctx, P(b.x, b.y + h * 0.39), s * 0.3, lit(EasterArt.lilac))
    }

    /// An egg in a goalie's mask, ready for anything.
    private static func goalie(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ coat: EasterArt.Coat) {
        EasterArt.egg(ctx, P(b.x, b.y + h * 0.5), h, coat, tint: lit)
        let m = QuackArt.smooth([P(b.x - h * 0.27, b.y + h * 0.66), P(b.x - h * 0.2, b.y + h * 0.9), P(b.x, b.y + h * 0.98), P(b.x + h * 0.2, b.y + h * 0.9), P(b.x + h * 0.27, b.y + h * 0.66), P(b.x + h * 0.17, b.y + h * 0.42), P(b.x, b.y + h * 0.34), P(b.x - h * 0.17, b.y + h * 0.42)])
        EasterArt.fill(ctx, m, lit(RGBA(0xF8F8FC)))
        for d: CGFloat in [-1, 1] { fillEllipse(ctx, R(b.x + d * h * 0.11 - h * 0.07, b.y + h * 0.62, h * 0.14, h * 0.1), lit(RGBA(0x181424))) }
        for dx: CGFloat in [-0.08, 0, 0.08] { fillRect(ctx, R(b.x + dx * h - h * 0.014, b.y + h * 0.43, h * 0.028, h * 0.12), lit(RGBA(0x181424))) }
        fillPoly(ctx, mapleLeaf(P(b.x, b.y + h * 0.76), h * 0.17), lit(RGBA(0xE0353F)))
        strokeLine(ctx, [P(b.x + h * 0.44, b.y + h * 0.02), P(b.x + h * 0.52, b.y + h * 0.8)], lit(RGBA(0xD8B078)), h * 0.05)
        strokeLine(ctx, [P(b.x + h * 0.45, b.y + h * 0.06), P(b.x + h * 0.2, b.y + h * 0.03)], lit(RGBA(0x24202E)), h * 0.07)
    }
}
