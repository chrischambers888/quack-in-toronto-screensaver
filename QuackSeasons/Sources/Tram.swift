import AppKit
import QuartzCore
import CoreText

/// A red-and-white streetcar, strung with lights when there is something to celebrate.
enum TramArt {

    static let length: CGFloat = 276
    static let routes = ["504 KING", "501 QUEEN", "510 SPADINA", "506 CARLTON", "505 DUNDAS", "509 HARBOURFRONT"]

    /// The returned layer's origin is its bottom-left; the car body starts 40 units in.
    static func streetcar(westbound: Bool, scale: CGFloat, rng: inout RNG) -> CALayer {
        var r = rng.fork()
        let L = length, pad: CGFloat = 40, H: CGFloat = 66
        func sun(_ night: UInt32, _ day: UInt32) -> RGBA { Daylit.near(RGBA(night), RGBA(day)) }
        let red = sun(0xD6202C, 0xCE2230), white = sun(0xF2F2F4, 0xF4F3EE), black = sun(0x101018, 0x23262E)
        let route = r.pick(routes)
        // Drawn heading west (nose at x = 0) and mirrored for eastbound; lettering is put back the right way round.
        func mx(_ x: CGFloat) -> CGFloat { westbound ? x : L - x }
        let fx = FX()
        fx.offset = P(pad, 0)
        let bmp = makeBitmap(L + 2 * pad, H, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: 0)
            ctx.saveGState()
            if !westbound {
                ctx.translateBy(x: L, y: 0)
                ctx.scaleBy(x: -1, y: 1)
            }
            // light on the snow: the headlamp ahead, the windows alongside
            drawPool(ctx, at: P(-14, 5), rx: 40, ry: 7, color: RGBA(0xFFF2D0), alpha: 0.6)
            drawPool(ctx, at: P(L / 2, 3), rx: L * 0.55, ry: 8, color: RGBA(0xFFD9A0), alpha: 0.32)

            // bogies
            for bx: CGFloat in [26, 82, 138, 194, 250] {
                fillRound(ctx, R(bx - 15, 2.5, 30, 6), 2, RGBA(0x0A0A10))
                for wx: CGFloat in [-8, 8] {
                    fillCircle(ctx, P(bx + wx, 4.2), 3.6, RGBA(0x1A1A22))
                    fillCircle(ctx, P(bx + wx, 4.2), 1.4, sun(0x5A6072, 0x8A9098))
                }
            }

            // the body: a rounded nose, five sections
            let body = CGMutablePath()
            body.move(to: P(9, 6))
            body.addLine(to: P(L - 4, 6))
            body.addQuadCurve(to: P(L - 1, 10), control: P(L - 1, 6))
            body.addLine(to: P(L - 1, 33))
            body.addQuadCurve(to: P(L - 6, 37.5), control: P(L - 1, 37.5))
            body.addLine(to: P(22, 37.5))
            body.addQuadCurve(to: P(1, 16), control: P(5, 36))
            body.addQuadCurve(to: P(9, 6), control: P(0.5, 7))
            body.closeSubpath()
            ctx.saveGState()
            ctx.addPath(body)
            ctx.clip()
            fillRect(ctx, R(0, 6, L, 9), red)                                    // skirt
            fillRect(ctx, R(0, 6, L, 2.2), red.scaled(0.72))
            fillRect(ctx, R(0, 15, L, 2.4), white)
            fillRect(ctx, R(0, 17.4, L, 13.2), black)                            // the glazing band
            fillRect(ctx, R(0, 30.6, L, 5), red)
            fillRect(ctx, R(0, 35.6, L, 2), sun(0x8A93A8, 0xB2B8BC))

            // windows and doors: lit up inside, or tinted glass with the sun on it
            let glazing = Env.isDay ? [(0, sun(0xFFD890, 0x59707F)), (1, sun(0xFFF0CC, 0x9DBBCC))] as [(CGFloat, RGBA)] : [(0, RGBA(0xFFD890)), (1, RGBA(0xFFF0CC))]
            let section = (L - 24) / 5
            for s in 0..<5 {
                let sx = 20 + CGFloat(s) * section
                let hasDoor = s != 2
                let doorX = sx + section * 0.36
                let spans: [(CGFloat, CGFloat)] = hasDoor ? [(sx + 2, doorX - 2), (doorX + 13, sx + section - 3)] : [(sx + 2, sx + section - 3)]
                for (a, b) in spans where b - a > 4 {
                    let win = R(a, 19, b - a, 10.6)
                    vGradient(ctx, win, glazing)
                    var px = a + r.range(2, 5)
                    while px < b - 2 {                                           // riders
                        if r.chance(0.6) { ShopArt.person(ctx, P(px, 18.4), r.range(8.4, 10), RGBA(0x2A1A18, 0.78)) }
                        px += r.range(5, 8)
                    }
                    Daylit.shine(ctx, win, seed: a, strength: 1.5)
                    fillRect(ctx, R(win.midX - 0.4, win.minY, 0.8, win.height), black)
                }
                if hasDoor {
                    let door = R(doorX, 8, 11, 22)
                    fillRect(ctx, door.insetBy(dx: -0.8, dy: 0), black)
                    vGradient(ctx, door.insetBy(dx: 0.6, dy: 1), Env.isDay ? glazing : [(0, RGBA(0xFFCB78)), (1, RGBA(0xFFEBC0))])
                    Daylit.shine(ctx, door.insetBy(dx: 0.6, dy: 1), seed: doorX, strength: 1.3)
                    fillRect(ctx, R(door.midX - 0.45, door.minY, 0.9, door.height), black)
                }
                if s > 0 {                                                       // the bellows between sections
                    fillRect(ctx, R(sx - 2.2, 6, 4.4, 31.5), RGBA(0x16161E))
                    for k in 0..<4 { fillRect(ctx, R(sx - 2.2 + CGFloat(k) * 1.1, 6, 0.35, 31.5), RGBA(0x3A3E4C)) }
                }
            }
            // the cab
            fillPoly(ctx, [P(3.4, 17.4), P(18, 17.4), P(18, 31), P(11, 31)], sun(0x1C2C50, 0x4E6C84))
            fillPoly(ctx, [P(5, 18.6), P(12, 18.6), P(12.6, 29), P(10.4, 29)], RGBA(0x9CC0F0, 0.35))
            ctx.restoreGState()
            ctx.addPath(body)
            ctx.setStrokeColor(RGBA(0x06060C, 0.7).cg)
            ctx.setLineWidth(0.7)
            ctx.strokePath()

            // lamps
            drawGlow(ctx, at: P(2.4, 11.4), radius: 26, color: RGBA(0xFFF6DC), alpha: 0.85)
            fillCircle(ctx, P(3.2, 11.4), 1.6, RGBA(0xFFFDF2))
            drawGlow(ctx, at: P(L - 1.6, 11.4), radius: 9, color: RGBA(0xFF2A2A), alpha: 0.8)
            fillCircle(ctx, P(L - 1.8, 11.4), 1.1, RGBA(0xFF7060))

            // pantograph
            let px0 = L * 0.56
            ctx.setLineJoin(.round)
            strokeLine(ctx, [P(px0 + 12, 38), P(px0 - 2, 49), P(px0 + 10, 60)], RGBA(0x15161E), 0.9)
            strokeLine(ctx, [P(px0 + 3, 60), P(px0 + 17, 60)], RGBA(0x15161E), 1.3)
            fillRect(ctx, R(px0 + 4, 37.5, 18, 2.4), RGBA(0x3A3E4C))

            // snow on the roof, a wreath on the nose
            drawSnow(ctx, along: [P(24, 37.5), P(L - 8, 37.5)], thick: 2.8, color: RGBA(0xDCE6FB), seed: r.next(), highlight: true)
            var wr = RNG(61)
            StreetArt.wreath(ctx, at: P(4.6, 21), radius: 4.4, rng: &wr)
            ctx.restoreGState()

            // lights strung along the roof line
            var bx: CGFloat = Env.dressing.lights.strings > 0.5 ? 26 : L
            var i = 0
            while bx < L - 8 {
                let p = P(mx(bx), 36.4 - 1.4 * abs(sin(bx * 0.19)))
                fillCircle(ctx, p, 0.9, FX.festive[i % FX.festive.count].with(0.5))
                fx.bulb(p, FX.festive[i % FX.festive.count], rad: 1.0)
                bx += 5.2
                i += 1
            }

            // destination sign and fleet number, the right way round
            let signC = P(mx(40), 33.2)
            fillRound(ctx, R(signC.x - 20, signC.y - 2.5, 40, 5), 1, RGBA(0x08080C))
            drawLitLabel(ctx, route, font: fittedFont("HelveticaNeue-Bold", route, maxWidth: 37, maxSize: 4.4), center: signC,
                         color: RGBA(0xFFB02A), blur: 1.6 * scale, core: 0.5, tone: Light.near)
            drawLabel(ctx, "TTC", font: makeFont("HelveticaNeue-Bold", 4.6), center: P(mx(L - 13), 11), color: white)
            drawLabel(ctx, String(4400 + Int(r.next() % 200)), font: makeFont("HelveticaNeue-Bold", 3.4), center: P(mx(L - 46), 11), color: white.with(0.85))
        }
        return fx.finish(bmp, scale: scale, rng: &r, pattern: 3)
    }
}
