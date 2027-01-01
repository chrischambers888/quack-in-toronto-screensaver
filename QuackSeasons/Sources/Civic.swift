import AppKit
import QuartzCore
import CoreText

/// The hands of the Old City Hall clock, which keeps real time.
final class ClockHands {
    weak var hour: CALayer?
    weak var minute: CALayer?
}

enum TownClock {
    private static var all: [ClockHands] = []

    static func register(hour: CALayer, minute: CALayer) {
        let h = ClockHands()
        h.hour = hour
        h.minute = minute
        all.append(h)
        update()
    }

    static func update() {
        all.removeAll { $0.hour == nil || $0.minute == nil }
        guard !all.isEmpty else { return }
        let c = Almanack.calendar.dateComponents([.hour, .minute, .second], from: Date())
        let mins = CGFloat(c.minute ?? 0) + CGFloat(c.second ?? 0) / 60
        let hours = CGFloat((c.hour ?? 0) % 12) + mins / 60
        for h in all {
            h.minute?.transform = CATransform3DMakeRotation(-2 * .pi * mins / 60, 0, 0, 1)
            h.hour?.transform = CATransform3DMakeRotation(-2 * .pi * hours / 12, 0, 0, 1)
        }
    }
}

/// Landmarks of the middle distance, a few blocks back from the street.
enum Civic {

    static let snow = DepthStyle.mid.snow
    /// Snow lying on a pitched roof: only some of it where there is but a dusting.
    private static func whitened(_ c: RGBA, _ k: CGFloat) -> RGBA { c.mix(snow, k * (Env.cover > 0.8 ? 1 : Env.cover * 0.8)) }
    static func grid(ww: CGFloat, wh: CGFloat, gx: CGFloat, gy: CGFloat, lit: CGFloat, floors: Bool = false,
                     palette: [RGBA] = BuildingArt.warm, glass: RGBA?) -> Landmarks.Grid {
        Landmarks.Grid(ww: ww, wh: wh, gx: gx, gy: gy, lit: lit, floors: floors, palette: palette, glass: glass,
                       haze: 0.1, gain: 0.94, glow: 0.16)
    }

    /// The colour of something by night, and what it is made of by day.
    static func sun(_ night: RGBA, _ day: UInt32) -> RGBA { Daylit.mid(night, RGBA(day)) }
    static func sun(_ night: UInt32, _ day: UInt32) -> RGBA { sun(RGBA(night), day) }
    static var nightly: CGFloat { 1 - Daylit.amount }

    static func stone(_ ctx: CGContext, _ rect: CGRect, _ c: RGBA) {
        vGradient(ctx, rect, [(0, c.mix(RGBA(0xFFB870), 0.20 * nightly)), (0.45, c), (1, c.scaled(lerp(1, 0.86, nightly)))])
        fillRect(ctx, R(rect.minX, rect.minY, 1.6, rect.height), Env.isDay ? RGBA(0xFFFFFF, 0.2) : RGBA(0xAAB8FF, 0.09))
        fillRect(ctx, R(rect.maxX - 2.2, rect.minY, 2.2, rect.height), RGBA(0x000008, 0.26))
    }

    static func ledgeSnow(_ ctx: CGContext, _ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, rng r: inout RNG, thick: CGFloat = 3.2) {
        guard x1 - x0 > 1.5 else { return }
        drawSnow(ctx, along: [P(x0 - 0.8, y), P(x1 + 0.8, y)], thick: thick, color: snow, seed: r.next())
    }

    // MARK: - Fairmont Royal York

    /// The château-style railway hotel on Front Street, with its red rooftop sign.
    static func royalYork(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let W: CGFloat = 300, pad: CGFloat = 14, cx = W / 2
        let wall = sun(0x464A70, 0xC9BCA4)
        let copper = sun(0x2E7466, 0x7DB09C)
        let tiers = [R(0, 0, W, 170), R(36, 170, W - 72, 62), R(80, 232, W - 160, 44), R(112, 276, W - 224, 30)]
        let roof = [P(106, 306), P(194, 306), P(179, 340), P(121, 340)]
        let signY: CGFloat = 289
        let fx = FX()
        fx.offset = P(pad, 0)
        let bmp = makeBitmap(W + 2 * pad, 392, scale: scale, tone: Light.mid) { ctx in
            ctx.translateBy(x: pad, y: 0)
            var dark: [CGRect] = []
            for (i, t) in tiers.enumerated() {
                stone(ctx, t, wall.scaled(1 + CGFloat(i) * 0.05))
                if i > 0 {                                                 // floodlit upper storeys
                    vGradient(ctx, t, [(0, RGBA(0xFFC878, 0.30 * nightly)), (1, RGBA(0xFFC878, 0.06 * nightly))])
                }
                dark += windows(ctx, t.insetBy(dx: 5, dy: 0).offsetBy(dx: 0, dy: -4),
                                grid(ww: 3.6, wh: 5.4, gx: 3.6, gy: 4.8, lit: i == 0 ? 0.46 : 0.6, glass: sun(0x1C244E, 0x61768A)), rng: &r)
            }
            // copper roofs on every setback
            for i in 0..<(tiers.count - 1) {
                let t = tiers[i], n = tiers[i + 1]
                for (x0, x1) in [(t.minX, n.minX), (n.maxX, t.maxX)] {
                    let inner = x0 == t.minX ? x1 : x0
                    let outer = x0 == t.minX ? x0 : x1
                    fillPoly(ctx, [P(outer, t.maxY), P(inner, t.maxY), P(inner, t.maxY + 9), P(outer + (inner > outer ? 6 : -6), t.maxY + 9)], copper)
                    ledgeSnow(ctx, min(outer + (inner > outer ? 6 : -6), inner), max(outer + (inner > outer ? 6 : -6), inner), t.maxY + 9, rng: &r)
                }
            }
            // the steep roof of the central tower
            clipped(ctx, to: roof) {
                vGradient(ctx, R(100, 306, 100, 34), [(0, copper.scaled(0.8)), (1, copper.scaled(1.25))])
                ctx.setFillColor(RGBA(0x06201C, 0.3).cg)
                var x: CGFloat = 108
                while x < 194 {
                    ctx.fill(R(x, 306, 0.7, 34))
                    x += 5.5
                }
            }
            for dx: CGFloat in [-22, 0, 22] {                               // dormers
                fillRect(ctx, R(cx + dx - 3.4, 309, 6.8, 8.5), wall.scaled(1.2))
                fillRect(ctx, R(cx + dx - 2.2, 310.5, 4.4, 5.6), sun(RGBA(0xFFDFA0, 0.92), 0x5C7286))
                fillPoly(ctx, [P(cx + dx - 4.4, 317.5), P(cx + dx, 322.5), P(cx + dx + 4.4, 317.5)], copper.scaled(0.8))
            }
            drawSnow(ctx, along: [P(121, 340), P(179, 340)], thick: 3.4, color: snow, seed: r.next(), highlight: true)
            drawSnow(ctx, along: [P(107, 308), P(113, 322)], thick: 2.2, color: snow, seed: r.next())
            drawSnow(ctx, along: [P(187, 322), P(193, 308)], thick: 2.2, color: snow, seed: r.next())
            for fxp: CGFloat in [124, 176] { strokeLine(ctx, [P(fxp, 340), P(fxp, 350)], copper.scaled(1.3), 1.0) }
            // flag
            let flagRed = sun(0xD8242F, 0xD8242F)
            strokeLine(ctx, [P(cx, 340), P(cx, 372)], RGBA(0x9AA6D0), 0.9)
            fillRect(ctx, R(cx + 0.6, 361, 17, 9.5), RGBA(0xF2F2F2))
            fillRect(ctx, R(cx + 0.6, 361, 4.2, 9.5), flagRed)
            fillRect(ctx, R(cx + 13.4, 361, 4.2, 9.5), flagRed)
            fillPoly(ctx, mapleLeaf(P(cx + 9.1, 362.2), 7), flagRed)

            // dressed for the season
            var wr = RNG(31)
            StreetArt.wreath(ctx, at: P(cx, 203), radius: 13, rng: &wr)
            for dx: CGFloat in [-70, 70] { StreetArt.wreath(ctx, at: P(cx + dx, 203), radius: 7.5, rng: &wr) }
            fx.string(ctx, [P(38, 168), P(W - 38, 168)], sag: 3.4, spacing: 5.2, span: 38, colors: FX.warmWhite, rad: 0.9)
            fx.string(ctx, [P(82, 230), P(W - 82, 230)], sag: 3.0, spacing: 5.2, span: 34, colors: FX.pair, rad: 0.9)
            for _ in 0..<5 where !dark.isEmpty { fx.toggle(r.pick(dark), BuildingArt.warm[0].with(0.85)) }
        }
        // the sign
        let font = makeFont("AvenirNextCondensed-Heavy", 16.5)
        let signW: CGFloat = 150, signH: CGFloat = 40
        let sb = makeBitmap(signW, signH, scale: scale) { ctx in
            ctx.setStrokeColor(RGBA(0x0A0C1C, 0.9).cg)                       // the frame it stands on
            ctx.setLineWidth(0.8)
            var x: CGFloat = 24
            while x <= signW - 24 {
                ctx.move(to: P(x, 4))
                ctx.addLine(to: P(x, 26))
                x += 12.75
            }
            ctx.strokePath()
            drawLitLabel(ctx, "ROYAL YORK", font: font, center: P(signW / 2, 20), color: Env.isDay ? RGBA(0xC4202C) : RGBA(0xFF2E3E), blur: 6 * scale, core: 0.72, kern: 1.8)
        }
        let sign = imageLayer(sb, origin: P(cx - signW / 2, signY - 20))
        Anim.keyframes(sign, values: [1, 1, 0.55, 1, 0.8, 1, 1], keyTimes: [0, 0.9, 0.91, 0.925, 0.94, 0.955, 1],
                       duration: CFTimeInterval(r.range(13, 21)), phase: r.unit())
        fx.overlay(sign)
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r, pattern: 1), width: W, padX: pad)
    }

    // MARK: - Old City Hall

    /// Sandstone Romanesque, and a clock tower that tells the right time.
    static func oldCityHall(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let W: CGFloat = 236, pad: CGFloat = 14, cx = W / 2
        let wall = sun(0x5C4C50, 0xB48C72)
        let slate = sun(0x1D2444, 0x66707C)
        let copper = sun(0x2E7466, 0x7DB09C)
        let pane = sun(0x1E2248, 0x566C82)
        let clockC = P(cx, 284)
        let fx = FX()
        fx.offset = P(pad, 0)
        let bmp = makeBitmap(W + 2 * pad, 384, scale: scale, tone: Light.mid) { ctx in
            ctx.translateBy(x: pad, y: 0)
            func arched(_ rect: CGRect, rows: Int, cols: Int, lit: CGFloat) {
                let cw = rect.width / CGFloat(cols), rh = rect.height / CGFloat(rows)
                for row in 0..<rows {
                    for col in 0..<cols {
                        let rc = R(rect.minX + CGFloat(col) * cw + cw * 0.24, rect.minY + CGFloat(row) * rh + rh * 0.18, cw * 0.52, rh * 0.62)
                        let on = r.chance(lit * Light.lit)
                        if on { drawGlow(ctx, at: P(rc.midX, rc.midY), radius: rc.height * 1.4, color: RGBA(0xFFD98A), alpha: 0.2) }
                        fillRound(ctx, rc, rc.width / 2, on ? FX.window(r.pick(BuildingArt.warm).with(r.range(0.7, 1))) : pane)
                        fillRect(ctx, R(rc.minX, rc.minY, rc.width, rc.height * 0.5), on ? FX.window(RGBA(0xFFD98A, 0.5)) : pane)
                        fillRect(ctx, R(rc.minX - 0.8, rc.minY - 1.6, rc.width + 1.6, 1.4), Env.snowy ? whitened(wall.scaled(1.35), 1).with(0.9) : wall.scaled(lerp(1.2, 1.35, nightly)))
                    }
                }
            }
            // the long roof
            let roof = [P(-2, 104), P(W + 2, 104), P(W - 14, 136), P(14, 136)]
            clipped(ctx, to: roof) {
                vGradient(ctx, R(-2, 104, W + 4, 32), Env.snowy ? [(0, whitened(slate, 0.45)), (0.6, whitened(slate, 0.8)), (1, whitened(slate, 1))]
                                                                  : [(0, slate), (1, slate.scaled(lerp(1.2, 1.5, nightly)))])
            }
            stone(ctx, R(0, 0, W, 106), wall)
            arched(R(6, 30, W - 12, 72), rows: 3, cols: 15, lit: 0.55)
            fillRect(ctx, R(0, 103.5, W, 2.5), wall.scaled(1.3))
            // corner pavilions
            for x0: CGFloat in [0, W - 40] {
                stone(ctx, R(x0, 0, 40, 122), wall.scaled(1.06))
                arched(R(x0 + 4, 76, 32, 42), rows: 2, cols: 3, lit: 0.6)
                let p = [P(x0 - 2, 122), P(x0 + 20, 158), P(x0 + 42, 122)]
                fillPoly(ctx, p, slate)
                drawSnow(ctx, along: p, thick: 3.6, color: snow, seed: r.next(), highlight: true)
            }
            // the tower
            let tw: CGFloat = 32
            stone(ctx, R(cx - tw / 2, 0, tw, 264), wall.scaled(1.08))
            drawPool(ctx, at: P(cx, 150), rx: 26, ry: 110, color: RGBA(0xFFC878), alpha: 0.16)
            for yy: CGFloat in [140, 168, 196] {
                fillRound(ctx, R(cx - 2, yy, 4, 16), 2, pane)
            }
            for dx: CGFloat in [-8.6, 0, 8.6] {                              // the belfry
                drawGlow(ctx, at: P(cx + dx, 238), radius: 16, color: RGBA(0xFFD98A), alpha: 0.2)
                let open = sun(RGBA(0xFFDB98, 0.92), 0x4C5866)
                fillRound(ctx, R(cx + dx - 2.9, 220, 5.8, 34), 2.9, open)
                fillRect(ctx, R(cx + dx - 2.9, 220, 5.8, 10), open)
            }
            stone(ctx, R(cx - 19, 264, 38, 40), wall.scaled(1.16))
            fillRect(ctx, R(cx - 20.5, 262.5, 41, 2.6), wall.scaled(lerp(1.2, 1.4, nightly)))
            fillRect(ctx, R(cx - 20.5, 302.4, 41, 2.6), wall.scaled(lerp(1.2, 1.4, nightly)))
            // the clock face
            drawGlow(ctx, at: clockC, radius: 46, color: RGBA(0xFFE9B8), alpha: 0.42)
            fillCircle(ctx, clockC, 15.4, RGBA(0x241C26))
            fillCircle(ctx, clockC, 14, RGBA(0xFFF3D4))
            for i in 0..<12 {
                let a = CGFloat(i) / 12 * 2 * .pi
                let big = i % 3 == 0
                strokeLine(ctx, [P(clockC.x + cos(a) * (big ? 10.4 : 11.4), clockC.y + sin(a) * (big ? 10.4 : 11.4)),
                                 P(clockC.x + cos(a) * 13, clockC.y + sin(a) * 13)], RGBA(0x241C26), big ? 1.3 : 0.7)
            }
            // spire and pinnacles
            let spire = [P(cx - 20, 305), P(cx, 356), P(cx + 20, 305)]
            fillPoly(ctx, spire, copper)
            fillPoly(ctx, [P(cx, 305), P(cx, 356), P(cx + 20, 305)], RGBA(0x04141A, 0.28))
            drawSnow(ctx, along: [P(cx - 20, 305), P(cx - 9, 333)], thick: 2.6, color: snow, seed: r.next())
            drawSnow(ctx, along: [P(cx + 9, 333), P(cx + 20, 305)], thick: 2.2, color: snow, seed: r.next())
            for dx: CGFloat in [-19, 19] {
                fillPoly(ctx, [P(cx + dx - 3.4, 305), P(cx + dx, 324), P(cx + dx + 3.4, 305)], copper.scaled(1.15))
            }
            strokeLine(ctx, [P(cx, 354), P(cx, 368)], copper.scaled(1.4), 1.0)

            // garlands
            var wr = RNG(47)
            StreetArt.wreath(ctx, at: P(cx, 208), radius: 8.5, rng: &wr)
            fx.string(ctx, [P(42, 102), P(cx - tw / 2, 102)], sag: 3.2, spacing: 5, span: 34, colors: FX.festive, rad: 0.9)
            fx.string(ctx, [P(cx + tw / 2, 102), P(W - 42, 102)], sag: 3.2, spacing: 5, span: 34, colors: FX.festive, rad: 0.9)
            fx.string(ctx, [P(cx - 19, 263), P(cx + 19, 263)], sag: 2.4, spacing: 4.4, span: 38, colors: FX.warmWhite, rad: 0.8)
        }
        func hand(_ w: CGFloat, _ len: CGFloat) -> CALayer {
            let l = plainLayer()
            l.anchorPoint = CGPoint(x: 0.5, y: 0.12)
            l.bounds = CGRect(x: 0, y: 0, width: w, height: len)
            l.position = clockC
            l.backgroundColor = RGBA(0x1C1420).cg
            l.cornerRadius = w / 2
            return l
        }
        let hour = hand(1.9, 8.6), minute = hand(1.3, 12.6)
        fx.overlay(hour)
        fx.overlay(minute)
        TownClock.register(hour: hour, minute: minute)
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r, pattern: 1), width: W, padX: pad)
    }

    // MARK: - City Hall

    /// Viljo Revell's two curved towers cupping the council chamber, washed in colour for the holidays.
    static func cityHall(scale: CGFloat, rng: inout RNG) -> ArtOut {
        var r = rng.fork()
        let W: CGFloat = 256, pad: CGFloat = 12
        let west = R(14, 0, 84, 232), east = R(156, 0, 88, 292)
        let concrete = sun(0x4E5A88, 0xD2CDC2)
        let fx = FX()
        fx.offset = P(pad, 0)
        // Each tower is a crescent seen side-on: a blank ribbed back, and a glazed face curving away.
        func tower(_ ctx: CGContext, _ t: CGRect, backOnLeft: Bool) -> [CGRect] {
            let back: CGFloat = 15
            let face = backOnLeft ? R(t.minX + back, t.minY, t.width - back, t.height) : R(t.minX, t.minY, t.width - back, t.height)
            let rib = backOnLeft ? R(t.minX, t.minY, back, t.height) : R(t.maxX - back, t.minY, back, t.height)
            fillRect(ctx, face, sun(0x131C46, 0xB9C4CA))
            let dark = windows(ctx, face.insetBy(dx: 1, dy: 0).offsetBy(dx: 0, dy: -3),
                               grid(ww: 4.4, wh: 3.6, gx: 0.8, gy: 3.2, lit: 0.5, floors: true, palette: BuildingArt.cool + [RGBA(0xFFE7B3)], glass: sun(0x24306A, 0x6F92AC)), rng: &r)
            let deep = lerp(0.3, 0.62, nightly)
            let fade: [(CGFloat, RGBA)] = backOnLeft
                ? [(0, RGBA(0x050A24, 0)), (0.55, RGBA(0x050A24, 0.12 * deep / 0.62)), (1, RGBA(0x050A24, deep))]
                : [(0, RGBA(0x050A24, deep)), (0.45, RGBA(0x050A24, 0.12 * deep / 0.62)), (1, RGBA(0x050A24, 0))]
            hGradient(ctx, face, fade)
            vGradient(ctx, rib, [(0, concrete.mix(RGBA(0xFFB870), 0.2 * nightly)), (0.5, concrete), (1, concrete.scaled(lerp(1.05, 0.9, nightly)))])
            ctx.setFillColor(RGBA(0x0A1030, 0.22).cg)
            var x = rib.minX + 1.5
            while x < rib.maxX {
                ctx.fill(R(x, rib.minY, 0.7, rib.height))
                x += 3
            }
            fillRect(ctx, R(t.minX - 1, t.maxY - 3, t.width + 2, 3), concrete.scaled(1.2))
            ledgeSnow(ctx, t.minX - 1, t.maxX + 1, t.maxY, rng: &r)
            return dark
        }
        let bmp = makeBitmap(W + 2 * pad, 326, scale: scale, tone: Light.mid) { ctx in
            ctx.translateBy(x: pad, y: 0)
            // podium and the saucer of the council chamber
            fillRect(ctx, R(0, 0, W, 34), concrete.scaled(0.8))
            var dome: [CGPoint] = []
            for i in 0...30 {
                let t = CGFloat.pi * CGFloat(i) / 30
                dome.append(P(127 + 42 * cos(t), 52 + 20 * sin(t)))
            }
            fillPoly(ctx, [P(100, 34), P(154, 34), P(169, 52), P(85, 52)], concrete)
            clipped(ctx, to: dome) { vGradient(ctx, R(85, 52, 84, 20), [(0, sun(0x8A98C8, 0xC4C6C4)), (1, sun(0xD6E0FA, 0xF4F3EE))]) }
            var dark = tower(ctx, west, backOnLeft: true)
            dark += tower(ctx, east, backOnLeft: false)
            for _ in 0..<5 where !dark.isEmpty { fx.toggle(r.pick(dark), RGBA(0xE6EFFF, 0.85)) }
        }
        // the holiday lighting: colour washed up the concrete, changing every little while
        func wash(_ a: RGBA, _ b: RGBA) -> CALayer {
            let wb = makeBitmap(W + 2 * pad, 326, scale: min(scale, 1.6)) { ctx in
                ctx.translateBy(x: pad, y: 0)
                for (t, c, backOnLeft) in [(west, a, true), (east, b, false)] {
                    let rib = backOnLeft ? R(t.minX, t.minY, 15, t.height) : R(t.maxX - 15, t.minY, 15, t.height)
                    vGradient(ctx, rib, [(0, c.with(0.2)), (0.5, c.with(0.75)), (1, c.with(0.5))])
                    vGradient(ctx, t, [(0, c.with(0.0)), (0.6, c.with(0.10)), (1, c.with(0.26))])
                    drawPool(ctx, at: P(rib.midX, t.maxY * 0.6), rx: 34, ry: t.height * 0.5, color: c, alpha: 0.2)
                }
            }
            return imageLayer(wb, origin: P(-pad, 0))
        }
        let f = Env.dressing.flood
        let shows = [wash(f[0], f[2 % f.count]), wash(f[2 % f.count], f[0]), wash(f[1 % f.count], f[0])]
        let washes = plainLayer()
        washes.opacity = Env.isDay ? 0 : Float(Light.lamp)
        for l in shows { washes.addSublayer(l) }
        fx.overlay(washes)
        cycleFade(shows, hold: 9, fade: 2.2, phase: r.unit())
        return ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: W, padX: pad)
    }

    private static func windows(_ ctx: CGContext, _ rect: CGRect, _ g: Landmarks.Grid, rng r: inout RNG) -> [CGRect] {
        Landmarks.windows(ctx, rect, g, rng: &r)
    }
}
