import AppKit
import QuartzCore

/// Summer, 2 July to 1 September: the beach, the Ex, patios, fireflies, and fireworks over the lake.
final class SummerDressing: Dressing {

    private var lastProp = -1, lastPiece = -1, treats = 0
    private var dry: Bool { Env.weather.precip == .none && !Env.weather.thunder }

    // MARK: Lights

    override var lights: Lights {
        Lights(festive: [RGBA(0xFF6A5A), RGBA(0xFFD65A), RGBA(0x3AE0D0), RGBA(0xFF8AC8), RGBA(0xFFF0C8)], pair: [RGBA(0xFFE2A0), RGBA(0x5AE0E8)],
               warm: [RGBA(0xFFE2A0)], garland: nil, strings: 0.4, garlands: false)
    }
    override var tower: [(shaft: RGBA, pod: RGBA)] {
        [(RGBA(0xFF7A3A), RGBA(0xFFE08A)), (RGBA(0x2FC8E8), RGBA(0xEAFBFF)), (RGBA(0xFF2F40), RGBA(0xF4F6FF)), (RGBA(0xE04AA8), RGBA(0xFFC0E0))]
    }
    override var flood: [RGBA] { [RGBA(0x2FC0E8), RGBA(0xFFE8B0), RGBA(0xFF6A4A)] }

    // MARK: Ornaments

    /// Two baskets of flowers hang from a bracket on each lamp post (whose ornament is 8.6 across the half); doors and walls get a ring of daisies.
    override func wreath(_ ctx: CGContext, at p: CGPoint, radius: CGFloat, rng r: inout RNG) {
        guard radius > 8.55, radius < 9 else { return SummerArt.daisyRing(ctx, p, radius, rng: &r) }
        let arm = radius * 1.02, top = p.y + radius * 0.86
        for s: CGFloat in [-1, 1] {
            strokeLine(ctx, [P(p.x, top - radius * 0.3), P(p.x + s * arm * 0.5, top + radius * 0.02), P(p.x + s * arm, top)], SummerArt.ink, max(0.7, radius * 0.1))
            SummerArt.basket(ctx, P(p.x + s * arm, top - radius * 0.94), radius * 0.72, rng: &r)
        }
    }
    override func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { SummerArt.potted(ctx, b, height: height, rng: &r) }
    override func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) {
        SummerArt.plainly { if r.chance(0.6) { SummerArt.sunflowerVase(ctx, b, height: height, rng: &r) } else { SummerArt.palm(ctx, b, height: height, rng: &r) } }
    }
    override func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) { SummerArt.sun(ctx, c, s * 1.2, RGBA(0xFFDC5A).with(color.a)) }

    /// A cat, an electric fan, or a jug of daisies.
    override func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let x = rc.minX + rc.width * r.range(0.34, 0.66), u = rc.height, y = rc.minY, dark = RGBA(0x24160E, 0.9)
        switch r.int(0, 2) {
        case 0:
            fillEllipse(ctx, R(x - u * 0.13, y - u * 0.04, u * 0.26, u * 0.34), dark)
            fillCircle(ctx, P(x + u * 0.02, y + u * 0.35), u * 0.095, dark)
            for s: CGFloat in [-1, 1] { fillPoly(ctx, [P(x + u * 0.02 + s * u * 0.09, y + u * 0.36), P(x + u * 0.02 + s * u * 0.02, y + u * 0.43), P(x + u * 0.02 + s * u * 0.085, y + u * 0.49)], dark) }
            strokeLine(ctx, [P(x - u * 0.1, y + u * 0.03), P(x - u * 0.22, y + u * 0.02), P(x - u * 0.24, y + u * 0.14)], dark, u * 0.04)
        case 1:
            fillRect(ctx, R(x - u * 0.02, y, u * 0.04, u * 0.2), dark)
            ctx.setStrokeColor(dark.cg)
            ctx.setLineWidth(u * 0.025)
            ctx.strokeEllipse(in: R(x - u * 0.15, y + u * 0.18, u * 0.3, u * 0.3))
            SummerArt.petals(ctx, P(x, y + u * 0.33), n: 3, from: 0, len: u * 0.13, wid: u * 0.09, turn: r.unit(), squash: 1) { _ in RGBA(0x3A7A98, 0.9) }
        default:
            fillRound(ctx, R(x - u * 0.06, y, u * 0.12, u * 0.18), u * 0.03, RGBA(0x3A8AB0))
            for i in 0..<4 {
                let q = P(x + (CGFloat(i) - 1.5) * u * 0.08, y + u * (i % 2 == 0 ? 0.34 : 0.42))
                strokeLine(ctx, [P(x, y + u * 0.16), q], RGBA(0x3E7E3E), u * 0.02)
                SummerArt.daisy(ctx, q, u * 0.07, squash: 1)
            }
        }
    }
    /// A window box, hung below the sill so that it does not hide the window.
    override func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) {
        fillRect(ctx, R(p.x - width * 0.56, p.y - 5.4, width * 1.12, 3.6), SummerArt.c(0xB8693C))
        fillRect(ctx, R(p.x - width * 0.58, p.y - 2.4, width * 1.16, 0.8), SummerArt.c(0xD88A58))
        for _ in 0..<15 { fillCircle(ctx, P(p.x + r.range(-0.55, 0.55) * width, p.y + r.range(-3, 0.6)), r.range(0.9, 1.4), SummerArt.c(r.pick(SummerArt.greens))) }
        let hue = r.pick(SummerArt.blooms), other = r.pick(SummerArt.blooms)
        for i in 0..<15 {
            let q = P(p.x + (CGFloat(i) / 14 - 0.5) * width * 1.12, p.y + r.range(-4, 1.8))
            let rr = r.range(0.8, 1.2)
            fillCircle(ctx, q, rr, SummerArt.c(i % 3 == 0 ? other : hue))
            fillCircle(ctx, P(q.x - 0.2, q.y + 0.25), rr * 0.4, SummerArt.c(0xFFFFFF, 0.5))
        }
    }
    override var uppers: [Upper] { [.sills, .sills, .pieces, .plain] }
    override func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) {
        SummerArt.plainly { if r.chance(0.5) { SummerArt.sunflowerVase(ctx, b, height: s * 3.1, rng: &r) } else { SummerArt.potted(ctx, b, height: s * 2.9, rng: &r) } }
    }

    // MARK: Shops

    override func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        SummerShops.display(ctx, rc, kind, fx: fx, rng: &r)
    }
    override var extraShops: [ShopArt.Shop] { SummerShops.extra }
    override var boards: [Board] {
        [("SUMMER CONCERTS", "UNDER THE STARS", RGBA(0x5A1E7A), RGBA(0xE0508A), .white), ("BASEBALL TONIGHT", "FIRST PITCH 7:07", RGBA(0x0E2E86), RGBA(0x2A7AD8), .white),
         ("QUACK UNPLUGGED", "ONE NIGHT ONLY", RGBA(0xE0701E), RGBA(0xFFC83C), RGBA(0x2A1420)), ("SEE YOU AT", "THE EX", RGBA(0x0A6A6E), RGBA(0x2AC0A8), .white)]
    }

    // MARK: Grass, trees and what stands among them

    override var verge: Ground {
        Ground(rim: RGBA(0x86B85A), top: RGBA(0x5A8E42), upper: RGBA(0x407034), middle: RGBA(0x2A502C), bottom: RGBA(0x183422))
    }
    override var lawn: Ground {
        Ground(rim: RGBA(0x92C466), top: RGBA(0x66A04C), upper: RGBA(0x528C42), middle: RGBA(0x427638), bottom: RGBA(0x346032))
    }
    override func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        SummerArt.wildflowers(ctx, width: width, absX: absX, seed: seed, park: park, surface: surface)
    }

    private static let maple = StreetArt.Foliage(shade: [RGBA(0x1F5430), RGBA(0x275E36)], body: [RGBA(0x2F7A40), RGBA(0x388848), RGBA(0x429250)], light: [RGBA(0x6AB45C), RGBA(0x7CC264)])
    private static let locust = StreetArt.Foliage(shade: [RGBA(0x3E6E34), RGBA(0x4A7C38)], body: [RGBA(0x66A044), RGBA(0x74AE4C), RGBA(0x82BA54)], light: [RGBA(0xB0D868), RGBA(0xC2E47A)], density: 0.9)

    override func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var f = r.pick([StreetArt.Foliage.summer, SummerDressing.maple, SummerDressing.locust])
        if r.chance(0.25) { f.lights = lights.warm }
        return StreetArt.leafyTree(at: g, leaves: f, scale: scale, rng: &r)
    }
    override func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        var f = SummerDressing.maple
        f.lights = lights.festive
        return StreetArt.leafyTree(at: g, leaves: f, size: height / 215, scale: scale, rng: &r)
    }

    override func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? {
        var k = r.int(0, 9)
        if k == lastProp { k = (k + 3) % 10 }
        if k == 9 && !(dry && Env.isDay) { k = 1 }                                       // nobody waters the grass in the rain, or at midnight
        lastProp = k
        switch k {
        case 0, 7: return (SummerArt.patio(at: g, scale: scale, rng: &r), r.range(130, 210))
        case 1: return (SummerArt.sunflowers(at: g, scale: scale, rng: &r), r.range(100, 170))
        case 2: return (SummerArt.barrel(at: g, scale: scale, rng: &r), r.range(90, 160))
        case 3: return (SummerArt.hydrangea(at: g, scale: scale, rng: &r), r.range(100, 170))
        case 4: return (SummerArt.lemonade(at: g, scale: scale), r.range(120, 190))
        case 5: return (SummerArt.chairs(at: g, scale: scale, rng: &r), r.range(120, 190))
        case 6: return (SummerArt.bicycle(at: g, scale: scale, rng: &r), r.range(110, 180))
        case 8: return (SummerArt.goose(at: g, scale: scale, rng: &r), r.range(100, 170))
        default: return (SummerArt.sprinkler(at: g, scale: scale), r.range(140, 200))
        }
    }

    override func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var k = r.int(0, 3)
        if k == lastPiece { k = (k + 1) % 4 }
        if k == 0 && !(dry && !Env.isNight) { k = 2 }
        lastPiece = k
        switch k {
        case 0: return SummerArt.sprinkler(at: g, scale: scale)
        case 1: return SummerArt.picnic(at: g, scale: scale, plane: 0)
        case 2: return SummerArt.goose(at: g, scale: scale, rng: &r)
        default: return SummerArt.sunflowers(at: g, scale: scale, rng: &r)
        }
    }

    // MARK: Places

    override var route: [String] { ["shops", "arena", "shops", "beach", "shops", "park", "shops", "market", "shops", "ex", "shops", "square", "shops"] }
    override func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool {
        switch name {
        case "beach": SummerBeach.build(plan)
        case "ex": SummerFair.build(plan)
        default: return false
        }
        return true
    }

    override var market: Market {
        Market(title: "FARMERS' MARKET", wares: ["ONTARIO PEACHES", "SWEET CORN", "LEMONADE", "WILD BLUEBERRIES", "ICE POPS", "SUNFLOWERS", "FIELD TOMATOES", "CHERRIES",
                                                 "BUTTER TARTS", "HONEY", "GELATO", "KETTLE CORN", "STRAWBERRIES", "PICKLES"],
               board: RGBA(0x2E6A3A), ink: RGBA(0xFFF0B8), accents: [RGBA(0xE0503A), RGBA(0x2E8A5A), RGBA(0x2A7AA8), RGBA(0xE09A20)])
    }

    // MARK: In the air, and passing by

    override func ambience(_ depth: Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? { SummerSky.ambience(depth, wu: wu, scale: scale, rng: &r) }
    override func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { SummerSky.flyover(scene, at: t) }
    override var flyoverEvery: ClosedRange<CGFloat> { Env.isNight ? 75...170 : 60...130 }
    override func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { SummerFolk.passerby(scene, at: t) }
    override var passerbyEvery: ClosedRange<CGFloat> { 30...70 }

    // MARK: Quack

    override func purchase(_ kind: ShopArt.Display) -> Carry? {
        switch kind {
        case .toys: return SummerGear.beachBall
        case .tree: return SummerGear.pail
        case .gifts: return SummerGear.pinwheel
        case .pub: return SummerGear.watermelon
        case .bakery: return SummerGear.twoScoops
        case .cafe: return dry ? SummerGear.icePop : super.purchase(kind)
        default: return super.purchase(kind)
        }
    }
    override func outfit(rng r: inout RNG) -> [Wear]? { r.chance(0.6) ? [SummerGear.sunHat, SummerGear.garland] : [SummerGear.cap] }
    override var treat: Carry? {
        treats += 1
        return treats % 2 == 1 ? SummerGear.lemonade : SummerGear.oneScoop
    }

    override var acts: [Act] { QuackDirector.everydayActs + SummerActs.all }
}
