import AppKit
import QuartzCore
import CoreText

/// What the shops of Queen, King and Yonge do about Halloween: their doorsteps, their sills, and above all their windows.
enum HalloweenShops {

    typealias Art = HalloweenArt

    /// Adds a pumpkin to a building that is being drawn, with its candle as a layer of its own.
    private static func jack(_ ctx: CGContext, _ p: CGPoint, w: CGFloat, face: Int, skin: UInt32 = 0xF57E1A, lean: CGFloat = 1, fx: FX, rng r: inout RNG) {
        Art.jack(ctx, p, w: w, face: face, skin: skin, lean: lean)
        if let f = Art.flame(face, p, w: w, scale: max(2, ShopArt.scaleHint), rng: &r) { fx.overlay(f) }
    }

    // MARK: - Doorsteps and sills

    /// Beside a shop door: one big jack-o'-lantern, or two or three in a pile.
    static func doorstep(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, fx: FX, rng r: inout RNG) {
        let face = r.int(0, Art.faces - 1), lean: CGFloat = r.chance(0.5) ? 1 : -1
        switch r.int(0, 3) {
        case 0:
            jack(ctx, P(b.x, b.y + h * 0.4), w: h * 0.5, face: (face + 3) % Art.faces, skin: r.pick(Art.skins), lean: -lean, fx: fx, rng: &r)
            jack(ctx, b, w: h * 0.68, face: face, skin: r.pick(Art.skins), lean: lean, fx: fx, rng: &r)
        case 1:
            Art.hat(ctx, P(b.x, b.y + h * 0.5), w: h * 0.62, Art.paint(0x3A2A52), band: Art.paint(r.chance(0.5) ? 0x8A3AD0 : 0x5FBA3A))
            jack(ctx, b, w: h * 0.68, face: face, fx: fx, rng: &r)
        default: jack(ctx, b, w: h * r.range(0.66, 0.76), face: face, skin: r.chance(0.16) ? 0xF2E4CC : r.pick(Art.skins), lean: lean, fx: fx, rng: &r)
        }
    }

    static func sill(_ ctx: CGContext, _ p: CGPoint, width w: CGFloat, rng r: inout RNG) {
        func small(_ x: CGFloat, _ k: CGFloat) {
            let f = P(p.x + x, p.y - 0.4), i = r.pick([0, 1, 2, 4, 7])
            drawGlow(ctx, at: P(f.x, f.y + k * 0.4), radius: k * 1.5, color: Art.candle, alpha: 0.9)
            Art.jack(ctx, f, w: k, face: i)
        }
        switch r.int(0, 3) {
        case 0:
            small(-w * 0.28, 4.6)
            small(w * 0.26, 4)
        case 1:
            small(w * 0.2, 5.4)
            Art.cat(ctx, P(p.x - w * 0.24, p.y), 7.4, Art.black, eyes: RGBA(0xD8FF5A))
        case 2:
            for x: CGFloat in [-0.3, 0, 0.3] {                          // black candles
                let h: CGFloat = x == 0 ? 4.4 : 3.2
                fillRect(ctx, R(p.x + x * w - 0.5, p.y, 1, h), Art.black)
                drawGlow(ctx, at: P(p.x + x * w, p.y + h + 0.9), radius: 4.4, color: RGBA(0xFFC060), alpha: 0.95)
                fillCircle(ctx, P(p.x + x * w, p.y + h + 0.8), 0.6, RGBA(0xFFF8D8))
            }
        default: small(0, 6)
        }
    }

    // MARK: - Who is upstairs

    /// Somebody at a lit window. The light behind them is not always a wholesome colour.
    static func upstairs(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let w = rc.width, h = rc.height, x = rc.midX + r.range(-0.1, 0.1) * w, y = rc.minY
        let who = r.int(0, 8)
        if let wash = [RGBA(0x8A3AFF, 0.55), RGBA(0x4CE04A, 0.5), RGBA(0xFF6A10, 0.5), nil, nil][r.int(0, 4)] { fillRect(ctx, rc, wash) }
        let c = RGBA(0x160C1E, 0.94)
        ctx.saveGState()
        ctx.clip(to: rc)
        defer { ctx.restoreGState() }
        func eyes(_ p: CGPoint, _ gap: CGFloat, _ s: CGFloat, _ col: RGBA) { for k: CGFloat in [-1, 1] { fillCircle(ctx, P(p.x + k * gap, p.y), s, col) } }
        switch who {
        case 0:                                                         // only eyes
            fillRect(ctx, rc, RGBA(0x0E0818, 0.9))
            for (dx, dy, k) in [(CGFloat(-0.22), CGFloat(0.62), CGFloat(1)), (0.2, 0.36, 0.8), (-0.1, 0.16, 0.6)] { eyes(P(rc.midX + dx * w, y + dy * h), 1.5 * k, 0.9 * k, r.pick([RGBA(0xFFE14A), RGBA(0xB8FF5A), RGBA(0xFF8A3A)])) }
        case 1:                                                         // a witch
            fillPoly(ctx, [P(x - w * 0.34, y), P(x + w * 0.34, y), P(x + w * 0.1, y + h * 0.5), P(x - w * 0.1, y + h * 0.5)], c)
            fillCircle(ctx, P(x, y + h * 0.52), w * 0.15, c)
            fillPoly(ctx, [P(x + w * 0.1, y + h * 0.54), P(x + w * 0.28, y + h * 0.46), P(x + w * 0.1, y + h * 0.47)], c)
            Art.hat(ctx, P(x, y + h * 0.6), w: w * 0.72, c, band: c)
        case 2:                                                         // a ghost, hoping to be noticed
            let t = P(x, y + h * 0.86)
            Art.fill(ctx, Art.ghost(t, w: w * 0.62, h: h * 0.8), RGBA(0xFFFFFF, 0.95))
            Art.ghostFace(ctx, t, w: w * 0.62, h: h * 0.8, RGBA(0x160C1E))
        case 3: Art.archedCat(ctx, P(x - w * 0.02, y), h * 0.52, c, flip: r.chance(0.5) ? 1 : -1, eye: RGBA(0xD8FF5A))
        case 4:                                                         // a count, arms up
            fillPoly(ctx, [P(x - w * 0.5, y + h * 0.66), P(x - w * 0.3, y), P(x + w * 0.3, y), P(x + w * 0.5, y + h * 0.66), P(x + w * 0.14, y + h * 0.44), P(x - w * 0.14, y + h * 0.44)], c)
            fillCircle(ctx, P(x, y + h * 0.6), w * 0.15, c)
            for s: CGFloat in [-1, 1] { fillPoly(ctx, [P(x + s * w * 0.05, y + h * 0.5), P(x + s * w * 0.24, y + h * 0.7), P(x + s * w * 0.2, y + h * 0.42)], c) }
            eyes(P(x, y + h * 0.61), w * 0.055, 0.45, RGBA(0xFF4A3A))
        case 5:                                                         // bones
            Art.ribs(ctx, hip: P(x, y + h * 0.06), neck: P(x, y + h * 0.46), half: w * 0.2, outline: 0, RGBA(0xFFFCF0))
            Art.skull(ctx, P(x, y + h * 0.66), w * 0.17, outline: 0.3, RGBA(0xFFFCF0))
            Art.limb(ctx, [P(x + w * 0.16, y + h * 0.4), P(x + w * 0.34, y + h * 0.5), P(x + w * 0.3, y + h * 0.74)], 0.8, RGBA(0xFFFCF0), outline: 0.25)
        case 6:                                                         // a spider on its thread
            strokeLine(ctx, [P(x, rc.maxY), P(x, y + h * 0.56)], c, 0.35)
            Art.spider(ctx, P(x, y + h * 0.46), w * 0.13, c)
        case 7: for (dx, dy, k) in [(CGFloat(-0.2), CGFloat(0.7), CGFloat(0.24)), (0.2, 0.52, 0.28), (-0.14, 0.28, 0.2)] { Art.fill(ctx, Art.bat(P(rc.midX + dx * w, y + dy * h), w * k), c) }
        default:                                                        // and a jack-o'-lantern on the table
            Art.jack(ctx, P(x, y), w: w * 0.66, face: r.pick([0, 2, 4, 7]))
        }
    }

    // MARK: - Centrepieces for windows

    static func windowPiece(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, fx: FX, rng r: inout RNG) {
        switch r.int(0, 4) {
        case 0, 1:                                                      // a little black tree, hung with lights
            var tips: [CGPoint] = []
            ctx.setLineCap(.round)
            func grow(_ p: CGPoint, _ a: CGFloat, _ len: CGFloat, _ w: CGFloat, _ d: Int) {
                let m = P(p.x + cos(a) * len * 0.5, p.y + sin(a) * len * 0.5), a2 = a + r.range(-0.4, 0.4)
                let q = P(m.x + cos(a2) * len * 0.5, m.y + sin(a2) * len * 0.5)
                strokeLine(ctx, [p, m, q], Art.black, max(0.35, w))
                if d <= 2 { tips.append(q) }
                guard d > 0 else { return }
                for s: CGFloat in [-1, 1] { grow(q, a + s * r.range(0.35, 0.75), len * 0.72, w * 0.64, d - 1) }
            }
            grow(b, .pi / 2, h * 0.32, h * 0.06, 4)
            ctx.setLineCap(.butt)
            for (i, t) in tips.enumerated() where i % 3 != 0 { fx.bulb(t, r.pick(FX.festive), rad: max(0.5, h * 0.026)) }
            fillEllipse(ctx, R(b.x - h * 0.16, b.y - 0.3, h * 0.32, h * 0.07), Art.black)
        case 2:                                                         // a pile of pumpkins
            let w = h * 0.52
            Art.jack(ctx, P(b.x, b.y + w * 1.16), w: w * 0.62, face: r.int(0, 7))
            Art.jack(ctx, P(b.x, b.y + w * 0.64), w: w * 0.8, face: r.int(0, 7), lean: -1)
            jack(ctx, b, w: w, face: r.pick([0, 2, 4, 7]), fx: fx, rng: &r)
        case 3:                                                         // a ghost in a sheet, holding a string of lights
            let t = P(b.x, b.y + h * 0.94)
            Art.stroke(ctx, Art.ghost(t, w: h * 0.56, h: h * 0.94), RGBA(0x5A5478, 0.8), 0.5)
            Art.shade(ctx, Art.ghost(t, w: h * 0.56, h: h * 0.94), RGBA(0xD4D0EC), .white)
            Art.ghostFace(ctx, t, w: h * 0.56, h: h * 0.94, Art.black, happy: r.chance(0.5))
            fx.string(ctx, [P(b.x - h * 0.3, b.y + h * 0.34), P(b.x + h * 0.3, b.y + h * 0.34)], sag: h * 0.1, spacing: max(1.6, h * 0.09), span: h, colors: FX.pair, rad: max(0.45, h * 0.025))
        default:                                                        // a cat on a pumpkin
            let w = h * 0.6
            Art.cat(ctx, P(b.x, b.y + w * 0.72), h * 0.52, Art.black, eyes: RGBA(0xC8FF5A), flip: r.chance(0.5) ? 1 : -1)
            jack(ctx, b, w: w, face: r.pick([0, 2, 4, 7]), fx: fx, rng: &r)
        }
    }

    // MARK: - Windows

    /// Dresses a whole window. Cafés, pubs and bookshops keep their own, with a few paper bats on the glass.
    static func display(_ ctx: CGContext, _ rc: CGRect, _ kind: ShopArt.Display, fx: FX, rng r: inout RNG) -> Bool {
        let x0 = rc.minX, y0 = rc.minY, w = rc.width, h = rc.height, floor = rc.minY + 0.6
        if kind == .cafe || kind == .pub || kind == .books {
            if kind != .books { for _ in 0..<max(2, Int(w / 14)) { Art.motif(ctx, P(x0 + r.range(4, w - 4), y0 + h * r.range(0.62, 0.86)), r.range(1.6, 2.6), Art.black) } }
            Art.web(ctx, P(x0, rc.maxY), 9, from: 0.75, to: 1, RGBA(0xFFFFFF, 0.85), 0.28)
            return false
        }
        fillRect(ctx, R(x0, y0 + h * 0.6, w, h * 0.4), r.pick([RGBA(0x6A2AB0, 0.34), RGBA(0xB05A20, 0.2), RGBA(0x6A2AB0, 0.34), RGBA(0x2E8A3A, 0.26)]))

        switch kind {
        case .fashion:                                                  // costumes
            let n = max(2, Int(w / 14)), first = r.int(0, 6)
            for i in 0..<n { costume(ctx, P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n), floor), h * 0.86, (first + i * 3) % 7) }
        case .bakery: sweets(ctx, rc, rng: &r)
        case .toys: toys(ctx, rc, fx: fx, rng: &r)
        case .hockey: bonesHockey(ctx, rc, rng: &r)
        case .gifts: potions(ctx, rc, fx: fx, rng: &r)
        case .flowers: pumpkinPatch(ctx, rc, fx: fx, rng: &r)
        default: if r.chance(0.5) { brooms(ctx, rc, rng: &r) } else { midnight(ctx, rc, fx: fx, rng: &r) }
        }

        if kind != .gifts {                                             // spiders let down on threads
            for _ in 0..<max(1, Int(w / 26)) {
                let x = x0 + r.range(5, w - 5), d = r.range(3, h * 0.28)
                strokeLine(ctx, [P(x, rc.maxY), P(x, rc.maxY - d)], RGBA(0x2A1A30, 0.9), 0.25)
                Art.spider(ctx, P(x, rc.maxY - d - 1), 0.95, Art.black, eyes: false)
            }
        }
        for (c, a, b) in [(P(x0, rc.maxY), CGFloat(0.75), CGFloat(1)), (P(rc.maxX, rc.maxY), 0.5, 0.75)] where r.chance(0.75) { Art.web(ctx, c, r.range(6, 10), from: a, to: b, RGBA(0xFFFFFF, 0.9), 0.28) }
        fx.string(ctx, [P(x0, rc.maxY - 0.6), P(rc.maxX, rc.maxY - 0.6)], sag: 2.6, spacing: 3.6, span: 20, colors: FX.festive, rad: 0.7, wire: FX.garland, wireWidth: 1.0)
        return true
    }

    /// Fancy dress on a stand.
    static func costume(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ kind: Int) {
        let u = h / 20
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + x * u, b.y + y * u) }
        func robe(_ c: RGBA, _ hem: CGFloat = 4.6, _ top: CGFloat = 14, ragged: Bool = false) {
            var pts = [q(-hem, 2.4), q(-2.6, top), q(2.6, top), q(hem, 2.4)]
            if ragged { for k in 1..<7 { pts.append(q(hem - hem * 2 * CGFloat(k) / 7, k % 2 == 1 ? 3.6 : 2)) } }
            fillPoly(ctx, pts, c)
            fillPoly(ctx, [q(0.6, top), q(2.6, top), q(hem, 2.4), q(1.6, 2.4)], c.scaled(0.72))
        }
        func face(_ c: RGBA = RGBA(0xF0E4D0)) { fillEllipse(ctx, R(b.x - 1.6 * u, b.y + 13.8 * u, 3.2 * u, 3.6 * u), c) }
        strokeLine(ctx, [b, q(0, 5)], RGBA(0x3A2A1A), 0.6)
        fillEllipse(ctx, R(b.x - 2.4 * u, b.y, 4.8 * u, 0.9 * u), RGBA(0x3A2A1A))
        switch kind {
        case 0:                                                         // a witch
            robe(RGBA(0x4A2A7A), ragged: true)
            fillRect(ctx, R(b.x - 3.2 * u, b.y + 8.4 * u, 6.4 * u, 1.1 * u), RGBA(0x62C23A))
            face()
            fillPoly(ctx, [q(-2, 12.6), q(-1.9, 17), q(-1, 16), q(-1.1, 12)], RGBA(0xF08A2A))
            fillPoly(ctx, [q(2, 12.6), q(1.9, 17), q(1, 16), q(1.1, 12)], RGBA(0xF08A2A))
            Art.hat(ctx, q(0, 16.6), w: 7.6 * u, RGBA(0x3A2260), band: RGBA(0x62C23A))
        case 1:                                                         // a count
            fillPoly(ctx, [q(-5.6, 2.2), q(-3.6, 14), q(3.6, 14), q(5.6, 2.2)], RGBA(0x17121E))
            fillPoly(ctx, [q(-3.6, 2.2), q(-2.4, 14), q(2.4, 14), q(3.6, 2.2)], RGBA(0xB01E2E))
            fillPoly(ctx, [q(-2.2, 3), q(-1.8, 13.6), q(1.8, 13.6), q(2.2, 3)], RGBA(0x1E1828))
            fillPoly(ctx, [q(-1.2, 13.8), q(1.2, 13.8), q(0, 9)], RGBA(0xF4F4F4))
            for s: CGFloat in [-1, 1] { fillPoly(ctx, [q(s * 1, 13), q(s * 3.8, 17.6), q(s * 3.4, 12.8)], RGBA(0xB01E2E)) }
            face(RGBA(0xE4ECE0))
            fillPoly(ctx, [q(-1.7, 15.6), q(-1.6, 17.8), q(1.6, 17.8), q(1.7, 15.6), q(0.8, 16.8), q(0, 16), q(-0.8, 16.8)], RGBA(0x17121E))
        case 2:                                                         // bones on black pyjamas
            fillPoly(ctx, [q(-2.8, 2.6), q(-2.8, 13.8), q(2.8, 13.8), q(2.8, 2.6), q(0.4, 2.6), q(0, 7), q(-0.4, 2.6)], RGBA(0x1A1624))
            for s: CGFloat in [-1, 1] { strokeLine(ctx, [q(s * 2.4, 13), q(s * 4.2, 7.4)], RGBA(0x1A1624), 1.5 * u); strokeLine(ctx, [q(s * 2.6, 12.4), q(s * 4, 8)], Art.bone, 0.5 * u); strokeLine(ctx, [q(s * 1.5, 7), q(s * 1.5, 3.2)], Art.bone, 0.6 * u) }
            strokeLine(ctx, [q(0, 7.4), q(0, 13)], Art.bone, 0.6 * u)
            for k in 0..<3 { strokeLine(ctx, [q(-1.9, 12.4 - CGFloat(k) * 1.4), q(1.9, 12.4 - CGFloat(k) * 1.4)], Art.bone, 0.55 * u) }
            Art.skull(ctx, q(0, 16.4), 2.1 * u, outline: 0)
        case 3:                                                         // the classic
            let t = q(0, 18.4)
            Art.fill(ctx, Art.ghost(t, w: 8.6 * u, h: 16.4 * u, waves: 4), RGBA(0xFFFFFF))
            Art.ghostFace(ctx, t, w: 8.6 * u, h: 16.4 * u, Art.black)
        case 4:                                                         // a pumpkin
            for s: CGFloat in [-1, 1] { strokeLine(ctx, [q(s * 1.4, 1), q(s * 1.4, 5)], RGBA(0x3E7A34), 1.3 * u) }
            Art.pumpkin(ctx, q(0, 3.4), w: 11.4 * u, RGBA(0xF57E1A), stem: false)
            Art.carve(ctx, q(0, 3.4), w: 11.4 * u, face: 0, lit: 0)
            face()
            fillPoly(ctx, [q(-2.1, 16), q(0, 18.4), q(2.1, 16), q(0.9, 17), q(-0.9, 17)], RGBA(0x3E7A34))
            fillRect(ctx, R(b.x - 0.4 * u, b.y + 17.4 * u, 0.9 * u, 2 * u), RGBA(0x5A7A34))
        case 5:                                                         // a dinosaur
            let g = RGBA(0x56B046)
            fillPoly(ctx, [q(-3, 5), q(-7.4, 2.4), q(-3, 9)], g.scaled(0.85))
            robe(g, 3.8, 14)
            fillEllipse(ctx, R(b.x - 2 * u, b.y + 3.4 * u, 4 * u, 9.6 * u), RGBA(0xF2E08A))
            fillRound(ctx, R(b.x - 2.6 * u, b.y + 13.4 * u, 5.4 * u, 5.4 * u), 2 * u, g)
            fillRound(ctx, R(b.x - 1.4 * u, b.y + 14 * u, 3.4 * u, 3 * u), 1 * u, RGBA(0xF0E4D0))
            for k in 0..<4 { fillPoly(ctx, [q(-2.4, 18.4 - CGFloat(k) * 2), q(-4, 17.8 - CGFloat(k) * 2), q(-2.6, 16.8 - CGFloat(k) * 2)], RGBA(0xF08A2A)) }
            for s: CGFloat in [-0.6, 1.4] { fillCircle(ctx, q(s, 18.2), 0.7 * u, .white); fillCircle(ctx, q(s + 0.1, 18.2), 0.35 * u, Art.black) }
        default:                                                        // a pirate
            robe(RGBA(0xB01E2E), 3.8)
            for k in 0..<3 { fillRect(ctx, R(b.x - 1.4 * u, b.y + (5.6 + CGFloat(k) * 2.4) * u, 2.8 * u, 1.1 * u), RGBA(0xF4F4F4)) }
            fillRect(ctx, R(b.x - 3.4 * u, b.y + 7.4 * u, 6.8 * u, 1.2 * u), RGBA(0x2A1C14))
            face()
            fillPoly(ctx, [q(-4, 16.6), q(-2.4, 19), q(0, 19.8), q(2.4, 19), q(4, 16.6), q(0, 17.4)], RGBA(0x17121E))
            fillCircle(ctx, q(0, 18.3), 0.7 * u, Art.bone)
            fillCircle(ctx, q(0.7, 15.8), 0.55 * u, RGBA(0x17121E))
            strokeLine(ctx, [q(-1.6, 16.8), q(1.7, 15.4)], RGBA(0x17121E), 0.3 * u)
        }
    }

    private static func sweets(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let shelves: [CGFloat] = [rc.minY + 0.6, rc.minY + rc.height * 0.36, rc.minY + rc.height * 0.67]
        for (i, y) in shelves.enumerated() {
            if i > 0 { fillRect(ctx, R(rc.minX, y - 0.8, rc.width, 0.8), RGBA(0x5A2A4A, 0.9)) }
            var x = rc.minX + r.range(3, 5)
            while x < rc.maxX - 3 {
                switch r.int(0, 7) {
                case 0:                                                 // a pumpkin pie
                    fillPoly(ctx, [P(x - 3.6, y + 1.8), P(x + 3.6, y + 1.8), P(x + 2.6, y), P(x - 2.6, y)], RGBA(0xC8883A))
                    fillEllipse(ctx, R(x - 3.5, y + 1.1, 7, 1.7), RGBA(0xE0782A))
                    fillCircle(ctx, P(x, y + 2.2), 0.8, RGBA(0xFFFAF0))
                case 1, 2: Art.toffeeApple(ctx, P(x, y), 6, r.pick([RGBA(0xC81E2C), RGBA(0xC81E2C), RGBA(0x5FBA3A), RGBA(0x2A1A30)]))
                case 3:                                                 // a meringue who is a ghost
                    Art.fill(ctx, Art.ghost(P(x, y + 5.4), w: 4, h: 5.4), .white)
                    Art.ghostFace(ctx, P(x, y + 5.4), w: 4, h: 5.4, Art.black)
                case 4:                                                 // a cake with a bat on it
                    fillPoly(ctx, [P(x - 1.7, y + 2.2), P(x + 1.7, y + 2.2), P(x + 1.2, y), P(x - 1.2, y)], RGBA(0x2A1A30))
                    fillEllipse(ctx, R(x - 2, y + 1.7, 4, 2.4), r.pick([RGBA(0xA65CFF), RGBA(0xFF8A1E), RGBA(0x8AE05A)]))
                    Art.fill(ctx, Art.bat(P(x, y + 4.6), 1.8), Art.black)
                case 5: for k in 0..<3 { Art.candyCorn(ctx, P(x - 1.7 + CGFloat(k) * 1.7, y), 2.6, rot: (CGFloat(k) - 1) * -0.14) }
                case 6:                                                 // a jar of something round
                    fillRound(ctx, R(x - 2.1, y, 4.2, 5), 0.9, RGBA(0xFFFFFF, 0.5))
                    for k in 0..<9 { fillCircle(ctx, P(x - 1.2 + CGFloat(k % 3) * 1.2, y + 0.8 + CGFloat(k / 3) * 1.2), 0.62, Art.sugar[(k + i) % Art.sugar.count]) }
                    fillRect(ctx, R(x - 1.7, y + 5, 3.4, 0.9), RGBA(0x6A2AB0))
                default: for k in 0..<3 { Art.lollipop(ctx, P(x + CGFloat(k - 1) * 0.7, y), 5.4, r.pick(Art.sugar), lean: CGFloat(k - 1) * 2.1) }
                }
                x += r.range(7, 9.4)
            }
        }
    }

    private static func toys(_ ctx: CGContext, _ rc: CGRect, fx: FX, rng r: inout RNG) {
        let y = rc.minY + 0.6, h = rc.height
        for i in 0..<max(2, Int(rc.width / 13)) {                       // masks along the back wall
            let x = rc.minX + 6 + CGFloat(i) * 13, c = P(x, rc.minY + h * 0.66)
            guard x < rc.maxX - 3 else { break }
            switch r.int(0, 3) {
            case 0: Art.skull(ctx, c, 2.7, outline: 0)
            case 1: Art.jack(ctx, P(c.x, c.y - 2.6), w: 6.6, face: r.pick([0, 4]))
            case 2:
                fillRound(ctx, R(c.x - 2.4, c.y - 3, 4.8, 6), 1.3, RGBA(0x6ABF4A))                             // green, with a bolt
                fillRect(ctx, R(c.x - 2.6, c.y + 1.6, 5.2, 1.8), Art.black)
                fillRect(ctx, R(c.x - 3.3, c.y - 1.4, 6.6, 0.8), RGBA(0x9AA2B0))
                for s: CGFloat in [-1, 1] { fillCircle(ctx, P(c.x + s * 1, c.y + 0.3), 0.55, Art.black) }
                strokeLine(ctx, [P(c.x - 1, c.y - 1.9), P(c.x + 1, c.y - 1.9)], Art.black, 0.45)
            default:
                fillCircle(ctx, c, 2.8, RGBA(0xA65CFF))
                fillCircle(ctx, c, 1.5, .white)                         // one eye
                fillCircle(ctx, c, 0.7, Art.black)
                for s: CGFloat in [-1, 1] { fillPoly(ctx, [P(c.x + s * 1, c.y + 2.2), P(c.x + s * 2, c.y + 4.4), P(c.x + s * 2.3, c.y + 1.4)], RGBA(0xFFD23A)) }
            }
        }
        var x = rc.minX + 5
        var i = r.int(0, 4)
        while x < rc.maxX - 4 {
            switch i % 5 {
            case 0:
                ShopArt.teddy(ctx, P(x, y), h * 0.18)
                Art.hat(ctx, P(x, y + h * 0.18 * 1.95), w: 5, RGBA(0x3A2260), band: RGBA(0xF57E1A))
            case 1:
                ShopArt.toyTrain(ctx, P(x - 2, y), rng: &r)
                for k in 0..<2 { Art.pumpkin(ctx, P(x + 6.2 + CGFloat(k) * 5.1, y + 3.4), w: 3.4, RGBA(0xF57E1A)) }
                x += 9
            case 2: windowPiece(ctx, P(x, y), height: h * 0.56, fx: fx, rng: &r)
            case 3:                                                     // a skeleton that dances if you pull the string
                let b = P(x, y + 1)
                Art.ribs(ctx, hip: P(b.x, b.y + 3.6), neck: P(b.x, b.y + 7), half: 1.5, outline: 0.2)
                for s: CGFloat in [-1, 1] { Art.limb(ctx, [P(b.x + s * 1.2, b.y + 6.8), P(b.x + s * 3, b.y + 6.4), P(b.x + s * 3.4, b.y + 8.8)], 0.6, outline: 0.2); Art.limb(ctx, [P(b.x + s * 0.7, b.y + 3.2), P(b.x + s * 2, b.y + 1.8), P(b.x + s * 1.3, b.y - 0.4)], 0.6, outline: 0.2) }
                Art.skull(ctx, P(b.x, b.y + 9), 1.7, outline: 0.2)
            default:
                Art.fill(ctx, Art.ghost(P(x, y + 8), w: 5.6, h: 8), .white)
                Art.ghostFace(ctx, P(x, y + 8), w: 5.6, h: 8, Art.black, happy: true)
            }
            x += r.range(8.5, 11)
            i += 1
        }
    }

    /// The same jerseys as ever, on a team that has been waiting for a cup since 1967.
    private static func bonesHockey(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let y = rc.minY + 0.4, n = max(1, Int(rc.width / 17)), kits = [(RGBA(0x1B4FB0), RGBA(0xF4F4F4)), (RGBA(0xF57E1A), RGBA(0x2A1A30)), (RGBA(0xF4F4F4), RGBA(0x1B4FB0))], first = r.int(0, 2)
        for i in 0..<n {
            let x = rc.minX + rc.width * (CGFloat(i) + 0.5) / CGFloat(n), (c, s) = kits[(i + first) % 3], f: CGFloat = i % 2 == 0 ? 1 : -1
            for k: CGFloat in [-1, 1] {
                Art.limb(ctx, [P(x + k * 1.2, y + 7.4), P(x + k * 2.2, y + 4), P(x + k * 1.9, y + 1.4)], 0.9, outline: 0.3)
                strokeLine(ctx, [P(x + k * 1.9 - 1.2, y + 0.3), P(x + k * 1.9 + 1.8, y + 0.3)], RGBA(0xC8D0E0), 0.5)
            }
            strokeLine(ctx, [P(x - f * 1, y + 14), P(x + f * 5.6, y + 0.8), P(x + f * 8, y + 0.5)], RGBA(0xD8B078), 0.8)
            ShopArt.jersey(ctx, P(x, y + 11), 8.6, c, s)
            Art.skull(ctx, P(x, y + 18.2), 2.4, turn: f * 0.4, outline: 0.35)
            fillCircle(ctx, P(x + f * 4, y + 6), 0.8, Art.bone)
        }
        Art.jack(ctx, P(rc.minX + 4, y), w: 5, face: 0)
    }

    private static func potions(_ ctx: CGContext, _ rc: CGRect, fx: FX, rng r: inout RNG) {
        fillRect(ctx, rc, RGBA(0x3A1A5A, 0.5))
        let shelves: [CGFloat] = [rc.minY + 0.6, rc.minY + rc.height * 0.38, rc.minY + rc.height * 0.68]
        for (i, y) in shelves.enumerated() {
            if i > 0 { fillRect(ctx, R(rc.minX, y - 0.8, rc.width, 0.8), RGBA(0x3A2014)) }
            var x = rc.minX + r.range(2.4, 4)
            while x < rc.maxX - 2.5 {
                if i == 0 && r.chance(0.16) {
                    Art.skull(ctx, P(x, y + 3.2), 2.3, outline: 0.3)
                    x += 6
                    continue
                }
                let c = r.pick(Art.sugar), k = r.range(0.8, 1.15)
                drawGlow(ctx, at: P(x, y + 2 * k), radius: 5, color: c, alpha: 0.65)
                let glass = c.mix(.white, 0.2)
                switch r.int(0, 2) {
                case 0: fillCircle(ctx, P(x, y + 2 * k), 2 * k, glass); fillRect(ctx, R(x - 0.55 * k, y + 3.6 * k, 1.1 * k, 2.2 * k), glass)
                case 1: fillPoly(ctx, [P(x - 2.3 * k, y), P(x + 2.3 * k, y), P(x + 0.6 * k, y + 4.2 * k), P(x - 0.6 * k, y + 4.2 * k)], glass); fillRect(ctx, R(x - 0.5 * k, y + 4 * k, 1 * k, 1.8 * k), glass)
                default: fillRound(ctx, R(x - 1.3 * k, y, 2.6 * k, 4.6 * k), 0.6, glass); fillRect(ctx, R(x - 0.5 * k, y + 4.4 * k, 1 * k, 1.4 * k), glass)
                }
                fillRect(ctx, R(x - 0.75 * k, y + 5.7 * k, 1.5 * k, 0.9 * k), RGBA(0x8A5E34))
                fillCircle(ctx, P(x - 0.6 * k, y + 2.4 * k), 0.4 * k, RGBA(0xFFFFFF, 0.8))
                if r.chance(0.4) { fillRect(ctx, R(x - 0.9 * k, y + 0.9 * k, 1.8 * k, 1.4 * k), RGBA(0xF4EEDC)); fillRect(ctx, R(x - 0.5 * k, y + 1.5 * k, 1 * k, 0.3), Art.black) }
                x += r.range(4.8, 6.4)
            }
        }
    }

    private static func pumpkinPatch(_ ctx: CGContext, _ rc: CGRect, fx: FX, rng r: inout RNG) {
        let y = rc.minY + 0.6, h = rc.height
        fillRect(ctx, R(rc.minX, rc.minY + h * 0.52, rc.width, 0.8), RGBA(0x5A3A1E, 0.9))
        var x = rc.minX + 4
        while x < rc.maxX - 3 {
            if r.chance(0.5) { Art.pumpkin(ctx, P(x, rc.minY + h * 0.52 + 0.8), w: r.range(4.4, 6.4), RGBA(r.chance(0.2) ? 0xF2E4CC : r.pick(Art.skins))) } else { Env.dressing.bloom(ctx, P(x, rc.minY + h * 0.52 + 0.8), 3, rng: &r) }
            x += r.range(6.4, 8.4)
        }
        x = rc.minX + 5
        while x < rc.maxX - 4 {
            switch r.int(0, 2) {
            case 0: jack(ctx, P(x, y), w: r.range(8, 10), face: r.int(0, Art.faces - 1), skin: r.pick(Art.skins), fx: fx, rng: &r)
            case 1:                                                     // a black vase of dark roses
                Art.fill(ctx, Art.curve([P(x - 1.4, y), P(x - 2.4, y + 2.6), P(x - 1, y + 5), P(x + 1, y + 5), P(x + 2.4, y + 2.6), P(x + 1.4, y)]), Art.black)
                for k in -2...2 {
                    let t = P(x + CGFloat(k) * 1.9, y + 10.4 - abs(CGFloat(k)) * 0.8)
                    strokeLine(ctx, [P(x, y + 5), t], RGBA(0x2A5A34), 0.4)
                    fillCircle(ctx, t, 1.25, k % 2 == 0 ? RGBA(0x6A1A3A) : RGBA(0x4A2A8A))
                    fillCircle(ctx, P(t.x - 0.3, t.y + 0.3), 0.5, k % 2 == 0 ? RGBA(0xA83058) : RGBA(0x8A5AD0))
                }
            default: Env.dressing.bloom(ctx, P(x, y), 4.4, rng: &r)
            }
            x += r.range(8.6, 11)
        }
    }

    /// Brooms for every purse, hats, and a cauldron or two.
    private static func brooms(_ ctx: CGContext, _ rc: CGRect, rng r: inout RNG) {
        let y = rc.minY + 0.6, h = rc.height
        fillRect(ctx, R(rc.minX, rc.minY + h * 0.7, rc.width, 0.8), RGBA(0x4A2814, 0.9))
        var x = rc.minX + 5
        while x < rc.maxX - 3 { Art.hat(ctx, P(x, rc.minY + h * 0.7 + 1.6), w: r.range(6, 7.4), RGBA(r.pick([0x3A2260, 0x1E1828, 0x1E4A34])), band: r.pick(Art.sugar)); x += r.range(8, 10) }
        x = rc.minX + 3.5
        var i = 0
        while x < rc.maxX - 3 {
            if i % 4 == 2 && x < rc.maxX - 8 {
                let c = P(x + 2.4, y)
                drawGlow(ctx, at: P(c.x, c.y + 5), radius: 7, color: Art.slime, alpha: 0.8)
                Art.fill(ctx, Art.curve([P(c.x - 3.2, c.y + 4.8), P(c.x - 4, c.y + 2.6), P(c.x - 2, c.y + 0.3), P(c.x + 2, c.y + 0.3), P(c.x + 4, c.y + 2.6), P(c.x + 3.2, c.y + 4.8)]), RGBA(0x2A2634))
                fillEllipse(ctx, R(c.x - 3.3, c.y + 4.2, 6.6, 1.4), Art.slime)
                for (dx, dy, k) in [(CGFloat(-1.2), CGFloat(6.6), CGFloat(0.7)), (1, 7.6, 0.5), (0.4, 5.9, 0.8)] { fillCircle(ctx, P(c.x + dx, c.y + dy), k, Art.slime.with(0.85)) }
                x += 9.6
            } else {
                let lean = r.range(-1, 1), top = P(x + lean, y + h * 0.64), c = RGBA(r.pick([0xD8A84A, 0xE2B858, 0xC08A3A]))
                strokeLine(ctx, [P(x, y + 5), top], RGBA(r.pick([0x8A5A30, 0x5A3A24, 0xA8743E])), 0.8)
                fillPoly(ctx, [P(x - 0.7, y + 6.4), P(x + 0.7, y + 6.4), P(x + 2.3, y), P(x - 2.3, y)], c)
                for k in -2...2 { strokeLine(ctx, [P(x, y + 6), P(x + CGFloat(k) * 0.9, y)], c.scaled(0.72), 0.25) }
                fillRect(ctx, R(x - 1, y + 5, 2, 0.9), r.pick(Art.sugar))
                x += r.range(4.6, 5.8)
            }
            i += 1
        }
    }

    /// A paper theatre: the moon, a hill, a house nobody has painted for years.
    private static func midnight(_ ctx: CGContext, _ rc: CGRect, fx: FX, rng r: inout RNG) {
        let h = rc.height, w = rc.width
        vGradient(ctx, rc, [(0, RGBA(0xF0803A)), (0.3, RGBA(0x9A3A8A)), (1, RGBA(0x2A1660))])
        let m = P(rc.minX + w * r.range(0.25, 0.75), rc.minY + h * 0.66)
        drawGlow(ctx, at: m, radius: 12, color: RGBA(0xFFF0B0), alpha: 0.7, additive: false)
        fillCircle(ctx, m, 5, RGBA(0xFFF4C8))
        let c = RGBA(0x1C0E30)
        fillPoly(ctx, [P(rc.minX, rc.minY)] + stride(from: CGFloat(0), through: 1, by: 0.1).map { P(rc.minX + w * $0, rc.minY + h * (0.2 + 0.1 * sin($0 * 7))) } + [P(rc.maxX, rc.minY)], c)
        let hx = rc.minX + (m.x < rc.midX ? w * 0.74 : w * 0.26), hy = rc.minY + h * 0.24
        for (dx, bw, bh, roof) in [(CGFloat(-4), CGFloat(4), CGFloat(7), CGFloat(5)), (0, 6, 5, 4), (4.4, 3.4, 9, 5)] {
            fillRect(ctx, R(hx + dx - bw / 2, hy, bw, bh), c)
            fillPoly(ctx, [P(hx + dx - bw * 0.64, hy + bh), P(hx + dx + bw * 0.1, hy + bh + roof), P(hx + dx + bw * 0.64, hy + bh)], c)
            fillRect(ctx, R(hx + dx - 0.7, hy + bh * 0.5, 1.4, 1.9), RGBA(0xFFD24A))
        }
        for (dx, dy, k) in [(CGFloat(-3), CGFloat(1.4), CGFloat(2.4)), (4.6, 3.8, 1.8), (1.4, -3, 1.5)] { Art.fill(ctx, Art.bat(P(m.x + dx, m.y + dy), k), c) }
        var x = rc.minX + 5
        while x < rc.maxX - 4 { jack(ctx, P(x, rc.minY + 0.6), w: r.range(5.4, 8), face: r.pick([0, 1, 2, 4, 7]), skin: r.pick(Art.skins), fx: fx, rng: &r); x += r.range(9, 13) }
    }

    // MARK: - The arena

    /// For two weeks the arena is a monster, and the public is invited to walk into its mouth.
    static func arena(_ ctx: CGContext, fx: FX, rng r: inout RNG) {
        // eyes, looking over the parapet
        for s: CGFloat in [-1, 1] {
            let c = P(s * 27, 89)
            let e = QuackArt.ellipse(c, 11.5, 13)
            QuackArt.outline(ctx, [e], width: 0.9)
            Art.shade(ctx, e, Art.paint(0xD8E8B0), Art.paint(0xFFFFF0))
            fillCircle(ctx, P(c.x - s * 3.4, c.y - 2), 5.6, Art.paint(0xF57E1A))
            fillCircle(ctx, P(c.x - s * 3.8, c.y - 2.2), 3.1, Art.black)
            fillCircle(ctx, P(c.x - s * 3.8 - 1.6, c.y + 0.6), 1.3, .white)
            let lid = CGMutablePath()                                   // heavy green lids
            lid.addArc(center: c, radius: 13.4, startAngle: 0.1, endAngle: .pi - 0.1, clockwise: false)
            lid.addQuadCurve(to: P(c.x + cos(0.1) * 13.4, c.y + sin(0.1) * 13.4), control: P(c.x + s * 2, c.y + 8 - s * 0))
            lid.closeSubpath()
            QuackArt.outline(ctx, [lid], width: 0.7)
            Art.shade(ctx, lid, Art.paint(0x4E9A3A), Art.paint(0x8AD05A))
        }
        // teeth, under the canopy
        for i in 0..<9 {
            let x = -48 + CGFloat(i) * 12, d: CGFloat = i % 4 == 1 ? 9 : 6.4
            let t = Art.curve([P(x - 5.4, 32.4), P(x - 3.4, 32 - d * 0.5), P(x, 32 - d), P(x + 3.4, 32 - d * 0.5), P(x + 5.4, 32.4)])
            Art.stroke(ctx, t, QuackArt.ink.with(0.7), 0.8)
            Art.shade(ctx, t, Art.paint(0xFFFFF4), Art.paint(0xD8D4C0))
        }
        // claws round the door posts
        for s: CGFloat in [-1, 1] {
            for k in 0..<3 {
                let y = 12 + CGFloat(k) * 7.4
                let f = Art.curve([P(s * 76, y + 3), P(s * 62, y + 4.4), P(s * 53, y + 1), P(s * 53, y - 2.4), P(s * 63, y - 1.6), P(s * 76, y - 2.4)])
                QuackArt.outline(ctx, [f], width: 0.6)
                Art.shade(ctx, f, Art.paint(0x4E9A3A), Art.paint(0x8AD05A))
                Art.fill(ctx, Art.curve([P(s * 55, y + 1.6), P(s * 48.4, y - 1.2), P(s * 54.6, y - 2.6)]), Art.paint(0xF4F0DC))
            }
            jack(ctx, P(s * 170, -1), w: 23, face: s > 0 ? 4 : 3, skin: r.pick(Art.skins), fx: fx, rng: &r)
            Art.web(ctx, P(s * 220, 78), 46, from: s > 0 ? 0.5 : 0.75, to: s > 0 ? 0.75 : 1, spokes: 6, rings: 6, RGBA(0xF2F0FF, 0.6), 0.5)
            Art.spider(ctx, P(s * 122, 66), 7.4, Art.paint(0x1E1628))
        }
    }
}
