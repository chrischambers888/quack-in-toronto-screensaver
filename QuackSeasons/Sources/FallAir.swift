import AppKit
import QuartzCore

/// Leaves coming down, and monarchs on their way to Mexico. Everything here loops by itself in the render server.
enum FallAir {

    private struct Depth {
        var count: CGFloat                      // on a picture 1900 units wide, at the height of it in a light breeze
        var most: Int
        var size: CGFloat
        var fall: ClosedRange<CGFloat>          // seconds from the top of the picture to the bottom
        var slide: CGFloat                      // how fast the street at this depth goes by, which carries them left
        var swing: ClosedRange<CGFloat>
    }

    static func layer(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        let holder = plainLayer()
        let w = Env.weather, wind = max(0, min(1, w.wind))
        let d: Depth
        switch depth {
        case .far: d = Depth(count: 34, most: 52, size: 8.5, fall: 19...28, slide: 7, swing: 10...24)
        case .mid: d = Depth(count: 24, most: 42, size: 13.5, fall: 13...19, slide: 18, swing: 18...40)
        case .near: d = Depth(count: 5, most: 10, size: 27, fall: 8...11.5, slide: 36, swing: 40...76)
        }
        let wet: CGFloat = w.precip == .none ? 1 : 0.5
        let n = min(d.most, Int(d.count * wu / 1900 * FallLook.falling * (0.55 + 1.5 * wind) * wet))
        let kinds = leaves(size: d.size, scale: scale)
        for _ in 0..<n { holder.addSublayer(tumbling(r.pick(kinds), d, wu: wu, wind: wind, &r)) }
        if depth == .mid {
            if wind > 0.3 && w.precip == .none {
                for _ in 0..<min(12, Int(wind * 15 * FallLook.fallen * wu / 1900)) { holder.addSublayer(scuttling(r.pick(kinds), wu: wu, wind: wind, &r)) }
            }
            if Env.isDay && FallLook.progress < 0.42 && w.precip == .none && wind < 0.6 {
                for _ in 0..<r.int(2, 3) { holder.addSublayer(monarch(wu: wu, scale: scale, &r)) }
            }
        }
        return holder.sublayers == nil ? nil : holder
    }

    /// Nine different leaves do for all of them.
    private static func leaves(size: CGFloat, scale: CGFloat) -> [Bitmap] {
        (0..<9).map { i in
            FallArt.cached("falling-\(Int(size))-\(i)", scale) {
                makeBitmap(size * 1.3, size * 1.3, scale: scale, tone: Light.near) { ctx in
                    let h = (CGFloat(i) + 0.5) / 9
                    FallArt.leaf(ctx, [.maple, .maple, .oak, .maple, .ginkgo, .maple, .oval, .maple, .oak][i], at: P(size * 0.65, size * 0.65), size, turn: 0,
                                 FallArt.out(FallLook.loose(h, 0.1 + 0.8 * hash01(i, 77))), ribs: size > 10)
                }
            }
        }
    }

    private static func sprite(_ b: Bitmap, _ k: CGFloat) -> CALayer {
        let l = plainLayer()
        l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        l.contents = b.image
        l.bounds = CGRect(x: 0, y: 0, width: b.size.width * k, height: b.size.height * k)
        return l
    }

    /// Turning over and over: a spin, and at the same time the leaf showing now its face and now its edge.
    static func tumble(_ l: CALayer, spin: CGFloat, turns: Int, flips: Int, period: CFTimeInterval, phase: CGFloat, from a0: CGFloat) {
        let n = 24
        let a = CAKeyframeAnimation(keyPath: "transform")
        a.values = (0...n).map { i -> NSValue in
            let t = CGFloat(i) / CGFloat(n)
            let angle = a0 + spin * CGFloat(turns) * 2 * .pi * t + 0.5 * sin(t * 2 * .pi)
            let open = 0.24 + 0.76 * abs(cos(t * .pi * CGFloat(flips)))
            return NSValue(caTransform3D: CATransform3DConcat(CATransform3DMakeScale(1, open, 1), CATransform3DMakeRotation(angle, 0, 0, 1)))
        }
        a.duration = period
        a.repeatCount = .infinity
        a.timeOffset = period * CFTimeInterval(phase)
        l.add(a, forKey: "tumble")
    }

    private static func tumbling(_ b: Bitmap, _ d: Depth, wu: CGFloat, wind: CGFloat, _ r: inout RNG) -> CALayer {
        let l = sprite(b, r.range(0.78, 1.2)), pad = d.size
        let dur = r.range(d.fall) * (1 - 0.34 * wind), way: CGFloat = Env.weather.leftward ? -1 : 1
        let drift = way * (40 + 900 * wind * wind * r.range(0.8, 1.25) + 140 * wind) - d.slide * dur
        let x0 = r.range(min(0, -drift) - 20, wu + max(0, -drift) + 20), phase = r.unit()
        // From side to side as it comes down, quickest in the middle of each swing and almost stopping at the end of it.
        let swings = CGFloat(r.int(4, 7)), amp = r.range(d.swing) * (1 - 0.4 * wind), n = Int(swings) * 8, lag = r.range(0, 6.28)
        var pts: [CGPoint] = []
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n), a = t * swings * 2 * .pi + lag
            pts.append(P(x0 + drift * t + amp * sin(a), lerp(1000 + pad, -pad, t) - amp * 0.3 * cos(2 * a)))
        }
        let fall = CAKeyframeAnimation(keyPath: "position")
        fall.values = pts.map { NSValue(point: $0) }
        fall.duration = CFTimeInterval(dur)
        fall.repeatCount = .infinity
        fall.timeOffset = CFTimeInterval(dur * phase)
        l.position = pts[min(n, Int(phase * CGFloat(n)))]
        l.add(fall, forKey: "fall")
        tumble(l, spin: r.chance(0.5) ? 1 : -1, turns: r.int(0, 1), flips: r.int(1, 3), period: CFTimeInterval(r.range(2.6, 5.2) * (1 - 0.4 * wind)), phase: r.unit(), from: r.range(0, 6.28))
        return l
    }

    /// Blown along the sidewalk in hops.
    private static func scuttling(_ b: Bitmap, wu: CGFloat, wind: CGFloat, _ r: inout RNG) -> CALayer {
        let l = sprite(b, r.range(0.56, 0.8)), left = Env.weather.leftward
        let speed = r.range(120, 210) * (0.5 + wind) + (left ? 20 : -20), y0 = r.range(Layout.nearBase - 14, Layout.nearBase + 3)
        let gap = r.range(200, 900)                                  // so that they do not come round like a train set
        let dur = CFTimeInterval((wu + 80 + gap) / speed), hops = Int(r.range(12, 20))
        var vals: [NSValue] = []
        let n = hops * 4
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n), x = -40 + (wu + 80 + gap) * t
            let up = abs(sin(t * CGFloat(hops) * .pi)) * (4 + 20 * hash01(i / 4, UInt64(y0 * 10)))
            vals.append(NSValue(point: P(left ? wu - x : x, y0 + up)))
        }
        let a = CAKeyframeAnimation(keyPath: "position")
        a.values = vals
        a.duration = dur
        a.repeatCount = .infinity
        a.timeOffset = dur * CFTimeInterval(r.unit())
        l.position = P(-100, y0)
        l.add(a, forKey: "blow")
        tumble(l, spin: left ? 1 : -1, turns: 2, flips: 3, period: CFTimeInterval(r.range(0.9, 1.5)), phase: r.unit(), from: 0)
        return l
    }

    /// A monarch wandering about over the grass.
    private static func monarch(wu: CGFloat, scale: CGFloat, _ r: inout RNG) -> CALayer {
        let wing = FallArt.cached("monarch", scale) {
            makeBitmap(13, 16, scale: scale, tone: Light.near) { ctx in
                let ink = Light.daylit(0x1E1410)
                for (shape, s) in [([P(0.5, 7), P(3, 13.4), P(9.6, 15), P(12, 12), P(9.4, 8), P(3, 6.4)], CGFloat(1)), ([P(0.5, 6.6), P(6, 7.4), P(9.6, 5), P(8, 1.4), P(4, 1.2), P(1, 4.4)], 1)] {
                    let p = QuackArt.smooth(shape)
                    FallLife.fill(ctx, p, ink)
                    ctx.saveGState()
                    let c = P(p.boundingBox.midX, p.boundingBox.midY)
                    ctx.translateBy(x: c.x, y: c.y)
                    ctx.scaleBy(x: 0.72 * s, y: 0.7 * s)
                    ctx.translateBy(x: -c.x, y: -c.y)
                    FallLife.fill(ctx, p, Light.daylit(0xF07C18))
                    ctx.restoreGState()
                }
                strokeLine(ctx, [P(1, 7), P(8.6, 12)], ink, 0.7)
                strokeLine(ctx, [P(1, 6), P(7, 4)], ink, 0.6)
                for (x, y) in [(CGFloat(10.6), CGFloat(12.8)), (9.8, 10.2), (8.4, 2.6)] { fillCircle(ctx, P(x, y), 0.45, Light.daylit(0xFFFFFF)) }
            }
        }
        let l = plainLayer()
        for side: CGFloat in [-1, 1] {
            let w = imageLayer(wing, origin: .zero)
            w.anchorPoint = CGPoint(x: 0, y: 0.45)
            w.position = .zero
            w.transform = CATransform3DMakeScale(side, 1, 1)
            QuackPose.loop(w, "transform.scale.x", [side, side * 0.24, side], period: 0.42)
            l.addSublayer(w)
        }
        let n = 16, c = P(r.range(0.2, 0.8) * wu, r.range(230, 330)), a0 = r.range(0, 6.28)
        var pts: [NSValue] = []
        for i in 0...n {
            let a = CGFloat(i) / CGFloat(n) * 2 * .pi + a0
            pts.append(NSValue(point: P(c.x + cos(a) * wu * 0.24 + cos(a * 3 + 1) * 70, c.y + sin(a * 2) * 62 + sin(a * 5) * 26)))
        }
        let m = CAKeyframeAnimation(keyPath: "position")
        m.values = pts
        m.calculationMode = .cubic
        m.duration = CFTimeInterval(r.range(38, 54))
        m.repeatCount = .infinity
        m.timeOffset = m.duration * CFTimeInterval(r.unit())
        l.position = c
        l.add(m, forKey: "wander")
        QuackPose.loop(l, "transform.rotation.z", [-0.5, 0.35, -0.2, 0.5, -0.5], period: 7.3, phase: r.unit())
        return l
    }
}
