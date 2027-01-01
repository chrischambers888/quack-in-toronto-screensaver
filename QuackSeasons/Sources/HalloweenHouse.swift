import AppKit
import QuartzCore
import CoreText

/// Toronto has a castle of its own, up on the hill at Spadina and Davenport. For two weeks in October
/// something very like it turns up downtown, with the lights on and the wrong people at home.
enum HalloweenHouse {

    typealias Art = HalloweenArt
    typealias Street = HalloweenStreet

    static let place = "halloweenCastle"
    static let width: CGFloat = 640
    static let gate: CGFloat = 322                      // where the gate and the front door are, from the left-hand end
    static let crown: CGFloat = 30                      // how high the hill is under the walls

    // MARK: - The grounds

    static func groundY(_ px: CGFloat) -> CGFloat {
        crown * smooth(6, 170, px) * smooth(6, 130, width - px) + 2.4 * noise1(px / 46, 4207) * smooth(0, 60, min(px, width - px))
    }

    /// One length of the hill, with the path up to the door if that is where it is.
    private static func hill(at x: CGFloat, px: CGFloat, width w: CGFloat, scale: CGFloat) -> Placed {
        let drop: CGFloat = 14, g = Env.dressing.lawn
        let bmp = makeBitmap(w + 1, drop + crown + 8, scale: scale, tone: Light.near) { ctx in
            var top: [CGPoint] = []
            var lx: CGFloat = 0
            while lx <= w + 1 { top.append(P(lx, drop + groundY(px + lx))); lx += 2 }
            clipped(ctx, to: [P(0, 0)] + top + [P(w + 1, 0)]) {
                vGradient(ctx, R(0, 0, w + 1, drop + crown + 8), [(0, g.bottom), (0.35, g.middle), (0.8, g.upper), (1, g.top)])
                let mid = gate - px                                     // flagstones, winding up from the gate
                if mid > -60 && mid < w + 60 {
                    func edge(_ t: CGFloat, _ s: CGFloat) -> CGPoint { P(mid + 7 * sin(t * 4.6) * (1 - t) + s * lerp(22, 15, t), lerp(6, drop + crown, t)) }
                    let ts = stride(from: CGFloat(0), through: 1, by: 0.05).map { $0 }
                    Art.fill(ctx, Art.curve(ts.map { edge($0, -1) } + ts.reversed().map { edge($0, 1) }), Art.paint(0x8C8496))
                    for i in 0..<34 {
                        let t = hash01(i, 88), s = hash01(i, 89) * 1.7 - 0.85, p = edge(t, s), k = lerp(5, 3, t)
                        fillEllipse(ctx, R(p.x - k, p.y - k * 0.34, k * 2, k * 0.68), Art.paint(i % 3 == 0 ? 0xA9A0B0 : 0x766E82))
                    }
                }
            }
            strokeLine(ctx, top, (Env.snowy ? RGBA(0xE2EAFF) : g.rim).with(0.9), Env.snowy ? 2.6 : 1.1)
            Env.dressing.litter(ctx, width: w, absX: px, seed: 977, park: true) { drop + groundY(px + $0) }
        }
        return [(0, imageLayer(bmp, origin: P(x, -drop)))]
    }

    /// Old iron railings, no two of them upright.
    private static func railings(at x: CGFloat, width w: CGFloat, scale: CGFloat, seed: UInt64) -> Placed {
        let bmp = makeBitmap(w, 34, scale: scale, tone: Light.near) { ctx in
            let ink = RGBA(0x0B0814)
            var r = RNG(seed)
            var sag: [CGPoint] = [], low: [CGPoint] = []
            var px: CGFloat = 0
            while px <= w { let d = 1.6 * sin(px / 23); sag.append(P(px, 19 + d)); low.append(P(px, 8 + d * 0.6)); px += 6 }
            strokeLine(ctx, sag, ink, 1.4)
            strokeLine(ctx, low, ink, 1.3)
            px = 2
            while px < w - 2 {
                let lean = r.range(-1.6, 1.6), h = 25 + 1.6 * sin(px / 23) + r.range(-1.4, 1.4)
                strokeLine(ctx, [P(px, 2), P(px + lean, h)], ink, 0.9)
                fillPoly(ctx, [P(px + lean - 1.3, h - 0.4), P(px + lean * 1.1, h + 3.4), P(px + lean + 1.3, h - 0.4)], ink)
                px += 5.2
            }
            for i in 0..<Int(w / 62) where r.chance(0.7) { Art.web(ctx, P(CGFloat(i) * 62 + 20, 19), 11, from: 0.76, to: 0.99, spokes: 4, rings: 3, RGBA(0xE8E6F4, 0.5), 0.35) }
        }
        return [(2, imageLayer(bmp, origin: P(x, -4)))]
    }

    /// Two gateposts, a gate off its hinge, and the name of the house in iron. A raccoon sits on each post, in stone. Probably.
    private static func gateway(at x: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        let p = Street.part(R(-62, -5, 124, 92), scale: scale) { ctx in
            let ink = RGBA(0x0B0814), stone = Art.paint(0x9A93A4)
            let arch = Art.curve([P(-42, 47), P(-30, 57), P(0, 63), P(30, 57), P(42, 47)], closed: false), under = Art.curve([P(-42, 40), P(-30, 46), P(0, 50), P(30, 46), P(42, 40)], closed: false)
            Art.stroke(ctx, arch, ink, 1.7)
            Art.stroke(ctx, under, ink, 1.3)
            for (k, px) in stride(from: CGFloat(-36), through: 36, by: 9).enumerated() where abs(px) > 31 || k == 99 { strokeLine(ctx, [P(px, 42), P(px, 53)], ink, 0.8) }
            let board = Art.curve([P(-33, 46), P(-33, 57), P(0, 62.6), P(33, 57), P(33, 46), P(0, 50.4)])
            Art.stroke(ctx, board, ink, 1.4)
            Art.fill(ctx, board, Art.paint(0x32194E))
            let f = makeFont("Copperplate-Bold", 9.4), s = Array("CASA GLOOMA")
            for (i, c) in s.enumerated() where c != " " {               // the letters follow the arch
                let t = (CGFloat(i) - CGFloat(s.count - 1) / 2) / CGFloat(s.count) * 2, px = t * 30.5
                ctx.saveGState()
                ctx.translateBy(x: px, y: 56.4 - t * t * 4.6)
                ctx.rotate(by: -t * 0.24)
                drawLabel(ctx, String(c), font: f, center: .zero, color: RGBA(0xFFB84A))
                ctx.restoreGState()
            }
            Art.fill(ctx, Art.bat(P(0, 70), 10), ink)
            strokeLine(ctx, [P(0, 62), P(0, 69)], ink, 1)
            for s: CGFloat in [-1, 1] {
                ctx.saveGState()
                ctx.translateBy(x: s * 48, y: -3)
                ctx.rotate(by: s < 0 ? 0.035 : -0.02)
                let post = R(-7.5, 0, 15, 42)
                fillRect(ctx, post.insetBy(dx: -0.7, dy: -0.7), QuackArt.ink)
                hGradient(ctx, post, [(0, stone.scaled(1.05)), (1, stone.scaled(0.62))])
                for k in 0..<7 {
                    let y = CGFloat(k) * 6
                    fillRect(ctx, R(-7.5, y, 15, 0.6), stone.scaled(0.45))
                    fillRect(ctx, R(k % 2 == 0 ? -1.5 : 2.6, y, 0.6, 6), stone.scaled(0.45))
                }
                fillRect(ctx, R(-10, 41, 20, 4.4), QuackArt.ink)
                fillRect(ctx, R(-9.4, 41.6, 18.8, 3.2), stone.scaled(1.1))
                // the one on the post
                let body = Art.curve([P(-5.4, 45), P(-6.2, 50), P(-3.6, 55), P(3.6, 55), P(6.2, 50), P(5.4, 45)])
                QuackArt.outline(ctx, [body], width: 0.5)
                Art.shade(ctx, body, stone.scaled(0.6), stone)
                Street.raccoonHead(ctx, P(0, 59), 5.8)
                ctx.restoreGState()
            }
            // one leaf of the gate stands open, edge on; the other has given up
            strokeLine(ctx, [P(-40, 1), P(-31, -3), P(-31, 36), P(-40, 40)], ink, 1.3)
            for k in 1..<4 { strokeLine(ctx, [P(-40 + CGFloat(k) * 2.3, 0.6 - CGFloat(k)), P(-40 + CGFloat(k) * 2.3, 39.6 - CGFloat(k))], ink, 0.7) }
            ctx.saveGState()
            ctx.translateBy(x: 41, y: 2)
            ctx.rotate(by: 0.2)
            for px in stride(from: CGFloat(-13), through: 0, by: 3.2) { strokeLine(ctx, [P(px, -3), P(px, 36 + px * 0.3)], ink, 0.9) }
            for y: CGFloat in [1, 16, 32] { strokeLine(ctx, [P(-14, y), P(0, y + 0.6)], ink, 1.1) }
            ctx.restoreGState()
        }
        return [(2, p.layer(at: P(x, 0)))]
    }

    /// Downtown rents being what they are.
    private static func sign(at g: CGPoint, scale: CGFloat) -> Placed {
        let p = Street.part(R(-24, -4, 48, 50), scale: scale) { ctx in
            ctx.rotate(by: 0.06)
            for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(s * 15, -4), P(s * 15, 40)], QuackArt.ink, 2.8); strokeLine(ctx, [P(s * 15, -4), P(s * 15, 40)], Art.paint(0xB89A74), 1.8) }
            fillRect(ctx, R(-20.7, 13.3, 41.4, 26.4), QuackArt.ink)
            fillRect(ctx, R(-20, 14, 40, 25), Art.paint(0xF6F1E2))
            fillRect(ctx, R(-20, 31, 40, 8), Art.paint(0xC8323A))
            drawLabel(ctx, "FOR RENT", font: makeFont("Futura-Bold", 6.2), center: P(0, 35), color: Art.paint(0xFFFFFF))
            drawLabel(ctx, "98 ROOMS, 1 BATH", font: makeFont("AvenirNextCondensed-Bold", 4.7), center: P(0, 27.4), color: Art.paint(0x2A2034))
            drawLabel(ctx, "lightly haunted", font: makeFont("Noteworthy-Bold", 4.9), center: P(0, 22), color: Art.paint(0x5E2A9A))
            drawLabel(ctx, "NO DUCKS", font: makeFont("AvenirNextCondensed-Bold", 4.2), center: P(0, 17), color: Art.paint(0xC8323A))
        }
        return [(1, p.layer(at: g))]
    }

    // MARK: - The castle

    private enum Pass { case light, stone, glow(Int) }
    private static let amber = RGBA(0xFFB23E), violet = RGBA(0xB264FF), green = RGBA(0x86FF62)
    private static let halfW: CGFloat = 196, tall: CGFloat = 292

    /// Draws one layer of the whole building, its origin at the middle of the front doorstep: what is behind the windows,
    /// the walls with holes in for them, or the glow about them.
    private static func castle(_ ctx: CGContext, _ pass: Pass) {
        let stoneC = Art.paint(0xA79CA8), tile = Art.paint(0x7E4A58), lead = RGBA(0x120C1C)
        var stone = false
        if case .stone = pass { stone = true }
        var count = 0

        /// A wall: coursed stone, lit from the left. `round` for a tower.
        func wall(_ r: CGRect, round: Bool = false, _ shade: CGFloat = 1, seed: UInt64) {
            guard stone else { return }
            fillRect(ctx, r.insetBy(dx: -0.8, dy: 0), QuackArt.ink.with(0.9))
            let c = stoneC.scaled(shade)
            hGradient(ctx, r, round ? [(0, c.scaled(0.86)), (0.28, c.scaled(1.14)), (0.7, c.scaled(0.72)), (1, c.scaled(0.48))] : [(0, c.scaled(1.06)), (1, c.scaled(0.82))])
            vGradient(ctx, r, [(0, RGBA(0x140C22, 0.34)), (0.3, RGBA(0x140C22, 0)), (1, RGBA(0x140C22, 0))])
            var y = r.minY, row = 0
            while y < r.maxY {
                let h: CGFloat = 4.4
                fillRect(ctx, R(r.minX, y, r.width, 0.35), RGBA(0x140C22, 0.3))
                var x = r.minX + (row % 2 == 0 ? 0 : 4)
                var i = 0
                while x < r.maxX {
                    let w = 7 + 4 * hash01(row &* 57 &+ i, seed)
                    fillRect(ctx, R(x, y, 0.35, min(h, r.maxY - y)), RGBA(0x140C22, 0.26))
                    let k = hash01(row &* 31 &+ i, seed &+ 5)
                    if k > 0.78 { fillRect(ctx, R(x + 0.4, y + 0.4, min(w - 0.6, r.maxX - x - 0.4), min(h - 0.5, r.maxY - y - 0.4)), (k > 0.89 ? RGBA.white : RGBA(0x140C22)).with(0.1)) }
                    x += w
                    i += 1
                }
                y += h
                row += 1
            }
        }
        /// Battlements along the top of a wall, on a course of corbels.
        func battlement(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, h: CGFloat = 6.5, shade: CGFloat = 1) {
            guard stone else { return }
            let c = stoneC.scaled(shade)
            var x = x0 + 1
            while x < x1 - 1 { fillRect(ctx, R(x, y - 3.4, 1.8, 3.4), c.scaled(0.6)); x += 4 }
            fillRect(ctx, R(x0 - 0.7, y - 0.7, x1 - x0 + 1.4, 4.4), QuackArt.ink)
            hGradient(ctx, R(x0, y, x1 - x0, 3), [(0, c.scaled(1.16)), (1, c.scaled(0.86))])
            let n = max(2, Int(((x1 - x0) / 9.5).rounded())), pitch = (x1 - x0) / CGFloat(n), m = pitch * 0.58
            for i in 0...n {
                let mx = x0 + CGFloat(i) * pitch - m / 2
                let lo = max(x0, mx), hi = min(x1, mx + m), gone = hash01(Int(mx * 3), 41) > 0.9       // and one or two have gone
                fillRect(ctx, R(lo - 0.7, y + 2, hi - lo + 1.4, (gone ? h * 0.4 : h) + 0.7), QuackArt.ink)
                fillRect(ctx, R(lo, y + 2, hi - lo, gone ? h * 0.4 : h), c.scaled(1.1))
                if !gone { drawSnow(ctx, along: [P(lo, y + 2 + h), P(hi, y + 2 + h)], thick: 2, color: StreetArt.snowTop, seed: UInt64(i)) }
            }
        }
        /// A witch's hat of a roof. The tip leans by `bend`.
        func cone(_ x: CGFloat, _ y: CGFloat, half: CGFloat, h: CGFloat, bend: CGFloat) {
            guard stone else { return }
            let p = CGMutablePath(), tip = P(x + bend, y + h)
            p.move(to: P(x - half, y))
            p.addQuadCurve(to: tip, control: P(x - half * 0.3 - bend * 0.2, y + h * 0.42))
            p.addQuadCurve(to: P(x + half, y), control: P(x + half * 0.34 - bend * 0.1, y + h * 0.42))
            p.addQuadCurve(to: P(x - half, y), control: P(x, y - half * 0.2))
            p.closeSubpath()
            Art.stroke(ctx, p, QuackArt.ink, 1.5)
            Art.fill(ctx, p, tile)
            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            hGradient(ctx, R(x - half, y - 4, half * 2, h + 6), [(0, tile.scaled(0.95)), (0.3, tile.scaled(1.35)), (0.72, tile.scaled(0.72)), (1, tile.scaled(0.45))])
            var ty = y, row = 0
            while ty < y + h {                                          // slates
                let pitch: CGFloat = 4
                var tx = x - half + (row % 2 == 0 ? 0 : pitch / 2)
                while tx < x + half {
                    ctx.move(to: P(tx, ty + 2.6))
                    ctx.addQuadCurve(to: P(tx + pitch, ty + 2.6), control: P(tx + pitch / 2, ty - 1))
                    tx += pitch
                }
                ty += 3.4
                row += 1
            }
            ctx.setStrokeColor(RGBA(0x140C22, 0.42).cg)
            ctx.setLineWidth(0.45)
            ctx.strokePath()
            ctx.restoreGState()
            drawSnow(ctx, along: [P(x - half * 0.7, y + h * 0.16), P(x - half * 0.3 - bend * 0.1, y + h * 0.5), tip], thick: 2.2, color: StreetArt.snowTop, seed: 6)
        }
        func arch(_ r: CGRect, pointed: Bool = true) -> CGPath {
            let p = CGMutablePath(), spring = r.maxY - r.width * (pointed ? 0.8 : 0.5)
            p.move(to: P(r.minX, r.minY))
            p.addLine(to: P(r.minX, spring))
            p.addQuadCurve(to: P(r.midX, r.maxY), control: pointed ? P(r.minX, r.maxY - r.width * 0.26) : P(r.minX, r.maxY))
            p.addQuadCurve(to: P(r.maxX, spring), control: pointed ? P(r.maxX, r.maxY - r.width * 0.26) : P(r.maxX, r.maxY))
            p.addLine(to: P(r.maxX, r.minY))
            p.closeSubpath()
            return p
        }
        func pane(_ c: RGBA) -> RGBA { c.mix(RGBA(0x2C2040), Light.lamp > 0.4 ? 0 : 0.5) }
        /// A window, in whichever pass this is. `at` is the middle of its sill.
        func window(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: RGBA, bars: Int = 1, pointed: Bool = true) {
            let r = R(x - w / 2, y, w, h), p = arch(r, pointed: pointed)
            count += 1
            switch pass {
            case .light:
                vGradient(ctx, r.insetBy(dx: -1, dy: -1), [(0, pane(c.mix(.white, 0.42))), (0.5, pane(c)), (1, pane(c.scaled(0.62)))])
            case .stone:
                Art.stroke(ctx, p, stoneC.scaled(1.24), 3)
                Art.stroke(ctx, p, lead, 1.3)
                ctx.saveGState()
                ctx.setBlendMode(.clear)
                Art.fill(ctx, p, .white)
                ctx.restoreGState()
                ctx.saveGState()
                ctx.addPath(p)
                ctx.clip()
                for i in 1..<max(2, bars + 1) { fillRect(ctx, R(r.minX + w * CGFloat(i) / CGFloat(bars + 1) - 0.45, y, 0.9, h), lead) }
                var ly = y + 6
                while ly < r.maxY - 3 { fillRect(ctx, R(r.minX, ly, w, 0.5), lead.with(0.85)); ly += 6 }
                ctx.restoreGState()
                fillRect(ctx, R(r.minX - 2, y - 2, w + 4, 2), stoneC.scaled(1.2))
                fillRect(ctx, R(r.minX - 2, y - 2.6, w + 4, 0.7), lead.with(0.6))
            case .glow(let g): if count % 3 == g { drawGlow(ctx, at: P(r.midX, r.midY), radius: max(w, h) * 1.15, color: c, alpha: 0.5) }
            }
        }
        func lean(_ x: CGFloat, _ a: CGFloat, _ f: () -> Void) {        // nothing here is quite upright
            ctx.saveGState()
            ctx.translateBy(x: x, y: 0)
            ctx.rotate(by: a)
            ctx.translateBy(x: -x, y: 0)
            f()
            ctx.restoreGState()
        }

        // ---------------- the roof of the great hall, and its chimneys ----------------
        if stone {
            for (x, top) in [(CGFloat(-56), CGFloat(152)), (58, 146)] {
                fillRect(ctx, R(x - 6.7, 100, 13.4, top - 99), QuackArt.ink)
                hGradient(ctx, R(x - 6, 100, 12, top - 100), [(0, stoneC.scaled(1.05)), (1, stoneC.scaled(0.6))])
                fillRect(ctx, R(x - 8, top - 4, 16, 4), QuackArt.ink)
                fillRect(ctx, R(x - 7.4, top - 3.4, 14.8, 2.8), stoneC.scaled(1.1))
                for k: CGFloat in [-3.6, 3.6] { fillRect(ctx, R(x + k - 1.9, top, 3.8, 6), QuackArt.ink); fillRect(ctx, R(x + k - 1.3, top, 2.6, 5.4), tile.scaled(1.2)) }
            }
            let roof = [P(-94, 92), P(-78, 130), P(76, 130), P(88, 92)]
            fillPoly(ctx, roof.map { P($0.x * 1.006, $0.y + ($0.y > 100 ? 0.9 : 0)) }, QuackArt.ink)
            clipped(ctx, to: roof) {
                vGradient(ctx, R(-96, 92, 190, 40), [(0, tile.scaled(0.72)), (1, tile.scaled(1.2))])
                for k in 0..<10 { fillRect(ctx, R(-96, 92 + CGFloat(k) * 4, 190, 0.5), RGBA(0x140C22, 0.4)) }
                for k in 0..<90 { let y = 92 + CGFloat(k % 10) * 4; fillRect(ctx, R(-96 + CGFloat(k / 10) * 21 + CGFloat(k % 2) * 9, y, 0.5, 4), RGBA(0x140C22, 0.36)) }
            }
            drawSnow(ctx, along: [P(-78, 130), P(76, 130)], thick: 4, color: StreetArt.snowTop, seed: 2)
        }

        // ---------------- low wings at either end ----------------
        wall(R(-184, -6, 50, 52), 0.9, seed: 3)
        battlement(-186, -134, 46, shade: 0.9)
        window(-170, 12, 11, 24, amber)
        window(-150, 12, 11, 24, violet)
        wall(R(124, -6, 58, 50), 0.84, seed: 4)
        battlement(122, 184, 44, shade: 0.84)
        window(143, 8, 15, 28, green, bars: 2)                          // the conservatory: something in there is doing well
        window(165, 8, 15, 28, green, bars: 2)

        // ---------------- the great hall ----------------
        wall(R(-96, -6, 186, 98), seed: 1)
        battlement(-96, 90, 92)
        for i in 0..<6 { let x = -74 + CGFloat(i) * 29.6; window(x, 54, 13, 30, i == 2 ? violet : amber) }
        for x: CGFloat in [-78, -52, 50, 74] { window(x, 12, 13, 24, x == 50 ? violet : amber) }
        if stone { for i in 0..<7 { let x = -89 + CGFloat(i) * 29.6; fillRect(ctx, R(x - 2, -6, 4, 96), QuackArt.ink.with(0.5)); hGradient(ctx, R(x - 1.5, -6, 3, 94), [(0, stoneC.scaled(1.18)), (1, stoneC.scaled(0.66))]) } }

        // the gable over the door, with a round window in it
        if stone {
            let g = [P(-24, 92), P(-24, 104), P(-17, 104), P(-17, 114), P(-10, 114), P(-10, 124), P(-4, 124), P(-4, 134), P(4, 134), P(4, 124), P(10, 124), P(10, 114), P(17, 114), P(17, 104), P(24, 104), P(24, 92)]
            strokeLine(ctx, g, QuackArt.ink, 1.6)
            clipped(ctx, to: g) { wall(R(-24, 92, 48, 44), 1.05, seed: 7) }
            strokeLine(ctx, [P(0, 134), P(0, 141)], lead, 1)
            Art.fill(ctx, Art.bat(P(0, 143), 7), lead)
        }
        let rose = P(0, 109)
        switch pass {
        case .light: ctx.drawRadialGradient(makeGradient([(0, pane(RGBA(0xF4FFD0))), (0.5, pane(green)), (1, pane(green.scaled(0.55)))]), startCenter: rose, startRadius: 0, endCenter: rose, endRadius: 11, options: [])
        case .glow(let g): if g == 1 { drawGlow(ctx, at: rose, radius: 30, color: green, alpha: 0.6) }
        case .stone:
            fillCircle(ctx, rose, 11.4, stoneC.scaled(1.24))
            fillCircle(ctx, rose, 9.9, lead)
            ctx.saveGState()
            ctx.setBlendMode(.clear)
            fillCircle(ctx, rose, 9, .white)
            ctx.restoreGState()
            Art.web(ctx, rose, 9.6, from: 0, to: 1, spokes: 9, rings: 3, lead, 0.7)
            Art.spider(ctx, P(0, 109), 2.4, lead)
        }

        // ---------------- the porch ----------------
        if stone {
            wall(R(-27, -6, 54, 48), 1.1, seed: 8)
            battlement(-29, 29, 42, h: 5, shade: 1.1)
            for s: CGFloat in [-1, 1] { wall(R(s * 27 - 4, -6, 8, 42), 1.16, seed: 9); fillPoly(ctx, [P(s * 27 - 5, 36), P(s * 27, 45), P(s * 27 + 5, 36)], stoneC.scaled(1.2)) }
            let door = arch(R(-11.5, 0, 23, 34))
            Art.stroke(ctx, door, QuackArt.ink, 6)
            Art.stroke(ctx, door, stoneC.scaled(1.34), 4.8)
            Art.stroke(ctx, door, QuackArt.ink, 1.6)
            Art.fill(ctx, door, Art.paint(0x5A2E38))
            ctx.saveGState()
            ctx.addPath(door)
            ctx.clip()
            for k in -3...3 { fillRect(ctx, R(CGFloat(k) * 3.4 - 0.25, 0, 0.5, 34), RGBA(0x140C22, 0.6)) }
            fillRect(ctx, R(-0.5, 0, 1, 34), lead)
            for y: CGFloat in [7, 19] { for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(s * 11.5, y), P(s * 3, y)], lead, 1.5); fillCircle(ctx, P(s * 3, y), 1.1, lead) } }
            ctx.restoreGState()
            Art.skull(ctx, P(0, 15.6), 2.5, outline: 0.3, Art.paint(0xD8B850))                          // the knocker
            ctx.setStrokeColor(Art.paint(0xD8B850).cg)
            ctx.setLineWidth(0.7)
            ctx.strokeEllipse(in: R(-2, 9.4, 4, 4))
            for k in 0..<4 {                                            // the front steps
                let half = 17 + CGFloat(k) * 3.4, y = -CGFloat(k) * 2.2
                fillRect(ctx, R(-half - 0.6, y - 2.8, half * 2 + 1.2, 3.4), QuackArt.ink)
                fillRect(ctx, R(-half, y - 2.2, half * 2, 2.2), stoneC.scaled(1.2 - CGFloat(k) * 0.05))
                drawSnow(ctx, along: [P(-half, y), P(half, y)], thick: 1.4, color: StreetArt.snowTop, seed: 3)
            }
        }
        for s: CGFloat in [-1, 1] {                                     // and a lantern each side of the door
            switch pass {
            case .light: break
            case .glow(let g): if g == 0 { drawGlow(ctx, at: P(s * 18.6, 23), radius: 17, color: amber, alpha: 0.7) }
            case .stone:
                fillRound(ctx, R(s * 18.6 - 2, 20, 4, 6.4), 0.8, lead)
                fillRound(ctx, R(s * 18.6 - 1.3, 20.8, 2.6, 4.4), 0.5, pane(RGBA(0xFFE08A)))
                fillPoly(ctx, [P(s * 18.6 - 2.8, 26), P(s * 18.6, 29), P(s * 18.6 + 2.8, 26)], lead)
            }
        }

        // ---------------- the square tower ----------------
        lean(108, -0.016) {
            wall(R(82, -6, 50, 152), 0.96, seed: 11)
            if stone {                                                  // a steep little house on top of it
                let g = [P(90, 150), P(90, 164), P(96, 164), P(96, 174), P(102, 174), P(102, 184), P(112, 184), P(112, 174), P(118, 174), P(118, 164), P(124, 164), P(124, 150)]
                strokeLine(ctx, g, QuackArt.ink, 1.6)
                clipped(ctx, to: g) { wall(R(88, 148, 38, 38), 0.9, seed: 12) }
            }
            window(107, 156, 8, 15, violet)
            battlement(79, 135, 146)
            for x: CGFloat in [81, 133] {                               // turrets at its corners
                if stone { fillPoly(ctx, [P(x - 7, 136), P(x, 124), P(x + 7, 136)], QuackArt.ink); fillPoly(ctx, [P(x - 6, 136), P(x, 126), P(x + 6, 136)], stoneC.scaled(0.7)) }
                wall(R(x - 6.5, 136, 13, 27), round: true, seed: 13)
                window(x, 144, 4, 11, amber, bars: 0)
                cone(x, 162, half: 9, h: 27, bend: x > 100 ? 3 : -2)
            }
            window(107, 108, 15, 28, amber)
            window(97, 62, 9, 22, green)
            window(117, 62, 9, 22, amber)
            window(107, 20, 13, 24, amber)
            if stone { fillRect(ctx, R(81, 96, 52, 2.6), stoneC.scaled(1.2)); fillRect(ctx, R(81, 50, 52, 2.6), stoneC.scaled(1.2)) }
        }

        // ---------------- the round tower, and the thin one that grows out of it ----------------
        lean(-116, 0.02) {
            wall(R(-97, 96, 15, 108), round: true, 0.96, seed: 15)
            if stone { fillPoly(ctx, [P(-98, 97), P(-89, 82), P(-81, 97)], QuackArt.ink); fillPoly(ctx, [P(-97, 97), P(-89.4, 84), P(-82, 97)], stoneC.scaled(0.66)) }
            window(-89.5, 172, 5, 15, amber, bars: 0)
            window(-89.5, 132, 5, 14, violet, bars: 0)
            cone(-89.5, 203, half: 11, h: 36, bend: 4)
            wall(R(-140, -6, 46, 162), round: true, seed: 16)
            if stone {
                fillPoly(ctx, [P(-140, 150), P(-146.6, 161), P(-87.4, 161), P(-94, 150)], QuackArt.ink)
                fillPoly(ctx, [P(-139.4, 150.6), P(-145.6, 161), P(-88.4, 161), P(-94.6, 150.6)], stoneC.scaled(0.7))
                for k in 0..<8 { fillRect(ctx, R(-141 + CGFloat(k) * 6.6, 152, 2.6, 8), stoneC.scaled(0.95)) }
            }
            wall(R(-146, 160, 58, 30), round: true, 1.04, seed: 17)
            for x: CGFloat in [-135, -117, -99] { window(x, 166, 9, 18, violet, bars: 0) }
            battlement(-148, -86, 189)
            cone(-117, 195, half: 30, h: 72, bend: 8)
            window(-117, 104, 20, 30, green, bars: 0, pointed: false)   // somebody large lives here
            window(-127, 58, 9, 22, amber)
            window(-107, 72, 9, 22, violet)
            window(-118, 16, 11, 22, amber)
            if stone {
                strokeLine(ctx, [P(-109, 264), P(-108, 284)], lead, 1.1)                                 // the weathercock is a cat
                strokeLine(ctx, [P(-120, 274), P(-97, 274)], lead, 0.9)
                Art.archedCat(ctx, P(-108, 275), 13, lead)
            }
        }
        // ivy, which died some time ago
        if stone {
            for i in 0..<5 {
                let x0: CGFloat = [-94, -60, 30, 84, -182][i], h: CGFloat = [84, 46, 40, 96, 40][i]
                var p = P(x0, -2), a: CGFloat = .pi / 2
                for k in 0..<Int(h / 5) {
                    a += (hash01(k, UInt64(60 + i)) - 0.5) * 1.1
                    a += (.pi / 2 - a) * 0.3
                    let q = P(p.x + cos(a) * 5, p.y + sin(a) * 5)
                    strokeLine(ctx, [p, q], lead.with(0.8), 1.1 * (1 - CGFloat(k) * 5 / h * 0.6))
                    for s: CGFloat in [-1, 1] where hash01(k, UInt64(70 + i) &+ (s > 0 ? 1 : 0)) > 0.35 {
                        let l = P(q.x + s * 3, q.y + 1.6)
                        fillPoly(ctx, mapleLeaf(P(l.x, l.y - 1.6), 4), Art.paint(hash01(k, 74) > 0.5 ? 0x9A3A2A : 0x7A5A2A))
                    }
                    p = q
                }
            }
            // and coloured lamps hidden in the grass
            for (x, y, c) in [(CGFloat(-116), CGFloat(30), violet), (-30, 24, RGBA(0xFF7A1E)), (34, 24, RGBA(0xFF7A1E)), (108, 34, violet), (156, 8, green), (-160, 6, RGBA(0xFF7A1E))] {
                drawGlow(ctx, at: P(x, y - 14), radius: 74, color: c, alpha: 0.3)
            }
        }
    }

    /// The castle with its household going about behind the windows. Origin: the middle of the doorstep.
    static func castleLayer(scale: CGFloat, rng r: inout RNG) -> CALayer {
        let box = plainLayer()
        box.bounds = R(-halfW, 0, halfW * 2, tall)
        let low: CGFloat = 12
        func sheet(_ k: CGFloat, _ tone: Tone, _ pass: Pass) -> CALayer {
            imageLayer(makeBitmap(halfW * 2, tall + low, scale: k, tone: tone) { ctx in
                ctx.translateBy(x: halfW, y: low)
                castle(ctx, pass)
            }, origin: P(-halfW, -low))
        }
        box.addSublayer(sheet(min(scale, 1.5), Tone.none, .light))

        // ---------------- the household ----------------
        let dusk = RGBA(0x1A0E26)
        func figure(_ name: String, _ box: CGRect, _ draw: @escaping (CGContext) -> Void) -> CALayer { Street.kept("house-\(name)", box, scale: min(scale, 2.5), tone: Tone.none, draw).layer(at: .zero) }
        /// Walks along behind the windows from `x0` to `x1`, then waits out of sight for the rest of the period.
        func walk(_ l: CALayer, y: CGFloat, from x0: CGFloat, to x1: CGFloat, over dur: CGFloat, every period: CGFloat, phase: CGFloat, bob: CGFloat = 1) {
            let holder = plainLayer()
            holder.position = P(x0, y)
            let a = CAKeyframeAnimation(keyPath: "position.x")
            a.values = [x0, x1, x1].map { NSNumber(value: Double($0)) }
            a.keyTimes = [0, NSNumber(value: Double(dur / period)), 1]
            a.duration = CFTimeInterval(period)
            a.repeatCount = .infinity
            a.timeOffset = CFTimeInterval(period * phase)
            holder.add(a, forKey: "walk")
            QuackPose.loop(l, "transform.translation.y", [0, bob, 0], period: 0.8)
            holder.addSublayer(l)
            box.addSublayer(holder)
        }
        walk(figure("witch", R(-12, -2, 24, 36)) { ctx in
            fillPoly(ctx, [P(-8, -2), P(8, -2), P(3, 14), P(-3, 14)], dusk)
            fillCircle(ctx, P(0, 16), 3.6, dusk)
            fillPoly(ctx, [P(2, 17), P(8, 14.6), P(2, 14.4)], dusk)
            Art.hat(ctx, P(0, 19), w: 17, dusk, band: dusk)
            strokeLine(ctx, [P(2, 10), P(9, 11)], dusk, 1.6)
        }, y: 54, from: -108, to: 104, over: 15, every: 34, phase: 0.1)
        walk(figure("ghost", R(-10, -2, 20, 32)) { ctx in
            let t = P(0, 27)
            Art.fill(ctx, Art.ghost(t, w: 15, h: 25), RGBA(0xFFFFFF, 0.92))
            Art.ghostFace(ctx, t, w: 15, h: 25, dusk)
        }, y: 55, from: 104, to: -108, over: 19, every: 43, phase: 0.7, bob: 3)
        walk(figure("candles", R(-9, -2, 18, 30)) { ctx in               // a candelabrum, by itself
            strokeLine(ctx, [P(0, 6), P(0, 16)], dusk, 1.2)
            strokeLine(ctx, [P(-6, 16), P(-5, 12), P(5, 12), P(6, 16)], dusk, 1)
            for x: CGFloat in [-6, 0, 6] { drawGlow(ctx, at: P(x, 20), radius: 5, color: RGBA(0xFFF0A0), alpha: 1, lamp: false); fillRect(ctx, R(x - 0.8, 15, 1.6, 4), dusk); fillCircle(ctx, P(x, 20), 1, RGBA(0xFFFFE0)) }
        }, y: 56, from: -108, to: 104, over: 21, every: 37, phase: 0.45, bob: 2)
        walk(figure("bones", R(-10, -2, 20, 32)) { ctx in
            Art.ribs(ctx, hip: P(0, 7), neck: P(0, 16), half: 4.4, outline: 0, RGBA(0xFFFAEA))
            Art.skull(ctx, P(0, 21.4), 4.4, turn: 0.5, outline: 0, RGBA(0xFFFAEA))
            Art.limb(ctx, [P(4, 15), P(8, 11), P(6, 6)], 1.2, RGBA(0xFFFAEA), outline: 0)
            Art.limb(ctx, [P(-1, 6), P(-3, 0)], 1.3, RGBA(0xFFFAEA), outline: 0)
            Art.limb(ctx, [P(1, 6), P(4, 0)], 1.3, RGBA(0xFFFAEA), outline: 0)
        }, y: 12, from: -104, to: 104, over: 12, every: 29, phase: 0.3)
        walk(figure("cat", R(-14, -2, 28, 24)) { ctx in Art.archedCat(ctx, P(0, 0), 15, dusk, eye: RGBA(0xE8FF5A)) }, y: 20, from: 78, to: 140, over: 7, every: 19, phase: 0.2)

        // one enormous eye, in the round tower, which has noticed you
        let eye = figure("eye", R(-14, -18, 28, 36)) { ctx in
            fillEllipse(ctx, R(-13, -16, 26, 32), RGBA(0xFBFFE6))
            for k in 0..<7 { let a = CGFloat(k) * 0.9; strokeLine(ctx, [P(cos(a) * 13, sin(a) * 15), P(cos(a + 0.12) * 8.6, sin(a + 0.12) * 10)], RGBA(0xE05A4A, 0.6), 0.45) }
        }
        let iris = figure("iris", R(-8, -8, 16, 16)) { ctx in
            fillCircle(ctx, .zero, 7, RGBA(0x3E9A3A))
            fillCircle(ctx, .zero, 5.6, RGBA(0x8EE05A))
            fillEllipse(ctx, R(-1.9, -5.4, 3.8, 10.8), dusk)
            fillCircle(ctx, P(-2.4, 2.8), 1.3, .white)
        }
        let socket = plainLayer()
        socket.position = P(-118.6, 119)
        Art.blink(eye, period: 6.3, phase: 0)
        Art.blink(iris, period: 6.3, phase: 0)
        QuackPose.loop(iris, "transform.translation.x", [-4.6, -4.6, 3.8, 3.8, 0, 4.8, -4.6], period: 9.7)
        socket.addSublayer(eye)
        socket.addSublayer(iris)
        box.addSublayer(socket)

        // ---------------- the walls in front of them, and the light spilling out ----------------
        box.addSublayer(sheet(scale, Light.near, .stone))
        if Light.lamp > 0.3 {
            for g in 0..<3 {
                let l = sheet(0.8, Tone.none, .glow(g))
                Art.flicker(l, period: CFTimeInterval(r.range(3, 5.4)), phase: r.unit(), low: 0.6)
                box.addSublayer(l)
            }
        }

        // ---------------- up the chimney ----------------
        let puff = Street.kept("house-puff", R(-10, -2, 20, 30), scale: scale, tone: Light.figure) { ctx in
            let g = CGMutablePath(), t = P(0, 24)
            g.addPath(Art.curve([P(-6, 15), P(-5, 22), P(0, 25), P(5, 22), P(6, 15), P(5, 9), P(1.6, 5), P(-2, 0), P(-1.6, 6), P(-5, 9)]))
            Art.stroke(ctx, g, RGBA(0x6A6490, 0.6), 0.8)
            Art.shade(ctx, g, RGBA(0xB8BCE8, 0.55), RGBA(0xFFFFFF, 0.95))
            Art.ghostFace(ctx, t, w: 12, h: 20, dusk, happy: true)
            for s: CGFloat in [-1, 1] { Art.fill(ctx, Art.curve([P(s * 5, 14), P(s * 9, 17), P(s * 8.6, 13.6), P(s * 5, 11.4)]), RGBA(0xFFFFFF, 0.9)) }
        }
        for (x, y, ph) in [(CGFloat(-59.6), CGFloat(154), CGFloat(0)), (61.6, 148, 0.55)] {
            let l = puff.layer(at: P(x, y)), period: CFTimeInterval = 13
            QuackPose.loop(l, "transform.translation.y", [0, 26, 58, 92, 92, 92], period: period, phase: ph, ease: false)
            QuackPose.loop(l, "transform.translation.x", [0, 9, -7, 12, 12, 12], period: period, phase: ph)
            QuackPose.loop(l, "opacity", [0, 0.95, 0.9, 0, 0, 0], period: period, phase: ph, ease: false)
            QuackPose.loop(l, "transform.rotation.z", [-0.16, 0.16, -0.16], period: 2.9, phase: ph)
            l.opacity = 0
            box.addSublayer(l)
        }

        // ---------------- bats, round and round the tower ----------------
        for i in 0..<7 {
            let ring = plainLayer(), n = 28, cw: CGFloat = i % 2 == 0 ? 1 : -1
            let c = i < 5 ? P(-118, 206 + CGFloat(i) * 11) : P(108, 196 + CGFloat(i - 5) * 9), rx = r.range(34, 58) * (i < 5 ? 1 : 0.7), ry = r.range(7, 12), tilt = r.range(-6, 6)
            let period = CFTimeInterval(r.range(5.4, 8.4)), off = Double(r.unit()) * period
            let at = (0...n).map { k -> CGPoint in let a = cw * CGFloat(k) / CGFloat(n) * 2 * .pi; return P(c.x + cos(a) * rx, c.y + sin(a) * ry + cos(a) * tilt) }
            let p = CAKeyframeAnimation(keyPath: "position")
            p.values = at.map { NSValue(point: $0) }
            p.duration = period
            p.repeatCount = .infinity
            p.timeOffset = off
            ring.position = at[0]
            ring.add(p, forKey: "round")
            // on the far side of the tower they are behind it
            let hide = CAKeyframeAnimation(keyPath: "opacity")
            hide.values = (0..<n).map { k -> NSNumber in let a = cw * (CGFloat(k) + 0.5) / CGFloat(n) * 2 * .pi; return NSNumber(value: sin(a) > 0 && abs(cos(a) * rx) < (i < 5 ? 22 : 13) ? 0.0 : 1.0) }
            hide.keyTimes = (0...n).map { NSNumber(value: Double($0) / Double(n)) }
            hide.calculationMode = .discrete
            hide.duration = period
            hide.repeatCount = .infinity
            hide.timeOffset = off
            ring.add(hide, forKey: "hide")
            ring.addSublayer(Art.flyingBat(.zero, r.range(7.5, 11), scale: scale, rng: &r))
            box.addSublayer(ring)
        }
        return box
    }

    /// Mist about the foot of things: a few wide soft banks, sliding to and fro.
    static func mist(at x: CGFloat, width w: CGFloat, y: CGFloat, count: Int, rng r: inout RNG) -> Placed {
        let bmp = ArtCache.bitmap("halloween-mist-\(Env.daypart)") {
            makeBitmap(220, 40, scale: 0.8) { ctx in
                let c = Light.hazeNear.mix(.white, 0.45)
                for i in 0..<9 { drawPool(ctx, at: P(30 + CGFloat(i) * 20, 15 + 6 * hash01(i, 9)), rx: 30, ry: 11 + 4 * hash01(i, 10), color: c, alpha: 0.3) }
            }
        }
        return (0..<count).map { i in
            let l = imageLayer(bmp, origin: P(x + w * (CGFloat(i) + 0.5) / CGFloat(count) - 110, y + r.range(-4, 5)))
            QuackPose.loop(l, "transform.translation.x", [-34, 34, -34], period: CFTimeInterval(r.range(17, 29)), phase: r.unit())
            l.opacity = Env.isDay ? 0.5 : 0.8
            return (2, l)
        }
    }

    // MARK: - On the route

    static func segment(_ plan: StreetPlan) {
        let s = plan.scale
        plan.addGap(16)
        // the way in, past the neighbours
        plan.add { r, x in
            let w: CGFloat = 130
            var layers = hill(at: x, px: 0, width: w, scale: s)
            layers += StreetPlan.remap(Street.gnarled(at: P(x + 58, groundY(58)), height: 150, grand: false, lit: false, scale: s, rng: &r))
            layers += StreetPlan.remap(Street.graves(at: P(x + 34, groundY(34) - 3), count: 1, k: 0.66, scale: s, rng: &r))
            layers += StreetPlan.remap(Street.graves(at: P(x + 92, groundY(92) - 5), count: 1, k: 0.74, scale: s, rng: &r))
            layers += railings(at: x, width: w, scale: s, seed: 21)
            layers += mist(at: x, width: w, y: 2, count: 1, rng: &r)
            return StreetPlan.item(layers, x: x, width: w)
        }
        // the castle
        plan.add { [unowned plan] r, x in
            let w: CGFloat = 384, from: CGFloat = 130, mid = x + gate - from
            plan.mark(.place(place), x: mid)
            var layers = hill(at: x, px: from, width: w, scale: s)
            if Light.lamp > 0.3 {
                layers.append((0, Street.glow(P(mid, 130), 250, RGBA(0xA24DFF), 0.3, squash: 0.8)))
            }
            let c = castleLayer(scale: s, rng: &r)
            c.position = P(mid - halfW, crown + 1)
            layers.append((1, c))
            layers += sign(at: P(mid - 92, 8), scale: s).map { ($0.plane, $0.layer) }
            layers += StreetPlan.remap(Street.graves(at: P(mid + 84, 15), count: 2, k: 0.62, scale: s, rng: &r))
            layers += StreetPlan.remap(Street.hand(at: P(mid + 128, 10), coffee: true, scale: s, rng: &r))
            let steps: [(CGFloat, CGFloat, CGFloat)] = [(-23, 25, 9), (22, 25, 9), (-27, 15, 12), (28, 15, 12), (-32, 3, 15.5), (32, 3, 15.5)]
            let first = r.int(0, 9)
            layers += StreetPlan.remap(Street.jacks(steps.enumerated().map { Street.Jack(x: $1.0, y: $1.1, w: $1.2, face: (first + $0 * 3) % Art.faces, lean: $1.0 < 0 ? -1 : 1) }, at: P(mid, 0), scale: s, rng: &r))
            layers += railings(at: x, width: mid - 54 - x, scale: s, seed: 22)
            layers += railings(at: mid + 54, width: x + w - mid - 54, scale: s, seed: 23)
            layers += gateway(at: mid, scale: s, rng: &r)
            layers += mist(at: x, width: w, y: 10, count: 3, rng: &r)
            return StreetPlan.item(layers, x: x, width: w)
        }
        // and the way out
        plan.add { r, x in
            let w: CGFloat = 126, from: CGFloat = 514
            var layers = hill(at: x, px: from, width: w, scale: s)
            layers += StreetPlan.remap(Street.gnarled(at: P(x + 66, groundY(from + 66)), height: 182, grand: true, lit: false, scale: s, rng: &r))
            layers += StreetPlan.remap(Street.graves(at: P(x + 24, groundY(from + 24) - 6), count: 1, k: 0.7, scale: s, rng: &r))
            layers += StreetPlan.remap(Street.graves(at: P(x + 106, groundY(from + 106) - 3), count: 1, k: 0.62, scale: s, rng: &r))
            layers += railings(at: x, width: w, scale: s, seed: 24)
            layers += mist(at: x, width: w, y: 2, count: 1, rng: &r)
            return StreetPlan.item(layers, x: x, width: w)
        }
        plan.addGap(16)
    }
}
