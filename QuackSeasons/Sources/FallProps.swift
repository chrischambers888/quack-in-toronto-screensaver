import AppKit
import QuartzCore

/// Small things of the season that stand about: on the verge, in the park, by shop doors and in their windows.
enum FallProps {

    private static func stood(_ bmp: Bitmap, at g: CGPoint) -> Placed { [(0, imageLayer(bmp, origin: P(g.x - bmp.size.width / 2, g.y - 5)))] }

    /// A cached drawing standing 5 units into the grass: draw from y = 5 up, with x = 0 in the middle.
    private static func made(_ name: String, _ w: CGFloat, _ h: CGFloat, _ scale: CGFloat, seed: UInt64, flip: Bool = false, _ draw: @escaping (CGContext, inout RNG) -> Void) -> Bitmap {
        FallArt.cached("\(name)-\(seed)\(flip ? "f" : "")", scale) {
            makeBitmap(w, h + 5, scale: scale, tone: Light.near) { ctx in
                var r = RNG(seed &* 131 &+ 7)
                ctx.translateBy(x: w / 2, y: 5)
                if flip { ctx.scaleBy(x: -1, y: 1) }
                draw(ctx, &r)
            }
        }
    }

    // MARK: - On the verge

    enum Sort: CaseIterable { case pile, bags, squirrel, log, barrow, stack, bale, bushels }
    private static var deck: [Sort] = []

    /// One thing after another, each sort once before any comes round again.
    static func next(_ r: inout RNG) -> Sort {
        if deck.isEmpty {
            deck = FallLook.harvest ? Sort.allCases : [.squirrel, .bushels, .log, .squirrel, .bale]
            for i in stride(from: deck.count - 1, to: 0, by: -1) { deck.swapAt(i, r.int(0, i)) }
        }
        return deck.removeLast()
    }

    static func verge(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat) {
        let v = UInt64(r.int(0, 1)), flip = r.chance(0.5)
        switch next(&r) {
        case .pile: return (stood(leafPile(scale, v, flip), at: g), r.range(130, 200))
        case .bags: return (stood(yardBags(scale, v, flip), at: g), r.range(110, 180))
        case .squirrel: return (stood(squirrel(scale, coat: r.int(0, 9), flip), at: g), r.range(80, 150))
        case .log: return (stood(log(scale, v, flip), at: g), r.range(100, 170))
        case .barrow: return (stood(barrow(scale, v, flip), at: g), r.range(120, 190))
        case .stack: return (stood(pumpkinStack(scale, v, flip), at: g), r.range(110, 180))
        case .bale: return (stood(baleAndMums(scale, v, flip), at: g), r.range(110, 180))
        case .bushels: return (stood(bushels(scale, v, false), at: g), r.range(110, 180))
        }
    }

    static func park(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let v = UInt64(r.int(0, 1)), flip = r.chance(0.5)
        let sort: Sort = FallLook.harvest ? r.pick([.pile, .pile, .squirrel, .log, .stack, .barrow]) : r.pick([.squirrel, .log, .squirrel])
        let bmp: Bitmap
        switch sort {
        case .pile: bmp = leafPile(scale, v, flip)
        case .log: bmp = log(scale, v, flip)
        case .stack: bmp = pumpkinStack(scale, v, flip)
        case .barrow: bmp = barrow(scale, v, flip)
        default: bmp = squirrel(scale, coat: r.int(0, 9), flip)
        }
        // everything in the park is seen from a little further off
        let l = imageLayer(bmp, origin: P(g.x - bmp.size.width * 0.36, g.y - 3.6))
        l.transform = CATransform3DMakeScale(0.72, 0.72, 1)
        return [(0, l)]
    }

    /// Somebody has been raking, and has gone in for a cup of tea.
    static func leafPile(_ scale: CGFloat, _ v: UInt64, _ flip: Bool) -> Bitmap {
        made("pile", 112, 62, scale, seed: v, flip: flip) { ctx, r in
            rake(ctx, from: P(50, -1), to: P(30, 56))
            FallArt.pile(ctx, w: v == 0 ? 78 : 66, h: v == 0 ? 27 : 31, leafSize: 6.4, lit: FallArt.out, rng: &r)
        }
    }

    /// A bamboo lawn rake, its tines at `a` and the end of its handle at `b`.
    static func rake(_ ctx: CGContext, from a: CGPoint, to b: CGPoint, lit: FallArt.Lit = FallArt.out) {
        let len = max(1, hypot(b.x - a.x, b.y - a.y)), u = P((b.x - a.x) / len, (b.y - a.y) / len), n = P(-u.y, u.x)
        let neck = P(a.x + u.x * len * 0.2, a.y + u.y * len * 0.2)
        ctx.setLineCap(.round)
        strokeLine(ctx, [neck, b], lit(RGBA(0x8A6238)), len * 0.034)
        strokeLine(ctx, [P(neck.x - n.x * len * 0.006, neck.y - n.y * len * 0.006), b], lit(RGBA(0xC89A60)), len * 0.014)
        for i in 0..<9 {
            let t = (CGFloat(i) / 8 - 0.5) * len * 0.3
            strokeLine(ctx, [neck, P(a.x + n.x * t + u.x * len * 0.015, a.y + n.y * t + u.y * len * 0.015)], lit(RGBA(0xE0B23C)), len * 0.014)
        }
        for d: CGFloat in [0.4, 0.72] {
            strokeLine(ctx, [P(neck.x + (a.x - neck.x) * d + n.x * len * 0.15 * d, neck.y + (a.y - neck.y) * d + n.y * len * 0.15 * d),
                             P(neck.x + (a.x - neck.x) * d - n.x * len * 0.15 * d, neck.y + (a.y - neck.y) * d - n.y * len * 0.15 * d)], lit(RGBA(0xB8862C)), len * 0.012)
        }
        ctx.setLineCap(.butt)
    }

    /// The paper yard-waste bags that line every street in the city on collection day.
    static func yardBags(_ scale: CGFloat, _ v: UInt64, _ flip: Bool) -> Bitmap {
        made("bags", 74, 44, scale, seed: v, flip: flip) { ctx, r in
            let lit = FallArt.out
            let places: [(CGFloat, CGFloat, CGFloat)] = v == 0 ? [(-17, 27, 0.02), (1, 30, -0.03), (19, 25, 0.05)] : [(-11, 30, -0.04), (9, 27, 0.05)]
            for (x, h, lean) in places {
                ctx.saveGState()
                ctx.translateBy(x: x, y: 0)
                ctx.rotate(by: lean)
                let w: CGFloat = 16.5
                for _ in 0..<16 {                                    // crammed in, and then some
                    FallArt.leaf(ctx, FallLook.looseLeaf(r.unit()), at: P(r.range(-w * 0.42, w * 0.42), h + r.range(-1.5, 3.4)), r.range(5, 7), turn: r.range(-1.4, 1.4), lit(FallLook.loose(r.unit(), r.unit())))
                }
                hGradient(ctx, R(-w / 2, 0, w, h), [(0, lit(RGBA(0xE2C08C))), (0.55, lit(RGBA(0xD0A870))), (1, lit(RGBA(0xA67E4C)))])
                var edge: [CGPoint] = [P(-w / 2, h - 2)]             // pinked along the top
                for i in 0...8 { edge.append(P(-w / 2 + w * CGFloat(i) / 8, h + (i % 2 == 0 ? 0 : 1.2))) }
                edge.append(P(w / 2, h - 2))
                fillPoly(ctx, edge, lit(RGBA(0xDCB880)))
                strokeLine(ctx, [P(-w * 0.2, 0.5), P(-w * 0.24, h * 0.4), P(-w * 0.16, h * 0.7)], lit(RGBA(0x9A7444)).with(0.55), 0.5)
                strokeLine(ctx, [P(w * 0.22, h * 0.9), P(w * 0.28, h * 0.5), P(w * 0.2, h * 0.16)], lit(RGBA(0x8A6438)).with(0.6), 0.6)
                FallArt.leaf(ctx, .maple, at: P(0, h * 0.56), 8.4, turn: 0, lit(RGBA(0x3E7A44)), ribs: false)
                for k in 0..<2 { fillRect(ctx, R(-4.6 + CGFloat(k), h * 0.3 - CGFloat(k) * 2, 9.2 - CGFloat(k) * 2, 0.9), lit(RGBA(0x3E7A44)).with(0.8)) }
                ctx.restoreGState()
                drawSnow(ctx, along: [P(x - w * 0.45, h + 2.4), P(x + w * 0.45, h + 2.4)], thick: 3.4, color: StreetArt.snowTop, seed: UInt64(h))
            }
            for _ in 0..<7 { FallArt.leaf(ctx, .maple, at: P(r.range(-32, 32), r.range(-0.5, 1.6)), r.range(4, 6), turn: r.range(0, 6.28), flat: 0.6, lit(FallLook.loose(r.unit(), r.unit())), ribs: false) }
        }
    }

    /// Most of the city's squirrels are black, some are grey, and a very few, round Trinity Bellwoods, are white.
    static func coat(_ n: Int) -> (top: RGBA, bottom: RGBA, belly: RGBA) {
        switch n {
        case 0: return (RGBA(0xFAF8F2), RGBA(0xC8CAD6), RGBA(0xFFFFFF))
        case 1...3: return (RGBA(0xA8A4A2), RGBA(0x6E6A6E), RGBA(0xE8E2D8))
        default: return (RGBA(0x5A5260), RGBA(0x2C2834), RGBA(0x6E6470))
        }
    }

    static func squirrel(_ scale: CGFloat, coat n: Int, _ flip: Bool) -> Bitmap {
        made("squirrel", 46, 36, scale, seed: UInt64(n == 0 ? 0 : (n <= 3 ? 1 : 4)), flip: flip) { ctx, _ in
            ctx.scaleBy(x: 1.28, y: 1.28)
            FallLife.drawSquirrel(ctx, coat: coat(n), acorn: true)
        }
    }

    /// A mossy log with mushrooms on it.
    static func log(_ scale: CGFloat, _ v: UInt64, _ flip: Bool) -> Bitmap {
        made("log", 80, 34, scale, seed: v, flip: flip) { ctx, r in
            let lit = FallArt.out
            let trunk = R(-30, 0, 56, 13)
            vGradient(ctx, trunk, [(0, lit(RGBA(0x4A342A))), (0.6, lit(RGBA(0x7A5A44))), (1, lit(RGBA(0x93735A)))])
            for _ in 0..<16 {
                let x = r.range(-29, 18), y = r.range(1, 11.5)
                strokeLine(ctx, [P(x, y), P(x + r.range(4, 9), y + r.range(-0.5, 0.5))], lit(RGBA(0x35241C)).with(0.55), 0.6)
            }
            fillEllipse(ctx, R(21, -0.2, 9.6, 13.4), lit(RGBA(0xD8B484)))
            for k in 1..<4 {
                ctx.setStrokeColor(lit(RGBA(0x9A7248)).cg)
                ctx.setLineWidth(0.5)
                ctx.strokeEllipse(in: R(21, -0.2, 9.6, 13.4).insetBy(dx: CGFloat(k) * 1.2, dy: CGFloat(k) * 1.7))
            }
            for _ in 0..<46 {                                       // moss along the top
                let x = r.range(-29, 20)
                fillCircle(ctx, P(x, 12.6 + r.range(-1.8, 0.8)), r.range(0.9, 1.9), lit(r.pick([RGBA(0x6E9A3A), RGBA(0x86B04A), RGBA(0x567E34)])))
            }
            let caps = [RGBA(0xE8892E), RGBA(0xD86A28), RGBA(0xC8924E)]
            func mushroom(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, _ c: RGBA) {
                fillPoly(ctx, [P(x - h * 0.11, y), P(x + h * 0.11, y), P(x + h * 0.07, y + h * 0.75), P(x - h * 0.07, y + h * 0.75)], lit(RGBA(0xF2E6CC)))
                fillEllipse(ctx, R(x - h * 0.44, y + h * 0.56, h * 0.88, h * 0.18), lit(RGBA(0xDCC49C)))
                ctx.saveGState()
                ctx.clip(to: R(x - h, y + h * 0.64, h * 2, h))
                fillEllipse(ctx, R(x - h * 0.46, y + h * 0.3, h * 0.92, h * 0.72), lit(c))
                fillEllipse(ctx, R(x - h * 0.34, y + h * 0.68, h * 0.34, h * 0.24), lit(c.mix(.white, 0.4)))
                ctx.restoreGState()
            }
            let c = caps[Int(v) % 2]
            for (x, h) in [(CGFloat(-15), CGFloat(13)), (-8.5, 9), (-20.5, 8), (4, 11), (9.5, 7)] { mushroom(x, 11.6, h, c) }
            for (x, h) in [(CGFloat(-33), CGFloat(8)), (-36, 5.5)] { mushroom(x, 0, h, caps[2]) }
            for _ in 0..<5 { FallArt.leaf(ctx, .oak, at: P(r.range(-34, 34), r.range(-0.4, 1.4)), r.range(5, 7), turn: r.range(0, 6.28), flat: 0.6, lit(FallLook.loose(r.unit(), r.unit()))) }
            drawSnow(ctx, along: [P(-30, 13), P(20, 13)], thick: 3, color: StreetArt.snowTop, seed: 8)
        }
    }

    static func barrow(_ scale: CGFloat, _ v: UInt64, _ flip: Bool) -> Bitmap {
        made("barrow", 92, 50, scale, seed: v, flip: flip) { ctx, r in
            let lit = FallArt.out
            let paint = v == 0 ? RGBA(0x3A7A54) : RGBA(0xB83A2E)
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(20, 11), P(17, 0), P(22, 0)], lit(RGBA(0x5A6068)), 2)                         // the far leg
            if v == 0 {                                             // heaped with pumpkins, or with leaves
                for (x, y, w) in [(CGFloat(-9), CGFloat(21), CGFloat(17)), (11, 20, 15), (1, 27, 16), (-17, 19, 11)] { FallArt.pumpkin(ctx, P(x, y), w, r.pick(FallArt.pumpkins), lit: lit) }
                FallArt.gourd(ctx, P(18, 20), 11, sort: 0, lit: lit)
            } else {
                ctx.saveGState()
                ctx.translateBy(x: -1, y: 19)
                FallArt.pile(ctx, w: 50, h: 19, leafSize: 6, lit: lit, rng: &r)
                ctx.restoreGState()
            }
            let tray = [P(-27, 25), P(27, 23), P(17, 9), P(-15, 9)]
            fillPoly(ctx, tray, lit(paint))
            fillPoly(ctx, [P(8, 9), P(17, 9), P(27, 23), P(15, 23.5)], RGBA(0x0A0810, 0.18))
            strokeLine(ctx, [P(-27, 25), P(27, 23)], lit(paint.mix(.white, 0.35)), 1.6)
            strokeLine(ctx, [P(-24, 4), P(18, 9.5), P(41, 20)], lit(RGBA(0x9A7044)), 2.4)                    // shafts and handles
            strokeLine(ctx, [P(35, 17), P(42, 20.4)], lit(RGBA(0x2A2A30)), 3)
            strokeLine(ctx, [P(13, 9), P(10, 0), P(15, 0)], lit(RGBA(0x6E747E)), 2)
            fillCircle(ctx, P(-23, 6.6), 7, lit(RGBA(0x24242C)))
            fillCircle(ctx, P(-23, 6.6), 4.4, lit(RGBA(0xC0C6CE)))
            fillCircle(ctx, P(-23, 6.6), 1.5, lit(RGBA(0x4A4E58)))
            ctx.setLineCap(.butt)
        }
    }

    static func pumpkinStack(_ scale: CGFloat, _ v: UInt64, _ flip: Bool) -> Bitmap {
        made("stack", 74, 62, scale, seed: v, flip: flip) { ctx, r in
            let lit = FallArt.out
            if v == 0 {
                FallArt.sheaf(ctx, P(-14, 0), height: 50, lit: lit, rng: &r)
                FallArt.pumpkin(ctx, P(11, 0), 27, FallArt.pumpkins[0], lit: lit)
                FallArt.pumpkin(ctx, P(10, 19), 19, FallArt.pumpkins[2], lit: lit)
                FallArt.pumpkin(ctx, P(9, 32.5), 12, RGBA(0xF0E6CC), lit: lit)
                FallArt.pumpkin(ctx, P(-10, -1), 16, FallArt.pumpkins[1], lit: lit)
                FallArt.gourd(ctx, P(28, -1), 12, sort: 0, lit: lit)
            } else {
                FallArt.pumpkin(ctx, P(-13, 0), 23, FallArt.pumpkins[1], lit: lit)
                FallArt.pumpkin(ctx, P(13, 0), 25, FallArt.pumpkins[0], lit: lit)
                FallArt.pumpkin(ctx, P(0, 14), 21, FallArt.pumpkins[2], lit: lit)
                FallArt.pumpkin(ctx, P(1, -2), 12, FallArt.pumpkins[3], lit: lit)
                FallArt.gourd(ctx, P(-28, -1), 13, sort: 1, lit: lit)
                FallArt.gourd(ctx, P(30, -1), 11, sort: 2, lit: lit)
            }
            for _ in 0..<6 { FallArt.leaf(ctx, .maple, at: P(r.range(-32, 32), r.range(-1, 1)), r.range(5, 7), turn: r.range(0, 6.28), flat: 0.6, lit(FallLook.loose(r.unit(), r.unit()))) }
        }
    }

    static func baleAndMums(_ scale: CGFloat, _ v: UInt64, _ flip: Bool) -> Bitmap {
        made("bale", 84, 54, scale, seed: v, flip: flip) { ctx, r in
            let lit = FallArt.out
            FallArt.bale(ctx, P(-2, 0), w: 46, h: 25, lit: lit, rng: &r)
            FallArt.potOfMums(ctx, P(-13, 22), height: 22, color: FallArt.mums[v == 0 ? 0 : 4], lit: lit, rng: &r)
            FallArt.potOfMums(ctx, P(8, 22.5), height: 18, color: FallArt.mums[v == 0 ? 1 : 3], lit: lit, rng: &r)
            FallArt.potOfMums(ctx, P(31, -1), height: 24, color: FallArt.mums[v == 0 ? 2 : 6], lit: lit, rng: &r)
            if FallLook.harvest { FallArt.pumpkin(ctx, P(-30, -1), 17, FallArt.pumpkins[Int(v)], lit: lit) }
        }
    }

    static func bushels(_ scale: CGFloat, _ v: UInt64, _ flip: Bool) -> Bitmap {
        made("bushels", 82, 52, scale, seed: v, flip: flip) { ctx, r in
            let lit = FallArt.out
            FallArt.apples(ctx, -31, -3, 14, rad: 3.4, rows: 2, lit: lit, rng: &r)
            FallArt.basket(ctx, P(-17, 0), w: 30, h: 16, lit: lit)
            FallArt.apples(ctx, 2, 28, 12, rad: 3.4, rows: 2, green: true, lit: lit, rng: &r)
            FallArt.basket(ctx, P(15, -1), w: 28, h: 15, lit: lit)
            for (x, c) in [(CGFloat(-1), RGBA(0xC8242A)), (33, RGBA(0xD83A2E))] { FallArt.apple(ctx, P(x, 2.6), 3.4, c, lit: lit) }
            // a board on a stick
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(-14, 20), P(-13, 46)], lit(RGBA(0x8A6238)), 1.6)
            ctx.setLineCap(.butt)
            let board = R(-29, 33, 31, 13)
            fillRound(ctx, board, 1.4, lit(RGBA(0x2E3A36)))
            ctx.setStrokeColor(lit(RGBA(0xB88448)).cg)
            ctx.setLineWidth(1)
            ctx.stroke(board)
            drawLabel(ctx, v == 0 ? "McINTOSH" : "APPLES", font: fittedFont("Chalkduster", v == 0 ? "McINTOSH" : "APPLES", maxWidth: 26, maxSize: 7), center: P(board.midX, board.midY + 2.2), color: lit(RGBA(0xF4EEDC)))
            drawLabel(ctx, "$4 a basket", font: makeFont("Chalkduster", 3.6), center: P(board.midX, board.midY - 3), color: lit(RGBA(0xF6D27A)))
            drawSnow(ctx, along: [P(board.minX, board.maxY), P(board.maxX, board.maxY)], thick: 2, color: StreetArt.snowTop, seed: 3)
        }
    }

    // MARK: - By the door

    static func pot(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        let lit = FallArt.door
        switch r.int(0, FallLook.harvest ? 5 : 2) {
        case 0, 1, 2:
            FallArt.potOfMums(ctx, b, height: h * 0.94, color: r.pick(FallArt.mums), lit: lit, rng: &r)
        case 3:
            FallArt.sheaf(ctx, P(b.x, b.y), height: h * 1.35, lit: lit, rng: &r)
            FallArt.pumpkin(ctx, P(b.x + r.range(-2, 2), b.y - 0.6), h * 0.42, r.pick(FallArt.pumpkins), lit: lit)
        case 4:
            FallArt.pumpkin(ctx, b, h * 0.62, r.pick(FallArt.pumpkins), lit: lit)
            FallArt.pumpkin(ctx, P(b.x + h * 0.02, b.y + h * 0.44), h * 0.42, r.pick(FallArt.pumpkins), lit: lit)
            FallArt.gourd(ctx, P(b.x + h * (r.chance(0.5) ? 0.38 : -0.38), b.y - 0.5), h * 0.3, sort: r.int(0, 3), lit: lit)
        default:
            FallArt.planter(ctx, b, w: h * 0.56, h: h * 0.42, RGBA(0x5A6470), lit: lit)
            FallArt.cabbage(ctx, P(b.x, b.y + h * 0.58), h * 0.34, lit: lit, rng: &r)
        }
        for _ in 0..<Int(6 * FallLook.fallen) {                     // blown into the doorway
            FallArt.leaf(ctx, .maple, at: P(b.x + r.range(-7, 7), b.y + r.range(-2.4, -0.4)), r.range(1.8, 2.8), turn: r.range(0, 6.28), flat: 0.6, lit(FallLook.loose(r.unit(), r.unit())), ribs: false)
        }
    }

    // MARK: - In the window

    /// The centrepiece of a window: branches from the garden in a big jug, or the best of the pumpkins.
    static func centre(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, rng r: inout RNG) {
        let lit = FallArt.window
        if FallLook.harvest && r.chance(0.4) {
            FallArt.sheaf(ctx, P(b.x, b.y), height: h, lit: lit, rng: &r)
            FallArt.pumpkin(ctx, P(b.x - h * 0.14, b.y), h * 0.42, r.pick(FallArt.pumpkins), lit: lit)
            FallArt.pumpkin(ctx, P(b.x + h * 0.2, b.y), h * 0.3, r.pick(FallArt.pumpkins), lit: lit)
            FallArt.gourd(ctx, P(b.x + h * 0.03, b.y - h * 0.01), h * 0.2, sort: r.int(0, 3), lit: lit)
            return
        }
        let glaze = r.pick([RGBA(0x2F5A7A), RGBA(0xE8DCC4), RGBA(0x8A3A2A), RGBA(0x3E6A58)])
        let mouth = P(b.x, b.y + h * 0.34)
        for i in 0..<8 {
            let a = CGFloat.pi * (0.2 + 0.6 * CGFloat(i) / 7) + r.range(-0.06, 0.06), len = h * r.range(0.44, 0.66)
            let tip = P(mouth.x + cos(a) * len * 0.8, mouth.y + sin(a) * len)
            strokeLine(ctx, [mouth, tip], lit(RGBA(0x4A3424)), max(0.35, h * 0.018))
            for k in 0..<4 {
                let q = lerp(mouth, tip, 0.42 + 0.19 * CGFloat(k))
                FallArt.leaf(ctx, .maple, at: P(q.x + r.range(-0.05, 0.05) * h, q.y + r.range(-0.03, 0.05) * h), h * r.range(0.15, 0.21), turn: a - .pi / 2 + r.range(-0.9, 0.9), lit(FallLook.loose(r.unit(), r.unit())), ribs: h > 24)
            }
        }
        let jug = QuackArt.smooth([P(b.x - h * 0.08, mouth.y + h * 0.02), P(b.x - h * 0.075, b.y + h * 0.26), P(b.x - h * 0.15, b.y + h * 0.14), P(b.x - h * 0.09, b.y),
                                   P(b.x + h * 0.09, b.y), P(b.x + h * 0.15, b.y + h * 0.14), P(b.x + h * 0.075, b.y + h * 0.26), P(b.x + h * 0.08, mouth.y + h * 0.02)])
        ctx.addPath(jug)
        ctx.setFillColor(lit(glaze).cg)
        ctx.fillPath()
        fillEllipse(ctx, R(b.x - h * 0.09, b.y + h * 0.1, h * 0.05, h * 0.1), lit(glaze.mix(.white, 0.5)).with(0.8))
    }

    /// Leaves threaded on a string along the top of the glass.
    static func bunting(_ ctx: CGContext, _ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, rng r: inout RNG) {
        let lit = FallArt.window, n = max(2, Int((x1 - x0) / 3.4))
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n), x = lerp(x0, x1, t), drop = 1.1 * abs(sin(t * .pi * CGFloat(max(1, n / 5))))
            FallArt.leaf(ctx, i % 3 == 2 ? .oak : .maple, at: P(x, y - 0.8 - drop), r.range(3.2, 4.2), turn: .pi + r.range(-0.5, 0.5), lit(FallLook.loose(r.unit(), r.unit())), ribs: false)
        }
    }

    static func candle(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ wax: RGBA) {
        fillRect(ctx, R(b.x - h * 0.16, b.y, h * 0.32, h), FallLook.inside(wax))
        drawGlow(ctx, at: P(b.x, b.y + h * 1.25), radius: h * 1.3, color: RGBA(0xFFD070), alpha: 0.9)
        fillEllipse(ctx, R(b.x - h * 0.08, b.y + h * 1.04, h * 0.16, h * 0.34), RGBA(0xFFF2C0))
    }

    static func pie(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, lit: FallArt.Lit, pumpkin: Bool) {
        fillPoly(ctx, [P(b.x - w * 0.36, b.y), P(b.x + w * 0.36, b.y), P(b.x + w * 0.5, b.y + w * 0.2), P(b.x - w * 0.5, b.y + w * 0.2)], lit(RGBA(0xB8BEC8)))
        fillEllipse(ctx, R(b.x - w * 0.52, b.y + w * 0.1, w * 1.04, w * 0.3), lit(RGBA(0xD89A48)))
        fillEllipse(ctx, R(b.x - w * 0.43, b.y + w * 0.16, w * 0.86, w * 0.22), lit(pumpkin ? RGBA(0xC8642A) : RGBA(0xE8B868)))
        if pumpkin {
            fillEllipse(ctx, R(b.x - w * 0.12, b.y + w * 0.22, w * 0.24, w * 0.12), lit(RGBA(0xFFF8EA)))
        } else {
            for k in -2...2 {
                strokeLine(ctx, [P(b.x + CGFloat(k) * w * 0.15 - w * 0.08, b.y + w * 0.18), P(b.x + CGFloat(k) * w * 0.15 + w * 0.08, b.y + w * 0.36)], lit(RGBA(0xB0682A)), w * 0.035)
            }
        }
    }

    /// A shop window full of fall stock. False for the shops whose usual window will do.
    static func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        let lit = FallArt.window
        let x0 = rc.minX, w = rc.width, h = rc.height, floorY = rc.minY + 0.6
        func behind() { fillRect(ctx, R(x0, rc.minY + h * 0.6, w, h * 0.4), RGBA(0xB05A20, 0.16)) }

        switch kind {
        case .tree:
            behind()
            let left = r.chance(0.5), tx = x0 + w * (left ? 0.28 : 0.72)
            centre(ctx, P(tx, floorY), height: h * 0.9, rng: &r)
            var x = left ? tx + h * 0.4 : x0 + 5
            let end = left ? rc.maxX - 4 : tx - h * 0.4
            while x < end {
                switch r.int(0, 3) {
                case 0: FallArt.pumpkin(ctx, P(x, floorY), r.range(6, 9), r.pick(FallArt.pumpkins), lit: lit)
                case 1: FallArt.gourd(ctx, P(x, floorY), r.range(5, 7.5), sort: r.int(0, 3), lit: lit)
                case 2: candle(ctx, P(x, floorY), r.range(4, 6.5), r.pick([RGBA(0xF4EAD4), RGBA(0xC8502A)]))
                default: FallArt.potOfMums(ctx, P(x, floorY), height: r.range(8, 11), color: r.pick(FallArt.mums), lit: lit, rng: &r)
                }
                x += r.range(7, 9.5)
            }

        case .toys:
            behind()
            if w > 26 {                                             // a kite on the ceiling
                let c = P(x0 + w * r.range(0.35, 0.65), rc.maxY - h * 0.24), s = h * 0.2
                let a = r.pick([RGBA(0xE0483A), RGBA(0x3A8AC8), RGBA(0xF0B02E)])
                fillPoly(ctx, [P(c.x, c.y + s), P(c.x + s * 0.72, c.y + s * 0.2), P(c.x, c.y - s), P(c.x - s * 0.72, c.y + s * 0.2)], lit(a))
                fillPoly(ctx, [P(c.x, c.y + s), P(c.x + s * 0.72, c.y + s * 0.2), P(c.x, c.y + s * 0.2)], lit(a.mix(.white, 0.4)))
                fillPoly(ctx, [P(c.x, c.y - s), P(c.x - s * 0.72, c.y + s * 0.2), P(c.x, c.y + s * 0.2)], lit(a.mix(.white, 0.4)))
                strokeLine(ctx, [P(c.x, c.y - s), P(c.x + s * 0.5, c.y - s * 1.5), P(c.x + s * 0.2, c.y - s * 2)], lit(RGBA(0x6A4A30)), 0.35)
            }
            var x = x0 + 5, i = r.int(0, 3)
            while x < rc.maxX - 4 {
                switch i % 4 {
                case 0:
                    ShopArt.teddy(ctx, P(x, floorY), h * 0.22)
                    fillRound(ctx, R(x - h * 0.15, floorY + h * 0.245, h * 0.3, h * 0.07), 0.6, lit(RGBA(0xE06A1C)))
                case 1:                                             // a wooden duck on wheels, which Quack always stops to look at
                    let s = h * 0.3
                    for wx: CGFloat in [-0.36, 0.36] { fillCircle(ctx, P(x + wx * s, floorY + s * 0.15), s * 0.16, lit(RGBA(0xC8302C))) }
                    fillEllipse(ctx, R(x - s * 0.6, floorY + s * 0.2, s * 1.2, s * 0.56), lit(RGBA(0xF2C23A)))
                    fillCircle(ctx, P(x + s * 0.42, floorY + s * 0.94), s * 0.26, lit(RGBA(0xF2C23A)))
                    fillPoly(ctx, [P(x + s * 0.62, floorY + s * 1.02), P(x + s * 0.98, floorY + s * 0.9), P(x + s * 0.62, floorY + s * 0.82)], lit(RGBA(0xE8701E)))
                    fillCircle(ctx, P(x + s * 0.48, floorY + s * 1.0), s * 0.05, RGBA(0x10121E))
                    fillEllipse(ctx, R(x - s * 0.36, floorY + s * 0.38, s * 0.6, s * 0.26), lit(RGBA(0xD89A22)))
                case 2:                                             // building blocks
                    let s = h * 0.16, cs = [RGBA(0xD8402E), RGBA(0x3A7AC0), RGBA(0x4A9A54), RGBA(0xF0B02E)]
                    for (k, p) in [P(-1, 0), P(0.06, 0), P(-0.45, 1)].enumerated() {
                        let q = R(x + p.x * s, floorY + p.y * s, s * 0.96, s * 0.96)
                        fillRect(ctx, q, lit(cs[(k + i) % 4]))
                        drawLabel(ctx, ["A", "B", "C"][k], font: makeFont("Rockwell-Bold", s * 0.8), center: P(q.midX, q.midY), color: lit(.white))
                    }
                default:                                            // a satchel for school
                    let s = h * 0.34, c = r.pick([RGBA(0x2F6AA8), RGBA(0xC83A34), RGBA(0x4A8A4E)])
                    fillRound(ctx, R(x - s * 0.44, floorY, s * 0.88, s), s * 0.3, lit(c))
                    fillRound(ctx, R(x - s * 0.34, floorY + s * 0.08, s * 0.68, s * 0.42), s * 0.1, lit(c.scaled(0.78)))
                    fillRect(ctx, R(x - s * 0.34, floorY + s * 0.42, s * 0.68, s * 0.06), lit(RGBA(0xF4E0A0)))
                    strokeLine(ctx, [P(x - s * 0.14, floorY + s), P(x, floorY + s * 1.16), P(x + s * 0.14, floorY + s)], lit(c.scaled(0.7)), s * 0.07)
                }
                x += r.range(8.5, 11)
                i += 1
            }

        case .bakery:
            behind()
            for (i, sy) in [floorY, rc.minY + h * 0.36, rc.minY + h * 0.67].enumerated() {
                if i > 0 { fillRect(ctx, R(x0, sy - 0.8, w, 0.8), RGBA(0x6A3A1A, 0.8)) }
                var x = x0 + r.range(3.5, 5)
                while x < rc.maxX - 3.5 {
                    switch r.int(0, 5) {
                    case 0: pie(ctx, P(x, sy), 8, lit: lit, pumpkin: false)
                    case 1: pie(ctx, P(x, sy), 8, lit: lit, pumpkin: true)
                    case 2:                                         // a loaf, slashed along the top
                        fillEllipse(ctx, R(x - 3.4, sy, 6.8, 3.6), lit(RGBA(0xB8742E)))
                        for k in -1...1 { strokeLine(ctx, [P(x + CGFloat(k) * 1.7 - 0.5, sy + 2), P(x + CGFloat(k) * 1.7 + 0.5, sy + 3.2)], lit(RGBA(0xF0CE90)), 0.5) }
                    case 3:                                         // cider doughnuts, piled up
                        for (dx, dy) in [(CGFloat(-1.9), CGFloat(0)), (1.9, 0), (0, 1.6)] {
                            fillEllipse(ctx, R(x + dx - 1.9, sy + dy, 3.8, 2), lit(RGBA(0xC07A34)))
                            fillEllipse(ctx, R(x + dx - 0.7, sy + dy + 0.9, 1.4, 0.6), lit(RGBA(0x6A3A18)))
                        }
                    case 4:                                         // butter tarts
                        for dx: CGFloat in [-2.2, 0.9] {
                            fillPoly(ctx, [P(x + dx - 1, sy), P(x + dx + 1, sy), P(x + dx + 1.6, sy + 1.6), P(x + dx - 1.6, sy + 1.6)], lit(RGBA(0xE0A860)))
                            fillEllipse(ctx, R(x + dx - 1.3, sy + 1.2, 2.6, 0.9), lit(RGBA(0x8A4418)))
                        }
                    default: FallArt.pumpkin(ctx, P(x, sy), 5.4, r.pick(FallArt.pumpkins), lit: lit)
                    }
                    x += r.range(8, 10)
                }
            }

        case .fashion:
            behind()
            let n = max(2, Int(w / 13))
            for i in 0..<n {
                let mx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n)
                if i % 3 == 2 && n > 2 {                             // jumpers, folded and stacked on a stool
                    fillRect(ctx, R(mx - 4.4, floorY, 0.8, 5), lit(RGBA(0x6A4A2E)))
                    fillRect(ctx, R(mx + 3.6, floorY, 0.8, 5), lit(RGBA(0x6A4A2E)))
                    fillRect(ctx, R(mx - 5, floorY + 5, 10, 1), lit(RGBA(0x8A6440)))
                    for k in 0..<4 { fillRound(ctx, R(mx - 4.2, floorY + 6 + CGFloat(k) * 2, 8.4, 1.9), 0.8, lit([RGBA(0xC8502A), RGBA(0xE8DCC4), RGBA(0x4E6A3A), RGBA(0xD8A030)][(k + i) % 4])) }
                } else {
                    dummy(ctx, P(mx, floorY), h * 0.84, rng: &r)
                }
            }

        case .flowers:
            behind()
            var x = x0 + 4.5
            while x < rc.maxX - 3.5 {
                switch r.int(0, 4) {
                case 0:
                    FallArt.planter(ctx, P(x, floorY), w: 6.4, h: 4.6, RGBA(0x5A6470), lit: lit)
                    FallArt.cabbage(ctx, P(x, floorY + 6.4), 4, lit: lit, rng: &r)
                case 1: centre(ctx, P(x, floorY), height: h * r.range(0.46, 0.6), rng: &r)
                default: FallArt.potOfMums(ctx, P(x, floorY), height: r.range(9, 12.5), color: r.pick(FallArt.mums), lit: lit, rng: &r)
                }
                x += r.range(7.5, 10)
            }
            let hung = max(1, Int(w / 22))
            for i in 0..<hung {
                let wx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(hung)
                strokeLine(ctx, [P(wx, rc.maxY), P(wx, rc.maxY - 5)], lit(RGBA(0x8A5A2E)), 0.4)
                FallArt.wreath(ctx, at: P(wx, rc.maxY - 9), radius: 3.5, rng: &r)
            }

        case .gifts:
            behind()
            let n = max(4, Int(w / 5))
            for i in 0..<n {                                        // leaves on threads, turning
                let bx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n) + r.range(-0.8, 0.8), drop = r.range(3, h * 0.46)
                strokeLine(ctx, [P(bx, rc.maxY), P(bx, rc.maxY - drop)], lit(RGBA(0x8A6A4A)).with(0.7), 0.25)
                FallArt.leaf(ctx, FallLook.looseLeaf(r.unit()), at: P(bx, rc.maxY - drop - 1.8), r.range(3.6, 4.8), turn: .pi + r.range(-0.6, 0.6), lit(FallLook.loose(r.unit(), r.unit())), ribs: false)
            }
            fillRect(ctx, R(x0, floorY, w, h * 0.13), lit(RGBA(0x6A4428)))
            var x = x0 + 4
            while x < rc.maxX - 3 {
                let b = P(x, floorY + h * 0.13)
                switch r.int(0, 4) {
                case 0: candle(ctx, b, r.range(4, 6), r.pick([RGBA(0xF4EAD4), RGBA(0xC8502A), RGBA(0xD8A030)]))
                case 1: FallArt.pumpkin(ctx, b, r.range(5.4, 7.5), r.pick(FallArt.pumpkins), lit: lit)
                case 2:                                             // maple syrup, in the leaf-shaped bottle
                    FallArt.leaf(ctx, .maple, at: P(b.x, b.y + 3.4), 6.6, turn: 0, lit(RGBA(0xB0601C)), ribs: false)
                    fillRect(ctx, R(b.x - 0.6, b.y + 6.2, 1.2, 1.5), lit(RGBA(0xC8242A)))
                case 3:                                             // honey and jam
                    for (dx, c) in [(CGFloat(-1.7), RGBA(0xF0A828)), (1.7, RGBA(0x9A1E34))] {
                        fillRound(ctx, R(b.x + dx - 1.5, b.y, 3, 3.8), 0.6, lit(c))
                        fillRect(ctx, R(b.x + dx - 1.6, b.y + 3.6, 3.2, 1.1), lit(RGBA(0xF4EAD4)))
                    }
                default: fillRound(ctx, R(b.x - 2.6, b.y, 5.2, 5.6), 0.8, lit(r.pick([RGBA(0x4E6A3A), RGBA(0x8A3A2A)]))); fillRect(ctx, R(b.x - 0.4, b.y, 0.8, 5.6), lit(RGBA(0xF0D48C)))
                }
                x += r.range(6.4, 8.4)
            }

        default: return false
        }
        if kind != .gifts && FallLook.harvest { bunting(ctx, x0 + 1, rc.maxX - 1, rc.maxY, rng: &r) }
        return true
    }

    /// A shop dummy in something warm and checked.
    private static func dummy(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        let lit = FallArt.window, u = h / 20
        let coat = r.pick([RGBA(0xC8A064), RGBA(0x8A3A2A), RGBA(0x4E6A3A), RGBA(0xE8DCC4), RGBA(0xB0562A), RGBA(0x3A4E6E)])
        let scarf = r.pick([RGBA(0xE06A1C), RGBA(0xF0C040), RGBA(0xB8242E), RGBA(0x2E5A4A)])
        strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 5 * u)], lit(RGBA(0x4A3422)), 0.6)
        fillEllipse(ctx, R(b.x - 2.4 * u, b.y, 4.8 * u, 0.9 * u), lit(RGBA(0x4A3422)))
        let body = [P(b.x - 3.9 * u, b.y + 4.4 * u), P(b.x + 3.9 * u, b.y + 4.4 * u), P(b.x + 3.1 * u, b.y + 14 * u), P(b.x - 3.1 * u, b.y + 14 * u)]
        fillPoly(ctx, body, lit(coat))
        clipped(ctx, to: body) {
            if r.chance(0.5) {                                      // tartan
                for k in 0..<5 {
                    fillRect(ctx, R(b.x - 4 * u, b.y + (5 + CGFloat(k) * 2) * u, 8 * u, 0.6 * u), lit(coat.scaled(0.62)))
                    fillRect(ctx, R(b.x + (CGFloat(k) * 1.8 - 3.9) * u, b.y + 4 * u, 0.5 * u, 10 * u), lit(coat.scaled(0.62)))
                }
            } else {                                                // cable knit
                for k in 0..<4 {
                    for j in 0..<5 { fillCircle(ctx, P(b.x + (CGFloat(k) * 1.8 - 2.7) * u, b.y + (5.6 + CGFloat(j) * 1.8) * u), 0.62 * u, lit(coat.mix(.white, 0.26))) }
                }
            }
            fillRect(ctx, R(b.x + 1.8 * u, b.y + 4 * u, 3 * u, 11 * u), RGBA(0x0A0810, 0.14))
        }
        fillRect(ctx, R(b.x - 3.1 * u, b.y + 13.2 * u, 6.2 * u, 1.7 * u), lit(scarf))
        fillRect(ctx, R(b.x - 2.4 * u, b.y + 9 * u, 1.6 * u, 4.4 * u), lit(scarf.scaled(0.86)))
        fillEllipse(ctx, R(b.x - 1.5 * u, b.y + 14.7 * u, 3 * u, 3.3 * u), lit(RGBA(0xF0E4D0)))
        if r.chance(0.6) {                                          // a flat cap, or a beret
            fillEllipse(ctx, R(b.x - 2.2 * u, b.y + 16.8 * u, 4.4 * u, 1.9 * u), lit(coat.scaled(0.8)))
            fillRect(ctx, R(b.x - 0.2 * u, b.y + 16.7 * u, 2.9 * u, 0.55 * u), lit(coat.scaled(0.6)))
        }
    }

    // MARK: - Upstairs

    /// In a lit window: a cat on the sill, leaves the children have stuck to the glass, or a jar of branches.
    static func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let u = rc.height, x = rc.minX + rc.width * r.range(0.34, 0.66)
        switch r.int(0, 3) {
        case 0:
            let fur = RGBA(0x2A1C18, 0.9), f: CGFloat = r.chance(0.5) ? 1 : -1
            fillEllipse(ctx, R(x - u * 0.11, rc.minY, u * 0.22, u * 0.3), fur)
            fillCircle(ctx, P(x, rc.minY + u * 0.34), u * 0.085, fur)
            for k: CGFloat in [-1, 1] { fillPoly(ctx, [P(x + k * u * 0.085, rc.minY + u * 0.36), P(x + k * u * 0.07, rc.minY + u * 0.47), P(x + k * u * 0.01, rc.minY + u * 0.41)], fur) }
            strokeLine(ctx, [P(x + f * u * 0.08, rc.minY + u * 0.03), P(x + f * u * 0.2, rc.minY + u * 0.05), P(x + f * u * 0.24, rc.minY + u * 0.14)], fur, u * 0.045)
        case 1, 2:
            for _ in 0..<3 {
                FallArt.leaf(ctx, .maple, at: P(rc.minX + rc.width * r.range(0.2, 0.8), rc.minY + u * r.range(0.2, 0.8)), u * r.range(0.17, 0.24), turn: r.range(-0.6, 0.6),
                             FallLook.inside(FallLook.loose(r.unit(), 0.4)).with(0.92), ribs: false)
            }
        default:
            FallArt.potOfMums(ctx, P(x, rc.minY), height: u * 0.44, color: r.pick(FallArt.mums), lit: FallArt.window, rng: &r)
        }
    }

    /// A window box.
    static func sill(_ ctx: CGContext, _ p: CGPoint, width w: CGFloat, rng r: inout RNG) {
        let lit = FallArt.out, c = r.pick(FallArt.mums)
        for i in 0..<5 {
            let x = p.x + (CGFloat(i) - 2) * w * 0.2
            if FallLook.harvest && i == 2 {
                FallArt.pumpkin(ctx, P(x, p.y + 1.4), w * 0.28, r.pick(FallArt.pumpkins), lit: lit)
            } else {
                FallArt.mumDome(ctx, P(x, p.y + 2.2), rx: w * 0.13, ry: w * 0.11, c, lit: lit, rng: &r)
            }
        }
        fillRect(ctx, R(p.x - w * 0.54, p.y - 1.2, w * 1.08, 2.9), lit(RGBA(0x5A3E2C)))
        fillRect(ctx, R(p.x - w * 0.54, p.y + 1.1, w * 1.08, 0.6), lit(RGBA(0x8A6448)))
    }
}
