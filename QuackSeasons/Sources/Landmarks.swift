import AppKit
import QuartzCore
import CoreText

/// The skyline everyone recognises. All of it is drawn at one scale (`Layout.metre` units per
/// real metre) and stands on `Layout.landmarkGround`; walls carry on down to the bottom of the
/// canvas, where nearer rows of buildings hide them.
enum Landmarks {

    static let G = Layout.landmarkGround
    static func m(_ metres: CGFloat) -> CGFloat { metres * Layout.metre }

    static let snow = RGBA(0x8FA6DA)
    static let gain: CGFloat = 0.88
    /// Light seen through a kilometre of snowy air.
    static func lc(_ c: RGBA) -> RGBA { c.mix(DepthStyle.haze, 0.22 * (1 - Daylit.amount)) }

    /// The colour of something by night, and what it is really made of by day, seen through a little air.
    static func sun(_ night: RGBA, _ day: UInt32) -> RGBA { Daylit.skyline(night, RGBA(day).mix(RGBA(0xB4CFE6), 0.10)) }
    static func sun(_ night: UInt32, _ day: UInt32) -> RGBA { sun(RGBA(night), day) }
    /// How much a shadow or a wash meant for the night counts for now.
    static var nightly: CGFloat { 1 - Daylit.amount }

    struct Grid {
        var ww: CGFloat = 2.4, wh: CGFloat = 3.1, gx: CGFloat = 1.5, gy: CGFloat = 1.7
        var lit: CGFloat = 0.3
        var floors = true               // whole floors lit or dark, like an office
        var palette: [RGBA] = BuildingArt.warm
        var glass: RGBA? = nil          // colour of an unlit pane, if panes are drawn at all
        var haze: CGFloat = 0.22        // how far the light is pulled toward the colour of the air
        var gain: CGFloat = 0.88
        var glow: CGFloat = 0           // halo round each lit pane (nearer buildings only)
        var sky: CGFloat = 0.8          // how much of the sky is in the unlit panes by day
    }

    /// Fills `rect` with windows. Returns the dark ones, so a few can be switched on later.
    @discardableResult
    static func windows(_ ctx: CGContext, _ rect: CGRect, _ g: Grid, rng r: inout RNG) -> [CGRect] {
        let cols = Int(((rect.width - 1 + g.gx) / (g.ww + g.gx)).rounded(.down))
        let rows = Int(((rect.height - 1 + g.gy) / (g.wh + g.gy)).rounded(.down))
        guard cols > 0, rows > 0 else { return [] }
        let used = CGFloat(cols) * (g.ww + g.gx) - g.gx
        let x0 = rect.minX + (rect.width - used) / 2
        var dark: [CGRect] = []
        var lit: [(CGRect, RGBA)] = []
        for row in 0..<rows {
            let y = rect.maxY - 1 - g.wh - CGFloat(row) * (g.wh + g.gy)
            let lit0 = g.lit * Light.lit
            let rowP: CGFloat = g.floors ? (r.chance(lit0 * 1.2) ? r.range(0.55, 0.95) : 0.04 * Light.lit) : lit0
            for col in 0..<cols {
                let rc = CGRect(x: x0 + CGFloat(col) * (g.ww + g.gx), y: y, width: g.ww, height: g.wh)
                if r.chance(rowP) { lit.append((rc, r.pick(g.palette))) } else { dark.append(rc) }
            }
        }
        if let glass = g.glass {
            ctx.setFillColor(glass.cg)
            ctx.fill(dark)
            Daylit.sky(ctx, in: dark, of: rect, strength: g.sky, seed: rect.width + rect.height * 0.1)
        }
        for (rc, c) in lit {
            let k = c.mix(DepthStyle.haze, g.haze)
            let a = r.range(0.55, 1) * g.gain
            if g.glow > 0 { drawGlow(ctx, at: P(rc.midX, rc.midY), radius: max(rc.width, rc.height) * 1.9, color: k, alpha: a * g.glow) }
            ctx.setFillColor((Env.isDay ? RGBA(0xFFEFCC, a * 0.42) : k.with(a)).cg)
            ctx.fill(rc)
        }
        return dark
    }

    /// A plain wall, lit a little from the street and darker toward the top.
    static func shaft(_ ctx: CGContext, _ rect: CGRect, _ wall: RGBA) {
        vGradient(ctx, rect, [(0, wall.mix(RGBA(0x6A5A8E), 0.2 * nightly)), (0.5, wall), (1, wall.scaled(lerp(1, 0.86, nightly)))])
        fillRect(ctx, R(rect.minX, rect.minY, 1.2, rect.height), Env.isDay ? RGBA(0xFFFFFF, 0.2) : RGBA(0xAAB8FF, 0.08))
        fillRect(ctx, R(rect.maxX - 1.6, rect.minY, 1.6, rect.height), RGBA(0x000008, 0.26))
    }

    static func roofSnow(_ ctx: CGContext, _ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, rng r: inout RNG, thick: CGFloat = 2.2) {
        drawSnow(ctx, along: [P(x0 - 0.8, y), P(x1 + 0.8, y)], thick: thick, color: snow, seed: r.next())
    }

    /// An illuminated logo plate at the top of a tower.
    static func plateSign(_ ctx: CGContext, _ s: String, center: CGPoint, size: CGFloat, plate: RGBA, ink: RGBA, glow: RGBA) {
        let f = makeFont("HelveticaNeue-Bold", size)
        let w = textWidth(s, f)
        fillRect(ctx, R(center.x - w / 2 - 1.8, center.y - size * 0.66, w + 3.6, size * 1.32), Daylit.skyline(plate, plate))
        drawGlow(ctx, at: center, radius: max(w, size) * 1.1, color: glow, alpha: 0.42)
        drawLabel(ctx, s, font: f, center: center, color: ink)
    }

    private static func canvas(_ w: CGFloat, _ h: CGFloat, extra: CGFloat = 40, pad: CGFloat = 6, scale: CGFloat, fx: FX,
                               _ draw: (CGContext) -> Void) -> Bitmap {
        fx.offset = P(pad, 0)
        return makeBitmap(w + 2 * pad, G + h + extra, scale: scale, tone: Light.skyline) { ctx in
            ctx.translateBy(x: pad, y: 0)
            draw(ctx)
        }
    }

    private static func switchSome(_ dark: [CGRect], _ n: Int, _ palette: [RGBA], fx: FX, rng r: inout RNG) {
        guard !dark.isEmpty else { return }
        for _ in 0..<n { fx.toggle(r.pick(dark), lc(r.pick(palette)).with(0.8)) }
    }

    // MARK: - CN Tower

    /// 553 metres of concrete and steel, dressed for December in red and green.
    static func cnTower(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let pad: CGFloat = 64                       // room for the glow round the pod
        let W: CGFloat = 80, cx = W / 2
        let yPod = G + m(335), yPodTop = G + m(362), ySky = G + m(447), yMast = G + m(457), yTip = G + m(553)
        let H = yTip + 28

        func half(_ y: CGFloat) -> CGFloat { 10.4 + 27 * exp(-max(0, y - G) / 92) }     // the tapering shaft
        var left: [CGPoint] = [], right: [CGPoint] = []
        var y: CGFloat = 0
        while y < yPod {
            left.append(P(cx - half(y), y))
            right.append(P(cx + half(y), y))
            y += 6
        }
        left.append(P(cx - half(yPod), yPod))
        right.append(P(cx + half(yPod), yPod))
        let shaftPoly = left + right.reversed()
        let upper = [P(cx - 5.4, yPodTop), P(cx + 5.4, yPodTop), P(cx + 4.4, ySky), P(cx - 4.4, ySky)]
        let mast = [P(cx - 2.6, yMast), P(cx + 2.6, yMast), P(cx + 1.9, yMast + (yTip - yMast) * 0.36),
                    P(cx + 1.2, yMast + (yTip - yMast) * 0.7), P(cx + 0.45, yTip), P(cx - 0.45, yTip),
                    P(cx - 1.2, yMast + (yTip - yMast) * 0.7), P(cx - 1.9, yMast + (yTip - yMast) * 0.36)]
        let radome = CGRect(x: cx - 21, y: yPod + 1, width: 42, height: 11)
        let podTop = [P(cx - 23.5, yPod + 20), P(cx + 23.5, yPod + 20), P(cx + 17, yPod + 25),
                      P(cx + 10, yPodTop + 3), P(cx - 10, yPodTop + 3), P(cx - 17, yPod + 25)]
        func strip(_ k: CGFloat) -> [CGPoint] {       // a line of lamps running up the shaft
            var pts: [CGPoint] = []
            var yy = G - 30
            while yy < yPod - 8 {
                pts.append(P(cx + k * half(yy), yy))
                yy += 8
            }
            pts.append(P(cx + k * half(yPod - 8), yPod - 8))
            return pts
        }

        let fx = FX()
        fx.offset = P(pad, 0)
        let bmp = makeBitmap(W + 2 * pad, H, scale: scale, tone: Light.skyline) { ctx in
            ctx.translateBy(x: pad, y: 0)
            drawGlow(ctx, at: P(cx, yPod + 12), radius: 62, color: RGBA(0xBFD0FF), alpha: 0.22)

            let concrete: [(CGFloat, RGBA)] = [(0, sun(0x283262, 0xB4B1AB)), (0.34, sun(0x52609A, 0xDAD7D0)), (0.5, sun(0x6E7CB2, 0xEAE7E1)),
                                               (0.66, sun(0x475590, 0xC8C5BF)), (1, sun(0x1E2752, 0x8F9196))]
            clipped(ctx, to: shaftPoly) {
                hGradient(ctx, R(cx - 38, 0, 76, yPod), concrete)
                ctx.saveGState()
                ctx.setBlendMode(.multiply)
                vGradient(ctx, R(cx - 38, 0, 76, yPod), [(0, .white), (0.55, RGBA(0xD8DCF0).mix(.white, 1 - nightly)), (1, RGBA(0x9AA2C8).mix(.white, (1 - nightly) * 0.9))])
                ctx.restoreGState()
                fillRect(ctx, R(cx - 0.9, 0, 1.8, yPod), RGBA(0x0A1030, 0.4))       // the glass lift shaft
            }
            clipped(ctx, to: upper) { hGradient(ctx, R(cx - 5.4, yPodTop, 10.8, ySky - yPodTop), concrete) }
            fillRound(ctx, R(cx - 7.6, ySky, 15.2, yMast - ySky), 3, sun(0x414D80, 0xC4C4C2))
            fillRect(ctx, R(cx - 7, ySky + 5.4, 14, 1.5), sun(RGBA(0xFFE2A0, 0.9), 0x41566C))       // SkyPod windows
            fillPoly(ctx, mast, sun(0x8793C0, 0xE6E6E4))

            // the main pod: a white radome under seven storeys of decks
            fillPoly(ctx, [P(cx - 11, yPod - 6), P(cx + 11, yPod - 6), P(cx + 19, yPod + 3), P(cx - 19, yPod + 3)], sun(0x364272, 0x8E9298))
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: radome, cornerWidth: 5.5, cornerHeight: 5.5, transform: nil))
            ctx.clip()
            vGradient(ctx, radome, [(0, sun(0x7684B8, 0xC6CACE)), (0.5, sun(0xB4C0E6, 0xEFF0EE)), (1, sun(0xD2DBF6, 0xFAFAF8))])
            hGradient(ctx, radome, [(0, RGBA(0x0A1238, 0.3)), (0.3, RGBA(0x0A1238, 0)), (0.7, RGBA(0x0A1238, 0)), (1, RGBA(0x0A1238, 0.42))])
            ctx.restoreGState()
            fillRect(ctx, R(cx - 23.5, yPod + 12, 47, 8), sun(0x161D40, 0xB6B8B8))
            fillRect(ctx, R(cx - 22.6, yPod + 13.4, 45.2, 2.3), sun(RGBA(0xFFE6AE, 0.96), 0x3E5670))   // observation level
            fillRect(ctx, R(cx - 22.6, yPod + 16.9, 45.2, 1.7), sun(RGBA(0xFFCB80, 0.85), 0x4C6680))   // the revolving restaurant
            ctx.setFillColor(sun(RGBA(0x161D40, 0.75), 0xA8ACAE).cg)
            var mx = cx - 22.6
            while mx < cx + 22.6 {
                ctx.fill(R(mx, yPod + 13.4, 0.45, 5.2))
                mx += 2.26
            }
            clipped(ctx, to: podTop) {
                hGradient(ctx, R(cx - 23.5, yPod + 20, 47, yPodTop - yPod), [(0, sun(0x4A5788, 0xC6C6C3)), (0.4, sun(0x4A5788, 0xDEDDD8)), (1, sun(0x4A5788, 0x9EA0A4))])
            }
            drawSnow(ctx, along: [P(cx - 23.5, yPod + 20.2), P(cx - 17, yPod + 25.2), P(cx - 10, yPodTop + 3.2)], thick: 1.8, color: snow, seed: r.next())
            drawSnow(ctx, along: [P(cx + 10, yPodTop + 3.2), P(cx + 17, yPod + 25.2), P(cx + 23.5, yPod + 20.2)], thick: 1.8, color: snow, seed: r.next())

            var bx = cx - 22
            while bx <= cx + 22.01 {                    // lamps round the rim, chasing
                fx.bulb(P(bx, yPod + 11.6), RGBA(0xFFF1CF), rad: 0.8)
                bx += 2.75
            }
        }
        fx.beacon(P(cx, yTip + 1), size: 13)
        fx.beacon(P(cx, yMast + (yTip - yMast) * 0.52), size: 7)

        // The light show: the same tower lit three different ways, fading from one to the next.
        func lit(_ shaftColor: RGBA, _ podColor: RGBA) -> CALayer {
            let b = makeBitmap(W + 2 * pad, H, scale: scale) { ctx in
                ctx.translateBy(x: pad, y: 0)
                clipped(ctx, to: shaftPoly) {
                    vGradient(ctx, R(cx - 38, 0, 76, yPod), [(0, shaftColor.with(0.0)), (0.22, shaftColor.with(0.34)),
                                                              (0.6, shaftColor.with(0.18)), (1, shaftColor.with(0.5))])
                }
                ctx.setLineJoin(.round)
                ctx.setBlendMode(.plusLighter)
                for k: CGFloat in [-0.6, 0, 0.6] {
                    strokeLine(ctx, strip(k), shaftColor.with(0.16), 5)
                    strokeLine(ctx, strip(k), shaftColor.mix(.white, 0.4).with(0.92), k == 0 ? 1.5 : 1.1)
                }
                ctx.setBlendMode(.normal)
                clipped(ctx, to: upper) { fillRect(ctx, R(cx - 6, yPodTop, 12, ySky - yPodTop), podColor.with(0.5)) }
                strokeLine(ctx, [P(cx, yPodTop + 4), P(cx, ySky - 2)], podColor.mix(.white, 0.4).with(0.9), 1.3)
                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: radome, cornerWidth: 5.5, cornerHeight: 5.5, transform: nil))
                ctx.clip()
                vGradient(ctx, radome, [(0, podColor.with(0.95)), (1, podColor.mix(.white, 0.35).with(0.7))])
                ctx.restoreGState()
                fillPoly(ctx, podTop, podColor.with(0.3))
                drawGlow(ctx, at: P(cx, yPod + 7), radius: 60, color: podColor, alpha: 0.42)
                fillPoly(ctx, mast, shaftColor.with(0.55))
                strokeLine(ctx, [P(cx, yMast + 2), P(cx, yTip - 2)], shaftColor.mix(.white, 0.45).with(0.9), 0.9)
                drawGlow(ctx, at: P(cx, (yMast + yTip) / 2), radius: 30, color: shaftColor, alpha: 0.16)
            }
            return imageLayer(b, origin: P(-pad, 0))
        }
        let shows = Env.dressing.tower.map { lit($0.shaft, $0.pod) }
        let show = plainLayer()                                  // the lights are on all day; they just don't show
        show.opacity = Float(Light.lamp < 0.5 ? 0 : Light.lamp)
        for l in shows { show.addSublayer(l) }
        fx.overlay(show)
        cycleFade(shows, hold: 7, fade: 1.8, phase: 0)
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r, pattern: 0), width: W, padX: pad)
    }

    // MARK: - Rogers Centre

    /// The dome: a retractable roof of four white panels over a concrete drum, with the hotel at its north end.
    static func rogersCentre(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let pad: CGFloat = 12
        let W: CGFloat = 396
        let drumW: CGFloat = 336, drumH: CGFloat = 68
        let cx = drumW / 2, a: CGFloat = 161, b: CGFloat = 98
        let yD = G + drumH
        func arc(_ k: CGFloat, from t0: CGFloat = 0, to t1: CGFloat = .pi, lift: CGFloat = 0) -> [CGPoint] {
            var pts: [CGPoint] = []
            let n = 48
            for i in 0...n {
                let t = t0 + (t1 - t0) * CGFloat(i) / CGFloat(n)
                pts.append(P(cx + a * k * cos(t), yD + (b + lift) * sin(t)))
            }
            return pts
        }
        let dome = arc(1)
        let fx = FX()
        fx.offset = P(pad, 0)
        let bmp = makeBitmap(W + 2 * pad, yD + b + 34, scale: scale, tone: Light.skyline) { ctx in
            ctx.translateBy(x: pad, y: 0)

            // the hotel
            let hx: CGFloat = 318, hw: CGFloat = 76, hTop = G + 112
            shaft(ctx, R(hx, 0, hw, hTop), sun(0x1D2C60, 0xBDB7AC))
            let hd = windows(ctx, R(hx + 3, G - 20, hw - 6, hTop - G + 16),
                             Grid(ww: 2.8, wh: 3.4, gx: 2.0, gy: 2.6, lit: 0.5, floors: false, palette: BuildingArt.warm, glass: sun(0x283A72, 0x6E879C)), rng: &r)
            switchSome(hd, 4, BuildingArt.warm, fx: fx, rng: &r)
            fillRect(ctx, R(hx + 24, hTop, 28, 8), sun(0x16224E, 0xA29D96))
            roofSnow(ctx, hx, hx + hw, hTop, rng: &r)
            roofSnow(ctx, hx + 24, hx + 52, hTop + 8, rng: &r, thick: 1.6)

            // the drum
            vGradient(ctx, R(0, 0, drumW, yD), [(0, sun(0x36426F, 0xB2AEA6)), (0.75, sun(0x4B5788, 0xC2BEB6)), (1, sun(0x5C69A0, 0xCECAC2))])
            ctx.setFillColor(RGBA(0x0A1030, 0.2).cg)
            var x: CGFloat = 12
            while x < drumW - 4 {
                ctx.fill(R(x, G - 30, 0.9, drumH + 30))
                x += 12
            }
            let shade = lerp(0.55, 1, nightly)
            hGradient(ctx, R(0, 0, drumW, yD), [(0, RGBA(0x0A1238, 0.34 * shade * shade)), (0.16, RGBA(0x0A1238, 0)), (0.8, RGBA(0x0A1238, 0)), (1, RGBA(0x0A1238, 0.4 * shade))])
            windows(ctx, R(6, G + 4, drumW - 12, 15), Grid(ww: 4.6, wh: 10, gx: 2.3, gy: 3, lit: 0.72, floors: false,
                                                           palette: BuildingArt.cool + [RGBA(0xFFE7B3)], glass: sun(0x1E2A58, 0x5F7A92)), rng: &r)
            windows(ctx, R(6, G + 52, drumW - 12, 8), Grid(ww: 3.2, wh: 3.4, gx: 2.6, gy: 2, lit: 0.55, floors: false,
                                                           palette: BuildingArt.warm, glass: sun(0x1E2A58, 0x5F7A92)), rng: &r)
            fillRect(ctx, R(-1.5, yD - 3.2, drumW + 3, 3.2), sun(0x7885B8, 0xE4E1DA))
            let signFont = makeFont("HelveticaNeue-Bold", 12.5)
            fillRect(ctx, R(cx - 74, G + 31, 148, 16.5), sun(RGBA(0x0B1232, 0.72), 0xF2F1EC))
            drawLitLabel(ctx, "ROGERS CENTRE", font: signFont, center: P(cx, G + 39.2), color: Env.isDay ? RGBA(0xD21F2E) : RGBA(0xFF3442), blur: 4.5 * scale, core: 0.78, kern: 1.6, tone: Light.skyline)

            // the roof
            clipped(ctx, to: dome) {
                vGradient(ctx, R(cx - a, yD, 2 * a, b), [(0, sun(0x6C7CB4, 0xCDD3D8)), (0.5, sun(0xA4B2DE, 0xF0F1F0)), (1, sun(0xD4DEF8, 0xFFFFFD))])
                hGradient(ctx, R(cx - a, yD, 2 * a, b), [(0, RGBA(0xF0F4FF, 0.10)), (0.4, RGBA(0xF0F4FF, 0)), (0.62, RGBA(0x0A1238, 0)), (1, RGBA(0x0A1238, 0.42 * shade))])
                if !Env.isDay {                                               // festive floodlights washing up from the rim
                    drawPool(ctx, at: P(cx - a * 0.62, yD), rx: 90, ry: 70, color: Env.dressing.flood[0], alpha: 0.5)
                    drawPool(ctx, at: P(cx, yD), rx: 84, ry: 62, color: Env.dressing.flood[1 % Env.dressing.flood.count], alpha: 0.24)
                    drawPool(ctx, at: P(cx + a * 0.62, yD), rx: 90, ry: 70, color: Env.dressing.flood[2 % Env.dressing.flood.count], alpha: 0.46)
                }
                ctx.setLineJoin(.round)
                for k: CGFloat in [-0.74, -0.4, 0, 0.4, 0.74] {              // seams between the roof panels
                    strokeLine(ctx, arc(k, from: 0, to: .pi / 2), RGBA(0x1A244E, 0.34 * shade), 0.9)
                }
                for f: CGFloat in [0.44, 0.74] {                              // where one panel overlaps the next
                    let yy = yD + b * f
                    fillRect(ctx, R(cx - a, yy, 2 * a, 1.0), RGBA(0x1A244E, 0.3))
                    fillRect(ctx, R(cx - a, yy + 1.0, 2 * a, 0.9), RGBA(0xF4F7FF, 0.3))
                }
            }
            ctx.setLineJoin(.round)
            strokeLine(ctx, dome, RGBA(0xEAF0FF, 0.55), 0.9)
            drawSnow(ctx, along: arc(1, from: .pi * 0.70, to: .pi * 0.30), thick: 4.2, color: RGBA(0xB9C8EE), seed: r.next(), highlight: true)
            drawSnow(ctx, along: arc(1, from: .pi * 0.86, to: .pi * 0.76), thick: 2.6, color: snow, seed: r.next())
            drawSnow(ctx, along: arc(1, from: .pi * 0.22, to: .pi * 0.12), thick: 2.6, color: snow, seed: r.next())
            roofSnow(ctx, -1.5, 6, yD, rng: &r, thick: 1.8)

            var bx: CGFloat = 4
            var i = 0
            while bx < drumW - 2 {                                            // lights round the rim
                fx.bulb(P(bx, yD - 5.2), FX.festive[i % FX.festive.count], rad: 0.95)
                bx += 5.6
                i += 1
            }
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r, pattern: 0), width: W, padX: pad)
    }

    // MARK: - The bank towers

    /// Toronto-Dominion Centre: Mies van der Rohe's black slabs.
    static func tdTower(w: CGFloat, metres: CGFloat, sign: Bool, scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let h = m(metres), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            shaft(ctx, R(0, 0, w, top), sun(0x0B0D1C, 0x45484F))
            ctx.setFillColor(RGBA(0x9A8A76, 0.11).cg)                       // bronze mullions catching a little light
            var x: CGFloat = 1.6
            while x < w - 1 {
                ctx.fill(R(x, 0, 0.35, top - 9))
                x += 3.4
            }
            let dark = windows(ctx, R(1.5, 0, w - 3, top - 10),
                               Grid(ww: 2.3, wh: 3.0, gx: 1.1, gy: 1.7, lit: 0.36, floors: true,
                                    palette: BuildingArt.cool + [RGBA(0xFFE7B3)], glass: sun(0x1A2240, 0x5C6874)), rng: &r)
            fillRect(ctx, R(0, top - 9, w, 9), sun(0x070812, 0x3E4148))               // mechanical floors
            if sign { plateSign(ctx, "TD", center: P(w / 2, top - 4.6), size: 6.0, plate: RGBA(0x1F9A46), ink: .white, glow: RGBA(0x30D060)) }
            roofSnow(ctx, 0, w, top, rng: &r)
            switchSome(dark, 3, BuildingArt.cool, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// First Canadian Place: the white one, and the tallest.
    static func firstCanadianPlace(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let w: CGFloat = 74, h = m(298), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, extra: 76, scale: scale, fx: fx) { ctx in
            vGradient(ctx, R(0, 0, w, top), [(0, sun(0x6A7396, 0xDAD8D2)), (0.6, sun(0x7F89AE, 0xE6E4DE)), (1, sun(0x9AA5CA, 0xF1EFEA))])
            fillRect(ctx, R(0, 0, 5, top), RGBA(0x0A1030, lerp(0.14, 0.30, nightly)))             // recessed corners
            fillRect(ctx, R(w - 5, 0, 5, top), RGBA(0x0A1030, lerp(0.28, 0.46, nightly)))
            fillRect(ctx, R(w - 17, 0, 12, top), RGBA(0x0A1030, 0.10))
            let dark = windows(ctx, R(6, 0, w - 12, top - 12),
                               Grid(ww: 2.1, wh: 3.2, gx: 1.5, gy: 1.6, lit: 0.27, floors: true,
                                    palette: BuildingArt.warm + BuildingArt.cool, glass: sun(0x283160, 0x8597A8)), rng: &r)
            for f: CGFloat in [0.36, 0.69] { fillRect(ctx, R(0, G + h * f, w, 5.5), sun(0x1D2449, 0x8C99A6)) }
            fillRect(ctx, R(0, top - 11, w, 11), sun(0x242C56, 0xB4BBC0))
            plateSign(ctx, "BMO", center: P(w / 2, top - 5.6), size: 5.6, plate: RGBA(0x0A6BC2), ink: .white, glow: RGBA(0x3BA0FF))
            fillRect(ctx, R(w * 0.3, top, w * 0.4, 6), sun(0x2A3360, 0xA8ACB0))
            for (ax, ah) in [(w * 0.36, CGFloat(56)), (w * 0.64, CGFloat(40))] {
                strokeLine(ctx, [P(ax, top + 6), P(ax, top + 6 + ah)], sun(0x8793C0, 0xC8CCD0), 1.0)
                strokeLine(ctx, [P(ax - 2.4, top + 6 + ah * 0.5), P(ax + 2.4, top + 6 + ah * 0.5)], sun(0x8793C0, 0xC8CCD0), 0.6)
                fx.beacon(P(ax, top + 6 + ah), size: 8)
            }
            roofSnow(ctx, 0, w, top, rng: &r)
            roofSnow(ctx, w * 0.3, w * 0.7, top + 6, rng: &r, thick: 1.5)
            switchSome(dark, 4, BuildingArt.warm, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// Scotia Plaza: red granite, with a stepped crown and a glass seam up the middle.
    static func scotiaPlaza(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let w: CGFloat = 62, h = m(275), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            let wall = sun(0x5E2634, 0x96544C)
            let body = top - 39
            shaft(ctx, R(0, 0, w, body), wall)
            var steps: [CGRect] = []
            for i in 1...3 { steps.append(R(CGFloat(i) * 7, body + CGFloat(i - 1) * 13, w - CGFloat(i) * 14, 13)) }
            for s in steps { shaft(ctx, s, wall.scaled(1.08)) }
            // floodlit crown
            ctx.saveGState()
            ctx.clip(to: steps + [R(0, body - 26, w, 26)])
            vGradient(ctx, R(0, body - 26, w, 65), [(0, RGBA(0xFF3440, 0)), (0.45, RGBA(0xFF3440, 0.34 * nightly)), (1, RGBA(0xFF5A50, 0.5 * nightly))])
            ctx.restoreGState()
            let g = Grid(ww: 2.2, wh: 3.0, gx: 1.6, gy: 1.8, lit: 0.24, floors: true, palette: BuildingArt.warm, glass: sun(0x321428, 0x5E5560))
            var dark = windows(ctx, R(2, 0, w / 2 - 9, body - 3), g, rng: &r)
            dark += windows(ctx, R(w / 2 + 7, 0, w / 2 - 9, body - 3), g, rng: &r)
            fillRect(ctx, R(w / 2 - 5.5, 0, 11, body), sun(RGBA(0x120C24, 0.78), 0x566880))  // the glass seam
            windows(ctx, R(w / 2 - 5, 0, 10, body - 2), Grid(ww: 3.6, wh: 3.0, gx: 1.2, gy: 1.8, lit: 0.5, floors: false, palette: BuildingArt.cool), rng: &r)
            drawLitLabel(ctx, "Scotiabank", font: makeFont("HelveticaNeue-Bold", 5.6), center: P(w / 2, body + 6.4),
                         color: Env.isDay ? RGBA(0xFFF4EC) : RGBA(0xFF3A44), blur: 2.6 * scale, core: 0.8, tone: Light.skyline)
            roofSnow(ctx, 0, 7, body, rng: &r, thick: 1.6)
            roofSnow(ctx, w - 7, w, body, rng: &r, thick: 1.6)
            roofSnow(ctx, 21, w - 21, top, rng: &r)
            strokeLine(ctx, [P(w / 2, top), P(w / 2, top + 20)], sun(0x8793C0, 0xC8CCD0), 0.9)
            fx.beacon(P(w / 2, top + 20), size: 8)
            switchSome(dark, 3, BuildingArt.warm, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// Commerce Court West: I. M. Pei's stainless-steel slab.
    static func commerceCourtWest(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let w: CGFloat = 60, h = m(239), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            vGradient(ctx, R(0, 0, w, top), [(0, sun(0x586488, 0xAEB8BE)), (0.6, sun(0x6C7A9E, 0xC0C9CE)), (1, sun(0x8492B8, 0xD2D9DC))])
            hGradient(ctx, R(0, 0, w, top), [(0, RGBA(0xEAF0FF, 0.16)), (0.3, RGBA(0xEAF0FF, 0)), (0.7, RGBA(0x0A1238, 0)), (1, RGBA(0x0A1238, 0.36))])
            let dark = windows(ctx, R(2, 0, w - 4, top - 12),
                               Grid(ww: 3.4, wh: 2.4, gx: 0.8, gy: 2.3, lit: 0.36, floors: true,
                                    palette: BuildingArt.cool + [RGBA(0xFFE7B3)], glass: sun(0x1E2A52, 0x6B8296)), rng: &r)
            fillRect(ctx, R(0, top - 11, w, 11), sun(0x1A2348, 0x8F9BA4))
            fillRect(ctx, R(2, top - 9.6, w - 4, 1.6), sun(RGBA(0xFFE6AE, 0.7), 0x5C7084))  // the old observation deck
            plateSign(ctx, "CIBC", center: P(w / 2, top - 4.2), size: 5.0, plate: RGBA(0x8C1830), ink: RGBA(0xFFE9C0), glow: RGBA(0xFF4058))
            roofSnow(ctx, 0, w, top, rng: &r)
            switchSome(dark, 3, BuildingArt.cool, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// Commerce Court North: the 1931 limestone tower, once the tallest in the Commonwealth.
    static func commerceCourtNorth(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let w: CGFloat = 44, h = m(145), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            let wall = sun(0x5A5874, 0xC9BB9E)
            let body = top - 34
            shaft(ctx, R(0, 0, w, body), wall)
            let t1 = R(5, body, w - 10, 16), t2 = R(10, body + 16, w - 20, 18)
            shaft(ctx, t1, wall.scaled(1.06))
            shaft(ctx, t2, wall.scaled(1.12))
            ctx.saveGState()                                                  // warm floodlight on the crown
            ctx.clip(to: [t1, t2])
            vGradient(ctx, R(0, body, w, 34), [(0, RGBA(0xFFC870, 0.42 * nightly)), (1, RGBA(0xFFC870, 0.12 * nightly))])
            ctx.restoreGState()
            let dark = windows(ctx, R(3, 0, w - 6, body - 2),
                               Grid(ww: 2.0, wh: 3.0, gx: 2.3, gy: 2.4, lit: 0.2, floors: false, palette: BuildingArt.warm, glass: sun(0x262A52, 0x6F7E8C)), rng: &r)
            for i in 0..<4 {                                                  // the arched observation gallery
                let ax = t2.minX + 2.6 + CGFloat(i) * (t2.width - 5.2 - 3) / 3
                fillRound(ctx, R(ax, t2.minY + 4, 3, 10), 1.5, sun(RGBA(0xFFDFA0, 0.9), 0x5A6A7C))
            }
            roofSnow(ctx, 0, 5, body, rng: &r, thick: 1.5)
            roofSnow(ctx, w - 5, w, body, rng: &r, thick: 1.5)
            roofSnow(ctx, 5, 10, body + 16, rng: &r, thick: 1.5)
            roofSnow(ctx, w - 10, w - 5, body + 16, rng: &r, thick: 1.5)
            fillPoly(ctx, [P(t2.minX, top), P(w / 2, top + 9), P(t2.maxX, top)], sun(0x3F6F66, 0x86B09E))
            drawSnow(ctx, along: [P(t2.minX, top), P(w / 2, top + 9), P(t2.maxX, top)], thick: 1.8, color: snow, seed: r.next())
            switchSome(dark, 3, BuildingArt.warm, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// Royal Bank Plaza: pleated towers glazed with real gold.
    static func royalBankPlaza(w: CGFloat, metres: CGFloat, sign: Bool, scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let h = m(metres), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            // a serrated roofline, like the plan of the towers
            var outline: [CGPoint] = [P(0, 0), P(0, top - 7)]
            let teeth = max(2, Int(w / 15))
            for i in 0..<teeth {
                let x0 = w * CGFloat(i) / CGFloat(teeth), x1 = w * CGFloat(i + 1) / CGFloat(teeth)
                outline.append(P(x0, top - 7))
                outline.append(P((x0 + x1) / 2, top))
                outline.append(P(x1, top - 7))
            }
            outline.append(P(w, 0))
            clipped(ctx, to: outline) {
                vGradient(ctx, R(0, 0, w, top), [(0, sun(0x5E4520, 0xB68C42)), (0.5, sun(0x86662A, 0xC99D4C)), (1, sun(0x9A7630, 0xDBB362))])
                var x: CGFloat = 0
                var k = 0
                let pleat = w / CGFloat(teeth * 2)
                while x < w {
                    fillRect(ctx, R(x, 0, pleat, top), k % 2 == 0 ? RGBA(0xFFE08A, 0.17) : RGBA(0x1A0E00, lerp(0.16, 0.24, nightly)))
                    x += pleat
                    k += 1
                }
                let dark = windows(ctx, R(1, 0, w - 2, top - 9),
                                   Grid(ww: 2.6, wh: 3.0, gx: 1.0, gy: 1.6, lit: 0.42, floors: true,
                                        palette: [RGBA(0xFFD76A), RGBA(0xFFE9A8), RGBA(0xFFC850)], glass: sun(0x4E3C18, 0xA67E38)), rng: &r)
                switchSome(dark, 3, [RGBA(0xFFD76A)], fx: fx, rng: &r)
            }
            drawGlow(ctx, at: P(w / 2, G + h * 0.55), radius: h * 0.6, color: RGBA(0xFFC850), alpha: 0.10)
            if sign { plateSign(ctx, "RBC", center: P(w / 2, top - 14), size: 5.2, plate: RGBA(0x0A4FA8), ink: RGBA(0xFFD54A), glow: RGBA(0x3B8CFF)) }
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// Brookfield Place: a stepped postmodern crown under a spire, floodlit for the season.
    static func brookfieldTower(w: CGFloat, metres: CGFloat, crown crownColor: RGBA, scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let h = m(metres), top = G + h
        let spire = h * 0.10
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            let wall = sun(0x4A5480, 0xB0A49C)
            let tierH: [CGFloat] = [20, 15, 12, 10]
            let body = top - spire - tierH.reduce(0, +)
            shaft(ctx, R(0, 0, w, body), wall)
            ctx.setFillColor(RGBA(0xC0CCF4, 0.10).cg)
            var x: CGFloat = 3
            while x < w - 2 {
                ctx.fill(R(x, 0, 1.0, body))
                x += 7.2
            }
            let dark = windows(ctx, R(2, 0, w - 4, body - 3),
                               Grid(ww: 2.2, wh: 3.2, gx: 1.4, gy: 1.6, lit: 0.28, floors: true,
                                    palette: BuildingArt.cool + BuildingArt.warm, glass: sun(0x1E2852, 0x67808F)), rng: &r)
            var y = body
            var tiers: [CGRect] = []
            for (i, th) in tierH.enumerated() {
                let inset = CGFloat(i + 1) * w * 0.095
                let t = R(inset, y, w - 2 * inset, th)
                tiers.append(t)
                shaft(ctx, t, wall.scaled(1.1))
                y += th
            }
            ctx.saveGState()
            ctx.clip(to: tiers)
            vGradient(ctx, R(0, body, w, y - body), [(0, crownColor.with(0.62 * (Env.isDay ? 0 : Light.lamp))), (1, crownColor.mix(.white, 0.3).with(0.3 * (Env.isDay ? 0 : Light.lamp)))])
            ctx.restoreGState()
            for t in tiers {
                fillRect(ctx, R(t.minX + 1.5, t.minY + t.height * 0.3, t.width - 3, 1.6), sun(RGBA(0xFFF1D0, 0.75), 0x67808F))
                roofSnow(ctx, t.minX - w * 0.095, t.minX, t.minY, rng: &r, thick: 1.4)
                roofSnow(ctx, t.maxX, t.maxX + w * 0.095, t.minY, rng: &r, thick: 1.4)
            }
            let last = tiers[tiers.count - 1]
            fillPoly(ctx, [P(last.minX, y), P(w / 2 - 0.7, top), P(w / 2 + 0.7, top), P(last.maxX, y)], Env.isDay ? sun(0x4A5480, 0xA9B6B6) : wall.mix(crownColor, 0.45 * Light.lamp))
            drawGlow(ctx, at: P(w / 2, body + 26), radius: 46, color: crownColor, alpha: 0.2)
            fx.beacon(P(w / 2, top), size: 8)
            switchSome(dark, 3, BuildingArt.cool, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// A plain glass office slab (Bay Adelaide Centre and its neighbours).
    static func glassTower(w: CGFloat, metres: CGFloat, tint: RGBA, crownLit: Bool, scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let h = m(metres), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            let blue = Daylit.skyline(tint, tint.mix(RGBA(0xB6D8F0), 0.62))
            shaft(ctx, R(0, 0, w, top), blue)
            hGradient(ctx, R(0, 0, w, top), [(0, RGBA(0xD8E6FF, 0)), (0.22, RGBA(0xD8E6FF, 0.13)), (0.4, RGBA(0xD8E6FF, 0)), (1, RGBA(0xD8E6FF, 0))])
            let dark = windows(ctx, R(1.5, 0, w - 3, top - (crownLit ? 8 : 3)),
                               Grid(ww: 3.2, wh: 2.8, gx: 0.6, gy: 1.5, lit: 0.32, floors: true,
                                    palette: BuildingArt.cool, glass: Daylit.skyline(tint.scaled(1.4), tint.mix(RGBA(0xA2CCEA), 0.52)), sky: 1.3), rng: &r)
            if crownLit {
                fillRect(ctx, R(0, top - 6.5, w, 6.5), sun(RGBA(0xCFE4FF, 0.86), 0xC2CFD8))
                drawGlow(ctx, at: P(w / 2, top - 3), radius: w * 0.8, color: RGBA(0xBFD8FF), alpha: 0.3)
            }
            roofSnow(ctx, 0, w, top, rng: &r)
            if r.chance(0.6) {
                let ax = w * r.range(0.3, 0.7), ah = r.range(14, 30)
                strokeLine(ctx, [P(ax, top), P(ax, top + ah)], sun(0x8793C0, 0xC8CCD0), 0.8)
                fx.beacon(P(ax, top + ah), size: 7)
            }
            switchSome(dark, 3, BuildingArt.cool, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    /// The L Tower: a glass slab whose back sweeps over in one long curve to a point.
    static func lTower(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let w: CGFloat = 62, h = m(205), top = G + h
        let fx = FX()
        let bmp = canvas(w, h, scale: scale, fx: fx) { ctx in
            let path = CGMutablePath()
            path.move(to: P(6, 0))
            path.addLine(to: P(6, top))
            path.addQuadCurve(to: P(w - 4, G + h * 0.56), control: P(w + 1, G + h * 0.97))
            path.addLine(to: P(w - 4, 0))
            path.closeSubpath()
            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()
            let tint = sun(0x1D4A76, 0x8DB6CC)
            shaft(ctx, R(0, 0, w, top), tint)
            hGradient(ctx, R(0, 0, w, top), [(0, RGBA(0xD8F0FF, 0.2)), (0.3, RGBA(0xD8F0FF, 0)), (1, RGBA(0x061030, 0.3))])
            let dark = windows(ctx, R(7, 0, w - 12, top - 2),
                               Grid(ww: 3.0, wh: 2.7, gx: 0.9, gy: 1.7, lit: 0.34, floors: false,
                                    palette: BuildingArt.cool + BuildingArt.warm, glass: Env.isDay ? sun(0x1D4A76, 0x6C9CBA) : tint.scaled(1.4), sky: 1.3), rng: &r)
            switchSome(dark.filter { path.contains(P($0.minX, $0.maxY)) && path.contains(P($0.maxX, $0.maxY)) }, 3, BuildingArt.warm, fx: fx, rng: &r)
            ctx.restoreGState()
            ctx.addPath(path)
            ctx.setStrokeColor(RGBA(0xBFE4FF, 0.5).cg)
            ctx.setLineWidth(0.8)
            ctx.strokePath()
            fx.beacon(P(6.5, top), size: 7)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: w, padX: 6)
    }

    // MARK: - Home

    /// 25 The Esplanade: the tan flatiron just east of Yonge, in front of the L Tower, its rounded
    /// prow pointing west. Thirty-three storeys of punched windows stepping up to a central crown,
    /// with a slot of glass under an arch up the middle of the long face.
    /// This one is home, so it carries a lit tree and a star on its roof, and it is drawn a
    /// little larger than strict scale so that nearer buildings do not hide it.
    static let homeScale: CGFloat = 1.25

    static func esplanade25(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let W: CGFloat = 98, pad: CGFloat = 16
        let h = m(108) * homeScale, top = G + h
        let wall = sun(0x8A7860, 0xC7A984)
        let night = Landmarks.nightly
        let prow: CGFloat = 18                              // where the rounded end meets the long face
        let cxs: CGFloat = 58                               // centre line of the crown and the glass slot
        let tiers = [R(prow, 0, W - prow, top - 34), R(prow + 4, top - 34, W - prow - 12, 12),
                     R(prow + 14, top - 22, W - prow - 30, 12), R(prow + 26, top - 10, W - prow - 52, 10)]
        let fx = FX()
        fx.offset = P(pad, 0)
        let bmp = makeBitmap(W + 2 * pad, top + 48, scale: scale, tone: Light.skyline) { ctx in
            ctx.translateBy(x: pad, y: 0)
            drawGlow(ctx, at: P(W / 2, G + h * 0.62), radius: h * 0.72, color: RGBA(0xFFD9A0), alpha: 0.12)
            let grid = Grid(ww: 2.3, wh: 2.6, gx: 1.9, gy: 1.8, lit: 0.48, floors: false,
                            palette: BuildingArt.warm, glass: sun(0x2B2A42, 0x6A7A88), haze: 0.12, gain: 0.96)
            var dark: [CGRect] = []

            // the long face, stepping up toward the middle
            for t in tiers {
                vGradient(ctx, R(t.minX, 0, t.width, t.maxY), [(0, wall.mix(RGBA(0xFFB870), 0.2 * night)), (0.55, wall), (1, wall.mix(RGBA(0x4A4A7C), 0.3 * night))])
                fillRect(ctx, R(t.maxX - 1.8, t.minY, 1.8, t.height), RGBA(0x000008, 0.24))
            }
            for t in tiers { dark += windows(ctx, R(t.minX + 1.4, t.minY, t.width - 2.8, t.height - 1.2), grid, rng: &r) }
            for t in tiers { fillRect(ctx, R(t.minX - 0.6, t.maxY - 1.3, t.width + 1.2, 1.3), wall.scaled(1.28)) }       // cornices

            // the slot of glass up the middle, closed by an arch
            let slot = R(cxs - 4.2, G + 18, 8.4, top - 15 - (G + 18))
            fillRect(ctx, slot.insetBy(dx: -1, dy: 0), wall.scaled(1.2))
            fillEllipse(ctx, R(slot.minX - 1, slot.maxY - 5.2, slot.width + 2, 10.4), wall.scaled(1.2))
            fillRect(ctx, slot, sun(0x183864, 0x5C86A6))
            fillEllipse(ctx, R(slot.minX, slot.maxY - 4.2, slot.width, 8.4), sun(0x2A5C96, 0x86B0CC))
            var sy = slot.minY + 0.8
            while sy < slot.maxY - 1 {
                if r.chance(0.72) { fillRect(ctx, R(slot.minX + 0.7, sy, slot.width - 1.4, 3.0), RGBA(0xA8D4FF, r.range(0.4, 0.92) * lerp(0.35, 1, night))) }
                sy += 4.4
            }
            fillRect(ctx, R(cxs - 0.3, slot.minY, 0.6, slot.height), RGBA(0x0A1838, 0.7))
            drawGlow(ctx, at: P(cxs, slot.midY), radius: 22, color: RGBA(0x7AB8FF), alpha: 0.12)

            // the rounded prow
            let pTop = top - 40
            hGradient(ctx, R(0, 0, prow, pTop), [(0, wall.scaled(0.82)), (0.34, wall.scaled(1.3)), (0.7, wall.scaled(1.08)), (1, wall.scaled(0.86))])
            vGradient(ctx, R(0, 0, prow, pTop), [(0, RGBA(0xFFB870, 0.16 * night)), (0.5, RGBA(0xFFB870, 0)), (1, RGBA(0x30306A, 0.26 * night))])
            dark += windows(ctx, R(1.6, 0, prow - 3.2, pTop - 2), Grid(ww: 2.2, wh: 2.6, gx: 2.6, gy: 1.8, lit: 0.5, floors: false,
                                                                 palette: BuildingArt.warm, glass: sun(0x2B2A42, 0x6A7A88), haze: 0.12, gain: 0.96), rng: &r)
            let cap = R(3.5, pTop, prow - 3.5, 11)                 // the drum that crowns the prow
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: R(cap.minX, cap.minY - 4, cap.width, cap.height + 4), cornerWidth: 3.2, cornerHeight: 3.2, transform: nil))
            ctx.clip()
            hGradient(ctx, cap, [(0, wall.scaled(0.8)), (0.36, wall.scaled(1.32)), (1, wall.scaled(0.86))])
            ctx.restoreGState()
            fillRect(ctx, R(5.4, pTop + 3.2, cap.width - 3.8, 2.4), sun(RGBA(0xFFDFA0, 0.85), 0x5E7082))
            fillRect(ctx, R(-0.6, pTop - 1.3, prow + 0.6, 1.3), wall.scaled(1.28))
            fillRect(ctx, R(prow - 0.5, 0, 1.0, pTop), RGBA(0x000008, 0.22))

            // the arcade along the street, and the belt course above it
            vGradient(ctx, R(0, 0, W, G + 15.5), [(0, wall.scaled(0.8)), (1, wall.scaled(0.96))])
            fillRect(ctx, R(0, G + 15.5, W, 1.4), wall.scaled(1.3))
            var ax: CGFloat = 4
            while ax < W - 6 {
                fillRect(ctx, R(ax, G - 2, 6.2, 9), sun(RGBA(0xFFD890, 0.88), 0x5E7082))
                fillEllipse(ctx, R(ax, G + 3.9, 6.2, 6.2), sun(RGBA(0xFFD890, 0.88), 0x5E7082))
                ax += 9.4
            }

            // snow on every ledge
            roofSnow(ctx, 0, cap.minX, pTop, rng: &r, thick: 1.6)
            roofSnow(ctx, cap.minX, cap.maxX, cap.maxY, rng: &r, thick: 1.9)
            for (i, t) in tiers.enumerated() {
                if i + 1 < tiers.count {
                    let n = tiers[i + 1]
                    roofSnow(ctx, t.minX, n.minX, t.maxY, rng: &r, thick: 1.7)
                    roofSnow(ctx, n.maxX, t.maxX, t.maxY, rng: &r, thick: 1.7)
                } else {
                    roofSnow(ctx, t.minX, t.maxX, t.maxY, rng: &r, thick: 2.2)
                }
            }

            // dressed for Christmas: lights along each setback, and a tree and a star on the roof
            var i = 0
            for t in tiers {
                var bx = t.minX + 1
                while bx < t.maxX {
                    if abs(bx - cxs) > 5.5 || t.maxY >= top - 1 {
                        fx.bulb(P(bx, t.maxY - 2.6), FX.festive[i % FX.festive.count], rad: 0.62)
                        i += 1
                    }
                    bx += 3.3
                }
            }
            var px: CGFloat = 1
            while px < prow {
                fx.bulb(P(px, pTop - 2.6), FX.festive[i % FX.festive.count], rad: 0.62)
                px += 3.3
                i += 1
            }
            drawGlow(ctx, at: P(cxs, top + 21), radius: 22, color: RGBA(0xFFE680), alpha: 0.7)
            Env.dressing.windowPiece(ctx, P(cxs, top + 1.4), height: 20, fx: fx, rng: &r)
            if Env.holiday == .christmas { fillPoly(ctx, starPoints(P(cxs, top + 21.6), 3.4, 1.4), RGBA(0xFFF4B0)) }
            switchSome(dark, 6, BuildingArt.warm, fx: fx, rng: &r)
        }
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r, pattern: 3), width: W, padX: pad)
    }
}

/// Several pictures of the same thing lit different ways, each shown in turn with a soft fade.
func cycleFade(_ layers: [CALayer], hold: CFTimeInterval, fade: CFTimeInterval, phase: CGFloat) {
    let n = CGFloat(layers.count)
    guard n > 1 else { return }
    let total = (hold + fade) * CFTimeInterval(n)
    let f = CGFloat(fade / total)
    for (i, l) in layers.enumerated() {
        var p = phase + 1 - CGFloat(i) / n
        p -= p.rounded(.down)
        Anim.keyframes(l, values: [1, 1, 0, 0, 1], keyTimes: [0, 1 / n - f, 1 / n, 1 - f, 1], duration: total, phase: p)
    }
}
