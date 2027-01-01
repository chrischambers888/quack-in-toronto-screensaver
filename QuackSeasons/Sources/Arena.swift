import AppKit
import QuartzCore
import CoreText

/// Scotiabank Arena on Bay Street: the limestone walls of the old Postal Delivery Building,
/// with a hall of glass and a long curved roof rising behind them.
enum ArenaArt {

    static let snow = ShopArt.snow

    /// The colour of something by night, and what it is made of by day.
    private static func sun(_ night: UInt32, _ day: UInt32) -> RGBA { Daylit.near(RGBA(night), RGBA(day)) }

    static func scotiabankArena(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let W: CGFloat = 440, padX: CGFloat = 20, apron = ShopArt.apron
        let cx = W / 2
        let baseH: CGFloat = 86, glassH: CGFloat = 60, inset: CGFloat = 22, rise: CGFloat = 40
        let hallTop = baseH + glassH
        let stoneC = sun(0x7A7484, 0xCDC2AE), lamplight = 1 - Daylit.amount
        let entrance: CGFloat = 64                    // half-width of the entrance bay
        let board = R(cx - 54, 43, 108, 34)

        func roofArc(_ lift: CGFloat = 0) -> [CGPoint] {
            var pts: [CGPoint] = []
            let x0 = inset - 6, x1 = W - inset + 6
            for i in 0...40 {
                let t = CGFloat(i) / 40
                pts.append(P(lerp(x0, x1, t), hallTop + lift + rise * sin(.pi * t)))
            }
            return pts
        }

        let fx = FX()
        fx.offset = P(padX, apron)
        let bmp = makeBitmap(W + 2 * padX, apron + hallTop + rise + 64, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: padX, y: apron)

            // ---------------- the glass hall and its roof ----------------
            let arc = roofArc()
            clipped(ctx, to: [P(inset - 6, hallTop - 2)] + arc + [P(W - inset + 6, hallTop - 2)]) {
                vGradient(ctx, R(0, hallTop - 2, W, rise + 2), [(0, sun(0x46527F, 0xA9B3BC)), (1, sun(0x93A0CE, 0xDFE4E8))])
                ctx.setFillColor(RGBA(0x0A1030, lerp(0.12, 0.22, lamplight)).cg)
                var x: CGFloat = inset
                while x < W - inset {                                             // standing seams
                    ctx.fill(R(x, hallTop, 0.7, rise))
                    x += 9
                }
            }
            drawSnow(ctx, along: arc, thick: 5.6, color: snow, seed: r.next(), highlight: true)

            let hall = R(inset, baseH - 2, W - 2 * inset, glassH + 2)
            vGradient(ctx, hall, [(0, sun(0x2E78A8, 0x577F98)), (0.6, sun(0x1E4E86, 0x79A6C2)), (1, sun(0x153664, 0xA9CCE0))])
            for i in 0..<7 {                                                      // the concourse lit up inside
                drawPool(ctx, at: P(hall.minX + hall.width * (CGFloat(i) + 0.5) / 7, baseH + 10), rx: 38, ry: 30, color: RGBA(0xBFE4FF), alpha: 0.30)
            }
            let bay: CGFloat = 9.9
            var gx = hall.minX
            var col = 0
            while gx < hall.maxX - 1 {
                for row in 0..<3 where r.chance(0.3) {
                    fillRect(ctx, R(gx + 0.6, baseH + CGFloat(row) * glassH / 3 + 0.6, bay - 1.2, glassH / 3 - 1.2), RGBA(0xDCF0FF, r.range(0.10, 0.34)))
                }
                fillRect(ctx, R(gx, baseH, 0.8, glassH), RGBA(0x0A1838, 0.8))
                if col % 4 == 0 {                                                 // cross-bracing
                    strokeLine(ctx, [P(gx, baseH), P(gx + bay * 4, hallTop)], RGBA(0x0A1838, 0.4), 0.8)
                    strokeLine(ctx, [P(gx, hallTop), P(gx + bay * 4, baseH)], RGBA(0x0A1838, 0.4), 0.8)
                }
                gx += bay
                col += 1
            }
            for k in 1..<3 { fillRect(ctx, R(hall.minX, baseH + CGFloat(k) * glassH / 3, hall.width, 0.8), RGBA(0x0A1838, 0.8)) }
            if Env.isDay {                                                        // the sky and the towers over the road, in the glass
                clipped(ctx, to: [P(hall.minX, hall.minY), P(hall.maxX, hall.minY), P(hall.maxX, hallTop), P(hall.minX, hallTop)]) {
                    for i in 0..<9 {
                        let tx = hall.minX + hall.width * (CGFloat(i) + 0.9 * hash01(i, 71)) / 9
                        fillRect(ctx, R(tx, baseH, 14 + 18 * hash01(i, 72), glassH * (0.3 + 0.5 * hash01(i, 73))), RGBA(0x1E3A54, 0.13))
                        let gx = hall.minX + hall.width * (CGFloat(i) + 0.9 * hash01(i, 74)) / 9, gw = 5 + 16 * hash01(i, 75)
                        fillPoly(ctx, [P(gx, baseH), P(gx + gw, baseH), P(gx + gw + 34, hallTop), P(gx + 34, hallTop)], RGBA(0xF4FAFF, 0.12))
                    }
                }
            }
            fillRect(ctx, R(inset - 6, hallTop - 2.4, W - 2 * inset + 12, 3.2), sun(0xAEBBE4, 0xE6E8E8))

            // the name, in lights
            let font = fittedFont("HelveticaNeue-Bold", "SCOTIABANK ARENA", maxWidth: hall.width - 60, maxSize: 26, kern: 2)
            fillRect(ctx, R(cx - 152, baseH + 20, 304, 28), Env.isDay ? sun(0xFFFFFF, 0xF3F3EF).with(0.94) : RGBA(0x061230, 0.62))
            drawLitLabel(ctx, "SCOTIABANK ARENA", font: font, center: P(cx, baseH + 34), color: Env.isDay ? RGBA(0xD21F2C) : RGBA(0xFF2A3A), blur: 7 * scale, core: 0.8, kern: 2, tone: Light.near)

            // ---------------- the limestone base ----------------
            vGradient(ctx, R(0, 0, W, baseH), [(0, stoneC.mix(RGBA(0xFFC078), 0.42 * lamplight)), (0.45, stoneC), (1, stoneC.scaled(lerp(0.97, 0.8, lamplight)))])
            fillRect(ctx, R(0, 0, W, 7), stoneC.scaled(0.7))
            if Env.isDay {                                                        // courses of stone
                ctx.setFillColor(RGBA(0x3A2A18, 0.10).cg)
                for row in 1..<11 { ctx.fill(R(0, 7 + CGFloat(row) * 7.4, W, 0.5)) }
            }
            fillRect(ctx, R(0, 0, 2.2, baseH), RGBA(0xAAB8FF, 0.12))
            fillRect(ctx, R(W - 3.4, 0, 3.4, baseH), RGBA(0x000008, 0.28))
            let pitch: CGFloat = 27.5
            var bx: CGFloat = 9
            var k = 0
            while bx + 20 < W - 6 {
                let inEntrance = bx + 20 > cx - entrance && bx < cx + entrance
                if !inEntrance {
                    let win = R(bx + 3, 15, 14.5, 52)
                    drawGlow(ctx, at: P(win.midX, win.midY), radius: 34, color: RGBA(0xFFDFA8), alpha: 0.16)
                    if Env.isDay { Daylit.pane(ctx, win, night: RGBA(0x2A3A56), seed: win.minX) }
                    else { vGradient(ctx, win, [(0, RGBA(0xFFD890)), (0.6, RGBA(0xF4E6C8)), (1, RGBA(0xCFE2FF))]) }
                    ctx.setFillColor(sun(0x2A2630, 0x4A4E54).cg)
                    ctx.fill(R(win.midX - 0.45, win.minY, 0.9, win.height))
                    for f: CGFloat in [0.25, 0.5, 0.75] { ctx.fill(R(win.minX, win.minY + win.height * f, win.width, 0.8)) }
                    fillRect(ctx, R(win.minX - 0.8, win.minY - 2.2, win.width + 1.6, 1.8), stoneC.scaled(1.15))
                    drawSnow(ctx, along: [P(win.minX - 1, win.minY - 0.4), P(win.maxX + 1, win.minY - 0.4)], thick: 2.2, color: snow, seed: r.next())
                    fillRect(ctx, R(win.minX + 1, 70.5, win.width - 2, 6), stoneC.scaled(0.76))        // carved panel
                    fillRect(ctx, R(win.minX + 2.2, 72, win.width - 4.4, 3), stoneC.scaled(0.92))
                    drawPool(ctx, at: P(win.midX, -3), rx: 15, ry: 12, color: RGBA(0xFFD9A0), alpha: 0.4)
                }
                // pilaster, with a banner on every other one
                let px = bx - 5.6
                if px > 2 && !(px + 4 > cx - entrance && px < cx + entrance) {
                    fillRect(ctx, R(px, 7, 5, baseH - 14), stoneC.scaled(1.14))
                    fillRect(ctx, R(px + 3.6, 7, 1.4, baseH - 14), RGBA(0x000008, 0.2))
                    if k % 2 == 1 {
                        let c = (k / 2) % 2 == 0 ? RGBA(0x1B4FB0) : RGBA(0xB81E2C)
                        fillRect(ctx, R(px - 0.8, 24, 6.6, 36), c)
                        fillPoly(ctx, [P(px - 0.8, 24), P(px + 2.5, 27.4), P(px + 5.8, 24)], stoneC.scaled(1.14))
                        Env.dressing.motif(ctx, P(px + 2.5, 44), 2.4, RGBA(0xFFFFFF, 0.95))
                        Env.dressing.motif(ctx, P(px + 2.5, 53), 1.5, RGBA(0xFFFFFF, 0.8))
                        Env.dressing.motif(ctx, P(px + 2.5, 35), 1.5, RGBA(0xFFFFFF, 0.8))
                    }
                }
                bx += pitch
                k += 1
            }
            // cornice
            fillRect(ctx, R(-2, baseH - 6, W + 4, 6), stoneC.scaled(1.2))
            fillRect(ctx, R(-2, baseH - 7.4, W + 4, 1.4), stoneC.scaled(0.7))
            drawSnow(ctx, along: [P(-3, baseH), P(W + 3, baseH)], thick: 5, color: snow, seed: r.next(), highlight: true)

            // ---------------- the entrance ----------------
            drawPool(ctx, at: P(cx, -4), rx: 96, ry: 24, color: RGBA(0xFFE2B0), alpha: 0.7)
            fillRect(ctx, R(cx - entrance, 7, entrance * 2, baseH - 13), stoneC.scaled(0.62))
            let doors = R(cx - 52, 0, 104, 31)
            vGradient(ctx, doors, Env.isDay ? [(0, sun(0xFFD488, 0x8A9294)), (0.5, sun(0xFFF0CC, 0xB4BEC2)), (1, sun(0xFFE0A8, 0x93A8B6))]
                                          : [(0, RGBA(0xFFD488)), (0.5, RGBA(0xFFF0CC)), (1, RGBA(0xFFE0A8))])
            ctx.setFillColor(RGBA(0x16161E).cg)
            var dx = doors.minX
            while dx <= doors.maxX + 0.1 {
                ctx.fill(R(dx - 0.6, 0, 1.2, 31))
                dx += 13
            }
            ctx.fill(R(doors.minX, 22, doors.width, 1))
            for i in 0..<6 {                                                      // people in the lobby
                ShopArt.person(ctx, P(doors.minX + 9 + CGFloat(i) * 17.4 + r.range(-3, 3), 1), r.range(13, 17), RGBA(0x2A1A14, 0.55))
            }
            Daylit.shine(ctx, doors, seed: 7)
            let canopy = R(cx - 62, 32, 124, 6.5)
            fillRect(ctx, canopy, RGBA(0x15161E))
            fillRect(ctx, R(canopy.minX, canopy.maxY - 1, canopy.width, 1), RGBA(0x5A6072))
            drawSnow(ctx, along: [P(canopy.minX - 1, canopy.maxY), P(canopy.maxX + 1, canopy.maxY)], thick: 3.4, color: snow, seed: r.next(), highlight: true)
            var mx = canopy.minX + 2.5
            while mx < canopy.maxX - 1 {                                          // marquee lamps
                fx.bulb(P(mx, canopy.minY + 0.6), RGBA(0xFFE9B0), rad: 0.95)
                mx += 4.2
            }
            fillRect(ctx, board.insetBy(dx: -2, dy: -2), RGBA(0x0C0E18))
            fillRect(ctx, board, RGBA(0x08102C))
            drawGlow(ctx, at: P(board.midX, board.midY), radius: 80, color: RGBA(0x4A90FF), alpha: 0.2)

            // ---------------- dressed for the season ----------------
            var wr = RNG(53)
            for sx: CGFloat in [-1, 1] {
                let wc = P(cx + sx * (entrance + 22), 50)
                drawGlow(ctx, at: wc, radius: 30, color: RGBA(0xFFE2B0), alpha: 0.2)
                StreetArt.wreath(ctx, at: wc, radius: 13.5, rng: &wr)
            }
            fx.string(ctx, [P(0, baseH - 8.6), P(cx - entrance, baseH - 8.6)], sag: 3.2, spacing: 4.6, span: 27.5, colors: FX.warmWhite, rad: 0.95)
            fx.string(ctx, [P(cx + entrance, baseH - 8.6), P(W, baseH - 8.6)], sag: 3.2, spacing: 4.6, span: 27.5, colors: FX.warmWhite, rad: 0.95)
            fx.string(ctx, [P(cx - entrance, baseH - 9), P(cx + entrance, baseH - 9)], sag: 2.6, spacing: 4, span: 32, colors: FX.pair, rad: 0.95,
                      wire: FX.garland, wireWidth: FX.garlandWidth(2.4))
            var fxp: CGFloat = 22
            while fxp < W - 10 {
                if fxp < cx - entrance - 6 || fxp > cx + entrance + 6 {
                    let at = P(fxp + 0.4, -0.8), h = r.range(17, 23)
                    Env.dressing.pot(ctx, at, height: h, fx: fx, rng: &r)
                }
                fxp += pitch * 2
            }

            ctx.saveGState()
            ctx.translateBy(x: cx, y: 0)
            fx.offset = P(padX + cx, apron)
            Env.dressing.arenaFront(ctx, fx: fx, rng: &r)
            fx.offset = P(padX, apron)
            ctx.restoreGState()

            // flags on the roof
            for fxq: CGFloat in [inset + 26, W - inset - 44] {
                let fy = hallTop + rise * sin(.pi * (fxq - inset + 6) / (W - 2 * inset + 12))
                strokeLine(ctx, [P(fxq, fy), P(fxq, fy + 36)], RGBA(0x9AA6D0), 1.0)
                let flagRed = sun(0xD8242F, 0xD21F2C)
                fillRect(ctx, R(fxq + 0.8, fy + 23, 22, 12), RGBA(0xF2F2F2))
                fillRect(ctx, R(fxq + 0.8, fy + 23, 5.5, 12), flagRed)
                fillRect(ctx, R(fxq + 17.3, fy + 23, 5.5, 12), flagRed)
                fillPoly(ctx, mapleLeaf(P(fxq + 11.8, fy + 24.6), 8.8), flagRed)
            }
        }

        // The video board over the doors, changing its message every few seconds.
        func message(_ top: String, _ bottom: String, _ c0: RGBA, _ c1: RGBA, _ ink: RGBA) -> CALayer {
            let b = makeBitmap(board.width, board.height, scale: scale) { ctx in
                let rc = R(0, 0, board.width, board.height)
                vGradient(ctx, rc, [(0, c0), (1, c1)])
                for _ in 0..<(top == "LEST WE FORGET" ? 0 : 9) {                    // 11 November's is left plain
                    Env.dressing.motif(ctx, P(r.range(4, board.width - 4), r.range(3, board.height - 3)), r.range(1.6, 3.4), RGBA(0xFFFFFF, r.range(0.25, 0.6)))
                }
                let f1 = fittedFont("AvenirNextCondensed-Heavy", top, maxWidth: board.width - 14, maxSize: 15, kern: 0.8)
                let f2 = fittedFont("AvenirNextCondensed-Heavy", bottom, maxWidth: board.width - 22, maxSize: 11, kern: 1.2)
                drawLabel(ctx, top, font: f1, center: P(board.width / 2, board.height * 0.64), color: ink, kern: 0.8)
                drawLabel(ctx, bottom, font: f2, center: P(board.width / 2, board.height * 0.25), color: ink.with(0.9), kern: 1.2)
                ctx.setFillColor(RGBA(0x000010, 0.16).cg)                          // the grid of the LED panel
                var y: CGFloat = 0
                while y < board.height {
                    ctx.fill(R(0, y, board.width, 0.3))
                    y += 1.2
                }
            }
            return imageLayer(b, origin: board.origin)
        }
        var shows = Env.dressing.boards.map { message($0.top, $0.bottom, $0.low, $0.high, $0.ink) }
        shows.append(message("WORD OF THE DAY", WordOfTheDay.today.word.uppercased(), RGBA(0x0A3A3E), RGBA(0x15686A), RGBA(0xFFF4D0)))
        for l in shows { fx.overlay(l) }
        cycleFade(shows, hold: 7, fade: 0.9, phase: r.unit())
        var out = ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r, pattern: 0), width: W, padX: padX)
        out.doors = [cx]
        return out
    }
}
