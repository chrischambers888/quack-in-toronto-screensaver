import AppKit
import QuartzCore
import CoreText

/// What goes over the city at Easter, and who goes along the sidewalk.
enum EasterSky {

    private static func part(_ key: String, _ box: CGRect, scale: CGFloat, _ draw: @escaping (CGContext) -> Void) -> QuackArt.Part { EasterFolk.part(key, box, scale: scale, draw) }

    private static func run(_ l: CALayer, _ keyPath: String, _ values: [Any], _ times: [CGFloat]? = nil, at t: CFTimeInterval, for dur: CFTimeInterval) {
        let a = CAKeyframeAnimation(keyPath: keyPath)
        a.values = values
        if let times { a.keyTimes = times.map { NSNumber(value: Double($0)) } }
        a.duration = dur
        a.beginTime = t
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.add(a, forKey: keyPath)
    }

    // MARK: - The balloon

    /// The Easter Rabbit does the far suburbs by air: a balloon like a painted egg, with eggs going over the side on parachutes.
    static func balloon(_ sc: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = sc.pixelScale, W: CGFloat = 134, leftward = sc.rng.chance(0.6)
        let all = plainLayer()
        let bmp = ArtCache.bitmap("easter-balloon-\(Int(s * 100))") {
            makeBitmap(W, 218, scale: s, tone: Light.figure) { ctx in
                let c = P(W / 2, 136), h: CGFloat = 156
                let rope = RGBA(0x6A5040)
                for x: CGFloat in [-15, -5, 5, 15] { strokeLine(ctx, [P(c.x + x * 1.9, 72), P(c.x + x, 34)], rope, 0.9) }
                let skirt = QuackArt.smooth([P(c.x - 25, 74), P(c.x + 25, 74), P(c.x + 15, 56), P(c.x - 15, 56)])
                QuackArt.outline(ctx, [EasterArt.eggPath(c, h)], width: 0.9)
                QuackArt.outline(ctx, [skirt], width: 0.9)
                EasterArt.fill(ctx, skirt, EasterArt.butter)
                ctx.saveGState()
                ctx.addPath(EasterArt.eggPath(c, h))
                ctx.clip()
                ctx.translateBy(x: c.x, y: c.y)
                fillRect(ctx, R(-h, -h, h * 2, h * 2), EasterArt.pink)
                func belt(_ y: CGFloat, _ th: CGFloat, _ col: RGBA) { EasterArt.band(ctx, h, y, y + th, col) }
                belt(0.30, 0.3, EasterArt.butter); belt(0.28, 0.024, EasterArt.cream)
                belt(-0.17, 0.34, EasterArt.cream); belt(-0.19, 0.03, EasterArt.lilac); belt(0.155, 0.03, EasterArt.lilac)
                belt(-0.5, 0.17, EasterArt.sky); belt(-0.34, 0.024, EasterArt.cream)
                for i in -3...3 {
                    let u = CGFloat(i) / 3.2, x = sin(u * .pi / 2) * h * 0.39, dip = (1 - u * u) * h * 0.05
                    EasterArt.daisy(ctx, P(x, h * 0.235 - dip), 5.2, i % 2 == 0 ? EasterArt.cream : EasterArt.lilac, tint: EasterArt.asIs)
                    fillCircle(ctx, P(x, -h * 0.24 - dip), 3.4, i % 2 == 0 ? EasterArt.butter : EasterArt.mint)
                }
                for (x, k) in [(CGFloat(0), CGFloat(1)), (-36, 0.76), (36, 0.76)] { EasterArt.rabbitFace(ctx, P(x, -h * 0.052 + abs(x) * 0.07), 14 * k, EasterArt.pastels[x == 0 ? 0 : (x < 0 ? 3 : 2)].scaled(0.92)) }
                for x: CGFloat in [-0.72, -0.36, 0.36, 0.72] { QuackArt.crease(ctx, [P(0, h * 0.5), P(x * h * 0.37, 0), P(x * h * 0.16, -h * 0.5)], RGBA(0x5A2A5A, 0.16), 0.9) }
                EasterArt.shade(ctx, h)
                ctx.restoreGState()
            }
        }
        all.addSublayer(imageLayer(bmp, origin: .zero))
        let rider = EasterFolk.rabbitFront(.white, coat: EasterArt.lilac, wave: true, feet: false, scale: s)
        rider.position = P(W / 2 - 1, 21)
        rider.transform = CATransform3DMakeScale(0.78, 0.78, 1)
        all.addSublayer(rider)
        let car = ArtCache.bitmap("easter-balloonbasket-\(Int(s * 100))") {
            makeBitmap(56, 40, scale: s, tone: Light.figure) { ctx in
                EasterArt.basket(ctx, P(28, 2), width: 46, eggs: (0..<3).map { EasterArt.coat($0 + 4, 3) }, handle: false, ribbon: EasterArt.pink, tint: EasterArt.asIs, edge: 0.8)
            }
        }
        // the rabbit stands behind the rim, and the eggs are in front of it
        all.addSublayer(imageLayer(car, origin: P(W / 2 - 28, 0)))
        let burn = ArtCache.bitmap("easter-burner") {
            makeBitmap(60, 60, scale: 2) { ctx in
                drawGlow(ctx, at: P(30, 26), radius: 28, color: RGBA(0xFFB04A), alpha: 0.75)
                fillPoly(ctx, [P(26.6, 20), P(33.4, 20), P(30, 40)], RGBA(0xFFF0B0, 0.95))
            }
        }
        let flame = centeredImageLayer(burn, center: P(W / 2, 68))
        QuackPose.loop(flame, "opacity", [0, 0, 1, 0.8, 1, 0, 0, 0], period: 4.4)
        all.addSublayer(flame)
        QuackPose.loop(all, "transform.rotation.z", [-0.025, 0.025, -0.025], period: 6.5)

        let low: CGFloat = 690, high: CGFloat = 760, speed: CGFloat = 58
        let rising = sc.rng.chance(0.5), from = rising ? low : high, to = rising ? high : low
        let dur = sc.fly(all, width: W, at: t, from: from, to: to, speed: speed, leftward: leftward, bob: 7, bobPeriod: 5.5)
        // over they go, one at a time
        let n = 6
        for i in 0..<n {
            let f = (CGFloat(i) + 0.7) / CGFloat(n + 1), when = dur * CFTimeInterval(f), coat = EasterArt.coat(&sc.rng), drift = sc.rng.range(-30, 30)
            let x = leftward ? lerp(sc.wu + 20, -W - 20, f) + W / 2 : lerp(-W - 20, sc.wu + 20, f) + W / 2, y = lerp(from, to, f)
            sc.after(when) { [unowned sc] in
                let chute = parachute(coat, scale: s), fall: CFTimeInterval = 15, now = sc.now
                chute.position = P(x + drift, 330)
                run(chute, "position", [P(x, y), P(x + drift * 0.1, y - 34), P(x + drift, 330)].map { NSValue(point: $0) }, [0, 0.06, 1], at: now, for: fall)
                sc.show(chute, in: .sky, for: fall)
            }
        }
        return dur
    }

    /// An egg under a canopy of its own. The origin is the top of the egg.
    private static func parachute(_ coat: EasterArt.Coat, scale: CGFloat) -> CALayer {
        let root = plainLayer(), sway = plainLayer()
        root.addSublayer(sway)
        sway.addSublayer(part("chute-\(coat.look)-\(coat.base.key)-\(coat.a.key)", R(-18, -17, 36, 52), scale: scale) { ctx in
            for x: CGFloat in [-14.5, -5, 5, 14.5] { strokeLine(ctx, [P(x, 18), P(0, 0)], RGBA(0x5A4A5A), 0.6) }
            let dome = CGMutablePath()
            dome.move(to: P(-16, 18))
            dome.addCurve(to: P(16, 18), control1: P(-14, 38), control2: P(14, 38))
            for x: CGFloat in [16, 5.33, -5.33] { dome.addQuadCurve(to: P(x - 10.66, 18), control: P(x - 5.33, 21.6)) }
            dome.closeSubpath()
            QuackArt.outline(ctx, [dome], width: 0.7)
            ctx.saveGState()
            ctx.addPath(dome)
            ctx.clip()
            fillRect(ctx, R(-18, 16, 36, 20), coat.look == .gold ? EasterArt.butter : coat.base.mix(.white, 0.25))
            fillPoly(ctx, [P(-5.4, 16), P(5.4, 16), P(2, 36), P(-2, 36)], coat.look == .gold ? EasterArt.cream : coat.b)
            drawGlow(ctx, at: P(12, 18), radius: 18, color: RGBA(0x3A2A5A), alpha: 0.3, additive: false)
            ctx.restoreGState()
            EasterArt.egg(ctx, P(0, -7), 15, coat, tint: EasterArt.asIs, edge: 0.6)
        }.layer(at: .zero))
        QuackPose.loop(sway, "transform.rotation.z", [-0.2, 0.2, -0.2], period: 2.8)
        return root
    }

    // MARK: - The squadron

    /// Five rabbits who have found out what their ears are for. The last one tows a banner.
    static func squadron(_ sc: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = sc.pixelScale, leftward = sc.rng.chance(0.5), d: CGFloat = leftward ? -1 : 1
        let words = ["HAPPY EASTER, TORONTO!", "BEWARE OF LOW FLYING EGGS", "WHO NEEDS A PLANE?"][sc.rng.int(0, 2)]
        let all = plainLayer()
        let bannerW: CGFloat = 268, W: CGFloat = bannerW + 330
        func px(_ x: CGFloat) -> CGFloat { leftward ? W - x : x }       // laid out as if flying to the right
        // the banner: strips of one picture, each a beat behind the last. The words are never turned round
        let cloth = ArtCache.bitmap("easter-banner-\(words.count)-\(Int(s * 100))") {
            makeBitmap(bannerW, 40, scale: s, tone: Light.figure) { ctx in
                let box = CGPath(roundedRect: R(1.5, 3, bannerW - 3, 34), cornerWidth: 3, cornerHeight: 3, transform: nil)
                QuackArt.outline(ctx, [box], width: 0.9)
                EasterArt.fill(ctx, box, RGBA(0xFFF9EC))
                fillRect(ctx, R(3, 4.6, bannerW - 6, 2.4), EasterArt.pink)
                fillRect(ctx, R(3, 33, bannerW - 6, 2.4), EasterArt.pink)
                let font = fittedFont("AmericanTypewriter-Bold", words, maxWidth: bannerW - 56, maxSize: 21)
                drawLabel(ctx, words, font: font, center: P(bannerW / 2, 20), color: RGBA(0x8A3AA0))
                for x: CGFloat in [14, bannerW - 14] { EasterArt.egg(ctx, P(x, 20), 17, EasterArt.coat(Int(x), 9), rot: 0.1, tint: EasterArt.asIs) }
            }
        }
        let strips = 28, sw = bannerW / CGFloat(strips)
        for i in 0..<strips {
            let l = plainLayer()
            l.contents = cloth.image
            l.contentsRect = CGRect(x: CGFloat(i) / CGFloat(strips), y: 0, width: 1 / CGFloat(strips), height: 1)
            l.bounds = CGRect(x: 0, y: 0, width: sw + 0.4, height: 40)
            l.anchorPoint = .zero
            l.position = P((leftward ? W - bannerW : 0) + CGFloat(i) * sw, 42)
            let fromTow = leftward ? CGFloat(i) : CGFloat(strips - 1 - i)
            let sweep = 0.9 + fromTow * 0.13
            QuackPose.loop(l, "transform.translation.y", [-sweep, sweep, -sweep], period: 1.5, phase: -fromTow * 0.04)
            all.addSublayer(l)
        }
        let rope = makeBitmap(40, 20, scale: 2, tone: Light.figure) { ctx in strokeLine(ctx, [P(0, 3), P(0, 17), P(36, 10), P(0, 3)], RGBA(0xE8D8B8), 0.9) }
        let tow = imageLayer(rope, origin: .zero)
        tow.anchorPoint = P(0, 0.5)
        tow.position = P(px(bannerW), 62)
        tow.transform = CATransform3DMakeScale(d, 1, 1)
        all.addSublayer(tow)
        for (i, p) in [P(bannerW + 62, 50), P(bannerW + 134, 92), P(bannerW + 142, 16), P(bannerW + 212, 70), P(bannerW + 284, 44)].enumerated() {
            let f = flier(EasterFolk.Fur.all[i % 3], scarf: EasterArt.pastels[i % 5], scale: s)
            f.position = P(px(p.x), p.y)
            let face = plainLayer()
            face.transform = CATransform3DMakeScale(d * 1.05, 1.05, 1)
            for l in f.sublayers ?? [] { face.addSublayer(l) }
            f.addSublayer(face)
            QuackPose.loop(f, "transform.translation.y", [-5, 5, -5], period: 2.3 + CFTimeInterval(i) * 0.27, phase: CGFloat(i) * 0.31)
            all.addSublayer(f)
        }
        return sc.fly(all, width: W, at: t, from: sc.rng.range(700, 760), to: sc.rng.range(740, 820), speed: 82, leftward: leftward, bob: 5, bobPeriod: 4)
    }

    /// A rabbit flying to the right on its stomach, ears going round. The origin is its middle; about 50 long.
    private static func flier(_ f: EasterFolk.Fur, scarf: RGBA, scale: CGFloat) -> CALayer {
        let root = plainLayer()
        let tail = part("flyscarf-\(scarf.key)", R(-22, -5, 24, 10), scale: scale) { ctx in
            let p = QuackArt.smooth([P(0, 1.8), P(-8, 2.6), P(-14, 0.8), P(-20, 2.4), P(-19.4, -2), P(-13, -2.8), P(-7, -1.2), P(0, -1.8)])
            QuackArt.outline(ctx, [p], width: 0.5)
            EasterArt.fill(ctx, p, scarf)
        }.layer(at: P(8, 4.6))
        root.addSublayer(tail)
        QuackPose.loop(tail, "transform.rotation.z", [-0.16, 0.2, -0.16], period: 0.5)
        root.addSublayer(part("flier-\(f.name)-\(scarf.key)", R(-27, -14, 54, 30), scale: scale) { ctx in
            let foot = QuackArt.smooth([P(-14, -1), P(-22, 0.6), P(-25.4, -0.8), P(-25, -3.4), P(-18, -4.4), P(-12, -4)])
            let arm = QuackArt.smooth([P(9, -3.4), P(17, -6.4), P(23, -6.2), P(23.4, -8.8), P(16, -10), P(8, -6.6)])
            let puff = QuackArt.ellipse(P(-15.4, 3.2), 3.4, 3.2), body = QuackArt.ellipse(P(-3, -0.8), 14, 7.2, rot: 0.1)
            let skull = QuackArt.ellipse(P(14.4, 5.4), 7.4, 6.4), muzzle = QuackArt.ellipse(P(20.2, 3.6), 3.9, 3.2)
            QuackArt.outline(ctx, [foot, arm, puff, body, skull, muzzle])
            for p in [foot, arm, body] { QuackArt.cloth(ctx, [p], box: R(-25, -10, 48, 17), top: f.top, bottom: f.bottom, seed: 351) }
            QuackArt.cloth(ctx, [puff], box: R(-19, 0, 7, 7), top: .white, bottom: RGBA(0xD8D0DC), seed: 352)
            EasterArt.fill(ctx, QuackArt.ellipse(P(0, -4), 9, 2.6, rot: 0.1), RGBA(0xFFFDF8, 0.6))
            let wrap = QuackArt.smooth([P(6.4, 5.6), P(9.4, 7), P(12, 0.4), P(9, -1.8)])
            QuackArt.outline(ctx, [wrap], width: 0.4)
            EasterArt.fill(ctx, wrap, scarf)
            fillRect(ctx, R(20.4, -1.2, 1.9, 2.2), QuackArt.ink)
            fillRect(ctx, R(20.7, -0.9, 1.3, 2.0), .white)
            QuackArt.cloth(ctx, [skull, muzzle], box: R(7, -1, 17, 13), top: f.top, bottom: f.bottom, seed: 353) { EasterArt.fill(ctx, QuackArt.ellipse(P(20.6, 3), 4, 3), RGBA(0xFFFDF8, 0.72)) }
            EasterArt.fill(ctx, QuackArt.ellipse(P(23.4, 5.2), 1.3, 1.0), RGBA(0xE8708E))
            strokeLine(ctx, [P(7.4, 7.8), P(15, 7.4)], RGBA(0x5A3420), 1.6)                                        // goggles
            let lens = QuackArt.ellipse(P(17, 7.2), 2.9, 2.7)
            QuackArt.outline(ctx, [lens], width: 0.5)
            EasterArt.fill(ctx, lens, EasterArt.gold)
            EasterArt.fill(ctx, QuackArt.ellipse(P(17, 7.2), 2.1, 1.9), RGBA(0xBEE6FA))
            fillCircle(ctx, P(17.5, 6.9), 0.95, RGBA(0x14101E))
            strokeLine(ctx, [P(13.6, 11), P(13.6, 14)], QuackArt.ink, 1.8)
        }.layer(at: .zero))
        let hub = P(13.6, 14.6)
        let blur = part("earblur", R(-22, -4, 44, 8), scale: scale) { ctx in EasterArt.fill(ctx, QuackArt.ellipse(.zero, 20, 2.8), RGBA(0xFFFFFF, 0.26)) }.layer(at: hub)
        root.addSublayer(blur)
        let ears = part("earprop-\(f.name)", R(-22, -4, 44, 9), scale: scale) { ctx in
            let pair = [CGFloat(-1), 1].map { k in QuackArt.smooth([P(0, -1), P(k * 8, -2.2), P(k * 17, -1.6), P(k * 20.4, 0.4), P(k * 16, 2.4), P(k * 8, 2.6), P(0, 1.2)]) }
            QuackArt.outline(ctx, pair, width: 0.55)
            EasterArt.soft(ctx, pair, f.top, f.bottom)
            for k: CGFloat in [-1, 1] { EasterArt.fill(ctx, QuackArt.ellipse(P(k * 11.4, 0.2), 5.6, 1.1), EasterFolk.blush) }
            fillCircle(ctx, .zero, 1.7, QuackArt.ink)
            fillCircle(ctx, .zero, 1.1, EasterArt.gold)
        }.layer(at: hub)
        root.addSublayer(ears)
        QuackPose.loop(ears, "transform.scale.x", [1, 0, -1, 0, 1], period: 0.36, phase: CGFloat(scarf.key % 7) / 7, ease: false)
        return root
    }

    // MARK: - Along the sidewalk

    /// Turns something drawn facing right the way it is going. Everything in it stands on the line y = 0, and it is `width` wide.
    private static func facing(_ leftward: Bool, _ content: CALayer, width: CGFloat) -> CALayer {
        guard leftward else { return content }
        let box = plainLayer()
        content.position = P(width, 0)
        content.transform = CATransform3DMakeScale(-1, 1, 1)
        box.addSublayer(content)
        return box
    }

    static func stroll(_ sc: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        switch Env.foul || Env.isNight ? [0, 1, 3][sc.rng.int(0, 2)] : sc.rng.int(0, 3) {      // best bonnets need a fine day
        case 0: return rounds(sc, at: t)
        case 1: return family(sc, at: t)
        case 2: return bonnets(sc, at: t)
        default: return band(sc, at: t)
        }
    }

    /// The Easter Rabbit, on foot, letting one fall every few yards.
    static func rounds(_ sc: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = sc.pixelScale * Layout.nearZoom, k: CGFloat = 0.68, W: CGFloat = 34, leftward = sc.rng.chance(0.5), pace: CGFloat = leftward ? 30 : 52
        let load = EasterFolk.part("roundbasket", R(-11, -20, 22, 24), scale: s) { ctx in
            EasterArt.basket(ctx, P(0, -18), width: 17, eggs: (0..<7).map { EasterArt.coat($0, 31) }, ribbon: EasterArt.butter, tint: EasterArt.asIs, edge: 0.5)
        }
        let bunny = EasterFolk.rabbit(.white, coat: EasterArt.sky, holding: load, gait: .hop(0.72), high: 8, scale: s * k)
        bunny.transform = CATransform3DMakeScale(k, k, 1)
        bunny.position = P(W / 2, 0)
        let box = plainLayer()
        box.addSublayer(bunny)
        let dur = sc.cross(facing(leftward, box, width: W), width: W, at: t, pace: pace, leftward: leftward)
        let v0 = 20 / Layout.nearZoom, across = sc.wu / Layout.nearZoom, v = leftward ? -(pace + v0) : pace - v0, x0 = leftward ? across + 10 : -W - 10
        var i = 0, when: CFTimeInterval = 1.6
        while when < dur - 1 {
            let x = x0 + v * CGFloat(when) + W / 2 + (leftward ? 9 : -9), coat = EasterArt.coat(&sc.rng, golden: 0.1)
            if x > 10 && x < across - 10 {
                sc.after(when) { [unowned sc] in
                    let stay = CFTimeInterval((x + 30) / v0), now = sc.now
                    let egg = EasterFolk.part("dropped-\(coat.look)-\(coat.base.key)-\(coat.a.key)", R(-5, -1, 10, 12), scale: s) { EasterArt.egg($0, P(0, 4.2), 8.4, coat, tint: EasterArt.asIs, edge: 0.35) }.layer(at: P(-30, -5))
                    run(egg, "position.x", [x, -30], at: now, for: stay)
                    run(egg, "transform.translation.y", [14, 0, 4, 0, 1, 0], [0, 0.3, 0.5, 0.7, 0.85, 1], at: now, for: 0.8)
                    run(egg, "transform.rotation.z", [0, 0.9, -0.3, 0.2, 0], at: now, for: 1.2)
                    sc.show(egg, in: .life, for: stay)
                }
            }
            when += CFTimeInterval(sc.rng.range(2.1, 3.4))
            i += 1
        }
        return dur
    }

    /// A hen and five chicks, the last of them with its mind on other things.
    static func family(_ sc: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = sc.pixelScale * Layout.nearZoom, W: CGFloat = 112, leftward = sc.rng.chance(0.6), box = plainLayer()
        let hen = EasterFolk.hen(scale: s * 0.72)
        hen.transform = CATransform3DMakeScale(0.72, 0.72, 1)
        hen.position = P(W - 15, 0)
        box.addSublayer(hen)
        for i in 0..<5 {
            let c = EasterFolk.chick(walking: true, hat: i == 1 || i == 4 ? EasterArt.coat(i * 3, 7) : nil, period: 0.26 + 0.02 * CFTimeInterval(i), scale: s * 0.8)
            c.transform = CATransform3DMakeScale(0.76, 0.76, 1)
            c.position = P(i == 4 ? 8 : W - 36 - CGFloat(i) * 11.5, CGFloat(i % 2) * -1.4)
            if i == 4 { QuackPose.loop(c, "position.x", [8, 8, 20, 22, 16, 8], period: 4.6) }
            box.addSublayer(c)
        }
        return sc.cross(facing(leftward, box, width: W), width: W, at: t, pace: leftward ? 15 : 36, leftward: leftward)
    }

    /// The Easter parade: everybody's best hat, out for a walk.
    static func bonnets(_ sc: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = sc.pixelScale * Layout.nearZoom, n = 7, W: CGFloat = 196, leftward = sc.rng.chance(0.6), box = plainLayer()
        var x: CGFloat = 16
        for i in 0..<n {
            let child = i % 3 == 2
            let p = EasterFolk.stroller(i, tall: child ? 21 : sc.rng.range(31.5, 35), child: child, scale: s, rng: &sc.rng)
            p.position = P(x, CGFloat(i % 2) * -1.6)
            box.addSublayer(p)
            x += child ? 24 : 27.5
        }
        return sc.cross(facing(leftward, box, width: W), width: W, at: t, pace: leftward ? 17 : 38, leftward: leftward)
    }

    /// The Scrambled Guards. One of them has been dropped.
    static func band(_ sc: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = sc.pixelScale * Layout.nearZoom, k: CGFloat = 0.72, W: CGFloat = 176, leftward = sc.rng.chance(0.5), box = plainLayer()
        let jobs: [(EasterFolk.Job, CGFloat)] = [(.late, 14), (.drum, 52), (.trumpet, 78), (.drum, 104), (.trumpet, 130), (.flag, 155)]
        for (i, (job, x)) in jobs.enumerated() {
            let b = EasterFolk.bandsman(EasterArt.coat(i * 2 + 1, 13), job, scale: s * k)
            b.transform = CATransform3DMakeScale(k, k, 1)
            b.position = P(x, 0)
            if job == .late { QuackPose.loop(b, "position.x", [x, x - 5, x + 9, x], period: 5) }
            box.addSublayer(b)
        }
        return sc.cross(facing(leftward, box, width: W), width: W, at: t, pace: leftward ? 16 : 38, leftward: leftward)
    }
}
