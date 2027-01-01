import AppKit
import CoreText

/// What the shops sell when it is not Christmas. Each thing is a few flat shapes standing on the point `b`, the
/// middle of its foot, in the same night colours as the rest of the street.
extension ShopArt {

    /// Fills a window with ordinary goods, the same all year but for the clothes and a few things that go with the
    /// season. Returns false for the kinds of shop whose usual window will do.
    static func stock(_ ctx: CGContext, _ rc: CGRect, _ kind: Display, _ goods: Goods, fx: FX, rng r: inout RNG) -> Bool {
        let x0 = rc.minX, y0 = rc.minY, w = rc.width, h = rc.height, floorY = rc.minY + 0.6
        /// Shelves right across the window, with something put on each every so often.
        func shelves(_ heights: [CGFloat], _ wood: RGBA = RGBA(0x6A3A1A, 0.8), step: ClosedRange<CGFloat> = 7.5...10.5, _ put: (CGPoint, Int) -> Void) {
            for (i, f) in heights.enumerated() {
                let sy = i == 0 ? floorY : y0 + h * f
                if i > 0 { fillRect(ctx, R(x0, sy - 0.8, w, 0.8), wood) }
                var x = x0 + r.range(3, 5)
                while x < rc.maxX - 2.5 {
                    put(P(x, sy), i)
                    x += r.range(step)
                }
            }
        }
        switch (kind, goods) {
        case (.hockey, .sports):
            for i in 0..<max(1, Int(w / 20)) {                                   // pennants and rackets on the wall
                let px = x0 + w * (CGFloat(i) + 0.5) / CGFloat(max(1, Int(w / 20)))
                if i % 2 == 0 { pennant(ctx, P(px - 5, y0 + h * 0.64), 11, [RGBA(0x1F5FB0), RGBA(0xD8902A), RGBA(0x2A7A78)][(i / 2 + r.int(0, 2)) % 3]) }
                else { racket(ctx, P(px, y0 + h * 0.42), 9.5) }
            }
            var x = x0 + 5, i = r.int(0, 4)
            while x < rc.maxX - 4 {
                switch i % 5 {
                case 0: ball(ctx, P(x, floorY), 3.4, .basket)
                case 1: bicycle(ctx, P(x + 3, floorY), 7.4, r.pick([RGBA(0x2A8C8A), RGBA(0xC8502A), RGBA(0x2A5FB0)])); x += 8
                case 2: ball(ctx, P(x, floorY), 2.9, .soccer)
                case 3: glove(ctx, P(x, floorY), 5.4)
                default: ball(ctx, P(x - 1.4, floorY), 1.5, .baseball); ball(ctx, P(x + 1.6, floorY), 1.5, .tennis); ball(ctx, P(x + 0.1, floorY + 2.5), 1.5, .baseball)
                }
                x += r.range(8, 10.5)
                i += 1
            }
            return true

        case (.bakery, .cheese):
            shelves([0, 0.36, 0.67]) { p, _ in
                switch r.int(0, 3) {
                case 0: cheeseWheel(ctx, p, r.range(2.6, 3.5), r.pick([RGBA(0xE0A030), RGBA(0xB83A30), RGBA(0xEFE0B4)]))
                case 1: cheeseWedge(ctx, p, r.range(4.6, 6))
                case 2: for k in 0..<2 { cheeseWheel(ctx, P(p.x, p.y + CGFloat(k) * 2.5), 2.8 - CGFloat(k) * 0.4, RGBA(0xEFE0B4)) }
                default: bottle(ctx, P(p.x - 1, p.y), 6, RGBA(0x3A5A3A)); jar(ctx, P(p.x + 2.2, p.y), 3.4, RGBA(0xC88A2A))
                }
            }
            return true

        case (.bakery, _):
            shelves([0, 0.36, 0.67]) { p, i in
                switch (i == 0 ? r.int(0, 6) : r.int(0, 5)) {
                case 0: cake(ctx, p, rng: &r)
                case 1: loaf(ctx, p, r.range(6, 7.4))
                case 2: croissant(ctx, P(p.x, p.y + 0.3), 6.4)
                case 3: for k in 0..<3 { fillEllipse(ctx, R(p.x - 2.2, p.y + CGFloat(k) * 1.1, 4.4, 1.5), k % 2 == 0 ? RGBA(0xC8883A) : RGBA(0xE6B866)) }
                case 4: cupcake(ctx, P(p.x - 1.9, p.y), 3.6, rng: &r); cupcake(ctx, P(p.x + 1.9, p.y), 3.6, rng: &r)
                case 5: doughnut(ctx, P(p.x, p.y + 2.2), 2.2, rng: &r)
                default: breadBasket(ctx, p, rng: &r)
                }
            }
            return true

        case (.toys, _):
            if w > 26 { kite(ctx, P(x0 + w * r.range(0.3, 0.7), y0 + h * 0.62), 4) }
            var x = x0 + 5, i = r.int(0, 6)
            while x < rc.maxX - 4 {
                switch i % 7 {
                case 0: teddy(ctx, P(x, floorY), h * 0.2, ribbon: RGBA(0x2A6FC0))
                case 1: toyTrain(ctx, P(x - 2, floorY), rng: &r); x += 9
                case 2: robot(ctx, P(x, floorY), h * 0.5)
                case 3: blocks(ctx, P(x, floorY), rng: &r); x += 2
                case 4: toyDuck(ctx, P(x, floorY), h * 0.42)
                case 5: ball(ctx, P(x, floorY), 3.3, .beach)
                default: rocket(ctx, P(x, floorY), h * 0.6)
                }
                x += r.range(9, 11.5)
                i += 1
            }
            return true

        case (.fashion, _) where Env.season != .winter:
            let n = max(2, Int(w / 15))
            for i in 0..<n { mannequinInSeason(ctx, P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n), floorY), h * 0.8, rng: &r) }
            return true

        case (.gifts, .records):
            let n = max(2, Int(w / 9))                                           // sleeves on the wall, and a turntable
            for row in 0..<2 {
                for i in 0..<n {
                    let s: CGFloat = 6.6, c = P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n) - s / 2, y0 + h * (row == 0 ? 0.37 : 0.68))
                    sleeve(ctx, R(c.x, c.y, s, s), rng: &r)
                }
            }
            fillRect(ctx, R(x0, y0, w, 3.4), RGBA(0x4A2E1C))
            var x = x0 + 3
            let deck = x0 + w * r.range(0.35, 0.65)
            while x < rc.maxX - 3 {
                if abs(x - deck) > 6.5 { fillRect(ctx, R(x, floorY + 2.8, 0.8, r.range(3.6, 4.6)), r.pick(paints)) }
                x += 1.1
            }
            turntable(ctx, P(deck, floorY + 2.8), 10)
            return true

        case (.gifts, _):
            shelves([0, 0.37, 0.68], RGBA(0x5A3420, 0.85), step: 7...9.5) { p, _ in
                switch r.int(0, 4) {
                case 0: chocolateBox(ctx, p, r.range(5.4, 7), r.pick(paints))
                case 1: truffles(ctx, p)
                case 2: jar(ctx, p, r.range(4.6, 5.8), r.pick([RGBA(0xE88AA8), RGBA(0xE8B84A), RGBA(0x8AC0B0), RGBA(0x8A4A2A)]))
                case 3: for k in 0..<3 { fillRound(ctx, R(p.x - 2.6 + CGFloat(k) * 0.3, p.y + CGFloat(k) * 1.5, 5.2 - CGFloat(k) * 0.6, 1.4), 0.3, paints[(k * 2 + Int(p.x)) % paints.count]) }
                default: cake(ctx, p, rng: &r)
                }
            }
            return true

        case (.tree, .hardware):
            shelves([0, 0.42, 0.7], RGBA(0x5A4A3A, 0.85), step: 7.5...10) { p, i in
                switch i == 0 ? r.int(0, 3) : r.int(4, 7) {
                case 0: wateringCan(ctx, p, 7, r.pick([RGBA(0x5E8A78), RGBA(0x7A8A98), RGBA(0xC87A3A)]))
                case 1: bucketOfTools(ctx, p, 9)
                case 2: paintTins(ctx, p, rng: &r)
                case 3: seasonal(ctx, p, rng: &r)
                case 4: paintTins(ctx, p, rng: &r)
                case 5: birdhouse(ctx, p, 6.4, r.pick(paints))
                case 6: lantern(ctx, p, 5.6)
                default: jar(ctx, p, 4.4, RGBA(0xB0A89A))
                }
            }
            return true

        case (.tree, _):
            let left = r.chance(0.5), tx = x0 + w * (left ? 0.25 : 0.75)
            Env.dressing.windowPiece(ctx, P(tx, floorY), height: h * 0.8, fx: fx, rng: &r)
            let a = left ? tx + h * 0.28 : x0 + 2, b = left ? rc.maxX - 2 : tx - h * 0.28
            if b - a > 8 {
                fillRect(ctx, R(a, y0 + h * 0.4, b - a, 0.8), RGBA(0x7A4A26, 0.9))                 // a dresser of pretty things
                picture(ctx, R(a + (b - a) * 0.5 - 5, y0 + h * 0.66, 10, 6.6), souvenir: goods == .souvenirs)
                for (i, sy) in [floorY, y0 + h * 0.4 + 0.8].enumerated() {
                    var x = a + 3
                    while x < b - 2 {
                        switch r.int(0, 5) {
                        case 0: mug(ctx, P(x, sy), 3, r.pick(paints), leaf: goods == .souvenirs)
                        case 1: vase(ctx, P(x, sy), i == 0 ? 8 : 6, r.pick(paints), rng: &r)
                        case 2: lantern(ctx, P(x, sy), 5)
                        case 3: cushion(ctx, P(x, sy), 5, r.pick(paints), leaf: goods == .souvenirs)
                        case 4: if i == 0 { seasonal(ctx, P(x, sy), rng: &r) } else { jar(ctx, P(x, sy), 4.2, RGBA(0xC88A2A)) }
                        default: birdhouse(ctx, P(x, sy), 5.4, r.pick(paints))
                        }
                        x += r.range(6.4, 8.4)
                    }
                }
            }
            return true

        default:
            return false
        }
    }

    /// Cheerful colours that do not make anybody think of Christmas when they are put side by side.
    private static let paints = [RGBA(0x2A7F8C), RGBA(0xD07A38), RGBA(0xE0B040), RGBA(0x3A68A8), RGBA(0xC8607A), RGBA(0xE8E0D0), RGBA(0x6A5A8E)]

    private static func loaf(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat) {
        fillRound(ctx, R(b.x - w / 2, b.y, w, w * 0.5), w * 0.24, RGBA(0xA8642A))
        fillRound(ctx, R(b.x - w / 2 + 0.4, b.y + w * 0.16, w - 0.8, w * 0.32), w * 0.16, RGBA(0xC98840))
        for k in 0..<3 {
            let x = b.x - w * 0.26 + CGFloat(k) * w * 0.26
            strokeLine(ctx, [P(x - 0.5, b.y + w * 0.24), P(x + 0.5, b.y + w * 0.44)], RGBA(0xF2D8A0), 0.5)
        }
    }

    private static func croissant(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat) {
        for (dx, dy, r) in [(-0.42, 0.04, 0.10), (0.42, 0.04, 0.10), (-0.28, 0.14, 0.15), (0.28, 0.14, 0.15), (0, 0.2, 0.2)] as [(CGFloat, CGFloat, CGFloat)] {
            let c = P(b.x + dx * w, b.y + (dy + 0.06) * w)
            fillCircle(ctx, c, r * w, RGBA(0xB06E2C))
            fillCircle(ctx, P(c.x - 0.03 * w, c.y + 0.03 * w), r * w * 0.78, RGBA(0xDDA050))
        }
    }

    private static func cupcake(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        fillPoly(ctx, [P(b.x - h * 0.3, b.y), P(b.x + h * 0.3, b.y), P(b.x + h * 0.42, b.y + h * 0.5), P(b.x - h * 0.42, b.y + h * 0.5)], RGBA(0x9A5A34))
        let icing = r.pick([RGBA(0xF2A8BC), RGBA(0xFFF2DC), RGBA(0xA8D4CC), RGBA(0x6A3A24)])
        fillEllipse(ctx, R(b.x - h * 0.48, b.y + h * 0.42, h * 0.96, h * 0.34), icing)
        fillEllipse(ctx, R(b.x - h * 0.32, b.y + h * 0.62, h * 0.64, h * 0.32), icing.mix(.white, 0.25))
        fillCircle(ctx, P(b.x, b.y + h * 0.98), h * 0.09, RGBA(0xC8506A))
    }

    private static func doughnut(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, rng r: inout RNG) {
        fillCircle(ctx, c, s, RGBA(0xC88844))
        fillCircle(ctx, P(c.x, c.y + s * 0.06), s * 0.86, r.pick([RGBA(0xF09AB4), RGBA(0x6A3A22), RGBA(0xFFF0D8)]))
        fillCircle(ctx, c, s * 0.34, RGBA(0xF0DCB8))
        for i in 0..<7 {
            let a = CGFloat(i) * 0.9 + 0.3
            fillCircle(ctx, P(c.x + cos(a) * s * 0.6, c.y + sin(a) * s * 0.6), 0.2, [RGBA(0xFFE060), RGBA(0x5AB0E0), .white][i % 3])
        }
    }

    private static func breadBasket(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        for k in 0..<4 {
            let x = b.x - 2.1 + CGFloat(k) * 1.4, lean = (CGFloat(k) - 1.5) * 0.9
            ctx.setLineCap(.round)
            let top = P(x + lean, b.y + r.range(5.4, 6.6))
            strokeLine(ctx, [P(x, b.y + 2), top], k % 2 == 0 ? RGBA(0xB87430) : RGBA(0xA4602A), 1.5)
            for j in 0..<2 { fillCircle(ctx, P(x + lean * 0.8 - 0.1, top.y - 0.3 - CGFloat(j) * 1.1), 0.3, RGBA(0xF0D090)) }   // floury slashes
            ctx.setLineCap(.butt)
        }
        fillPoly(ctx, [P(b.x - 2.5, b.y), P(b.x + 2.5, b.y), P(b.x + 3.2, b.y + 3.6), P(b.x - 3.2, b.y + 3.6)], RGBA(0x8A5A2C))
        for yy: CGFloat in [1, 2.1] { fillRect(ctx, R(b.x - 2.8, b.y + yy, 5.6, 0.4), RGBA(0xC09050)) }
    }

    private static func cheeseWheel(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, _ c: RGBA) {
        fillRound(ctx, R(b.x - s, b.y, s * 2, s * 0.84), s * 0.22, c.scaled(0.84))
        fillEllipse(ctx, R(b.x - s, b.y + s * 0.5, s * 2, s * 0.56), c)
    }

    private static func cheeseWedge(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat) {
        let c = RGBA(0xE8B848)
        fillPoly(ctx, [P(b.x - w / 2, b.y), P(b.x + w / 2, b.y), P(b.x + w / 2, b.y + w * 0.5), P(b.x - w / 2, b.y + w * 0.18)], c)
        fillPoly(ctx, [P(b.x - w / 2, b.y + w * 0.18), P(b.x + w / 2, b.y + w * 0.5), P(b.x + w * 0.3, b.y + w * 0.62)], c.mix(.white, 0.4))
        for (dx, dy, s) in [(-0.1, 0.12, 0.06), (0.16, 0.24, 0.08), (0.34, 0.1, 0.05)] as [(CGFloat, CGFloat, CGFloat)] {
            fillCircle(ctx, P(b.x + dx * w, b.y + dy * w), s * w, c.scaled(0.72))
        }
    }

    private static func bottle(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        fillRound(ctx, R(b.x - h * 0.15, b.y, h * 0.3, h * 0.66), h * 0.06, c)
        fillRect(ctx, R(b.x - h * 0.055, b.y + h * 0.6, h * 0.11, h * 0.4), c)
        fillRect(ctx, R(b.x - h * 0.15, b.y + h * 0.2, h * 0.3, h * 0.24), RGBA(0xF0E6D0))
    }

    private static func jar(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        fillRound(ctx, R(b.x - h * 0.34, b.y, h * 0.68, h * 0.84), h * 0.12, RGBA(0xEAF2F4, 0.7))
        fillRound(ctx, R(b.x - h * 0.29, b.y + h * 0.05, h * 0.58, h * 0.58), h * 0.08, c)
        for k in 0..<5 { fillCircle(ctx, P(b.x + (CGFloat(k % 3) - 1) * h * 0.18, b.y + h * (0.16 + 0.2 * CGFloat(k / 2))), h * 0.07, c.mix(.white, 0.35)) }
        fillRect(ctx, R(b.x - h * 0.27, b.y + h * 0.84, h * 0.54, h * 0.14), RGBA(0x8A8E98))
    }

    private static func chocolateBox(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, _ c: RGBA) {
        fillRect(ctx, R(b.x - w / 2, b.y, w, w * 0.62), c)
        fillRect(ctx, R(b.x - w / 2, b.y + w * 0.5, w, w * 0.12), c.scaled(1.2))
        let gold = RGBA(0xF0DCA0)
        fillRect(ctx, R(b.x - w * 0.06, b.y, w * 0.12, w * 0.62), gold)
        fillEllipse(ctx, R(b.x - w * 0.2, b.y + w * 0.6, w * 0.2, w * 0.13), gold)
        fillEllipse(ctx, R(b.x, b.y + w * 0.6, w * 0.2, w * 0.13), gold)
    }

    private static func truffles(_ ctx: CGContext, _ b: CGPoint) {
        fillRect(ctx, R(b.x - 3.6, b.y, 7.2, 0.6), RGBA(0xF2F0EA))
        for row in 0..<3 {
            for k in 0..<(3 - row) {
                let c = P(b.x + (CGFloat(k) - CGFloat(2 - row) / 2) * 2, b.y + 1.5 + CGFloat(row) * 1.6)
                fillCircle(ctx, c, 1.02, (k + row) % 2 == 0 ? RGBA(0x5A2E1A) : RGBA(0x8A5230))
                fillCircle(ctx, P(c.x - 0.3, c.y + 0.35), 0.28, RGBA(0xE8C8A0, 0.7))
            }
        }
    }

    private static func sleeve(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let c = r.pick(paints), d = r.pick(paints).mix(RGBA(0xFFF6E0), 0.3)
        fillRect(ctx, rc, c)
        switch r.int(0, 3) {
        case 0: fillCircle(ctx, P(rc.midX, rc.midY), rc.width * 0.3, d)
        case 1: for k in 0..<3 { fillRect(ctx, R(rc.minX, rc.minY + rc.height * (0.15 + 0.28 * CGFloat(k)), rc.width, rc.height * 0.13), d) }
        case 2: fillPoly(ctx, [P(rc.minX, rc.minY), P(rc.maxX, rc.minY), P(rc.maxX, rc.maxY)], d)
        default: fillRect(ctx, R(rc.minX + rc.width * 0.16, rc.minY + rc.height * 0.16, rc.width * 0.68, rc.height * 0.44), d)
        }
        fillRect(ctx, R(rc.minX + rc.width * 0.12, rc.maxY - rc.height * 0.18, rc.width * 0.5, rc.height * 0.07), RGBA(0xFFF8E8, 0.9))
    }

    private static func turntable(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat) {
        fillRound(ctx, R(b.x - w / 2, b.y, w, w * 0.26), 0.5, RGBA(0x8A5630))
        fillEllipse(ctx, R(b.x - w * 0.42, b.y + w * 0.22, w * 0.66, w * 0.14), RGBA(0x14141A))
        fillEllipse(ctx, R(b.x - w * 0.17, b.y + w * 0.265, w * 0.16, w * 0.045), RGBA(0xE0803A))
        strokeLine(ctx, [P(b.x + w * 0.4, b.y + w * 0.26), P(b.x + w * 0.4, b.y + w * 0.42), P(b.x + w * 0.08, b.y + w * 0.34)], RGBA(0xD0D4DC), 0.4)
    }

    private static func robot(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let u = h / 12, c = RGBA(0x6A9AB0)
        for dx: CGFloat in [-1.5, 1.5] { fillRect(ctx, R(b.x + (dx - 0.8) * u, b.y, 1.6 * u, 2.6 * u), c.scaled(0.7)) }
        fillRound(ctx, R(b.x - 2.8 * u, b.y + 2.4 * u, 5.6 * u, 4.8 * u), 0.5 * u, c)
        for dx: CGFloat in [-3.9, 2.9] { fillRect(ctx, R(b.x + dx * u, b.y + 3 * u, 1 * u, 3.6 * u), c.scaled(0.8)) }
        fillRect(ctx, R(b.x - 1.6 * u, b.y + 3.8 * u, 3.2 * u, 1.8 * u), RGBA(0xF0E6D0))
        fillCircle(ctx, P(b.x - 0.7 * u, b.y + 4.7 * u), 0.45 * u, RGBA(0xE0703A))
        fillCircle(ctx, P(b.x + 0.7 * u, b.y + 4.7 * u), 0.45 * u, RGBA(0xE8B840))
        fillRound(ctx, R(b.x - 2.1 * u, b.y + 7.5 * u, 4.2 * u, 3 * u), 0.5 * u, c.scaled(1.12))
        for dx: CGFloat in [-0.9, 0.9] { fillCircle(ctx, P(b.x + dx * u, b.y + 9.2 * u), 0.55 * u, RGBA(0xFFF6D0)); fillCircle(ctx, P(b.x + dx * u, b.y + 9.2 * u), 0.24 * u, RGBA(0x14141A)) }
        strokeLine(ctx, [P(b.x, b.y + 10.5 * u), P(b.x, b.y + 12 * u)], c.scaled(0.7), 0.4 * u)
        fillCircle(ctx, P(b.x, b.y + 12.1 * u), 0.5 * u, RGBA(0xE0703A))
    }

    private static func blocks(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        let font = makeFont("AvenirNext-Heavy", 3.1)
        for (k, (dx, dy)) in ([(-2.2, 0), (2.2, 0), (0.1, 4.1)] as [(CGFloat, CGFloat)]).enumerated() {
            let rc = R(b.x + dx - 2, b.y + dy, 4, 4)
            fillRound(ctx, rc, 0.5, [RGBA(0xE0A83A), RGBA(0x3A7AB0), RGBA(0xD0683A)][k])
            fillRound(ctx, rc.insetBy(dx: 0.5, dy: 0.5), 0.3, RGBA(0xF6EEDC))
            drawLabel(ctx, ["T", "O", "Q"][k], font: font, center: P(rc.midX, rc.midY), color: [RGBA(0xC8642A), RGBA(0x2A5A90), RGBA(0x2A7F8C)][k])
        }
    }

    /// A little grey duck who looks like somebody we know.
    private static func toyDuck(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let grey = RGBA(0x9EA4AC), bill = RGBA(0xF0A83A)
        for dx: CGFloat in [-0.2, 0.16] { fillEllipse(ctx, R(b.x + dx * h - h * 0.13, b.y, h * 0.3, h * 0.1), bill) }
        fillEllipse(ctx, R(b.x - h * 0.36, b.y + h * 0.05, h * 0.72, h * 0.54), grey)
        fillEllipse(ctx, R(b.x - h * 0.19, b.y + h * 0.09, h * 0.38, h * 0.36), grey.mix(.white, 0.5))
        fillCircle(ctx, P(b.x, b.y + h * 0.71), h * 0.27, grey)
        fillEllipse(ctx, R(b.x - h * 0.16, b.y + h * 0.58, h * 0.32, h * 0.13), bill)
        for dx: CGFloat in [-0.1, 0.1] { fillCircle(ctx, P(b.x + dx * h, b.y + h * 0.79), h * 0.035, RGBA(0x14141A)) }
    }

    private static func rocket(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let c = RGBA(0xEDE8DC), fin = RGBA(0xD0683A)
        fillPoly(ctx, [P(b.x - h * 0.24, b.y), P(b.x - h * 0.1, b.y + h * 0.16), P(b.x - h * 0.1, b.y + h * 0.4)], fin)
        fillPoly(ctx, [P(b.x + h * 0.24, b.y), P(b.x + h * 0.1, b.y + h * 0.16), P(b.x + h * 0.1, b.y + h * 0.4)], fin)
        fillEllipse(ctx, R(b.x - h * 0.15, b.y + h * 0.06, h * 0.3, h * 0.94), c)
        ctx.saveGState()
        ctx.clip(to: R(b.x - h * 0.2, b.y + h * 0.74, h * 0.4, h * 0.3))
        fillEllipse(ctx, R(b.x - h * 0.15, b.y + h * 0.06, h * 0.3, h * 0.94), fin)
        ctx.restoreGState()
        fillCircle(ctx, P(b.x, b.y + h * 0.56), h * 0.075, RGBA(0x3A7AB0))
    }

    private static func kite(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) {
        let pts = [P(c.x, c.y + s), P(c.x + s * 0.72, c.y + s * 0.2), P(c.x, c.y - s), P(c.x - s * 0.72, c.y + s * 0.2)]
        fillPoly(ctx, pts, RGBA(0x3A8CB0))
        fillPoly(ctx, [pts[0], pts[1], P(c.x, c.y + s * 0.2)], RGBA(0xF0B840))
        fillPoly(ctx, [pts[2], pts[3], P(c.x, c.y + s * 0.2)], RGBA(0xE07848))
        strokeLine(ctx, [pts[2], P(c.x + 1.4, c.y - s * 1.3), P(c.x - 0.8, c.y - s * 1.6), P(c.x + 1, c.y - s * 1.9)], RGBA(0x5A5048), 0.35)
    }

    private enum Ball { case beach, basket, soccer, baseball, tennis }
    private static func ball(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, _ kind: Ball) {
        let c = P(b.x, b.y + s)
        ctx.saveGState()
        ctx.addEllipse(in: R(c.x - s, c.y - s, s * 2, s * 2))
        ctx.clip()
        switch kind {
        case .beach:
            for i in 0..<6 {
                let a = CGFloat(i) / 6 * 2 * .pi, e = CGFloat(i + 1) / 6 * 2 * .pi, o = P(c.x - s * 0.2, c.y + s * 0.25)
                fillPoly(ctx, [o, P(o.x + cos(a) * s * 3, o.y + sin(a) * s * 3), P(o.x + cos(e) * s * 3, o.y + sin(e) * s * 3)],
                         [RGBA(0xF4F0E6), RGBA(0x2A8CC0), RGBA(0xF4F0E6), RGBA(0xF0B840), RGBA(0xF4F0E6), RGBA(0xE0683A)][i])
            }
        case .basket:
            fillCircle(ctx, c, s, RGBA(0xD0702A))
            strokeLine(ctx, [P(c.x - s, c.y), P(c.x + s, c.y)], RGBA(0x3A2014), 0.35)
            strokeLine(ctx, [P(c.x, c.y - s), P(c.x, c.y + s)], RGBA(0x3A2014), 0.35)
            for sx: CGFloat in [-1, 1] { ctx.strokeEllipse(in: R(c.x + sx * s * 1.3 - s * 0.9, c.y - s * 0.9, s * 1.8, s * 1.8)) }
        case .soccer:
            fillCircle(ctx, c, s, RGBA(0xF2F2F0))
            fillPoly(ctx, starPoints(c, s * 0.36, s * 0.3), RGBA(0x1C1C24))
            for i in 0..<5 {
                let a = CGFloat(i) / 5 * 2 * .pi + .pi / 2
                fillCircle(ctx, P(c.x + cos(a) * s * 0.95, c.y + sin(a) * s * 0.95), s * 0.26, RGBA(0x1C1C24))
            }
        case .baseball, .tennis:
            fillCircle(ctx, c, s, kind == .tennis ? RGBA(0xC8D83A) : RGBA(0xF2EEE2))
            ctx.setStrokeColor((kind == .tennis ? RGBA(0xF4F8E0) : RGBA(0xC84038)).cg)
            ctx.setLineWidth(0.3)
            for sx: CGFloat in [-1, 1] { ctx.strokeEllipse(in: R(c.x + sx * s * 1.3 - s * 0.9, c.y - s * 0.9, s * 1.8, s * 1.8)) }
        }
        fillCircle(ctx, P(c.x - s * 0.35, c.y + s * 0.4), s * 0.3, RGBA(0xFFFFFF, 0.28))
        ctx.restoreGState()
    }

    private static func pennant(_ ctx: CGContext, _ p: CGPoint, _ w: CGFloat, _ c: RGBA) {
        fillPoly(ctx, [P(p.x, p.y - w * 0.22), P(p.x, p.y + w * 0.22), P(p.x + w, p.y)], c)
        fillRect(ctx, R(p.x, p.y - w * 0.22, w * 0.08, w * 0.44), RGBA(0xF6F0E0))
        fillPoly(ctx, mapleLeaf(P(p.x + w * 0.3, p.y - w * 0.12), w * 0.25), RGBA(0xF6F0E0))
    }

    private static func racket(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        strokeLine(ctx, [b, P(b.x, b.y + h * 0.42)], RGBA(0x5A3A24), 0.9)
        ctx.setStrokeColor(RGBA(0xF4F0E4, 0.7).cg)
        ctx.setLineWidth(0.2)
        for k in -2...2 {
            ctx.strokeLineSegments(between: [P(b.x + CGFloat(k) * h * 0.08, b.y + h * 0.5), P(b.x + CGFloat(k) * h * 0.08, b.y + h * 0.94),
                                             P(b.x - h * 0.17, b.y + h * (0.7 + CGFloat(k) * 0.085)), P(b.x + h * 0.17, b.y + h * (0.7 + CGFloat(k) * 0.085))])
        }
        ctx.setStrokeColor(RGBA(0xC8703A).cg)
        ctx.setLineWidth(0.7)
        ctx.strokeEllipse(in: R(b.x - h * 0.2, b.y + h * 0.42, h * 0.4, h * 0.56))
    }

    private static func glove(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat) {
        let c = RGBA(0x9A5A2C)
        for k in 0..<4 { fillEllipse(ctx, R(b.x + (CGFloat(k) * 0.22 - 0.52) * s, b.y + s * 0.36, s * 0.27, s * (0.56 + (k == 1 || k == 2 ? 0.1 : 0))), c.scaled(k % 2 == 0 ? 1 : 1.12)) }
        fillEllipse(ctx, R(b.x - s * 0.52, b.y, s * 0.98, s * 0.72), c)
        fillEllipse(ctx, R(b.x + s * 0.26, b.y + s * 0.2, s * 0.34, s * 0.5), c.scaled(1.12))
        fillCircle(ctx, P(b.x - s * 0.02, b.y + s * 0.4), s * 0.19, RGBA(0xF2EEE2))
    }

    private static func bicycle(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        let rad = h * 0.36, a = P(b.x - h * 0.6, b.y + rad), d = P(b.x + h * 0.6, b.y + rad)
        ctx.setStrokeColor(RGBA(0x24242C).cg)
        ctx.setLineWidth(0.6)
        for p in [a, d] { ctx.strokeEllipse(in: R(p.x - rad, p.y - rad, rad * 2, rad * 2)) }
        let seat = P(b.x - h * 0.22, b.y + h * 0.84), crank = P(b.x - h * 0.06, b.y + rad), head = P(b.x + h * 0.4, b.y + h * 0.84)
        ctx.setLineJoin(.round)
        strokeLine(ctx, [a, seat, head, crank, a], c, 0.75)
        strokeLine(ctx, [seat, crank], c, 0.75)
        strokeLine(ctx, [d, head, P(b.x + h * 0.34, b.y + h), P(b.x + h * 0.52, b.y + h * 1.02)], c, 0.65)
        fillEllipse(ctx, R(seat.x - h * 0.13, seat.y, h * 0.28, h * 0.1), RGBA(0x24242C))
    }

    private static func wateringCan(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, _ c: RGBA) {
        fillPoly(ctx, [P(b.x + w * 0.16, b.y + w * 0.14), P(b.x + w * 0.52, b.y + w * 0.58), P(b.x + w * 0.45, b.y + w * 0.63), P(b.x + w * 0.1, b.y + w * 0.36)], c.scaled(0.86))
        fillPoly(ctx, [P(b.x + w * 0.4, b.y + w * 0.66), P(b.x + w * 0.58, b.y + w * 0.52), P(b.x + w * 0.62, b.y + w * 0.62), P(b.x + w * 0.48, b.y + w * 0.74)], c.scaled(1.1))
        ctx.setStrokeColor(c.scaled(0.8).cg)
        ctx.setLineWidth(w * 0.07)
        ctx.strokeEllipse(in: R(b.x - w * 0.52, b.y + w * 0.14, w * 0.4, w * 0.46))
        fillRound(ctx, R(b.x - w * 0.3, b.y, w * 0.52, w * 0.54), w * 0.05, c)
        fillRect(ctx, R(b.x - w * 0.24, b.y + w * 0.04, w * 0.08, w * 0.44), RGBA(0xFFFFFF, 0.25))
    }

    private static func bucketOfTools(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        for (dx, top, c) in [(-0.16, 1.0, RGBA(0xC89858)), (0.0, 0.86, RGBA(0x8A5A34)), (0.16, 1.06, RGBA(0xC89858))] as [(CGFloat, CGFloat, RGBA)] {
            strokeLine(ctx, [P(b.x + dx * h * 0.6, b.y + h * 0.2), P(b.x + dx * h * 1.5, b.y + top * h)], c, 0.6)
        }
        fillPoly(ctx, [P(b.x - h * 0.34, b.y + h * 0.98), P(b.x - h * 0.14, b.y + h * 1.02), P(b.x - h * 0.2, b.y + h * 1.26), P(b.x - h * 0.3, b.y + h * 1.24)], RGBA(0x8A96A4))   // a spade
        for k in 0..<4 { strokeLine(ctx, [P(b.x + h * (0.16 + 0.06 * CGFloat(k)), b.y + h * 1.06), P(b.x + h * (0.16 + 0.06 * CGFloat(k)), b.y + h * 1.24)], RGBA(0x8A96A4), 0.35) }  // and a fork
        fillPoly(ctx, [P(b.x - h * 0.2, b.y), P(b.x + h * 0.2, b.y), P(b.x + h * 0.27, b.y + h * 0.44), P(b.x - h * 0.27, b.y + h * 0.44)], RGBA(0x9AA8B4))
        fillRect(ctx, R(b.x - h * 0.27, b.y + h * 0.38, h * 0.54, h * 0.06), RGBA(0xC8D2DA))
    }

    private static func paintTins(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        for (dx, dy) in [(-1.7, 0), (1.7, 0), (0, 3.3)] as [(CGFloat, CGFloat)] {
            fillRect(ctx, R(b.x + dx - 1.5, b.y + dy, 3, 3.1), RGBA(0xBCC4CC))
            fillRect(ctx, R(b.x + dx - 1.5, b.y + dy + 0.6, 3, 1.7), r.pick(paints))
            fillRect(ctx, R(b.x + dx - 1.6, b.y + dy + 2.8, 3.2, 0.35), RGBA(0xE4E8EC))
        }
    }

    private static func birdhouse(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        fillPoly(ctx, [P(b.x - h * 0.3, b.y), P(b.x + h * 0.3, b.y), P(b.x + h * 0.3, b.y + h * 0.58), P(b.x, b.y + h * 0.92), P(b.x - h * 0.3, b.y + h * 0.58)], c)
        ctx.setLineJoin(.miter)
        strokeLine(ctx, [P(b.x - h * 0.44, b.y + h * 0.48), P(b.x, b.y + h * 0.96), P(b.x + h * 0.44, b.y + h * 0.48)], RGBA(0x6A4028), h * 0.1)
        fillCircle(ctx, P(b.x, b.y + h * 0.5), h * 0.1, RGBA(0x1C140E))
        strokeLine(ctx, [P(b.x, b.y + h * 0.3), P(b.x + h * 0.12, b.y + h * 0.28)], RGBA(0x6A4028), h * 0.05)
    }

    private static func lantern(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let ink = RGBA(0x2E3440)
        fillRect(ctx, R(b.x - h * 0.24, b.y, h * 0.48, h * 0.1), ink)
        fillRect(ctx, R(b.x - h * 0.18, b.y + h * 0.1, h * 0.36, h * 0.5), RGBA(0xFFF0C0, 0.85))
        fillRect(ctx, R(b.x - h * 0.05, b.y + h * 0.1, h * 0.1, h * 0.2), RGBA(0xFFFAF0))
        for dx: CGFloat in [-0.2, 0.15] { fillRect(ctx, R(b.x + dx * h, b.y + h * 0.1, h * 0.05, h * 0.5), ink) }
        fillPoly(ctx, [P(b.x - h * 0.25, b.y + h * 0.6), P(b.x + h * 0.25, b.y + h * 0.6), P(b.x, b.y + h * 0.84)], ink)
        ctx.setStrokeColor(ink.cg)
        ctx.setLineWidth(h * 0.05)
        ctx.strokeEllipse(in: R(b.x - h * 0.1, b.y + h * 0.78, h * 0.2, h * 0.2))
    }

    private static func mug(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA, leaf: Bool) {
        ctx.setStrokeColor(c.scaled(0.85).cg)
        ctx.setLineWidth(h * 0.14)
        ctx.strokeEllipse(in: R(b.x + h * 0.22, b.y + h * 0.24, h * 0.42, h * 0.5))
        fillRound(ctx, R(b.x - h * 0.42, b.y, h * 0.84, h), h * 0.1, c)
        fillEllipse(ctx, R(b.x - h * 0.42, b.y + h * 0.88, h * 0.84, h * 0.2), c.scaled(0.7))
        if leaf { fillPoly(ctx, mapleLeaf(P(b.x, b.y + h * 0.14), h * 0.6), c.key == 0xE8E0D0 ? RGBA(0xC83A34) : RGBA(0xFFF6E8)) }
    }

    private static func vase(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA, rng r: inout RNG) {
        for k in 0..<3 {                                                            // a few dried grasses
            let a = (CGFloat(k) - 1) * 0.34 + r.range(-0.06, 0.06)
            let tip = P(b.x + sin(a) * h * 0.6, b.y + h * 0.5 + cos(a) * h * 0.55)
            strokeLine(ctx, [P(b.x, b.y + h * 0.5), tip], RGBA(0xA89460), 0.35)
            fillEllipse(ctx, R(tip.x - h * 0.05, tip.y - h * 0.13, h * 0.1, h * 0.2), RGBA(0xE0C890))
        }
        fillEllipse(ctx, R(b.x - h * 0.24, b.y, h * 0.48, h * 0.42), c)
        fillRect(ctx, R(b.x - h * 0.09, b.y + h * 0.34, h * 0.18, h * 0.2), c)
        fillRect(ctx, R(b.x - h * 0.13, b.y + h * 0.5, h * 0.26, h * 0.05), c.scaled(1.15))
        fillEllipse(ctx, R(b.x - h * 0.15, b.y + h * 0.14, h * 0.1, h * 0.18), RGBA(0xFFFFFF, 0.35))
    }

    private static func cushion(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, _ c: RGBA, leaf: Bool) {
        fillRound(ctx, R(b.x - s * 0.5, b.y, s, s * 0.86), s * 0.2, c)
        if leaf {
            fillPoly(ctx, mapleLeaf(P(b.x, b.y + s * 0.14), s * 0.58), RGBA(0xFFF6E8))
        } else {
            for k in 0..<3 { fillRect(ctx, R(b.x - s * 0.32 + CGFloat(k) * s * 0.25, b.y + s * 0.04, s * 0.1, s * 0.78), RGBA(0xFFF6E8, 0.7)) }
        }
    }

    /// A framed print: the lake and a hill or two, or for visitors the view everybody takes home.
    private static func picture(_ ctx: CGContext, _ rc: CGRect, souvenir: Bool) {
        fillRect(ctx, rc, RGBA(0x5A3A20))
        let p = rc.insetBy(dx: 0.7, dy: 0.7)
        vGradient(ctx, p, [(0, RGBA(0x3A7FA0)), (0.34, RGBA(0x5A9CB8)), (0.35, RGBA(0xF4D8A8)), (1, RGBA(0x9CCAE0))])
        ctx.saveGState()
        ctx.clip(to: p)
        let hy = p.minY + p.height * 0.34
        if souvenir {
            strokeLine(ctx, [P(p.midX, hy), P(p.midX, p.maxY - 0.5)], RGBA(0x46566E), 0.5)
            fillEllipse(ctx, R(p.midX - 0.9, hy + p.height * 0.34, 1.8, 0.8), RGBA(0x46566E))
            for (dx, h) in [(-3.2, 1.3), (-2, 1.9), (1.3, 2.3), (2.4, 1.7), (3.3, 1.2)] as [(CGFloat, CGFloat)] { fillRect(ctx, R(p.midX + dx, hy, 0.9, h), RGBA(0x6A7A94)) }
        } else {
            fillEllipse(ctx, R(p.minX - 2, hy - 1.6, 7, 3.2), RGBA(0x4E7A5A))
            fillEllipse(ctx, R(p.midX, hy - 1.2, 8, 2.4), RGBA(0x6A8E5E))
        }
        ctx.restoreGState()
    }

    /// Something for the time of year, standing on the floor of a general store.
    private static func seasonal(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        switch Env.season {
        case .spring:                                                               // rubber boots
            for dx: CGFloat in [-1.3, 1.5] {
                let c = RGBA(0xE8B830)
                fillRect(ctx, R(b.x + dx - 1, b.y, 2, 5.4), c)
                fillRound(ctx, R(b.x + dx - 1, b.y, 3, 1.8), 0.8, c)
                fillRect(ctx, R(b.x + dx - 1, b.y, 3, 0.5), RGBA(0x5A4A2A))
            }
        case .summer:                                                               // a bucket and spade
            strokeLine(ctx, [P(b.x + 0.6, b.y + 2), P(b.x + 2.6, b.y + 7.4)], RGBA(0xE8B840), 0.7)
            fillEllipse(ctx, R(b.x + 1.9, b.y + 6.4, 1.8, 2.4), RGBA(0xE8B840))
            fillPoly(ctx, [P(b.x - 1.9, b.y), P(b.x + 1.9, b.y), P(b.x + 2.7, b.y + 4.4), P(b.x - 2.7, b.y + 4.4)], RGBA(0x2A94B8))
            fillRect(ctx, R(b.x - 2.8, b.y + 3.8, 5.6, 0.7), RGBA(0x8AD0E4))
        case .fall:                                                                 // a basket of apples
            for (dx, dy) in [(-1.7, 3), (0, 3.3), (1.7, 3), (-0.9, 4.5), (0.9, 4.5)] as [(CGFloat, CGFloat)] { fillCircle(ctx, P(b.x + dx, b.y + dy), 1.1, dx == 0 ? RGBA(0xC8A83A) : RGBA(0xB83A2C)) }
            fillPoly(ctx, [P(b.x - 2.5, b.y), P(b.x + 2.5, b.y), P(b.x + 3.2, b.y + 3.2), P(b.x - 3.2, b.y + 3.2)], RGBA(0x9A6A34))
            fillRect(ctx, R(b.x - 2.9, b.y + 1.3, 5.8, 0.5), RGBA(0xC89A58))
        case .winter:                                                               // a snow shovel
            strokeLine(ctx, [P(b.x, b.y + 3), P(b.x + 0.5, b.y + 10)], RGBA(0xB08850), 0.7)
            fillRound(ctx, R(b.x - 2.4, b.y, 4.8, 4), 0.7, RGBA(0x3A7AB0))
        }
    }

    /// A moss basket of trailing flowers on a chain. `p` is where the chain is fixed.
    static func hangingBasket(_ ctx: CGContext, _ p: CGPoint, drop: CGFloat, rng r: inout RNG) {
        let c = P(p.x, p.y - drop)
        for dx: CGFloat in [-2.2, 2.2] { strokeLine(ctx, [p, P(c.x + dx, c.y)], RGBA(0x3A342C, 0.8), 0.25) }
        ctx.saveGState()
        ctx.clip(to: R(c.x - 3, c.y - 3, 6, 3))
        fillCircle(ctx, c, 2.5, RGBA(0x6A4A2C))
        ctx.restoreGState()
        let bloom = r.pick([RGBA(0xE87AA0), RGBA(0xF0B840), RGBA(0x8A7AD0), RGBA(0xF2EEE4)])
        for _ in 0..<11 { fillCircle(ctx, P(c.x + r.range(-2.9, 2.9), c.y + r.range(-2.2, 1.1)), r.range(0.5, 0.9), r.chance(0.5) ? RGBA(0x2F7A46) : RGBA(0x4C9450)) }
        for _ in 0..<7 { fillCircle(ctx, P(c.x + r.range(-2.7, 2.7), c.y + r.range(-1.9, 1.2)), 0.5, bloom) }
    }

    /// Somebody made of wood in what people are wearing this season: a raincoat in spring, a sundress or shorts in
    /// summer, a good sweater in the fall.
    private static func mannequinInSeason(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        let u = h / 20, wood = RGBA(0x3A2A1A), skin = RGBA(0xF0E4D0)
        func body(_ hem: CGFloat, _ hw: CGFloat, _ c: RGBA) {
            fillPoly(ctx, [P(b.x - hw * u, b.y + hem * u), P(b.x + hw * u, b.y + hem * u), P(b.x + 2.1 * u, b.y + 10.4 * u), P(b.x + 2.9 * u, b.y + 14 * u),
                           P(b.x - 2.9 * u, b.y + 14 * u), P(b.x - 2.1 * u, b.y + 10.4 * u)], c)
        }
        func sleeves(_ c: RGBA, _ len: CGFloat) {
            for s: CGFloat in [-1, 1] {
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(b.x + s * 2.6 * u, b.y + 13 * u), P(b.x + s * (2.9 + len * 0.16) * u, b.y + (13 - len) * u)], c, 1.5 * u)
                ctx.setLineCap(.butt)
            }
        }
        func legs(_ c: RGBA, _ from: CGFloat) { for s: CGFloat in [-1, 1] { fillRect(ctx, R(b.x + (s * 1.2 - 0.9) * u, b.y + 1 * u, 1.8 * u, (from - 1) * u), c) } }
        fillEllipse(ctx, R(b.x - 2.4 * u, b.y, 4.8 * u, 0.9 * u), wood)
        let head = P(b.x, b.y + 16.3 * u)
        fillRect(ctx, R(b.x - 0.6 * u, b.y + 13.6 * u, 1.2 * u, 1.6 * u), skin)
        fillEllipse(ctx, R(head.x - 1.5 * u, head.y - 1.7 * u, 3 * u, 3.4 * u), skin)
        /// A brim and a crown.
        func hat(_ c: RGBA, _ band: RGBA, brim: CGFloat) {
            fillEllipse(ctx, R(head.x - brim * u, head.y + 0.5 * u, brim * 2 * u, 0.9 * u), c)
            fillRound(ctx, R(head.x - 1.6 * u, head.y + 0.9 * u, 3.2 * u, 1.9 * u), 0.8 * u, c)
            fillRect(ctx, R(head.x - 1.6 * u, head.y + 1 * u, 3.2 * u, 0.6 * u), band)
        }
        switch (Env.season, r.chance(0.5)) {
        case (.spring, true):                                                       // a raincoat
            let c = r.pick([RGBA(0xE8B830), RGBA(0x3A8CA0), RGBA(0xD8C49A)])
            strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 5 * u)], wood, 0.6)
            sleeves(c.scaled(0.86), 5)
            body(4, 3.9, c)
            fillRect(ctx, R(b.x - 0.25 * u, b.y + 4 * u, 0.5 * u, 10 * u), c.scaled(0.72))
            fillRect(ctx, R(b.x - 2.5 * u, b.y + 9 * u, 5 * u, 0.8 * u), c.scaled(0.72))
            hat(c, c.scaled(0.8), brim: 2.4)
        case (.spring, false), (.summer, true):                                     // a dress
            let c = r.pick([RGBA(0xF0A0B0), RGBA(0x6AB0C8), RGBA(0xF2C850), RGBA(0xF4EEE0), RGBA(0xE87A50)])
            strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 6 * u)], wood, 0.6)
            sleeves(Env.season == .summer ? skin : c.scaled(0.9), 4)
            body(4.6, 4.6, c)
            for i in 0..<9 { fillCircle(ctx, P(b.x + (hash01(i, 5) - 0.5) * 6 * u, b.y + (5.4 + 7 * hash01(i, 6)) * u), 0.4 * u, c.mix(.white, 0.6)) }
            fillRect(ctx, R(b.x - 2.2 * u, b.y + 10 * u, 4.4 * u, 0.8 * u), c.scaled(0.74))
            hat(RGBA(0xE6CC90), c.scaled(0.8), brim: 3)
        case (.summer, _):                                                          // shorts and a striped shirt
            let c = r.pick([RGBA(0x2A7AB0), RGBA(0xE07848), RGBA(0x2A9488)])
            legs(skin, 7)
            fillRect(ctx, R(b.x - 2.3 * u, b.y + 4.6 * u, 4.6 * u, 3.8 * u), RGBA(0xC8B088))
            fillRect(ctx, R(b.x - 0.2 * u, b.y + 4.6 * u, 0.4 * u, 2.4 * u), RGBA(0x8A7450))
            sleeves(skin, 4.4)
            sleeves(c, 1.6)
            body(8, 2.3, RGBA(0xF4F0E6))
            for k in 0..<3 { fillRect(ctx, R(b.x - 2.5 * u, b.y + (8.6 + CGFloat(k) * 1.8) * u, 5 * u, 0.8 * u), c) }
            fillRect(ctx, R(head.x - 1.5 * u, head.y - 0.1 * u, 3 * u, 0.8 * u), RGBA(0x1C1C24))             // dark glasses
            hat(c.scaled(0.9), c.scaled(0.7), brim: 1.9)
        default:                                                                    // a sweater, or a checked jacket, and a cap
            let c = r.pick([RGBA(0xC8742E), RGBA(0x8A5A3A), RGBA(0x3A6A78), RGBA(0xC89A3A), RGBA(0x7A3A44)])
            legs(RGBA(0x36465E), 8)
            sleeves(c.scaled(0.86), 5)
            body(6.8, 2.8, c)
            if r.chance(0.5) {
                for k in 0..<4 { fillRect(ctx, R(b.x - 2.6 * u, b.y + (7.4 + CGFloat(k) * 1.7) * u, 5.2 * u, 0.5 * u), RGBA(0x2A1C18, 0.45)) }
                for k in -1...1 { fillRect(ctx, R(b.x + (CGFloat(k) * 1.5 - 0.25) * u, b.y + 7 * u, 0.5 * u, 7 * u), RGBA(0x2A1C18, 0.45)) }
            } else {
                fillRect(ctx, R(b.x - 2.5 * u, b.y + 11 * u, 5 * u, 0.7 * u), RGBA(0xF4E8D0))
                for k in -2...2 { fillCircle(ctx, P(b.x + CGFloat(k) * 1.05 * u, b.y + 9.9 * u), 0.34 * u, RGBA(0xF4E8D0)) }
            }
            hat(c.scaled(0.7), c.scaled(0.5), brim: 2)
        }
    }
}
