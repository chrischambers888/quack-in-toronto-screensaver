import AppKit
import QuartzCore

/// What Quack buys and wears in spring. Hinges are as `QuackGear.swift` has them.
extension Wear {

    /// A straw hat with a flower in the band.
    static let springStraw = Wear("springStraw", .hat) { v, s in
        QuackArt.part(R(-20, -5, 40, 20), scale: s) { ctx in
            let straw = RGBA(0xF2D88C), dark = RGBA(0xC89C4C)
            let brim = QuackArt.smooth([P(-17.6, -1.6), P(-12, 0.8), P(0, 1.8), P(12, 0.9), P(17.8, -2), P(11, -2.6), P(0, -2), P(-11, -2.5)])
            let crown = QuackArt.smooth([P(-9.2, 0.4), P(-8.4, 6.4), P(-4, 8.8), P(4, 8.8), P(8.4, 6.2), P(9.2, 0.4), P(0, -0.6)])
            QuackArt.outline(ctx, [brim, crown], width: 0.5)
            func weave(_ p: CGPath, _ box: CGRect) {
                SpringCritters.coat(ctx, [p], box: box, top: straw, bottom: dark, edge: 0) {
                    for i in 0..<Int(box.height / 1.1) { QuackArt.crease(ctx, [P(box.minX, box.minY + CGFloat(i) * 1.1), P(box.midX, box.minY + 0.8 + CGFloat(i) * 1.1), P(box.maxX, box.minY + CGFloat(i) * 1.1)], dark.with(0.5), 0.24) }
                }
            }
            weave(crown, R(-9.4, -0.6, 18.8, 10))
            ctx.saveGState()
            ctx.addPath(crown)
            ctx.clip()
            QuackArt.crease(ctx, [P(-10, 1.8), P(0, 2.9), P(10, 1.8)], RGBA(SpringTime.nearlyCanadaDay ? 0xD8202C : 0x5AA08A), 2.5)
            ctx.restoreGState()
            weave(brim, R(-18, -2.6, 36, 4.4))
            SpringFlora.plain = true
            let at = v == .side ? P(-3.4, 3) : P(5.8, 2.9)
            for a: CGFloat in [0.4, 2.6] { SpringFlora.blade(ctx, at, P(at.x + cos(a) * 4.8, at.y + sin(a) * 3.6), 2.2, RGBA(0x5A9E46)) }
            fillCircle(ctx, at, 3.1, QuackArt.ink.with(0.5))
            SpringFlora.blossom(ctx, at, 3.3, petal: SpringTime.nearlyCanadaDay ? RGBA(0xFBF6F2) : RGBA(0xF48AB0), heart: RGBA(0xF8D24A), turn: 0.2)
            SpringFlora.plain = false
        }
    }

    /// A ring of daisies and blossom.
    static let springCrown = Wear("springCrown", .hat) { _, s in
        QuackArt.part(R(-15, -6, 30, 14), scale: s) { ctx in
            SpringFlora.plain = true
            let line = (0...12).map { i -> CGPoint in let t = CGFloat(i) / 12; return P(lerp(-10.6, 10.6, t), -1.4 + 3.4 * 4 * t * (1 - t) * 0.7) }
            for (i, p) in line.enumerated() {
                let a = CGFloat(i) * 1.9
                SpringFlora.blade(ctx, p, P(p.x + cos(a) * 3.8, p.y + sin(a) * 2.8), 2, RGBA(i % 2 == 0 ? 0x5A9E46 : 0x7ABC58))
            }
            for (i, p) in line.enumerated() where i % 2 == 0 {
                let q: CGFloat = i % 4 == 0 ? 3.1 : 2.5
                fillCircle(ctx, p, q * 0.94, QuackArt.ink.with(0.45))
                SpringFlora.blossom(ctx, p, q, petal: [RGBA(0xFBF8F2), RGBA(0xF6A4C0), RGBA(0xF8D84E)][(i / 2) % 3], heart: i / 2 % 3 == 2 ? RGBA(0xE88A3A) : RGBA(0xF4C234), petals: i % 4 == 0 ? 7 : 5, turn: CGFloat(i))
            }
            SpringFlora.plain = false
        }
    }

    /// For the ball game. The peak goes the way he is facing.
    static let springCap = Wear("springCap", .hat) { v, s in
        QuackArt.part(R(-17, -5, 36, 17), scale: s) { ctx in
            let blue = RGBA(0x2A62C8), dark = RGBA(0x173E90)
            let dome = QuackArt.smooth([P(-9.8, -0.6), P(-9, 5), P(-4.6, 8.6), P(2, 8.9), P(7.6, 6), P(9.6, -0.6), P(0, -1.6)])
            let peak = v == .side ? QuackArt.smooth([P(6, 1.4), P(12, 1.4), P(17.4, -1.2), P(16.6, -2.6), P(8, -1.6)]) : QuackArt.smooth([P(-9, -0.2), P(0, 1.2), P(9, -0.2), P(8, -3.4), P(0, -4.2), P(-8, -3.4)])
            QuackArt.outline(ctx, v == .back ? [dome] : [dome, peak], width: 0.5)
            SpringCritters.coat(ctx, [dome], box: R(-10, -1.6, 20, 10.6), top: blue, bottom: dark, edge: 0) {
                for x: CGFloat in [-4.6, 4.6] { QuackArt.crease(ctx, [P(x, -2), P(x * 0.9, 4), P(0, 9)], dark, 0.35) }
            }
            fillEllipse(ctx, R(-1.4, 8.1, 2.8, 1.5), dark)
            if v != .back {
                let white = P(v == .side ? 4.4 : 0, 4)
                fillCircle(ctx, white, 2.5, RGBA(0xF8F6F0))
                fillPoly(ctx, mapleLeaf(P(white.x, white.y - 1.9), 3.8), RGBA(0xD8242F))
                SpringCritters.coat(ctx, [peak], box: R(-9, -4, 26, 5.4), top: blue.scaled(1.1), bottom: dark, edge: 0)
            }
        }
    }

    /// A yellow sou'wester, longer behind than in front, so that the rain runs off him. It would, if he were not a duck.
    static let springSouwester = Wear("springSouwester", .hat) { v, s in
        QuackArt.part(R(-23, -9, 42, 21), scale: s) { ctx in
            let top = RGBA(0xFAD23C), low = RGBA(0xD49A18)
            let dome = QuackArt.smooth([P(-9.8, 0), P(-8.6, 5.8), P(-3.6, 9.4), P(3.6, 9.2), P(8.6, 5.6), P(9.8, 0), P(0, -1)])
            let brim: CGPath
            switch v {
            case .side: brim = QuackArt.smooth([P(-10, 1.4), P(-16, -2.2), P(-20.4, -6.8), P(-15, -6.4), P(-8, -2.6), P(4, -1.6), P(13.4, -2.8), P(14, -1.2), P(9.6, 1.4), P(0, 1)])
            case .front: brim = QuackArt.smooth([P(-9.6, 1.6), P(-15.4, -2.6), P(-17, -6), P(-10, -3), P(0, -1.2), P(10, -3), P(17, -6), P(15.4, -2.6), P(9.6, 1.6), P(0, 2.4)])
            case .back: brim = QuackArt.smooth([P(-9.8, 1.6), P(-15, -3), P(-15.4, -7), P(-6, -8.2), P(6, -8.2), P(15.4, -7), P(15, -3), P(9.8, 1.6), P(0, 2.4)])
            }
            QuackArt.outline(ctx, [dome, brim], width: 0.55)
            SpringCritters.coat(ctx, [dome], box: R(-10, -1, 20, 10.4), top: top, bottom: low, edge: 0) { for x: CGFloat in [-4.4, 4.4] { QuackArt.crease(ctx, [P(x * 1.2, -1), P(x, 5), P(x * 0.3, 9.6)], low, 0.4) } }
            SpringCritters.coat(ctx, [brim], box: R(-20, -8, 37, 10), top: top, bottom: low.mix(top, 0.35), edge: 0)
            QuackArt.crease(ctx, [P(-9.6, 1.4), P(0, 2.2), P(9.6, 1.4)], low.scaled(0.8), 0.5)
            fillEllipse(ctx, R(-6.4, 4.6, 3.4, 2.4), RGBA(0xFFFFFF, 0.55))
        }
    }

    static let springRaincoat = Wear("springRaincoat", .body) { v, s in
        QuackArt.part(R(-19, 0, 38, 31), scale: s) { ctx in
            let top = RGBA(0xFAD23C), low = RGBA(0xDDA41E), seam = RGBA(0xA87410)
            let coat = v == .side ? QuackArt.smooth([P(-5.8, 26), P(-9.6, 21), P(-13.6, 14), P(-15, 5.4), P(-7, 3.4), P(4, 3.2), P(13.8, 5), P(13, 14), P(12.2, 21), P(8.6, 26.4), P(2, 27.6)])
                                  : QuackArt.smooth([P(-7, 26), P(-11.2, 20.6), P(-14.4, 13), P(-15.6, 5), P(-7, 3.2), P(0, 2.8), P(7, 3.2), P(15.6, 5), P(14.4, 13), P(11.4, 20.6), P(7, 26), P(0, 27.4)])
            QuackArt.outline(ctx, [coat])
            SpringCritters.coat(ctx, [coat], box: R(-15, 3, 30, 24), top: top, bottom: low, edge: 0) {
                switch v {
                case .front:
                    QuackArt.crease(ctx, [P(0.6, 28), P(1.2, 16), P(0.8, 2)], seam, 0.6)
                    for y: CGFloat in [20, 14, 8] { fillCircle(ctx, P(-2, y), 1.25, QuackArt.ink.with(0.7)); fillCircle(ctx, P(-2, y), 0.95, RGBA(0xF8F4E8)) }
                    for x: CGFloat in [-9.6, 6.4] { fillRound(ctx, R(x, 9.4, 4.6, 1.3), 0.5, seam.with(0.8)) }
                case .back: QuackArt.crease(ctx, [P(0, 27), P(0.4, 15), P(0, 9)], seam.with(0.6), 0.5); QuackArt.crease(ctx, [P(0, 9), P(-1.4, 2)], seam, 0.6)
                case .side: QuackArt.crease(ctx, [P(9.6, 26), P(11, 16), P(10.6, 3)], seam, 0.6); for y: CGFloat in [20, 14, 8] { fillCircle(ctx, P(9, y), 1, RGBA(0xF8F4E8)) }
                }
                QuackArt.crease(ctx, [P(-15, 7), P(0, 4.8), P(15, 7)], seam.with(0.6), 0.45)
                fillEllipse(ctx, R(-10, 15, 3, 7), RGBA(0xFFFFFF, 0.3))
            }
        }
    }

    /// A spotted kerchief, for the garden.
    static let springKerchief = Wear("springKerchief", .neck) { v, s in
        QuackArt.part(R(-14, -11, 28, 16), scale: s) { ctx in
            let c = RGBA(SpringTime.nearlyCanadaDay ? 0xD8202C : 0x4A9AC8)
            let band = v == .side ? QuackArt.smooth([P(-9, -1.4), P(-9, 1.4), P(-1, 2.2), P(7.4, 1.4), P(7.6, -1.4), P(0, -2.2)]) : QuackArt.smooth([P(-11.4, -1.8), P(-11.4, 1.6), P(0, 2.6), P(11.4, 1.6), P(11.4, -1.8), P(0, -1.6)])
            let bib = v == .side ? QuackArt.smooth([P(1, 0), P(8, 0.4), P(7.6, -6.4), P(4, -3.6)]) : QuackArt.smooth([P(-8, -0.6), P(8, -0.6), P(3.2, -6), P(0, -8.8), P(-3.2, -6)])
            let all = v == .back ? [band] : [bib, band]
            QuackArt.outline(ctx, all, width: 0.5)
            for p in all { SpringCritters.coat(ctx, [p], box: R(-11, -9, 22, 11.6), top: c, bottom: c.scaled(0.8), edge: 0) { for i in 0..<30 { fillCircle(ctx, P(-11 + CGFloat(i % 6) * 4 + CGFloat(i / 6 % 2) * 2, 1.4 - CGFloat(i / 6) * 2.3), 0.5, RGBA(0xFFFFFF, 0.9)) } } }
        }
    }
}

extension Carry {

    private static func flowers(_ name: String, _ kinds: [SpringFlora.Kind], wrap: UInt32) -> Carry {
        Carry(name) { _, s in
            QuackArt.part(R(-11, -11, 22, 32), scale: s) { ctx in
                var r = RNG(77)
                let cone = QuackArt.smooth([P(-5.4, 4.6), P(-0.6, 3.4), P(5.6, 4.8), P(1.6, -9), P(-1.4, -9)])
                for i in 0..<9 { SpringDecor.raw(ctx, kinds[i % kinds.count], P((CGFloat(i % 5) - 2) * 1.5, -2), 15 + 3.4 * r.unit() - abs(CGFloat(i % 5) - 2), rng: &r) }
                QuackArt.outline(ctx, [cone], width: 0.5)
                SpringCritters.coat(ctx, [cone], box: R(-6, -9, 12, 14), top: RGBA(wrap), bottom: RGBA(wrap).scaled(0.78), edge: 0) { QuackArt.crease(ctx, [P(2, 4), P(0.6, -9)], RGBA(wrap).scaled(0.66), 0.4) }
                QuackArt.crease(ctx, [P(-2.6, -4), P(0, -4.6), P(2.9, -4)], RGBA(0xD84A60), 1.2)
            }
        }
    }
    static let springTulips = flowers("springTulips", [.tulip], wrap: 0xF4EEDC)
    static let springDaffodils = flowers("springDaffodils", [.daffodil], wrap: 0xCFE2D4)
    static let springPeonies = flowers("springPeonies", [.peony, .peony, .daisy], wrap: 0xE8DCF0)

    /// What is left of them after the sneeze.
    static let springStalks = Carry("springStalks") { _, s in
        QuackArt.part(R(-11, -11, 22, 32), scale: s) { ctx in
            for i in 0..<7 { let x = (CGFloat(i) - 3) * 1.4; SpringFlora.plain = true; SpringFlora.stem(ctx, P(x * 0.4, -2), P(x * 1.7, 10 + CGFloat(i * 3 % 5)), 0.8, RGBA(0x5A9E46), bend: x * 0.5); SpringFlora.plain = false }
            let cone = QuackArt.smooth([P(-5.4, 4.6), P(-0.6, 3.4), P(5.6, 4.8), P(1.6, -9), P(-1.4, -9)])
            QuackArt.outline(ctx, [cone], width: 0.5)
            SpringCritters.coat(ctx, [cone], box: R(-6, -9, 12, 14), top: RGBA(0xF4EEDC), bottom: RGBA(0xC0B8A4), edge: 0)
            QuackArt.crease(ctx, [P(-2.6, -4), P(0, -4.6), P(2.9, -4)], RGBA(0xD84A60), 1.2)
        }
    }

    static let springSeedling = Carry("springSeedling") { _, s in
        QuackArt.part(R(-8, -11, 16, 24), scale: s) { ctx in
            SpringFlora.plain = true
            SpringFlora.stem(ctx, P(0, -2), P(0.6, 7), 1, RGBA(0x5A9E46))
            for (a, y, l) in [(CGFloat(0.5), CGFloat(6.4), CGFloat(5.6)), (2.6, 6.4, 5.6), (0.2, 2.4, 4.4), (2.9, 2.8, 4.4)] { SpringFlora.blade(ctx, P(0.3, y), P(0.3 + cos(a) * l, y + sin(a) * l), 2.7, RGBA(y > 5 ? 0x86C85A : 0x62AC4C)) }
            SpringFlora.plain = false
            let pot = QuackArt.smooth([P(-4.4, -1.6), P(-3.3, -9), P(3.3, -9), P(4.4, -1.6)])
            QuackArt.outline(ctx, [pot, CGPath(rect: R(-5, -2.6, 10, 2.2), transform: nil)], width: 0.45)
            SpringDecor.flowerpot(ctx, P(0, -9), 8.8, 8.6, RGBA(0xC86E44))
        }
    }

    /// The spout is on the side away from him.
    static let springCan = Carry("springCan") { v, s in
        QuackArt.part(R(-15, -12, 30, 24), scale: s) { ctx in
            if v != .side { ctx.scaleBy(x: -1, y: 1) }
            QuackArt.outline(ctx, [CGPath(rect: R(-6.8, -9, 12.4, 9.2), transform: nil)], width: 0.5)
            SpringDecor.can(ctx, P(0, -9), 16, RGBA(0x4E9A78))
        }
    }
    static let springCanPouring = Carry("springCanPouring") { v, s in
        QuackArt.part(R(-22, -16, 44, 32), scale: s) { ctx in
            if v != .side { ctx.scaleBy(x: -1, y: 1) }
            ctx.rotate(by: -0.62)
            QuackArt.outline(ctx, [CGPath(rect: R(-6.8, -6, 12.4, 9.2), transform: nil)], width: 0.5)
            SpringDecor.can(ctx, P(0, -6), 16, RGBA(0x4E9A78))
        }
    }

    /// For a good walk in a wind.
    static let springPinwheel = Carry("springPinwheel") { v, s in
        QuackArt.part(R(-12, -9, 38, 36), scale: s) { ctx in
            if v == .side { ctx.rotate(by: -0.55) }                         // out in front, where he can see round it
            QuackArt.crease(ctx, [P(0, -7), P(0.3, 6), P(0, 17)], QuackArt.ink, 1.9)
            QuackArt.crease(ctx, [P(0, -7), P(0.3, 6), P(0, 17)], RGBA(0xF0E2C0), 1)
            fillCircle(ctx, P(0, 17), 1.9, QuackArt.ink)
            SpringDecor.pinwheel(ctx, P(0, 17), 8.4, SpringTime.nearlyCanadaDay ? [RGBA(0xE02836), RGBA(0xFBF8F4)] : [RGBA(0xE8404E), RGBA(0xF8D040), RGBA(0x3A9AD8), RGBA(0x5AB468)])
        }
    }

    static let springBat = Carry("springBat") { v, s in
        QuackArt.part(R(-7, -9, 34, 40), scale: s) { ctx in
            if v == .side { ctx.rotate(by: -0.6) }
            let bat = QuackArt.smooth([P(-0.8, -6), P(0.8, -6), P(2, 14), P(3.2, 26), P(1, 29), P(-1.4, 26), P(-0.8, 14)])
            QuackArt.outline(ctx, [bat, QuackArt.ellipse(P(0, -6.6), 1.5, 0.9)], width: 0.5)
            SpringCritters.coat(ctx, [bat], box: R(-1.6, -6, 5, 35), top: RGBA(0xE2B478), bottom: RGBA(0xB07C40), edge: 0)
            fillEllipse(ctx, R(-1.5, -7.5, 3, 1.8), RGBA(0xB07C40))
            let glove = QuackArt.smooth([P(-3, 3), P(-3.4, 9), P(-0.6, 11.4), P(3.6, 11), P(6.4, 8), P(6, 2.6), P(1.6, 0.4)])
            SpringCritters.coat(ctx, [glove], box: R(-3.4, 0, 10, 11.4), top: RGBA(0xA8642E), bottom: RGBA(0x77401A), edge: 0.5) { for x: CGFloat in [-0.6, 1.6, 3.8] { QuackArt.crease(ctx, [P(x, 11), P(x + 0.2, 6)], RGBA(0x5A2E12), 0.4) } }
            fillCircle(ctx, P(2, 4.6), 2.1, RGBA(0xFAF6EE))
            QuackArt.crease(ctx, [P(0.8, 6), P(1.6, 4.6), P(0.8, 3.2)], RGBA(0xD8303C), 0.3)
        }
    }

    // What the market hands him

    /// Maple syrup poured on snow and rolled round a stick, while there is any snow to pour it on.
    static let springTaffy = Carry("springTaffy") { _, s in
        QuackArt.part(R(-6, -7, 12, 20), scale: s) { ctx in
            QuackArt.crease(ctx, [P(0, -5), P(0, 5)], QuackArt.ink, 1.9)
            QuackArt.crease(ctx, [P(0, -5), P(0, 5)], RGBA(0xF0E2C0), 1)
            let blob = QuackArt.smooth([P(-3.4, 4.4), P(-3.8, 8), P(-0.6, 11), P(3.2, 9.4), P(3.8, 5.6), P(1, 3.2)])
            SpringCritters.coat(ctx, [blob], box: R(-4, 3, 8, 8), top: RGBA(0xF0A83A), bottom: RGBA(0xB05E12), edge: 0.5) { QuackArt.crease(ctx, [P(-3, 5), P(1.6, 5.4), P(2.4, 8), P(-0.6, 9), P(-1.6, 7)], RGBA(0x8A440C, 0.7), 0.6) }
            fillEllipse(ctx, R(-2.4, 7.8, 1.7, 1.5), RGBA(0xFFF2C8, 0.9))
        }
    }
    static let springTart = Carry("springTart") { _, s in
        QuackArt.part(R(-8, -6, 16, 12), scale: s) { ctx in
            QuackArt.outline(ctx, [QuackArt.smooth([P(-6, 1.6), P(-4.4, -2.8), P(4.4, -2.8), P(6, 1.6), P(3, 3.4), P(-3, 3.4)])], width: 0.6)
            SpringDecor.tart(ctx, P(0, -2.6), 5.6, RGBA(0xE0607A))
        }
    }
    static let springCone = Carry("springCone") { _, s in
        QuackArt.part(R(-6.5, -8, 13, 22), scale: s) { ctx in
            let cone = QuackArt.smooth([P(-3.6, 3), P(0, -6.6), P(3.6, 3), P(0, 3.8)]), scoops = [QuackArt.ellipse(P(-0.2, 5), 4.3, 3.7), QuackArt.ellipse(P(0.3, 9.4), 3.5, 3.2)]
            QuackArt.outline(ctx, [cone] + scoops, width: 0.5)
            SpringCritters.coat(ctx, [cone], box: R(-4, -7, 8, 11), top: RGBA(0xE8B468), bottom: RGBA(0xB87A30), edge: 0) { for i in 0..<5 { strokeLine(ctx, [P(-5 + CGFloat(i) * 2, 4), P(-1 + CGFloat(i) * 2, -7)], RGBA(0x9A6224, 0.7), 0.35); strokeLine(ctx, [P(5 - CGFloat(i) * 2, 4), P(1 - CGFloat(i) * 2, -7)], RGBA(0x9A6224, 0.7), 0.35) } }
            for (p, c) in zip(scoops, [RGBA(0xF48CA6), RGBA(0xFDF4E4)]) { SpringCritters.coat(ctx, [p], box: R(-4, 1.4, 8, 11), top: c, bottom: c.scaled(0.84), edge: 0) }
            SpringDecor.berry(ctx, P(0.4, 11.8), 1.2)
        }
    }
}
