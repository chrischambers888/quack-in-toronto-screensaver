import AppKit
import QuartzCore

/// Fall, 2 September to 11 November: green with the first yellow, then every colour at once, then half bare.
final class FallDressing: Dressing {

    private var p: CGFloat { FallLook.progress }

    // MARK: The ground

    override var verge: Ground {
        let g = { FallLook.grass(RGBA($0), RGBA($1)) }
        return Ground(rim: g(0x74A45A, 0xBFA052), top: g(0x4C7A40, 0x8A7638), upper: g(0x37602F, 0x645A2E), middle: g(0x26482A, 0x443E26), bottom: g(0x152B20, 0x26241E))
    }
    override var lawn: Ground {
        let g = { FallLook.grass(RGBA($0), RGBA($1)) }
        return Ground(rim: g(0x80AE64, 0xC6AA5C), top: g(0x588A4A, 0x9A8444), upper: g(0x46783E, 0x7E6E3A), middle: g(0x386636, 0x645832), bottom: g(0x2E5430, 0x50482E))
    }
    override func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        let blade = park ? lawn.rim : verge.rim
        FallArt.blades(ctx, width: width, absX: absX, seed: seed, height: park ? 2.2 : 4.4, every: park ? 1.5 : 1.9, color: blade.scaled(0.8), surface: surface)
        if !park { FallArt.wildflowers(ctx, width: width, absX: absX, seed: seed, surface: surface) }
        FallArt.strew(ctx, width: width, absX: absX, seed: seed, amount: FallLook.fallen, size: park ? 2.4...3.6 : 3.4...8, surface: surface)
    }

    // MARK: Trees

    override func tree(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        FallTrees.tree(FallLook.species(&r), at: g, scale: scale, rng: &r)
    }
    override func centrepiece(at g: CGPoint, height: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        FallTrees.tree(.sugarMaple, at: g, size: height / 200, lamps: true, scale: scale, rng: &r)
    }

    // MARK: Lights

    /// Amber and low. The garlands are of leaves, and go up when the leaves come down.
    override var lights: Lights {
        Lights(festive: [RGBA(0xFFA63A), RGBA(0xFF7A2E), RGBA(0xFFD068), RGBA(0xF0502E), RGBA(0xFFC04A)], pair: [RGBA(0xFFAE48), RGBA(0xFFE0A0)],
               warm: [RGBA(0xFFCE80)], garland: FallLook.harvest ? FallArt.door(RGBA(0xA04A1E)) : nil, strings: FallLook.harvest ? 0.46 : 0.2, garlands: FallLook.harvest)
    }
    override var tower: [(shaft: RGBA, pod: RGBA)] {
        [(RGBA(0xFF8A2A), RGBA(0xFF3A2E)), (RGBA(0xFF2F40), RGBA(0xFFC04A)), (RGBA(0xFFB63E), RGBA(0xFF6A24))]
    }
    override var flood: [RGBA] { [RGBA(0xFF8A30), RGBA(0xFFE0A8), RGBA(0xE8402C)] }

    // MARK: Shops

    override func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) { FallArt.wreath(ctx, at: c, radius: radius, rng: &r) }
    override func knot(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) { FallArt.sprig(ctx, c, s) }
    override func pot(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { FallProps.pot(ctx, b, height: height, rng: &r) }
    override func windowPiece(_ ctx: CGContext, _ b: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) { FallProps.centre(ctx, b, height: height, rng: &r) }
    override func bloom(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) { FallArt.potOfMums(ctx, b, height: s * 2.9, color: r.pick(FallArt.mums), lit: FallArt.plain, rng: &r) }
    override func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool { FallProps.display(ctx, rc, kind, fx: fx, rng: &r) }
    override func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) { FallProps.upstairs(ctx, rc, rng: &r) }
    override func sill(_ ctx: CGContext, _ p: CGPoint, width: CGFloat, rng r: inout RNG) { FallProps.sill(ctx, p, width: width, rng: &r) }
    override var uppers: [Upper] { [.sills, .wreaths, .pieces, .plain, .plain] }

    override var extraShops: [ShopArt.Shop] {
        let all: [ShopArt.Shop] = [
            .init(name: "WONKY APPLE CIDER", kind: .pub, font: "Rockwell-Bold"), .init(name: "PLAID TIDINGS", kind: .fashion, font: "Copperplate-Bold"),
            .init(name: "PIE ARE ROUND", kind: .bakery, font: "AmericanTypewriter-Bold"), .init(name: "The Gilded Gourd", kind: .tree, font: "SnellRoundhand-Black"),
        ]
        // whichever comes first is always in the opening picture, so they take it in turns by the hour
        let c = Almanack.calendar.dateComponents([.day, .hour], from: Env.now.date), k = ((c.day ?? 0) + (c.hour ?? 0)) % all.count
        return Array(all[k...] + all[..<k])
    }

    // MARK: The arena

    override var boards: [Board] {
        let (m, d) = FallLook.day
        let rust: (RGBA, RGBA) = (RGBA(0x8A3212), RGBA(0xE07A26))
        var list: [Board] = [("HOCKEY IS BACK", "PUCK DROP 7:00", RGBA(0xF4F6FA), RGBA(0xCFDCF6), RGBA(0x143C9A))]
        if m == 9 && d <= 20 { list = [("FILM FESTIVAL", "RED CARPET · THIS WAY", RGBA(0x5A0E16), RGBA(0xC8242E), RGBA(0xFFE6B0)), ("BACK TO SCHOOL", "MIND THE CROSSING", RGBA(0x1E4A2A), RGBA(0x3A7A46), RGBA(0xF8F4E4))] }
        if m == 10 && d <= 14 { list.append(("HAPPY THANKSGIVING", "TORONTO", rust.0, rust.1, RGBA(0xFFF4D8))) }
        if m == 11 && d >= 4 && d <= 11 { list.append(("LEST WE FORGET", "11 NOVEMBER", RGBA(0x14161E), RGBA(0x3A1218), RGBA(0xF4EEE4))) }
        list.append(("THE LEAVES ARE OUT", "IN HIGH PARK", rust.0, rust.1, RGBA(0xFFF4D8)))
        list.append(("QUACK ON ICE", "TONIGHT · SOLD OUT", RGBA(0xE0A820), RGBA(0xF9D84E), RGBA(0x20242E)))
        return list
    }

    /// The film festival's carpet in September; after that, the harvest either side of the doors.
    override func arenaFront(_ ctx: CGContext, fx: FX, rng r: inout RNG) {
        let lit = FallArt.door, (m, d) = FallLook.day
        if m == 9 && d <= 20 {
            fillPoly(ctx, [P(-26, 0.6), P(26, 0.6), P(38, -7), P(-38, -7)], lit(RGBA(0xB81E28)))
            fillPoly(ctx, [P(-26, 0.6), P(-23, 0.6), P(-34, -7), P(-38, -7)], lit(RGBA(0xE04A48)))
            for side: CGFloat in [-1, 1] {
                let posts = [P(side * 29, 0), P(side * 37, -2.6), P(side * 46, -5.2)]
                for (i, q) in posts.enumerated() {
                    if i > 0 {
                        let a = posts[i - 1], path = CGMutablePath()
                        path.move(to: P(a.x, a.y + 10.5))
                        path.addQuadCurve(to: P(q.x, q.y + 10.5), control: P((a.x + q.x) / 2, (a.y + q.y) / 2 + 5))
                        ctx.addPath(path)
                        ctx.setStrokeColor(lit(RGBA(0x9A1824)).cg)
                        ctx.setLineWidth(1.3)
                        ctx.strokePath()
                    }
                    fillRect(ctx, R(q.x - 0.6, q.y, 1.2, 11), lit(RGBA(0xE0B84A)))
                    fillCircle(ctx, P(q.x, q.y + 11.6), 1.2, lit(RGBA(0xFFE08A)))
                    fillEllipse(ctx, R(q.x - 2.4, q.y - 0.6, 4.8, 1.5), lit(RGBA(0xB88A2A)))
                }
            }
            return
        }
        guard FallLook.harvest else { return }
        for side: CGFloat in [-1, 1] {
            FallArt.sheaf(ctx, P(side * 58, -1), height: 32, lit: lit, rng: &r)
            FallArt.bale(ctx, P(side * 72, -3), w: 22, h: 12, lit: lit, rng: &r)
            FallArt.pumpkin(ctx, P(side * 72, 7.4), 13, r.pick(FallArt.pumpkins), lit: lit)
            FallArt.pumpkin(ctx, P(side * 57, -3.6), 12, r.pick(FallArt.pumpkins), lit: lit)
            FallArt.gourd(ctx, P(side * 64, -4), 7, sort: side > 0 ? 0 : 2, lit: lit)
        }
    }

    // MARK: Along the street

    override func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat)? { FallProps.verge(at: g, scale: scale, rng: &r) }
    override func parkPiece(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed { FallProps.park(at: g, scale: scale, rng: &r) }

    /// The farm comes between two rows of shops, so that it is not next door to the park.
    override var route: [String] { ["shops", "arena", "shops", "park", "shops", FallFarm.name, "shops", "market", "shops", "square"] }
    override func segment(_ name: String, plan: StreetPlan, rng r: inout RNG) -> Bool {
        if name == FallFarm.name { FallFarm.build(plan, &r); return true }
        return super.segment(name, plan: plan, rng: &r)
    }

    override var market: Market {
        Market(title: "HARVEST MARKET", wares: ["APPLES", "FRESH CIDER", "PUMPKIN PIE", "SQUASH & GOURDS", "HONEY", "SWEET CORN", "BUTTER TARTS", "MAPLE SYRUP", "CIDER DOUGHNUTS",
                                                "CONCORD GRAPES", "JAMS & PICKLES", "KNITTED SOCKS", "PEAMEAL BACON", "CRANBERRIES"],
               board: RGBA(0x6A2E12), ink: RGBA(0xFFDC8A), accents: [RGBA(0xB8501C), RGBA(0x4A6A2E), RGBA(0xB8861E), RGBA(0x7A2230)])
    }

    // MARK: Air and sky

    override func ambience(_ depth: Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? { FallAir.layer(depth, wu: wu, scale: scale, rng: &r) }
    override func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { FallLife.geese(scene, at: t) }
    override var flyoverEvery: ClosedRange<CGFloat> { 75...150 }
    override func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval { FallLife.passerby(scene, at: t) }
    override var passerbyEvery: ClosedRange<CGFloat> { 30...70 }

    // MARK: Quack

    override func purchase(_ kind: ShopArt.Display) -> Carry? {
        switch kind {
        case .bakery: return .fallPie
        case .tree: return .fallPumpkin
        case .gifts: return .fallApples
        case .pub: return .fallCider
        default: return nil
        }
    }
    override func outfit(rng r: inout RNG) -> [Wear]? { r.chance(0.5) ? [.fallCap, .fallScarf] : [.fallToque, .fallScarf] }
    override var treat: Carry? { .fallCider }
    override var attire: [Wear] {
        let t = Env.weather.feelsLike ?? Env.weather.temperature, (m, d) = FallLook.day
        var list = super.attire
        if let t, t <= 6, !list.contains(where: { $0.slot == .neck }) { list.append(.fallScarf) }
        if let i = list.firstIndex(where: { $0.name == "scarf" }) { list[i] = .fallScarf }
        if m == 11 && d <= 11 { list.append(.fallPoppy) }
        return list
    }

    override var acts: [Act] { QuackDirector.everydayActs + QuackDirector.fallActs }
}
