import AppKit
import QuartzCore

/// Easter, from two weeks before the Sunday to the Monday after it. It is laid over the end of winter as often as the
/// start of spring, so the eggs may have to be found in the snow. Everything is in pastels, and most of it has ears.
final class EasterDressing: Dressing {

    /// How many eggs Quack has in his basket just now.
    var found = 2

    // MARK: Lights

    override var lights: Lights {
        Lights(festive: [RGBA(0xFF7EB4), RGBA(0xFFE070), RGBA(0x6CF0AC), RGBA(0x6CC0FF), RGBA(0xC08CFF)],
               pair: [RGBA(0xFF8CBC), RGBA(0xFFE78A)], warm: [RGBA(0xFFE8B4), RGBA(0xFFD2DE)], garland: EasterArt.outdoors(RGBA(0x5E9E48)), strings: 0.74, garlands: true)
    }
    override var tower: [(shaft: RGBA, pod: RGBA)] {
        [(RGBA(0xFF7AB4), RGBA(0xFFE46A)), (RGBA(0xFFE06A), RGBA(0xFF7AB4)), (RGBA(0xB890FF), RGBA(0x7CF0B8))]
    }
    override var flood: [RGBA] { [RGBA(0xFF86BC), RGBA(0xFFE88A), RGBA(0xB48CFF)] }

    // MARK: Ornaments

    /// A ring of pussy willow with a clutch of eggs in the bottom of it.
    override func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) {
        let out: EasterArt.Tint = EasterArt.outdoors, big = radius > 6
        for i in 0..<(big ? 5 : 3) {
            let k = radius * (0.86 + 0.09 * CGFloat(i))
            ctx.setStrokeColor(out([RGBA(0x8A5A3C), RGBA(0x6E4630), RGBA(0xA87850)][i % 3]).cg)
            ctx.setLineWidth(radius * 0.1)
            ctx.strokeEllipse(in: R(c.x - k + r.range(-0.03, 0.03) * radius, c.y - k, k * 2, k * 2))
        }
        let n = big ? 15 : 10
        for i in 0..<n {
            let a = CGFloat(i) / CGFloat(n) * 2 * .pi + 0.2, d = radius * (i % 2 == 0 ? 1.12 : 0.9)
            ctx.saveGState()
            ctx.translateBy(x: c.x + cos(a) * d, y: c.y + sin(a) * d)
            ctx.rotate(by: a + 1.2)
            fillEllipse(ctx, R(-radius * 0.17, -radius * 0.1, radius * 0.34, radius * 0.2), out(RGBA(0xC4C8D0)))
            fillEllipse(ctx, R(-radius * 0.13, -radius * 0.02, radius * 0.25, radius * 0.11), out(.white))
            ctx.restoreGState()
            if i % 3 == 0 { fillEllipse(ctx, R(c.x + cos(a) * radius - radius * 0.14, c.y + sin(a) * radius - radius * 0.08, radius * 0.28, radius * 0.16), out(EasterArt.leaf)) }
        }
        for (i, a) in [CGFloat(-2.2), -0.95, -1.57].enumerated() {
            EasterArt.egg(ctx, P(c.x + cos(a) * radius, c.y + sin(a) * radius), radius * 0.72, EasterArt.coat(&r), rot: (a + 1.57) * 0.7 + (i == 2 ? 0.1 : 0), tint: out)
        }
        EasterArt.bow(ctx, P(c.x, c.y + radius * 0.98), radius * 0.4, out(EasterArt.pink))
        drawSnow(ctx, along: [P(c.x - radius * 0.8, c.y + radius * 0.82), P(c.x - radius * 0.35, c.y + radius * 1.1)], thick: radius * 0.18, color: StreetArt.snowTop, seed: r.next())
    }

    /// An egg hangs from every swag.
    override func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) {
        let coat = EasterArt.coat(Int(c.x * 3) + Int(c.y), 19)
        EasterArt.egg(ctx, P(c.x, c.y - s * 1.3), s * 2.6, coat, tint: EasterArt.outdoors)
        EasterArt.bow(ctx, P(c.x, c.y + s * 0.05), s * 0.62, EasterArt.outdoors(EasterArt.pink))
    }

    override func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) {
        let out: EasterArt.Tint = EasterArt.outdoors, w = height * 0.36, ph = height * 0.3
        switch r.int(0, 3) {
        case 0, 1:                                                      // three hyacinths to a pot, or tulips
            let c = r.pick([EasterArt.pink, EasterArt.lilac, EasterArt.sky, EasterArt.cream]), tulips = r.chance(0.35)
            for (dx, k) in [(CGFloat(-0.3), CGFloat(0.66)), (0.3, 0.64), (0, 0.78)] {
                let p = P(b.x + dx * w, b.y + ph * 0.9)
                if tulips { EasterArt.tulip(ctx, p, height * k, c, tint: out) } else { EasterArt.hyacinth(ctx, p, height * k, c, tint: out) }
            }
        case 2: EasterArt.lily(ctx, P(b.x, b.y + ph * 0.9), height * 0.86, tint: out)
        default:                                                        // a rabbit clipped out of box
            let paths = EasterArt.sittingRabbit(P(b.x, b.y + ph * 0.9), height * 0.86, flip: r.chance(0.5))
            EasterArt.soft(ctx, paths, out(RGBA(0x7CB85A)), out(RGBA(0x35743E)))
            for _ in 0..<16 { fillCircle(ctx, P(b.x + r.range(-0.24, 0.16) * height, b.y + ph + r.range(0.02, 0.5) * height), 0.5, out(RGBA(0xA8D878)).with(0.8)) }
            fx.bulb(P(b.x + height * 0.06, b.y + ph + height * 0.33), FX.festive[r.int(0, 4)], rad: 0.7)
        }
        EasterArt.flowerpot(ctx, b, w, ph, r.pick(EasterArt.pastels), tint: out)
        drawSnow(ctx, along: [P(b.x - w * 0.56, b.y + ph * 1.02), P(b.x + w * 0.56, b.y + ph * 1.02)], thick: 1.3, color: StreetArt.snowTop, seed: r.next())
    }

    override func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { EasterWindows.piece(ctx, b, height: height, rng: &r) }
    override func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) { EasterArt.motif(ctx, c, s, color) }

    override func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let x = rc.minX + rc.width * r.range(0.36, 0.64), dark = RGBA(0x4A2440, 0.86)
        switch r.int(0, 2) {
        case 0: for p in EasterArt.sittingRabbit(P(x, rc.minY), rc.height * 0.74, flip: r.chance(0.5)) { EasterArt.fill(ctx, p, dark) }       // on the sill, looking out
        case 1: EasterWindows.vaseTree(ctx, P(x, rc.minY), rc.height * 0.86, rng: &r)
        default:                                                        // eggs on threads
            for (i, t) in [CGFloat(0.2), 0.5, 0.8].enumerated() {
                let px = rc.minX + rc.width * t, drop = rc.height * (i == 1 ? 0.42 : 0.26)
                strokeLine(ctx, [P(px, rc.maxY), P(px, rc.maxY - drop)], dark.with(0.6), 0.25)
                EasterArt.egg(ctx, P(px, rc.maxY - drop - rc.height * 0.1), rc.height * 0.24, EasterArt.coat(&r), tint: EasterArt.indoors)
            }
        }
    }

    /// A window box, with an egg or two lodged among the flowers.
    override func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) {
        let out: EasterArt.Tint = EasterArt.outdoors, w = width * 1.16, c = r.pick([EasterArt.pink, EasterArt.butter, EasterArt.lilac])
        for i in 0..<5 {
            let x = p.x + (CGFloat(i) - 2) * w * 0.2, h = r.range(4.2, 5.8)
            switch i % 2 {
            case 0: EasterArt.tulip(ctx, P(x, p.y + 0.2), h, c, tint: out)
            default: EasterArt.egg(ctx, P(x, p.y + 1.7), 3.5, EasterArt.coat(&r), rot: r.range(-0.3, 0.3), tint: out)
            }
        }
        fillRect(ctx, R(p.x - w / 2, p.y - 2.4, w, 3), out(RGBA(0xFBFAF6)))
        fillRect(ctx, R(p.x - w / 2, p.y - 2.4, w, 0.8), out(RGBA(0xB8B6C8)))
        drawSnow(ctx, along: [P(p.x - w / 2, p.y + 0.6), P(p.x + w / 2, p.y + 0.6)], thick: 0.9, color: StreetArt.snowTop, seed: r.next())
    }
    override var uppers: [Upper] { [.wreaths, .sills, .sills, .pieces, .plain] }

    override func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) {
        EasterArt.anyFlower(ctx, P(b.x, b.y + s * 0.8), s * 2.1, tint: EasterArt.indoors, rng: &r)
        EasterArt.flowerpot(ctx, b, s * 1.05, s * 0.95, r.pick(EasterArt.pastels), tint: EasterArt.indoors)
    }

    override func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        EasterWindows.display(ctx, rc, kind, fx: fx, rng: &r) || (base?.display(ctx, rc, kind, fx: fx, rng: &r) ?? false)
    }

    override var extraShops: [ShopArt.Shop] {
        (base?.extraShops ?? []) + [
            .init(name: "COTTONTAIL CHOCOLATES", kind: .gifts, font: "Didot-Bold"), .init(name: "Mrs. Bonnet, Milliner", kind: .fashion, font: "SnellRoundhand-Black"),
            .init(name: "HOT CROSS BUNS", kind: .bakery, font: "Rockwell-Bold"), .init(name: "WHO LAID THESE?", kind: .gifts, font: "AmericanTypewriter-Bold"),
            .init(name: "LILY & LAMB", kind: .flowers, font: "Baskerville-Bold")]
    }

    override var boards: [Board] {
        let pink = RGBA(0xD8407E), plum = RGBA(0x5A2A8A)
        return [("HAPPY EASTER", "TORONTO", RGBA(0xC8407E), RGBA(0xF48AB4), .white), ("BUNNIES VS DUCKS", "PUCK DROP 7:00", RGBA(0xF6E6A0), RGBA(0xFFF6D0), plum),
                ("EGG & SPOON FINAL", "SOLD OUT · BRING A MOP", RGBA(0x7A4AC0), RGBA(0xB48CF0), .white), ("LOST: ONE EGG", "SPOTTED · ANSWERS TO HENRY", RGBA(0xA8E4C8), RGBA(0xD8F6E6), pink)]
    }

    /// A pair of eggs in the right headgear on either side of the doors, and eggs on threads along the walls.
    override func arenaFront(_ ctx: CGContext, fx: FX, rng r: inout RNG) {
        base?.arenaFront(ctx, fx: fx, rng: &r)
        let out: EasterArt.Tint = EasterArt.outdoors
        for d: CGFloat in [-1, 1] {
            let h: CGFloat = 23, c = P(d * 86, h / 2 - 1), k = h / 34
            for e: CGFloat in [-1, 1] {
                EasterArt.soft(ctx, [QuackArt.ellipse(P(c.x + e * 5 * k, c.y + h * 0.62), 2.9 * k, 8.6 * k, rot: e * -0.2)], out(.white), out(RGBA(0xD4CCDA)))
                EasterArt.fill(ctx, QuackArt.ellipse(P(c.x + e * 5 * k, c.y + h * 0.61), 1.3 * k, 6 * k, rot: e * -0.2), out(EasterFolk.blush))
            }
            EasterArt.egg(ctx, c, h, EasterArt.Coat(look: d < 0 ? .zigzag : .spots, base: d < 0 ? EasterArt.sky : EasterArt.pink, a: EasterArt.cream, b: d < 0 ? EasterArt.pink : EasterArt.butter), tint: out)
            let helmet = QuackArt.smooth([P(-12, 5), P(-10.4, 13.6), P(0, 18.4), P(10.4, 13.6), P(12, 5), P(0, 6.6)].map { P(c.x + $0.x * k, c.y + $0.y * k) })
            EasterArt.soft(ctx, [helmet], out(RGBA(0x3C74D8)), out(RGBA(0x1C458E)))
            fillPoly(ctx, mapleLeaf(P(c.x, c.y + 8.4 * k), 6), out(.white))
            drawSnow(ctx, along: [P(c.x - 16, 0), P(c.x + 16, 0)], thick: 3, color: StreetArt.snowTop, seed: 5)
        }
        for d: CGFloat in [-1, 1] { EasterWindows.eggGarland(ctx, from: P(d * 104, 74), to: P(d * 212, 74), sag: 5, span: 27, size: 7, seed: d < 0 ? 40 : 90, tint: out) }
    }

    // MARK: The ground and what stands on it

    override func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        base?.litter(ctx, width: width, absX: absX, seed: seed, park: park, surface: surface)
        EasterStreet.hide(ctx, width: width, absX: absX, seed: seed, park: park, surface: surface)
    }

    override func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        if r.chance(0.42) { return EasterStreet.eggTree(at: g, height: r.range(176, 214), grand: false, scale: scale, rng: &r) }
        return base?.tree(at: g, scale: scale, rng: &r) ?? super.tree(at: g, scale: scale, rng: &r)
    }

    override func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        EasterStreet.eggTree(at: g, height: height * 0.94, grand: true, scale: scale, rng: &r)
    }

    override func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? {
        switch r.unit() {
        case ..<0.24: return (EasterStreet.statue(at: g, scale: scale, rng: &r), r.range(130, 210))
        case ..<0.38: return (EasterStreet.bigRabbit(at: g, scale: scale, rng: &r), r.range(110, 180))
        case ..<0.49: return (EasterStreet.brood(at: g, scale: scale, rng: &r), r.range(110, 180))
        case ..<0.58: return (EasterStreet.sign(at: g, scale: scale, rng: &r), r.range(110, 190))
        case ..<0.65: return (EasterStreet.lostBasket(at: g, scale: scale, rng: &r), r.range(100, 170))
        default: return base?.prop(at: g, scale: scale, rng: &r)
        }
    }

    override func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        switch r.unit() {
        case ..<0.3: return EasterStreet.bigRabbit(at: g, scale: scale, rng: &r)
        case ..<0.5: return EasterStreet.hunter(at: g, scale: scale, rng: &r)
        case ..<0.68: return EasterStreet.lostBasket(at: g, scale: scale, rng: &r)
        default: return base?.parkPiece(at: g, scale: scale, rng: &r) ?? []
        }
    }

    // MARK: Places

    /// The garden comes third, so that nobody has to wait long for it.
    override var route: [String] {
        var all = super.route
        let i = all.firstIndex(of: "arena").map { min(all.count, $0 + 2) } ?? min(all.count, 1)
        all.insert(contentsOf: ["easterGarden", "shops"], at: i)
        return all
    }
    override func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool {
        guard name == "easterGarden" else { return super.segment(name, plan: plan, rng: &r) }
        EasterStreet.garden(plan, rng: &r)
        return true
    }
    override var market: Market {
        Market(title: "EASTER MARKET", wares: ["HOT CROSS BUNS", "CHOCOLATE EGGS", "PASKA", "MAPLE FUDGE", "PAINTED EGGS", "LEMON TARTS", "CARROT CAKE", "PUSSY WILLOWS",
                                               "DEVILLED EGGS", "MARZIPAN CHICKS", "EASTER BONNETS", "EGG ROLLS", "RHUBARB PIE", "SPOONS (FOR EGGS)"],
               board: RGBA(0x7A3A9A), ink: RGBA(0xFFEDA0), accents: [RGBA(0xC24A80), RGBA(0x3C8E6C), RGBA(0x4672B8), RGBA(0x8256B8)])
    }

    // MARK: Overhead, and passing by

    override func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        Env.weather.precip == .none && !Env.weather.thunder && scene.rng.chance(0.55) ? EasterSky.balloon(scene, at: t) : EasterSky.squadron(scene, at: t)
    }
    override var flyoverEvery: ClosedRange<CGFloat> { 90...200 }
    override func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        if scene.rng.chance(0.25), let d = base?.passerby(scene, at: t), d > 0 { return d }
        return EasterSky.stroll(scene, at: t)
    }
    override var passerbyEvery: ClosedRange<CGFloat> { 25...60 }

    // MARK: Quack

    override var acts: [Act] { super.acts + QuackDirector.easterActs }

    override func purchase(_ kind: ShopArt.Display) -> Carry? {
        switch kind {
        case .gifts: return .easterRabbit
        case .bakery: return .easterBuns
        case .toys: return .easterPlush
        case .flowers, .tree: return .easterHyacinth
        default: return super.purchase(kind)
        }
    }
    override func outfit(rng r: inout RNG) -> [Wear]? { r.chance(0.6) ? [.easterBonnet, .easterRibbon] : [.easterShell, .easterLid] }
    override var treat: Carry? { .easterFoil }
    override var attire: [Wear] { super.attire.filter { $0.slot != .hat } + [.easterEars] }
    override var usual: Carry? { super.usual ?? .easterBasket(found) }
}
