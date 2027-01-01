import AppKit
import QuartzCore

/// People dressed for the cold, a little smaller than life like everybody on this street.
enum WinterFolk {

    static let coats = [RGBA(0xC8303A), RGBA(0x2E62A8), RGBA(0x2A8A7A), RGBA(0xE0A030), RGBA(0x7A4AA8), RGBA(0xD8D2C4), RGBA(0x3A4A66), RGBA(0xE06A8A)]
    static let knits = [RGBA(0xF4EEDC), RGBA(0xD8303A), RGBA(0x38A878), RGBA(0xF2C84A), RGBA(0x4A8AE0), RGBA(0xB48AE8)]
    static let skin = [RGBA(0xF0C8A6), RGBA(0xD8A07A), RGBA(0xA8704A), RGBA(0x7A4A30), RGBA(0xF4D4B8)]
    private static let dark = RGBA(0x10121E)

    enum Stance { case stand, walk, trudge, sit, ski }

    /// Somebody `h` tall standing at `b`, facing `f`. `hand` and `other` are where their hands go, from the shoulder in heights.
    static func person(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, facing f: CGFloat, _ stance: Stance = .stand, hand: CGPoint = P(0.14, -0.26), other: CGPoint = P(-0.12, -0.28), rng r: inout RNG) {
        let coat = r.pick(coats), knit = r.pick(knits), face = r.pick(skin)
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(b.x + f * x * h, b.y + y * h) }
        let sit = stance == .sit, drop: CGFloat = sit ? 0.28 : 0, lean: CGFloat = stance == .trudge ? 0.1 : stance == .ski ? 0.07 : 0
        ctx.saveGState()
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let legs: [(CGPoint, CGPoint)]
        switch stance {
        case .stand: legs = [(q(-0.07, 0.03), q(-0.02, 0.03)), (q(0.07, 0.03), q(0.13, 0.03))]
        case .walk, .trudge: legs = [(q(0.17, 0.03), q(0.23, 0.04)), (q(-0.17, 0.05), q(-0.12, 0.03))]
        case .ski: legs = [(q(0.2, 0.05), q(0.24, 0.05)), (q(-0.2, 0.08), q(-0.15, 0.06))]
        case .sit: legs = [(q(0.3, 0.1), q(0.36, 0.16)), (q(0.26, 0.07), q(0.33, 0.12))]
        }
        let hip = q(0, 0.42 - drop)
        for (a, toe) in legs {
            strokeLine(ctx, [hip, a], dark.mix(RGBA(0x2A3A5E), 0.5), h * 0.1)
            strokeLine(ctx, [a, toe], dark, h * 0.09)
        }
        let sh = q(lean, 0.72 - drop)
        strokeLine(ctx, [sh, P(sh.x + f * other.x * h, sh.y + other.y * h)], coat.scaled(0.68), h * 0.085)
        let hem = 0.36 - drop
        fillPoly(ctx, [q(-0.15, hem), q(0.15, hem), q(0.12 + lean, 0.76 - drop), q(-0.1 + lean, 0.76 - drop)], coat)
        fillPoly(ctx, [q(-0.15, hem), q(-0.03, hem), q(-0.02 + lean, 0.76 - drop), q(-0.1 + lean, 0.76 - drop)], coat.scaled(0.78))
        let far = P(sh.x + f * hand.x * h, sh.y + hand.y * h)
        strokeLine(ctx, [sh, far], coat.scaled(0.88), h * 0.085)
        fillCircle(ctx, far, h * 0.05, knit)
        let c = q(lean * 1.35 + 0.01, 0.86 - drop)
        fillCircle(ctx, c, h * 0.1, face)
        strokeLine(ctx, [q(-0.1 + lean, 0.765 - drop), q(0.11 + lean, 0.765 - drop)], knit, h * 0.075)
        ctx.saveGState()
        ctx.clip(to: R(c.x - h * 0.2, c.y + h * 0.015, h * 0.4, h * 0.2))
        fillCircle(ctx, P(c.x, c.y + h * 0.012), h * 0.112, knit)
        ctx.restoreGState()
        fillCircle(ctx, P(c.x, c.y + h * 0.135), h * 0.036, .white)
        fillCircle(ctx, P(c.x + f * h * 0.045, c.y - h * 0.005), max(0.25, h * 0.014), dark)
        ctx.restoreGState()
    }
}

/// The places winter adds to the street: an ice festival, and a hill to go down. Positions are in the
/// storefront strip's units, y = 0 being the sidewalk. Planes: 0 behind, 1 the things themselves, 2 in front.
enum WinterPlaces {

    private static let snow = ShopArt.snow
    private static let glows = [RGBA(0x2FE0D0), RGBA(0x4A9CFF), RGBA(0xA676FF), RGBA(0xFF7AC0)]

    // MARK: - Ice

    /// Clear ice: pale where the light gets into it, blue where it is thick, bright along the edges that face up and left.
    private static func carve(_ ctx: CGContext, _ paths: [CGPath], height: CGFloat, seed: UInt64) {
        var r = RNG(seed)
        for p in paths {
            let box = p.boundingBoxOfPath.insetBy(dx: -1, dy: -1)
            ctx.saveGState()
            ctx.addPath(p)
            ctx.clip()
            vGradient(ctx, box, [(0, RGBA(0x4E86C8, 0.9)), (0.4, RGBA(0x86B6E8, 0.8)), (1, RGBA(0xD6ECFF, 0.9))])
            ctx.setLineJoin(.round)
            for _ in 0..<max(3, Int(box.width * box.height / 180)) {              // flaws and facets inside
                let a = P(r.range(box.minX, box.maxX), r.range(box.minY, box.maxY)), l = r.range(3, 11)
                strokeLine(ctx, [a, P(a.x + l * 0.5, a.y + l), P(a.x + l * 0.9, a.y + l * 0.6)], RGBA(0xFFFFFF, r.range(0.12, 0.34)), 0.45)
            }
            for _ in 0..<max(2, Int(box.width * box.height / 260)) { fillCircle(ctx, P(r.range(box.minX, box.maxX), r.range(box.minY, box.maxY)), r.range(0.25, 0.6), RGBA(0xFFFFFF, 0.5)) }
            for (dx, dy, c, w) in [(CGFloat(-1.3), CGFloat(1.3), RGBA(0x1E4A94, 0.4), CGFloat(3.2)), (1.1, -1.1, RGBA(0xFFFFFF, 0.8), 1.8)] {
                ctx.saveGState()
                ctx.translateBy(x: dx, y: dy)
                ctx.addPath(p)
                ctx.setStrokeColor(c.cg)
                ctx.setLineWidth(w)
                ctx.strokePath()
                ctx.restoreGState()
            }
            ctx.restoreGState()
            ctx.addPath(p)
            ctx.setStrokeColor(RGBA(0xF2FAFF, 0.75).cg)
            ctx.setLineWidth(0.55)
            ctx.strokePath()
        }
    }

    struct Piece {
        let name: String
        let width: CGFloat, height: CGFloat
        var plinth: CGFloat = 9
        /// Drawn over the plain ice: eyes, lettering, courses of blocks.
        var detail: ((CGContext) -> Void)? = nil
        /// About the middle of the foot.
        let paths: [CGPath]
    }

    /// The sculpture on its block of snow, with four colours of light taking turns inside it.
    static func sculpture(_ piece: Piece, at x: CGFloat, scale: CGFloat, phase: CGFloat) -> Placed {
        let pad: CGFloat = 26, W = piece.width + pad * 2, H = piece.height + piece.plinth + 24, drop: CGFloat = 12
        let key = "winter-ice-\(piece.name)-\(Int(scale * 100))", foot = P(W / 2, drop + piece.plinth)
        let body = ArtCache.bitmap(key) {
            makeBitmap(W, H + drop, scale: scale, tone: Light.near) { ctx in
                if piece.plinth > 0 {
                    let b = R(pad + 2, drop - 3, piece.width - 4, piece.plinth + 3)
                    ctx.saveGState()
                    ctx.addPath(CGPath(roundedRect: b, cornerWidth: 3.4, cornerHeight: 3.4, transform: nil))
                    ctx.clip()
                    vGradient(ctx, b, [(0, RGBA(0x8C9CD8)), (0.6, RGBA(0xC9D6F8)), (1, RGBA(0xF2F6FF))])
                    ctx.restoreGState()
                }
                drawSnow(ctx, along: [P(pad - 8, drop - 3), P(W - pad + 8, drop - 3)], thick: 4.4, color: snow, seed: 41)
                ctx.translateBy(x: foot.x, y: foot.y)
                carve(ctx, piece.paths, height: piece.height, seed: UInt64(piece.width * 7 + piece.height))
                piece.detail?(ctx)
            }
        }
        var out: Placed = [(1, imageLayer(body, origin: P(x - pad, -drop)))]
        let strength = 0.16 + 0.84 * Light.lamp
        let low = min(scale, 1.6)
        let lit = glows.enumerated().map { i, c -> CALayer in
            let b = ArtCache.bitmap(key + "-glow\(i)") {
                makeBitmap(W, H + drop, scale: low) { ctx in
                    drawPool(ctx, at: P(W / 2, drop - 3), rx: W * 0.5, ry: 9, color: c, alpha: 0.7)
                    drawGlow(ctx, at: P(W / 2, drop + piece.height * 0.45), radius: min(W / 2, piece.height * 0.8), color: c, alpha: 0.22)
                    ctx.translateBy(x: foot.x, y: foot.y)
                    ctx.saveGState()
                    for p in piece.paths { ctx.addPath(p) }
                    ctx.clip(using: .winding)
                    vGradient(ctx, R(-W / 2, -2, W, piece.height + 4), [(0, c.with(0.62 * strength)), (0.35, c.with(0.3 * strength)), (1, c.with(0.1 * strength))])
                    drawGlow(ctx, at: P(0, 0), radius: piece.height * 0.7, color: c.mix(.white, 0.35), alpha: 0.55)
                    ctx.restoreGState()
                }
            }
            return imageLayer(b, origin: P(x - pad, -drop))
        }
        cycleFade(lit, hold: 5, fade: 3.4, phase: phase)
        out += lit.map { (1, $0) }
        return out
    }

    private static func poly(_ pts: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts)
        p.closeSubpath()
        return p
    }
    private static func bar(_ pts: [CGPoint], _ w: CGFloat) -> CGPath {
        QuackArt.smooth(pts, closed: false).copy(strokingWithWidth: w, lineCap: .round, lineJoin: .round, miterLimit: 4)
    }
    private static func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ k: CGFloat = 1.2) -> CGPath {
        CGPath(roundedRect: R(x, y, w, h), cornerWidth: min(k, w / 2), cornerHeight: min(k, h / 2), transform: nil)
    }

    static let swan = Piece(name: "swan", width: 104, height: 78, paths: [
        QuackArt.smooth([P(-36, 10), P(-31, 24), P(-10, 27), P(14, 31), P(46, 46), P(40, 24), P(28, 5), P(0, 0), P(-26, 2)]),
        bar([P(-28, 16), P(-42, 30), P(-31, 46), P(-22, 58), P(-29, 69)], 8.5),
        QuackArt.ellipse(P(-32, 70), 7.4, 5.4, rot: 0.2),
        poly([P(-37, 73), P(-37, 67), P(-48, 66)]),
        QuackArt.smooth([P(-14, 12), P(-6, 32), P(14, 42), P(32, 58), P(33, 40), P(26, 22), P(10, 10)]),
        QuackArt.smooth([P(-4, 12), P(6, 26), P(20, 34), P(28, 42), P(25, 26), P(14, 12)]),
    ])

    static let moose = Piece(name: "moose", width: 124, height: 92, paths: [
        box(-15, 0, 7, 36, 2), box(24, 0, 7, 36, 2),
        box(-25, 0, 7, 36, 2), box(33, 0, 7, 36, 2),
        QuackArt.smooth([P(-30, 44), P(-22, 60), P(-8, 64), P(12, 57), P(36, 56), P(44, 46), P(40, 32), P(18, 29), P(-6, 27), P(-24, 31)]),
        QuackArt.smooth([P(-20, 60), P(-32, 68), P(-46, 62), P(-58, 47), P(-56, 39), P(-46, 41), P(-36, 48), P(-22, 42)]),
        bar([P(-34, 44), P(-35, 36)], 4.4),
        poly([P(-37, 66), P(-46, 72), P(-57, 70), P(-61, 78), P(-55, 76), P(-55, 87), P(-49, 79), P(-45, 90), P(-41, 79), P(-37, 85), P(-34, 70)]),
        poly([P(-30, 66), P(-23, 71), P(-12, 68), P(-5, 75), P(-11, 75), P(-9, 86), P(-17, 78), P(-20, 89), P(-25, 78), P(-29, 84), P(-32, 70)]),
    ])

    static let tower = Piece(name: "tower", width: 62, height: 166, paths: [
        poly([P(-15, 0), P(-4.6, 30), P(-2.9, 104), P(2.9, 104), P(4.6, 30), P(15, 0), P(5, 0), P(0, 15), P(-5, 0)]),
        QuackArt.smooth([P(-9, 103), P(-15, 108), P(-14, 113), P(-7, 117), P(7, 117), P(14, 113), P(15, 108), P(9, 103)]),
        box(-2.1, 117, 4.2, 20), box(-5, 126, 10, 4.6, 2), box(-1, 137, 2, 28, 1),
    ])

    static let quack = Piece(name: "quack", width: 104, height: 106, detail: { ctx in
        for (x, rx) in [(CGFloat(-10), CGFloat(3)), (11, 2.8)] {
            ctx.addPath(QuackArt.ellipse(P(x, 69), rx, 4.4))
            ctx.setFillColor(RGBA(0x143468).cg)
            ctx.fillPath()
            fillCircle(ctx, P(x - 1, 70.6), 1.2, .white)
        }
        QuackArt.crease(ctx, [P(-13, 57), P(0, 54.6), P(13, 57.4)], RGBA(0x2A5AA0), 1.1)
    }, paths: [
        QuackArt.ellipse(P(-14, 2), 12, 4.4), QuackArt.ellipse(P(14, 2), 12, 4.4),
        QuackArt.smooth([P(-27, 20), P(-24, 40), P(-12, 50), P(12, 50), P(24, 40), P(27, 20), P(16, 4), P(-16, 4)]),
        QuackArt.ellipse(P(-30, 29), 8, 15, rot: -0.34), QuackArt.ellipse(P(30, 31), 8, 15, rot: 0.5),
        QuackArt.ellipse(P(0, 66), 25, 21.5),
        QuackArt.smooth([P(-19, 58), P(-8, 64), P(0, 62.4), P(8, 64), P(19, 58.6), P(12, 51), P(0, 48.6), P(-12, 51)]),
        QuackArt.smooth([P(-19, 84), P(-15, 95), P(0, 100), P(15, 95), P(19, 84)]),
        box(-21.5, 79, 43, 7.6, 3.4), QuackArt.ellipse(P(0, 101), 5.2, 5),
    ])

    static let gate: Piece = {
        var paths: [CGPath] = []
        var arch = [P(-46, 90), P(-46, 30)]
        for k in 0...14 {
            let a = CGFloat.pi * (1 - CGFloat(k) / 14)
            arch.append(P(cos(a) * 32, 32 + sin(a) * 30))
        }
        arch += [P(46, 30), P(46, 90)]
        paths.append(poly(arch))
        for k in 0..<6 { paths.append(box(-44 + CGFloat(k) * 15.6, 90, 9.6, 7)) }
        for sx: CGFloat in [-1, 1] {
            paths.append(box(sx * 60 - 15, 0, 30, 100))
            for k in 0..<3 { paths.append(box(sx * 60 - 17 + CGFloat(k) * 12.4, 99, 9, 8)) }
            paths.append(poly([P(sx * 60 - 11, 106), P(sx * 60 + 11, 106), P(sx * 60, 134)]))
        }
        return Piece(name: "gate", width: 160, height: 136, plinth: 0, detail: { ctx in
            // the courses it is built in
            for sx: CGFloat in [-60, 60] {
                for row in 1..<9 {
                    let y = CGFloat(row) * 11.2
                    fillRect(ctx, R(sx - 15, y, 30, 0.6), RGBA(0x3E74BC, 0.5))
                    fillRect(ctx, R(sx + (row % 2 == 0 ? -6 : 5), y - 11, 0.6, 11), RGBA(0x3E74BC, 0.5))
                }
                fillRound(ctx, R(sx - 3.4, 62, 6.8, 14), 3.4, RGBA(0x24509A, 0.8))
                strokeLine(ctx, [P(sx, 133), P(sx, 146)], RGBA(0x20283E), 0.8)
                fillPoly(ctx, [P(sx, 146), P(sx, 139), P(sx + 10, 142.4)], RGBA(0xD8303A))
            }
            fillRound(ctx, R(-41, 68.4, 82, 16.6), 3, RGBA(0x143A7C, 0.9))
            drawLitLabel(ctx, "ICE FESTIVAL", font: fittedFont("Copperplate-Bold", "ICE FESTIVAL", maxWidth: 74, maxSize: 12), center: P(0, 76.8), color: RGBA(0xBFE6FF), blur: 4, core: 0.8)
            drawSnow(ctx, along: [P(-46, 97), P(46, 97)], thick: 2.4, color: snow, seed: 6)
            for sx: CGFloat in [-60, 60] { drawSnow(ctx, along: [P(sx - 17, 107), P(sx + 17, 107)], thick: 2.4, color: snow, seed: 7) }
        }, paths: paths)
    }()

    /// A block of ice with somebody still at work on it: for now only a tail and one ear have come out.
    static func sculptor(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let bmp = makeBitmap(92, 84, scale: scale, tone: Light.near) { ctx in
            let block = QuackArt.smooth([P(37, 12), P(38, 44), P(44, 56), P(50, 50), P(57, 51), P(63, 60), P(68, 48), P(72, 36), P(72, 12)])
            carve(ctx, [poly([P(34, 4), P(76, 4), P(76, 14), P(34, 14)]), block], height: 60, seed: 12)
            for _ in 0..<16 { fillPoly(ctx, starPoints(P(r.range(14, 84), r.range(3, 6)), r.range(0.8, 2), 0.7, points: 3), RGBA(0xD8EEFF)) }
            // a stepladder, and the sculptor on it with a chisel
            for (a, b) in [(P(14, 3), P(21, 27)), (P(31, 3), P(24, 27))] { strokeLine(ctx, [a, b], RGBA(0xB98A54), 1.5) }
            for k in 1..<4 { strokeLine(ctx, [P(14 + CGFloat(k) * 1.9, 3 + CGFloat(k) * 6.4), P(31 - CGFloat(k) * 1.9, 3 + CGFloat(k) * 6.4)], RGBA(0x8A6238), 1.1) }
            WinterFolk.person(ctx, P(22, 25.6), 25, facing: 1, hand: P(0.5, 0.06), other: P(0.34, 0.3), rng: &r)
            strokeLine(ctx, [P(34, 45.4), P(40.6, 46.6)], RGBA(0xE8EEF8), 1.1)
            strokeLine(ctx, [P(28, 52), P(33, 50.6)], RGBA(0x5A3A22), 1)
            fillRound(ctx, R(31.6, 48.6, 4.6, 3.4), 0.6, RGBA(0x4A5064))
            drawSnow(ctx, along: [P(6, 2), P(86, 2)], thick: 4, color: snow, seed: 43)
        }
        return [(1, imageLayer(bmp, origin: P(x, -6)))]
    }

    /// A candle in a hollow block of ice. They line the way.
    static func iceLantern(at x: CGFloat, scale: CGFloat) -> Placed {
        let bmp = ArtCache.bitmap("winter-lantern-\(Int(scale * 100))") {
            makeBitmap(56, 40, scale: scale) { ctx in
                drawPool(ctx, at: P(28, 9), rx: 27, ry: 7, color: RGBA(0xFFB860), alpha: 0.6)
                let b = poly([P(21, 7), P(35, 7), P(33.6, 21), P(22.4, 21)])
                carve(ctx, [b], height: 14, seed: 3)
                Light.near.apply(to: ctx, width: ctx.width, height: ctx.height)
                ctx.saveGState()
                ctx.addPath(b)
                ctx.clip()
                drawGlow(ctx, at: P(28, 12), radius: 11, color: RGBA(0xFFA040), alpha: 1)
                ctx.restoreGState()
                drawGlow(ctx, at: P(28, 13), radius: 20, color: RGBA(0xFFC070), alpha: 0.5)
                fillEllipse(ctx, R(27, 11, 2, 4.4), RGBA(0xFFF2C0))
            }
        }
        return [(2, imageLayer(bmp, origin: P(x - 28, -14)))]
    }

    /// Small groups of people looking at the ice.
    static func onlookers(at x: CGFloat, n: Int, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        if Env.foul { return [] }
        let W = CGFloat(n) * 13 + 16
        let bmp = makeBitmap(W, 34, scale: scale, tone: Light.figure) { ctx in
            for k in 0..<n {
                let child = r.chance(0.35), f: CGFloat = r.chance(0.5) ? 1 : -1
                WinterFolk.person(ctx, P(12 + CGFloat(k) * 13 + r.range(-1.5, 1.5), 1.5 + r.range(0, 1.5)), child ? r.range(15, 18) : r.range(23, 27), facing: f,
                                  hand: r.chance(0.35) ? P(0.3, 0.08) : P(0.12, -0.26), rng: &r)
            }
        }
        return [(2, imageLayer(bmp, origin: P(x, -7)))]
    }

    /// A staircase and a chute, both of ice, and children going down it one after another.
    static func iceSlide(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let top: CGFloat = 58
        func chute(_ px: CGFloat) -> CGFloat {                                   // height of the bed of it, from its top at 62
            let t = max(0, min(1, (px - 62) / 128))
            return 4 + (top - 4) * (1 - smooth(0, 1, t))
        }
        var wall: [CGPoint] = [P(40, 0), P(40, top)], rail: [CGPoint] = [P(58, 0)]
        for k in 0...32 {
            let px = 62 + CGFloat(k) * 4
            wall.append(P(px, chute(px)))
            rail.append(P(px, chute(px) + 5))
        }
        wall.append(P(206, 4))
        wall.append(P(206, 0))
        rail += [P(206, 9), P(206, 0)]
        var steps: [CGPoint] = [P(4, 0)]
        for k in 0..<6 {
            steps.append(P(4 + CGFloat(k) * 6, CGFloat(k + 1) * top / 6))
            steps.append(P(10 + CGFloat(k) * 6, CGFloat(k + 1) * top / 6))
        }
        steps.append(P(40, 0))
        let shift = CGAffineTransform(translationX: -105, y: 0)
        func moved(_ pts: [CGPoint]) -> CGPath { poly(pts.map { $0.applying(shift) }) }
        // the far wall, then the children, then the near wall that hides their feet
        let far = Piece(name: "slide", width: 210, height: 92, plinth: 0, paths: [moved(steps), moved(wall), box(-65, top, 3.4, 30), box(-47, top, 3.4, 30), box(-69, top + 27, 29, 5)])
        let back = sculpture(far, at: x, scale: scale, phase: r.unit())
        let near = ArtCache.bitmap("winter-chute-\(Int(scale * 100))") {
            makeBitmap(214, 76, scale: scale, tone: Light.near) { ctx in
                ctx.setAlpha(0.72)
                ctx.beginTransparencyLayer(auxiliaryInfo: nil)
                carve(ctx, [poly(rail)], height: 60, seed: 8)
                ctx.endTransparencyLayer()
            }
        }
        var out: Placed = back
        // waiting on the steps
        let queue = makeBitmap(50, 92, scale: scale, tone: Light.figure) { ctx in
            for k in Env.foul ? [] : [1, 3, 5] {
                WinterFolk.person(ctx, P(8 + CGFloat(k) * 6, CGFloat(k + 1) * top / 6), r.range(15, 18), facing: 1, .walk, rng: &r)
            }
        }
        out.append((1, imageLayer(queue, origin: P(x, 0))))
        let cycle: CFTimeInterval = 9
        for k in 0..<(Env.foul ? 0 : 3) {
            var cr = r.fork()
            let kid = makeBitmap(24, 22, scale: scale, tone: Light.figure) { ctx in
                WinterFolk.person(ctx, P(9, 2), 17, facing: 1, .sit, hand: P(0.2, k == 1 ? 0.34 : 0.1), other: P(-0.16, k == 1 ? 0.3 : -0.2), rng: &cr)
            }
            let l = imageLayer(kid, origin: P(x + 62, top))
            l.anchorPoint = P(0.4, 0.1)
            var pts: [NSValue] = [], turns: [NSNumber] = []
            let n = 18
            for i in 0...n {
                let u = CGFloat(i) / CGFloat(n), px = 62 + 138 * (0.25 * u + 0.75 * pow(u, 1.7))
                pts.append(NSValue(point: P(x + px, chute(px) + 1.4)))
                turns.append(NSNumber(value: Double(atan2(chute(px + 3) - chute(px - 3), 6) * 0.85)))
            }
            let ride: CGFloat = 0.3                                              // the rest of the time somebody else has it
            let times = (0...n).map { NSNumber(value: Double(CGFloat($0) / CGFloat(n) * ride)) }
            let go = CAKeyframeAnimation(keyPath: "position"), turn = CAKeyframeAnimation(keyPath: "transform.rotation.z"), seen = CAKeyframeAnimation(keyPath: "opacity")
            go.values = pts + [pts[n]]
            go.keyTimes = times + [1]
            turn.values = turns + [turns[n]]
            turn.keyTimes = times + [1]
            seen.values = [0, 1, 1, 0, 0]
            seen.keyTimes = [0, 0.02, 0.3, 0.33, 1]
            for a in [go, turn, seen] {
                a.duration = cycle
                a.repeatCount = .infinity
                a.timeOffset = cycle * CFTimeInterval(k) / 3
            }
            l.opacity = 0
            l.add(go, forKey: "go")
            l.add(turn, forKey: "turn")
            l.add(seen, forKey: "seen")
            out.append((1, l))
        }
        out.append((1, imageLayer(near, origin: P(x, 0))))
        return out
    }

    static func iceFestival(_ plan: StreetPlan, rng r: inout RNG) {
        let s = plan.scale
        plan.addGap(20)
        plan.add { r, x in
            var layers = sculpture(gate, at: x, scale: s, phase: r.unit())
            layers += onlookers(at: x + 66, n: 2, scale: s, rng: &r)
            layers += iceLantern(at: x + 12, scale: s) + iceLantern(at: x + 148, scale: s)
            return StreetPlan.item(layers, x: x, width: 176)
        }
        var show = [swan, moose, tower, quack]
        for i in stride(from: show.count - 1, to: 0, by: -1) { show.swapAt(i, r.int(0, i)) }
        for (i, piece) in show.enumerated() {
            plan.add { [unowned plan] r, x in
                var layers = sculpture(piece, at: x, scale: s, phase: r.unit())
                layers += iceLantern(at: x + piece.width + 9, scale: s)
                if piece.name == "quack" {
                    plan.mark(.place("winterstatue"), x: x + piece.width / 2)
                } else if r.chance(0.7) {
                    layers += onlookers(at: x + r.range(8, max(10, piece.width - 44)), n: r.int(1, 2), scale: s, rng: &r)
                }
                return StreetPlan.item(layers, x: x, width: piece.width + 18)
            }
            if i == 1 {
                plan.add { r, x in
                    StreetPlan.item(iceSlide(at: x, scale: s, rng: &r) + onlookers(at: x + 150, n: 2, scale: s, rng: &r), x: x, width: 222)
                }
            }
        }
        plan.add { r, x in StreetPlan.item(sculptor(at: x, scale: s, rng: &r), x: x, width: 96) }
        plan.addGap(14)
    }

    // MARK: - The hill

    static let hillWidth: CGFloat = 540
    /// Height of the hill `px` units along it: steps up the near end, a long run out at the far one, and a bump somebody has built half way.
    static func hillY(_ px: CGFloat) -> CGFloat {
        let up = smooth(6, 128, px), down = 1 - smooth(168, 452, px)
        let bump = 6.5 * exp(-pow((px - 338) / 13, 2))
        return 92 * up * down + bump * smooth(200, 300, px)
    }

    static func hill(_ plan: StreetPlan, rng r: inout RNG) {
        let s = plan.scale, seed = r.next()
        plan.addGap(10)
        plan.add { [unowned plan] r, x in
            var layers: Placed = []
            func g(_ px: CGFloat, _ dy: CGFloat = 0) -> CGPoint { P(x + px, hillY(px) + dy) }
            // firs along the top, behind it all
            for (px, lo, hi) in [(CGFloat(92), CGFloat(56), CGFloat(70)), (112, 74, 92), (205, 60, 74), (226, 44, 58), (262, 40, 52), (430, 76, 96), (470, 96, 118)] {
                let f = StreetArt.fir(at: P(x + px, hillY(px) - 3), height: r.range(lo, hi), decorated: false, grand: false, scale: s, rng: &r)
                layers += f.map { (plane: 0, layer: $0.layer) }
            }
            layers += hillGround(at: x, scale: s, seed: seed)
            layers += hillHut(at: x + 484, scale: s, rng: &r)
            layers += hillCrowd(at: x, scale: s, rng: &r)
            let n = Env.foul ? 0 : 6
            for k in 0..<n { layers += tobogganer(at: x, kind: k % 4, phase: (CGFloat(k) + r.range(-0.18, 0.18)) / CGFloat(n), scale: s, rng: &r) }
            plan.mark(.place("winterhill"), x: x)
            return StreetPlan.item(layers, x: x, width: hillWidth)
        }
        plan.addGap(10)
    }

    private static func hillGround(at x: CGFloat, scale: CGFloat, seed: UInt64) -> Placed {
        let drop: CGFloat = 12, W = hillWidth, g = Env.dressing.lawn
        let bmp = makeBitmap(W, 118, scale: scale, tone: Light.near) { ctx in
            var line: [CGPoint] = []
            var px: CGFloat = 0
            while px <= W {
                line.append(P(px, drop + hillY(px)))
                px += 2
            }
            clipped(ctx, to: [P(0, 0)] + line + [P(W, 0)]) {
                // by day the light lifts everything, and so much snow all at once would be nothing but white
                let k: CGFloat = Env.isDay ? 0.80 + 0.17 * Light.gloom : 1
                vGradient(ctx, R(0, 0, W, 112), [(0, g.middle.scaled(k)), (0.35, g.upper.scaled(k)), (1, g.top.scaled(k * 1.04))])
                // the near end is in shadow, the run down has been polished
                hGradient(ctx, R(0, 0, 150, 118), [(0, RGBA(0x5A6AB4, 0.45)), (1, RGBA(0x5A6AB4, 0))])
                if Env.isDay {                                                   // and hollows, which lamplight would hide
                    for (sx, sy, rx) in [(CGFloat(120), CGFloat(34), CGFloat(90)), (330, 22, 120), (440, 12, 70)] {
                        drawPool(ctx, at: P(sx, drop + sy), rx: rx, ry: 15, color: RGBA(0x5F72C0), alpha: 0.34, additive: false)
                    }
                }
                for k in 0..<7 {
                    let off = CGFloat(k) * 2.1 + 1.5
                    var track: [CGPoint] = []
                    var qx: CGFloat = 176 + CGFloat(k * 7)
                    while qx < 462 - CGFloat(k % 3) * 22 {
                        track.append(P(qx, drop + hillY(qx) - off - 1.2 * sin(qx / 31 + CGFloat(k))))
                        qx += 4
                    }
                    strokeLine(ctx, track, k % 2 == 0 ? RGBA(0x7486CC, 0.5) : RGBA(0xFFFFFF, 0.7), 0.7)
                }
                for k in 0..<22 {                                                // the steps trodden up it
                    let sx = 24 + CGFloat(k) * 5, sy = drop + hillY(sx)
                    strokeLine(ctx, [P(sx, sy - 1), P(sx + 5, sy - 1)], RGBA(0x6474BC, 0.7), 1)
                }
                for k in 0..<60 {
                    let qx = W * hash01(k, seed), top = drop + hillY(qx)
                    fillCircle(ctx, P(qx, top - 1.5 - (top - 3) * hash01(k, seed &+ 4)), 0.5, RGBA(0xFFFFFF, 0.3 + 0.5 * hash01(k, seed &+ 9)))
                }
                for qx: CGFloat in [150, 252, 372] { drawPool(ctx, at: P(qx, drop + hillY(qx)), rx: 62, ry: 20, color: RGBA(0xFFE0A8), alpha: 0.4 * Light.lamp) }
            }
            ctx.setLineJoin(.round)
            strokeLine(ctx, line, g.rim.with(0.92), 1.3)
        }
        return [(0, imageLayer(bmp, origin: P(x, -drop)))]
    }

    /// Lamps on poles down the slope, people at the top making up their minds, and a parent at the bottom.
    private static func hillCrowd(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let fx = FX()
        let bmp = makeBitmap(hillWidth, 160, scale: scale, tone: Light.near) { ctx in
            var tops: [CGPoint] = []
            for px: CGFloat in [150, 252, 372, 470] {
                let y = hillY(px) - 2
                strokeLine(ctx, [P(px, y), P(px, y + 44)], RGBA(0x14141E), 1.4)
                tops.append(P(px, y + 44))
            }
            fx.string(ctx, tops, sag: 6, spacing: 6, span: 110, colors: FX.warmWhite, rad: 1.15)
            for p in tops {
                drawGlow(ctx, at: P(p.x, p.y + 1), radius: 16, color: RGBA(0xFFE2A0), alpha: 0.6)
                fillCircle(ctx, P(p.x, p.y + 1), 1.9, RGBA(0xFFF6DC))
            }
            for (px, h, f) in [(CGFloat(132), CGFloat(16), CGFloat(1)), (141, 24, 1), (157, 17, 1), (448, 25, -1), (462, 23, -1)] where !Env.foul {
                WinterFolk.person(ctx, P(px, hillY(px) - 1), h, facing: f, hand: px > 400 ? P(0.34, 0.16) : P(0.14, -0.26), rng: &r)
            }
        }
        return [(1, fx.finish(bmp, scale: scale, rng: &r, pattern: 1).placed(at: P(x, 0)))]
    }

    /// Where to get warm: a log hut with its chimney going.
    private static func hillHut(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        let bmp = ArtCache.bitmap("winter-hut-\(Int(scale * 100))") {
            makeBitmap(80, 76, scale: scale, tone: Light.near) { ctx in
                ctx.translateBy(x: 12, y: 10)
                drawPool(ctx, at: P(24, -3), rx: 38, ry: 9, color: RGBA(0xFFD9A0), alpha: 0.6)
                fillRect(ctx, R(38, 34, 7, 22), RGBA(0x6A5A58))
                drawSnow(ctx, along: [P(37, 56), P(46, 56)], thick: 2.6, color: snow, seed: 2)
                for k in 0..<7 {
                    fillRound(ctx, R(1, CGFloat(k) * 4.6, 52, 4.7), 2.2, k % 2 == 0 ? RGBA(0x7A5030) : RGBA(0x6C4528))
                    fillRect(ctx, R(2, CGFloat(k) * 4.6, 50, 0.7), RGBA(0x2E1A0E, 0.7))
                }
                fillRect(ctx, R(8, 0, 13, 24), RGBA(0xA03038))
                fillCircle(ctx, P(18.6, 11), 0.8, RGBA(0xF2C84A))
                let pane = R(29, 9, 16, 13)
                vGradient(ctx, pane, ShopArt.glassStops)
                fillRect(ctx, R(pane.midX - 0.5, pane.minY, 1, pane.height), RGBA(0x4A2E1C))
                fillRect(ctx, R(pane.minX, pane.midY - 0.5, pane.width, 1), RGBA(0x4A2E1C))
                drawSnow(ctx, along: [P(28, 8.4), P(46, 8.4)], thick: 1.8, color: snow, seed: 3)
                let roof = [P(-5, 31), P(27, 52), P(59, 31)]
                fillPoly(ctx, roof, RGBA(0x3A2A20))
                drawSnow(ctx, along: roof, thick: 7.4, color: snow, seed: 4, highlight: true)
                fillRound(ctx, R(13, 27.4, 28, 7.4), 1.2, RGBA(0x2A1A10))
                drawLabel(ctx, "HOT CHOCOLATE", font: fittedFont("Rockwell-Bold", "HOT CHOCOLATE", maxWidth: 25, maxSize: 5), center: P(27, 31), color: RGBA(0xFFE2A0))
                drawSnow(ctx, along: [P(-2, 0), P(8, 0)], thick: 4, color: snow, seed: 5)
                drawSnow(ctx, along: [P(22, 0), P(57, 0)], thick: 4, color: snow, seed: 6)
            }
        }
        var out: Placed = [(1, imageLayer(bmp, origin: P(x - 12, -11)))]
        out += WinterLife.smoke(at: P(x + 41.5, 47), scale: scale).map { (plane: 0, layer: $0) }
        return out
    }

    /// One child, for ever: down on a sled, a moment in the snow at the bottom, and up again pulling it.
    private static func tobogganer(at x: CGFloat, kind: Int, phase: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let h: CGFloat = kind == 2 ? 20 : r.range(15, 18)
        let tint = r.pick([RGBA(0xD8303A), RGBA(0x2E7AD0), RGBA(0xF2B030), RGBA(0x48B070)])
        let who = r
        func sled(_ ctx: CGContext, _ b: CGPoint) {
            switch kind {
            case 0:                                                              // a wooden toboggan
                ctx.setLineCap(.round)
                ctx.addPath(QuackArt.smooth([P(b.x - 10, b.y + 1), P(b.x + 9, b.y + 1), P(b.x + 13, b.y + 3), P(b.x + 11.4, b.y + 6)], closed: false))
                ctx.setStrokeColor(WinterArt.wood.cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.setLineCap(.butt)
            case 1:                                                              // a saucer
                fillEllipse(ctx, R(b.x - 9, b.y, 18, 4.4), tint)
                fillEllipse(ctx, R(b.x - 9, b.y + 1.6, 18, 2.8), tint.scaled(0.7))
            case 2:                                                              // an inner tube
                fillRound(ctx, R(b.x - 11, b.y, 22, 6.4), 3.2, RGBA(0x1E2030))
                fillRound(ctx, R(b.x - 8, b.y + 3.8, 16, 1.5), 0.7, RGBA(0x5A6484))
            default:                                                             // a plastic sled
                fillPoly(ctx, [P(b.x - 11, b.y), P(b.x + 10, b.y), P(b.x + 13.4, b.y + 5), P(b.x - 11, b.y + 4)], tint)
            }
        }
        let riding = makeBitmap(34, 30, scale: scale, tone: Light.figure) { ctx in
            var q = who
            sled(ctx, P(16, 1))
            WinterFolk.person(ctx, P(13, 2.2), h * 1.05, facing: 1, .sit, hand: kind == 1 ? P(0.1, 0.38) : P(0.24, -0.06), other: kind == 1 ? P(-0.2, 0.34) : P(0.18, -0.1), rng: &q)
        }
        let climbing = makeBitmap(48, 24, scale: scale, tone: Light.figure) { ctx in
            var q = who
            sled(ctx, P(35, 1))
            strokeLine(ctx, [P(14, 1 + h * 0.5), P(24, 3)], RGBA(0xE8DCC0), 0.45)
            WinterFolk.person(ctx, P(9, 1), h, facing: -1, .trudge, hand: P(0.16, -0.24), other: P(-0.3, -0.2), rng: &q)
        }
        let mover = plainLayer()
        let down = imageLayer(riding, origin: .zero), up = imageLayer(climbing, origin: P(-9, -2))
        down.anchorPoint = P(0.47, 0.06)
        QuackPose.loop(up, "transform.translation.y", [0, 0.9, 0], period: 0.62)
        mover.addSublayer(down)
        mover.addSublayer(up)

        let total: CFTimeInterval = 27, start: CGFloat = 176, stop: CGFloat = r.range(408, 444)
        // 0…0.06 sitting at the top, …0.24 on the way down, …0.3 at the bottom, …0.97 climbing
        var pts: [NSValue] = [], turns: [NSNumber] = [], times: [NSNumber] = []
        func add(_ t: CGFloat, _ px: CGFloat, lift: CGFloat = 0, turn: CGFloat? = nil) {
            pts.append(NSValue(point: P(x + px, hillY(px) + lift)))
            turns.append(NSNumber(value: Double(turn ?? atan2(hillY(px + 4) - hillY(px - 4), 8))))
            times.append(NSNumber(value: Double(t)))
        }
        add(0, start)
        add(0.06, start)
        for i in 1...26 {
            let u = CGFloat(i) / 26, px = lerp(start, stop, u < 0.7 ? pow(u / 0.7, 1.5) * 0.72 : 0.72 + 0.28 * sin((u - 0.7) / 0.3 * .pi / 2))
            let air = px > 338 && px < 376 ? 9 * sin((px - 338) / 38 * .pi) : 0    // over the bump, and off it
            add(0.06 + 0.18 * u, px, lift: air, turn: air > 0 ? 0.12 - (px - 338) / 38 * 0.4 : nil)
        }
        add(0.3, stop)
        // back up the near side of the slope, so that nobody is run over
        for i in 1...20 {
            let u = CGFloat(i) / 20
            add(0.3 + 0.67 * u, lerp(stop, start, u), lift: -5 * sin(u * .pi))
        }
        add(1, start)
        let go = CAKeyframeAnimation(keyPath: "position"), turn = CAKeyframeAnimation(keyPath: "transform.rotation.z")
        go.values = pts
        turn.values = turns
        let showDown = CAKeyframeAnimation(keyPath: "opacity"), showUp = CAKeyframeAnimation(keyPath: "opacity")
        for a in [go, turn] { a.keyTimes = times }
        showDown.values = [1, 0, 1]
        showUp.values = [0, 1, 0]
        for a in [showDown, showUp] {
            a.keyTimes = [0, 0.3, 0.97, 1]
            a.calculationMode = .discrete
        }
        for a in [go, turn, showDown, showUp] {
            a.duration = total
            a.repeatCount = .infinity
            a.timeOffset = total * CFTimeInterval(phase - phase.rounded(.down))
        }
        mover.position = P(x + start, hillY(start))
        mover.add(go, forKey: "go")
        down.add(turn, forKey: "turn")
        down.add(showDown, forKey: "seen")
        up.add(showUp, forKey: "seen")
        return [(1, mover)]
    }

    // MARK: - The big tree

    /// An old maple wound from the ground to its twigs with cold lights, with stars of light hung in it: the middle of the park, the market and the square.
    static func lightTree(at g: CGPoint, height: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let k = height / 196
        let W = 300 * k, H = 250 * k
        let base = P(W / 2, 3)
        var segs: [(CGPoint, CGPoint, CGFloat, Int)] = []
        func grow(_ p: CGPoint, _ ang: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ depth: Int) {
            let q = P(p.x + cos(ang) * len, p.y + sin(ang) * len)
            segs.append((p, q, wid, depth))
            guard depth > 0 else { return }
            let n = depth == 6 ? 3 : 2
            for i in 0..<n {
                let side: CGFloat = n == 2 ? (i == 0 ? -1 : 1) : CGFloat(i - 1)
                var na = ang + r.range(0.34, 0.62) * side + r.range(-0.1, 0.1)
                na += (.pi / 2 - na) * 0.1
                grow(q, na, len * r.range(0.68, 0.8), wid * 0.66, depth - 1)
            }
        }
        grow(base, .pi / 2, 52 * k, 9.5 * k, 6)
        var lights: [(CGPoint, RGBA, Int)] = []
        for (p, q, wid, depth) in segs where depth >= 1 {
            let n = max(1, Int(hypot(q.x - p.x, q.y - p.y) / (depth >= 5 ? 2.2 : 4.6)))
            for i in 0..<n {
                let c = lerp(p, q, (CGFloat(i) + 0.5) / CGFloat(n)), across: CGFloat = depth >= 5 ? sin(CGFloat(i) * 2.3) * 0.44 : 0
                let high = (c.y - base.y) / max(1, H)                             // white at the foot, through blue, to violet in the crown
                lights.append((P(c.x + across * wid, c.y), high < 0.34 ? WinterArt.ice : high < 0.62 ? (r.chance(0.5) ? WinterArt.pale : WinterArt.ice) : r.pick([WinterArt.violet, WinterArt.pale, WinterArt.aqua]), r.int(0, 2)))
            }
        }
        let tips = segs.filter { $0.3 == 3 }.map { $0.1 }
        var stars: [(CGPoint, CGFloat, CGPoint)] = []
        for (i, t) in tips.enumerated() where i % 3 == 1 { stars.append((P(t.x, t.y - r.range(14, 26) * k), r.range(4.6, 7) * k, t)) }
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            ctx.setLineCap(.round)
            for (p, q, wid, _) in segs { strokeLine(ctx, [p, q], StreetArt.ink, max(0.55, wid)) }
            for (p, q, wid, depth) in segs where depth <= 5 {
                let dx = q.x - p.x, len = max(0.01, hypot(dx, q.y - p.y))
                guard abs(dx) / len > 0.34 else { continue }
                let off = max(0.5, wid * 0.42)
                strokeLine(ctx, [P(p.x, p.y + off), P(q.x, q.y + off)], StreetArt.snowTop.with(0.92), max(0.6, wid * 0.5))
            }
            ctx.setLineCap(.butt)
            for (p, c, _) in lights { fillCircle(ctx, p, 0.8, c.with(0.5)) }
            for (c, s, t) in stars {
                strokeLine(ctx, [t, c], RGBA(0xE6F0FF, 0.5), 0.35)
                WinterArt.flake(ctx, c, s, RGBA(0xC8DCF8))
            }
        }
        let origin = P(g.x - base.x, g.y - 6)
        var out: Placed = [(0, imageLayer(bmp, origin: origin))]
        for grp in 0..<3 {
            let lb = makeBitmap(W, H, scale: scale) { ctx in
                for (p, c, q) in lights where q == grp {
                    drawGlow(ctx, at: p, radius: 5.2, color: c.mix(RGBA(0x6FB0FF), 0.25), alpha: 0.5)
                    fillCircle(ctx, p, 0.95, c.mix(.white, 0.45))
                }
                for (i, (c, s, _)) in stars.enumerated() where i % 3 == grp {
                    drawGlow(ctx, at: c, radius: s * 2.6, color: RGBA(0x9CCBFF), alpha: 0.7)
                    WinterArt.flake(ctx, c, s, RGBA(0xF4FAFF))
                }
            }
            let l = imageLayer(lb, origin: origin)
            Anim.pulse(l, lo: 0.35 * Light.bulbs, hi: Light.bulbs, period: 4.8, phase: CGFloat(grp) / 3)
            out.append((0, l))
        }
        let halo = ArtCache.bitmap("winter-halo") {
            makeBitmap(300, 300, scale: 0.7) { ctx in drawGlow(ctx, at: P(150, 150), radius: 150, color: RGBA(0x8CBCFF), alpha: 0.3) }
        }
        let hl = centeredImageLayer(halo, center: P(g.x, g.y + height * 0.55))
        hl.bounds = CGRect(x: 0, y: 0, width: height * 1.3, height: height * 1.4)
        out.append((3, hl))
        return out
    }
}
