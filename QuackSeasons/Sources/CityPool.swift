import AppKit
import QuartzCore

/// The pool in the square once the ice has gone: blue water in a low stone rim, two fountains playing, and the sign
/// standing on the far side of it with its letters in the water.
extension SquareArt {

    /// How much further back the sign stands when there is water in front of it rather than ice round it.
    static var signLift: CGFloat { Env.dressing.frozen ? 0 : 14 }

    private static func sun(_ night: UInt32, _ day: UInt32) -> RGBA { Daylit.near(RGBA(night), RGBA(day)) }

    static func pool(at x: CGFloat, width: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let drop: CGFloat = 12
        let fx = FX()
        fx.offset = P(0, drop)
        let water = R(10, 3.4, width - 20, 10.8), jets = [P(40, 8.4), P(width - 40, 8.4)]
        func shape(_ rc: CGRect, _ rad: CGFloat) -> CGPath { CGPath(roundedRect: rc, cornerWidth: rad, cornerHeight: rad, transform: nil) }
        let bmp = makeBitmap(width, drop + 112, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: 0, y: drop)
            // ---------------- the arches, on the far side ----------------
            let n = 3, s = (width - 40) / CGFloat(n)
            for i in 0..<n {
                let x0 = 20 + CGFloat(i) * s - 8, x1 = 20 + CGFloat(i + 1) * s + 8
                let pts = (0...36).map { k -> CGPoint in
                    let t = CGFloat(k) / 36
                    return P(lerp(x0, x1, t), 13 + 84 * 4 * t * (1 - t))
                }
                ctx.setLineJoin(.round)
                strokeLine(ctx, pts, sun(0x5E6A98, 0xB9B4AA), 4.6)
                strokeLine(ctx, pts.map { P($0.x - 0.3, $0.y + 1.4) }, sun(0x9AA8D6, 0xEDE9E0), 1.4)
                drawSnow(ctx, along: Array(pts[13...23]), thick: 2.8, color: snow, seed: r.next())
                for k in 1..<36 { fx.bulb(P(pts[k].x, pts[k].y - 3.2), RGBA(0xFFE9B0), rad: 0.95) }
            }

            // ---------------- the rim and the water ----------------
            let rim = R(water.minX - 4, water.minY - 3, water.width + 8, water.height + 4.8)
            ctx.addPath(shape(rim.offsetBy(dx: 0, dy: -0.9), 7))
            ctx.setFillColor(sun(0x2E3454, 0x8A857B).cg)                        // the side of it, towards us
            ctx.fillPath()
            ctx.addPath(shape(R(rim.minX, rim.minY + 1.1, rim.width, rim.height - 1.1), 7))
            ctx.setFillColor(sun(0x7E88AE, 0xDAD5CA).cg)
            ctx.fillPath()
            ctx.setFillColor(sun(0x3A4264, 0xA39D92).with(0.6).cg)               // joints in the stone
            var jx = rim.minX + 12
            while jx < rim.maxX - 8 {
                ctx.fill(R(jx, rim.minY - 0.6, 0.45, 3.4))
                jx += 19
            }
            ctx.saveGState()
            ctx.addPath(shape(water, 5))
            ctx.clip()
            vGradient(ctx, water, [(0, sun(0x1A4674, 0x2F86B4)), (0.55, sun(0x2A6698, 0x58A9CE)), (1, sun(0x4A8EB8, 0x9AD2E6))])
            fillRect(ctx, R(water.minX, water.maxY - 1.1, water.width, 1.1), sun(0x0E2848, 0x3E7C9A).with(0.6))      // shade under the far rim
            for i in 0..<n {                                                     // the arches, upside down in the water
                for fx0 in [20 + CGFloat(i) * s - 8, 20 + CGFloat(i + 1) * s + 8] {
                    let lean: CGFloat = fx0 < 20 + (CGFloat(i) + 0.5) * s ? 1 : -1
                    strokeLine(ctx, [P(fx0, water.maxY), P(fx0 + lean * 7, water.minY)], sun(0x7E8ABA, 0xE6EEEE).with(0.3), 4)
                }
            }
            for _ in 0..<Int(width / 30) {                                       // lamps in it
                drawPool(ctx, at: P(r.range(water.minX, water.maxX), water.midY), rx: r.range(6, 16), ry: 6,
                         color: r.pick([RGBA(0xFFE2A0), RGBA(0xFFF0D0), RGBA(0x9AC8FF)]), alpha: 0.28)
            }
            for p in jets {                                                      // rings going out from the fountains
                drawGlow(ctx, at: P(p.x, p.y + 4), radius: 30, color: RGBA(0xBFE4FF), alpha: 0.5)
                for k in 0..<4 {
                    let w = 12 + CGFloat(k) * 11
                    ctx.setStrokeColor(RGBA(0xFFFFFF, 0.5 - 0.1 * CGFloat(k)).cg)
                    ctx.setLineWidth(0.5)
                    ctx.strokeEllipse(in: R(p.x - w / 2, p.y - w * 0.12, w, w * 0.24))
                }
                fillEllipse(ctx, R(p.x - 2.6, p.y - 0.8, 5.2, 1.8), sun(0x1A2440, 0x6A7A82))
            }
            ctx.restoreGState()
            ctx.addPath(shape(water, 5))
            ctx.setStrokeColor(RGBA(0xFFFFFF, 0.3).cg)
            ctx.setLineWidth(0.5)
            ctx.strokePath()
            drawSnow(ctx, along: [P(rim.minX + 4, rim.minY + 2.6), P(rim.maxX - 4, rim.minY + 2.6)], thick: 2, color: snow, seed: r.next())
        }

        // the light on the ripples: two sheets of glints, rocking past each other
        for side in 0..<2 {
            let sheet = ArtCache.bitmap("city-glints-\(side)-\(Int(width))-\(Int(scale * 100))") {
                makeBitmap(water.width, water.height, scale: scale) { ctx in
                    let bright = Env.isNight ? RGBA(0xBFD8FF, 0.42) : (Env.isDay ? RGBA(0xFFFFFF, 0.9) : RGBA(0xFFD8B8, 0.75))
                    for i in 0..<Int(water.width / 7) {
                        let v = hash01(i, UInt64(900 + side)), gy = 1 + v * (water.height - 2.6), len = (2 + 7 * hash01(i, UInt64(910 + side))) * lerp(1, 0.5, v)
                        let gx = 12 + (water.width - 34) * hash01(i, UInt64(920 + side))
                        fillEllipse(ctx, R(gx, gy, len, lerp(0.8, 0.42, v)), bright.with(bright.a * (0.35 + 0.65 * hash01(i, UInt64(930 + side)))))
                    }
                }
            }
            let l = imageLayer(sheet, origin: water.origin)
            Anim.pulse(l, lo: 0.25, hi: 1, period: 3.4, phase: side == 0 ? 0 : 0.5)
            rock(l, by: side == 0 ? 5 : -5, period: 6.2, phase: r.unit())
            fx.overlay(l)
        }
        toy(r.chance(0.5), on: fx, at: P(r.chance(0.5) ? 84 : width - 84, 6.2), scale: scale, rng: &r)
        for p in jets { fountain(fx, at: p, scale: scale, rng: &r) }
        return [(0, fx.finish(bmp, scale: scale, rng: &r, pattern: 1).placed(at: P(x, -drop)))]
    }

    /// Carries something to and fro for ever.
    private static func rock(_ l: CALayer, by dx: CGFloat, period: CFTimeInterval, phase: CGFloat) {
        let a = CABasicAnimation(keyPath: "transform.translation.x")
        a.fromValue = NSNumber(value: Double(-dx))
        a.toValue = NSNumber(value: Double(dx))
        a.duration = period / 2
        a.autoreverses = true
        a.repeatCount = .infinity
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        a.timeOffset = period * CFTimeInterval(phase)
        l.add(a, forKey: "rock")
    }

    /// Water going up and coming down. Eight pictures, in each of which every drop is a little further along its arc; after
    /// the last one each has reached the place of the drop ahead of it, so that it goes round without a jump.
    private static func fountain(_ fx: FX, at p: CGPoint, scale: CGFloat, rng r: inout RNG) {
        let w: CGFloat = 52, h: CGFloat = 44, count = 8
        let frames = (0..<count).compactMap { f -> CGImage? in
            ArtCache.bitmap("city-fountain-\(f)-\(Int(scale * 100))") {
                makeBitmap(w, h, scale: scale) { ctx in
                    let water = Env.isNight ? RGBA(0xCFE6FF) : (Env.isDay ? RGBA(0xF6FCFF) : RGBA(0xFFEADC))
                    let base = P(w / 2, 2)
                    for (j, (reach, top)) in ([(-19, 15), (-12.5, 23), (-6, 31), (6, 31), (12.5, 23), (19, 15), (0, 38)] as [(CGFloat, CGFloat)]).enumerated() {
                        func at(_ t: CGFloat) -> CGPoint { P(base.x + reach * t + (reach == 0 ? sin(t * 40) * 0.8 * t : 0), base.y + top * 4 * t * (1 - t)) }
                        ctx.setLineCap(.round)
                        strokeLine(ctx, (0...9).map { at(CGFloat($0) / 18) }, water.with(Env.isDay ? 0.62 : 0.42), 1.5)              // whole going up
                        strokeLine(ctx, (9...18).map { at(CGFloat($0) / 18) }, water.with(Env.isDay ? 0.24 : 0.16), 1.2)
                        ctx.setLineCap(.butt)
                        let drops = 9
                        for d in 0..<drops {                                                                                       // and in drops coming down
                            let t = (CGFloat(d) + CGFloat(f) / CGFloat(count) + 0.37 * CGFloat(j)).truncatingRemainder(dividingBy: CGFloat(drops)) / CGFloat(drops)
                            let c = at(t), s = lerp(0.7, 1.15, t)
                            fillEllipse(ctx, R(c.x - s * 0.7, c.y - s, s * 1.4, s * 2), water.with(0.9))
                        }
                    }
                    for i in 0..<10 {                                                                                             // where it lands
                        let u = hash01(i * 11 + f, 940), side: CGFloat = i % 2 == 0 ? -1 : 1
                        fillEllipse(ctx, R(base.x + side * (5 + 16 * hash01(i, 941)) - 1.6, 0.6 + 2 * u, 3.2, 0.8), water.with(0.5 + 0.4 * u))
                    }
                }
            }.image
        }
        guard let first = frames.first else { return }
        let l = plainLayer()
        l.bounds = CGRect(x: 0, y: 0, width: w, height: h)
        l.position = P(p.x - w / 2, p.y - 2)
        l.contents = first
        let a = CAKeyframeAnimation(keyPath: "contents")
        a.values = frames
        a.calculationMode = .discrete
        a.duration = 0.72
        a.repeatCount = .infinity
        a.timeOffset = a.duration * CFTimeInterval(r.unit())
        l.add(a, forKey: "play")
        fx.overlay(l)
    }

    /// Somebody has left a toy in the water: a yacht, or a rubber duck.
    private static func toy(_ yacht: Bool, on fx: FX, at p: CGPoint, scale: CGFloat, rng r: inout RNG) {
        let b = ArtCache.bitmap("city-toy-\(yacht)-\(Int(scale * 100))") {
            makeBitmap(20, 22, scale: scale, tone: Light.near) { ctx in
                let line = sun(0x0A0C18, 0x3A3A44)
                fillEllipse(ctx, R(2.5, 0.4, 15, 1.6), RGBA(0xFFFFFF, 0.4))
                if yacht {
                    let sail = sun(0xC8CCE0, 0xFBF7EC), hull = sun(0x8A2A30, 0xC8503A)
                    strokeLine(ctx, [P(10, 4), P(10, 20.4)], line, 0.6)
                    fillPoly(ctx, [P(10.7, 5.6), P(10.7, 19.6), P(17, 5.6)], sail)
                    fillPoly(ctx, [P(9.3, 5.6), P(9.3, 17), P(4.4, 5.6)], sail.scaled(0.88))
                    fillPoly(ctx, [P(2.6, 4.6), P(17.6, 4.6), P(15.2, 1), P(5, 1)], hull)
                    fillRect(ctx, R(2.8, 3.8, 14.6, 0.9), sun(0xB8B0A0, 0xF0E4CC))
                } else {
                    let yellow = sun(0xA88A2A, 0xF7CC34)
                    func body(_ grow: CGFloat, _ c: RGBA) {
                        fillEllipse(ctx, R(3 - grow, 1 - grow, 13 + grow * 2, 7.4 + grow * 2), c)
                        fillPoly(ctx, [P(3.2 - grow, 5.4), P(1.8 - grow, 9.4 + grow), P(7, 7.6 + grow)], c)
                        fillCircle(ctx, P(13, 10.4), 3.9 + grow, c)
                    }
                    body(0.5, line)
                    body(0, yellow)
                    fillEllipse(ctx, R(5.4, 3, 6, 3.4), yellow.scaled(0.86))
                    fillPoly(ctx, [P(16, 11.4), P(19.2, 10.2), P(16, 9)], sun(0xA8561E, 0xF08A2A))
                    fillCircle(ctx, P(14.2, 11.5), 0.6, line)
                }
            }
        }
        let l = imageLayer(b, origin: P(p.x - 10, p.y - 1.5))
        rock(l, by: 11, period: 17, phase: r.unit())
        fx.overlay(l)
    }

    /// The letters again, upside down and broken up, for the water in front of them. `draw` draws them the right way up,
    /// standing on the line y = 0.
    static func reflect(_ ctx: CGContext, _ rc: CGRect, _ draw: () -> Void) {
        ctx.saveGState()
        let strips = 7, h = rc.height / CGFloat(strips)
        var bands: [CGRect] = []
        for i in 0..<strips { bands.append(R(rc.minX, rc.minY + CGFloat(i) * h, rc.width, h * 0.74)) }
        ctx.clip(to: bands)
        ctx.setAlpha(Env.isDay ? 0.42 : 0.55)
        ctx.translateBy(x: 0, y: rc.maxY)
        ctx.scaleBy(x: 1, y: -0.27)
        draw()
        ctx.restoreGState()
    }
}
