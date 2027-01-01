import AppKit
import QuartzCore

/// What is in the air, what crosses the sky, and who comes along the sidewalk.
enum SpringLife {

    private static let C = SpringCritters.self

    private static func flipped(_ l: CALayer, width: CGFloat, _ leftward: Bool) -> CALayer {
        guard leftward else { return l }
        let m = plainLayer()
        m.position = P(width, 0)
        m.transform = CATransform3DMakeScale(-1, 1, 1)
        m.addSublayer(l)
        return m
    }

    // MARK: Adrift

    static func air(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        let all = plainLayer()
        let amount = SpringTime.petals
        if amount > 0.05 && !Env.snowy { petals(all, depth, amount, wu: wu, scale: scale, rng: &r) }
        if SpringTime.fine {
            if SpringTime.day > 62 && SpringTime.day < 84 { fluff(all, depth, wu: wu, scale: scale, rng: &r) }
            if SpringTime.day > 12 && Env.isDay && depth != .far { for i in 0..<(depth == .mid ? 3 : 1) { all.addSublayer(butterfly(i, depth, wu: wu, scale: scale, rng: &r)) } }
        }
        return (all.sublayers ?? []).isEmpty ? nil : all
    }

    /// Cherry petals, which come down from about the height of the trees and not out of the sky.
    private static func petals(_ all: CALayer, _ depth: Dressing.Depth, _ amount: CGFloat, wu: CGFloat, scale: CGFloat, rng r: inout RNG) {
        let (count, size, top, low): (CGFloat, CGFloat, CGFloat, CGFloat)
        switch depth {
        case .far: (count, size, top, low) = (36, 5, 430, 110)
        case .mid: (count, size, top, low) = (46, 7, 480, 72)
        case .near: (count, size, top, low) = (18, 11, 640, -14)
        }
        let wind = Env.weather.wind, wet: CGFloat = Env.raining ? 0.5 : 1
        let shapes = (0..<4).map { i in
            ArtCache.bitmap("spring-petal-\(i)-\(Int(size * 10))-\(Int(scale * 100))") {
                makeBitmap(size * 1.3, size * 1.3, scale: scale, tone: Light.near) { ctx in
                    let m = size * 0.65, c = [RGBA(0xF8BCD2), RGBA(0xFFE4EE), RGBA(0xF4A4C2), RGBA(0xFFF2F6)][i]
                    let p = QuackArt.smooth([P(m, m - size * 0.5), P(m + size * 0.36, m + size * 0.06), P(m + size * 0.18, m + size * 0.48), P(m, m + size * 0.34), P(m - size * 0.2, m + size * 0.48), P(m - size * 0.36, m + size * 0.04)])
                    ctx.addPath(p)
                    ctx.setFillColor(Light.daylit(c).cg)
                    ctx.fillPath()
                    ctx.saveGState()
                    ctx.addPath(p)
                    ctx.clip()
                    fillEllipse(ctx, R(m - size * 0.2, m - size * 0.62, size * 0.4, size * 0.66), Light.daylit(c.mix(RGBA(0xE0507E), 0.32)))
                    ctx.restoreGState()
                }
            }
        }
        for i in 0..<Int(count * amount * wet * min(1.5, wu / 2000) * (1 + wind * 0.6)) {
            let l = centeredImageLayer(shapes[i % 4], center: .zero)
            let fall = CFTimeInterval(r.range(9, 16) * (depth == .near ? 0.9 : 1)), phase = r.unit()
            let blown = (Env.weather.leftward ? -1 : 1) * (20 + 200 * wind) - 90, x = r.range(0, wu) - blown / 2, from = top * r.range(0.7, 1), to = low + r.range(-8, 20)
            // it rocks from side to side as it comes down, and is quicker in the middle of each swing
            var xs: [CGFloat] = [], ys: [CGFloat] = [], turns: [CGFloat] = [], n = 12
            n += r.int(0, 3)
            let sway = r.range(10, 26) * (depth == .near ? 1.5 : 1), lean = r.range(0, 6.28)
            for j in 0...n {
                let t = CGFloat(j) / CGFloat(n), s: CGFloat = j % 2 == 0 ? 1 : -1
                xs.append(x + blown * t + s * sway)
                ys.append(lerp(from, to, t))
                turns.append(lean + s * 0.9 + t * 2)
            }
            QuackPose.loop(l, "position.x", xs, period: fall, phase: phase)
            QuackPose.loop(l, "position.y", ys, period: fall, phase: phase, ease: false)
            QuackPose.loop(l, "transform.rotation.z", turns, period: fall, phase: phase)
            QuackPose.loop(l, "transform.scale.x", [1, 0.3, 1, 0.5, 1], period: CFTimeInterval(r.range(1.6, 2.8)), phase: r.unit())
            QuackPose.loop(l, "opacity", [0, 1, 1, 1, 1, 1, 1, 1, 0], period: fall, phase: phase, ease: false)
            all.addSublayer(l)
        }
    }

    /// Poplar fluff, which in June gets into everything.
    private static func fluff(_ all: CALayer, _ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) {
        let q: CGFloat = depth == .near ? 6 : 3.6
        let bmp = ArtCache.bitmap("spring-fluff-\(Int(q * 10))-\(Int(scale * 100))") {
            makeBitmap(q * 2, q * 2, scale: scale, tone: Light.near) { ctx in
                drawGlow(ctx, at: P(q, q), radius: q, color: Light.daylit(0xFFFFFF), alpha: 0.55, additive: false, lamp: false)
                for i in 0..<14 { let a = CGFloat(i) * 2.4, d = q * 0.7 * hash01(i, 3); strokeLine(ctx, [P(q, q), P(q + cos(a) * d, q + sin(a) * d)], Light.daylit(0xFFFFFF).with(0.75), q * 0.08) }
            }
        }
        for _ in 0..<(depth == .near ? 6 : 14) {
            let l = centeredImageLayer(bmp, center: .zero), t = CFTimeInterval(r.range(26, 44)), ph = r.unit(), y = r.range(110, 470)
            QuackPose.loop(l, "position.x", Env.weather.leftward ? [wu + 20, -20] : [-20, wu + 20], period: t, phase: ph, ease: false)
            QuackPose.loop(l, "position.y", [y, y + r.range(20, 70), y - r.range(10, 40), y + r.range(0, 40), y], period: t / 2, phase: r.unit())
            all.addSublayer(l)
        }
    }

    /// Goes from flower to flower along the verge, never in a straight line, and now and then has a rest.
    private static func butterfly(_ i: Int, _ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let kinds: [SpringCritters.Wings] = SpringTime.day > 60 ? [.monarch, .swallowtail, .blue, .white] : [.blue, .white, .swallowtail]
        let size: CGFloat = depth == .near ? 1.5 : 1.25
        let l = C.butterfly(r.pick(kinds), size: size, scale: scale, period: CFTimeInterval(r.range(0.22, 0.32)), phase: r.unit())
        let rider = plainLayer(), home = P(wu * (0.16 + 0.68 * r.unit()), r.range(120, 210)), t = CFTimeInterval(r.range(30, 48))
        rider.addSublayer(l)
        var xs: [CGFloat] = [], ys: [CGFloat] = [], tilt: [CGFloat] = []
        let n = 26
        for j in 0...n {
            let a = CGFloat(j % n) / CGFloat(n) * 2 * .pi
            let p = P(home.x + cos(a) * 170 + (r.unit() - 0.5) * 70, home.y + sin(a * 2) * 50 + (j % 2 == 0 ? 20 : -14) + r.range(-10, 10))
            if j == n { xs.append(xs[0]); ys.append(ys[0]) } else { xs.append(p.x); ys.append(max(66, p.y)) }
        }
        for j in 0...n { let k = min(j, n - 1); tilt.append(max(-0.8, min(0.8, -(xs[k + 1] - xs[k]) / 70))) }
        let ph = r.unit()
        QuackPose.loop(rider, "position.x", xs, period: t, phase: ph)
        QuackPose.loop(rider, "position.y", ys, period: t, phase: ph)
        QuackPose.loop(rider, "transform.rotation.z", tilt, period: t, phase: ph)
        return rider
    }

    // MARK: Across the sky

    static func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let dry = Env.weather.precip == .none && !Env.weather.fog, calm = Env.weather.wind < 0.55
        if SpringTime.canadaDay && !Env.isDay && dry { return fireworks(scene, at: t) }
        var deck = [0, 0]
        if dry && calm { deck += [1, 1] }
        if dry && Env.isDay { deck += [2, 2] }
        if SpringTime.day > 62 { deck.removeFirst() }                       // most of the geese are home by then
        switch scene.rng.pick(deck) {
        case 1: return balloon(scene, at: t)
        case 2: return kites(scene, at: t)
        default: return geese(scene, at: t)
        }
    }

    /// Home from the south in a V, all but one of them.
    static func geese(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, left = scene.rng.chance(0.5), n = scene.rng.int(4, 5), size: CGFloat = 0.92
        let w = CGFloat(n) * 46 + 210, flock = plainLayer(), lead = P(w - 30, 130)
        func add(_ p: CGPoint, _ size: CGFloat, hurry: Bool = false) {
            let g = C.flyingGoose(size: size, scale: s, phase: scene.rng.unit()), h = plainLayer()
            h.position = p
            if hurry { h.speed = 1.7 }
            h.addSublayer(g)
            QuackPose.loop(h, "transform.translation.y", [-3, 3, -3], period: CFTimeInterval(scene.rng.range(2.4, 4)), phase: scene.rng.unit())
            flock.addSublayer(h)
        }
        for i in stride(from: n, to: 0, by: -1) {
            let d = CGFloat(i)
            add(P(lead.x - d * 47, lead.y + d * 23 + scene.rng.range(-3, 3)), size * 0.94)
            if i < n || scene.rng.chance(0.5) { add(P(lead.x - d * 43 - 8, lead.y - d * 21 + scene.rng.range(-3, 3)), size) }
        }
        add(lead, size * 1.03)
        add(P(20, lead.y - 62), size * 0.86, hurry: true)                   // wait for me
        // honking, as far as one can tell from down here
        let honk = C.part("honk", R(0, -10, 16, 20), s) { ctx in
            ctx.setLineCap(.round)
            for i in 0..<3 {
                ctx.addArc(center: P(0, 0), radius: 4 + CGFloat(i) * 4, startAngle: -0.55, endAngle: 0.55, clockwise: false)
                ctx.setStrokeColor(RGBA(0xFFFFFF, 0.9).cg)
                ctx.setLineWidth(1.1)
                ctx.strokePath()
            }
        }
        for (p, ph) in [(P(lead.x + 27, lead.y + 1), CGFloat(0)), (P(46, lead.y - 61), 0.5)] {
            let h = honk.layer(at: p)
            QuackPose.loop(h, "opacity", [0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0], period: 5, phase: ph)
            flock.addSublayer(h)
        }
        let y = scene.rng.range(640, 740)
        return scene.fly(flipped(flock, width: w, left), width: w, at: t, from: y, to: y + scene.rng.range(-30, 60), speed: 58, leftward: left, bob: 5, bobPeriod: 5)
    }

    /// A hot-air balloon, in no hurry. It glows when the burner is lit.
    static func balloon(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, left = scene.rng.chance(0.5), w: CGFloat = 130
        let sets: [[UInt32]] = SpringTime.nearlyCanadaDay ? [[0xE02836, 0xFBF6F0]] : [[0xF06A7C, 0xF8D65A, 0x58B4C8, 0xFBF6EA], [0xF49AB8, 0xFBF6F0], [0x6AB878, 0xF8DC6A, 0xF08A4A]]
        let pick = scene.rng.int(0, sets.count - 1), colors = sets[pick].map { RGBA($0) }, all = plainLayer()
        let shape: [(y: CGFloat, half: CGFloat)] = [(42, 8), (54, 19), (66, 29), (80, 39), (96, 46), (112, 48.4), (128, 46), (140, 39), (150, 27.5), (156, 13), (158, 0.1)]
        func envelope() -> CGPath { QuackArt.smooth(shape.map { P(65 - $0.half, $0.y) } + shape.dropLast().reversed().map { P(65 + $0.half, $0.y) }) }
        func stripes(_ ctx: CGContext, _ k: (RGBA) -> RGBA) {
            let n = 9
            for i in 0..<n {                                                // gores, narrowing to the sides as they go round
                let a0 = -CGFloat.pi / 2 + .pi * CGFloat(i) / CGFloat(n), a1 = a0 + .pi / CGFloat(n)
                let l = QuackArt.smooth(shape.map { P(65 + sin(a0) * ($0.half + 1), $0.y) } + shape.dropLast().reversed().map { P(65 + sin(a1) * ($0.half + 1), $0.y) })
                C.fill(ctx, l, k(colors[i % colors.count]))
            }
        }
        let bmp = C.part("balloon-\(pick)", R(0, 0, w, 162), s) { ctx in
            QuackArt.outline(ctx, [envelope()], width: 0.5)
            ctx.saveGState()
            ctx.addPath(envelope())
            ctx.clip()
            stripes(ctx) { $0 }
            drawGlow(ctx, at: P(44, 128), radius: 60, color: .white, alpha: 0.3, additive: false, lamp: false)
            fillEllipse(ctx, R(72, 30, 80, 120), RGBA(0x1A1438, 0.13))
            fillRect(ctx, R(0, 92, w, 7), RGBA(0xFFFFFF, 0.28))
            if SpringTime.nearlyCanadaDay { fillPoly(ctx, mapleLeaf(P(65, 84), 46), RGBA(0xFBF6F0)); fillPoly(ctx, mapleLeaf(P(65, 87), 39), RGBA(0xE02836)) }
            ctx.restoreGState()
            for x: CGFloat in [-7, -2.4, 2.4, 7] { strokeLine(ctx, [P(65 + x * 1.3, 46), P(65 + x, 21)], RGBA(0x3A2A20), 0.6) }
            // two people and a dog
            for (x, c, h) in [(CGFloat(60.6), UInt32(0xD8404A), UInt32(0x3A2418)), (69, 0x3A78B8, 0xD8A050)] {
                fillRound(ctx, R(x - 2.3, 17, 4.6, 8), 1.8, RGBA(c))
                fillCircle(ctx, P(x, 27.4), 2.3, RGBA(0xEDC2A2))
                fillEllipse(ctx, R(x - 2.4, 27.6, 4.8, 2.5), RGBA(h))
            }
            strokeLine(ctx, [P(70.6, 23), P(75, 28.4)], RGBA(0x3A78B8), 1.3)
            let basket = CGPath(roundedRect: R(56, 8, 18, 12.6), cornerWidth: 2.4, cornerHeight: 2.4, transform: nil)
            C.coat(ctx, [basket], box: R(56, 8, 18, 13), top: RGBA(0xC89658), bottom: RGBA(0x8A5A2C), edge: 0.5) { for i in 0..<5 { strokeLine(ctx, [P(55, 9.6 + CGFloat(i) * 2.3), P(75, 9.6 + CGFloat(i) * 2.3)], RGBA(0x6A4422, 0.7), 0.5) } }
            fillRect(ctx, R(55.4, 19.4, 19.2, 1.7), RGBA(0x6A4422))
        }
        all.addSublayer(bmp.layer(at: .zero))
        let lit = ArtCache.bitmap("spring-balloonlit-\(pick)-\(Int(s * 100))") {
            makeBitmap(w, 162, scale: s) { ctx in
                ctx.saveGState()
                ctx.addPath(envelope())
                ctx.clip()
                stripes(ctx) { $0.mix(RGBA(0xFFB050), 0.35) }
                ctx.restoreGState()
                SpringFlora.plain = true
                SpringFlora.blade(ctx, P(65, 33), P(65, 50), 5, RGBA(0xFF9A30))
                SpringFlora.blade(ctx, P(65, 33), P(65, 44), 3, RGBA(0xFFF0B0))
                SpringFlora.plain = false
            }
        }
        let fire = imageLayer(lit, origin: .zero), hi: CGFloat = Env.isDay ? 0.34 : 0.85
        QuackPose.loop(fire, "opacity", [0, 0, hi, hi * 0.8, hi, 0, 0, 0], period: 8.5)
        fire.opacity = 0
        all.addSublayer(fire)
        let y = scene.rng.range(600, 720)
        return scene.fly(flipped(all, width: w, left), width: w, at: t, from: y, to: y + scene.rng.range(20, 90), speed: 30, leftward: left, bob: 7, bobPeriod: 9)
    }

    /// A whole string of kites that has got away from somebody.
    static func kites(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, left = scene.rng.chance(0.5), n = 8, w: CGFloat = 430, all = plainLayer()
        let pairs: [[RGBA]] = [[RGBA(0xE8404E), RGBA(0xF8D040)], [RGBA(0x3A9AD8), RGBA(0xF8F4EC)], [RGBA(0xF48AB0), RGBA(0x9A7AD0)], [RGBA(0x5AB468), RGBA(0xF8E060)]]
        let points = (0..<n).map { i -> CGPoint in let u = CGFloat(i) / CGFloat(n - 1); return P(70 + u * 330, 40 + 110 * pow(u, 1.6)) }
        all.addSublayer(C.part("kiteline", R(0, 0, w, 170), s) { ctx in
            ctx.addPath(QuackArt.smooth([P(8, 6), P(30, 22), P(48, 28)] + points, closed: false))
            ctx.setStrokeColor(RGBA(0xF4F0E6, 0.8).cg)
            ctx.setLineWidth(0.8)
            ctx.strokePath()
            fillRound(ctx, R(3, 2, 9, 4), 1.6, RGBA(0xB07C40))               // the handle, still on the end of it
        }.layer(at: .zero))
        for (i, p) in points.enumerated() {
            let k = i % pairs.count, h = plainLayer()
            h.position = p
            let tail = plainLayer()
            tail.position = P(-7, -21)
            for j in 0..<4 {
                let bow = C.part("kitebow-\(k)", R(-5, -4, 10, 8), s) { ctx in for m: CGFloat in [-1, 1] { fillPoly(ctx, [.zero, P(m * 4, 2), P(m * 4, -2)], pairs[k][m < 0 ? 0 : 1]) } }.layer(at: P(-2 - CGFloat(j) * 3, -7 - CGFloat(j) * 8))
                QuackPose.loop(bow, "transform.translation.x", [-3, 3, -3], period: 1.5, phase: -CGFloat(j) * 0.18 + CGFloat(i) * 0.13)
                tail.addSublayer(bow)
            }
            h.addSublayer(tail)
            h.addSublayer(C.part("kite-\(k)", R(-20, -24, 42, 46), s) { ctx in
                let q: CGFloat = 19
                QuackArt.outline(ctx, [{ let m = CGMutablePath(); m.addLines(between: [P(q * 0.24, q), P(-q * 0.74, q * 0.42), P(-q * 0.36, -q * 1.1), P(q * 0.86, q * 0.04)]); m.closeSubpath(); return m }()], width: 0.5)
                SpringDecor.kite(ctx, .zero, q, pairs[k], tail: false)
            }.layer(at: .zero))
            QuackPose.loop(h, "transform.rotation.z", [-0.14, 0.14, -0.14], period: 1.9, phase: CGFloat(i) * 0.21)
            all.addSublayer(h)
        }
        let y = scene.rng.range(590, 690)
        return scene.fly(flipped(all, width: w, left), width: w, at: t, from: y, to: y + 120, speed: 66, leftward: left, bob: 9, bobPeriod: 3.6)
    }

    /// The first of July, down by the lake.
    static func fireworks(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, shells = 7
        for b in 0..<shells {
            let at = t + CFTimeInterval(b) * 1.15 + CFTimeInterval(scene.rng.range(0, 0.5))
            // they go up all over the lake, never two running in the same place, and the last is a maple leaf
            let side = (CGFloat(b % 3) + scene.rng.range(0.15, 0.85)) / 3, leaf = b == shells - 1
            let c = P(scene.wu * (leaf ? scene.rng.range(0.4, 0.6) : lerp(0.08, 0.92, side)), leaf ? 800 : scene.rng.range(690, 880)), size = leaf ? 1.25 : scene.rng.range(0.75, 1.2)
            let look = leaf ? 3 : b % 3
            let shell = plainLayer()
            shell.position = c
            func add(_ l: CALayer, _ path: String, _ values: [CGFloat], _ times: [Double]) {
                let k = CAKeyframeAnimation(keyPath: path)
                k.values = values.map { NSNumber(value: Double($0)) }
                k.keyTimes = times.map { NSNumber(value: $0) }
                k.duration = 3.2
                k.beginTime = at
                k.fillMode = .both
                k.isRemovedOnCompletion = false
                l.add(k, forKey: path)
            }
            let trail = centeredImageLayer(ArtCache.bitmap("spring-fwtrail-\(Int(s * 100))") { makeBitmap(6, 90, scale: s) { ctx in
                clipped(ctx, to: [P(2.2, 0), P(3.8, 0), P(3.6, 88), P(2.4, 88)]) { vGradient(ctx, R(0, 0, 6, 90), [(0, RGBA(0xFFC880, 0)), (1, RGBA(0xFFE6B8, 0.85))]) }
            } }, center: .zero)
            trail.opacity = 0
            add(trail, "position.y", [-330, -150, -46, -30], [0, 0.1, 0.24, 0.27])
            add(trail, "opacity", [0, 0.9, 0.8, 0], [0, 0.05, 0.2, 0.26])
            shell.addSublayer(trail)
            let flash = centeredImageLayer(ArtCache.bitmap("spring-fwflash-\(Int(s * 50))") { makeBitmap(300, 300, scale: s * 0.5) { ctx in drawGlow(ctx, at: P(150, 150), radius: 150, color: RGBA(0xFFD8C8), alpha: 0.5, lamp: false) } }, center: .zero)
            flash.opacity = 0
            add(flash, "opacity", [0, 1, 0.25, 0], [0.24, 0.27, 0.42, 0.7])
            shell.addSublayer(flash)
            for late in [false, true] {                              // the streaks, and the sparks they leave behind them
                let l = centeredImageLayer(burst(look, sparks: late, s), center: .zero)
                l.opacity = 0
                add(l, "transform.scale", [0.05, 0.55, 0.82, 0.95, 1, 1.03].map { $0 * size }, [0.25, 0.3, 0.37, 0.48, 0.66, 1])
                add(l, "position.y", [0, 0, -7, -30], [0, 0.4, 0.6, 1])
                add(l, "opacity", late ? [0, 0, 1, 0.5, 0.9, 0.35, 0.6, 0] : [0, 1, 1, 0.5, 0], late ? [0, 0.4, 0.5, 0.58, 0.66, 0.74, 0.82, 1] : (leaf ? [0.25, 0.27, 0.66, 0.78, 0.92] : [0.25, 0.27, 0.44, 0.6, 0.78]))
                shell.addSublayer(l)
            }
            scene.show(shell, in: .sky, for: at - t + 3.6)
        }
        return CFTimeInterval(shells) * 1.15 + 4
    }

    /// One shell at its widest: red, white, gold, or sparks in the shape of a maple leaf.
    private static func burst(_ look: Int, sparks: Bool, _ s: CGFloat) -> Bitmap {
        ArtCache.bitmap("spring-burst-\(look)-\(sparks)-\(Int(s * 100))") { makeBitmap(230, 230, scale: s) { ctx in
            let color = [RGBA(0xFF3A48), RGBA(0xFFF6EA), RGBA(0xFFC850), RGBA(0xFF3A48)][look], hot = color.mix(.white, 0.72), m = P(115, 115)
            func spark(_ p: CGPoint, _ q: CGFloat) {
                drawGlow(ctx, at: p, radius: q * 4.4, color: color, alpha: 0.75, lamp: false)
                fillCircle(ctx, p, q, hot)
            }
            func streak(_ a: CGFloat, _ r0: CGFloat, _ r1: CGFloat, _ w: CGFloat) {
                for i in 0..<9 {                                     // brighter and broader toward the head
                    let t0 = CGFloat(i) / 9, t1 = CGFloat(i + 1) / 9, x0 = lerp(r0, r1, t0), x1 = lerp(r0, r1, t1)
                    strokeLine(ctx, [P(m.x + cos(a) * x0, m.y + sin(a) * x0), P(m.x + cos(a) * x1, m.y + sin(a) * x1)], color.mix(hot, t1 * t1).with(0.08 + 0.85 * t1 * t1), w * (0.4 + 0.6 * t1))
                }
                spark(P(m.x + cos(a) * r1, m.y + sin(a) * r1), w * 0.95)
            }
            if look == 3 {
                let line = mapleLeaf(P(m.x, m.y - 92), 184)
                for i in 0..<line.count {
                    let a = line[i], b = line[(i + 1) % line.count], d = hypot(b.x - a.x, b.y - a.y), n = max(1, Int((d / 7).rounded()))
                    for j in 0..<n {
                        let t = CGFloat(j) / CGFloat(n), p = P(lerp(a.x, b.x, t), lerp(a.y, b.y, t))
                        if sparks { if hash01(i * 7 + j, 5) < 0.5 { spark(p, 0.9) } } else { spark(p, 1.5) }
                    }
                }
                return
            }
            for (ring, n, reach) in [(0, 34, CGFloat(104)), (1, 26, 74), (2, 16, 44)] {
                for i in 0..<n {
                    let a = (CGFloat(i) + 0.6 * (hash01(i, 11 + UInt64(ring)) - 0.5)) / CGFloat(n) * 2 * .pi, q = reach * lerp(0.84, 1, hash01(i, 21 + UInt64(ring)))
                    if sparks { for j in 0..<3 { let f = lerp(0.5, 1.02, hash01(i * 3 + j, 31 + UInt64(ring))); spark(P(m.x + cos(a + 0.03) * q * f, m.y + sin(a + 0.03) * q * f), 0.65) } }
                    else { streak(a, q * (ring == 0 ? 0.42 : 0.3), q, 1.25) }
                }
            }
        } }
    }

    // MARK: Along the sidewalk

    static func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        if Env.isNight { return scene.rng.pick([raccoon, raccoon, stroller, stroller, cyclist])(scene, t) }
        var deck = [ducks, ducks, ducks, stroller, stroller, cyclist, cyclist]
        if SpringTime.day > 30 { deck.append(goslings) }
        return scene.rng.pick(deck)(scene, t)
    }

    /// A mother duck with her ducklings behind her, and one who is always being left behind.
    static func ducks(_ scene: TorontoScene, _ t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, left = scene.rng.chance(0.75), n = scene.rng.int(5, 7), w = CGFloat(n) * 10 + 66, all = plainLayer()
        let mother = C.mallard(scale: s)
        mother.position = P(w - 17, 0)
        all.addSublayer(mother)
        for i in 0..<n {
            let last = i == n - 1, c = C.chick(scale: s, period: last ? 0.27 : 0.4, phase: scene.rng.unit()), x = w - 41 - CGFloat(i) * 10 - (last ? 15 : 0)
            let h = plainLayer()
            h.position = P(x, -CGFloat(i % 2) * 0.8)
            h.addSublayer(c)
            if last { QuackPose.loop(h, "transform.translation.x", [0, 0, 13, 13, 3, 0], period: 7.5) }                     // catches up, and then sees something interesting
            if i == 2 { QuackPose.loop(h, "transform.translation.y", [0, 0, 0, 3.4, 0, 2.2, 0, 0], period: 3.6) }          // this one hops
            all.addSublayer(h)
        }
        return scene.cross(flipped(all, width: w, left), width: w, at: t, pace: left ? 13 : 31, leftward: left, y: -5)
    }

    static func goslings(_ scene: TorontoScene, _ t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, left = scene.rng.chance(0.7), w: CGFloat = 130, all = plainLayer()
        for (x, size, ph) in [(CGFloat(22), CGFloat(0.94), CGFloat(0.4)), (108, 1, 0)] { let g = C.goose(size: size, scale: s, walking: true, phase: ph); g.position = P(x, 0); all.addSublayer(g) }
        for i in 0..<4 { let c = C.chick(.gosling, size: 1.1, scale: s, phase: scene.rng.unit()); c.position = P(46 + CGFloat(i) * 11, -1 - CGFloat(i % 2)); all.addSublayer(c) }
        return scene.cross(flipped(all, width: w, left), width: w, at: t, pace: left ? 14 : 31, leftward: left, y: -5)
    }

    static func cyclist(_ scene: TorontoScene, _ t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, left = scene.rng.chance(0.5), k = SpringPeople.Look.any(&scene.rng), w: CGFloat = 54
        let rider = SpringPeople.cyclist(k, color: scene.rng.pick([0x5AA6BC, 0xD85062, 0xF0C242, 0x7AB46A, 0xEFA0B8]), scale: s)
        rider.position = P(26, 0)
        let all = plainLayer()
        all.addSublayer(rider)
        if Light.lamp > 0.3 { all.addSublayer(headlamp(at: P(26 + 15, 20), scale: s)) }
        return scene.cross(flipped(all, width: w, left), width: w, at: t, pace: 62, leftward: left, y: -6)
    }

    private static func headlamp(at p: CGPoint, scale s: CGFloat) -> CALayer {
        let bmp = ArtCache.bitmap("spring-headlamp-\(Int(s * 100))") { makeBitmap(64, 40, scale: s) { ctx in
            drawPool(ctx, at: P(38, 8), rx: 24, ry: 7, color: RGBA(0xFFF0C0), alpha: 0.5)
            drawGlow(ctx, at: P(8, 28), radius: 8, color: RGBA(0xFFF6D8), alpha: 0.9)
        } }
        return imageLayer(bmp, origin: P(p.x - 8, p.y - 28))
    }

    /// Somebody out with the dog, or with flowers for somebody.
    static func stroller(_ scene: TorontoScene, _ t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, left = scene.rng.chance(0.6), k = SpringPeople.Look.any(&scene.rng), all = plainLayer()
        let wet = Env.raining || Env.snowy, period: CFTimeInterval = left ? 0.96 : 0.74, pace: CGFloat = left ? 21 : 29
        if !wet && scene.rng.chance(0.3) {
            let one = SpringPeople.walker(k, hands: .flowers, scale: s, period: period)
            one.position = P(16, 0)
            all.addSublayer(one)
            return scene.cross(flipped(all, width: 34, left), width: 34, at: t, pace: pace, leftward: left, y: -5)
        }
        let w: CGFloat = 76, dog = SpringPeople.dog(scene.rng.pick(SpringPeople.Dog.allCases), scale: s), hand = P(20 + 7.4 * k.tall, 31 * k.tall), at = P(53, 0), neck = P(at.x + dog.collar.x, dog.collar.y)
        let lead = C.part("lead-\(Int(hand.x * 10))-\(Int(neck.x * 10))-\(Int(neck.y * 10))", R(0, 0, w, 40), s) { ctx in
            ctx.addPath(QuackArt.smooth([hand, P(lerp(hand.x, neck.x, 0.4), lerp(hand.y, neck.y, 0.7)), neck], closed: false))
            ctx.setStrokeColor(RGBA(0xB8303A).cg)
            ctx.setLineWidth(0.6)
            ctx.strokePath()
        }.layer(at: .zero)
        let walker = SpringPeople.walker(k, hands: wet ? .umbrella : .leash, scale: s, period: period)
        walker.position = P(20, 0)
        dog.layer.position = at
        for l in [lead, walker, dog.layer] { all.addSublayer(l) }
        return scene.cross(flipped(all, width: w, left), width: w, at: t, pace: pace, leftward: left, y: -5)
    }

    /// Going home with somebody else's butter tart; sometimes with the whole family.
    static func raccoon(_ scene: TorontoScene, _ t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, left = scene.rng.chance(0.7), kits = scene.rng.chance(0.5) ? 3 : 0, w = 46 + CGFloat(kits) * 24, all = plainLayer(), period: CFTimeInterval = left ? 0.5 : 0.38
        let one = C.raccoon(scale: s, carrying: true, period: period)
        one.position = P(w - 22, 0)
        all.addSublayer(one)
        for i in 0..<kits { let c = C.raccoon(size: 0.58, scale: s, phase: scene.rng.unit(), period: period * 0.64); c.position = P(w - 56 - CGFloat(i) * 23, -0.5); all.addSublayer(c) }
        return scene.cross(flipped(all, width: w, left), width: w, at: t, pace: left ? 20 : 31, leftward: left, y: -5)
    }
}
