import AppKit
import QuartzCore
import CoreText

/// What is in the air in summer: fireflies, dandelion fluff and butterflies, and things crossing the sky.
enum SummerSky {

    private static func c(_ hex: UInt32, _ a: CGFloat = 1) -> RGBA { SummerArt.c(hex, a) }

    /// Dry enough, and clear enough to see, for anything of ours to be in the air.
    static var fair: Bool { Env.weather.precip == .none && !Env.weather.fog && !Env.weather.thunder }
    private static var windy: Bool { Env.weather.wind > 0.55 }
    /// Nobody lights fireworks into low cloud or a gale.
    static var fireworkNight: Bool { Env.isNight && fair && !windy && Env.weather.cloud < 0.6 }

    // MARK: - Adrift

    static func ambience(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        guard fair else { return nil }
        switch depth {
        case .far: return nil
        case .mid: return Env.isDay ? fluff(18, wu: wu, size: 12, scale: scale, rng: &r) : fireflies(40, wu: wu, size: 15, scale: scale, rng: &r)
        case .near:
            guard Env.isDay else { return Env.isNight ? fireflies(9, wu: wu, size: 27, scale: scale, rng: &r) : nil }
            let l = fluff(5, wu: wu, size: 21, scale: scale, rng: &r)
            for _ in 0..<2 { l.addSublayer(butterfly(wu: wu, scale: scale, rng: &r)) }
            return l
        }
    }

    /// Each one glows two or three times, drifting along with the street, and then goes dark until it starts again.
    private static func fireflies(_ n: Int, wu: CGFloat, size: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let bmp = ArtCache.bitmap("summer-firefly-\(Int(size))-\(Int(scale * 100))") {
            makeBitmap(size, size, scale: scale) { ctx in
                drawGlow(ctx, at: P(size / 2, size / 2), radius: size / 2, color: RGBA(0xC8F04A), alpha: 0.75, lamp: false)
                fillCircle(ctx, P(size / 2, size / 2), size * 0.085, RGBA(0xFBFFC8))
            }
        }
        let out = plainLayer()
        for _ in 0..<n {
            let high = pow(r.unit(), 1.7)
            let l = centeredImageLayer(bmp, center: P(r.range(0, wu + 200), lerp(34, 250, high)))
            let period = CFTimeInterval(r.range(6.5, 11)), phase = r.unit()
            l.opacity = 0
            QuackPose.loop(l, "transform.translation.x", [0, -36 * CGFloat(period) + r.range(-30, 30)], period: period, phase: phase, ease: false)
            QuackPose.loop(l, "transform.translation.y", [0, r.range(6, 22), r.range(-8, 8), r.range(8, 26), 0], period: period, phase: phase)
            let a = r.range(0.1, 0.18), b = r.range(0.42, 0.5), e = r.range(0.72, 0.8), last = r.chance(0.6) ? CGFloat(0.8) : 0
            Anim.keyframes(l, values: [0, 0, 1, 0.1, 0.1, 1, 0, 0, last, 0, 0], keyTimes: [0, a - 0.06, a, a + 0.13, b - 0.07, b, b + 0.12, e - 0.05, e, e + 0.11, 1], duration: period, phase: phase)
            out.addSublayer(l)
        }
        return out
    }

    private static func fluff(_ n: Int, wu: CGFloat, size s: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let bmp = ArtCache.bitmap("summer-fluff-\(Int(s))-\(Int(scale * 100))") {
            makeBitmap(s, s, scale: scale, tone: Light.near) { ctx in
                let top = P(s * 0.5, s * 0.56)
                strokeLine(ctx, [P(s * 0.47, s * 0.1), top], c(0xFFFFFF, 0.7), s * 0.03)
                fillEllipse(ctx, R(s * 0.44, s * 0.02, s * 0.07, s * 0.15), c(0x8A6A40, 0.9))
                for i in 0..<15 {
                    let a = CGFloat(i) / 14 * 2.9 + 0.12, len = s * (i % 2 == 0 ? 0.4 : 0.33)
                    let q = P(top.x + cos(a) * len, top.y + sin(a) * len)
                    strokeLine(ctx, [top, q], c(0xFFFFFF, 0.75), s * 0.022)
                    fillCircle(ctx, q, s * 0.032, c(0xFFFFFF, 0.95))
                }
            }
        }
        let out = plainLayer(), left = Env.weather.leftward
        for _ in 0..<n {
            let l = centeredImageLayer(bmp, center: P(left ? wu + 20 : -20, r.range(90, 600)))
            // the street slides away to the left, which helps it along one way and holds it back the other
            let speed = r.range(0.75, 1.3) * (left ? 38 + 150 * Env.weather.wind : 22 + 130 * Env.weather.wind)
            let period = CFTimeInterval((wu + 60) / speed), phase = r.unit()
            QuackPose.loop(l, "transform.translation.x", [0, (left ? -1 : 1) * (wu + 60)], period: period, phase: phase, ease: false)
            QuackPose.loop(l, "transform.translation.y", [0, r.range(20, 70), r.range(-30, 20), r.range(30, 80), 0], period: period / 2, phase: r.unit())
            QuackPose.loop(l, "transform.rotation.z", [-0.35, 0.3, -0.35], period: CFTimeInterval(r.range(3, 5)), phase: r.unit())
            out.addSublayer(l)
        }
        return out
    }

    /// A monarch, on its way along the verge.
    private static func butterfly(wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let wing = ArtCache.bitmap("summer-monarch-\(Int(scale * 100))") {
            makeBitmap(13, 20, scale: scale, tone: Light.near) { ctx in
                let fore = QuackArt.smooth([P(0.4, 9.4), P(4, 16), P(10, 19.2), P(12.4, 17), P(9.6, 11), P(4, 9)]), hind = QuackArt.smooth([P(0.4, 9), P(6, 9.6), P(9.4, 6.4), P(7, 1.6), P(2.6, 2.6)])
                for p in [hind, fore] {
                    ctx.addPath(p)
                    ctx.setFillColor(c(0x1E1410).cg)
                    ctx.fillPath()
                }
                for q in [[P(1.6, 9.8), P(5, 15), P(8, 16.6), P(8, 13), P(5, 10.4)], [P(8.6, 13.4), P(9, 16.6), P(10.8, 16.8), P(10, 14)], [P(1.4, 8.4), P(4, 8.8), P(4, 4), P(2.8, 4)], [P(4.8, 8.6), P(7.8, 6.6), P(6, 3.4), P(4.8, 3.8)]] {
                    fillPoly(ctx, q, c(0xFF8A1E))
                }
                for q in [P(10.6, 18.2), P(11.8, 16.2), P(8.6, 5), P(7.4, 2.4), P(4, 2.2)] { fillCircle(ctx, q, 0.4, c(0xFFFFFF)) }
            }
        }
        let body = plainLayer()
        for s: CGFloat in [-1, 1] {
            let hinge = plainLayer()
            hinge.transform = CATransform3DMakeScale(s, 1, 1)
            let l = imageLayer(wing, origin: P(0, -9))
            l.anchorPoint = CGPoint(x: 0, y: 0)
            QuackPose.loop(l, "transform.scale.x", [1, 0.2, 1, 0.3, 1, 1, 0.9, 1], period: 1.15)
            hinge.addSublayer(l)
            body.addSublayer(hinge)
        }
        body.transform = CATransform3DScale(CATransform3DMakeRotation(0.5, 0, 0, 1), 0.72, 0.72, 1)
        let mover = plainLayer().placed(at: P(wu + 30, r.range(100, 170)))
        mover.addSublayer(body)
        var xs: [CGFloat] = [], ys: [CGFloat] = []
        for i in 0...24 {
            let t = CGFloat(i) / 24
            xs.append(-t * (wu + 80) + 46 * sin(t * 31))
            ys.append(34 * sin(t * 23 + 1) + 18 * sin(t * 57))
        }
        let period = CFTimeInterval(r.range(44, 58)), phase = r.unit()
        QuackPose.loop(mover, "transform.translation.x", xs, period: period, phase: phase)
        QuackPose.loop(mover, "transform.translation.y", ys, period: period, phase: phase)
        QuackPose.loop(body, "transform.translation.y", [-3, 4, -3], period: 0.9)
        return mover
    }

    // MARK: - Across the sky

    static func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        guard fair else { return 0 }
        let pick = scene.rng.unit()
        if Env.isNight { return fireworkNight ? fireworks(scene, at: t) : 0 }
        if !Env.isDay { return pick < 0.7 && !windy ? balloons(scene, at: t) : gulls(scene, at: t) }
        // the air show is part of the Ex, so it is likeliest in the last days of August
        let parts = Almanack.calendar.dateComponents([.month, .day], from: Env.now.date), late = parts.month == 9 || (parts.month == 8 && (parts.day ?? 1) >= 20)
        if pick < (late ? 0.3 : 0.1) { return jets(scene, at: t) }
        if pick < 0.58 { return banner(scene, at: t) }
        if pick < 0.8 && !windy { return balloons(scene, at: t) }
        return gulls(scene, at: t)
    }

    /// A little yellow aeroplane, towing the word of the day.
    private static func banner(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, leftward = scene.rng.chance(0.5)
        let text = scene.rng.chance(0.68) ? WordOfTheDay.today.word.uppercased() : scene.rng.pick(["SEE YOU AT THE EX", "QUACK FOR MAYOR", "HAVE A SWIM", "PLEASE FEED QUACK"])
        let font = makeFont("AvenirNextCondensed-Heavy", 37)
        let size = (text as NSString).size(withAttributes: [.font: font as NSFont, .kern: 2.5])
        let w = ceil(size.width) + 44, h: CGFloat = 46
        let cloth = makeBitmap(w, h, scale: s, tone: Light.near) { ctx in
            let edge: CGFloat = 2, tail: CGFloat = 15
            // the far end is cut to a swallowtail
            let shape = leftward ? [P(1, edge), P(1, h - edge), P(w - 1, h - edge), P(w - tail, h / 2), P(w - 1, edge)] : [P(w - 1, edge), P(w - 1, h - edge), P(1, h - edge), P(tail, h / 2), P(1, edge)]
            fillPoly(ctx, shape, c(0xFFFDF4))
            clipped(ctx, to: shape) {
                fillRect(ctx, R(0, 0, w, 4.6), c(0xE8303E))
                fillRect(ctx, R(0, h - 4.6, w, 4.6), c(0xE8303E))
            }
            drawLabel(ctx, text, font: font, center: P(w / 2 + (leftward ? -4 : 4), h / 2), color: c(0x1E3A7A), kern: 2.5)
        }
        let rope: CGFloat = 62, craft: CGFloat = 92, total = w + rope + craft
        let content = plainLayer()
        // the cloth is cut into strips, each a moment behind the one in front of it, so that it ripples
        let n = max(8, Int(w / 7)), cut = w / CGFloat(n)
        for i in 0..<n {
            let l = plainLayer()
            l.contents = cloth.image
            l.contentsRect = CGRect(x: CGFloat(i) / CGFloat(n), y: 0, width: 1 / CGFloat(n), height: 1)
            l.bounds = CGRect(x: 0, y: 0, width: cut + 0.35, height: h)
            let from = leftward ? craft + rope : 0
            l.position = P(from + CGFloat(i) * cut, 8)
            let along = leftward ? CGFloat(i) * cut : w - CGFloat(i) * cut, sway = 1.2 + 3.6 * min(1, along / 160)
            QuackPose.loop(l, "transform.translation.y", [-sway, sway, -sway], period: 2.1, phase: 1 - along / 150)
            content.addSublayer(l)
        }
        let plane = ArtCache.bitmap("summer-plane-\(Int(s * 100))") { makeBitmap(craft, 46, scale: s, tone: Light.near) { ctx in aeroplane(ctx) } }
        let holder = plainLayer()
        holder.addSublayer(imageLayer(plane, origin: .zero))
        let prop = ArtCache.bitmap("summer-prop-\(Int(s * 100))") {
            makeBitmap(5, 34, scale: s, tone: Light.near) { ctx in
                fillEllipse(ctx, R(0.5, 0, 4, 34), c(0xFFFFFF, 0.35))
                fillEllipse(ctx, R(1.6, 2, 1.6, 30), c(0x3A3A44, 0.4))
            }
        }
        let disc = centeredImageLayer(prop, center: P(87.4, 22))
        QuackPose.loop(disc, "transform.scale.y", [1, 0.5, 1], period: 0.13)
        holder.addSublayer(disc)
        let line = makeBitmap(rope + 12, 20, scale: s, tone: Light.near) { ctx in
            let a = P(rope + 12, 11)
            strokeLine(ctx, [a, P(14, 10)], c(0x3A4458, 0.85), 0.8)
            strokeLine(ctx, [P(14, 10), P(1, 18)], c(0x3A4458, 0.85), 0.7)
            strokeLine(ctx, [P(14, 10), P(1, 2)], c(0x3A4458, 0.85), 0.7)
        }
        let tow = imageLayer(line, origin: P(-rope, 11))
        holder.addSublayer(tow)
        holder.position = P(leftward ? craft : total - craft, 9)
        if leftward { holder.transform = CATransform3DMakeScale(-1, 1, 1) }
        content.addSublayer(holder)
        let y = scene.rng.range(770, 850)
        return scene.fly(content, width: total, at: t, from: y, to: y + scene.rng.range(-26, 26), speed: 66, leftward: leftward, bob: 5, bobPeriod: 5.2)
    }

    /// Facing right, 92 long.
    private static func aeroplane(_ ctx: CGContext) {
        let hull = c(0xFFC92E), dark = c(0xD8961A), red = c(0xE03A36)
        strokeLine(ctx, [P(66, 15), P(70, 5)], c(0x5A6070), 1.2)
        strokeLine(ctx, [P(60, 15), P(69, 5)], c(0x5A6070), 1)
        fillCircle(ctx, P(70, 4.4), 4, c(0x22262E))
        fillCircle(ctx, P(70, 4.4), 1.6, c(0xC8D0D8))
        fillCircle(ctx, P(9, 11), 1.8, c(0x22262E))
        fillPoly(ctx, [P(3, 18), P(14, 17), P(13, 38), P(6, 37)], red)                          // the fin
        ctx.addPath(QuackArt.smooth([P(3, 18), P(22, 13), P(56, 11), P(80, 13), P(86, 19), P(85, 27), P(74, 30), P(50, 29), P(24, 24), P(4, 22)]))
        ctx.setFillColor(hull.cg)
        ctx.fillPath()
        ctx.saveGState()
        ctx.clip(to: R(0, 10, 92, 8))
        ctx.addPath(QuackArt.smooth([P(3, 18), P(22, 13), P(56, 11), P(80, 13), P(86, 19), P(85, 27), P(74, 30), P(50, 29), P(24, 24), P(4, 22)]))
        ctx.setFillColor(dark.cg)
        ctx.fillPath()
        ctx.restoreGState()
        strokeLine(ctx, [P(6, 20.4), P(40, 20.6), P(76, 21)], red, 1.8)
        fillPoly(ctx, [P(50, 27), P(67, 27), P(63, 36), P(51, 36)], c(0x9ADCF4))                 // the cabin
        fillRect(ctx, R(56.4, 26, 1.2, 10), hull)
        fillCircle(ctx, P(60.4, 30), 2.6, c(0xC98E62))
        fillRound(ctx, R(57.8, 30.6, 5.4, 2.8), 1.2, c(0x6A4426))
        strokeLine(ctx, [P(60, 16), P(54, 36)], c(0x5A6070), 1)
        fillRound(ctx, R(42, 35.4, 30, 4.4), 2.2, red)                                            // the wing, end on
        fillRect(ctx, R(43, 37.6, 28, 1.4), c(0xFF7A6A))
        fillRound(ctx, R(0, 21, 16, 2.6), 1.3, red)
        fillRound(ctx, R(82, 17, 6.4, 10), 2.4, c(0x4A5262))
    }

    /// One balloon, or two in the cool of the evening, when there is no wind and they light up like lanterns.
    private static func balloons(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, leftward = scene.rng.chance(0.35)
        var last: CFTimeInterval = 0, look = scene.rng.int(0, 2)
        for i in 0..<(Env.isDay ? 1 : 2) {
            let k: CGFloat = i == 0 ? 1 : 0.68, now = look
            look = (look + 1) % 3
            let bmp = ArtCache.bitmap("summer-balloon\(now)-\(Int(s * 100))") { makeBitmap(132, 184, scale: s, tone: Light.near) { ctx in envelope(ctx, look: now) } }
            let content = plainLayer(), body = imageLayer(bmp, origin: .zero)
            content.addSublayer(body)
            if !Env.isDay {
                let lit = ArtCache.bitmap("summer-burner") { makeBitmap(132, 184, scale: 1) { ctx in
                    drawGlow(ctx, at: P(66, 92), radius: 66, color: RGBA(0xFFB050), alpha: 0.75, lamp: false)
                    drawGlow(ctx, at: P(66, 37), radius: 17, color: RGBA(0xFFF0B0), alpha: 1, lamp: false)
                } }
                let g = imageLayer(lit, origin: .zero)
                Anim.keyframes(g, values: [0.15, 0.15, 1, 0.85, 1, 0.15, 0.15], keyTimes: [0, 0.3, 0.33, 0.4, 0.5, 0.58, 1], duration: 6.5, phase: CGFloat(i) * 0.4)
                content.addSublayer(g)
            }
            content.transform = CATransform3DMakeScale(k, k, 1)
            let y = scene.rng.range(650, 720) + CGFloat(i) * 60
            let dur = scene.fly(content, width: 132 * k, at: t + CFTimeInterval(i) * 9, from: y, to: y + scene.rng.range(20, 90), speed: 30 - 4 * CGFloat(i), leftward: leftward, bob: 9, bobPeriod: 11)
            last = max(last, dur + CFTimeInterval(i) * 9)
        }
        return last
    }

    private static func envelope(_ ctx: CGContext, look: Int) {
        let cx: CGFloat = 66
        let skin = QuackArt.smooth([P(cx - 11, 46), P(cx - 34, 74), P(cx - 58, 110), P(cx - 56, 146), P(cx - 32, 174), P(cx, 181), P(cx + 32, 174), P(cx + 56, 146), P(cx + 58, 110), P(cx + 34, 74), P(cx + 11, 46)])
        for dx: CGFloat in [-9, -3, 3, 9] { strokeLine(ctx, [P(cx + dx * 0.9, 20), P(cx + dx * 1.15, 48)], c(0x4A3A2E), 0.7) }
        for (i, hex) in [UInt32(0xC98E62), 0xF2CDAE].enumerated() {
            let px = cx - 4 + CGFloat(i) * 8
            fillRound(ctx, R(px - 2.6, 16, 5.2, 9), 2, c([0x2A7AC8, 0xE0404A][i]))
            fillCircle(ctx, P(px, 27), 2.5, c(hex))
            fillEllipse(ctx, R(px - 2.7, 27.6, 5.4, 2.8), c([0x2A1A12, 0xC8843A][i]))
        }
        strokeLine(ctx, [P(cx + 6, 22), P(cx + 12, 31)], c(0xF2CDAE), 1.3)                        // waving
        fillRound(ctx, R(cx - 10, 4, 20, 16), 3, c(0x9A6430))
        for k in 0..<3 { fillRect(ctx, R(cx - 10, 7 + CGFloat(k) * 4, 20, 1.3), c(0xC08A4C)) }
        fillRect(ctx, R(cx - 11, 18, 22, 2.6), c(0x6A4020))
        ctx.saveGState()
        ctx.addPath(skin)
        ctx.clip()
        let bands: [[UInt32]] = [[0xE8404E, 0xFF9A3C, 0xFFD23C, 0x4AB868, 0x2A9AD8, 0x7A5AC8], [0xFFD02E], [0xFFFFFF, 0xE0303A]]
        let hues = bands[look]
        fillRect(ctx, R(0, 40, 132, 144), c(hues[0]))
        if look != 1 {
            let n = 9
            for i in 0..<n {                                                 // gores, which bunch up at the sides because it is round
                func x(_ k: CGFloat) -> CGFloat { -cos(k / CGFloat(n) * .pi) }
                let a = x(CGFloat(i)), b = x(CGFloat(i + 1))
                ctx.beginPath()
                ctx.move(to: P(cx + a * 10, 44))
                ctx.addCurve(to: P(cx + a * 3, 182), control1: P(cx + a * 76, 96), control2: P(cx + a * 74, 166))
                ctx.addLine(to: P(cx + b * 3, 182))
                ctx.addCurve(to: P(cx + b * 10, 44), control1: P(cx + b * 74, 166), control2: P(cx + b * 76, 96))
                ctx.closePath()
                ctx.setFillColor(c(look == 0 ? hues[min(i, n - 1 - i) % hues.count] : hues[i % 2]).cg)
                ctx.fillPath()
            }
            if look == 2 {
                fillCircle(ctx, P(cx, 122), 27, c(0xFFFFFF))
                fillPoly(ctx, mapleLeaf(P(cx, 100), 42), c(0xE0303A))
            }
        } else {                                                             // a duck's face
            for s: CGFloat in [-1, 1] {
                fillEllipse(ctx, R(cx + s * 20 - 9, 126, 18, 24), c(0xFFFFFF))
                fillEllipse(ctx, R(cx + s * 18 - 5, 129, 10, 15), c(0x16161E))
                fillCircle(ctx, P(cx + s * 18 - 1.6, 140), 2.2, c(0xFFFFFF))
            }
            ctx.addPath(QuackArt.smooth([P(cx - 30, 112), P(cx - 10, 124), P(cx + 10, 124), P(cx + 30, 112), P(cx + 16, 102), P(cx, 99), P(cx - 16, 102)]))
            ctx.setFillColor(c(0xFF8A2A).cg)
            ctx.fillPath()
            strokeLine(ctx, [P(cx - 28, 111.6), P(cx - 10, 109), P(cx + 10, 109), P(cx + 28, 111.6)], c(0xB85412), 1.3)
        }
        hGradient(ctx, R(0, 40, 132, 144), [(0, RGBA(0xFFFFFF, 0.1)), (0.3, RGBA(0xFFFFFF, 0.2)), (0.55, RGBA(0xFFFFFF, 0)), (1, RGBA(0x0A1040, 0.34))])
        ctx.restoreGState()
        fillPoly(ctx, [P(cx - 11, 47), P(cx + 11, 47), P(cx + 8, 41), P(cx - 8, 41)], c(0x8A2030))
    }

    private static func gulls(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, leftward = scene.rng.chance(0.5)
        let wing = ArtCache.bitmap("summer-gullwing-\(Int(s * 100))") {
            makeBitmap(12, 30, scale: s, tone: Light.near) { ctx in
                ctx.addPath(QuackArt.smooth([P(2, 0), P(9.4, 0), P(8.4, 11), P(4.6, 22), P(0.8, 29), P(1, 20), P(2.6, 10)]))
                ctx.setFillColor(c(0xC4CCD8).cg)
                ctx.fillPath()
                fillPoly(ctx, [P(0.8, 29.4), P(4.6, 22), P(1.4, 21)], c(0x22262E))
            }
        }
        let body = ArtCache.bitmap("summer-gullbody-\(Int(s * 100))") {
            makeBitmap(34, 12, scale: s, tone: Light.near) { ctx in
                fillPoly(ctx, [P(30, 6.6), P(33.6, 5.4), P(30, 4.6)], c(0xF8B42E))
                ctx.addPath(QuackArt.smooth([P(1, 6), P(8, 7.4), P(20, 9), P(27, 9.4), P(31, 6.6), P(28, 4), P(18, 2.4), P(8, 4.4)]))
                ctx.setFillColor(c(0xFBFBFA).cg)
                ctx.fillPath()
                fillEllipse(ctx, R(8, 2.6, 16, 2.4), c(0xB8C4D4, 0.7))
                fillCircle(ctx, P(28.4, 7.2), 0.6, c(0x16161E))
            }
        }
        var last: CFTimeInterval = 0
        let base = scene.rng.range(690, 800), n = scene.rng.int(4, 6)
        for i in 0..<n {
            let bird = plainLayer(), beat = CFTimeInterval(scene.rng.range(0.85, 1.1)), ph = scene.rng.unit(), k = scene.rng.range(0.62, 1)
            for far in [true, false] {
                let w = imageLayer(wing, origin: .zero)
                w.anchorPoint = CGPoint(x: 0.5, y: 0)
                w.position = P(far ? 18 : 16, 7)
                if far { w.opacity = 0.75 }
                // a few beats, then a glide
                QuackPose.loop(w, "transform.scale.y", [0.9, -0.55, 0.9, -0.55, 0.9, -0.5, 0.75, 0.6, 0.7, 0.9], period: beat * 5, phase: ph)
                if far { bird.addSublayer(w); bird.addSublayer(imageLayer(body, origin: .zero)) } else { bird.addSublayer(w) }
            }
            bird.transform = CATransform3DMakeScale(leftward ? -k : k, k, 1)
            bird.position = P(leftward ? 34 * k : 0, 0)
            let holder = plainLayer()
            holder.addSublayer(bird)
            let wait = CFTimeInterval(CGFloat(i) * 0.9 + scene.rng.range(0, 0.8)), y = base + scene.rng.range(-46, 46)
            last = max(last, wait + scene.fly(holder, width: 34, at: t + wait, from: y, to: y + scene.rng.range(-40, 50), speed: 76, leftward: leftward, bob: 9, bobPeriod: 4.5))
        }
        return last
    }

    /// Red and white jets in a V, with smoke on.
    private static func jets(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale, leftward = scene.rng.chance(0.5)
        let jet = ArtCache.bitmap("summer-jet-\(Int(s * 100))") {
            makeBitmap(58, 24, scale: s, tone: Light.near) { ctx in
                fillPoly(ctx, [P(4, 9), P(14, 9), P(10, 22), P(4.6, 22)], c(0xE0303A))
                ctx.addPath(QuackArt.smooth([P(3, 9), P(16, 12), P(34, 13), P(48, 11), P(57, 8), P(46, 5.4), P(20, 4.4), P(4, 6)]))
                ctx.setFillColor(c(0xFAFAFA).cg)
                ctx.fillPath()
                fillPoly(ctx, [P(4, 7), P(30, 7), P(44, 5.4), P(20, 4.4), P(4, 6)], c(0xE0303A))
                ctx.addPath(QuackArt.smooth([P(33, 11.6), P(38, 15), P(44, 14.6), P(48, 11)]))
                ctx.setFillColor(c(0x2A4A6A).cg)
                ctx.fillPath()
                fillPoly(ctx, [P(18, 8), P(34, 8.4), P(20, 3), P(13, 2.6)], c(0xE0303A))
                fillPoly(ctx, [P(18, 8), P(34, 8.4), P(31, 7.2), P(18, 6.8)], c(0xFF7A78))
                fillRect(ctx, R(1, 6.4, 3, 2.6), c(0x3A3A44))
            }
        }
        let length: CGFloat = 620
        let smoke = ArtCache.bitmap("summer-smoke") {
            makeBitmap(length, 22, scale: 1, tone: Light.near) { ctx in
                var r = RNG(99)
                for i in 0..<520 {
                    let u = CGFloat(i) / 520, x = length - 6 - u * (length - 20), spread = 1 + 7 * u
                    fillCircle(ctx, P(x, 11 + r.range(-1, 1) * spread * 0.7), spread * r.range(0.5, 1), c(0xFFFFFF, 0.16 * (1 - u) + 0.01))
                }
            }
        }
        var last: CFTimeInterval = 0
        let y = scene.rng.range(770, 850)
        for (dx, dy) in [(CGFloat(0), CGFloat(0)), (-62, 26), (-62, -26), (-124, 52), (-124, -52)] {
            let craft = plainLayer()
            craft.addSublayer(imageLayer(smoke, origin: P(0, 0)))
            craft.addSublayer(imageLayer(jet, origin: P(length - 8, 4)))
            let w = length + 50
            if leftward { craft.transform = CATransform3DMakeScale(-1, 1, 1); craft.position = P(w, 0) }
            let holder = plainLayer()
            holder.addSublayer(craft)
            last = max(last, scene.fly(holder, width: w, at: t + CFTimeInterval(-dx / 330), from: y + dy, to: y + dy + 40, speed: 330, leftward: leftward, bob: 1.6, bobPeriod: 1.7))
        }
        return last + 1
    }

    // MARK: - Fireworks

    private static var shows: [ObjectIdentifier: CFTimeInterval] = [:]

    /// Whether there are fireworks in the sky at time `t`, or about to be.
    static func isShow(_ scene: TorontoScene, at t: CFTimeInterval) -> Bool {
        guard let end = shows[ObjectIdentifier(scene)] else { return false }
        return t < end && end - t < 60
    }

    private enum Shell: Int { case peony, ring, willow, palm, violet, leaf, duck, heart }

    /// Sixteen seconds or so: one at a time, then in twos, and then everything that is left all at once.
    static func fireworks(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        if isShow(scene, at: t) { return 0 }
        var plain: [Shell] = [.peony, .willow, .ring, .palm, .violet, .peony, .ring, .violet, .willow]
        var at: CFTimeInterval = t + 0.6
        var rng = scene.rng.fork(), side: CGFloat = rng.chance(0.5) ? 0.3 : 0.7
        func send(_ shell: Shell, x: CGFloat, y: CGFloat, size: CGFloat, _ when: CFTimeInterval) {
            let seed = rng.next(), moon = scene.moonPos
            var x = x                                                        // the moon would look like the middle of it
            if abs(x - moon.x) < 210 && abs(y - moon.y) < 210 { x = x < moon.x ? moon.x - 210 : moon.x + 210 }
            // it is drawn only when it is wanted, and the sky is cleared behind it
            scene.after(max(0, when - scene.now - 1.8)) { [weak scene] in
                guard let scene else { return }
                burst(scene, shell, at: P(x, y), size: size, when, seed: seed)
            }
        }
        for i in 0..<11 {
            let shell: Shell = i == 3 ? .leaf : (i == 7 ? rng.pick([.duck, .heart]) : plain.remove(at: rng.int(0, plain.count - 1)))
            let big = shell == .leaf || shell == .duck
            send(shell, x: scene.wu * (side + rng.range(-0.16, 0.16)), y: big ? rng.range(800, 840) : rng.range(730, 880), size: big ? 290 : rng.range(210, 320), at)
            side = 1 - side
            at += CFTimeInterval(rng.range(0.9, 1.5)) * (i % 3 == 2 ? 0.35 : 1)
        }
        at += 0.5
        for (i, shell) in [Shell.willow, .ring, .violet, .peony, .palm, .leaf].enumerated() {
            let last = i == 5
            send(shell, x: scene.wu * [0.1, 0.9, 0.28, 0.72, 0.6, 0.46][i], y: last ? 835 : rng.range(740, 870), size: last ? 350 : rng.range(250, 330), at + CFTimeInterval(i) * 0.4)      // any faster would be flashing
        }
        let end = at + 5.2
        shows[ObjectIdentifier(scene)] = end
        return end - t
    }

    private static func once(_ l: CALayer, _ keyPath: String, _ keys: [(CFTimeInterval, CGFloat)], at t: CFTimeInterval, curve: CAMediaTimingFunctionName = .linear) {
        guard let end = keys.last?.0, end > 0 else { return }
        let a = CAKeyframeAnimation(keyPath: keyPath)
        a.values = keys.map { NSNumber(value: Double($0.1)) }
        a.keyTimes = keys.map { NSNumber(value: $0.0 / end) }
        a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: curve), count: max(1, keys.count - 1))
        a.duration = end
        a.beginTime = t
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.add(a, forKey: keyPath)
    }

    /// One shell: up it goes, a flash, the sparks fly out and hang and fall, and the last of them glitter.
    private static func burst(_ scene: TorontoScene, _ shell: Shell, at p: CGPoint, size: CGFloat, _ t: CFTimeInterval, seed: UInt64) {
        var r = RNG(seed)
        let rise: CFTimeInterval = 1.25, all: CFTimeInterval = max(0.1, t - scene.now) + 5
        let figure = shell == .leaf || shell == .duck || shell == .heart
        let hue: RGBA = { switch shell {
            case .peony: return RGBA(0xFF6A5A)
            case .ring: return RGBA(0x4AE0FF)
            case .willow: return RGBA(0xFFC86A)
            case .palm: return RGBA(0x7AFF8A)
            case .violet: return RGBA(0xC88AFF)
            case .leaf: return RGBA(0xFF4A4A)
            case .duck: return RGBA(0xFFD84A)
            case .heart: return RGBA(0xFF7AB8)
        } }()

        let rocket = imageLayer(ArtCache.bitmap("summer-rocket") {
            makeBitmap(8, 70, scale: 2) { ctx in
                for i in 0..<30 {
                    let u = CGFloat(i) / 30
                    fillEllipse(ctx, R(4 - 0.5 - 1.1 * u, u * 58, 1 + 2.2 * u, 7), RGBA(0xFFC880, 0.05 + 0.4 * u * u))
                }
                drawGlow(ctx, at: P(4, 65), radius: 4, color: RGBA(0xFFF4D8), alpha: 1, lamp: false)
            }
        }, origin: P(p.x - 4, p.y - 70))
        rocket.opacity = 0
        once(rocket, "transform.translation.y", [(0, -420), (rise, 0)], at: t - rise, curve: .easeOut)
        once(rocket, "transform.translation.x", [(0, r.range(-26, 26)), (rise, 0)], at: t - rise, curve: .easeOut)
        once(rocket, "opacity", [(0, 0), (0.1, 0.9), (rise * 0.8, 0.8), (rise, 0)], at: t - rise)
        scene.show(rocket, in: .sky, for: all)

        // it lights up the sky all round
        let flash = centeredImageLayer(ArtCache.bitmap("summer-flash-\(shell)") {
            makeBitmap(160, 160, scale: 0.8) { ctx in
                drawGlow(ctx, at: P(80, 80), radius: 80, color: hue, alpha: 0.5, lamp: false)
                drawGlow(ctx, at: P(80, 80), radius: 20, color: RGBA(0xFFFFFF), alpha: 1, lamp: false)
            }
        }, center: p)
        flash.opacity = 0
        once(flash, "transform.scale", [(0, 0.3), (0.16, size / 90), (2, size / 74)], at: t)
        once(flash, "opacity", [(0, 0), (0.05, 1), (0.35, 0.5), (1.9, 0)], at: t)
        scene.show(flash, in: .sky, for: all)

        let sparks = ArtCache.bitmap("summer-shell-\(shell)") { makeBitmap(300, 300, scale: 1.7) { ctx in ctx.translateBy(x: 150, y: 150); draw(ctx, shell) } }
        let full = size / 300, hang: CFTimeInterval = shell == .willow ? 3.7 : (figure ? 3.2 : 2.5)
        for i in 0..<(figure || shell == .willow || shell == .palm ? 1 : 2) {
            let l = centeredImageLayer(sparks, center: p), k = i == 0 ? full : full * 0.56
            l.opacity = 0
            if !figure && shell != .willow && shell != .palm { l.transform = CATransform3DMakeRotation(r.range(0, 6.28) + CGFloat(i), 0, 0, 1) }
            once(l, "transform.scale", [(0, 0.06 * k), (0.16, 0.52 * k), (0.45, 0.82 * k), (1, 0.97 * k), (hang, 1.06 * k)], at: t)
            once(l, "transform.translation.y", [(0, 0), (0.6, 0), (1.4, -size * 0.05), (hang, -size * (shell == .willow ? 0.26 : 0.17))], at: t)
            once(l, "opacity", [(0, 0), (0.04, 1), (hang * 0.46, 1), (hang * 0.72, 0.5), (hang, 0)], at: t)
            scene.show(l, in: .sky, for: all)
        }

        let glitter = centeredImageLayer(ArtCache.bitmap("summer-glitter") {
            makeBitmap(300, 300, scale: 1.5) { ctx in
                var g = RNG(5)
                for _ in 0..<130 {
                    let a = g.unit() * 2 * .pi, d = 146 * sqrt(g.unit()), q = P(150 + cos(a) * d, 150 + sin(a) * d)
                    fillCircle(ctx, q, g.range(1, 2.4), RGBA(0xFFF0C0, 0.35))
                    fillCircle(ctx, q, g.range(0.5, 1.1), RGBA(0xFFFDF0))
                }
            }
        }, center: p)
        glitter.opacity = 0
        glitter.transform = CATransform3DMakeScale(full * 0.96, full * 0.96, 1)
        var keys: [(CFTimeInterval, CGFloat)] = [(0, 0), (0.8, 0)]
        for i in 0..<9 { keys.append((1 + CFTimeInterval(i) * 0.18, (i % 2 == 0 ? 0.95 : 0.25) * (1 - CGFloat(i) / 11))) }
        keys.append((3.1, 0))
        once(glitter, "opacity", keys, at: t)
        once(glitter, "transform.translation.y", [(0, 0), (0.9, 0), (3.1, -size * 0.2)], at: t)
        scene.show(glitter, in: .sky, for: all)
    }

    private static func streak(_ ctx: CGContext, _ pts: [CGPoint], _ hue: RGBA, width: CGFloat, head: CGFloat) {
        guard pts.count > 1, let end = pts.last else { return }
        ctx.setLineCap(.round)
        for i in 1..<pts.count {
            let u = CGFloat(i) / CGFloat(pts.count - 1)
            strokeLine(ctx, [pts[i - 1], pts[i]], hue.mix(.white, 0.5 * u).with(0.06 + 0.8 * u * u), width * (0.4 + 0.6 * u))
        }
        ctx.setLineCap(.butt)
        drawGlow(ctx, at: end, radius: head * 2.8, color: hue, alpha: 0.85, lamp: false)
        fillCircle(ctx, end, head * 0.62, hue.mix(.white, 0.82))
    }

    private static func ray(_ a: CGFloat, _ from: CGFloat, _ to: CGFloat, sag: CGFloat, n: Int = 9) -> [CGPoint] {
        (0...n).map { i in let u = CGFloat(i) / CGFloat(n), d = lerp(from, to, u); return P(cos(a) * d, sin(a) * d - sag * u * u) }
    }

    private static func draw(_ ctx: CGContext, _ shell: Shell) {
        var r = RNG(UInt64(31 + shell.rawValue))
        switch shell {
        case .peony, .violet:
            let a: [UInt32] = shell == .peony ? [0xFF4A3C, 0xFFD24A] : [0xB060FF, 0x6AE8FF]
            for i in 0..<44 { streak(ctx, ray(CGFloat(i) / 44 * 2 * .pi + r.range(-0.05, 0.05), 46, r.range(116, 138), sag: 7), RGBA(a[i % 2]), width: 2, head: 2.5) }
            for i in 0..<22 { streak(ctx, ray(CGFloat(i) / 22 * 2 * .pi + r.range(-0.08, 0.08), 20, r.range(60, 88), sag: 4), RGBA(a[1]), width: 1.7, head: 2.1) }
        case .ring:
            for i in 0..<36 {
                let t = CGFloat(i) / 36 * 2 * .pi, e = P(cos(t) * 136, sin(t) * 52)
                let q = P(e.x * 0.9 - e.y * 0.42, e.x * 0.42 + e.y * 0.9)
                streak(ctx, (0...6).map { lerp(P(q.x * 0.72, q.y * 0.72), q, CGFloat($0) / 6) }, RGBA(0x3AD8FF), width: 2, head: 2.7)
            }
            for i in 0..<26 { streak(ctx, ray(CGFloat(i) / 26 * 2 * .pi, 18, r.range(50, 64), sag: 2), RGBA(0xFF7AC0), width: 1.7, head: 2.2) }
        case .willow:
            for i in 0..<48 {
                let a = CGFloat(i) / 48 * 2 * .pi + r.range(-0.06, 0.06), to = r.range(84, 122)
                streak(ctx, ray(a, 10, to, sag: 34 + 20 * abs(cos(a)), n: 14), RGBA(0xFFB84A), width: 1.5, head: 1.5)
            }
        case .palm:
            for i in 0..<11 {
                let a = CGFloat(i) / 11 * 2 * .pi + 0.16, pts = ray(a, 8, r.range(110, 132), sag: 24, n: 14)
                streak(ctx, pts, RGBA(0x5AF08A), width: 3.6, head: 2.8)
                for k in stride(from: 6, to: 14, by: 2) {
                    for s: CGFloat in [-1, 1] { strokeLine(ctx, [pts[k], P(pts[k].x + cos(a + s * 0.8) * 13, pts[k].y + sin(a + s * 0.8) * 13 - 4)], RGBA(0xB8FFB0, 0.55), 1) }
                }
            }
        case .leaf: figure(ctx, [(mapleLeaf(P(0, -118), 244), 0xFF3A3A, 74)], rng: &r)
        case .heart:
            let heart = (0..<48).map { i -> CGPoint in
                let t = CGFloat(i) / 48 * 2 * .pi
                return P(7.9 * 16 * pow(sin(t), 3), 7.9 * (13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)) + 12)
            }
            figure(ctx, [(heart, 0xFF5AA0, 54)], rng: &r)
        case .duck:                                                          // a bath duck, looking right
            let body = rounded([P(20, 34), P(-20, 18), P(-64, 26), P(-116, 58), P(-116, 6), P(-92, -50), P(-30, -76), P(40, -72), P(88, -36), P(86, 4), P(74, 26)])
            let head = (0..<22).map { i -> CGPoint in let a = 2.45 * .pi - CGFloat(i) / 21 * 1.62 * .pi; return P(44 + cos(a) * 46, 66 + sin(a) * 46) }
            figure(ctx, [(body, 0xFFD23C, 42), (head, 0xFFD23C, 24), ([P(88, 80), P(132, 64), P(90, 50)], 0xFF8A2A, 10)], rng: &r)
            drawGlow(ctx, at: P(58, 80), radius: 11, color: RGBA(0x8AE8FF), alpha: 1, lamp: false)
            fillCircle(ctx, P(58, 80), 3, .white)
        }
    }

    /// Points along a smooth closed curve through `pts`.
    private static func rounded(_ pts: [CGPoint]) -> [CGPoint] {
        let n = pts.count
        var out: [CGPoint] = []
        for i in 0..<n {
            let a = pts[(i + n - 1) % n], b = pts[i], d = pts[(i + 1) % n], e = pts[(i + 2) % n]
            for k in 0..<5 {
                let t = CGFloat(k) / 5, t2 = t * t, t3 = t2 * t
                func mix(_ p: CGFloat, _ q: CGFloat, _ u: CGFloat, _ v: CGFloat) -> CGFloat { 0.5 * (2 * q + (u - p) * t + (2 * p - 5 * q + 4 * u - v) * t2 + (3 * q - p - 3 * u + v) * t3) }
                out.append(P(mix(a.x, b.x, d.x, e.x), mix(a.y, b.y, d.y, e.y)))
            }
        }
        return out
    }

    /// A picture done in sparks: dots along each outline, each with a short tail pointing back at the middle.
    private static func figure(_ ctx: CGContext, _ parts: [(line: [CGPoint], hex: UInt32, dots: Int)], rng r: inout RNG) {
        for part in parts {
            let loop = part.line + [part.line[0]]
            var run: [CGFloat] = [0]
            for i in 1..<loop.count { run.append(run[i - 1] + hypot(loop[i].x - loop[i - 1].x, loop[i].y - loop[i - 1].y)) }
            guard let whole = run.last, whole > 0 else { continue }
            var k = 1
            for d in 0..<part.dots {
                let want = (CGFloat(d) + 0.5) / CGFloat(part.dots) * whole
                while k < run.count - 1 && run[k] < want { k += 1 }
                let q = lerp(loop[k - 1], loop[k], (want - run[k - 1]) / max(0.001, run[k] - run[k - 1]))
                streak(ctx, (0...5).map { lerp(P(q.x * 0.8, q.y * 0.8), q, CGFloat($0) / 5) }, RGBA(part.hex), width: 1.6, head: 2.5 + r.range(0, 0.5))
            }
        }
    }
}
