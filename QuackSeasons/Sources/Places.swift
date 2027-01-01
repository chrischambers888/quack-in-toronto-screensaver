import AppKit
import QuartzCore
import CoreText

// The open stretches of the street: a park, the market and the square in front of
// City Hall. Everything here is positioned in the storefront strip's coordinates, where y = 0
// is the sidewalk. Planes: 0 ground and things behind, 1 the main objects, 2 things in front.

// MARK: - Park

enum ParkArt {

    static let snow = ShopArt.snow

    /// Height of the park's snowy ground above the sidewalk, `px` units into a park `total` wide.
    static func groundY(_ px: CGFloat, total: CGFloat, seed: UInt64) -> CGFloat {
        let edge = smooth(0, 80, min(px, total - px))
        return (4 + 15 * noise1(px / 130, seed) + 4 * noise1(px / 38, seed &+ 7)) * edge
    }

    static func mound(at x: CGFloat, px: CGFloat, width: CGFloat, total: CGFloat, scale: CGFloat, seed: UInt64) -> Placed {
        let drop: CGFloat = 14
        let g = Env.dressing.lawn, dusted = Env.snowy && !g.glints
        let snowy = RGBA(0xE2EAFF)
        let bmp = makeBitmap(width + 2, 46, scale: scale, tone: Light.near) { ctx in
            var surface: [CGPoint] = []
            var lx: CGFloat = 0
            while lx <= width + 2 {
                surface.append(P(lx, drop + groundY(px - 1 + lx, total: total, seed: seed)))
                lx += 2
            }
            clipped(ctx, to: [P(0, 0)] + surface + [P(width + 2, 0)]) {
                vGradient(ctx, R(0, 0, width + 2, 46), [(0, g.bottom), (0.3, g.middle), (0.75, g.upper), (1, g.top)])
            }
            ctx.setLineJoin(.round)
            strokeLine(ctx, surface, (dusted ? snowy : g.rim).with(0.9), dusted ? 3 : 1.2)
            Env.dressing.litter(ctx, width: width + 2, absX: px, seed: seed, park: true) { drop + groundY(px - 1 + $0, total: total, seed: seed) }
            for i in 0..<(g.glints ? Int(width / 8) : 0) {
                let gx = CGFloat(i) * 8 + 8 * hash01(i &+ Int(px), seed &+ 3)
                let top = drop + groundY(px - 1 + gx, total: total, seed: seed)
                fillCircle(ctx, P(gx, top - 1.5 - (top - 3) * hash01(i &+ Int(px), seed &+ 4)), 0.5, RGBA(0xFFFFFF, 0.3 + 0.5 * hash01(i &+ Int(px), seed &+ 9)))
            }
        }
        return [(0, imageLayer(bmp, origin: P(x - 1, -drop)))]
    }

    /// A length of low iron railing, capped with snow.
    static func fence(at x: CGFloat, width: CGFloat, scale: CGFloat) -> Placed {
        let ink = Daylit.near(RGBA(0x080A16), RGBA(0x2A3538))
        let bmp = makeBitmap(width, 26, scale: scale, tone: Light.near) { ctx in
            ctx.setFillColor(ink.cg)
            ctx.fill(R(0, 5, width, 1.2))
            ctx.fill(R(0, 15, width, 1.3))
            var px: CGFloat = 1.5
            while px < width {
                ctx.fill(R(px, 2, 0.7, 16.4))
                fillPoly(ctx, [P(px - 0.6, 18.2), P(px + 0.35, 20.4), P(px + 1.3, 18.2)], ink)
                px += 3.4
            }
            var post: CGFloat = 0
            while post < width - 1 {
                fillRect(ctx, R(post, 0, 2.6, 21), ink)
                fillCircle(ctx, P(post + 1.3, 22), 1.7, ink)
                drawSnow(ctx, along: [P(post - 0.3, 23.2), P(post + 2.9, 23.2)], thick: 1.8, color: snow, seed: UInt64(post) &+ 3)
                post += 37.5
            }
            drawSnow(ctx, along: [P(0, 16.3), P(width, 16.3)], thick: 1.6, color: snow, seed: 71)
        }
        return [(2, imageLayer(bmp, origin: P(x, -3)))]
    }

    /// A bandstand hung with lights.
    static func gazebo(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W: CGFloat = 100, pad: CGFloat = 14
        func sun(_ night: UInt32, _ day: UInt32) -> RGBA { Daylit.near(RGBA(night), RGBA(day)) }
        let paint = sun(0x8E98C2, 0xF2EFE6), roofC = sun(0x243A34, 0x5F8F7C), deck = sun(0x4A5078, 0xA79C8C)
        let fx = FX()
        fx.offset = P(pad, 4)
        let bmp = makeBitmap(W + 2 * pad, 128, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: 4)
            drawGlow(ctx, at: P(W / 2, 34), radius: 60, color: RGBA(0xFFD9A0), alpha: 0.42)
            fillRect(ctx, R(8, 0, W - 16, 7), deck)
            fillRect(ctx, R(8, 6, W - 16, 1.4), sun(0x9AA6D0, 0xE6DECF))
            fillRect(ctx, R(40, -3, 20, 4), deck)                                // step
            let posts: [CGFloat] = [12, 31, 50, 69, 88]
            for px in posts {
                fillRect(ctx, R(px - 1.2, 7, 2.4, 44), paint)
                fillRect(ctx, R(px + 0.3, 7, 0.9, 44), RGBA(0x000008, lerp(0.25, 0.14, Daylit.amount)))
                var gy: CGFloat = Env.dressing.lights.garlands ? 9 : 48         // garland wound round the post
                while gy < 48 {
                    strokeLine(ctx, [P(px - 1.6, gy), P(px + 1.6, gy + 2.2)], FX.garland, 1.3)
                    gy += 4.4
                }
            }
            fillRect(ctx, R(10, 17, W - 20, 1.4), paint)                         // railing
            ctx.setFillColor(paint.with(0.85).cg)
            var bx: CGFloat = 13
            while bx < W - 12 {
                if abs(bx - 50) > 9 { ctx.fill(R(bx, 7, 0.7, 10)) }
                bx += 3.2
            }
            Env.dressing.windowPiece(ctx, P(W / 2 + 14, 7), height: 30, fx: fx, rng: &r)
            fillRect(ctx, R(6, 50, W - 12, 4), paint)
            let roof = [P(0, 54), P(W, 54), P(W / 2 + 13, 86), P(W / 2 - 13, 86)]
            clipped(ctx, to: roof) {
                vGradient(ctx, R(0, 54, W, 32), Env.cover > 0.8 ? [(0, roofC), (0.5, snow.mix(roofC, 0.3)), (1, snow)]
                                                         : [(0, roofC), (1, Env.snowy ? roofC.mix(snow, 0.55) : roofC.scaled(lerp(1.5, 1.22, Daylit.amount)))])
                if Env.cover <= 0.8 {                                            // seams in the copper
                    for i in 0...10 {
                        let t = CGFloat(i) / 10
                        strokeLine(ctx, [P(W * t, 54), P(W / 2 + (t - 0.5) * 26, 86)], roofC.scaled(0.7).with(0.5), 0.5)
                    }
                }
                fillRect(ctx, R(W / 2 + 16, 54, W, 32), RGBA(0x0A1238, 0.2))
            }
            drawSnow(ctx, along: [P(-1.5, 54), P(W + 1.5, 54)], thick: 3.6, color: snow, seed: r.next(), highlight: true)
            fillRect(ctx, R(W / 2 - 7, 86, 14, 7), paint.scaled(0.9))
            let cap = [P(W / 2 - 10, 93), P(W / 2, 105), P(W / 2 + 10, 93)]
            fillPoly(ctx, cap, roofC)
            drawSnow(ctx, along: cap, thick: 3, color: snow, seed: r.next(), highlight: true)
            strokeLine(ctx, [P(W / 2, 104), P(W / 2, 112)], paint, 0.9)
            fillCircle(ctx, P(W / 2, 112.6), 1.3, RGBA(0xFFE680))
            fx.string(ctx, [P(1, 52), P(W - 1, 52)], sag: 4.2, spacing: 4.4, span: 19, colors: FX.festive, rad: 1.0)
            Env.dressing.eaves(ctx, P(3, 50.4), P(W - 3, 50.4))
            for px in posts { Env.dressing.knot(ctx, P(px, 48.4), 2.3) }
        }
        return [(1, fx.finish(bmp, scale: scale, rng: &r).placed(at: P(g.x - W / 2 - pad, g.y - 6)))]
    }
}

extension CALayer {
    func placed(at p: CGPoint) -> CALayer {
        position = p
        return self
    }
}

// MARK: - Market

enum MarketArt {

    static let snow = ShopArt.snow
    static var wares: [String] { Env.dressing.market.wares }

    /// A stall: in winter a wooden chalet, its hatch open and glowing, and the rest of the year a canvas one.
    static func stall(at x: CGFloat, name: String, scale: CGFloat, rng: inout RNG) -> Placed {
        if Env.season != .winter && Env.holiday != .christmas { return canvasStall(at: x, name: name, scale: scale, rng: &rng) }
        var r = rng.fork()
        let W: CGFloat = 86, pad: CGFloat = 14, apron: CGFloat = 26
        let wood = r.pick([RGBA(0x6A4426), RGBA(0x5A3A22), RGBA(0x74502E)])
        let accent = r.pick(Env.dressing.market.accents)
        let cream = RGBA(0xF4EAD4)
        let fx = FX()
        fx.offset = P(pad, apron)
        let bmp = makeBitmap(W + 2 * pad, apron + 106, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: apron)
            drawPool(ctx, at: P(W / 2, -4), rx: 54, ry: 17, color: RGBA(0xFFD9A0), alpha: 0.66)
            vGradient(ctx, R(3, 0, W - 6, 57), [(0, wood.mix(RGBA(0xFFB870), 0.32)), (0.4, wood), (1, wood.scaled(0.78))])
            ctx.setFillColor(RGBA(0x000008, 0.22).cg)
            var px: CGFloat = 8.4
            while px < W - 4 {
                ctx.fill(R(px, 0, 0.5, 57))
                px += 5.4
            }
            let hatch = R(12, 18.5, W - 24, 21.5)
            drawGlow(ctx, at: P(hatch.midX, hatch.midY), radius: 46, color: RGBA(0xFFD08A), alpha: 0.3)
            vGradient(ctx, hatch, ShopArt.glassStops)
            ctx.saveGState()
            ctx.clip(to: hatch)
            fillRect(ctx, R(hatch.minX, hatch.minY + 12.6, hatch.width, 0.7), RGBA(0x6A3A1A, 0.85))
            var gx = hatch.minX + 2
            while gx < hatch.maxX - 2 {
                fillRound(ctx, R(gx, hatch.minY + 13.3, 2.5, r.range(2.6, 4.8)), 0.8, r.pick(ShopArt.wraps).with(0.9))
                gx += r.range(3.2, 4.8)
            }
            ShopArt.person(ctx, P(hatch.minX + hatch.width * r.range(0.3, 0.7), hatch.minY - 3), 16, RGBA(0x2A1A14, 0.82))
            ctx.restoreGState()
            ctx.setStrokeColor(accent.scaled(0.6).cg)
            ctx.setLineWidth(1.1)
            ctx.stroke(hatch)
            fillRect(ctx, R(8, 14.6, W - 16, 4), wood.scaled(1.4))                // the counter
            fillRect(ctx, R(8, 14.6, W - 16, 0.9), RGBA(0x000008, 0.3))
            for i in 0..<3 {                                                     // steaming cups
                let cxp = 20 + CGFloat(i) * 9 + r.range(-2, 2)
                fillRect(ctx, R(cxp - 1.1, 18.6, 2.2, 2.6), i % 2 == 0 ? RGBA(0xD8242F) : cream)
                strokeLine(ctx, [P(cxp, 21.6), P(cxp + 0.9, 23.4), P(cxp - 0.4, 25.2)], RGBA(0xFFFFFF, 0.45), 0.4)
            }
            var sx: CGFloat = 10                                                 // striped valance over the hatch
            var k = 0
            while sx < W - 10 {
                let wdt = min(5.4, W - 10 - sx)
                let c = k % 2 == 0 ? accent : cream
                fillRect(ctx, R(sx, 40.6, wdt, 3.6), c)
                ctx.saveGState()
                ctx.clip(to: R(sx, 37.6, wdt, 3))
                fillEllipse(ctx, R(sx, 37.9, wdt, 5.4), c.scaled(0.85))
                ctx.restoreGState()
                sx += 5.4
                k += 1
            }
            let board = R(9, 45.4, W - 18, 10.4)
            fillRound(ctx, board, 1.6, accent.scaled(0.78))
            drawPool(ctx, at: P(board.midX, board.maxY), rx: 30, ry: 9, color: RGBA(0xFFE2B0), alpha: 0.32)
            drawLabel(ctx, name, font: fittedFont("Rockwell-Bold", name, maxWidth: board.width - 6, maxSize: 7.4), center: P(board.midX, board.midY), color: cream)
            let roof = [P(-5, 56), P(W / 2, 87), P(W + 5, 56)]
            fillPoly(ctx, roof, wood.scaled(0.58))
            ctx.setLineJoin(.miter)
            strokeLine(ctx, roof, wood.scaled(1.25), 1.8)
            drawGlow(ctx, at: P(W / 2, 68), radius: 13, color: RGBA(0xFFE680), alpha: 0.8)
            if Env.holiday == .christmas { fillPoly(ctx, starPoints(P(W / 2, 68), 5.6, 2.3), RGBA(0xFFF0A0)) } else { Env.dressing.motif(ctx, P(W / 2, 67), 5, RGBA(0xFFF0A0)) }
            drawSnow(ctx, along: roof, thick: 6.6, color: snow, seed: r.next(), highlight: true)
            fx.string(ctx, [P(-3, 54.6), P(W + 3, 54.6)], sag: 2.8, spacing: 4.4, span: 30, colors: r.chance(0.5) ? FX.warmWhite : FX.festive, rad: 1.0)
            fx.string(ctx, [P(8, 14.2), P(W - 8, 14.2)], sag: 2.2, spacing: 3.8, span: 23, colors: FX.pair, rad: 0.8,
                      wire: FX.garland, wireWidth: FX.garlandWidth(2.0))
            for lx: CGFloat in [6.5, W - 6.5] {                                   // lanterns
                drawGlow(ctx, at: P(lx, 33), radius: 11, color: RGBA(0xFFD890), alpha: 0.6)
                fillRect(ctx, R(lx - 1.2, 31.2, 2.4, 3.8), RGBA(0xFFF0C8))
                fillRect(ctx, R(lx - 1.7, 35, 3.4, 0.9), RGBA(0x0A0A12))
            }
        }
        return [(1, fx.finish(bmp, scale: scale, rng: &r).placed(at: P(x - pad, -apron)))]
    }

    /// The way in: two garlanded posts and a sign ringed with lamps.
    static func arch(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W: CGFloat = 176, pad: CGFloat = 18, apron: CGFloat = 20
        let fx = FX()
        fx.offset = P(pad, apron)
        let look = Env.dressing.market
        let bmp = makeBitmap(W + 2 * pad, apron + 156, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: apron)
            drawPool(ctx, at: P(W / 2, -3), rx: 96, ry: 15, color: RGBA(0xFFD9A0), alpha: 0.4)
            let post = Env.season == .winter || Env.holiday == .christmas ? Daylit.near(RGBA(0x1C3A2C), RGBA(0x2E6048)) : Daylit.near(RGBA(0x4A3A26), RGBA(0x9A7248))
            for px: CGFloat in [10, W - 10] {
                fillRect(ctx, R(px - 4, 0, 8, 96), post)
                if !Env.isNight { fillRect(ctx, R(px - 4, 0, 1.6, 96), RGBA(0xFFFFFF, 0.16)) }
                fillRect(ctx, R(px + 1.4, 0, 2.6, 96), RGBA(0x000008, 0.28))
                var gy: CGFloat = 4
                var i = 0
                while gy < 90 {
                    if let leaf = Env.dressing.lights.garland { strokeLine(ctx, [P(px - 4.6, gy), P(px + 4.6, gy + 5)], leaf.scaled(1.4), 2.0) }
                    fx.bulb(P(px + (i % 2 == 0 ? -2.2 : 2.2), gy + 2.6), FX.warmWhite[i % FX.warmWhite.count], rad: 0.85)
                    gy += 7
                    i += 1
                }
                drawSnow(ctx, along: [P(px - 6, 0.5), P(px + 6, 0.5)], thick: 3, color: snow, seed: r.next())
            }
            let board = R(2, 94, W - 4, 27)
            fillRound(ctx, board, 5, RGBA(0x3A2A14))
            fillRound(ctx, board.insetBy(dx: 2, dy: 2), 3.6, look.board)
            let title = look.title
            drawLitLabel(ctx, title, font: fittedFont("Rockwell-Bold", title, maxWidth: board.width - 26, maxSize: 15, kern: 0.8),
                         center: P(board.midX, board.midY - 0.4), color: look.ink, blur: 4 * scale, core: 0.6, kern: 0.8, tone: Light.near)
            var bx = board.minX + 5
            while bx < board.maxX - 4 {                                           // lamps round the sign
                fx.bulb(P(bx, board.maxY - 2.1), RGBA(0xFFE9B0), rad: 0.9)
                fx.bulb(P(bx, board.minY + 2.1), RGBA(0xFFE9B0), rad: 0.9)
                bx += 5.3
            }
            drawSnow(ctx, along: [P(board.minX + 3, board.maxY), P(board.maxX - 3, board.maxY)], thick: 4.6, color: snow, seed: r.next(), highlight: true)
            drawGlow(ctx, at: P(W / 2, 136), radius: 26, color: RGBA(0xFFE680), alpha: 0.8)
            if Env.holiday == .christmas { fillPoly(ctx, starPoints(P(W / 2, 136), 12, 5), RGBA(0xFFF0A0)) } else { Env.dressing.motif(ctx, P(W / 2, 134), 11, look.ink) }
            fx.string(ctx, [P(14, 93), P(W - 14, 93)], sag: 6, spacing: 4.6, span: (W - 28) / 3, colors: FX.pair, rad: 1.0,
                      wire: FX.garland, wireWidth: FX.garlandWidth(2.8))
            for i in 0...3 { Env.dressing.knot(ctx, P(14 + (W - 28) * CGFloat(i) / 3, 92.4), 3.2) }
        }
        return [(1, fx.finish(bmp, scale: scale, rng: &r, pattern: 0).placed(at: P(x - pad, -apron)))]
    }

    /// A pole, with two strings of lamps swooping to where the next pole stands.
    static func festoon(at x: CGFloat, span: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let pad: CGFloat = 10
        let fx = FX()
        fx.offset = P(pad, 0)
        let bmp = makeBitmap(span + 2 * pad, 140, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: 0)
            fillRect(ctx, R(-1.4, 0, 2.8, 124), Daylit.near(RGBA(0x15120E), RGBA(0x4E443A)))
            fillRect(ctx, R(0.3, 0, 1.1, 124), RGBA(0x4A4238, 0.6))
            fillCircle(ctx, P(0, 125.4), 2.2, RGBA(0x15120E))
            drawSnow(ctx, along: [P(-2.2, 126.6), P(2.2, 126.6)], thick: 1.8, color: snow, seed: r.next())
            if span > 4 {
                fx.string(ctx, [P(0, 121), P(span, 121)], sag: span * 0.12, spacing: 7, span: span, colors: FX.warmWhite, rad: 1.3)
                fx.string(ctx, [P(0, 108), P(span, 108)], sag: span * 0.075, spacing: 8, span: span, colors: FX.festive, rad: 1.15)
            }
        }
        return [(2, fx.finish(bmp, scale: scale, rng: &r).placed(at: P(x - pad, 0)))]
    }
}

// MARK: - Nathan Phillips Square

enum SquareArt {

    static let snow = ShopArt.snow

    static func skater(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, facing f: CGFloat, rng r: inout RNG) {
        let coat = r.pick([RGBA(0xC8202C), RGBA(0x1F6A45), RGBA(0x2A5FC0), RGBA(0xE0B040), RGBA(0x8A3AB0), RGBA(0xE8E0D0)])
        let knit = r.pick([RGBA(0xF2F2F2), RGBA(0xD8242F), RGBA(0x38C070), RGBA(0xFFCF3D)])
        let dark = RGBA(0x10121E)
        let hip = P(b.x, b.y + h * 0.46)
        ctx.setLineCap(.round)
        strokeLine(ctx, [hip, P(b.x + f * h * 0.2, b.y + h * 0.03)], dark, h * 0.09)
        strokeLine(ctx, [hip, P(b.x - f * h * 0.26, b.y + h * 0.1)], dark, h * 0.09)
        strokeLine(ctx, [P(b.x + f * h * 0.13, b.y), P(b.x + f * h * 0.3, b.y)], RGBA(0xE8EEF8), 0.5)
        fillRound(ctx, R(b.x - h * 0.13, b.y + h * 0.4, h * 0.26, h * 0.36), h * 0.09, coat)
        strokeLine(ctx, [P(b.x, b.y + h * 0.7), P(b.x + f * h * 0.26, b.y + h * 0.56)], coat.scaled(0.8), h * 0.07)
        strokeLine(ctx, [P(b.x, b.y + h * 0.7), P(b.x - f * h * 0.24, b.y + h * 0.6)], coat.scaled(0.8), h * 0.07)
        strokeLine(ctx, [P(b.x, b.y + h * 0.76), P(b.x - f * h * 0.3, b.y + h * 0.72)], knit, h * 0.06)       // scarf, trailing
        ctx.setLineCap(.butt)
        fillCircle(ctx, P(b.x + f * h * 0.02, b.y + h * 0.86), h * 0.09, RGBA(0xEDC2A2))
        ctx.saveGState()
        ctx.clip(to: R(b.x - h * 0.2, b.y + h * 0.87, h * 0.4, h * 0.2))
        fillCircle(ctx, P(b.x + f * h * 0.02, b.y + h * 0.87), h * 0.1, knit)
        ctx.restoreGState()
        fillCircle(ctx, P(b.x + f * h * 0.02, b.y + h * 0.99), h * 0.035, .white)
    }

    /// The pool and the three arches over it. In winter it is a rink, with people skating.
    static func rink(at x: CGFloat, width: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        guard Env.dressing.frozen else { return pool(at: x, width: width, scale: scale, rng: &rng) }
        var r = rng.fork()
        let drop: CGFloat = 12
        let fx = FX()
        fx.offset = P(0, drop)
        let bmp = makeBitmap(width, drop + 112, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: 0, y: drop)
            // ice
            let ice = R(8, -6, width - 16, 17)
            ctx.saveGState()
            ctx.addPath(CGPath(roundedRect: ice, cornerWidth: 8, cornerHeight: 8, transform: nil))
            ctx.clip()
            vGradient(ctx, ice, [(0, RGBA(0x7EA8E0)), (0.6, RGBA(0xB4D2F6)), (1, RGBA(0xDCEEFF))])
            for _ in 0..<Int(width / 26) {                                       // lights mirrored in the ice
                let sx = r.range(ice.minX, ice.maxX)
                drawPool(ctx, at: P(sx, ice.midY), rx: r.range(10, 26), ry: 9, color: r.pick([RGBA(0xFFE2A0), RGBA(0xFF6A6A), RGBA(0x6AFFA0), RGBA(0xFFFFFF)]), alpha: 0.3)
            }
            ctx.setStrokeColor(RGBA(0xFFFFFF, 0.5).cg)                            // skate marks
            ctx.setLineWidth(0.3)
            for _ in 0..<Int(width / 14) {
                let sx = r.range(ice.minX + 10, ice.maxX - 10), sy = r.range(ice.minY + 2, ice.maxY - 2)
                ctx.move(to: P(sx, sy))
                ctx.addQuadCurve(to: P(sx + r.range(12, 34), sy + r.range(-2, 2)), control: P(sx + 12, sy + r.range(-4, 4)))
            }
            ctx.strokePath()
            ctx.restoreGState()
            ctx.addPath(CGPath(roundedRect: ice, cornerWidth: 8, cornerHeight: 8, transform: nil))
            ctx.setStrokeColor(RGBA(0xF4F8FF, 0.9).cg)
            ctx.setLineWidth(1.3)
            ctx.strokePath()

            // the arches
            let n = 3
            let s = (width - 40) / CGFloat(n)
            for i in 0..<n {
                let x0 = 20 + CGFloat(i) * s - 8, x1 = 20 + CGFloat(i + 1) * s + 8
                var pts: [CGPoint] = []
                for k in 0...36 {
                    let t = CGFloat(k) / 36
                    pts.append(P(lerp(x0, x1, t), 9 + 88 * 4 * t * (1 - t)))
                }
                ctx.setLineJoin(.round)
                strokeLine(ctx, pts, RGBA(0x5E6A98), 4.6)
                strokeLine(ctx, pts.map { P($0.x, $0.y + 1.4) }, RGBA(0x9AA8D6), 1.4)
                drawSnow(ctx, along: Array(pts[13...23]), thick: 2.8, color: snow, seed: r.next())
                for k in 1..<36 {
                    let p = pts[k]
                    fx.bulb(P(p.x, p.y - 3.2), RGBA(0xFFE9B0), rad: 1.05)
                }
            }
            // skaters
            for _ in 0..<max(4, Int(width / 60)) {
                skater(ctx, P(r.range(ice.minX + 16, ice.maxX - 16), r.range(-2, 7)), r.range(17, 22), facing: r.chance(0.5) ? 1 : -1, rng: &r)
            }
        }
        return [(0, fx.finish(bmp, scale: scale, rng: &r, pattern: 1).placed(at: P(x, -drop)))]
    }

    /// The illuminated TORONTO sign, changing colour, with snow on every letter.
    static func torontoSign(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> (layers: Placed, width: CGFloat, tops: [CGFloat], topY: CGFloat) {
        var r = rng.fork()
        let font = makeFont("HelveticaNeue-CondensedBlack", 58)
        let cap = CTFontGetCapHeight(font)
        let letters = "TORONTO".map { String($0) }
        let gap: CGFloat = 3.4
        var xs: [(CGFloat, CGFloat)] = []                                        // left edge and width of each letter
        var cursor: CGFloat = 0
        for l in letters {
            let w = textWidth(l, font)
            xs.append((cursor, w))
            cursor += w + gap
        }
        let leafSize: CGFloat = cap * 1.06
        let total = cursor + leafSize * 1.06
        let pad: CGFloat = 26, baseY: CGFloat = 20, plinth: CGFloat = 6
        let size = CGSize(width: total + 2 * pad, height: baseY + plinth + cap + 34)
        let leafBase = P(cursor + leafSize * 0.54, plinth - 0.5)

        func pass(_ ctx: CGContext, _ draw: (Int, String, CGPoint) -> Void) {
            for (i, l) in letters.enumerated() {
                draw(i, l, P(xs[i].0 + xs[i].1 / 2, plinth + cap / 2))
            }
        }
        let lift = signLift, afloat = lift > 0
        let mirror = R(-5, -lift + 3.6, total + 10, lift - 4.2)                  // the water in front of it
        let base = makeBitmap(size.width, size.height, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: baseY)
            drawPool(ctx, at: P(total / 2, -4), rx: total * 0.62, ry: 18, color: RGBA(0xFFE9D0), alpha: 0.5)
            fillRect(ctx, R(-5, 0, total + 10, plinth), RGBA(0x10121E))
            fillRect(ctx, R(-5, plinth - 1, total + 10, 1), RGBA(0x4A5078))
            pass(ctx) { _, l, c in                                               // the depth of each letter
                drawLabel(ctx, l, font: font, center: P(c.x + 2.4, c.y - 1.6), color: RGBA(0x0A0C18))
                drawLabel(ctx, l, font: font, center: P(c.x + 1.2, c.y - 0.8), color: RGBA(0x0A0C18))
            }
            fillPoly(ctx, mapleLeaf(P(leafBase.x + 2.4, leafBase.y - 1.6), leafSize), RGBA(0x0A0C18))
            if !Env.isNight {                                                    // white faces, or the town shows through as the colours change
                let face = Daylit.near(RGBA(0x10121E), RGBA(0xE6E8EC))
                pass(ctx) { _, l, c in drawLabel(ctx, l, font: font, center: c, color: face) }
                fillPoly(ctx, mapleLeaf(leafBase, leafSize), Daylit.near(RGBA(0x10121E), RGBA(0xFF3040)))
            }
        }
        func lit(_ colors: [RGBA]) -> CALayer {
            let b = makeBitmap(size.width, size.height, scale: scale) { ctx in
                ctx.translateBy(x: pad, y: baseY)
                if afloat {
                    reflect(ctx, mirror) {
                        pass(ctx) { i, l, c in drawLabel(ctx, l, font: font, center: c, color: colors[i % colors.count]) }
                        fillPoly(ctx, mapleLeaf(leafBase, leafSize), RGBA(0xFF3040))
                    }
                }
                ctx.saveGState()
                pass(ctx) { i, l, c in
                    let col = colors[i % colors.count]
                    ctx.setShadow(offset: .zero, blur: 9 * scale, color: col.with(0.9 * Light.lamp).cg)
                    drawLabel(ctx, l, font: font, center: c, color: col)
                }
                ctx.setShadow(offset: .zero, blur: 9 * scale, color: RGBA(0xFF3040, 0.9 * Light.lamp).cg)
                fillPoly(ctx, mapleLeaf(leafBase, leafSize), RGBA(0xFF3040))
                ctx.restoreGState()
                pass(ctx) { i, l, c in
                    let col = colors[i % colors.count]
                    ctx.saveGState()                                              // brighter toward the top of each face
                    ctx.clip(to: R(xs[i].0 - 1, plinth + cap * 0.45, xs[i].1 + 2, cap * 0.6))
                    drawLabel(ctx, l, font: font, center: c, color: col.mix(.white, 0.42))
                    ctx.restoreGState()
                }
                clipped(ctx, to: mapleLeaf(leafBase, leafSize)) {
                    fillRect(ctx, R(leafBase.x - leafSize, plinth + cap * 0.5, leafSize * 2, cap), RGBA(0xFF7078))
                }
            }
            return imageLayer(b, origin: .zero)
        }
        let caps = makeBitmap(size.width, size.height, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: baseY)
            let top = plinth + cap
            for (i, l) in letters.enumerated() {
                let (lx, w) = xs[i]
                switch l {
                case "O":
                    drawSnow(ctx, along: [P(lx + w * 0.16, top - 3.4), P(lx + w * 0.34, top - 0.6), P(lx + w * 0.5, top + 0.4),
                                          P(lx + w * 0.66, top - 0.6), P(lx + w * 0.84, top - 3.4)], thick: 3.2, color: snow, seed: r.next(), highlight: true)
                case "N":
                    drawSnow(ctx, along: [P(lx + 1, top), P(lx + w * 0.34, top)], thick: 3, color: snow, seed: r.next(), highlight: true)
                    drawSnow(ctx, along: [P(lx + w * 0.66, top), P(lx + w - 1, top)], thick: 3, color: snow, seed: r.next(), highlight: true)
                case "R":
                    drawSnow(ctx, along: [P(lx + 1, top), P(lx + w * 0.72, top), P(lx + w * 0.9, top - 3)], thick: 3.2, color: snow, seed: r.next(), highlight: true)
                default:
                    drawSnow(ctx, along: [P(lx + 0.6, top), P(lx + w - 0.6, top)], thick: 3.4, color: snow, seed: r.next(), highlight: true)
                }
            }
            drawSnow(ctx, along: [P(-6, plinth), P(-1, plinth)], thick: 2.2, color: snow, seed: r.next())
            drawSnow(ctx, along: [P(total + 1, plinth), P(total + 6, plinth)], thick: 2.2, color: snow, seed: r.next())
        }
        let container = plainLayer()
        container.bounds = CGRect(origin: .zero, size: size)
        container.addSublayer(imageLayer(base, origin: .zero))
        let white = RGBA(0xFFF4DC), flood = Env.dressing.flood
        let shows = [lit(flood), lit([white]),
                     lit([RGBA(0xFF3040), RGBA(0xFF9A2A), RGBA(0xFFE23A), RGBA(0x30E878), RGBA(0x30C8FF), RGBA(0x5A7CFF), RGBA(0xD060FF)]),
                     lit(FX.festive)]
        for l in shows { container.addSublayer(l) }
        cycleFade(shows, hold: 6, fade: 1.6, phase: r.unit())
        container.addSublayer(imageLayer(caps, origin: .zero))
        container.position = P(x - pad, -baseY + lift)
        return ([(1, container)], total, xs.map { $0.0 + $0.1 / 2 }, plinth + cap + 2 + lift)
    }
}
