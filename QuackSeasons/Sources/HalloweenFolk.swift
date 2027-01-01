import AppKit
import QuartzCore

/// Who is out on the sidewalk: children with pails, and a few whose costumes are suspiciously good.
/// Everybody is drawn walking to the right, standing on y = 0, in the street's own units.
enum HalloweenFolk {

    typealias Art = HalloweenArt
    typealias Street = HalloweenStreet

    private static func part(_ n: String, _ b: CGRect, _ s: CGFloat, _ d: @escaping (CGContext) -> Void) -> QuackArt.Part { Street.kept("folk-\(n)", b, scale: s, tone: Light.figure, d) }

    private static func swing(_ l: CALayer, _ a: CGFloat, period: CFTimeInterval, phase: CGFloat) { QuackPose.loop(l, "transform.rotation.z", [-a, a, -a], period: period, phase: phase) }

    /// Two legs, `h` long, and the rest of somebody bobbing along on top of them.
    private static func walking(_ body: QuackArt.Part, leg: QuackArt.Part, hips y: CGFloat, apart: CGFloat, period: CFTimeInterval, stride: CGFloat = 0.5, phase: CGFloat) -> (all: CALayer, torso: CALayer) {
        let all = plainLayer(), torso = plainLayer()
        for (x, ph) in [(-apart, CGFloat(0.5)), (apart, 0)] {
            let l = leg.layer(at: P(x, y))
            if x < 0 { l.opacity = 0.9 }
            swing(l, stride, period: period, phase: phase + ph)
            all.addSublayer(l)
        }
        torso.addSublayer(body.layer(at: .zero))
        QuackPose.loop(torso, "transform.translation.y", [0, 0.9, 0, 0.9, 0], period: period, phase: phase)
        QuackPose.loop(torso, "transform.rotation.z", [-0.04, 0.04, -0.04], period: period, phase: phase)
        all.addSublayer(torso)
        return (all, torso)
    }

    private static func pail(_ s: CGFloat, face: Int) -> QuackArt.Part {
        part("pail-\(face)", R(-5, -10, 10, 11), s) { ctx in
            QuackArt.crease(ctx, [P(-2.8, -4), P(0, 0), P(2.8, -4)], QuackArt.ink, 0.6)
            Art.pumpkin(ctx, P(0, -9), w: 7.4, RGBA(0xF57E1A), stem: false)
            Art.carve(ctx, P(0, -9), w: 7.4, face: face, lit: 0.9)
        }
    }

    enum Kid: Int, CaseIterable { case ghost, witch, dinosaur, robot, pumpkin, bee }

    private static func leg(_ n: String, _ s: CGFloat, _ h: CGFloat, _ trouser: RGBA, _ shoe: RGBA) -> QuackArt.Part {
        part("leg-\(n)", R(-3, -h - 2, 8, h + 3), s) { ctx in
            let l = Art.curve([P(-1.5, 0.6), P(-1.3, -h + 1.4), P(1.3, -h + 1.4), P(1.5, 0.6)]), b = Art.curve([P(-1.7, -h + 2), P(-1.7, -h), P(1, -h - 0.2), P(3.6, -h), P(3.2, -h + 1.5), P(1.4, -h + 2.2)])
            QuackArt.outline(ctx, [l, b], width: 0.4)
            Art.fill(ctx, l, trouser)
            Art.fill(ctx, b, shoe)
        }
    }

    private static func face(_ ctx: CGContext, _ c: CGPoint, _ r: CGFloat, _ skin: RGBA) {
        let e = QuackArt.ellipse(c, r, r * 0.96)
        QuackArt.outline(ctx, [e], width: 0.45)
        Art.shade(ctx, e, skin.scaled(0.84), skin)
        for x: CGFloat in [0.12, 0.66] { fillEllipse(ctx, R(c.x + x * r - r * 0.1, c.y - r * 0.02, r * 0.2, r * 0.3), QuackArt.ink) }
        QuackArt.crease(ctx, [P(c.x + r * 0.08, c.y - r * 0.38), P(c.x + r * 0.4, c.y - r * 0.54), P(c.x + r * 0.7, c.y - r * 0.34)], QuackArt.ink, r * 0.11)
        fillCircle(ctx, P(c.x - r * 0.12, c.y - r * 0.28), r * 0.17, RGBA(0xFF8A7A, 0.6))
    }

    /// A child in costume, 24 to 30 units tall, with a pail.
    static func kid(_ k: Kid, skin: RGBA, scale s: CGFloat, phase: CGFloat) -> CALayer {
        let period: CFTimeInterval = 0.62, dark = RGBA(0x3A3450)
        let body: QuackArt.Part, legs: QuackArt.Part
        var hand = P(6.4, 11)
        switch k {
        case .ghost:
            legs = leg("ghost", s, 5, RGBA(0x4A6AA8), RGBA(0xD8303C))
            body = part("ghost", R(-11, 0, 22, 28), s) { ctx in
                let g = Art.curve([P(-8, 3.6), P(-7.4, 12), P(-5.4, 20), P(0.4, 25), P(5.8, 20.4), P(8, 12), P(9, 3.4), P(6, 5), P(3, 2.8), P(0, 5), P(-3, 2.8), P(-5.4, 4.8)])
                QuackArt.outline(ctx, [g], width: 0.5)
                Art.shade(ctx, g, RGBA(0xC4CCE8), .white)
                for (a, b) in [(P(-3, 17), P(-5, 5)), (P(2, 14), P(1, 5))] { QuackArt.crease(ctx, [a, P((a.x + b.x) / 2 - 0.5, (a.y + b.y) / 2), b], RGBA(0x7A86B4, 0.6), 0.45) }
                for x: CGFloat in [0, 4] { fillEllipse(ctx, R(x - 1.1, 16, 2.2, 3.2), QuackArt.ink) }
            }
        case .witch:
            legs = leg("witch", s, 6, RGBA(0xF08A2A), dark)
            body = part("witch", R(-14, 0, 28, 38), s) { ctx in
                let r = Art.curve([P(-7, 4.4), P(-4, 14), P(-2.4, 17), P(2.6, 17), P(4.4, 13), P(7, 4.4), P(4, 5.6), P(1, 4), P(-2, 5.6)])
                QuackArt.outline(ctx, [r], width: 0.5)
                Art.shade(ctx, r, RGBA(0x4A2290), RGBA(0x9A5AE0))
                fillRect(ctx, R(-4.6, 10, 9.4, 1.4), RGBA(0xF2C84A))
                let hair = Art.curve([P(-5, 22), P(-6.4, 16), P(-4, 14), P(-1.6, 17), P(2, 23)])
                QuackArt.outline(ctx, [hair], width: 0.45)
                Art.fill(ctx, hair, RGBA(0x5A3420))
                face(ctx, P(0.8, 20), 4.8, skin)
                Art.hat(ctx, P(0.4, 23.6), w: 17, RGBA(0x4A2E7A), band: RGBA(0xF57E1A), outline: 0.5, bend: -1)
            }
        case .dinosaur:
            legs = leg("dino", s, 5.4, RGBA(0x4EAA42), RGBA(0x4EAA42))
            body = part("dino", R(-20, 0, 32, 32), s) { ctx in
                let g = RGBA(0x6ACB52), low = RGBA(0x348A3E)
                for (x, y, a) in [(CGFloat(-5.6), CGFloat(24), CGFloat(0.7)), (-7, 19, 1), (-7.4, 13.6, 1.2), (-11, 9, 0.9), (-15, 7.4, 0.7)] { ctx.saveGState(); ctx.translateBy(x: x, y: y); ctx.rotate(by: a); let t = Art.curve([P(-1.9, -1), P(0, 3), P(1.9, -1)]); QuackArt.outline(ctx, [t], width: 0.45); Art.fill(ctx, t, RGBA(0xFF9A3A)); ctx.restoreGState() }
                let tail = Art.curve([P(-3, 10), P(-9, 8), P(-18, 7.4), P(-10, 3.6), P(-2, 4)]), b = Art.curve([P(-6, 5), P(-6.4, 12), P(-3.4, 17), P(3.4, 17), P(6, 12), P(5.4, 5), P(0, 4)])
                let hood = QuackArt.ellipse(P(0, 21), 6.9, 6.6)
                QuackArt.outline(ctx, [tail, b, hood], width: 0.5)
                for p in [tail, b] { Art.shade(ctx, p, low, g) }
                fillEllipse(ctx, R(0, 5.4, 5.6, 10), RGBA(0xFFEE9A))
                Art.shade(ctx, hood, g.scaled(0.85), g)
                face(ctx, P(1.6, 20), 4.7, skin)
                for x: CGFloat in [-1.4, 3.8] { let c = P(x, 27.2); QuackArt.outline(ctx, [QuackArt.ellipse(c, 1.7, 1.7)], width: 0.4); fillCircle(ctx, c, 1.7, .white); fillCircle(ctx, P(x + 0.5, 27.2), 0.8, QuackArt.ink) }
            }
        case .robot:
            legs = leg("robot", s, 6, RGBA(0x8A94A8), RGBA(0x5A6478))
            hand = P(8.4, 11)
            body = part("robot", R(-11, 0, 24, 36), s) { ctx in        // two boxes and a roll of foil
                let tin = RGBA(0xC4CEDC)
                for r in [R(-7, 4.6, 14, 12), R(-5.6, 17.4, 12, 10)] {
                    fillRect(ctx, r.insetBy(dx: -0.5, dy: -0.5), QuackArt.ink)
                    hGradient(ctx, r, [(0, tin), (1, tin.scaled(0.7))])
                }
                strokeLine(ctx, [P(0.4, 27.4), P(0.4, 31.4)], QuackArt.ink, 0.7)
                fillCircle(ctx, P(0.4, 32), 1.7, QuackArt.ink)
                fillCircle(ctx, P(0.4, 32), 1.3, RGBA(0xFF5A4A))
                fillRect(ctx, R(-3, 20, 8.8, 5.4), RGBA(0x24304A))
                for x: CGFloat in [-0.2, 3.6] { fillCircle(ctx, P(x, 22.8), 1.25, RGBA(0x8AF0FF)) }
                for (i, c) in [RGBA(0xFF8A1E), RGBA(0x62C23A), RGBA(0xA24DFF)].enumerated() { fillCircle(ctx, P(-2.6 + CGFloat(i) * 3.4, 13.4), 1.1, c) }
                fillRect(ctx, R(-3.6, 7, 8, 3), RGBA(0x24304A))
                strokeLine(ctx, [P(-3, 8), P(-1, 8.6), P(0.4, 7.6), P(2, 9.4), P(4, 8)], RGBA(0x86FF62), 0.5)
                strokeLine(ctx, [P(5, 14), P(8.6, 11)], QuackArt.ink, 3)
                strokeLine(ctx, [P(5, 14), P(8.6, 11)], tin.scaled(0.9), 2.1)
            }
        case .pumpkin:
            legs = leg("pumpkin", s, 5, RGBA(0x3E7A34), dark)
            hand = P(9.6, 9)
            body = part("pumpkin", R(-13, 0, 26, 34), s) { ctx in
                Art.pumpkin(ctx, P(0, 3.4), w: 19, RGBA(0xF57E1A), stem: false)
                Art.carve(ctx, P(1.6, 3.4), w: 17, face: 0, lit: 0)
                face(ctx, P(0.8, 21.6), 4.8, skin)
                let cap = Art.curve([P(-4.6, 22.6), P(-3.6, 26), P(0.6, 27.4), P(5, 25.8), P(6, 22.8), P(3.6, 24.4), P(1, 23.4), P(-1.6, 24.4)])
                strokeLine(ctx, [P(0.6, 27), P(1.8, 31)], QuackArt.ink, 2.4)
                strokeLine(ctx, [P(0.6, 27), P(1.8, 30.8)], RGBA(0x5E8A34), 1.5)
                QuackArt.outline(ctx, [cap], width: 0.45)
                Art.fill(ctx, cap, RGBA(0x5EA83E))
            }
        case .bee:
            legs = leg("bee", s, 5.4, dark, dark)
            body = part("bee", R(-13, 0, 26, 34), s) { ctx in
                for (c, a) in [(P(-7, 17), CGFloat(0.5)), (P(-7.6, 12), -0.1)] { let w = QuackArt.ellipse(c, 5, 2.9, rot: a); QuackArt.outline(ctx, [w], width: 0.4); Art.fill(ctx, w, RGBA(0xE4F4FF)) }
                let b = QuackArt.ellipse(P(0, 11), 6.6, 7)
                QuackArt.outline(ctx, [b], width: 0.5)
                ctx.saveGState()
                ctx.addPath(b)
                ctx.clip()
                fillRect(ctx, R(-8, 3, 16, 16), RGBA(0xFFCE3A))
                for y: CGFloat in [5.6, 9.8, 14] { fillRect(ctx, R(-8, y, 16, 2), dark) }
                ctx.restoreGState()
                for x: CGFloat in [-1.6, 3] { strokeLine(ctx, [P(x, 25), P(x + 1, 29)], QuackArt.ink, 0.6); fillCircle(ctx, P(x + 1, 29.4), 1.2, RGBA(0xFFCE3A)) }
                let hood = QuackArt.ellipse(P(0.4, 21.2), 5.7, 5.5)
                QuackArt.outline(ctx, [hood], width: 0.5)
                Art.fill(ctx, hood, dark)
                face(ctx, P(1.5, 20.8), 4.3, skin)
            }
        }
        let w = walking(body, leg: legs, hips: k == .witch || k == .robot ? 6 : 5.4, apart: 2.2, period: period, phase: phase)
        let p = pail(s, face: [0, 1, 7, 2, 4, 0][k.rawValue]).layer(at: hand)
        swing(p, 0.26, period: period, phase: phase + 0.2)
        w.torso.addSublayer(p)
        return w.all
    }

    /// Somebody's father, with a coffee and everybody's coats.
    static func grownUp(scale s: CGFloat) -> CALayer {
        let coat = RGBA(0x3E5A8A)
        let body = part("grownup", R(-12, 10, 26, 36), s) { ctx in
            let c = Art.curve([P(-5.6, 13), P(-6, 24), P(-4.4, 31), P(3.4, 31), P(5.4, 24), P(5.6, 13), P(0, 12.2)])
            QuackArt.outline(ctx, [c], width: 0.5)
            Art.shade(ctx, c, coat.scaled(0.7), coat)
            strokeLine(ctx, [P(1, 30), P(1.4, 13)], coat.scaled(0.5), 0.5)
            face(ctx, P(0.6, 35), 4.3, RGBA(0xD8A07A))
            let hat = Art.curve([P(-4.2, 35.4), P(-3.8, 39.4), P(0.6, 41.2), P(4.6, 39.2), P(5.2, 36.4), P(0.4, 37.4)])
            QuackArt.outline(ctx, [hat], width: 0.45)
            Art.fill(ctx, hat, RGBA(0xF57E1A))
            fillCircle(ctx, P(0.4, 41.6), 1.4, RGBA(0xFFE0B0))
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(-1, 28), P(3, 22), P(8, 25)], QuackArt.ink, 4)
            strokeLine(ctx, [P(-1, 28), P(3, 22), P(8, 25)], coat.scaled(0.9), 3)
            ctx.setLineCap(.butt)
            let cup = Art.curve([P(7, 23.6), P(6.6, 29), P(10.8, 29), P(10.2, 23.6)])
            QuackArt.outline(ctx, [cup], width: 0.4)
            Art.fill(ctx, cup, RGBA(0xC8283A))
            fillRect(ctx, R(6.3, 28.4, 4.8, 1.3), RGBA(0xF4EEDC))
            let coats = Art.curve([P(-10.6, 14), P(-10, 23), P(-5, 24), P(-3, 17), P(-5, 12.4)])
            QuackArt.outline(ctx, [coats], width: 0.45)
            Art.fill(ctx, coats, RGBA(0xC85A8A))
            fillRect(ctx, R(-9.6, 17, 6.4, 1.8), RGBA(0x62C2A8))
        }
        return walking(body, leg: leg("grownup", s, 13, RGBA(0x3A3A52), RGBA(0x5A3A24)), hips: 13.4, apart: 1.7, period: 0.96, stride: 0.36, phase: 0.1).all
    }

    // MARK: - Bones

    /// A skeleton, 44 units tall, its feet at the origin, put together so that it can move. `hat` for evening wear.
    static func skeleton(scale s: CGFloat, hat: Bool, turn: CGFloat = 0) -> (all: CALayer, torso: CALayer, skull: CALayer, arms: [CALayer], legs: [CALayer]) {
        let all = plainLayer(), torso = plainLayer()
        let leg = part("bone-leg", R(-5, -20, 11, 23), s) { ctx in
            Art.limb(ctx, [P(0, 0), P(0.8, -8.6), P(0, -16.6)], 1.5, outline: 0.5)
            Art.limb(ctx, [P(0, -17), P(4, -17.4)], 1.3, outline: 0.5)
        }
        let legs = [-2.6, 2.6].map { (x: CGFloat) -> CALayer in let l = leg.layer(at: P(x, 18)); all.addSublayer(l); return l }
        all.addSublayer(torso)
        let arm = part("bone-arm", R(-4, -17, 9, 20), s) { ctx in
            Art.limb(ctx, [P(0, 0), P(-0.6, -7), P(1.4, -13)], 1.3, outline: 0.5)
            for k in -1...1 { strokeLine(ctx, [P(1.5, -13), P(1.8 + CGFloat(k) * 1.3, -15.8)], QuackArt.ink, 1.5); strokeLine(ctx, [P(1.5, -13), P(1.8 + CGFloat(k) * 1.3, -15.6)], Art.bone, 0.8) }
        }
        let far = arm.layer(at: P(-5.6, 30))
        torso.addSublayer(far)
        torso.addSublayer(part("bone-chest", R(-9, 14, 18, 20), s) { ctx in Art.ribs(ctx, hip: P(0, 18), neck: P(0, 31.4), half: 5.6, outline: 0.5) }.layer(at: .zero))
        let near = arm.layer(at: P(5.6, 30))
        torso.addSublayer(near)
        let skull = plainLayer()
        skull.position = P(0, 33)
        skull.addSublayer(part("bone-skull-\(hat)-\(turn)", R(-10, -3, 20, 28), s) { ctx in
            Art.skull(ctx, P(0, 5.6), 5.8, turn: turn, outline: 0.55)
            guard hat else { return }
            for (r, c) in [(R(-7.4, 9.6, 14.8, 2.2), QuackArt.ink), (R(-4.9, 11, 9.8, 9.4), QuackArt.ink), (R(-6.9, 10.1, 13.8, 1.2), RGBA(0x3A3050)), (R(-4.4, 11, 8.8, 8.9), RGBA(0x3A3050)), (R(-4.4, 11.6, 8.8, 2), RGBA(0xB264FF))] { fillRect(ctx, r, c) }
        }.layer(at: .zero))
        torso.addSublayer(skull)
        return (all, torso, skull, [far, near], legs)
    }

    /// Out with the dog, who is all bones and very pleased about it.
    static func skeletonAndDog(scale s: CGFloat) -> CALayer {
        let all = plainLayer(), k = skeleton(scale: s, hat: true, turn: 0.6), period: CFTimeInterval = 0.9
        swing(k.legs[0], 0.38, period: period, phase: 0)
        swing(k.legs[1], 0.38, period: period, phase: 0.5)
        swing(k.arms[0], 0.3, period: period, phase: 0.5)
        k.arms[1].transform = CATransform3DMakeRotation(0.95, 0, 0, 1)
        QuackPose.loop(k.torso, "transform.translation.y", [0, 1, 0, 1, 0], period: period)
        QuackPose.loop(k.skull, "transform.rotation.z", [-0.06, 0.08, -0.06], period: period)
        k.all.position = P(18, 0)
        all.addSublayer(part("leash", R(28, 8, 42, 20), s) { ctx in QuackArt.crease(ctx, [P(33.4, 21.6), P(46, 13), P(60, 14)], RGBA(0xE0303A), 0.8) }.layer(at: .zero))
        all.addSublayer(k.all)
        // the dog
        let dog = plainLayer()
        dog.position = P(58, 0)
        let leg = part("dog-leg", R(-3, -9, 7, 11), s) { ctx in Art.limb(ctx, [P(0, 0), P(-0.6, -4), P(0.4, -7.4)], 1.1, outline: 0.45); Art.limb(ctx, [P(0.4, -7.4), P(1.8, -7.6)], 0.9, outline: 0.45) }
        for (i, x) in [CGFloat(-7), -5, 4, 6].enumerated() { let l = leg.layer(at: P(x, 9)); swing(l, 0.5, period: 0.42, phase: CGFloat(i) * 0.5 + (i > 1 ? 0.25 : 0)); dog.addSublayer(l) }
        let tail = part("dog-tail", R(-9, -2, 11, 11), s) { ctx in Art.limb(ctx, [P(0, 0), P(-3, 2.4), P(-4, 6)], 0.9, outline: 0.45) }.layer(at: P(-8, 10.4))
        swing(tail, 0.5, period: 0.3, phase: 0)
        dog.addSublayer(tail)
        dog.addSublayer(part("dog", R(-11, 3, 30, 20), s) { ctx in
            Art.limb(ctx, [P(-8, 10.4), P(5, 11), P(8, 14.4)], 1.3, outline: 0.45)
            for x in stride(from: CGFloat(-4), through: 4, by: 2.6) { let r = Art.curve([P(x, 11), P(x - 1.4, 8), P(x + 0.4, 5.8)], closed: false); Art.stroke(ctx, r, QuackArt.ink, 1.8); Art.stroke(ctx, r, Art.bone, 1) }
            let head = Art.curve([P(6, 17), P(9, 20), P(12.4, 19), P(17.6, 16.6), P(17.4, 13.8), P(12, 13), P(7.4, 13.4)]), ear = Art.curve([P(7, 18), P(4, 16), P(4.4, 11.8), P(7.4, 14)])
            QuackArt.outline(ctx, [head, ear], width: 0.5)
            Art.shade(ctx, head, Art.bone.scaled(0.85), Art.bone)
            Art.fill(ctx, ear, Art.bone.scaled(0.8))
            fillCircle(ctx, P(10.6, 17), 1.2, QuackArt.ink)
            fillCircle(ctx, P(17.2, 16), 0.9, QuackArt.ink)
            QuackArt.crease(ctx, [P(17, 14.6), P(13.6, 14.4), P(11.6, 15)], QuackArt.ink, 0.5)
            strokeLine(ctx, [P(6, 14.6), P(8.6, 12.4)], RGBA(0xE0303A), 1.7)
        }.layer(at: .zero))
        QuackPose.loop(dog, "transform.translation.y", [0, 1.2, 0], period: 0.42)
        all.addSublayer(dog)
        return all
    }

    // MARK: - Animals

    /// A black cat, tail up, on business of her own. 30 long.
    static func cat(scale s: CGFloat) -> CALayer {
        let all = plainLayer(), fur = RGBA(0x2E2740)
        let leg = part("cat-leg", R(-2.4, -9, 6, 11), s) { ctx in
            let p = Art.curve([P(-1.3, 1), P(-1, -6.4), P(-0.8, -7.6), P(1.9, -7.6), P(1.2, -5.8), P(1.3, 1)])
            QuackArt.outline(ctx, [p], width: 0.4)
            Art.fill(ctx, p, fur)
        }
        func legs(_ xs: [CGFloat], _ ph: CGFloat) { for (i, x) in xs.enumerated() { let l = leg.layer(at: P(x, 8)); swing(l, 0.44, period: 0.7, phase: ph + CGFloat(i) * 0.25); all.addSublayer(l) } }
        legs([8, 21], 0.5)
        let tail = part("cat-tail", R(-7, -2, 12, 19), s) { ctx in
            let p = Art.curve([P(0, 0), P(-3, 5), P(-1, 10), P(-4, 15)], closed: false)
            Art.stroke(ctx, p, QuackArt.ink, 2.9)
            Art.stroke(ctx, p, fur, 2)
        }.layer(at: P(6.6, 11.6))
        QuackPose.loop(tail, "transform.rotation.z", [-0.14, 0.2, -0.14], period: 1.7)
        all.addSublayer(tail)
        all.addSublayer(part("cat-body", R(2, 4, 32, 22), s) { ctx in
            let b = Art.curve([P(5, 9.4), P(6.6, 13), P(14, 12.6), P(22, 13.6), P(24.4, 10), P(22, 7), P(14, 7.6), P(7, 6.6)]), h = QuackArt.ellipse(P(26, 16), 4.7, 4.1)
            let ears = [(CGFloat(22.4), CGFloat(25.2)), (26.4, 29.6)].map { (a, b) -> CGPath in let p = CGMutablePath(); p.addLines(between: [P(a, 18), P((a + b) / 2 - (a < 24 ? 1 : -1), 23), P(b, 18.6)]); p.closeSubpath(); return p }
            QuackArt.outline(ctx, [b, h] + ears, width: 0.5)
            Art.shade(ctx, b, fur.scaled(0.8), fur.scaled(1.3))
            for e in ears { Art.fill(ctx, e, fur) }
            Art.shade(ctx, h, fur, fur.scaled(1.35))
            for x: CGFloat in [25, 28.6] { fillEllipse(ctx, R(x - 1, 15.6, 2, 2.3), RGBA(0xD8FF5A)); fillEllipse(ctx, R(x - 0.25, 15.7, 0.7, 2.1), QuackArt.ink) }
            strokeLine(ctx, [P(22.6, 12.8), P(25.6, 11.8)], RGBA(0xF57E1A), 1.2)
        }.layer(at: .zero))
        legs([9.6, 22.6], 0)
        return all
    }

    /// An ordinary tall gentleman in a trench coat.
    static func gentleman(scale s: CGFloat) -> CALayer {
        let coat = RGBA(0xCBA878)
        let body = part("gent", R(-20, 4, 42, 52), s) { ctx in
            func raccoon(_ c: CGPoint, _ k: CGFloat) { Street.raccoonHead(ctx, c, k) }
            let tail = Art.curve([P(-5, 12), P(-10, 11), P(-15, 14), P(-16, 20)], closed: false)
            Art.stroke(ctx, tail, QuackArt.ink, 6)
            Art.stroke(ctx, tail, RGBA(0x8E8E9C), 4.8)
            for p in [P(-9, 11.2), P(-13.4, 12.6), P(-15.8, 17)] { fillCircle(ctx, p, 2, RGBA(0x2C2A38)) }
            let c = Art.curve([P(-8, 7), P(-8.6, 20), P(-7, 32), P(-3.6, 38), P(5, 38), P(7.6, 32), P(8.6, 20), P(9, 7), P(0, 6)])
            QuackArt.outline(ctx, [c], width: 0.55)
            Art.shade(ctx, c, coat.scaled(0.74), coat)
            raccoon(P(1.6, 22.6), 4.5)                                  // the middle one has come up for air
            let flap = Art.curve([P(-3.6, 19.4), P(1.6, 17), P(6.8, 19.4), P(6.6, 12), P(-3.4, 12)])
            Art.fill(ctx, flap, coat.scaled(0.9))
            strokeLine(ctx, [P(1.6, 37), P(1.6, 28)], coat.scaled(0.45), 0.6)
            strokeLine(ctx, [P(1.6, 16.6), P(1.6, 7)], coat.scaled(0.45), 0.6)
            strokeLine(ctx, [P(-8.4, 15.6), P(8.8, 15.6)], coat.scaled(0.55), 1.8)
            for y: CGFloat in [33, 29.6, 11.4] { fillCircle(ctx, P(3.6, y), 0.8, RGBA(0x5A3A24)) }
            for k: CGFloat in [-1, 1] { let l = Art.curve([P(1.6, 37), P(1.6 + k * 5, 39.4), P(1.6 + k * 6.4, 35), P(1.6 + k * 2, 32)]); QuackArt.outline(ctx, [l], width: 0.4); Art.fill(ctx, l, coat.scaled(1.1)) }
            raccoon(P(1.4, 42.4), 5.6)
            let brim = Art.curve([P(-7, 46.6), P(1.4, 48), P(10, 46.4), P(1.4, 45.4)]), crown = Art.curve([P(-3.4, 47), P(-2.8, 52), P(1.4, 51), P(5.6, 52), P(6.2, 47)])
            QuackArt.outline(ctx, [brim, crown], width: 0.5)
            Art.fill(ctx, crown, RGBA(0x7A5A3A))
            fillRect(ctx, R(-3.2, 47.2, 9.2, 1.5), RGBA(0x2C2A38))
            Art.fill(ctx, brim, RGBA(0x8A6844))
        }
        let w = walking(body, leg: leg("gent", s, 7.4, RGBA(0x8E8E9C), RGBA(0x2C2A38)), hips: 7.6, apart: 2.6, period: 0.7, stride: 0.42, phase: 0)
        QuackPose.loop(w.torso, "transform.rotation.z", [-0.07, 0.08, -0.07], period: 1.4)          // it takes some balancing
        let p = pail(s, face: 1).layer(at: P(9.4, 21))
        swing(p, 0.3, period: 0.7, phase: 0)
        w.torso.addSublayer(p)
        return w.all
    }

    // MARK: - Setting out

    private static var turn = Int.random(in: 0..<5)

    static func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let s = scene.pixelScale * Layout.nearZoom
        var which = turn
        if Env.foul && [0, 3].contains(which % 5) { which += 1 }                 // no trick or treating in the rain
        if let n = ProcessInfo.processInfo.environment["QUACK_WALKER"].flatMap({ Int($0) }) { which = n }       // testing: ask for one
        turn += 1
        let content = plainLayer(), width: CGFloat
        var left = scene.rng.chance(0.65), pace: CGFloat = 13
        switch ((which % 5) + 5) % 5 {
        case 0, 3:                                                      // children, in a string, and somebody to mind them
            var kinds = Kid.allCases
            for i in stride(from: kinds.count - 1, to: 0, by: -1) { kinds.swapAt(i, scene.rng.int(0, i)) }
            let skins = [RGBA(0xF2C8A4), RGBA(0xA8704A), RGBA(0xD8A07A), RGBA(0x7A4E34), RGBA(0xE8B48A)]
            width = 136
            let dad = grownUp(scale: s)
            dad.position = P(16, 0)
            content.addSublayer(dad)
            for i in 0..<4 {
                let k = kid(kinds[i], skin: skins[(i + which + 5) % 5], scale: s, phase: scene.rng.unit())
                k.position = P(46 + CGFloat(i) * 25 + scene.rng.range(-3, 3), 0)
                content.addSublayer(k)
            }
        case 1:
            width = 28
            pace = 20
            let c = cat(scale: s)
            c.transform = CATransform3DMakeScale(0.78, 0.78, 1)
            content.addSublayer(c)
        case 2:
            width = 78
            content.addSublayer(skeletonAndDog(scale: s))
        default:
            width = 40
            pace = 9
            left = true
            let g = gentleman(scale: s)
            g.position = P(18, 0)
            content.addSublayer(g)
        }
        let turned = plainLayer()
        if left {                                                       // everybody is drawn going right
            content.transform = CATransform3DMakeScale(-1, 1, 1)
            content.position = P(width, 0)
        }
        turned.addSublayer(content)
        return scene.cross(turned, width: width, at: t, pace: left ? pace : pace + 15, leftward: left)
    }
}
