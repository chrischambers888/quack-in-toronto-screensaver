import AppKit
import QuartzCore

/// Winter, 2 January to 31 March: cold white and ice-blue light, warm windows, and plenty to do in the snow.
///
/// The drawing is in WinterArt (ornaments and shop windows), WinterStreet (what stands about),
/// WinterPlaces (the ice festival and the hill), WinterLife (what goes by) and WinterActs (Quack).
final class WinterDressing: Dressing {

    // MARK: Light

    override var lights: Lights {
        Lights(festive: [WinterArt.ice, WinterArt.pale, WinterArt.ice, WinterArt.violet, WinterArt.ice, WinterArt.aqua],
               pair: [WinterArt.ice, RGBA(0x78B8FF)], warm: [RGBA(0xFFE2A0), RGBA(0xFFEFC8)], garland: nil, strings: 0.42, garlands: false)
    }
    override var tower: [(shaft: RGBA, pod: RGBA)] {
        if WinterArt.valentine { return [(RGBA(0xFF4F7E), RGBA(0xFFD8E4)), (RGBA(0xF4F6FF), RGBA(0xFF3A5C)), (RGBA(0xB47CFF), RGBA(0xFF6A9A))] }
        if WinterArt.patrick { return [(RGBA(0x2FE07A), RGBA(0xF4FFF6)), (RGBA(0x30D8A8), RGBA(0x8CFF9A))] }
        return [(RGBA(0x28D6C4), RGBA(0x9A7CFF)), (RGBA(0x8A6CFF), RGBA(0x5CF0D0)), (RGBA(0x4AA8FF), RGBA(0xE6F3FF)), (RGBA(0x36E0A0), RGBA(0x62B4FF))]
    }
    override var flood: [RGBA] { [RGBA(0x3E9CFF), RGBA(0xEAF4FF), RGBA(0x8E74FF)] }

    // MARK: Ornaments

    /// The same place is asked for at very different sizes, and a banner suits a lamp post better than a hoop of twigs.
    override func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) {
        switch radius {
        case 13.2...: WinterArt.sticksBadge(ctx, at: c, radius: radius)               // by the arena's doors
        case 8.55..<9: WinterArt.lampBanners(ctx, at: c)                              // lamp posts
        case 7...: WinterArt.litFlake(ctx, at: c, radius: radius)                     // the hotel and the old city hall
        default:
            if radius > 3.7 && radius < 3.85 && r.chance(0.4) {                      // a shop door
                WinterArt.hungSkates(ctx, at: c, radius: radius, white: r.chance(0.5))
            } else {
                WinterArt.twigWreath(ctx, at: c, radius: radius, rng: &r)
            }
        }
    }
    override func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) { WinterArt.flake(ctx, c, s * 0.9, RGBA(0xF4FAFF)) }
    override func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { WinterArt.planter(ctx, b, height: height, fx: fx, rng: &r) }
    override func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { WinterArt.branches(ctx, b, height: height, fx: fx, rng: &r) }
    override func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        if WinterArt.valentine { fillPoly(ctx, WinterArt.heart(c, s * 0.95), color) } else { WinterArt.flake(ctx, c, s, color) }
    }
    override func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        if !WinterArt.upstairs(ctx, rc, rng: &r) { super.upstairs(ctx, rc, rng: &r) }
    }
    override func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) { WinterArt.sill(ctx, p, width: width, rng: &r) }
    override var uppers: [Upper] { [.sills, .pieces, .sills, .plain, .wreaths] }
    override func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) { WinterArt.amaryllis(ctx, b, s, rng: &r) }
    override func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        WinterArt.display(ctx, rc, kind, fx: fx, rng: &r)
    }

    override var extraShops: [ShopArt.Shop] {
        let all: [ShopArt.Shop] = [
            .init(name: "THE SHARP EDGE", kind: .hockey, font: "AvenirNextCondensed-Heavy"), .init(name: "LADLE & BOWL SOUPS", kind: .cafe, font: "Rockwell-Bold"),
            .init(name: "THE ODD MITTEN", kind: .fashion, font: "AmericanTypewriter-Bold"), .init(name: "SLED & SNOWSHOE", kind: .tree, font: "Copperplate-Bold"),
            .init(name: "LONG JOHN'S UNDERTHINGS", kind: .fashion, font: "Baskerville-Bold")]
        // the first one is always near the start of the street, so they take it in turns by the hour
        let turn = Int(Env.now.date.timeIntervalSince1970 / 3600) % all.count
        return Array(all[turn...] + all[..<turn])
    }
    override var boards: [Board] {
        var list: [Board] = [("HOCKEY TONIGHT", "PUCK DROP 7:00", RGBA(0xF4F6FA), RGBA(0xCFDCF6), RGBA(0x143C9A)),
                             ("BASKETBALL", "TIP-OFF 7:30", RGBA(0x4A1A78), RGBA(0x8A44C8), .white),
                             ("QUACK ON ICE", "TONIGHT · SOLD OUT", RGBA(0x0E5C7E), RGBA(0x2FB4C8), .white),
                             ("BUNDLE UP", "IT'S A DRY COLD", RGBA(0x0E2E86), RGBA(0x4A8CE8), .white)]
        if WinterArt.valentine { list.append(("BE MINE", "TORONTO", RGBA(0xA01838), RGBA(0xF0507A), .white)) }
        if WinterArt.thaw > 0.5 { list.append(("PLAYOFF PUSH", "BELIEVE", RGBA(0x143C9A), RGBA(0x3A78E0), .white)) }
        return list
    }

    // MARK: Underfoot

    /// The snow is clean in January and has seen better days by the end of March.
    private func tired(_ c: UInt32, _ old: UInt32) -> RGBA { RGBA(c).mix(RGBA(old), WinterArt.thaw * 0.8) }

    override var verge: Ground {
        Ground(rim: tired(0xF2F6FF, 0xE0E2E8), top: tired(0xC3D0F5, 0xB4BACC), upper: tired(0xA9B8EA, 0x959CB8), middle: tired(0x6D7DC0, 0x62698E), bottom: RGBA(0x2B3572), glints: true)
    }
    override var lawn: Ground {
        Ground(rim: tired(0xF4F7FF, 0xE4E6EC), top: tired(0xE2EAFF, 0xCED3E0), upper: tired(0xC6D2F6, 0xB2B8CC), middle: tired(0xA9B8EA, 0x989FBA), bottom: RGBA(0x8C9CD6), glints: true)
    }
    override func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        WinterStreet.litter(ctx, width: width, absX: absX, seed: seed, park: park, surface: surface)
    }
    override var frozen: Bool { true }

    // MARK: Standing about

    override func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed { WinterStreet.tree(at: g, scale: scale, rng: &r) }
    override func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed { WinterPlaces.lightTree(at: g, height: height, scale: scale, rng: &r) }

    override func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? {
        switch r.int(0, 19) {
        case 0...6: return (WinterStreet.snowPerson(r.pick(WinterStreet.Person.allCases), at: g, scale: scale, rng: &r), r.range(120, 200))
        case 7...10: return (StreetArt.fir(at: g, height: r.range(46, 78), decorated: false, grand: false, scale: scale, rng: &r), r.range(90, 170))
        case 11, 12: return (WinterStreet.sledInDrift(at: g, scale: scale, rng: &r), r.range(110, 180))
        case 13, 14: return (WinterStreet.feeder(at: g, scale: scale, rng: &r), r.range(110, 180))
        case 15, 16: return (WinterStreet.fencePost(at: g, scale: scale, rng: &r), r.range(130, 190))
        case 17: return (WinterStreet.fort(at: g, scale: scale, rng: &r), r.range(140, 200))
        default: return nil
        }
    }
    override func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        WinterStreet.snowPerson(r.pick(WinterStreet.Person.allCases), at: g, scale: scale, rng: &r)
    }

    // MARK: Places

    override var route: [String] {
        // the ice has gone by the last week of March, and the festival with it
        WinterArt.thaw > 0.7 ? ["shops", "hill", "shops", "arena", "shops", "park", "shops", "market", "shops", "square"]
            : ["shops", "icefestival", "shops", "arena", "shops", "hill", "shops", "market", "shops", "square", "shops", "park"]
    }
    override func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool {
        switch name {
        case "icefestival": WinterPlaces.iceFestival(plan, rng: &r)
        case "hill": WinterPlaces.hill(plan, rng: &r)
        default: return false
        }
        return true
    }
    override var market: Market {
        Market(title: "WINTER MARKET", wares: ["HOT CHOCOLATE", "MAPLE TAFFY", "POUTINE", "TOURTIÈRE", "PEA SOUP", "BUTTER TARTS", "HOT CIDER", "GRILLED CHEESE", "DUMPLINGS",
                                               "MITTENS", "PEAMEAL BACON", "ROTI", "BEESWAX CANDLES", "MINI DONUTS", "WOOLLY SOCKS"],
               board: RGBA(0x174A7C), ink: RGBA(0xEAF6FF), accents: [RGBA(0x1B5E92), RGBA(0x5048A0), RGBA(0xA82A3C), RGBA(0x1F6E72)])
    }

    // MARK: Going by

    override func ambience(_ depth: Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? { WinterLife.diamondDust(depth, wu: wu, scale: scale, rng: &r) }
    override func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { WinterLife.flyover(scene, at: t) }
    override var flyoverEvery: ClosedRange<CGFloat> { 100...210 }
    override func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { WinterLife.passerby(scene, at: t) }
    override var passerbyEvery: ClosedRange<CGFloat> { 30...70 }

    // MARK: Quack

    override var acts: [Act] { QuackDirector.everydayActs + QuackDirector.snowActs + QuackDirector.winterActs.filter { $0.name != "winterlick" || route.contains("icefestival") } }
    override func purchase(_ kind: ShopArt.Display) -> Carry? {
        switch kind {
        // skates more often than not; the usual stick the rest of the time
        case .hockey: return hash01(Int(Env.now.date.timeIntervalSince1970 / 60), 5) < 0.6 ? .winterSkates : nil
        case .tree: return .winterShovel
        default: return nil
        }
    }
    override func outfit(rng r: inout RNG) -> [Wear]? {
        switch r.int(0, 3) {
        case 0: return [.winterParka, .winterHood]
        case 1: return [.winterBalaclava, .scarf]
        default: return nil
        }
    }
    override var treat: Carry? { .winterChocolate }
}
