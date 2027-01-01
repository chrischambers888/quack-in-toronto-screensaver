import AppKit
import QuartzCore

/// How the city is dressed for a season or a holiday.
///
/// The buildings, the street and Quack are the same all year. Everything that changes (what hangs
/// on the doors, stands on the grass, fills the shop windows, drifts through the air, crosses the
/// sky, and what Quack gets up to) is asked of `Env.dressing`. Each season is a subclass in its
/// own file, and so is each holiday. A holiday is laid over the season it falls in: whatever it
/// does not change is passed down to `base`, and what no season changes ends up here.
///
/// Conventions: `ctx` drawing uses the caller's coordinates. Colours are the night-time ones; the
/// caller's bitmap is re-lit for the time of day afterwards. A function that makes its own bitmaps
/// passes `tone: Light.near` to `makeBitmap` for solid things and no tone for things that glow.
class Dressing {

    /// The season underneath, if this is a holiday.
    let base: Dressing?
    init(over base: Dressing? = nil) { self.base = base }

    static func make(_ c: Conditions) -> Dressing {
        let season: Dressing
        switch c.season {
        case .winter: season = WinterDressing()
        case .spring: season = SpringDressing()
        case .summer: season = SummerDressing()
        case .fall: season = FallDressing()
        }
        switch c.holiday {
        case .christmas?: return ChristmasDressing(over: season)
        case .halloween?: return HalloweenDressing(over: season)
        case .easter?: return EasterDressing(over: season)
        case nil: return season
        }
    }

    // MARK: - Lights

    struct Lights {
        var festive: [RGBA]                 // the main string of bulbs, in order along the wire
        var pair: [RGBA]                    // a simpler two-colour string
        var warm: [RGBA]                    // plain bulbs: markets, lamps overhead
        var garland: RGBA?                  // the greenery a garland is made of; nil for a bare wire
        var strings: CGFloat                // how many shops hang lights along their eaves, 0…1
        var garlands: Bool                  // whether shops without an awning hang a garland over the window
    }
    /// None of the lists may be empty.
    var lights: Lights {
        base?.lights ?? Lights(festive: [RGBA(0xFFE2A0)], pair: [RGBA(0xFFE2A0), RGBA(0xFFF1D0)], warm: [RGBA(0xFFE2A0)],
                               garland: nil, strings: 0.15, garlands: false)
    }

    /// The CN Tower's light show: colour of the shaft and of the pod, one pair after another.
    var tower: [(shaft: RGBA, pod: RGBA)] {
        base?.tower ?? [(RGBA(0xFF2F40), RGBA(0xF4F6FF)), (RGBA(0x4AA0FF), RGBA(0xBFDCFF)), (RGBA(0xBFDCFF), RGBA(0xFF3A48))]
    }

    /// Three floodlight colours, left to right, for the dome, City Hall and the tower crowns.
    var flood: [RGBA] { base?.flood ?? [RGBA(0x4A8CFF), RGBA(0xEAF0FF), RGBA(0xFF3848)] }

    // MARK: - Ornaments on buildings (drawn into the building's own picture)

    /// Something round hung on a door, a lamp post or a façade, filling a circle of `radius`.
    func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) { base?.wreath(ctx, at: c, radius: radius, rng: &r) }

    /// Tied at each swag of a garland.
    func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) { base?.knot(ctx, c, s) }

    /// What stands either side of a shop door. `b` is the middle of the foot of the pot.
    func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) {
        if let base { base.pot(ctx, b, height: height, fx: fx, rng: &r); return }
        // a clipped box bush
        fillPoly(ctx, [P(b.x - 2.6, b.y + 4.2), P(b.x + 2.6, b.y + 4.2), P(b.x + 2, b.y), P(b.x - 2, b.y)], RGBA(0x7A3A22))
        fillRect(ctx, R(b.x - 0.4, b.y + 4, 0.8, height * 0.4), RGBA(0x3A2414))
        let c = P(b.x, b.y + height * 0.68)
        fillCircle(ctx, c, height * 0.25, RGBA(0x1C4A2C))
        fillCircle(ctx, P(c.x - height * 0.05, c.y + height * 0.05), height * 0.17, RGBA(0x2E6A3C))
        for _ in 0..<7 { fillCircle(ctx, P(c.x + r.range(-0.17, 0.17) * height, c.y + r.range(-0.17, 0.17) * height), 0.55, RGBA(0x4E8A50)) }
    }

    /// The centrepiece of a shop window, a bandstand or a rooftop: as tall as `height`, standing on `b`.
    func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) {
        if let base { base.windowPiece(ctx, b, height: height, fx: fx, rng: &r); return }
        // a big leafy houseplant
        let h = height
        fillPoly(ctx, [P(b.x - h * 0.13, b.y + h * 0.22), P(b.x + h * 0.13, b.y + h * 0.22), P(b.x + h * 0.1, b.y), P(b.x - h * 0.1, b.y)], RGBA(0xD8D0C0))
        for i in 0..<7 {
            let a = CGFloat.pi * (0.14 + 0.72 * CGFloat(i) / 6)
            let tip = P(b.x + cos(a) * h * 0.34, b.y + h * 0.3 + sin(a) * h * 0.62)
            strokeLine(ctx, [P(b.x, b.y + h * 0.2), tip], RGBA(0x24603A), max(0.5, h * 0.025))
            ctx.saveGState()
            ctx.translateBy(x: tip.x, y: tip.y)
            ctx.rotate(by: a)
            fillEllipse(ctx, R(-h * 0.16, -h * 0.06, h * 0.26, h * 0.12), i % 2 == 0 ? RGBA(0x2F7A46) : RGBA(0x3C8C50))
            ctx.restoreGState()
        }
    }

    /// A small flat motif for banners, paper cut-outs and video boards. `s` is its radius.
    func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        if let base { base.motif(ctx, c, s, color); return }
        fillPoly(ctx, mapleLeaf(P(c.x, c.y - s), s * 2), color)
    }

    /// Something glimpsed in a lit upstairs window. `rc` is the glass.
    func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        if let base { base.upstairs(ctx, rc, rng: &r); return }
        // a lamp on a table
        let x = rc.minX + rc.width * r.range(0.3, 0.7), u = rc.height
        fillRect(ctx, R(x - 0.3, rc.minY, 0.6, u * 0.3), RGBA(0x2A1A10, 0.8))
        fillPoly(ctx, [P(x - u * 0.13, rc.minY + u * 0.3), P(x + u * 0.13, rc.minY + u * 0.3), P(x + u * 0.07, rc.minY + u * 0.48), P(x - u * 0.07, rc.minY + u * 0.48)], RGBA(0xE0703A, 0.9))
    }

    /// Something on an upstairs window sill: a candle, a window box. `p` is the middle of the sill, `width` its length.
    func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) { base?.sill(ctx, p, width: width, rng: &r) }

    /// How the upstairs windows of a shop may be dressed: a wreath in each, something on each sill, `upstairs` in each, or nothing.
    enum Upper { case wreaths, sills, pieces, plain }
    var uppers: [Upper] { base?.uppers ?? [.plain, .plain, .pieces] }

    /// A pot of flowers, for florists and for Quack to carry. `s` is about a third of its height.
    func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) {
        if let base { base.bloom(ctx, b, s, rng: &r); return }
        fillPoly(ctx, [P(b.x - s * 0.55, b.y + s * 0.8), P(b.x + s * 0.55, b.y + s * 0.8), P(b.x + s * 0.4, b.y), P(b.x - s * 0.4, b.y)], RGBA(0xB05A34))
        fillCircle(ctx, P(b.x, b.y + s * 1.25), s * 0.82, RGBA(0x1C6A3A))
        let c = r.pick([RGBA(0xF2F2F2), RGBA(0xFFCF3D), RGBA(0xFF8AB0)])
        for _ in 0..<6 { fillCircle(ctx, P(b.x + r.range(-0.6, 0.6) * s, b.y + s * r.range(0.9, 1.8)), s * 0.2, c) }
    }

    /// Draws a whole shop window in place of the usual one. Return false to keep the usual one.
    /// The context is already clipped to `rc`, with the glass painted.
    func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        base?.display(ctx, rc, kind, fx: fx, rng: &r) ?? false
    }

    /// Shops that are only open at this time of year, shuffled in with the others.
    var extraShops: [ShopArt.Shop] { base?.extraShops ?? [] }

    /// What the arena's video board says: two lines, a gradient from the bottom up, and the colour of the letters.
    typealias Board = (top: String, bottom: String, low: RGBA, high: RGBA, ink: RGBA)
    var boards: [Board] {
        base?.boards ?? [("QUACK ON ICE", "TONIGHT · SOLD OUT", RGBA(0xE0A820), RGBA(0xF9D84E), RGBA(0x20242E)),
                         ("WELCOME TO", "TORONTO", RGBA(0x0E2E86), RGBA(0x2A66D8), .white)]
    }

    /// The video board's place in the arena is fixed; anything else on its front goes here. The origin is the
    /// middle of the doorstep; the walls are 86 high and 220 wide to either side, the doorway 64 to either side.
    func arenaFront(_ ctx: CGContext, fx: FX, rng r: inout RNG) { base?.arenaFront(ctx, fx: fx, rng: &r) }

    /// Hung along the eaves of the bandstand in the park, from one end to the other.
    func eaves(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint) { base?.eaves(ctx, a, b) }

    // MARK: - The ground

    struct Ground {
        var rim: RGBA                       // the line of light along the top edge
        var top: RGBA, upper: RGBA, middle: RGBA, bottom: RGBA
        var glints = false                  // sparkles, as on snow
    }
    /// The bank at the very front of the picture, from its edge down to the bottom of the screen.
    var verge: Ground {
        base?.verge ?? Ground(rim: RGBA(0x6FA05C), top: RGBA(0x4A7A42), upper: RGBA(0x35602F), middle: RGBA(0x24472A), bottom: RGBA(0x142A20))
    }
    /// The ground of the park.
    var lawn: Ground {
        base?.lawn ?? Ground(rim: RGBA(0x7CAE66), top: RGBA(0x558A4A), upper: RGBA(0x44783E), middle: RGBA(0x376636), bottom: RGBA(0x2C5430))
    }
    /// Scatters flowers, leaves, eggs… over one 240-unit tile of the verge (or a shorter one of the park).
    /// `surface` gives the height of the ground at a canvas x. Tiles are laid edge to edge and the same place must
    /// always look the same, so place things with `hash01(index, seed)` and keep them a few units clear of the ends.
    func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        base?.litter(ctx, width: width, absX: absX, seed: seed, park: park, surface: surface)
    }

    // MARK: - Trees and street furniture (layers in the strip's planes: 0 props, 2 light on the ground, 3 halos)

    /// A street tree, 180 to 260 units tall. `g` is the foot of its trunk.
    func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        base?.tree(at: g, scale: scale, rng: &r) ?? StreetArt.leafyTree(at: g, leaves: .summer, scale: scale, rng: &r)
    }

    /// The big one in the middle of the park, the market and the square: about `height` tall.
    func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        base?.centrepiece(at: g, height: height, scale: scale, rng: &r) ?? StreetArt.leafyTree(at: g, leaves: .summer, size: height / 215, scale: scale, rng: &r)
    }

    /// Whether evergreens carry coloured lights and a star.
    var litEvergreens: Bool { base?.litEvergreens ?? false }

    /// Something small (under 80 units tall, so as not to hide the shops) standing on the verge, and how far on the
    /// next thing may stand. nil leaves the usual letter boxes, hydrants, benches and streetcar stops.
    /// Called for about half of the places there are; `g` is on the ground.
    func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? { base?.prop(at: g, scale: scale, rng: &r) }

    /// Something small in the park, in front of the trees.
    func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed { base?.parkPiece(at: g, scale: scale, rng: &r) ?? [] }

    // MARK: - Places along the street

    /// The order of the street, round and round. Besides "shops", "arena", "park", "market" and "square" a season may
    /// name places of its own, which `segment` is then asked to build.
    var route: [String] { base?.route ?? ["shops", "arena", "shops", "park", "shops", "market", "shops", "square"] }

    /// Builds one of the season's own places by queueing pieces on `plan` (see `StreetPlan.add`). Returns false if the name is not one of its own.
    func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool { base?.segment(name, plan: plan, rng: &r) ?? false }

    struct Market {
        var title: String
        var wares: [String]
        var board: RGBA, ink: RGBA
        var accents: [RGBA]                 // the stalls' stripes and signs
    }
    var market: Market {
        base?.market ?? Market(title: "STREET MARKET", wares: ["BUTTER TARTS", "POUTINE", "PEAMEAL BACON", "HONEY", "PRETZELS", "FRESH BREAD", "KETTLE CORN", "MINI DONUTS"],
                               board: RGBA(0x1F4A5C), ink: RGBA(0xFFF0C8), accents: [RGBA(0xB81E2C), RGBA(0x1F6A45), RGBA(0x24407E)])
    }

    /// Whether the pool in the square is frozen over for skating.
    var frozen: Bool { base?.frozen ?? false }

    // MARK: - Air and sky

    enum Depth { case far, mid, near }
    /// Things adrift in the air at one depth all the time, such as petals, leaves or fireflies. The weather itself is drawn elsewhere.
    /// Coordinates are the screen's: `wu` wide and 1000 high. `.far` is behind the shops, `.mid` and `.near` in front of them.
    func ambience(_ depth: Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? { base?.ambience(depth, wu: wu, scale: scale, rng: &r) }

    /// Sends something across the sky, behind the skyline (see `TorontoScene.fly`). Returns how long it will take, or 0 if there is nothing to send.
    func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { base?.flyover(scene, at: t) ?? 0 }
    /// Seconds between one flyover and the next.
    var flyoverEvery: ClosedRange<CGFloat> { base?.flyoverEvery ?? 90...180 }

    /// Sends somebody along the sidewalk, in front of the shops and behind Quack (see `TorontoScene.cross`). Returns how long it will take, or 0.
    func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { base?.passerby(scene, at: t) ?? 0 }
    var passerbyEvery: ClosedRange<CGFloat> { base?.passerbyEvery ?? 35...80 }

    // MARK: - Quack

    /// Everything he may do at this time of year. Besides their own, seasons include `QuackDirector.everydayActs`.
    var acts: [Act] { base?.acts ?? QuackDirector.everydayActs }

    /// What he comes out of a shop with. nil for the usual.
    func purchase(_ kind: ShopArt.Display) -> Carry? { base?.purchase(kind) }

    /// What he comes out of a clothes shop wearing. nil for the usual, a toque and a scarf.
    func outfit(rng r: inout RNG) -> [Wear]? { base?.outfit(rng: &r) }

    /// What a market stall hands him. nil for a hot drink.
    var treat: Carry? { base?.treat }

    /// What he has on all the time, before he has bought anything: by default only what the weather calls for.
    var attire: [Wear] {
        if let base { return base.attire }
        let w = Env.weather, t = w.feelsLike ?? w.temperature
        if Env.isDay && w.sky == .clear && w.precip == .none && !w.fog && (t ?? (Env.season == .summer ? 25 : 10)) >= 18 { return [.sunglasses] }
        if let t, t <= -8 { return [.scarf] }
        return []
    }

    /// What is in his hand when he is not carrying anything in particular.
    var usual: Carry? { base?.usual ?? (Env.raining ? .umbrella : nil) }
}

// MARK: - Christmas: the original, 12 November to 1 January

final class ChristmasDressing: Dressing {

    override var lights: Lights {
        Lights(festive: [RGBA(0xFF4B4B), RGBA(0x3DFF8B), RGBA(0xFFCF3D), RGBA(0x4AA8FF), RGBA(0xFF6BD0)],
               pair: [RGBA(0xFF4444), RGBA(0x38F07E)], warm: [RGBA(0xFFE2A0)], garland: RGBA(0x1B5A34), strings: 0.82, garlands: true)
    }
    override var tower: [(shaft: RGBA, pod: RGBA)] {
        [(RGBA(0xFF2F40), RGBA(0x2FE676)), (RGBA(0x2FE676), RGBA(0xFF2F40)), (RGBA(0xBFDCFF), RGBA(0xFF3A48))]
    }
    override var flood: [RGBA] { [RGBA(0xFF3848), RGBA(0xEAF0FF), RGBA(0x30E070)] }

    override func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) { StreetArt.evergreenWreath(ctx, at: c, radius: radius, rng: &r) }
    override func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) { ShopArt.bow(ctx, c, s) }
    override func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { ShopArt.pottedFir(ctx, b, height: height, fx: fx, rng: &r) }
    override func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { ShopArt.christmasTree(ctx, b, height: height, fx: fx, rng: &r) }
    override func motif(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) { ShopArt.snowflake(ctx, c, s, color) }
    override func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) { ShopArt.poinsettia(ctx, b, s, rng: &r) }

    override func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let bx = rc.minX + rc.width * r.range(0.35, 0.65), tw = rc.width * 0.66, th = rc.height * 0.78
        fillPoly(ctx, [P(bx - tw / 2, rc.minY), P(bx + tw / 2, rc.minY), P(bx, rc.minY + th)], RGBA(0x145A30, 0.94))
        for _ in 0..<5 {
            let ty = r.range(0.08, 0.8)
            fillCircle(ctx, P(bx + r.range(-0.5, 0.5) * tw * (1 - ty), rc.minY + th * ty), 0.75, r.pick(BuildingArt.bulbColors))
        }
        fillCircle(ctx, P(bx, rc.minY + th), 0.9, RGBA(0xFFF2A8))
    }
    override func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) {
        fillRect(ctx, R(p.x - 0.45, p.y, 0.9, 3.6), RGBA(0xFFF6E0))
        drawGlow(ctx, at: P(p.x, p.y + 4.6), radius: 5.5, color: RGBA(0xFFE08A), alpha: 0.95)
        fillCircle(ctx, P(p.x, p.y + 4.5), 0.7, RGBA(0xFFF8D8))
    }
    override var uppers: [Upper] { [.wreaths, .sills, .pieces, .plain] }

    override var extraShops: [ShopArt.Shop] {
        [.init(name: "HOLLY & IVY", kind: .flowers, font: "Baskerville-Bold"), .init(name: "NORTH POLE OUTFITTERS", kind: .fashion, font: "Copperplate-Bold"),
         .init(name: "POINSETTIA HOUSE", kind: .flowers, font: "Didot-Bold"), .init(name: "TOQUE & MITTEN", kind: .fashion, font: "Copperplate-Bold")]
    }
    override var boards: [Board] {
        if let year = ChristmasDressing.newYear {
            return [("HAPPY NEW YEAR", "WELCOME \(year)", RGBA(0x1A1446), RGBA(0x5A3CB0), RGBA(0xFFE48A)), ("QUACK ON ICE", "TONIGHT · SOLD OUT", RGBA(0xE0A820), RGBA(0xF9D84E), RGBA(0x20242E)),
                    ("RESOLUTION:", "MORE BUTTER TARTS", RGBA(0x0E2E86), RGBA(0x2A66D8), .white)]
        }
        return [("HAPPY HOLIDAYS", "TORONTO", RGBA(0x0E2E86), RGBA(0x2A66D8), .white), ("HOCKEY TONIGHT", "PUCK DROP 7:00", RGBA(0xF4F6FA), RGBA(0xCFDCF6), RGBA(0x143C9A)),
         ("SEASON'S GREETINGS", "FROM THE 6IX", RGBA(0x8A1420), RGBA(0xD8303C), .white), ("QUACK ON ICE", "TONIGHT · SOLD OUT", RGBA(0xE0A820), RGBA(0xF9D84E), RGBA(0x20242E))]
    }

    override var litEvergreens: Bool { true }
    override func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        StreetArt.fir(at: g, height: height, decorated: true, grand: true, scale: scale, rng: &r)
    }
    override var market: Market {
        Market(title: "CHRISTMAS MARKET", wares: ["HOT CHOCOLATE", "MULLED CIDER", "POUTINE", "MAPLE TAFFY", "CHESTNUTS", "BUTTER TARTS", "ORNAMENTS",
                                                  "MITTENS", "PRETZELS", "PEAMEAL BACON", "GINGERBREAD", "CANDY CANES", "KETTLE CORN", "MINI DONUTS"],
               board: RGBA(0x7A1420), ink: RGBA(0xFFDC8A), accents: [RGBA(0xB81E2C), RGBA(0x1F6A45), RGBA(0x24407E)])
    }

    /// A few flakes come down at Christmas whatever the forecast says, unless it is raining.
    override func ambience(_ depth: Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        guard Env.weather.precip == .none else { return nil }
        switch depth {
        case .far: return SnowArt.layer(wu: wu, scale: scale, depth: SnowArt.far.thinned(0.3), cap: 200, rng: &r)
        case .mid: return SnowArt.layer(wu: wu, scale: scale, depth: SnowArt.mid.thinned(0.3), cap: 100, rng: &r)
        case .near: return SnowArt.layer(wu: wu, scale: scale, depth: SnowArt.near.thinned(0.35), cap: 24, rng: &r)
        }
    }

    /// The year that is about to begin or has just begun, on 31 December and 1 January.
    private static var newYear: Int? {
        guard WinterLife.newYear else { return nil }
        let c = Almanack.calendar.dateComponents([.year, .month], from: Env.now.date)
        return (c.year ?? 0) + (c.month == 12 ? 1 : 0)
    }
    /// Those two nights belong to the fireworks. Santa has gone home to put his feet up.
    private var fireworks: Bool { ChristmasDressing.newYear != nil && Env.isNight && !Env.weather.fog }

    override func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        fireworks ? WinterLife.fireworks(scene, at: t) : scene.flySanta(t, rider: nil)
    }
    override var flyoverEvery: ClosedRange<CGFloat> { fireworks ? 40...90 : 200...400 }

    /// Mostly carollers, and some of the people who are out all winter.
    override func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        !Env.foul && scene.rng.chance(0.5) ? WinterLife.carollers(scene, at: t) : WinterLife.passerby(scene, at: t)
    }
    override var passerbyEvery: ClosedRange<CGFloat> { 45...100 }

    // The street itself stays the one that was drawn for Christmas, whatever winter gets up to on its own.
    override func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool { false }
    override func arenaFront(_ ctx: CGContext, fx: FX, rng r: inout RNG) {}
    override func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {}
    override func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed { StreetArt.bareTree(at: g, scale: scale, rng: &r) }
    override func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? {
        switch r.int(0, 19) {
        case 0...8: return (StreetArt.snowman(at: g, scale: scale, rng: &r), r.range(110, 190))
        case 9...16: return (StreetArt.fir(at: g, height: r.range(46, 78), decorated: r.chance(0.6), grand: false, scale: scale, rng: &r), r.range(90, 170))
        case 17: return (WinterStreet.fencePost(at: g, scale: scale, rng: &r), r.range(130, 190))
        case 18: return (WinterStreet.sledInDrift(at: g, scale: scale, rng: &r), r.range(110, 180))
        default: return (WinterStreet.snowPerson(r.pick([.dog, .family, .duck]), at: g, scale: scale, rng: &r), r.range(120, 200))
        }
    }
    override func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed { StreetArt.snowman(at: g, scale: scale, rng: &r) }
    override var route: [String] { ["shops", "arena", "shops", "park", "shops", "market", "shops", "square"] }
    override func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool { false }

    override var acts: [Act] { QuackDirector.everydayActs + QuackDirector.snowActs + (fireworks ? [] : QuackDirector.christmasActs) }
    override var attire: [Wear] { [] }                                      // the scarves are for sale
    override func purchase(_ kind: ShopArt.Display) -> Carry? { nil }
    override func outfit(rng r: inout RNG) -> [Wear]? { nil }
    override var treat: Carry? { nil }
}
