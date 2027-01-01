import AppKit
import QuartzCore

/// Spring, 1 April to 1 July: from the last cold days and the first crocuses, through the cherry blossom in High Park,
/// to roses, strawberries and Canada's birthday. How far on everything is comes from `SpringTime`.
final class SpringDressing: Dressing {

    private var stage: SpringTime.Stage { SpringTime.stage }

    // MARK: Lights

    override var lights: Lights {
        if SpringTime.nearlyCanadaDay {
            return Lights(festive: [RGBA(0xFF4A56), RGBA(0xFFF6EC)], pair: [RGBA(0xFF4A56), RGBA(0xFFF6EC)], warm: [RGBA(0xFFE2A0)], garland: RGBA(0x3E7A3C), strings: 0.5, garlands: true)
        }
        return Lights(festive: [RGBA(0xFFA8CC), RGBA(0xFFE48A), RGBA(0xB8F0B0), RGBA(0xA8D8FF), RGBA(0xDCC0FF)], pair: [RGBA(0xFFB8D4), RGBA(0xFFF4E0)],
                      warm: [RGBA(0xFFE2A0)], garland: RGBA(0x3E7A3C), strings: 0.4, garlands: true)
    }
    override var tower: [(shaft: RGBA, pod: RGBA)] {
        if SpringTime.nearlyCanadaDay { return [(RGBA(0xFF2F40), RGBA(0xF4F6FF)), (RGBA(0xF4F0F4), RGBA(0xFF2F40))] }
        return [(RGBA(0xF48CBC), RGBA(0xFFE6F0)), (RGBA(0x8CD890), RGBA(0xFFF0B0)), (RGBA(0xB49AF0), RGBA(0xF8C8E0)), (RGBA(0x8CC4F4), RGBA(0xF4F8FF))]
    }
    override var flood: [RGBA] { SpringTime.nearlyCanadaDay ? [RGBA(0xFF3848), RGBA(0xF4F4FA), RGBA(0xFF3848)] : [RGBA(0xF490BE), RGBA(0xF4F0FA), RGBA(0x8ADC98)] }

    // MARK: Ornaments

    override func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) {
        if radius > 7 { SpringDecor.baskets(ctx, at: c, rng: &r) } else { SpringDecor.wreath(ctx, at: c, radius: radius, rng: &r) }
    }
    override func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) { SpringDecor.knot(ctx, c, s) }
    override func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { SpringDecor.pot(ctx, b, height: height, rng: &r) }
    override func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { SpringDecor.arrangement(ctx, b, height: height, rng: &r) }
    override func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        if SpringTime.nearlyCanadaDay { fillPoly(ctx, mapleLeaf(P(c.x, c.y - s), s * 2), color) } else { SpringFlora.blossom(ctx, c, s, petal: color, heart: color.scaled(0.62), turn: .pi / 2) }
    }
    override func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) { SpringDecor.upstairs(ctx, rc, rng: &r) }
    override func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) { SpringDecor.windowBox(ctx, p, width: width, rng: &r) }
    override var uppers: [Upper] { [.sills, .sills, .pieces, .plain] }
    override func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) { SpringDecor.bloom(ctx, b, s, rng: &r) }
    override func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool { SpringDecor.display(ctx, rc, kind, rng: &r) }

    override var extraShops: [ShopArt.Shop] {
        [.init(name: "TULIP & TWINE", kind: .flowers, font: "Didot-Bold"), .init(name: stage == .green ? "THE STRAW HAT" : "PUDDLE & SON RAINWEAR", kind: .fashion, font: "Copperplate-Bold"),
         .init(name: "THE POTTING SHED", kind: .tree, font: "Rockwell-Bold"), .init(name: "SAKURA TEA ROOM", kind: .cafe, font: "Futura-Medium"),
         .init(name: "WREN & WILLOW", kind: .gifts, font: "Baskerville-Bold")]
    }

    override var boards: [Board] {
        let pink = (RGBA(0xB83A74), RGBA(0xF28CB6)), grass = (RGBA(0x1E6A3C), RGBA(0x5CB45A)), sky = (RGBA(0x0E3A8A), RGBA(0x3A86DC)), red = (RGBA(0x9A1420), RGBA(0xE0303C))
        if SpringTime.canadaDay { return [("HAPPY", "CANADA DAY", red.0, red.1, .white), ("FIREWORKS", "TONIGHT · BY THE LAKE", sky.0, sky.1, .white)] }
        if SpringTime.nearlyCanadaDay { return [("CANADA DAY", "PICNIC · JULY 1", red.0, red.1, .white), ("BASEBALL", "AT THE DOME · 7:07", sky.0, sky.1, .white), ("QUACK IN BLOOM", "SOLD OUT", grass.0, grass.1, .white)] }
        switch stage {
        case .buds: return [("HOCKEY PLAYOFFS", "ROUND ONE · 7:00", sky.0, sky.1, .white), ("HOME OPENER", "BASEBALL AT THE DOME", RGBA(0xE8ECF6), RGBA(0xC8D8F4), RGBA(0x143C9A)), ("SPRING IS", "NEARLY HERE", grass.0, grass.1, .white)]
        case .blossom: return [("CHERRY BLOSSOMS", "PEAK BLOOM · HIGH PARK", pink.0, pink.1, .white), ("HOCKEY PLAYOFFS", "GAME 7 · PUCK DROP 7:00", sky.0, sky.1, .white), ("QUACK IN BLOOM", "SPRING TOUR · SOLD OUT", RGBA(0xE0A820), RGBA(0xF9D84E), RGBA(0x20242E))]
        case .green: return [("BASEBALL", "AT THE DOME · 7:07", sky.0, sky.1, .white), ("ROSE SHOW", "THIS WEEKEND", pink.0, pink.1, .white), ("QUACK IN BLOOM", "ENCORE · SOLD OUT", grass.0, grass.1, .white)]
        }
    }

    /// Long beds of flowers under the windows of the arena.
    override func arenaFront(_ ctx: CGContext, fx: FX, rng r: inout RNG) {
        for s: CGFloat in [-1, 1] {
            let x = s < 0 ? CGFloat(-214) : 72
            SpringFlora.bank(ctx, P(x + 2, 5), width: 138, height: 12.5, kinds: SpringFlora.bedding.filter { $0 != .allium && $0 != .lupin }, gap: 0.3, rng: &r)
            fillRect(ctx, R(x, -1, 142, 6.4), SpringDecor.lit(0xB8B2A8))
            fillRect(ctx, R(x, 4.6, 142, 1), SpringDecor.lit(0xDAD4C8))
            fillRect(ctx, R(x, -1, 142, 1.4), SpringDecor.lit(0x8A857E))
        }
    }

    /// Bunting on the bandstand, in four swags.
    override func eaves(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint) {
        for i in 0..<4 { SpringDecor.bunting(ctx, P(lerp(a.x, b.x, CGFloat(i) / 4), a.y), P(lerp(a.x, b.x, CGFloat(i + 1) / 4), a.y), sag: 2.2, flag: 4) }
    }

    // MARK: The ground

    override var verge: Ground { SpringGround.look(lawn: false) }
    override var lawn: Ground { SpringGround.look(lawn: true) }
    override func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        SpringGround.litter(ctx, width: width, absX: absX, seed: seed, park: park, surface: surface)
    }

    // MARK: Trees

    override func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        SpringTrees.tree(SpringTrees.anyKind(&r), at: g, scale: scale, rng: &r)
    }
    override func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        SpringTrees.tree(.kanzan, at: g, size: height / 196, lanterns: true, scale: scale, rng: &r)
    }

    override func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? { SpringPlaces.prop(at: g, scale: scale, rng: &r) }
    override func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed { SpringPlaces.parkPiece(at: g, scale: scale, rng: &r) }

    // MARK: Places

    override var route: [String] { ["shops", "arena", "shops", "springgarden", "shops", "market", "shops", "square", "shops", "park"] }
    override func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool {
        guard name == "springgarden" else { return false }
        SpringGarden.build(plan, rng: &r)
        return true
    }

    override var market: Market {
        let wares: [String]
        switch stage {
        case .buds: wares = ["MAPLE TAFFY", "DAFFODILS", "PEA SOUP", "SEED PACKETS", "MAPLE SYRUP", "PANCAKES", "PUSSY WILLOW", "HOT CROSS BUNS", "BUTTER TARTS", "PEAMEAL BACON", "HONEY", "PANSIES"]
        case .blossom: wares = ["TULIPS", "RHUBARB TARTS", "SEEDLINGS", "LILAC", "FIDDLEHEADS", "ASPARAGUS", "SAKURA MOCHI", "BUTTER TARTS", "MAPLE TAFFY", "PEAMEAL BACON", "HONEY", "HERBS"]
        case .green: wares = ["PEONIES", "STRAWBERRIES", "RHUBARB TARTS", "ROSES", "SWEET PEAS", "LEMONADE", "BUTTER TARTS", "ASPARAGUS", "HONEY", "PEAMEAL BACON", "ICE CREAM", "TOMATO PLANTS"]
        }
        return Market(title: "FLOWER MARKET", wares: wares, board: SpringTime.nearlyCanadaDay ? RGBA(0xA81C28) : RGBA(0x2A6A48), ink: RGBA(0xFFF0CE), accents: [RGBA(0xC8487E), RGBA(0x3E8A52), RGBA(0x7A5AB0), RGBA(0xC88A2A)])
    }

    // MARK: Air and sky

    override func ambience(_ depth: Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? { SpringLife.air(depth, wu: wu, scale: scale, rng: &r) }
    override func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { SpringLife.flyover(scene, at: t) }
    override var flyoverEvery: ClosedRange<CGFloat> { SpringTime.canadaDay && !Env.isDay ? 6...18 : 70...150 }
    override func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { SpringLife.passerby(scene, at: t) }
    override var passerbyEvery: ClosedRange<CGFloat> { 20...55 }

    // MARK: Quack

    override var acts: [Act] { QuackDirector.everydayActs + QuackDirector.springActs }

    override func purchase(_ kind: ShopArt.Display) -> Carry? {
        switch kind {
        case .flowers: return stage == .buds ? .springDaffodils : (stage == .blossom ? .springTulips : .springPeonies)
        case .tree: return .springSeedling
        case .toys: return .springPinwheel
        case .hockey: return stage == .buds ? nil : .springBat
        case .bakery: return .springTart
        default: return nil
        }
    }
    override func outfit(rng r: inout RNG) -> [Wear]? {
        if Env.raining { return [.springRaincoat, .springSouwester] }
        if Env.snowy { return nil }
        let warm = stage == .green ? [[Wear.springStraw, .springKerchief], [.springStraw], [.springCap], [.springCrown]] : [[.springStraw, .springKerchief], [.springCrown], [.springCap]]
        return r.pick(stage == .buds ? [[.springRaincoat, .springSouwester], [.springCrown], [.springCap]] : warm)
    }
    override var treat: Carry? { stage == .buds ? .springTaffy : (stage == .blossom ? .springTart : .springCone) }
}
