import AppKit
import QuartzCore

// What Quack wears and carries at Easter. Hinges are as `Wear` and `Carry` describe them.

extension Wear {

    /// Rabbit's ears on a band, one of them past caring.
    static let easterEars = Wear("easterEars", .hat) { v, s in
        QuackArt.part(R(-17, -4, 35, 26), scale: s) { ctx in
            let side = v == .side
            let up = side ? QuackArt.ellipse(P(-3.0, 9.8), 3.0, 9.4, rot: 0.24) : QuackArt.ellipse(P(-5.4, 9.8), 3.3, 9.4, rot: 0.14)
            let over = side ? QuackArt.smooth([P(0.4, 1.4), P(1.0, 7.4), P(4.2, 12.4), P(8.6, 12.6), P(12.6, 7.8), P(13.4, 3.4), P(10.8, 2.8), P(8, 6.6), P(6.2, 7.0), P(4.8, 1.2)])
                            : QuackArt.smooth([P(3.2, 1.6), P(3.4, 8), P(6.4, 13.2), P(10.8, 13.2), P(15.0, 8.2), P(16, 3), P(13.2, 2.2), P(10.4, 6.6), P(8.8, 7), P(8.0, 1)])
            let band = QuackArt.smooth([P(-9.6, -2.6), P(-7.6, 0.8), P(0, 2.5), P(7.6, 1.2), P(9.8, -2.2), P(8.4, -2.4), P(0, 0.5), P(-8.2, -2.8)])
            QuackArt.outline(ctx, [up, over, band], width: 0.55)
            let top = RGBA(0xFFFCF8), low = RGBA(0xDCD0DC)
            QuackArt.cloth(ctx, [over], box: R(3, 1, 14, 13), top: top, bottom: low, seed: 341) {
                guard v != .back else { return }
                let inner = side ? [P(2.6, 3), P(2.9, 7.6), P(5.2, 10.8), P(7.6, 10.4), P(5.4, 8.2), P(3.9, 3)] : [P(5, 3), P(5.3, 8), P(7.6, 11.4), P(10, 11), P(7.6, 8.4), P(6.5, 3)]
                EasterArt.fill(ctx, QuackArt.smooth(inner), EasterFolk.blush)
            }
            QuackArt.cloth(ctx, [up], box: R(-9, 0, 8, 20), top: top, bottom: low, seed: 342) {
                guard v != .back else { return }
                EasterArt.fill(ctx, side ? QuackArt.ellipse(P(-2.8, 9.4), 1.4, 6.8, rot: 0.24) : QuackArt.ellipse(P(-5.3, 9.4), 1.6, 6.8, rot: 0.14), EasterFolk.blush)
            }
            EasterArt.soft(ctx, [band], EasterArt.pink.mix(.white, 0.25), EasterArt.pink.scaled(0.85))
        }
    }

    /// Mrs. Bonnet's best.
    static let easterBonnet = Wear("easterBonnet", .hat) { v, s in
        QuackArt.part(R(-18, -6, 36, 22), scale: s) { ctx in
            var r = RNG(v == .side ? 77 : 78)
            EasterArt.bonnet(ctx, P(v == .front ? -0.6 : 0, 2.2), 29, band: EasterArt.lilac, tint: EasterArt.asIs, edge: 0.55, rng: &r)
        }
    }
    /// The ribbon that keeps it on.
    static let easterRibbon = Wear("easterRibbon", .neck) { v, s in
        QuackArt.part(R(-15, -12, 28, 18), scale: s) { ctx in
            let side = v == .side
            let band = side ? QuackArt.smooth([P(-9, -1.2), P(-9, 1), P(-1, 1.9), P(6.6, 1.6), P(6.8, -1), P(0, -1.9)]) : QuackArt.smooth([P(-11, -1.4), P(-11, 1), P(0, 1.9), P(11, 1), P(10.8, -1.4), P(0, -1)])
            QuackArt.outline(ctx, [band], width: 0.45)
            EasterArt.fill(ctx, band, EasterArt.lilac)
            guard v != .back else { return }
            let c = side ? P(2.4, -1.6) : P(-8, -2.8)
            EasterArt.bow(ctx, c, 5.4, QuackArt.ink)
            EasterArt.bow(ctx, c, 4.5, EasterArt.lilac.mix(.white, 0.14))
        }
    }

    private static let shellCoat = EasterArt.Coat(look: .zigzag, base: EasterArt.sky, a: EasterArt.cream, b: EasterArt.pink)

    /// Not quite hatched: the bottom half of an egg, worn as trousers…
    static let easterShell = Wear("easterShell", .body) { v, s in
        QuackArt.part(R(-19, 0, 38, 32), scale: s) { ctx in
            ctx.translateBy(x: v == .side ? -0.6 : 0, y: 23.4)
            EasterArt.shell(ctx, 43, shellCoat, cut: -0.02, upper: false, tint: EasterArt.asIs, edge: 0.6)
        }
    }
    /// …and the top as a hat.
    static let easterLid = Wear("easterLid", .hat) { _, s in
        QuackArt.part(R(-14, -4, 28, 19), scale: s) { ctx in
            ctx.translateBy(x: 0, y: -2.2)
            EasterArt.shell(ctx, 30, shellCoat, cut: 0.04, upper: true, tint: EasterArt.asIs, edge: 0.55)
        }
    }

    /// What comes of following a trail of chocolate eggs to the end.
    static let easterBelly = Wear("easterBelly", .body) { v, s in
        QuackArt.part(R(-20, 0, 42, 28), scale: s) { ctx in
            let b = v == .side ? QuackArt.ellipse(P(3.4, 13), 15.4, 11) : QuackArt.ellipse(P(0, 13), 17.6, 11.2)
            QuackArt.outline(ctx, [b])
            QuackArt.cloth(ctx, [b], box: R(-17.6, 2, 36, 22), top: QuackArt.greyTop, bottom: QuackArt.greyBottom, seed: 343) {
                guard v != .back else { return }
                let c = v == .side ? P(13, 12.4) : P(0.4, 11)
                QuackArt.crease(ctx, [P(c.x - 1, c.y + 0.6), P(c.x, c.y - 0.4), P(c.x + 1, c.y + 0.6)], QuackArt.greyFold, 0.6)           // stretched as far as it goes
                for (x, y, k) in [(CGFloat(-6), CGFloat(17), CGFloat(1.3)), (4, 18.6, 1.0), (7.6, 15, 1.5), (-1, 15.4, 0.8)] { EasterArt.fill(ctx, QuackArt.ellipse(P(x, y), k * 1.3, k, rot: x), EasterArt.chocolate.with(0.85)) }
            }
        }
    }
    static let easterSmears = Wear("easterSmears", .eyes) { v, s in
        guard v != .back else { return nil }
        return QuackArt.part(R(-12, -8, 32, 16), scale: s) { ctx in
            let spots: [(CGFloat, CGFloat, CGFloat)] = v == .side ? [(9.4, -1.2, 1.5), (12.4, -2.6, 1.2), (7, -1.6, 1.0), (14.6, -3.4, 0.8)] : [(-5.6, -1.4, 1.6), (6.4, -2.2, 1.7), (1.2, -3.6, 1.2), (-2.6, -3.6, 0.9), (8.8, 0.4, 0.9)]
            for (x, y, k) in spots { EasterArt.fill(ctx, QuackArt.ellipse(P(x, y), k * 1.25, k, rot: x * 0.4), EasterArt.chocolate) }
        }
    }

    /// One that got away from him, sunny side up.
    static let easterYolk = Wear("easterYolk", .hat) { v, s in
        QuackArt.part(R(-15, -9, 30, 18), scale: s) { ctx in
            if v == .back { ctx.scaleBy(x: -1, y: 1) }
            let white = QuackArt.smooth([P(-10.4, 0.4), P(-8.4, 2.9), P(0, 4.0), P(8.6, 2.6), P(10.8, -0.6), P(9.8, -6.8), P(7, -1.6), P(2, -0.6), P(-2.4, -3.8), P(-5.4, -0.8), P(-8.4, -3.0)])
            let yolk = QuackArt.ellipse(P(0.4, 3.7), 4.5, 3.2)
            QuackArt.outline(ctx, [white, yolk], width: 0.45)
            EasterArt.soft(ctx, [white], .white, RGBA(0xE4E2EE))
            EasterArt.soft(ctx, [yolk], RGBA(0xFFD84A), RGBA(0xF59A1E))
            QuackArt.crease(ctx, [P(-1.9, 4.6), P(-0.9, 5.7)], RGBA(0xFFFFFF, 0.9), 0.7)
            for (x, y, rot) in [(CGFloat(-7.4), CGFloat(3.6), CGFloat(0.5)), (7.4, 3.6, -0.7)] {                                          // bits of shell
                let bit = QuackArt.smooth([P(x - 1.8, y - 0.8 + rot), P(x, y + 1.3), P(x + 1.8, y - 0.8 - rot), P(x, y - 0.4)])
                QuackArt.outline(ctx, [bit], width: 0.3)
                EasterArt.fill(ctx, bit, EasterArt.pink)
            }
        }
    }

    /// The chick he hatched, who has found somewhere warm.
    static let easterChick = Wear("easterChick", .hat) { v, s in
        QuackArt.part(R(-12, -4, 24, 22), scale: s) { ctx in
            let nest = QuackArt.smooth([P(-8.6, 1.4), P(-7, -1.6), P(0, -2.2), P(7, -1.6), P(8.6, 1.4), P(0, 2.8)])
            let body = QuackArt.smooth([P(-5.8, 1), P(-6, 6.2), P(-4.4, 11), P(0, 13.4), P(4.4, 11), P(6, 6.2), P(5.8, 1)])
            QuackArt.outline(ctx, [body, nest], width: 0.5)
            QuackArt.cloth(ctx, [body], box: R(-6, 0, 12, 14), top: EasterFolk.chickTop, bottom: EasterFolk.chickBottom, seed: 344)
            if v != .back {
                let x: CGFloat = v == .side ? 2.2 : 0
                let bk = QuackArt.smooth([P(x - 1.7, 7.0), P(x, 8.1), P(x + (v == .side ? 4 : 1.7), 7.0), P(x, 5.3)])
                QuackArt.outline(ctx, [bk], width: 0.3)
                EasterArt.fill(ctx, bk, EasterFolk.beak)
                for d: CGFloat in [-1, 1] { fillCircle(ctx, P(x + d * 2.7, 8.9), 0.95, RGBA(0x14101E)); fillCircle(ctx, P(x + d * 2.7 - 0.3, 9.3), 0.3, .white) }
            }
            for dx: CGFloat in [-1, 0.1, 1.1] { QuackArt.crease(ctx, [P(dx * 0.5, 13.2), P(dx * 1.6, 15.4)], EasterFolk.chickBottom, 0.6) }
            EasterArt.soft(ctx, [nest], RGBA(0xE8C878), RGBA(0xB0843C))
            for i in 0..<9 { let x = CGFloat(i) * 1.8 - 7.2; QuackArt.crease(ctx, [P(x - 1.6, -0.4 + CGFloat(i % 3)), P(x + 1.8, 1.2 - CGFloat(i % 2) * 1.6)], RGBA(0x8A6228, 0.8), 0.4) }
        }
    }
}

extension Carry {

    /// His basket, with so many eggs in it so far.
    static func easterBasket(_ n: Int) -> Carry {
        let n = max(0, min(7, n))
        return Carry("easterBasket\(n)") { v, s in
            let w: CGFloat = 14, b = v == .side ? P(0.6, -13.6) : P(-2.8, -9.4)
            return QuackArt.part(R(b.x - 9, b.y - 1.5, 18, 20), scale: s) { ctx in
                EasterArt.basket(ctx, b, width: w, eggs: (0..<n).map { EasterArt.coat($0 * 3 + 1, 77) }, ribbon: EasterArt.pink, tint: EasterArt.asIs, edge: 0.45)
            }
        }
    }

    /// A spoon held well out in front, with or without what it was for.
    static func easterSpoon(egg: Bool) -> Carry {
        Carry("easterSpoon\(egg)") { v, s in
            let d: CGFloat = v == .side ? 1 : -1, tip = P(d * 15.5, v == .side ? 0.6 : 5), foot = P(d * -2.4, -1)
            return QuackArt.part(v == .side ? R(-4, -4, 26, 18) : R(-23, -4, 27, 24), scale: s) { ctx in
                ctx.setLineCap(.round)
                let bowl = QuackArt.ellipse(tip, 4.0, 1.7, rot: d * 0.1)
                strokeLine(ctx, [foot, tip], QuackArt.ink, 2.2)
                if egg { EasterArt.egg(ctx, P(tip.x, tip.y + 5), 10, EasterArt.Coat(look: .spots, base: EasterArt.pink, a: EasterArt.cream, b: EasterArt.butter), rot: -0.12, tint: EasterArt.asIs, edge: 0.45) }
                QuackArt.outline(ctx, [bowl], width: 0.45)
                strokeLine(ctx, [foot, tip], RGBA(0xC89058), 1.1)
                EasterArt.soft(ctx, [bowl], RGBA(0xE8BC80), RGBA(0xA87040))
            }
        }
    }

    /// From the chocolatier. The ears never make it out of the shop.
    static let easterRabbit = Carry("easterRabbit") { v, s in
        let b = v == .side ? P(3, -8) : P(-4, -7)
        return QuackArt.part(R(b.x - 10, b.y - 2, 20, 26), scale: s) { ctx in
            EasterArt.chocolateRabbit(ctx, b, 23, ribbon: EasterArt.pink, flip: v != .side, bitten: true, tint: EasterArt.asIs, edge: 0.55)
        }
    }

    /// A bag of hot cross buns.
    static let easterBuns = Carry("easterBuns") { v, s in
        let b = v == .side ? P(3, -9) : P(-3, -8)
        return QuackArt.part(R(b.x - 10, b.y - 1.5, 20, 24), scale: s) { ctx in
            for (dx, dy) in [(CGFloat(0.2), CGFloat(13.2)), (-3.5, 9.8), (3.5, 10)] {
                let p = P(b.x + dx, b.y + dy)
                QuackArt.outline(ctx, [QuackArt.ellipse(P(p.x, p.y + 1.9), 3.8, 2.1)], width: 0.45)
                EasterArt.hotCrossBun(ctx, p, 8, tint: EasterArt.asIs)
            }
            let bag = QuackArt.smooth([P(b.x - 6.4, b.y), P(b.x - 7, b.y + 5), P(b.x - 6.6, b.y + 10.4), P(b.x - 3, b.y + 9.4), P(b.x, b.y + 10.2), P(b.x + 3, b.y + 9.4), P(b.x + 6.6, b.y + 10.4), P(b.x + 7, b.y + 5), P(b.x + 6.4, b.y)])
            QuackArt.outline(ctx, [bag], width: 0.5)
            EasterArt.soft(ctx, [bag], RGBA(0xF6E4C4), RGBA(0xC8A878))
            EasterArt.motif(ctx, P(b.x, b.y + 4.8), 2.8, RGBA(0xD8608C))
        }
    }

    /// A rabbit as soft as he is.
    static let easterPlush = Carry("easterPlush") { v, s in
        let b = v == .side ? P(3, -9) : P(-4, -8)
        return QuackArt.part(R(b.x - 9, b.y - 2, 18, 27), scale: s) { ctx in
            let c = RGBA(0xF9B4CC)
            func e(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ rot: CGFloat = 0) -> CGPath { QuackArt.ellipse(P(b.x + x, b.y + y), rx, ry, rot: rot) }
            let parts = [e(-2.4, 19, 1.9, 4.8, 0.2), e(2.6, 18.6, 1.9, 4.8, -0.3), e(0, 6, 5, 5.8), e(-3.8, 1.8, 2.6, 2), e(3.8, 1.8, 2.6, 2), e(-4.8, 7.6, 1.5, 3.2, -0.5), e(4.8, 7.6, 1.5, 3.2, 0.5), e(0, 13, 4.9, 4.4)]
            QuackArt.outline(ctx, parts, width: 0.5)
            QuackArt.cloth(ctx, parts, box: R(b.x - 7, b.y, 14, 24), top: c.mix(.white, 0.35), bottom: c.scaled(0.86), seed: 345)
            for p in [e(0, 5.6, 2.9, 3.8), e(0, 11.6, 2.6, 1.9)] { EasterArt.fill(ctx, p, RGBA(0xFFF6F8)) }
            for d: CGFloat in [-1, 1] { fillCircle(ctx, P(b.x + d * 2.0, b.y + 13.8), 0.65, RGBA(0x14101E)) }
            fillCircle(ctx, P(b.x, b.y + 12.2), 0.6, RGBA(0xE0588C))
            EasterArt.bow(ctx, P(b.x, b.y + 9.4), 2.3, EasterArt.butter)
        }
    }

    static let easterHyacinth = Carry("easterHyacinth") { v, s in
        let b = v == .side ? P(3, -8) : P(-3.4, -8)
        return QuackArt.part(R(b.x - 9, b.y - 1, 18, 28), scale: s) { ctx in
            EasterArt.hyacinth(ctx, P(b.x, b.y + 6.4), 18, EasterArt.lilac, tint: EasterArt.asIs)
            QuackArt.outline(ctx, [CGPath(rect: R(b.x - 4.4, b.y, 8.8, 7), transform: nil)], width: 0.5)
            EasterArt.flowerpot(ctx, b, 10, 7.4, EasterArt.butter, tint: EasterArt.asIs)
        }
    }

    /// A chocolate egg, half out of its foil.
    static let easterFoil = Carry("easterFoil") { v, s in
        let c = v == .side ? P(3.4, -1) : P(-3.4, 0)
        return QuackArt.part(R(c.x - 8, c.y - 9, 16, 18), scale: s) { ctx in
            ctx.translateBy(x: c.x, y: c.y)
            EasterArt.egg(ctx, .zero, 14, EasterArt.Coat(look: .dipped, base: EasterArt.chocolate, a: EasterArt.chocolate, b: EasterArt.chocolate), tint: EasterArt.asIs, edge: 0.5)
            EasterArt.shell(ctx, 14.6, EasterArt.Coat(look: .diamonds, base: EasterArt.lilac, a: EasterArt.gold, b: EasterArt.cream), cut: 0.02, upper: false, tint: EasterArt.asIs, edge: 0.45)
        }
    }
}
