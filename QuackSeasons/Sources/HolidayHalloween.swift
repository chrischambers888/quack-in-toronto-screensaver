import AppKit
import QuartzCore

/// Halloween, 15 to 31 October, laid over the fall: the leaves go on turning and coming down, and among them
/// stand pumpkins with candles in, a good many bats, and a castle that is not there for the rest of the year.
final class HalloweenDressing: Dressing {

    // MARK: Lights

    override var lights: Lights {
        Lights(festive: [RGBA(0xFF8A1E), RGBA(0xA24DFF), RGBA(0xFF8A1E), RGBA(0x62F05A), RGBA(0xA24DFF), RGBA(0xFFB23A)],
               pair: [RGBA(0xFF8A1E), RGBA(0xA24DFF)], warm: [RGBA(0xFFCF86), RGBA(0xFFB45A)], garland: RGBA(0x1E1430), strings: 0.82, garlands: true)
    }
    override var tower: [(shaft: RGBA, pod: RGBA)] {
        [(RGBA(0xFF7A14), RGBA(0xA24DFF)), (RGBA(0x8A3AFF), RGBA(0xFF8A1E)), (RGBA(0x4CE04A), RGBA(0xFF8A1E))]
    }
    override var flood: [RGBA] { [RGBA(0xFF7A14), RGBA(0x9A3DFF), RGBA(0x58E84E)] }

    // MARK: Ornaments on buildings

    override func eaves(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint) {             // bats and little pumpkins, turn about, on threads
        let n = 8, step = (b.x - a.x) / CGFloat(n)
        for i in 0..<n {
            let x = a.x + (CGFloat(i) + 0.5) * step, drop: CGFloat = i % 2 == 0 ? 2.2 : 3.4
            strokeLine(ctx, [P(x, a.y), P(x, a.y - drop)], HalloweenArt.black, 0.35)
            if i % 2 == 0 {
                HalloweenArt.fill(ctx, HalloweenArt.bat(P(x, a.y - drop - 1.2), 4), HalloweenArt.black)
            } else {
                HalloweenArt.pumpkin(ctx, P(x, a.y - drop - 4.6), w: 5.4, HalloweenArt.paint(0xF57E1A))
                HalloweenArt.carve(ctx, P(x, a.y - drop - 4.6), w: 5.4, face: i % 4, lit: Light.lamp)
            }
        }
    }
    override func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) { HalloweenArt.wreath(ctx, at: c, radius: radius, rng: &r) }
    override func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) { HalloweenArt.knot(ctx, c, s) }
    override func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) { HalloweenArt.motif(ctx, c, s, color) }
    override func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { HalloweenShops.doorstep(ctx, b, height: height, fx: fx, rng: &r) }
    override func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { HalloweenShops.windowPiece(ctx, b, height: height, fx: fx, rng: &r) }
    override func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) { HalloweenShops.upstairs(ctx, rc, rng: &r) }
    override func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) { HalloweenShops.sill(ctx, p, width: width, rng: &r) }
    override var uppers: [Upper] { [.sills, .pieces, .pieces, .wreaths] }

    override func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        HalloweenShops.display(ctx, rc, kind, fx: fx, rng: &r)
    }

    override var extraShops: [ShopArt.Shop] {
        [.init(name: "THE COSTUME CUPBOARD", kind: .fashion, font: "Copperplate-Bold"), .init(name: "BATHURST BROOMS", kind: .tree, font: "Rockwell-Bold"),
         .init(name: "POTIONS ON SPADINA", kind: .gifts, font: "Didot-Bold"), .init(name: "TRICK OR SWEET", kind: .bakery, font: "AmericanTypewriter-Bold"),
         .init(name: "FANGS & CAPES", kind: .fashion, font: "Baskerville-Bold")] + (base?.extraShops ?? [])
    }

    override var boards: [Board] {
        [("HAPPY HALLOWEEN", "TORONTO", RGBA(0xD8560E), RGBA(0xFF9A2E), RGBA(0x1E1028)), ("MONSTER MASH", "DOORS 7:00 · BRING A HEAD", RGBA(0x2E1260), RGBA(0x6A2AC0), RGBA(0xFFB84A)),
         ("GHOSTS v. GOBLINS", "TONIGHT · NO BOOING", RGBA(0x143A1E), RGBA(0x2E8A3A), RGBA(0xF4FFE0)), ("QUACK-O'-LANTERN", "ON ICE · SOLD OUT", RGBA(0xE0A820), RGBA(0xF9D84E), RGBA(0x20242E))]
    }
    override func arenaFront(_ ctx: CGContext, fx: FX, rng r: inout RNG) { HalloweenShops.arena(ctx, fx: fx, rng: &r) }

    override var market: Market {
        Market(title: "HALLOWEEN MARKET", wares: ["CANDY APPLES", "PUMPKIN PIE", "WITCH'S BREW", "BOO-TINE", "BAT WINGS", "SPIDER TARTS", "EYEBALL SOUP", "HOT CIDER", "GHOST TOASTIES",
                                                  "SWAMP JUICE", "FANG FLOSS", "MONSTER MUNCH", "GRAVE-Y FRIES", "PEAMEAL BATS"],
               board: RGBA(0x3A1660), ink: RGBA(0xFFB04A), accents: [RGBA(0xD8660E), RGBA(0x5E2A9A), RGBA(0x2A6A34), RGBA(0x2A1E38)])
    }

    // MARK: Trees and things on the grass

    override func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        base?.litter(ctx, width: width, absX: absX, seed: seed, park: park, surface: surface)
        let tile = Int((absX / 40).rounded())
        for i in 0..<Int(width / 40) {
            let k = tile &+ i, roll = hash01(k, seed &+ 61)
            guard roll < 0.34 else { continue }
            let x = CGFloat(i) * 40 + 8 + 24 * hash01(k, seed &+ 62), top = surface(x)
            let y = park ? top - 1 - 4 * hash01(k, seed &+ 63) : top - 3 - 26 * hash01(k, seed &+ 63)
            let c = HalloweenArt.sugar[Int(hash01(k, seed &+ 64) * CGFloat(HalloweenArt.sugar.count)) % HalloweenArt.sugar.count], rot = hash01(k, seed &+ 65) * 3
            if roll < 0.13 {                                            // sweets, where somebody's bag had a hole in it
                for j in 0..<2 { HalloweenArt.sweet(ctx, P(x + CGFloat(j) * 7, y + CGFloat(j) * 1.4), 1.5, HalloweenArt.paint(j == 0 ? c : HalloweenArt.sugar[(k & 1) + 1]), rot: rot + CGFloat(j)) }
            } else if roll < 0.2 {
                for j in 0..<3 { HalloweenArt.candyCorn(ctx, P(x + CGFloat(j) * 4, y + CGFloat(j % 2)), 3, rot: rot + CGFloat(j) * 1.7) }
            } else if roll < 0.27 {                                     // toadstools
                for (dx, s) in [(CGFloat(0), CGFloat(1)), (5, 0.7)] {
                    fillRect(ctx, R(x + dx - 0.8 * s, y, 1.6 * s, 3.4 * s), HalloweenArt.paint(0xF0E6D4))
                    HalloweenArt.fill(ctx, HalloweenArt.curve([P(x + dx - 3 * s, y + 3 * s), P(x + dx, y + 6.4 * s), P(x + dx + 3 * s, y + 3 * s), P(x + dx, y + 2.7 * s)]), HalloweenArt.paint(0x8A3AC8))
                    for q: CGFloat in [-1.2, 0.5] { fillCircle(ctx, P(x + dx + q * s, y + 4.2 * s), 0.5 * s, HalloweenArt.paint(0xF0E6D4)) }
                }
            } else {                                                    // a bone
                HalloweenArt.limb(ctx, [P(x - 3, y), P(x + 3, y + 1)], 1.1, HalloweenArt.paint(HalloweenArt.bone), outline: 0.2)
            }
        }
    }

    override func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        if r.chance(0.5) { return super.tree(at: g, scale: scale, rng: &r) }
        return HalloweenStreet.gnarled(at: g, height: r.range(165, 205), grand: false, lit: r.chance(0.75), scale: scale, rng: &r)
    }

    override func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        r.chance(0.5) ? HalloweenStreet.gnarled(at: g, height: height, grand: true, lit: true, scale: scale, rng: &r)
                      : HalloweenStreet.pumpkinHill(at: g, height: height * 0.92, scale: scale, rng: &r)
    }

    private var turn = 0                                                // so that the same thing does not come by twice running
    override func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? {
        if r.chance(0.42) { return base?.prop(at: g, scale: scale, rng: &r) }
        turn += r.int(1, 3)
        return HalloweenStreet.prop(HalloweenStreet.all[(turn * 3) % HalloweenStreet.all.count], at: g, scale: scale, rng: &r)
    }

    override func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        switch r.int(0, 4) {
        case 0, 1: return HalloweenStreet.graves(at: g, count: 1, k: 0.62, scale: scale, rng: &r)
        case 2: return HalloweenStreet.jacks([.init(x: 0, y: 0, w: 20, face: r.int(0, 9)), .init(x: -13, y: -1, w: 12, face: r.int(0, 7), skin: 0xF2E4CC)], at: g, scale: scale, rng: &r)
        case 3: return HalloweenStreet.hand(at: g, coffee: false, scale: scale, rng: &r)
        default: return base?.parkPiece(at: g, scale: scale, rng: &r) ?? HalloweenStreet.graves(at: g, count: 1, k: 0.62, scale: scale, rng: &r)
        }
    }

    // MARK: The route

    /// The castle comes first, so that nobody who only glances at the screen goes without it.
    override var route: [String] {
        var out = base?.route ?? super.route
        out.insert(contentsOf: [HalloweenHouse.place, "shops"], at: min(1, out.count))
        return out
    }
    override func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool {
        guard name == HalloweenHouse.place else { return base?.segment(name, plan: plan, rng: &r) ?? false }
        HalloweenHouse.segment(plan)
        return true
    }

    // MARK: Quack

    override var attire: [Wear] { HalloweenCostumes.todays }
    override var usual: Carry? { Env.raining ? super.usual : .halloweenPail }
    override func outfit(rng r: inout RNG) -> [Wear]? { HalloweenCostumes.dinosaur }
    override var acts: [Act] { super.acts + HalloweenActs.all }
    override var treat: Carry? { .halloweenApple }
    override func purchase(_ kind: ShopArt.Display) -> Carry? {
        switch kind {
        case .bakery: return .halloweenApple
        case .gifts: return .halloweenPotion
        case .tree: return .halloweenBroom
        case .flowers, .toys: return .halloweenLantern
        default: return super.purchase(kind)
        }
    }

    // MARK: The air, and who is about

    override func ambience(_ depth: Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        let under = base?.ambience(depth, wu: wu, scale: scale, rng: &r), mine = HalloweenSky.air(depth, wu: wu, scale: scale, rng: &r)
        guard let under, let mine else { return under ?? mine }
        under.addSublayer(mine)
        return under
    }
    override func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { HalloweenSky.flyover(scene, at: t) }
    override var flyoverEvery: ClosedRange<CGFloat> { 90...210 }
    override func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { HalloweenFolk.passerby(scene, at: t) }
    override var passerbyEvery: ClosedRange<CGFloat> { 25...70 }
}
