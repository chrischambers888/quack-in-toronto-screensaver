import AppKit
import QuartzCore
import CoreText

/// What goes over the rooftops at Halloween: a witch on her way home, a streetcar that was taken out of service
/// some time ago, ghosts and bats; and lower down a few more bats, and the mist.
enum HalloweenSky {

    typealias Art = HalloweenArt
    typealias Street = HalloweenStreet

    /// The witch is over the city until then. There is only one of her.
    private static var aloftUntil: CFTimeInterval = 0
    static func clear(at t: CFTimeInterval) -> Bool { t > aloftUntil + 4 }

    // MARK: - Across the moon

    /// From the right of the picture to the left, passing exactly in front of the moon if it is up there.
    private static func acrossTheMoon(_ scene: TorontoScene, width w: CGFloat) -> (path: CGPath, length: CGFloat, end: CGPoint) {
        let wu = scene.wu, m = scene.moonPos.y > 700 ? scene.moonPos : P(wu * 0.62, 850)
        let start = P(wu + w, m.y - scene.rng.range(70, 150)), end = P(-w * 1.5, min(940, m.y + scene.rng.range(-60, 60)))
        let t = max(0.15, min(0.85, (start.x - m.x) / (start.x - end.x))), k = 2 * (1 - t) * t
        let control = P((m.x - (1 - t) * (1 - t) * start.x - t * t * end.x) / k, (m.y - (1 - t) * (1 - t) * start.y - t * t * end.y) / k)
        let path = CGMutablePath()
        path.move(to: start)
        path.addQuadCurve(to: end, control: control)
        return (path, start.x - end.x, end)
    }

    private static func follow(_ l: CALayer, _ path: CGPath, end: CGPoint, at t: CFTimeInterval, over dur: CFTimeInterval) {
        let a = CAKeyframeAnimation(keyPath: "position")
        a.path = path
        a.calculationMode = .paced
        a.duration = dur
        a.beginTime = t
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.position = end
        l.add(a, forKey: "fly")
    }

    /// Sends the witch over, with `rider` behind her on the broom if somebody has asked for a lift. Returns how long she takes.
    static func flyWitch(_ scene: TorontoScene, at t: CFTimeInterval, rider: CALayer?) -> CFTimeInterval {
        let speed: CGFloat = 108, way = acrossTheMoon(scene, width: 170), dur = CFTimeInterval(way.length / speed)
        aloftUntil = t + dur
        let sparks = [RGBA(0xFFB23E), RGBA(0xB264FF), RGBA(0x86FF62)].enumerated().map { i, c in
            ArtCache.bitmap("halloween-spark-\(i)") {
                makeBitmap(24, 24, scale: 2) { ctx in
                    drawGlow(ctx, at: P(12, 12), radius: 12, color: c, alpha: 0.7, lamp: false)
                    fillPoly(ctx, starPoints(P(12, 12), 5, 1.7), c.mix(.white, 0.65))
                }
            }
        }
        for i in 0..<22 {                                               // what comes out of the back of a broom
            let l = centeredImageLayer(sparks[i % 3], center: way.end), s = scene.rng.range(14, 30) * (1 - CGFloat(i) / 36)
            l.bounds = CGRect(x: 0, y: 0, width: s, height: s)
            l.transform = CATransform3DMakeTranslation(0, scene.rng.range(-9, 7) - 12 - CGFloat(i) * 0.5, 0)
            follow(l, way.path, end: way.end, at: t + CFTimeInterval((76 + CGFloat(i) * scene.rng.range(9, 12)) / speed), over: dur)
            QuackPose.loop(l, "opacity", [0.15, 1 - CGFloat(i) / 30, 0.15], period: CFTimeInterval(scene.rng.range(0.5, 1.2)), phase: scene.rng.unit())
            scene.show(l, in: .sky, for: dur + 4)
        }
        let who = witch(scale: scene.pixelScale)
        if let rider {
            rider.position = P(44, -5)
            who.addSublayer(rider)
        }
        let mover = plainLayer()
        mover.addSublayer(who)
        QuackPose.loop(who, "transform.translation.y", [-6, 6, -6], period: 2.7)
        QuackPose.loop(who, "transform.rotation.z", [-0.07, 0.05, -0.07], period: 3.9)
        follow(mover, way.path, end: way.end, at: t, over: dur)
        scene.show(mover, in: .sky, for: dur + 0.5)
        return dur
    }

    /// The witch, going left, the middle of her broom at the origin. About 150 long.
    static func witch(scale: CGFloat) -> CALayer {
        let all = plainLayer()
        let robe = RGBA(0x5E3E96), dark = RGBA(0x2E1E50), skin = RGBA(0x9ED068), straw = RGBA(0xE8BC58)
        func part(_ n: String, _ b: CGRect, _ d: @escaping (CGContext) -> Void) -> QuackArt.Part { Street.kept("witch-\(n)", b, scale: scale, tone: Light.figure, d) }

        let cape = part("cape", R(-6, -40, 66, 50)) { ctx in            // streaming out behind from her shoulders
            let c = Art.curve([P(0, 2), P(14, 4), P(30, -3), P(44, 1), P(56, -6), P(50, -13), P(54, -21), P(42, -20), P(36, -30), P(22, -24), P(6, -26), P(-2, -12)])
            QuackArt.outline(ctx, [c], width: 0.9)
            Art.shade(ctx, c, dark.scaled(0.8), robe)
            for (a, b, e) in [(P(4, -2), P(24, -6), P(46, -7)), (P(3, -10), P(20, -14), P(42, -15)), (P(2, -17), P(14, -20), P(30, -24))] { QuackArt.crease(ctx, [a, b, e], RGBA(0x160E28, 0.6), 0.8) }
        }.layer(at: P(-6, 42))
        QuackPose.loop(cape, "transform.rotation.z", [-0.08, 0.1, -0.04, 0.07, -0.08], period: 1.1)
        QuackPose.loop(cape, "transform.scale.y", [1, 0.86, 1.06, 0.92, 1], period: 0.8)
        all.addSublayer(cape)

        all.addSublayer(part("body", R(-84, -40, 170, 134)) { ctx in
            // the far leg, the broom, and then the rest of her
            func leg(_ hip: CGPoint, _ knee: CGPoint, _ foot: CGPoint, _ k: CGFloat) {
                let p = [hip, knee, foot]
                ctx.setLineCap(.round)
                ctx.setLineJoin(.round)
                strokeLine(ctx, p, QuackArt.ink, 7)
                strokeLine(ctx, p, RGBA(0xF4EEDC).scaled(k), 5.2)
                let d = hypot(foot.x - knee.x, foot.y - knee.y)
                for i in stride(from: CGFloat(2), to: d, by: 4.4) { let a = lerp(knee, foot, i / d), n = P(-(foot.y - knee.y) / d * 2.5, (foot.x - knee.x) / d * 2.5); ctx.setLineCap(.butt); strokeLine(ctx, [P(a.x - n.x, a.y - n.y), P(a.x + n.x, a.y + n.y)], RGBA(0xF08A2A).scaled(k), 2.2) }
                let boot = Art.curve([P(foot.x + 3.4, foot.y + 3), P(foot.x + 4, foot.y - 4), P(foot.x - 3, foot.y - 5.4), P(foot.x - 13, foot.y - 1.6), P(foot.x - 10, foot.y - 0.4), P(foot.x - 3, foot.y + 1), P(foot.x - 2.6, foot.y + 4)])
                QuackArt.outline(ctx, [boot], width: 0.9)
                Art.shade(ctx, boot, RGBA(0x1E1630), RGBA(0x4A3A6A).scaled(k))
            }
            leg(P(2, 4), P(-16, -2), P(-10, -20), 0.75)
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(-76, -6), P(44, 1)], QuackArt.ink, 5.4)
            strokeLine(ctx, [P(-76, -6), P(44, 1)], RGBA(0xB07A44), 3.6)
            strokeLine(ctx, [P(-75, -5.2), P(40, 1.6)], RGBA(0xD8A468), 1)
            ctx.setLineCap(.butt)
            let brush = Art.curve([P(40, 4.6), P(50, 8), P(64, 11), P(82, 13), P(76, 5), P(83, 2), P(75, -2), P(80, -8), P(64, -7), P(50, -4.6), P(40, -2.6)])
            QuackArt.outline(ctx, [brush], width: 0.9)
            Art.shade(ctx, brush, straw.scaled(0.66), straw)
            for (a, b) in [(P(44, 3.4), P(76, 10)), (P(44, 2), P(80, 2.4)), (P(44, 0.4), P(74, -5)), (P(46, 2.8), P(66, 6))] { strokeLine(ctx, [a, b], RGBA(0x8A5E22, 0.8), 0.7) }
            for x: CGFloat in [44, 49] { strokeLine(ctx, [P(x, -4.4), P(x - 0.8, 7)], RGBA(0xA23AD8), 1.7) }

            let skirt = Art.curve([P(-10, 36), P(4, 34), P(14, 20), P(20, 5), P(12, -3), P(-2, -4), P(-18, 0), P(-22, 7), P(-12, 14), P(-14, 26)])
            QuackArt.outline(ctx, [skirt], width: 0.9)
            Art.shade(ctx, skirt, dark, robe)
            QuackArt.crease(ctx, [P(0, 30), P(6, 16), P(4, 2)], RGBA(0x160E28, 0.6), 0.8)
            strokeLine(ctx, [P(-13.6, 17), P(13.6, 21)], RGBA(0x62C23A), 2.6)
            leg(P(-2, 3), P(-21, 2), P(-24, -18), 1)
            let hem = Art.curve([P(8, 8), P(4, -3), P(-8, -5), P(-22, -3), P(-23, 6), P(-10, 9)])
            Art.shade(ctx, hem, dark, robe.scaled(0.9))
            // her arm, and a hand on the broom
            for (w, c) in [(CGFloat(9), QuackArt.ink), (7.2, robe.scaled(1.12))] { ctx.setLineCap(.round); ctx.setLineJoin(.round); strokeLine(ctx, [P(-6, 33), P(-20, 18), P(-35, 3)], c, w) }
            ctx.setLineCap(.butt)
            for (r, c) in [(CGFloat(4), QuackArt.ink), (3.1, skin)] { fillCircle(ctx, P(-38, -1), r, c) }

            // hair, head, hat
            let hair = Art.curve([P(-10, 52), P(2, 54), P(16, 49), P(30, 50), P(22, 45), P(32, 41), P(18, 40), P(22, 34), P(6, 36), P(-6, 38)])
            QuackArt.outline(ctx, [hair], width: 0.9)
            Art.shade(ctx, hair, RGBA(0xC85A1E), RGBA(0xFF9A40))
            let face = Art.curve([P(-2, 54), P(-14, 55), P(-20, 51), P(-28, 45), P(-32, 41), P(-25, 42.6), P(-20, 41), P(-23, 36), P(-20, 33.4), P(-13, 34), P(-5, 38)])
            QuackArt.outline(ctx, [face], width: 0.9)
            Art.shade(ctx, face, skin.scaled(0.72), skin)
            fillEllipse(ctx, R(-17.6, 45.4, 4.2, 5), .white)
            fillCircle(ctx, P(-16.2, 47.4), 1.4, QuackArt.ink)
            strokeLine(ctx, [P(-19.6, 51.4), P(-12.6, 52.2)], RGBA(0xB04A14), 1.5)
            fillCircle(ctx, P(-27, 46.4), 1.1, RGBA(0x5E8A34))
            QuackArt.crease(ctx, [P(-20.6, 38.4), P(-15.6, 37), P(-11, 40.4)], QuackArt.ink, 1)        // smiling: it is a fine night
            drawGlow(ctx, at: P(-12, 42), radius: 4, color: RGBA(0xFF8A6A), alpha: 0.6, additive: false)
            ctx.saveGState()
            ctx.translateBy(x: -9, y: 54)
            ctx.rotate(by: -0.24)
            Art.hat(ctx, .zero, w: 42, RGBA(0x3E2A68), band: RGBA(0x62C23A), outline: 0.95)
            ctx.restoreGState()
            let scarf = Art.curve([P(-14, 35), P(-4, 38), P(4, 34), P(18, 33), P(14, 28), P(20, 25), P(6, 27), P(-8, 31)])
            QuackArt.outline(ctx, [scarf], width: 0.8)
            Art.shade(ctx, scarf, RGBA(0xC85A14), RGBA(0xFFA23E))
        }.layer(at: .zero))

        // her cat, up at the front, minding the lamp
        let cat = part("cat", R(-16, -5, 36, 34)) { ctx in
            let fur = RGBA(0x332B44)
            let b = Art.curve([P(7, -3), P(9, 4), P(4, 12), P(-3, 15), P(-7, 9), P(-6, 1), P(-8, -3)]), h = QuackArt.ellipse(P(-5, 17.4), 6.2, 5.4)
            let tail = Art.curve([P(7, 0), P(13, 5), P(11, 13), P(16, 19)], closed: false)
            let ears = [(-10.4, 20.0, -10.0, 27.6, -5.4, 22.6), (-3.6, 22.6, 0.4, 26.8, 0.8, 19.0)].map { e -> CGPath in let p = CGMutablePath(); p.addLines(between: [P(e.0, e.1), P(e.2, e.3), P(e.4, e.5)]); p.closeSubpath(); return p }
            Art.stroke(ctx, tail, QuackArt.ink, 5)
            QuackArt.outline(ctx, [b, h] + ears, width: 0.9)
            Art.stroke(ctx, tail, fur, 3.4)
            for p in ears { Art.fill(ctx, p, fur) }
            Art.shade(ctx, b, fur.scaled(0.8), fur.scaled(1.2))
            Art.shade(ctx, h, fur, fur.scaled(1.35))
            for x: CGFloat in [-8.2, -3] { fillEllipse(ctx, R(x - 1.5, 16.4, 3, 3.4), RGBA(0xD8FF5A)); fillEllipse(ctx, R(x - 0.5, 16.6, 1, 3), QuackArt.ink) }
            fillRect(ctx, R(-9, 11.4, 8.4, 1.8), RGBA(0xF08A2A))
        }.layer(at: P(-56, -2))
        QuackPose.loop(cat, "transform.rotation.z", [-0.05, 0.07, -0.05], period: 1.6)
        all.addSublayer(cat)

        let lamp = plainLayer()
        lamp.position = P(-73, -7)
        if Light.lamp > 0.3 { lamp.addSublayer(Street.glow(P(0, -13), 34, Art.candle, 0.85)) }
        lamp.addSublayer(part("lamp", R(-11, -26, 22, 28)) { ctx in
            strokeLine(ctx, [P(0, 0), P(0, -8)], QuackArt.ink, 1)
            Art.pumpkin(ctx, P(0, -24), w: 18, RGBA(0xF57E1A))
            Art.carve(ctx, P(0, -24), w: 18, face: 0, lit: 1)
        }.layer(at: .zero))
        QuackPose.loop(lamp, "transform.rotation.z", [0.3, -0.06, 0.3], period: 1.9)
        all.addSublayer(lamp)
        return all
    }

    // MARK: - The night car

    /// Streetcar 13, which was taken out of service years ago and has not been told. Going left. 210 long, its bottom left corner at the origin.
    static func ghostCar(scale: CGFloat) -> CALayer {
        let all = plainLayer(), glowC = RGBA(0x9CFFD8)
        all.addSublayer(Street.glow(P(105, 30), 150, glowC, 0.3, squash: 0.5))
        let car = Street.kept("nightcar", R(-6, -14, 222, 100), scale: min(scale, 2), tone: Tone.none) { ctx in
            let body = RGBA(0xBDF5E2), deep = RGBA(0x3E8A86)
            strokeLine(ctx, [P(120, 62), P(150, 82)], body.with(0.8), 1.8)                         // the trolley pole, feeling for a wire
            strokeLine(ctx, [P(150, 82), P(156, 79)], body, 2)
            let shell = Art.curve([P(2, 8), P(-1, 24), P(5, 44), P(16, 57), P(40, 62), P(170, 62), P(196, 57), P(206, 44), P(210, 24), P(207, 8), P(160, 4), P(50, 4)])
            Art.stroke(ctx, shell, RGBA(0xE8FFF6), 2)
            Art.shade(ctx, shell, deep.with(0.6), body.with(0.84))
            ctx.saveGState()
            ctx.addPath(shell)
            ctx.clip()
            fillRect(ctx, R(-10, 0, 230, 23), RGBA(0xD83A4A, 0.52))
            fillRect(ctx, R(-10, 23, 230, 2), RGBA(0xF4FFF8, 0.8))
            ctx.restoreGState()
            let night = RGBA(0x12303A, 0.84), pale = RGBA(0xF4FFF8, 0.95)
            for i in 0..<8 {                                            // and every seat taken
                let r = R(28 + CGFloat(i) * 21, 29, 17, 20)
                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: r, cornerWidth: 3.4, cornerHeight: 3.4, transform: nil))
                ctx.clip()
                fillRect(ctx, r, night)
                switch [0, 1, 2, 0, 3, 1, 0, 2][i] {
                case 0: let t = P(r.midX, r.minY + 16); Art.fill(ctx, Art.ghost(t, w: 12, h: 18), pale); Art.ghostFace(ctx, t, w: 12, h: 18, night.with(1), happy: i == 3)
                case 1: Art.ribs(ctx, hip: P(r.midX, r.minY - 6), neck: P(r.midX, r.minY + 4), half: 5, outline: 0, pale); Art.skull(ctx, P(r.midX, r.minY + 10), 4.6, turn: -0.5, outline: 0, pale)
                case 2: fillPoly(ctx, [P(r.midX - 8, r.minY), P(r.midX, r.minY + 9), P(r.midX + 8, r.minY)], RGBA(0xB264FF)); fillCircle(ctx, P(r.midX, r.minY + 8), 3.6, RGBA(0x9ED068)); Art.hat(ctx, P(r.midX, r.minY + 11), w: 14, RGBA(0xB264FF), band: RGBA(0xF08A2A))
                default: Art.cat(ctx, P(r.midX, r.minY - 2), 17, RGBA(0x061418), eyes: RGBA(0xD8FF5A))
                }
                ctx.restoreGState()
            }
            let wind = Art.curve([P(5, 30), P(8, 43), P(16, 50), P(23, 50), P(23, 29), P(12, 28)])
            Art.fill(ctx, wind, night)
            Art.skull(ctx, P(16, 38), 4.6, turn: -0.7, outline: 0, pale)                           // the driver has the right of way
            fillRound(ctx, R(11, 43.4, 10, 2.6), 1, RGBA(0x061418))
            fillRound(ctx, R(13, 45, 7, 2.6), 1, RGBA(0x061418))
            fillRound(ctx, R(26, 51.6, 62, 8.6), 2, RGBA(0x0A1C22, 0.9))
            drawLabel(ctx, "13  NOT IN SERVICE", font: makeFont("AvenirNextCondensed-Heavy", 7.4), center: P(57, 55.8), color: RGBA(0xFFC45A))
            drawLabel(ctx, "EXACT SCARE ONLY", font: makeFont("AvenirNextCondensed-Bold", 7), center: P(140, 14), color: RGBA(0xF4FFF8, 0.9))
            for x: CGFloat in [46, 64, 146, 164] { fillCircle(ctx, P(x, 3), 6.4, RGBA(0x12303A, 0.9)); fillCircle(ctx, P(x, 3), 3, body) }
            drawGlow(ctx, at: P(3, 18), radius: 17, color: RGBA(0xFFF6C0), alpha: 0.95, lamp: false)
            fillCircle(ctx, P(3, 18), 4, RGBA(0xFFFCE8))
            for i in 0..<7 { drawPool(ctx, at: P(28 + CGFloat(i) * 26, -3), rx: 30, ry: 7 + 4 * hash01(i, 4), color: glowC.mix(.white, 0.4), alpha: 0.5) }         // it runs on mist
        }.layer(at: .zero)
        car.opacity = Env.isDay ? 0.7 : 0.86
        QuackPose.loop(car, "opacity", Env.isDay ? [0.5, 0.74, 0.5] : [0.62, 0.9, 0.62], period: 4.6)
        QuackPose.loop(all, "transform.rotation.z", [-0.025, 0.03, -0.025], period: 3.7)
        all.addSublayer(car)
        return all
    }

    /// One loose ghost, going left, about `w` wide.
    static func spook(_ w: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let happy = r.chance(0.6)
        let p = Street.kept("spook-\(happy)", R(-20, -6, 54, 46), scale: scale, tone: Light.figure) { ctx in
            let g = Art.curve([P(-13, 12), P(-12, 27), P(-1, 35), P(10, 28), P(15, 17), P(24, 11), P(32, 12), P(25, 5), P(13, 2), P(4, 6), P(-1, 1), P(-6, 5), P(-11, 2)])
            let arm = Art.curve([P(-10, 15), P(-17, 19), P(-18, 14), P(-9, 10)])
            Art.stroke(ctx, g, RGBA(0x5A5488, 0.55), 1.2)
            Art.stroke(ctx, arm, RGBA(0x5A5488, 0.55), 1.2)
            for p in [arm, g] { Art.shade(ctx, p, RGBA(0xB4BCEC, 0.72), RGBA(0xFFFFFF, 0.97)) }
            Art.ghostFace(ctx, P(-3.4, 34), w: 21, h: 25, Art.black, happy: happy)
            for x: CGFloat in [-10, 4] { drawGlow(ctx, at: P(x, 20), radius: 3, color: RGBA(0xFF9AB8), alpha: 0.6, additive: false) }
        }
        let l = p.layer(at: P(w * 0.4, 0)), box = plainLayer()
        l.transform = CATransform3DMakeScale(w / 50, w / 50, 1)
        QuackPose.loop(box, "transform.rotation.z", [-0.1, 0.1, -0.1], period: CFTimeInterval(r.range(2, 3.4)), phase: r.unit())
        box.addSublayer(l)
        return box
    }

    /// Whatever is going over next.
    static func flyover(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        guard clear(at: t) else { return max(1, aloftUntil - t) }
        var roll = scene.rng.unit()
        if let n = ProcessInfo.processInfo.environment["QUACK_FLYOVER"].flatMap({ Double($0) }) { roll = CGFloat(n) }          // testing: 0 to 1
        let s = scene.pixelScale
        if roll < 0.55 { return flyWitch(scene, at: t, rider: nil) }
        if roll < 0.75 {
            return scene.fly(ghostCar(scale: s), width: 216, at: t, from: scene.rng.range(740, 800), to: scene.rng.range(790, 850), speed: 74, leftward: true, bob: 9, bobPeriod: 4.1)
        }
        var longest: CFTimeInterval = 0
        if roll < 0.88 {                                                // the whole family
            for i in 0..<6 {
                let w = [CGFloat(64), 50, 58, 40, 46, 30][i]
                longest = max(longest, CFTimeInterval(i) * 0.9 + scene.fly(spook(w, scale: s, rng: &scene.rng), width: w, at: t + CFTimeInterval(i) * 0.9, from: scene.rng.range(740, 880), to: scene.rng.range(740, 890),
                                                                                 speed: 92, leftward: true, bob: scene.rng.range(10, 20), bobPeriod: CFTimeInterval(scene.rng.range(2.4, 3.8))))
            }
            return longest
        }
        for i in 0..<20 {                                               // bats, all leaving at once
            let b = plainLayer(), sz = scene.rng.range(11, 21), lag = CFTimeInterval(scene.rng.range(0, 4.4))
            b.addSublayer(Art.flyingBat(P(sz, sz), sz, scale: s, rng: &scene.rng))
            let y = scene.rng.range(720, 900)
            longest = max(longest, lag + scene.fly(b, width: sz * 2, at: t + lag, from: y + CGFloat(i % 3) * 10 - 60, to: y + scene.rng.range(-20, 50), speed: scene.rng.range(112, 132), leftward: true,
                                                   bob: scene.rng.range(9, 24), bobPeriod: CFTimeInterval(scene.rng.range(1.1, 2.4))))
        }
        return longest
    }

    // MARK: - Lower down

    static func air(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer? {
        let box = plainLayer()
        switch depth {
        case .far:                                                      // mist, lying along the street behind the shops
            let bmp = ArtCache.bitmap("halloween-bank-\(Env.daypart)") {
                makeBitmap(520, 110, scale: 0.5) { ctx in
                    for i in 0..<12 { drawPool(ctx, at: P(60 + CGFloat(i) * 36, 44 + 20 * hash01(i, 31)), rx: 62, ry: 26 + 14 * hash01(i, 32), color: Light.haze.mix(.white, 0.35), alpha: 0.24) }
                }
            }
            let n = Int(wu / 330) + 2
            for i in 0..<n {
                let l = imageLayer(bmp, origin: P(CGFloat(i) * 330 - 260, 150 + r.range(-14, 30)))
                l.opacity = Env.isDay ? 0.4 : 0.75
                QuackPose.loop(l, "transform.translation.x", [-60, 60, -60], period: CFTimeInterval(r.range(38, 66)), phase: r.unit())
                box.addSublayer(l)
            }
            for _ in 0..<5 { box.addSublayer(wanderer(r.range(6, 9), wu: wu, low: 430, high: 660, period: r.range(44, 70), scale: scale, rng: &r)) }
        case .mid:
            guard !Env.raining else { return nil }                      // they do not care for the rain
            for _ in 0..<4 { box.addSublayer(wanderer(r.range(10, 15), wu: wu, low: 250, high: 540, period: r.range(30, 48), scale: scale, rng: &r)) }
        case .near: return nil
        }
        return box
    }

    /// A bat with nowhere particular to be: round and about the picture by way of a dozen places, and back to the first.
    private static func wanderer(_ s: CGFloat, wu: CGFloat, low: CGFloat, high: CGFloat, period: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let l = plainLayer(), a = CAKeyframeAnimation(keyPath: "position")
        let way: CGFloat = r.chance(0.5) ? 1 : -1, n = 14, span = wu + 200, off = r.unit()
        var pts = (0..<n).map { i -> CGPoint in                         // out across the screen and back again
            let t = (CGFloat(i) / CGFloat(n) + off).truncatingRemainder(dividingBy: 1), x = t < 0.5 ? t * 2 : 2 - t * 2
            return P(way > 0 ? x * span - 100 : (1 - x) * span - 100, r.range(low, high))
        }
        pts.append(pts[0])
        a.values = pts.map { NSValue(point: $0) }
        a.calculationMode = .cubicPaced
        a.duration = CFTimeInterval(period)
        a.repeatCount = .infinity
        l.position = pts[0]
        l.add(a, forKey: "wander")
        QuackPose.loop(l, "transform.translation.y", [-8, 9, -5, 11, -8], period: CFTimeInterval(r.range(1.6, 2.6)), phase: r.unit())
        l.addSublayer(Art.flyingBat(.zero, s, scale: scale, rng: &r))
        return l
    }
}
