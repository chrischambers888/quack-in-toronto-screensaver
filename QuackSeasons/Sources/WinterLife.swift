import AppKit
import QuartzCore

/// What goes by in winter: in the air, across the sky and along the sidewalk. Everything is a few small
/// bitmaps on looping animations, so once it has been sent on its way it costs nothing to keep going.
enum WinterLife {

    // MARK: - In the air

    /// Diamond dust: on a clear day in a hard frost the air itself glitters.
    static func diamondDust(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        let w = Env.weather
        guard depth != .far, w.precip == .none, !w.fog, w.cloud < 0.5, WinterArt.thaw < 0.2, (w.feelsLike ?? w.temperature ?? -15) <= -10 else { return nil }
        let near = depth == .near
        let count = min(near ? 14 : 64, Int(wu * (near ? 0.0055 : 0.027)))
        let bmp = ArtCache.bitmap("winter-dust-\(Int(scale * 100))") {
            makeBitmap(20, 20, scale: max(1, scale)) { ctx in
                drawGlow(ctx, at: P(10, 10), radius: 5, color: RGBA(0xE6F4FF), alpha: 0.9, additive: false)
                for a: CGFloat in [0, .pi / 2] {                                  // a point of light with four short rays
                    let d = P(cos(a), sin(a)), q = P(-d.y, d.x)
                    fillPoly(ctx, [P(10 + d.x * 9, 10 + d.y * 9), P(10 + q.x * 0.8, 10 + q.y * 0.8), P(10 - d.x * 9, 10 - d.y * 9), P(10 - q.x * 0.8, 10 - q.y * 0.8)], .white)
                }
            }
        }
        let holder = plainLayer()
        for _ in 0..<count {
            let size = near ? r.range(13, 22) : r.range(6, 13)
            let drift = r.range(-120, 40), dur = CFTimeInterval(r.range(26, 44) * (near ? 0.6 : 1)), phase = CFTimeInterval(r.unit())
            let x0 = r.range(0, wu + 60), from = P(x0, 1020), to = P(x0 + drift, near ? -20 : 90)
            let l = plainLayer()
            l.anchorPoint = P(0.5, 0.5)
            l.contents = bmp.image
            l.bounds = CGRect(x: 0, y: 0, width: size, height: size)
            l.position = lerp(from, to, CGFloat(phase))
            let fall = CABasicAnimation(keyPath: "position")
            fall.fromValue = NSValue(point: from)
            fall.toValue = NSValue(point: to)
            fall.duration = dur
            fall.repeatCount = .infinity
            fall.timeOffset = dur * phase
            l.add(fall, forKey: "fall")
            // dark nearly all the time, and a flash when a facet comes round
            let a = r.range(0.16, 0.34), b = a + r.range(0.3, 0.45), hi = r.range(0.6, 1)
            Anim.keyframes(l, values: [0.05, 0.05, hi, 0.05, 0.05, hi * 0.7, 0.05, 0.05], keyTimes: [0, a, a + 0.035, a + 0.07, b, b + 0.03, b + 0.06, 1],
                           duration: CFTimeInterval(r.range(2.6, 5.4)), phase: r.unit())
            holder.addSublayer(l)
        }
        return holder
    }

    /// Smoke from a chimney standing at `p`: four puffs, for ever.
    static func smoke(at p: CGPoint, scale: CGFloat) -> [CALayer] {
        let bmp = ArtCache.bitmap("winter-puff-\(Int(scale * 100))") {
            makeBitmap(22, 22, scale: min(scale, 1.6), tone: Light.near) { ctx in drawGlow(ctx, at: P(11, 11), radius: 11, color: RGBA(0xC8D0E8), alpha: 0.85, additive: false) }
        }
        return (0..<4).map { i in
            let l = centeredImageLayer(bmp, center: p)
            l.opacity = 0
            let rise = CAKeyframeAnimation(keyPath: "position")
            rise.values = [p, P(p.x - 6, p.y + 16), P(p.x - 19, p.y + 32)].map { NSValue(point: $0) }
            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.3
            grow.toValue = 1.3
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.75, 0]
            fade.keyTimes = [0, 0.25, 1]
            for a in [rise, grow, fade] {
                a.duration = 5.2
                a.repeatCount = .infinity
                a.timeOffset = 5.2 * CFTimeInterval(i) / 4
            }
            l.add(rise, forKey: "rise")
            l.add(grow, forKey: "grow")
            l.add(fade, forKey: "fade")
            return l
        }
    }

    // MARK: - Across the sky

    static func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let w = Env.weather
        if Env.isNight && w.cloud < 0.5 && w.precip == .none && !w.fog && scene.rng.chance(0.4) { return aurora(scene, at: t) }
        if Env.isDay && scene.rng.chance(0.45) { return geese(scene, at: t) }
        return owl(scene, at: t)
    }

    /// A snowy owl, in no hurry at all: three slow beats and a long glide.
    static func owl(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * 1.25, white = RGBA(0xF4F6FC), shade = RGBA(0xA8B4D8), bar = RGBA(0x5A6484)
        let tone = Light.figure
        // drawn heading left
        let body = makeBitmap(66, 34, scale: s, tone: tone) { ctx in
            let tail = QuackArt.smooth([P(44, 18), P(63, 21), P(64, 16), P(62, 12), P(44, 11)])
            let trunk = QuackArt.smooth([P(8, 16), P(18, 23), P(36, 22), P(50, 17), P(40, 9), P(20, 7)])
            QuackArt.outline(ctx, [tail, trunk], width: 0.5)
            for (p, c) in [(tail, shade), (trunk, white)] {
                ctx.addPath(p)
                ctx.setFillColor(c.cg)
                ctx.fillPath()
            }
            ctx.saveGState()
            ctx.addPath(trunk)
            ctx.clip()
            fillEllipse(ctx, R(14, 0, 40, 13), shade.with(0.7))
            for k in 0..<9 { strokeLine(ctx, [P(24 + CGFloat(k % 5) * 4.6, 11 + CGFloat(k / 5) * 3.6), P(26.4 + CGFloat(k % 5) * 4.6, 11.6 + CGFloat(k / 5) * 3.6)], bar.with(0.6), 0.6) }
            ctx.restoreGState()
            for k in 0..<3 { strokeLine(ctx, [P(52 + CGFloat(k) * 4, 12), P(52.6 + CGFloat(k) * 4, 20)], bar.with(0.6), 0.7) }
            let head = QuackArt.ellipse(P(12.5, 17.4), 8.4, 7.8)
            QuackArt.outline(ctx, [head], width: 0.5)
            ctx.addPath(head)
            ctx.setFillColor(white.cg)
            ctx.fillPath()
            ctx.addPath(QuackArt.ellipse(P(9.6, 17), 5, 6))
            ctx.setFillColor(RGBA(0xDCE4F6).cg)
            ctx.fillPath()
            for x: CGFloat in [7.4, 12.2] {
                fillCircle(ctx, P(x, 18.4), 1.7, RGBA(0xFFCE3A))
                fillCircle(ctx, P(x - 0.3, 18.4), 0.85, RGBA(0x0A0A12))
            }
            fillPoly(ctx, [P(8.4, 16.6), P(10.4, 16.6), P(9, 13.8)], RGBA(0x22242E))
        }
        // one wing, hinged at its root at the bottom; the far one is the same, a shade darker
        func wing(_ dark: Bool) -> Bitmap {
            makeBitmap(44, 52, scale: s, tone: tone) { ctx in
                let p = QuackArt.smooth([P(8, 2), P(4, 20), P(8, 40), P(18, 50), P(23, 44), P(27, 46), P(29, 39), P(33, 40), P(33, 31), P(37, 30), P(35, 20), P(34, 8), P(26, 2)])
                QuackArt.outline(ctx, [p], width: 0.5)
                ctx.addPath(p)
                ctx.setFillColor((dark ? shade : white).cg)
                ctx.fillPath()
                ctx.saveGState()
                ctx.addPath(p)
                ctx.clip()
                for row in 0..<5 {
                    for k in 0..<5 { strokeLine(ctx, [P(13 + CGFloat(k) * 4.8, 8 + CGFloat(row) * 7), P(16 + CGFloat(k) * 4.8, 9 + CGFloat(row) * 7)], bar.with(dark ? 0.35 : 0.55), 0.8) }
                }
                ctx.restoreGState()
            }
        }
        let content = plainLayer()
        func hang(_ bmp: Bitmap, _ at: CGPoint, lag: CGFloat) -> CALayer {
            let l = imageLayer(bmp, origin: .zero)
            l.anchorPoint = P(0.4, 0.04)
            l.position = at
            let beat = CAKeyframeAnimation(keyPath: "transform.scale.y")
            beat.values = [0.62, 1, -0.62, 1, -0.62, 1, -0.62, 0.7, 0.62, 0.72, 0.62]
            beat.keyTimes = [0, 0.06, 0.15, 0.24, 0.33, 0.42, 0.51, 0.6, 0.74, 0.88, 1]
            let sweep = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            sweep.values = [0.5, 0.1, -0.2, 0.1, -0.2, 0.1, -0.2, 0.4, 0.5, 0.46, 0.5].map { $0 * -1 }
            sweep.keyTimes = beat.keyTimes
            for a in [beat, sweep] {
                a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: 10)
                a.duration = 7.4
                a.repeatCount = .infinity
                a.timeOffset = 7.4 * CFTimeInterval(lag)
            }
            l.transform = CATransform3DMakeScale(1, 0.62, 1)
            l.add(beat, forKey: "beat")
            l.add(sweep, forKey: "sweep")
            return l
        }
        content.addSublayer(hang(wing(true), P(23, 17), lag: 0.01))
        content.addSublayer(imageLayer(body, origin: .zero))
        content.addSublayer(hang(wing(false), P(28, 15), lag: 0))
        let leftward = scene.rng.chance(0.6)
        let y0 = scene.rng.range(720, 800)
        return scene.fly(facing(content, width: 66, mirrored: !leftward), width: 66, at: t, from: y0, to: y0 + scene.rng.range(-20, 70), speed: 62, leftward: leftward, bob: 7, bobPeriod: 7.4)
    }

    /// Turns something drawn facing one way to face the other.
    static func facing(_ content: CALayer, width: CGFloat, mirrored: Bool) -> CALayer {
        guard mirrored else { return content }
        let turn = plainLayer()
        turn.transform = CATransform3DConcat(CATransform3DMakeScale(-1, 1, 1), CATransform3DMakeTranslation(width, 0, 0))
        turn.addSublayer(content)
        return turn
    }

    /// Canada geese that never bothered to go south.
    static func geese(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * 1.25
        func frame(_ up: Bool) -> Bitmap {
            makeBitmap(30, 24, scale: s, tone: Light.figure) { ctx in
                let brown = RGBA(0x5E5248), dark = RGBA(0x1A1820)
                fillPoly(ctx, up ? [P(13, 12), P(17, 23), P(22, 12)] : [P(13, 11), P(20, 1), P(22, 11)], brown.scaled(0.7))
                ctx.addPath(QuackArt.ellipse(P(18, 11.4), 7, 2.9))
                ctx.setFillColor(brown.cg)
                ctx.fillPath()
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(12, 12), P(3.4, 13.4)], dark, 1.9)
                fillEllipse(ctx, R(1, 12, 4.2, 2.8), dark)
                fillEllipse(ctx, R(3.4, 11.8, 1.5, 1.4), .white)
                fillPoly(ctx, [P(24, 12.6), P(28.6, 12.2), P(24, 10)], dark)
                fillRect(ctx, R(22.6, 9.6, 2.4, 1.2), .white)
                fillPoly(ctx, up ? [P(12, 12), P(20, 23.4), P(21, 12)] : [P(12, 11.4), P(16, 0.6), P(21, 11.4)], brown)
            }
        }
        let a = frame(true), b = frame(false)
        let content = plainLayer(), n = scene.rng.int(3, 5)
        var width: CGFloat = 0
        for k in -n...n {
            let x = CGFloat(abs(k)) * 23 + scene.rng.range(-3, 3), y = CGFloat(k) * 15 + 15 * CGFloat(n) + scene.rng.range(-2, 2)
            let phase = scene.rng.unit()
            for (bmp, shift) in [(a, CGFloat(0)), (b, CGFloat(0.5))] {
                let l = imageLayer(bmp, origin: P(x, y))
                Anim.keyframes(l, values: [1, 1, 0, 0, 1], keyTimes: [0, 0.46, 0.5, 0.96, 1], duration: 0.62, phase: phase + shift - (phase + shift).rounded(.down))
                content.addSublayer(l)
            }
            width = max(width, x + 30)
        }
        let left = scene.rng.chance(0.5)
        return scene.fly(facing(content, width: width, mirrored: !left), width: width, at: t, from: scene.rng.range(720, 780), to: scene.rng.range(760, 840), speed: 74, leftward: left, bob: 4, bobPeriod: 5)
    }

    /// Faint green and violet curtains over the city for about forty seconds.
    static func aurora(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let W = scene.wu, life: CFTimeInterval = 42
        let all = plainLayer()
        let looks: [(low: RGBA, high: RGBA, base: CGFloat, height: CGFloat, alpha: CGFloat)] = [
            (RGBA(0x4CF0B0), RGBA(0x6A6CF0), 690, 290, 0.62), (RGBA(0x38E0C8), RGBA(0xA070F0), 640, 250, 0.5), (RGBA(0x8CFFB0), RGBA(0x7A58E0), 740, 230, 0.44)]
        for (i, k) in looks.enumerated() {
            let seed = scene.rng.next(), w = W * 0.74
            let bmp = makeBitmap(w, k.height, scale: 0.5) { ctx in
                ctx.setBlendMode(.plusLighter)
                let step: CGFloat = 5
                var x: CGFloat = 0
                while x < w {
                    let u = x / w, ends = smooth(0, 0.22, u) * (1 - smooth(0.78, 1, u))
                    let fold = noise1(x / 150, seed), ray = 0.35 + 0.65 * noise1(x / 17, seed &+ 1)
                    let foot = 30 + 62 * noise1(x / 210, seed &+ 2), tall = (0.5 + 0.5 * noise1(x / 60, seed &+ 3)) * (k.height - foot)
                    let a = k.alpha * ends * ray * (0.25 + 0.75 * fold)
                    let g = makeGradient([(0, k.low.with(0)), (0.1, k.low.with(a)), (0.35, k.low.mix(k.high, 0.35).with(a * 0.6)), (0.7, k.high.with(a * 0.3)), (1, k.high.with(0))])
                    ctx.saveGState()
                    ctx.clip(to: R(x, foot - 14, step + 3, tall + 14))
                    ctx.drawLinearGradient(g, start: P(0, foot - 14), end: P(0, foot + tall), options: [])
                    ctx.restoreGState()
                    x += step
                }
            }
            let x0 = W * (i == 0 ? 0.06 : i == 1 ? 0.3 : -0.06)
            let l = imageLayer(bmp, origin: P(x0, k.base - 60))
            QuackPose.loop(l, "transform.translation.x", [-46, 40, -46], period: 24 + CFTimeInterval(i) * 7, phase: CGFloat(i) * 0.3)
            QuackPose.loop(l, "transform.scale.y", [0.9, 1.12, 0.9], period: 9 + CFTimeInterval(i) * 2.6, phase: CGFloat(i) * 0.4)
            QuackPose.loop(l, "opacity", [0.5, 1, 0.62, 0.95, 0.5], period: 11 + CFTimeInterval(i) * 3.4, phase: CGFloat(i) * 0.21)
            all.addSublayer(l)
        }
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [0, 1, 1, 0]
        fade.keyTimes = [0, 0.2, 0.76, 1]
        fade.duration = life
        fade.beginTime = t
        fade.fillMode = .both
        fade.isRemovedOnCompletion = false
        all.opacity = 0
        all.add(fade, forKey: "fade")
        scene.show(all, in: .sky, for: life + 0.3)
        return life
    }

    // MARK: - Fireworks

    /// Whether it is the night for them: New Year's Eve, or the night after.
    static var newYear: Bool {
        let c = Almanack.calendar.dateComponents([.month, .day], from: Env.now.date)
        return (c.month == 12 && c.day == 31) || (c.month == 1 && c.day == 1)
    }

    private enum Burst: CaseIterable { case chrysanthemum, ring, willow, palm, heart }

    /// One shell, fully open. `ember` is what is left as it dies: the same shape, sparser and further out.
    private static func shell(_ kind: Burst, _ c: RGBA, _ second: RGBA, ember: Bool, seed: UInt64) -> Bitmap {
        makeBitmap(260, 260, scale: 1) { ctx in
            var r = RNG(seed)
            let o = P(130, 130)
            ctx.setBlendMode(.plusLighter)
            func spark(_ p: CGPoint, _ color: RGBA, _ s: CGFloat) {
                drawGlow(ctx, at: p, radius: s * 4.4, color: color, alpha: 0.75, lamp: false)
                fillCircle(ctx, p, s, color.mix(.white, 0.65))
            }
            func streak(_ a: CGFloat, _ from: CGFloat, _ to: CGFloat, _ color: RGBA, sag: CGFloat) {
                let n = 7
                for i in 0..<n {
                    let u0 = CGFloat(i) / CGFloat(n), u1 = CGFloat(i + 1) / CGFloat(n), d0 = lerp(from, to, u0), d1 = lerp(from, to, u1)
                    strokeLine(ctx, [P(o.x + cos(a) * d0, o.y + sin(a) * d0 - sag * u0 * u0), P(o.x + cos(a) * d1, o.y + sin(a) * d1 - sag * u1 * u1)], color.with((ember ? 0.3 : 0.85) * u1 * u1), 0.7 + 1.1 * u1)
                }
                spark(P(o.x + cos(a) * to, o.y + sin(a) * to - sag), color, ember ? 0.9 : 1.5)
            }
            switch kind {
            case .chrysanthemum:
                for i in 0..<46 { streak(CGFloat(i) / 46 * 2 * .pi + r.range(-0.05, 0.05), 24, r.range(86, 116), i % 2 == 0 ? c : c.mix(.white, 0.3), sag: 5) }
                for i in 0..<20 { streak(CGFloat(i) / 20 * 2 * .pi, 10, r.range(40, 56), second, sag: 3) }
            case .ring:
                for i in 0..<34 {
                    let a = CGFloat(i) / 34 * 2 * .pi
                    spark(P(o.x + cos(a) * 104, o.y + sin(a) * 46 + cos(a) * 26), c, ember ? 1 : 1.9)
                }
                for i in 0..<24 { streak(CGFloat(i) / 24 * 2 * .pi, 8, r.range(38, 52), second, sag: 2) }
            case .willow:
                for i in 0..<34 { streak(CGFloat(i) / 34 * 2 * .pi, 8, r.range(74, 102), RGBA(0xFFD78A), sag: r.range(16, 26)) }
            case .palm:
                for i in 0..<11 {
                    let a = CGFloat(i) / 11 * 2 * .pi + 0.2
                    for k in -1...1 { streak(a + CGFloat(k) * 0.045, 8, 104 - CGFloat(abs(k)) * 9, c, sag: 14) }
                }
            case .heart:
                let pts = WinterArt.heart(o, 92)
                for p in pts { spark(p, c, ember ? 1 : 2) }
                for i in 0..<pts.count { spark(lerp(pts[i], pts[(i + 1) % pts.count], 0.5), c, ember ? 0.8 : 1.5) }
            }
            if !ember { drawGlow(ctx, at: o, radius: 60, color: c.mix(.white, 0.4), alpha: 0.5, lamp: false) }
        }
    }

    /// A display behind the skyline: a score of shells over half a minute, and a finale. Returns how long it lasts.
    static func fireworks(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let inks = [RGBA(0xFF4A5E), RGBA(0x4AA8FF), RGBA(0x4CF08C), RGBA(0xFFCE4A), RGBA(0xC07AFF), RGBA(0xFF8AD0), RGBA(0x5CF0E8), RGBA(0xF4F8FF)]
        var r = scene.rng.fork()
        // a handful of different shells does for the whole show
        var stock: [(open: Bitmap, ember: Bitmap, ink: RGBA)] = []
        for (i, kind) in Burst.allCases.enumerated() {
            let a = inks[(i * 2 + r.int(0, 1)) % inks.count], b = r.pick(inks), seed = r.next()
            stock.append((shell(kind, a, b, ember: false, seed: seed), shell(kind, a, b, ember: true, seed: seed), kind == .willow ? RGBA(0xFFD78A) : a))
        }
        let trail = makeBitmap(8, 70, scale: 1) { ctx in
            for i in 0..<20 { fillEllipse(ctx, R(3 - CGFloat(i) * 0.06, CGFloat(i) * 3.3, 2 + CGFloat(i) * 0.1, 3.6), RGBA(0xFFE0A0, CGFloat(i) / 20 * 0.8)) }
            fillCircle(ctx, P(4, 66), 2, .white)
        }
        let flash = makeBitmap(200, 200, scale: 0.5) { ctx in drawGlow(ctx, at: P(100, 100), radius: 100, color: .white, alpha: 0.5, lamp: false) }
        func once(_ l: CALayer, _ path: String, _ values: [Any], _ times: [NSNumber], _ begin: CFTimeInterval, _ dur: CFTimeInterval, out: Bool = false) {
            let a = CAKeyframeAnimation(keyPath: path)
            a.values = values
            a.keyTimes = times
            a.duration = dur
            a.beginTime = begin
            a.fillMode = .both
            a.isRemovedOnCompletion = false
            if out { a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeOut), count: values.count - 1) }
            l.add(a, forKey: path)
        }
        let show = plainLayer()
        let W = scene.wu
        var turn = r.int(0, stock.count - 1)                                       // never the same shell twice running
        func fire(_ at: CFTimeInterval, x: CGFloat, y: CGFloat, size: CGFloat) {
            turn += r.int(1, stock.count - 1)
            let s = stock[turn % stock.count], up: CFTimeInterval = 1.1, pop = at + up
            let rocket = centeredImageLayer(trail, center: P(x, y))
            rocket.opacity = 0
            once(rocket, "position", [NSValue(point: P(x + r.range(-22, 22), 560)), NSValue(point: P(x, y - 26))], [0, 1], at, up, out: true)
            once(rocket, "opacity", [0, 0.9, 0.9, 0], [0, 0.1, 0.94, 1], at, up)
            show.addSublayer(rocket)
            let glow = centeredImageLayer(flash, center: P(x, y))
            glow.bounds = CGRect(x: 0, y: 0, width: size * 2.6, height: size * 2.2)
            glow.opacity = 0
            once(glow, "opacity", [0, 0.55, 0.16, 0], [0, 0.05, 0.35, 1], pop, 1.5)
            show.addSublayer(glow)
            for (bmp, ember) in [(s.open, false), (s.ember, true)] {
                let l = centeredImageLayer(bmp, center: P(x, y))
                l.opacity = 0
                let k = size / 260
                once(l, "transform.scale", ember ? [0.1 * k, 0.9 * k, 1.06 * k, 1.12 * k] : [0.03 * k, 0.72 * k, 0.95 * k, k], [0, 0.16, 0.45, 1], pop, 3.0)
                once(l, "opacity", ember ? [0, 0.1, 0.9, 0.35, 0.8, 0.2, 0.5, 0] : [0, 1, 1, 0.7, 0.25, 0.08, 0, 0], [0, 0.03, 0.3, 0.45, 0.58, 0.7, 0.84, 1], pop, 3.0)
                once(l, "position.y", [y, y, y - 14, y - 38], [0, 0.2, 0.6, 1], pop, 3.0)
                l.transform = CATransform3DMakeScale(k, k, 1)
                show.addSublayer(l)
            }
        }
        var at = t + 0.3
        for _ in 0..<14 {
            let x = r.range(0.08, 0.92) * W
            fire(at, x: x, y: r.range(760, 900), size: r.range(200, 310))
            if r.chance(0.35) { fire(at + 0.35, x: x < W / 2 ? x + r.range(260, 420) : x - r.range(260, 420), y: r.range(740, 860), size: r.range(160, 220)) }
            at += CFTimeInterval(r.range(0.9, 2.1))
        }
        at += 1
        // never more than three in a second, here or anywhere: faster than that can harm people who are sensitive to flashing
        for k in 0..<7 { fire(at + CFTimeInterval(k) * 0.4, x: W * (0.14 + 0.12 * CGFloat(k)), y: 800 + 80 * sin(CGFloat(k) / 6 * .pi), size: 270) }
        let dur = at - t + 7
        scene.show(show, in: .sky, for: dur)
        return dur
    }

    // MARK: - Along the sidewalk

    /// Everybody here is drawn facing right.
    static func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        switch Env.foul ? 0 : scene.rng.int(0, 4) {
        case 0: return plough(scene, at: t)
        case 1: return sledRide(scene, at: t)
        case 2: return husky(scene, at: t)
        case 3: return skier(scene, at: t)
        default: return raccoon(scene, at: t)
        }
    }

    /// Two drawings of the same person, turn about: near enough to walking at this size.
    static func stepping(width: CGFloat, height: CGFloat, scale: CGFloat, period: CFTimeInterval, bounce: CGFloat = 0.8, phase: CGFloat = 0, _ draw: (CGContext, Int) -> Void) -> CALayer {
        let both = plainLayer()
        for k in 0..<2 {
            let l = imageLayer(makeBitmap(width, height, scale: scale, tone: Light.figure) { draw($0, k) }, origin: .zero)
            let a = CAKeyframeAnimation(keyPath: "opacity")
            a.values = k == 0 ? [1, 0] : [0, 1]
            a.keyTimes = [0, 0.5, 1]
            a.calculationMode = .discrete
            a.duration = period
            a.repeatCount = .infinity
            a.timeOffset = period * CFTimeInterval(phase)
            l.opacity = k == 0 ? 1 : 0
            l.add(a, forKey: "step")
            both.addSublayer(l)
        }
        if bounce > 0 { QuackPose.loop(both, "transform.translation.y", [0, bounce, 0], period: period / 2, phase: phase) }
        return both
    }

    private static func send(_ scene: TorontoScene, _ content: CALayer, width: CGFloat, at t: CFTimeInterval, pace: CGFloat, leftward: Bool, y: CGFloat = -4) -> CFTimeInterval {
        scene.cross(facing(content, width: width, mirrored: leftward), width: width, at: t, pace: pace, leftward: leftward, y: y)
    }

    /// The little plough that does the sidewalks, its amber light going round and snow coming off the blade.
    static func ploughLayer(scale s: CGFloat) -> CALayer {
        let content = plainLayer()
        let puff = ArtCache.bitmap("winter-plume-\(Int(s * 100))") {
            makeBitmap(20, 20, scale: s, tone: Light.near) { ctx in
                drawGlow(ctx, at: P(10, 10), radius: 10, color: RGBA(0xEEF3FF), alpha: 0.9, additive: false)
                for k in 0..<7 { fillCircle(ctx, P(10 + cos(CGFloat(k) * 2.4) * CGFloat(2 + k), 10 + sin(CGFloat(k) * 2.4) * CGFloat(2 + k)), 0.9, .white) }
            }
        }
        for i in 0..<5 {
            let l = centeredImageLayer(puff, center: P(62, 6))
            let fly = CAKeyframeAnimation(keyPath: "position")
            fly.values = [P(60, 5), P(68, 15 + CGFloat(i % 3) * 3), P(77, 9 + CGFloat(i % 2) * 3), P(80, 1)].map { NSValue(point: $0) }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 0.8, 0]
            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.35
            grow.toValue = 1.15
            for a in [fly, fade, grow] {
                a.duration = 0.9
                a.repeatCount = .infinity
                a.timeOffset = 0.9 * CFTimeInterval(i) / 5
            }
            l.add(fly, forKey: "fly")
            l.add(fade, forKey: "fade")
            l.add(grow, forKey: "grow")
            content.addSublayer(l)
        }
        let body = ArtCache.bitmap("winter-plough-\(Int(s * 100))") {
            makeBitmap(74, 46, scale: s, tone: Light.near) { ctx in
                let orange = RGBA(0xE07A1E), dark = RGBA(0x14161F)
                fillRound(ctx, R(6, 2.4, 45, 8.6), 4.2, dark)                      // tracks
                for k in 0..<5 {
                    fillCircle(ctx, P(11 + CGFloat(k) * 8.8, 6.7), 2.9, RGBA(0x4A5068))
                    fillCircle(ctx, P(11 + CGFloat(k) * 8.8, 6.7), 1.1, dark)
                }
                fillRound(ctx, R(4, 10, 22, 14), 2, orange)                        // engine, then cab
                fillRect(ctx, R(4, 10, 22, 4), orange.scaled(0.72))
                for k in 0..<4 { fillRect(ctx, R(7, 15.4 + CGFloat(k) * 1.9, 9, 0.8), dark.with(0.7)) }
                fillRect(ctx, R(8, 24, 2, 7), dark)
                fillPoly(ctx, [P(24, 10), P(50, 10), P(50, 22), P(46.5, 37), P(26, 37), P(24, 24)], orange)
                let glass = [P(28, 21), P(47, 21), P(44.4, 34.4), P(28, 34.4)]
                clipped(ctx, to: glass) {
                    vGradient(ctx, R(26, 20, 24, 16), [(0, RGBA(0x8AB0D8)), (1, RGBA(0xCFE4F6))])
                    fillRound(ctx, R(32, 16, 9, 11), 3, RGBA(0x2A4A6E))             // the driver, and a mug on the dash
                    fillCircle(ctx, P(36.6, 29), 3, RGBA(0xD8A07A))
                    fillEllipse(ctx, R(33.2, 29.8, 6.8, 4.2), RGBA(0xC8303A))
                    strokeLine(ctx, [P(38, 24), P(43, 23)], RGBA(0x2A4A6E), 1.6)
                }
                fillRect(ctx, R(25, 37, 23, 1.8), dark)
                fillRect(ctx, R(25, 16, 25, 1.4), RGBA(0xF4F4F4))
                strokeLine(ctx, [P(48, 9), P(58, 7)], RGBA(0x5A6078), 2.4)          // the blade
                fillPoly(ctx, [P(57, 1), P(60, 1.6), P(61.4, 8), P(64, 16), P(60, 16.6), P(57, 9)], RGBA(0xF2C230))
                strokeLine(ctx, [P(60, 1.6), P(61.4, 8), P(64, 16)], RGBA(0xFFF0B0), 0.8)
                drawSnow(ctx, along: [P(4, 24), P(24, 24)], thick: 2.4, color: ShopArt.snow, seed: 3)
                drawSnow(ctx, along: [P(40, 38.8), P(48, 38.8)], thick: 1.8, color: ShopArt.snow, seed: 4)
                fillRect(ctx, R(33, 38.8, 4.6, 3.6), RGBA(0xFFA020))
                drawGlow(ctx, at: P(50.6, 15), radius: 9, color: RGBA(0xFFF2C8), alpha: 0.9)
                fillCircle(ctx, P(50.4, 14.6), 1.4, RGBA(0xFFFBEA))
            }
        }
        let shell = imageLayer(body, origin: .zero)
        content.addSublayer(shell)
        QuackPose.loop(shell, "transform.translation.y", [0, 0.5, 0], period: 0.22)
        // the beacon: a glow on top, and a beam that sweeps past
        let beam = ArtCache.bitmap("winter-amber-\(Int(s * 100))") {
            makeBitmap(90, 60, scale: min(s, 1.6)) { ctx in
                drawPool(ctx, at: P(45, 30), rx: 44, ry: 13, color: RGBA(0xFFA428), alpha: 0.75)
                drawGlow(ctx, at: P(45, 30), radius: 15, color: RGBA(0xFFC060), alpha: 0.9)
            }
        }
        let l = centeredImageLayer(beam, center: P(35.3, 40.6))
        QuackPose.loop(l, "transform.scale.x", [-1, 1, -1], period: 1.3, ease: true)
        QuackPose.loop(l, "opacity", [0.35, 1, 0.35], period: 0.65)
        content.addSublayer(l)
        return content
    }

    static func plough(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let left = scene.rng.chance(0.5)
        return send(scene, ploughLayer(scale: scene.pixelScale * Layout.nearZoom), width: 74, at: t, pace: left ? 26 : 44, leftward: left)
    }

    /// A child on a sled, being given a ride home.
    private static func sledRide(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, who = scene.rng.fork()
        let content = plainLayer()
        let sled = makeBitmap(56, 26, scale: s, tone: Light.figure) { ctx in
            var r = who
            strokeLine(ctx, [P(26, 3.4), P(55, 14)], RGBA(0xE8DCC0), 0.5)
            ctx.setLineCap(.round)
            ctx.addPath(QuackArt.smooth([P(2, 1.4), P(22, 1.4), P(27, 3), P(26, 6.4)], closed: false))
            ctx.setStrokeColor(WinterArt.wood.cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            ctx.setLineCap(.butt)
            _ = r.next()
            WinterFolk.person(ctx, P(11, 2.6), 17, facing: 1, .sit, hand: P(0.1, 0.34), other: P(-0.14, -0.2), rng: &r)
        }
        content.addSublayer(imageLayer(sled, origin: .zero))
        let adult = stepping(width: 36, height: 30, scale: s, period: 0.8) { ctx, k in
            var r = who
            WinterFolk.person(ctx, P(17, 1), 26, facing: 1, k == 0 ? .trudge : .stand, hand: P(0.16, -0.26), other: P(-0.3, -0.22), rng: &r)
        }
        adult.position = P(44, 0)
        content.addSublayer(adult)
        let left = scene.rng.chance(0.65)
        return send(scene, content, width: 76, at: t, pace: left ? 16 : 30, leftward: left)
    }

    /// A husky taking somebody for a run.
    private static func husky(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, who = scene.rng.fork()
        let content = plainLayer()
        let owner = stepping(width: 42, height: 32, scale: s, period: 0.44, bounce: 1.4) { ctx, k in
            var r = who
            WinterFolk.person(ctx, P(17, 1), 26, facing: 1, k == 0 ? .trudge : .stand, hand: P(0.5, -0.06), other: k == 0 ? P(-0.2, -0.1) : P(0.1, -0.12), rng: &r)
        }
        let dog = stepping(width: 42, height: 26, scale: s, period: 0.36, bounce: 1.2, phase: 0.3) { ctx, k in
            let grey = RGBA(0x4A5266), white = RGBA(0xF2F4FA), dark = RGBA(0x14161F)
            ctx.setLineCap(.round)
            let legs: [(CGFloat, CGFloat)] = k == 0 ? [(10, 4), (13, 9), (26, 32), (28, 24)] : [(10, 11), (13, 14), (26, 25), (28, 29)]
            for (i, l) in legs.enumerated() { strokeLine(ctx, [P(l.0, 9), P(l.1, 1.4)], i % 2 == 0 ? RGBA(0xC8CEDC) : white, 2.2) }
            let tail = QuackArt.smooth([P(9, 13), P(3, 17), P(4, 22.4), P(9, 21), P(8, 18), P(11, 16)])
            let trunk = QuackArt.smooth([P(8, 9), P(8, 14), P(16, 15.6), P(27, 16), P(31, 12), P(27, 7.4), P(16, 7.6)])
            let head = QuackArt.smooth([P(27, 14), P(29, 19.6), P(34, 20.4), P(36.6, 17.4), P(41, 15.8), P(40, 13.4), P(33, 12)])
            QuackArt.outline(ctx, [tail, trunk, head], width: 0.35)
            for (p, c) in [(tail, grey), (trunk, grey), (head, grey)] {
                ctx.addPath(p)
                ctx.setFillColor(c.cg)
                ctx.fillPath()
            }
            ctx.saveGState()
            ctx.addPath(trunk)
            ctx.clip()
            fillEllipse(ctx, R(6, 3, 30, 8.4), white)
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(head)
            ctx.clip()
            fillEllipse(ctx, R(30, 10, 14, 7.4), white)
            ctx.restoreGState()
            for x: CGFloat in [29.4, 32] { fillPoly(ctx, [P(x, 18.6), P(x + 0.8, 24), P(x + 3, 19.4)], grey.scaled(0.8)) }
            fillCircle(ctx, P(34.4, 17.6), 0.8, RGBA(0x6AC8FF))
            fillCircle(ctx, P(40.6, 15.2), 0.9, dark)
            fillPoly(ctx, [P(36.4, 13), P(39, 13.2), P(38, 10.6)], RGBA(0xF07A8A))
            strokeLine(ctx, [P(27.6, 12.4), P(29.4, 17)], RGBA(0xD8303A), 1.4)
        }
        dog.position = P(46, 0)
        content.addSublayer(dog)
        let leash = makeBitmap(50, 20, scale: s, tone: Light.figure) { ctx in strokeLine(ctx, [P(1, 15), P(18, 12), P(46, 12.4)], RGBA(0xD8303A), 0.6) }
        content.addSublayer(imageLayer(leash, origin: P(29, 2)))
        content.addSublayer(owner)
        let left = scene.rng.chance(0.5)
        return send(scene, content, width: 88, at: t, pace: left ? 28 : 46, leftward: left)
    }

    /// Off to the office by the only sensible means, briefcase on back.
    private static func skier(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, who = scene.rng.fork()
        let content = stepping(width: 64, height: 32, scale: s, period: 1.5, bounce: 0.7) { ctx, k in
            var r = who
            ctx.setLineCap(.round)
            let near: CGFloat = k == 0 ? 6 : -5
            for (dx, c) in [(-near, RGBA(0x8A2A30)), (near, RGBA(0xE04A40))] {
                ctx.addPath(QuackArt.smooth([P(12 + dx, 1.6), P(44 + dx, 1.4), P(50 + dx, 3.4)], closed: false))
                ctx.setStrokeColor(c.cg)
                ctx.setLineWidth(1.2)
                ctx.strokePath()
            }
            let hand = k == 0 ? P(0.34, -0.04) : P(-0.14, -0.2), other = k == 0 ? P(-0.24, -0.16) : P(0.32, -0.02)
            for h in [hand, other] { strokeLine(ctx, [P(32 + 2 + h.x * 26, 1 + 18.7 + h.y * 26), P(32 + 2 + h.x * 26 - 11, 1.4)], RGBA(0x2A3040), 0.7) }
            WinterFolk.person(ctx, P(32, 1.4), 26, facing: 1, k == 0 ? .ski : .stand, hand: hand, other: other, rng: &r)
            fillRound(ctx, R(21.6, 12, 8, 7.4), 1, RGBA(0x6A3E22))
            fillRect(ctx, R(25, 12, 1.2, 7.4), RGBA(0xE8C060))
        }
        let left = scene.rng.chance(0.4)
        return send(scene, content, width: 64, at: t, pace: left ? 30 : 50, leftward: left)
    }

    /// A raccoon making off with a toque, and the person it used to belong to.
    private static func raccoon(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom, who = scene.rng.fork()
        let content = plainLayer()
        let owner = stepping(width: 40, height: 34, scale: s, period: 0.36, bounce: 1.6) { ctx, k in
            var r = who
            WinterFolk.person(ctx, P(18, 1), 26, facing: 1, k == 0 ? .trudge : .stand, hand: k == 0 ? P(0.34, 0.14) : P(0.3, 0.24), other: k == 0 ? P(0.2, 0.28) : P(0.26, 0.12), rng: &r)
            // the hat is gone: a cold head, and very little on it
            var q = who
            _ = q.pick(WinterFolk.coats)
            _ = q.pick(WinterFolk.knits)
            let skin = q.pick(WinterFolk.skin), c = P(18 + (k == 0 ? 0.145 : 0.01) * 26, 1 + 0.86 * 26)
            fillCircle(ctx, P(c.x, c.y + 0.3), 3.2, skin)
            for d in 0..<3 { strokeLine(ctx, [P(c.x - 1 + CGFloat(d), c.y + 3.2), P(c.x - 2 + CGFloat(d), c.y + 5.2)], RGBA(0x3A2A20), 0.4) }
            fillCircle(ctx, P(c.x + 1.2, c.y), 0.4, RGBA(0x10121E))
            fillEllipse(ctx, R(c.x + 1.2, c.y - 2, 1.4, 1.6), RGBA(0x5A2020))
        }
        content.addSublayer(owner)
        let thief = stepping(width: 46, height: 30, scale: s, period: 0.26, bounce: 1.3) { ctx, k in
            let fur = RGBA(0x7A8092), dark = RGBA(0x20222C), pale = RGBA(0xE4E6EC)
            ctx.setLineCap(.round)
            let legs: [(CGFloat, CGFloat)] = k == 0 ? [(18, 13), (28, 33)] : [(18, 21), (28, 26)]
            for l in legs { strokeLine(ctx, [P(l.0, 6), P(l.1, 1.2)], dark, 2.2) }
            let tail = QuackArt.smooth([P(15, 9), P(7, 13), P(2, 11), P(3, 6.4), P(9, 6), P(15, 6)])
            let trunk = QuackArt.smooth([P(13, 5), P(14, 12), P(22, 15), P(30, 12), P(31, 6), P(22, 4)])
            let head = QuackArt.smooth([P(27, 9), P(27, 15.4), P(33, 17.4), P(38, 14), P(43, 10.6), P(40, 8), P(32, 7)])
            QuackArt.outline(ctx, [tail, trunk, head], width: 0.35)
            for p in [tail, trunk, head] {
                ctx.addPath(p)
                ctx.setFillColor(fur.cg)
                ctx.fillPath()
            }
            ctx.saveGState()
            ctx.addPath(tail)
            ctx.clip()
            for x: CGFloat in [3.6, 8, 12.4] { fillRect(ctx, R(x, 4, 2, 12), dark) }
            ctx.restoreGState()
            ctx.saveGState()
            ctx.addPath(head)
            ctx.clip()
            fillEllipse(ctx, R(34, 5, 12, 7), pale)
            fillPoly(ctx, [P(31, 14.6), P(38.6, 13.4), P(39, 10.6), P(31.6, 10.4)], dark)
            ctx.restoreGState()
            fillCircle(ctx, P(35.4, 12.5), 0.85, .white)
            fillCircle(ctx, P(42.6, 10.2), 0.9, dark)
            // the toque, much too big
            let wool = RGBA(0x2A8FA0), gold = RGBA(0xF2C84A)
            let crown = QuackArt.smooth([P(24.6, 15.4), P(25, 21), P(28.6, 25.4), P(33.6, 25.2), P(36.8, 21.6), P(36.9, 17.2), P(31, 15.6)])
            ctx.saveGState()
            ctx.addPath(crown)
            ctx.clip()
            fillRect(ctx, R(22, 12, 18, 16), wool)
            for y: CGFloat in [20.2, 23.2] { strokeLine(ctx, [P(22, y - 1.4), P(40, y + 1.4)], gold, 1.1) }
            ctx.restoreGState()
            strokeLine(ctx, [P(24.6, 16), P(37, 17.9)], QuackArt.ink, 3.9)
            strokeLine(ctx, [P(24.8, 16), P(36.8, 17.9)], wool.scaled(0.8), 3.1)
            for i in 0..<7 { strokeLine(ctx, [P(25.8 + CGFloat(i) * 1.75, 15 + CGFloat(i) * 0.27), P(25.6 + CGFloat(i) * 1.75, 17.4 + CGFloat(i) * 0.27)], RGBA(0x0E4452, 0.7), 0.5) }
            fillCircle(ctx, P(31, 26.8), 2.2, gold)
        }
        thief.position = P(58, 0)
        content.addSublayer(thief)
        let left = scene.rng.chance(0.5)
        return send(scene, content, width: 104, at: t, pace: left ? 40 : 58, leftward: left)
    }

    /// Carollers, for December: four voices, one lantern, and roughly the same tune.
    static func carollers(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom
        let content = plainLayer()
        let heights: [CGFloat] = [26, 18, 25, 23]
        for (i, h) in heights.enumerated() {
            let who = scene.rng.fork()
            let l = stepping(width: 34, height: 34, scale: s, period: 0.9, bounce: 0.9, phase: CGFloat(i) * 0.27) { ctx, k in
                var r = who
                let hand = P(0.3, 0.02), sh = P(12, 1 + h * 0.72)
                WinterFolk.person(ctx, P(12, 1), h, facing: 1, k == 0 ? .walk : .stand, hand: hand, other: P(0.24, -0.02), rng: &r)
                fillEllipse(ctx, R(12 + h * 0.07, 1 + h * 0.79, 1.5, k == 0 ? 2 : 1.3), RGBA(0x4A1418))
                if i == 2 {                                                        // the lantern, on a stick
                    strokeLine(ctx, [P(sh.x + hand.x * h, sh.y - 4), P(sh.x + hand.x * h + 4, sh.y + 9)], RGBA(0x4A2E1C), 0.9)
                } else {                                                           // a book of words
                    let b = P(sh.x + hand.x * h, sh.y + hand.y * h)
                    fillPoly(ctx, [P(b.x - 1, b.y - 1), P(b.x + 3.4, b.y + 1), P(b.x + 3.4, b.y + 5.4), P(b.x - 1, b.y + 3.4)], i == 0 ? RGBA(0xB81E2C) : RGBA(0x1F6A45))
                    fillPoly(ctx, [P(b.x - 1.4, b.y - 0.6), P(b.x - 2.6, b.y + 1), P(b.x - 2.6, b.y + 5), P(b.x - 1.4, b.y + 3.4)], RGBA(0xF4EEDC))
                }
            }
            l.position = P(CGFloat(i) * 15, 0)
            content.addSublayer(l)
            if i == 2 {
                let lamp = imageLayer(makeBitmap(50, 50, scale: s) { ctx in
                    drawGlow(ctx, at: P(25, 25), radius: 25, color: RGBA(0xFFC870), alpha: 0.7)
                    WinterArt.lantern(ctx, P(25, 20), 9)
                }, origin: P(30 + 12 + h * 0.3 + 4 - 25, 1 + h * 0.72 + 9 - 28))
                QuackPose.loop(lamp, "opacity", [0.86, 1, 0.9, 1, 0.86], period: 1.7)
                content.addSublayer(lamp)
            }
        }
        let note = makeBitmap(9, 12, scale: s) { ctx in
            let head = QuackArt.ellipse(P(3, 2.6), 2.2, 1.7, rot: 0.3), stem = CGPath(rect: R(4.5, 2.6, 0.9, 7.6), transform: nil)
            let hook = QuackArt.smooth([P(5.2, 10.2), P(7.8, 8.6), P(7.4, 6.4), P(5.2, 7.6)])
            QuackArt.outline(ctx, [head, stem, hook], width: 0.35)
            for p in [head, stem, hook] {
                ctx.addPath(p)
                ctx.setFillColor(RGBA(0xFFF4C8).cg)
                ctx.fillPath()
            }
        }
        for i in 0..<5 {
            let x = 16 + CGFloat(i) * 11
            let l = centeredImageLayer(note, center: P(x, 30))
            l.opacity = 0
            let rise = CAKeyframeAnimation(keyPath: "position")
            rise.values = [P(x, 27), P(x + (i % 2 == 0 ? 5 : -4), 40), P(x + (i % 2 == 0 ? 1 : 3), 54)].map { NSValue(point: $0) }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.15, 0.6, 1]
            for a in [rise, fade] {
                a.duration = 3.1
                a.repeatCount = .infinity
                a.timeOffset = 3.1 * CFTimeInterval((i * 2) % 5) / 5
            }
            l.transform = CATransform3DMakeScale(-1, 1, 1)                          // the whole party is turned round below
            l.add(rise, forKey: "rise")
            l.add(fade, forKey: "fade")
            content.addSublayer(l)
        }
        return send(scene, content, width: 82, at: t, pace: 12, leftward: true)
    }
}
