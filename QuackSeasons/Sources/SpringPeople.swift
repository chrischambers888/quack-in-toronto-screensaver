import AppKit
import QuartzCore

/// People out enjoying it, their dogs and their bicycles. Everybody faces right, stands on the origin, and keeps moving by themselves.
/// A grown-up is about 34 tall beside Quack's 23.
enum SpringPeople {

    typealias Part = QuackArt.Part
    private static let C = SpringCritters.self

    struct Look {
        var coat: UInt32, legs: UInt32, skin: UInt32, hair: UInt32
        var hat: Hat, dress: Bool, tall: CGFloat
        enum Hat: Int { case none, straw, cap, hood, bun }

        /// Dressed for the day: macs and hoods if it is wet, something thinner in June.
        static func any(_ r: inout RNG) -> Look {
            let wet = Env.raining || Env.snowy
            return Look(coat: r.pick(wet ? [0xF2C22C, 0xD8404A, 0x3A78B8, 0x4E9A68] : [0xF090AC, 0x5A9ACE, 0xF2D46A, 0x6AB080, 0xE8684A, 0xF4EEE2, 0x9A7AC8]),
                        legs: r.pick([0x3A4464, 0x5A5A68, 0x6A543E, 0x2E3444, 0x8A98B8]), skin: r.pick([0xF0C4A4, 0xD89C74, 0xA8714C, 0x7A4C34, 0xE8B48C]),
                        hair: r.pick([0x2A1C18, 0x5A3A22, 0xA86A34, 0xE0B868, 0xC8C4C0, 0x1A1418]), hat: wet ? .hood : r.pick([.none, .straw, .cap, .bun]),
                        dress: !wet && SpringTime.stage != .buds && r.chance(0.4), tall: r.range(0.92, 1.06))
        }
        var key: String { "\(coat)-\(skin)-\(hair)-\(hat.rawValue)-\(dress)" }
    }

    // MARK: Limbs

    private static func limb(_ name: String, _ length: CGFloat, _ width: CGFloat, _ color: UInt32, end: UInt32?, shoe: Bool, _ s: CGFloat) -> Part {
        C.part("limb-\(name)-\(color)-\(end ?? 0)-\(Int(length * 10))", R(-width - 1, -length - 2.6, width * 2 + 5, length + 5), s) { ctx in
            let l = CGPath(roundedRect: R(-width / 2, -length, width, length + width / 2), cornerWidth: width / 2, cornerHeight: width / 2, transform: nil)
            var all = [l]
            let foot = QuackArt.smooth([P(-width * 0.6, -length + 1.2), P(-width * 0.66, -length - 1), P(width * 1.5, -length - 1), P(width * 1.4, -length + 0.2), P(width * 0.5, -length + 1.4)])
            let hand = QuackArt.ellipse(P(0, -length), width * 0.56, width * 0.56)
            if let end { all.append(shoe ? foot : hand); _ = end }
            QuackArt.outline(ctx, all, width: 0.36)
            C.coat(ctx, [l], box: R(-width / 2, -length, width, length), top: RGBA(color).scaled(1.05), bottom: RGBA(color).scaled(0.84), edge: 0)
            if let end { C.fill(ctx, shoe ? foot : hand, RGBA(end)) }
        }
    }

    private static func torso(_ k: Look, _ s: CGFloat) -> Part {
        C.part("torso-\(k.key)", R(-9, -4.5, 20, 30), s) { ctx in
            // the origin is the hip
            let c = RGBA(k.coat), skin = RGBA(k.skin), hair = RGBA(k.hair), head = P(0.9, 16.4)
            let body = k.dress ? QuackArt.smooth([P(-3, 10.6), P(-3, 5), P(-5.6, -3.4), P(0, -4), P(5.4, -3.4), P(3, 5), P(3, 10.4), P(0, 11.6)])
                               : QuackArt.smooth([P(-3.4, 10), P(-3.6, 4), P(-3.5, -1.6), P(0, -2.2), P(3.5, -1.6), P(3.7, 4.4), P(3.2, 10), P(0, 11.6)])
            let face = QuackArt.ellipse(head, 3.2, 3.5), neck = CGPath(rect: R(-0.9, 10, 2.4, 4), transform: nil)
            var back: CGPath?, over: CGPath?
            switch k.hat {
            case .bun: back = QuackArt.ellipse(P(-3, 19.4), 1.8, 1.8)
            case .hood: back = QuackArt.smooth([P(-3.6, 11), P(-4.2, 16), P(-2, 20.6), P(2, 20.8), P(2.6, 19.4), P(0, 17.6), P(0, 12)])
            default: break
            }
            if k.hat == .straw { over = QuackArt.smooth([P(-6.4, 18.4), P(-2.6, 19.4), P(-2, 21.8), P(3, 21.8), P(3.9, 19.4), P(7.6, 18.2), P(1, 17.8)]) }
            if k.hat == .cap { over = QuackArt.smooth([P(-2.6, 18.2), P(-1.6, 20.6), P(2, 20.9), P(4, 19.2), P(7.4, 18.3), P(4, 17.9)]) }
            QuackArt.outline(ctx, [neck, body, face] + [back, over].compactMap { $0 }, width: 0.4)
            C.fill(ctx, neck, skin.scaled(0.86))
            if k.hat != .hood, let back { C.fill(ctx, back, hair) }
            C.coat(ctx, [body], box: R(-4, -2, 8, 13.6), top: c, bottom: c.scaled(0.82), edge: 0) {
                if k.dress { for i in 0..<24 { fillCircle(ctx, P(-5 + CGFloat(i % 4) * 3 + CGFloat(i / 4 % 2) * 1.5, -2.6 + CGFloat(i / 4) * 2.4), 0.46, RGBA(0xFFFFFF, 0.75)) } }
                else { strokeLine(ctx, [P(1, -2), P(1.2, 11)], c.scaled(0.62), 0.3) }
            }
            C.coat(ctx, [face], box: R(-2.4, 13, 6.6, 7), top: skin, bottom: skin.scaled(0.9), edge: 0)
            if k.hat == .hood, let back { C.coat(ctx, [back], box: R(-4, 11, 7, 10), top: c, bottom: c.scaled(0.84), edge: 0.2) }
            else {
                ctx.saveGState()
                ctx.addPath(face)
                ctx.clip()
                C.fill(ctx, QuackArt.smooth([P(-3, 12.6), P(-3, 20.6), P(4, 20.6), P(3.4, 18.6), P(0.4, 18), P(-0.6, 14.6)]), hair)
                ctx.restoreGState()
            }
            if let over {
                let h = k.hat == .straw ? RGBA(0xEED28A) : RGBA(0x2A5FC0)
                C.coat(ctx, [over], box: R(-6, 18, 13, 4), top: h, bottom: h.scaled(0.82), edge: 0)
                if k.hat == .straw { strokeLine(ctx, [P(-2.4, 19.7), P(3.5, 19.7)], RGBA(0xD84A60), 0.7) }
            }
            fillCircle(ctx, P(2.9, 16.8), 0.42, RGBA(0x15101A))
            QuackArt.crease(ctx, [P(2.3, 14.8), P(3.1, 14.5), P(3.7, 14.9)], RGBA(0x8A3A34), 0.3)
            fillCircle(ctx, P(1.6, 15.5), 0.6, RGBA(0xF07A70, 0.5))
        }
    }

    // MARK: On foot

    enum Hands { case swinging, leash, umbrella, flowers, pointing }

    /// Somebody walking. `period` is one pair of steps.
    static func walker(_ k: Look, hands: Hands, scale s: CGFloat, period: CFTimeInterval = 0.96, phase: CGFloat = 0, walking: Bool = true) -> CALayer {
        let all = plainLayer()
        all.transform = CATransform3DMakeScale(k.tall, k.tall, 1)
        let leg = limb("leg", 12.6, 2.9, k.dress ? k.skin : k.legs, end: 0x3A2A28, shoe: true, s), arm = limb("arm", 8.6, 2.3, k.coat, end: k.skin, shoe: false, s)
        func swing(_ l: CALayer, _ a: CGFloat, _ ph: CGFloat) {
            if walking { QuackPose.loop(l, "transform.rotation.z", [-a, a, -a], period: period, phase: ph) }
        }
        let far = arm.layer(at: P(0.4, 23)), near = arm.layer(at: P(-0.4, 23))
        let legs = [leg.layer(at: P(0.5, 14)), leg.layer(at: P(-0.3, 14))]
        for (i, l) in legs.enumerated() { swing(l, 0.44, phase + CGFloat(i) * 0.5) }
        swing(far, 0.36, phase)
        let body = plainLayer()
        body.addSublayer(far)
        body.addSublayer(torso(k, s).layer(at: P(0, 14)))
        switch hands {
        case .swinging: swing(near, 0.36, phase + 0.5)
        case .leash: near.transform = CATransform3DMakeRotation(0.9, 0, 0, 1)
        case .umbrella:
            near.transform = CATransform3DMakeRotation(2.1, 0, 0, 1)
            let shade = C.part("brolly-\(k.coat)", R(-15, -4, 30, 32), s) { ctx in
                strokeLine(ctx, [P(0, -2), P(0, 24)], RGBA(0x3A2A20), 0.7)
                let top = QuackArt.smooth([P(-14, 14), P(-9.6, 21), P(0, 24.6), P(9.6, 21), P(14, 14), P(9.4, 15.6), P(4.6, 14), P(0, 15.6), P(-4.6, 14), P(-9.4, 15.6)])
                let c = RGBA(k.coat == 0xD8404A ? 0x3A78B8 : 0xD8404A)
                C.coat(ctx, [top], box: R(-14, 14, 28, 11), top: c, bottom: c.scaled(0.78), edge: 0.42) {
                    for x: CGFloat in [-4.6, 4.6] { QuackArt.crease(ctx, [P(x, 14), P(x * 0.8, 20), P(0, 24.6)], c.scaled(0.6), 0.35) }
                }
            }.layer(at: P(6.4, 20.6))
            body.addSublayer(shade)
        case .flowers:
            near.transform = CATransform3DMakeRotation(1.3, 0, 0, 1)
            body.addSublayer(C.part("bunch", R(-6, -5, 14, 17), s) { ctx in
                var r = RNG(5)
                for i in 0..<7 { SpringDecor.raw(ctx, i % 3 == 0 ? .daisy : .tulip, P(0, 0), 9 + CGFloat(i % 3), rng: &r) }
                fillPoly(ctx, [P(-3, 4), P(3.4, 4.4), P(0.6, -4), P(-0.8, -4)], RGBA(0xF4EEE0))
            }.layer(at: P(8, 20.4)))
        case .pointing: near.transform = CATransform3DMakeRotation(2.2, 0, 0, 1)
        }
        body.addSublayer(near)
        if walking { QuackPose.loop(body, "transform.translation.y", [0, 0.8, 0, 0.8, 0], period: period, phase: phase + 0.12) }
        for l in legs { all.addSublayer(l) }
        all.addSublayer(body)
        return all
    }

    // MARK: Dogs

    enum Dog: CaseIterable { case dachshund, golden, terrier }

    /// Trotting along, about 11 to 15 tall. Its collar is at `collar`.
    static func dog(_ kind: Dog, scale s: CGFloat, phase: CGFloat = 0) -> (layer: CALayer, collar: CGPoint) {
        let all = plainLayer(), wet = Env.raining || Env.snowy
        let fur: RGBA, dark: RGBA, long: CGFloat, leg: CGFloat
        switch kind {
        case .dachshund: (fur, dark, long, leg) = (RGBA(0x9A5A30), RGBA(0x5E3218), 12, 2.6)
        case .golden: (fur, dark, long, leg) = (RGBA(0xE8B86A), RGBA(0xB47E38), 10, 6)
        case .terrier: (fur, dark, long, leg) = (RGBA(0xF4EEE6), RGBA(0xB8AC9E), 7, 4)
        }
        let limb = C.part("dogleg-\(kind)", R(-2, -leg - 2, 5, leg + 4), s) { ctx in
            let l = QuackArt.smooth([P(-1.2, 1), P(-0.9, -leg + 0.4), P(-1, -leg - 0.8), P(1.8, -leg - 0.8), P(1, -leg + 0.6), P(1.2, 1)])
            C.coat(ctx, [l], box: R(-1, -leg - 1, 3, leg + 2), top: fur, bottom: dark, edge: 0.34)
        }
        let h = leg + 0.8
        for (i, x) in [-long * 0.42, long * 0.34, -long * 0.34, long * 0.44].enumerated() {
            let l = limb.layer(at: P(x, h))
            QuackPose.loop(l, "transform.rotation.z", [-0.55, 0.55, -0.55], period: 0.42, phase: phase + (i == 0 || i == 3 ? 0 : 0.5))
            all.addSublayer(l)
        }
        let tail = C.part("dogtail-\(kind)", R(-9, -2, 10, 9), s) { ctx in
            let t = kind == .golden ? QuackArt.smooth([P(0, 1.2), P(-4, 3.4), P(-7.6, 3.6), P(-6, 0.6), P(-2, -1), P(0, -1)]) : QuackArt.smooth([P(0, 0.9), P(-3, 3.2), P(-5.6, 6), P(-4, 2), P(-1, -0.6)])
            C.coat(ctx, [t], box: R(-8, -1, 8, 7), top: fur, bottom: dark, edge: 0.34)
        }.layer(at: P(-long * 0.56, h + 3.4))
        QuackPose.loop(tail, "transform.rotation.z", [-0.3, 0.35, -0.3], period: 0.3, phase: phase)
        let body = plainLayer()
        body.addSublayer(tail)
        body.addSublayer(C.part("dog-\(kind)-\(wet)", R(-10, -2, 27, 17), s) { ctx in
            let trunk = QuackArt.smooth([P(-long * 0.62, 3.6), P(-long * 0.5, 0), P(0, -0.8), P(long * 0.5, 0), P(long * 0.66, 3.4), P(long * 0.4, 5.6), P(-long * 0.4, 5.2)])
            let hx = long * 0.66 + 1.8, head = QuackArt.smooth([P(hx - 2.8, 5), P(hx - 2.4, 9), P(hx + 0.6, 10), P(hx + 2.8, 8), P(hx + 5.8, 6.8), P(hx + 5.6, 5), P(hx + 1, 4)])
            let neck = QuackArt.smooth([P(long * 0.3, 4.6), P(hx - 2, 8.4), P(hx + 1, 5), P(long * 0.62, 1.4)])
            let ear = QuackArt.smooth([P(hx - 1.4, 9.2), P(hx - 2.8, 6), P(hx - 1.8, 3), P(hx + 0.2, 5), P(hx + 0.2, 8.6)])
            QuackArt.outline(ctx, [trunk, neck, head], width: 0.38)
            for p in [trunk, neck] { C.coat(ctx, [p], box: R(-long * 0.6, -0.8, long * 1.3, 8), top: fur, bottom: fur.mix(dark, 0.4), edge: 0) }
            C.coat(ctx, [head], box: R(hx - 3, 4, 9, 6), top: fur, bottom: fur.mix(dark, 0.3), edge: 0)
            if kind == .terrier { C.fill(ctx, QuackArt.ellipse(P(hx + 1, 8), 1.9, 1.7), RGBA(0x8A5A36)) }
            C.coat(ctx, [ear], box: R(hx - 3, 3, 3, 6), top: kind == .terrier ? RGBA(0x8A5A36) : dark.scaled(1.1), bottom: dark, edge: 0.3)
            fillCircle(ctx, P(hx + 5.8, 6.3), 0.8, RGBA(0x1A1216))
            C.eye(ctx, P(hx + 1.7, 7.8), 0.56)
            if kind == .golden { C.fill(ctx, QuackArt.ellipse(P(hx + 4, 4.2), 0.7, 1.3), RGBA(0xF08088)) }
            if wet {                                                        // in a little mac of its own
                let mac = QuackArt.smooth([P(-long * 0.5, 2), P(-long * 0.48, 5.4), P(0, 5.9), P(long * 0.44, 5.9), P(long * 0.62, 3.6), P(long * 0.4, 1.4), P(0, 1)])
                C.coat(ctx, [mac], box: R(-long * 0.5, 1, long, 5), top: RGBA(0xF8CE30), bottom: RGBA(0xD89E1C), edge: 0.34)
            }
            QuackArt.crease(ctx, [P(long * 0.46, 6.4), P(long * 0.58, 4), P(long * 0.68, 2.2)], RGBA(0xD8303C), 0.9)
        }.layer(at: P(0, h)))
        QuackPose.loop(body, "transform.translation.y", [0, 0.7, 0, 0.7, 0], period: 0.42, phase: phase)
        all.addSublayer(body)
        return (all, P(long * 0.56, h + 4.6))
    }

    // MARK: Bicycles

    static let wheelbase: CGFloat = 27, wheel: CGFloat = 8.6

    private static func wheelPart(_ s: CGFloat) -> Part {
        C.part("wheel", R(-10, -10, 20, 20), s) { ctx in
            ctx.setStrokeColor(RGBA(0xC8CCD4).cg)
            for i in 0..<9 { let a = CGFloat(i) / 9 * .pi; strokeLine(ctx, [P(cos(a) * 8, sin(a) * 8), P(-cos(a) * 8, -sin(a) * 8)], RGBA(0xC4CAD4, 0.85), 0.24) }
            ctx.setStrokeColor(RGBA(0x14161E).cg)
            ctx.setLineWidth(1.5)
            ctx.strokeEllipse(in: R(-8.5, -8.5, 17, 17))
            ctx.setStrokeColor(RGBA(0xE8E4DA).cg)
            ctx.setLineWidth(0.5)
            ctx.strokeEllipse(in: R(-7.6, -7.6, 15.2, 15.2))
            fillCircle(ctx, .zero, 1, RGBA(0x8A8E98))
        }
    }

    /// A sit-up-and-beg bicycle with a basket of flowers on the front, 30 tall at the handlebars, resting on the origin
    /// between its wheels. If `going`, one turn of the wheels takes that long. The saddle is at (-5, 23), the pedals turn about (0, 8).
    static func bicycle(color: UInt32, going: CFTimeInterval?, flowers: Bool = true, scale s: CGFloat) -> CALayer {
        let all = plainLayer(), ax = wheelbase / 2
        for x in [-ax, ax] {
            let w = wheelPart(s).layer(at: P(x, wheel + 0.6))
            if let going { QuackPose.loop(w, "transform.rotation.z", [0, -2 * .pi], period: going, ease: false) }
            all.addSublayer(w)
        }
        all.addSublayer(C.part("bicycle-\(color)-\(flowers)-\(SpringTime.stage)", R(-25, -1, 54, 42), s) { ctx in
            let c = RGBA(color), hub = P(-ax, wheel + 0.6), front = P(ax, wheel + 0.6), crank = P(0, 8), seat = P(-5, 21), headT = P(8.6, 24), headB = P(9.6, 19)
            func tube(_ pts: [CGPoint], _ w: CGFloat, _ k: RGBA) { QuackArt.crease(ctx, pts, QuackArt.ink, w + 0.8); QuackArt.crease(ctx, pts, k, w) }
            // mudguards
            for p in [hub, front] {
                let arc = (0...10).map { i -> CGPoint in let a = 0.5 + 2.3 * CGFloat(i) / 10; return P(p.x + cos(a) * 9.8, p.y + sin(a) * 9.8) }
                QuackArt.crease(ctx, arc, QuackArt.ink, 1.5)
                QuackArt.crease(ctx, arc, c.mix(.white, 0.2), 0.9)
            }
            tube([hub, P(-4.2, 18.6)], 0.9, c)
            tube([hub, crank], 0.9, c)
            tube([crank, seat], 1.2, c)
            tube([headB, P(3, 11), crank], 1.3, c)
            tube([headT, P(4, 15), P(-2, 14)], 1, c)
            tube([headT, headB, P(ax - 1.6, 13), front], 1.1, c)
            tube([P(8.6, 24), P(8.2, 28), P(5.4, 29.6), P(1.6, 28.4)], 0.9, RGBA(0xB8BEC8))
            fillRound(ctx, R(0.4, 27.4, 3, 1.7), 0.8, RGBA(0x5A3018))
            QuackArt.crease(ctx, [seat, P(-5.4, 22.6)], RGBA(0xB8BEC8), 0.9)
            let saddle = QuackArt.smooth([P(-9.6, 24.4), P(-9.4, 22.6), P(-4, 22.4), P(-0.6, 23.2), P(-3.4, 24.4)])
            C.coat(ctx, [saddle], box: R(-10, 22, 10, 3), top: RGBA(0x8A4E28), bottom: RGBA(0x5A3018), edge: 0.34)
            // the rack at the back, the basket at the front
            tube([P(-21, 19.6), P(-9, 19.8)], 0.6, RGBA(0x8A8E98))
            let basket = QuackArt.smooth([P(10.4, 30), P(11.6, 21.6), P(13, 21), P(20, 21), P(21, 21.8), P(22.6, 30)])
            if flowers {
                var r = RNG(9)
                let kinds: [SpringFlora.Kind] = SpringTime.stage == .buds ? [.daffodil, .tulip] : (SpringTime.stage == .blossom ? [.tulip, .hyacinth, .daisy] : [.peony, .daisy, .rose])
                for i in 0..<9 { SpringDecor.raw(ctx, kinds[i % kinds.count], P(12 + CGFloat(i) * 1.1, 26), 9.5 + 2.4 * r.unit(), rng: &r) }
            }
            C.coat(ctx, [basket], box: R(10, 21, 13, 9), top: RGBA(0xC89658), bottom: RGBA(0x94642F), edge: 0.42) {
                for i in 0..<5 { strokeLine(ctx, [P(9, 22.6 + CGFloat(i) * 1.7), P(24, 22.6 + CGFloat(i) * 1.7)], RGBA(0x7A4E24, 0.7), 0.4) }
                for i in 0..<8 { strokeLine(ctx, [P(10 + CGFloat(i) * 1.7, 20), P(9.6 + CGFloat(i) * 1.9, 31)], RGBA(0xE8C088, 0.5), 0.4) }
            }
            fillCircle(ctx, P(-22.6, 15), 0.9, RGBA(0xE83038))
        }.layer(at: .zero))
        let pedals = plainLayer()
        pedals.position = P(0, 8)
        pedals.addSublayer(C.part("crank", R(-7, -7, 14, 14), s) { ctx in
            ctx.setStrokeColor(RGBA(0x9AA0AC).cg)
            ctx.setLineWidth(0.7)
            ctx.strokeEllipse(in: R(-2.2, -2.2, 4.4, 4.4))
            strokeLine(ctx, [P(-4.6, 0), P(4.6, 0)], RGBA(0xC8CCD4), 0.8)
            for x: CGFloat in [-4.6, 4.6] { fillRound(ctx, R(x - 1.3, -0.5, 2.6, 1), 0.4, RGBA(0x24262E)) }
        }.layer(at: .zero))
        if let going { QuackPose.loop(pedals, "transform.rotation.z", [0, -2 * .pi], period: going * 1.6, ease: false) }
        all.addSublayer(pedals)
        return all
    }

    /// Somebody riding one, legs going round. About 46 tall.
    static func cyclist(_ k: Look, color: UInt32, scale s: CGFloat) -> CALayer {
        let all = plainLayer(), turn: CFTimeInterval = 0.84, period = turn * 1.6
        let thigh: CGFloat = 9.4, shin: CGFloat = 10.4, hip = P(-4.4, 26)
        func leg(_ ph: CGFloat) -> CALayer {
            var up: [CGFloat] = [], low: [CGFloat] = []
            for i in 0...16 {                                               // the foot goes round with the pedal; the knee works itself out
                let a = ph * 2 * .pi - 2 * .pi * CGFloat(i) / 16, f = P(cos(a) * 4.6, 8.9 + sin(a) * 4.6)
                let dx = f.x - hip.x, dy = f.y - hip.y, d = min(thigh + shin - 0.05, hypot(dx, dy)), to = atan2(dy, dx)
                let bend = acos(max(-1, min(1, (thigh * thigh + d * d - shin * shin) / (2 * thigh * d))))
                let t = to + bend, knee = P(hip.x + cos(t) * thigh, hip.y + sin(t) * thigh)
                up.append(t + .pi / 2)
                low.append(atan2(f.y - knee.y, f.x - knee.x) - t)
            }
            let u = plainLayer()
            u.position = hip
            let l = limb("shin", shin, 2.7, k.dress ? k.skin : k.legs, end: 0x3A2A28, shoe: true, s).layer(at: P(0, -thigh))
            QuackPose.loop(u, "transform.rotation.z", up, period: period, ease: false)
            QuackPose.loop(l, "transform.rotation.z", low, period: period, ease: false)
            u.addSublayer(l)
            u.addSublayer(limb("thigh", thigh, 3, k.dress ? k.skin : k.legs, end: nil, shoe: false, s).layer(at: .zero))
            return u
        }
        all.addSublayer(leg(0.5))
        all.addSublayer(bicycle(color: color, going: turn, scale: s))
        all.addSublayer(leg(0))
        let top = plainLayer()
        top.position = hip
        top.transform = CATransform3DMakeRotation(-0.16, 0, 0, 1)
        top.addSublayer(torso(k, s).layer(at: P(0, -0.4)))
        let arm = limb("arm", 8.6, 2.3, k.coat, end: k.skin, shoe: false, s).layer(at: P(0, 9))
        arm.transform = CATransform3DMakeRotation(1.22, 0, 0, 1)
        top.addSublayer(arm)
        QuackPose.loop(top, "transform.translation.y", [0, 0.5, 0], period: period / 2)
        all.addSublayer(top)
        return all
    }
}
