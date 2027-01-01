import AppKit
import QuartzCore

/// Everybody else who is out and about: squirrels, raccoons, geese, people with dogs.
enum FallLife {

    typealias Coat = (top: RGBA, bottom: RGBA, belly: RGBA)

    static func fill(_ ctx: CGContext, _ p: CGPath, _ c: RGBA) {
        ctx.addPath(p)
        ctx.setFillColor(c.cg)
        ctx.fillPath()
    }

    /// A part drawn once and kept, for things that come by again and again.
    private static var parts: [String: QuackArt.Part] = [:]
    static func part(_ name: String, _ box: CGRect, _ scale: CGFloat, _ draw: (CGContext) -> Void) -> QuackArt.Part {
        let bmp = ArtCache.bitmap("fall-life-\(name)-\(Int(scale * 100))") { QuackArt.part(box, scale: scale, draw).bmp }
        return QuackArt.Part(bmp: bmp, origin: P(-box.minX, -box.minY))
    }

    /// Turns a figure drawn facing right to face left, keeping it in the same `width`.
    static func facing(_ l: CALayer, leftward: Bool, width: CGFloat) -> CALayer {
        guard leftward else { return l }
        let holder = plainLayer()
        l.transform = CATransform3DMakeScale(-1, 1, 1)
        l.position = P(width, 0)
        holder.addSublayer(l)
        return holder
    }

    // MARK: - Squirrels

    static func acorn(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, turn: CGFloat = 0) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: turn)
        let nut = QuackArt.smooth([P(-s * 0.72, s * 0.2), P(-s * 0.6, -s * 0.6), P(0, -s * 1.25), P(s * 0.6, -s * 0.6), P(s * 0.72, s * 0.2)])
        let cap = QuackArt.smooth([P(-s * 0.92, s * 0.1), P(-s * 0.7, s * 0.7), P(0, s * 0.92), P(s * 0.7, s * 0.7), P(s * 0.92, s * 0.1), P(0, -s * 0.06)])
        QuackArt.outline(ctx, [nut, cap], width: 0.34)
        fill(ctx, nut, RGBA(0xC8803A))
        fillEllipse(ctx, R(-s * 0.44, -s * 0.7, s * 0.3, s * 0.72), RGBA(0xF0B878, 0.8))
        fill(ctx, cap, RGBA(0x7A4E2A))
        strokeLine(ctx, [P(0, s * 0.86), P(s * 0.12, s * 1.3)], RGBA(0x5A3A20), s * 0.22)
        ctx.restoreGState()
    }

    /// A squirrel sitting up, facing right, about 19 tall, its feet on the origin.
    static func drawSquirrel(_ ctx: CGContext, coat: Coat, acorn nut: Bool) {
        let tail = QuackArt.smooth([P(-3.4, 0.8), P(-8.6, 1.6), P(-12.6, 6.4), P(-12.8, 13), P(-10, 18.2), P(-5.8, 18.6), P(-4.4, 15.6), P(-6.6, 14), P(-7.2, 10.4), P(-5.4, 6.4), P(-3, 4.4)])
        let body = QuackArt.ellipse(P(0.4, 6.4), 4.4, 6.2, rot: -0.12), hip = QuackArt.ellipse(P(-1, 3.5), 4.3, 3.6)
        let head = QuackArt.ellipse(P(3.4, 13.4), 3.5, 3.0, rot: -0.1), snout = QuackArt.ellipse(P(6.0, 12.6), 1.9, 1.5)
        let ear = QuackArt.smooth([P(1.0, 15.2), P(0.9, 18.2), P(2.9, 16.2)]), ear2 = QuackArt.smooth([P(2.8, 15.8), P(3.5, 18.5), P(4.9, 15.9)])
        let foot = QuackArt.ellipse(P(1.8, 0.8), 3.2, 1.0)
        QuackArt.outline(ctx, [tail, ear, ear2, body, hip, head, snout, foot], width: 0.5)
        QuackArt.cloth(ctx, [tail], box: R(-13, 0.6, 10, 18.4), top: coat.top, bottom: coat.bottom, seed: 301)
        QuackArt.crease(ctx, [P(-5, 3), P(-10, 7), P(-10.4, 13), P(-7.6, 16.6)], coat.top.mix(.white, 0.3).with(0.55), 1.1)
        QuackArt.cloth(ctx, [ear, ear2], box: R(0, 15, 5, 4), top: coat.top, bottom: coat.bottom, seed: 302)
        QuackArt.cloth(ctx, [body, hip], box: R(-5.4, 0, 10.4, 12.8), top: coat.top, bottom: coat.bottom, seed: 303)
        fill(ctx, QuackArt.ellipse(P(2.7, 6.6), 1.9, 4.2, rot: -0.14), coat.belly)
        QuackArt.cloth(ctx, [head, snout], box: R(-0.4, 10.2, 8.6, 6.6), top: coat.top.mix(.white, 0.06), bottom: coat.bottom.mix(coat.top, 0.5), seed: 304)
        fill(ctx, QuackArt.ellipse(P(6.0, 12.0), 1.3, 0.8), coat.belly)
        fillCircle(ctx, P(7.7, 13.0), 0.5, RGBA(0x14101A))
        fillCircle(ctx, P(4.5, 14.1), 0.82, RGBA(0x0B0C14))
        fillCircle(ctx, P(4.25, 14.4), 0.26, .white)
        fill(ctx, foot, coat.bottom.mix(coat.top, 0.6))
        if nut { acorn(ctx, P(7.4, 9.2), 1.9, turn: 0.2) }
        ctx.setLineCap(.round)
        for dy: CGFloat in [0, -1.2] {
            strokeLine(ctx, [P(2.6, 9.4 + dy), P(6.4, 8.6 + dy * 0.7)], QuackArt.ink, 2.5)
            strokeLine(ctx, [P(2.6, 9.4 + dy), P(6.4, 8.6 + dy * 0.7)], coat.top.mix(coat.bottom, 0.3), 1.6)
        }
        ctx.setLineCap(.butt)
    }

    /// A squirrel running, facing right: `gathered` with its feet under it, or else at full stretch.
    static func drawDash(_ ctx: CGContext, coat: Coat, gathered g: Bool, nut: CGFloat) {
        let tail = g ? QuackArt.smooth([P(-5, 5), P(-10, 7), P(-14.6, 11.4), P(-19, 11.8), P(-19.6, 8), P(-15, 6), P(-10.6, 2.6), P(-5.4, 2.4)])
                     : QuackArt.smooth([P(-8, 5.6), P(-13, 8), P(-18.6, 9), P(-23.6, 7.4), P(-23.2, 3.8), P(-17.6, 4), P(-12.4, 2.8), P(-8, 2.8)])
        let body = g ? QuackArt.smooth([P(-7, 2.6), P(-6.6, 7), P(-2, 9.6), P(4, 8.4), P(7, 5.6), P(4, 3), P(-2, 2.2)])
                     : QuackArt.smooth([P(-10, 3.6), P(-9, 6.6), P(-3, 7.4), P(5, 7.2), P(9, 6), P(6, 3.4), P(-2, 2.8)])
        let hx: CGFloat = g ? 8 : 11.4, hy: CGFloat = g ? 8.6 : 7.6
        let head = QuackArt.ellipse(P(hx, hy), 3.2, 2.7, rot: 0.1), snout = QuackArt.ellipse(P(hx + 2.5, hy - 0.5), 1.7, 1.3)
        let ear = QuackArt.smooth([P(hx - 2.2, hy + 1.6), P(hx - 2.8, hy + 4.6), P(hx - 0.2, hy + 2.5)])
        let legs: [[CGPoint]] = g ? [[P(-3.4, 4), P(1, 0.6), P(3.4, 0.5)], [P(3.4, 4.4), P(0, 1), P(1.6, 0.4)]] : [[P(-7.6, 4.4), P(-12, 1.2), P(-14, 0.8)], [P(5, 4.4), P(10, 1.6), P(12, 1)]]
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        for l in legs { strokeLine(ctx, l, QuackArt.ink, 2.7) }
        QuackArt.outline(ctx, [tail, body, ear, head, snout], width: 0.5)
        for l in legs { strokeLine(ctx, l, coat.top.mix(coat.bottom, 0.5), 1.7) }
        ctx.setLineCap(.butt)
        QuackArt.cloth(ctx, [tail], box: R(-24, 2, 20, 10.4), top: coat.top, bottom: coat.bottom, seed: 311)
        QuackArt.cloth(ctx, [body, ear], box: R(-10, 2, 20, 10), top: coat.top, bottom: coat.bottom, seed: 312)
        QuackArt.cloth(ctx, [head, snout], box: R(hx - 4, hy - 3, 9, 6), top: coat.top.mix(.white, 0.06), bottom: coat.bottom.mix(coat.top, 0.5), seed: 313)
        fillCircle(ctx, P(hx + 1.1, hy + 0.6), 0.75, RGBA(0x0B0C14))
        fillCircle(ctx, P(hx + 0.9, hy + 0.85), 0.24, .white)
        if nut > 0 { acorn(ctx, P(hx + 2.8 + nut * 0.8, hy - 1.2), nut, turn: 1.45) }
    }

    /// Runs on the spot: put it in something that moves. Hinge between its feet, facing right.
    static func dashing(nut: CGFloat, coat n: Int, scale: CGFloat) -> CALayer {
        let coat = FallProps.coat(n), group = plainLayer()
        let box = R(-26, -1, 52, 20)
        for (i, name) in ["in", "out"].enumerated() {
            let p = part("dash-\(name)-\(n == 0 ? 0 : (n <= 3 ? 1 : 4))-\(Int(nut * 10))", box, scale) { drawDash($0, coat: coat, gathered: i == 0, nut: nut) }
            let l = p.layer(at: .zero)
            let a = CAKeyframeAnimation(keyPath: "opacity")
            a.values = i == 0 ? [1, 0] : [0, 1]
            a.keyTimes = [0, 0.5, 1]
            a.calculationMode = .discrete
            a.duration = 0.26
            a.repeatCount = .infinity
            l.opacity = i == 0 ? 1 : 0
            l.add(a, forKey: "gait")
            group.addSublayer(l)
        }
        QuackPose.loop(group, "transform.translation.y", [0, 3.4, 0], period: 0.26)
        return group
    }

    // MARK: - Two legs

    /// A pair of legs walking on the spot, hips at `hip`, standing on y = 0.
    private static func legs(_ name: String, hip: CGPoint, apart: CGFloat, width: CGFloat, color: RGBA, boot: RGBA, foot: CGFloat, period: CFTimeInterval, phase: CGFloat,
                             swing: CGFloat = 0.42, scale: CGFloat, into parent: CALayer) {
        let h = hip.y
        let p = part("leg-\(name)", R(-width * 1.5 - 1, -h - 0.8, width * 3 + foot + 1, h + width + 1), scale) { ctx in
            let leg = CGPath(roundedRect: R(-width / 2, -h + width * 0.5, width, h), cornerWidth: width * 0.4, cornerHeight: width * 0.4, transform: nil)
            let shoe = CGPath(roundedRect: R(-width * 0.62, -h, width * 0.9 + foot, width * 0.85), cornerWidth: width * 0.34, cornerHeight: width * 0.34, transform: nil)
            QuackArt.outline(ctx, [leg, shoe], width: 0.4)
            fill(ctx, leg, color)
            fillRect(ctx, R(width * 0.12, -h + width * 0.5, width * 0.36, h - width * 0.5), RGBA(0x080410, 0.2))
            fill(ctx, shoe, boot)
        }
        for side: CGFloat in [-1, 1] {
            let l = p.layer(at: P(hip.x + side * apart, hip.y))
            QuackPose.loop(l, "transform.rotation.z", [-swing, swing, -swing], period: period, phase: phase + (side > 0 ? 0.5 : 0))
            parent.addSublayer(l)
        }
    }

    struct Person {
        var height: CGFloat
        var coat: RGBA, trousers: RGBA, hat: RGBA, scarf: RGBA, skin: RGBA, hair: RGBA
        var style: Int                                              // 0 a toque, 1 a flat cap, 2 long hair, 3 a hood
        var umbrella = false
        var pack: RGBA? = nil                                       // a school bag
        var reach: CGPoint? = nil                                   // where a hand is stretched out to

        var key: String { "\(Int(height * 10))-\(style)-\(Int(coat.r * 99))\(Int(coat.g * 99))\(Int(coat.b * 99))-\(Int(hat.r * 99))\(umbrella)\(pack != nil)\(Int(reach?.x ?? 0))" }

        static func somebody(_ h: CGFloat, _ r: inout RNG) -> Person {
            let skins = [RGBA(0xF2CBA8), RGBA(0xD9A376), RGBA(0xA9704A), RGBA(0x7A4A30), RGBA(0xEBBE94)]
            let coats = [RGBA(0xC89A56), RGBA(0x7A3024), RGBA(0x3F5A3A), RGBA(0x31466A), RGBA(0xB85A26), RGBA(0x5A3A52), RGBA(0xE0B23C)]
            let knits = [RGBA(0xE8702A), RGBA(0xF0C040), RGBA(0xB8242E), RGBA(0x2E6A5A), RGBA(0xF0E6D0)]
            return Person(height: h, coat: r.pick(coats), trousers: r.pick([RGBA(0x2A3348), RGBA(0x3A2E2A), RGBA(0x4A4A52)]), hat: r.pick(knits), scarf: r.pick(knits), skin: r.pick(skins),
                          hair: r.pick([RGBA(0x2A1C16), RGBA(0x6A4226), RGBA(0xB87A3A), RGBA(0x8A8A92)]), style: r.int(0, 3))
        }
    }

    /// Somebody walking on the spot, facing right, feet on the origin.
    static func walking(_ who: Person, period: CFTimeInterval, phase: CGFloat, scale: CGFloat) -> CALayer {
        let h = who.height, group = plainLayer(), upper = plainLayer()
        let child = h < 26
        let hip = h * (child ? 0.34 : 0.42)
        legs("\(Int(h * 10))-\(Int(who.trousers.r * 99))", hip: P(0, hip), apart: h * 0.03, width: h * 0.105, color: who.trousers, boot: RGBA(0x3A2418), foot: h * 0.07, period: period, phase: phase, scale: scale, into: group)
        let over: CGFloat = who.umbrella ? h * 0.55 : 0
        let p = part("person-\(who.key)", R(-h * 0.62, hip - h * 0.12, h * 1.24, h * 1.12 - hip + over), scale) { ctx in
            let headR = h * (child ? 0.155 : 0.118), head = P(h * 0.03, h * (child ? 0.8 : 0.87))
            let coat = QuackArt.smooth([P(-h * 0.15, hip - h * 0.06), P(-h * 0.14, h * 0.6), P(-h * 0.07, h * 0.745), P(h * 0.07, h * 0.745), P(h * 0.13, h * 0.6), P(h * 0.16, hip - h * 0.06), P(0, hip - h * 0.08)])
            let face = QuackArt.ellipse(head, headR, headR * 1.06)
            var shapes = [coat, face]
            let bag = QuackArt.smooth([P(-h * 0.1, h * 0.46), P(-h * 0.27, h * 0.46), P(-h * 0.29, h * 0.62), P(-h * 0.2, h * 0.73), P(-h * 0.1, h * 0.72)])
            if who.pack != nil { shapes.append(bag) }
            let long = QuackArt.smooth([P(head.x - headR * 0.3, head.y + headR), P(head.x - headR * 1.25, head.y + headR * 0.3), P(head.x - headR * 1.35, head.y - headR * 1.5), P(head.x - headR * 0.3, head.y - headR * 1.2), P(head.x - headR * 0.2, head.y)])
            if who.style == 2 { shapes.append(long) }
            if who.umbrella {
                let top = P(h * 0.1, h * 1.36)
                strokeLine(ctx, [P(h * 0.12, h * 0.56), top], QuackArt.ink, h * 0.045)
                strokeLine(ctx, [P(h * 0.12, h * 0.56), top], RGBA(0xD8C8A8), h * 0.018)
                let dome = QuackArt.smooth([P(top.x - h * 0.44, top.y - h * 0.14), P(top.x - h * 0.3, top.y + h * 0.05), P(top.x, top.y + h * 0.12), P(top.x + h * 0.3, top.y + h * 0.05), P(top.x + h * 0.44, top.y - h * 0.14), P(top.x + h * 0.15, top.y - h * 0.09), P(top.x - h * 0.15, top.y - h * 0.09)])
                QuackArt.outline(ctx, [dome], width: 0.4)
                QuackArt.cloth(ctx, [dome], box: R(top.x - h * 0.45, top.y - h * 0.15, h * 0.9, h * 0.28), top: who.scarf, bottom: who.scarf.scaled(0.7), seed: 321)
            }
            QuackArt.outline(ctx, shapes, width: 0.4)
            if who.style == 2 { fill(ctx, long, who.hair) }
            if let c = who.pack { QuackArt.cloth(ctx, [bag], box: R(-h * 0.3, h * 0.46, h * 0.2, h * 0.27), top: c, bottom: c.scaled(0.7), seed: 322) }
            QuackArt.cloth(ctx, [coat], box: R(-h * 0.16, hip - h * 0.08, h * 0.32, h * 0.84 - hip), top: who.coat, bottom: who.coat.scaled(0.72), seed: 323)
            fill(ctx, face, who.skin)
            fillCircle(ctx, P(head.x + headR * 0.52, head.y + headR * 0.08), headR * 0.13, RGBA(0x14101A))
            fillEllipse(ctx, R(head.x + headR * 0.3, head.y - headR * 0.44, headR * 0.5, headR * 0.3), RGBA(0xE0605A, 0.35))
            // what is on top
            let cap = CGMutablePath()
            cap.addArc(center: P(head.x - headR * 0.06, head.y + headR * 0.22), radius: headR * 1.1, startAngle: -0.05, endAngle: .pi + 0.05, clockwise: false)
            cap.closeSubpath()
            switch who.style {
            case 0:
                fill(ctx, cap, who.hat)
                fillRound(ctx, R(head.x - headR * 1.2, head.y + headR * 0.1, headR * 2.3, headR * 0.42), headR * 0.2, who.hat.mix(.white, 0.35))
                fillCircle(ctx, P(head.x - headR * 0.06, head.y + headR * 1.5), headR * 0.36, who.hat.mix(.white, 0.5))
            case 1:
                fill(ctx, QuackArt.smooth([P(head.x - headR * 1.1, head.y + headR * 0.4), P(head.x - headR * 0.8, head.y + headR * 1.1), P(head.x + headR * 0.4, head.y + headR * 1.2), P(head.x + headR * 1.6, head.y + headR * 0.46), P(head.x + headR * 0.8, head.y + headR * 0.34)]), RGBA(0x7A6648))
            case 2:
                fill(ctx, QuackArt.smooth([P(head.x - headR * 1.15, head.y - headR * 0.1), P(head.x - headR * 0.9, head.y + headR * 0.85), P(head.x + headR * 0.1, head.y + headR * 1.18), P(head.x + headR * 0.9, head.y + headR * 0.62), P(head.x, head.y + headR * 0.5)]), who.hair)
            default:
                fill(ctx, QuackArt.smooth([P(head.x - headR * 1.0, head.y - headR * 1.1), P(head.x - headR * 1.35, head.y + headR * 0.3), P(head.x - headR * 0.5, head.y + headR * 1.25), P(head.x + headR * 0.6, head.y + headR * 1.05), P(head.x + headR * 0.3, head.y + headR * 0.4), P(head.x - headR * 0.1, head.y - headR * 0.8)]), who.coat.scaled(0.88))
            }
            // scarf, and the near arm
            fillRound(ctx, R(-h * 0.085, h * (child ? 0.625 : 0.71), h * 0.19, h * 0.065), h * 0.03, who.scarf)
            fillPoly(ctx, [P(-h * 0.07, h * 0.7), P(-h * 0.02, h * 0.68), P(-h * 0.24, h * 0.56), P(-h * 0.28, h * 0.62)], who.scarf.scaled(0.86))
            ctx.setLineCap(.round)
            let shoulder = P(0, h * 0.64), hand = who.umbrella ? P(h * 0.12, h * 0.56) : (who.reach ?? P(h * 0.17, h * 0.47))
            let elbow = P((shoulder.x + hand.x) / 2 - h * 0.03, (shoulder.y + hand.y) / 2 - h * 0.04)
            strokeLine(ctx, [shoulder, elbow, hand], who.coat.scaled(0.5), h * 0.1)
            strokeLine(ctx, [shoulder, elbow, hand], who.coat.scaled(0.9), h * 0.078)
            ctx.setLineCap(.butt)
            fillCircle(ctx, hand, h * 0.042, who.skin)
        }
        upper.addSublayer(p.layer(at: .zero))
        QuackPose.loop(upper, "transform.translation.y", [0, h * 0.022, 0], period: period / 2, phase: phase * 2)
        group.addSublayer(upper)
        return group
    }

    // MARK: - Passers-by

    private static func pace(_ leftward: Bool, _ slow: CGFloat, _ quick: CGFloat) -> CGFloat { leftward ? slow : max(25, quick) }

    /// A raccoon on its hind legs with an apple it has come by somehow.
    static func raccoon(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let scale = scene.pixelScale * Layout.nearZoom, leftward = scene.rng.chance(0.5)
        let v = pace(leftward, 17, 30), period = CFTimeInterval(15 / v)
        let W: CGFloat = 40, group = plainLayer(), all = plainLayer()
        let fur = RGBA(0x8C8890), dark = RGBA(0x4A464E), pale = RGBA(0xE8E2DA)
        let tail = part("raccoon-tail", R(-17, -3, 19, 13), scale) { ctx in
            let t = QuackArt.smooth([P(0.5, -2), P(-6, -2), P(-12, 1.4), P(-15.4, 6.6), P(-13, 8.6), P(-8.6, 5), P(-3, 2.8), P(0.5, 2)])
            QuackArt.outline(ctx, [t], width: 0.45)
            QuackArt.cloth(ctx, [t], box: R(-16, -2, 17, 11), top: fur, bottom: dark.mix(fur, 0.4), seed: 331) {
                for k in 0..<4 { strokeLine(ctx, [P(-3.4 - CGFloat(k) * 3.4, -4 + CGFloat(k) * 1.8), P(-3.0 - CGFloat(k) * 2.8, 4 + CGFloat(k) * 1.8)], RGBA(0x35313A), 1.5) }
            }
        }.layer(at: P(-4.6, 6))
        QuackPose.loop(tail, "transform.rotation.z", [-0.12, 0.16, -0.12], period: period)
        group.addSublayer(tail)
        legs("raccoon", hip: P(0, 6), apart: 2, width: 3.4, color: dark, boot: RGBA(0x35313A), foot: 1.6, period: period, phase: 0, swing: 0.5, scale: scale, into: group)
        let body = part("raccoon", R(-9, 2, 24, 26), scale) { ctx in
            let trunk = QuackArt.smooth([P(-6.4, 6), P(-6.6, 11), P(-3.8, 16.6), P(3.4, 16.8), P(6.4, 11), P(5.8, 5.4), P(0, 3.6)])
            let head = QuackArt.smooth([P(-5.4, 17), P(-5, 22), P(0, 24.2), P(5.4, 22.6), P(8.6, 19.4), P(10.8, 17.4), P(8.6, 15.8), P(2, 14.8), P(-3.4, 15.2)])
            let e1 = QuackArt.ellipse(P(-3.4, 23.4), 1.8, 2), e2 = QuackArt.ellipse(P(3, 24.2), 1.8, 2)
            let pad = P(8.6, 11.2)
            QuackArt.outline(ctx, [trunk, e1, e2, head, QuackArt.ellipse(pad, 3.4, 3.2)], width: 0.5)
            QuackArt.cloth(ctx, [trunk], box: R(-7, 3.4, 14, 13.6), top: fur, bottom: dark, seed: 332)
            fill(ctx, QuackArt.ellipse(P(2.6, 9.4), 3, 4.6), fur.mix(pale, 0.45))
            QuackArt.cloth(ctx, [e1, e2], box: R(-6, 21, 11, 6), top: fur, bottom: dark, seed: 333)
            QuackArt.cloth(ctx, [head], box: R(-5.6, 14.6, 16.6, 9.8), top: fur, bottom: fur.scaled(0.8), seed: 334) {
                fillEllipse(ctx, R(1.4, 19.6, 7, 3.4), pale)
                fillEllipse(ctx, R(0.4, 17.1, 7.4, 3.9), RGBA(0x2A262E))
                fillEllipse(ctx, R(5, 14.8, 6.4, 3.2), pale)
            }
            fillCircle(ctx, P(4.6, 19.2), 0.95, .white)
            fillCircle(ctx, P(4.9, 19.2), 0.6, RGBA(0x0B0C14))
            fillCircle(ctx, P(10.6, 17.5), 0.85, RGBA(0x14101A))
            FallArt.apple(ctx, pad, 3.2, RGBA(0xD02A2C), lit: FallArt.plain)
            ctx.setLineCap(.round)
            for y: CGFloat in [13.4, 10.4] {
                strokeLine(ctx, [P(0.6, y), P(4.4, y - 2), P(7.4, y - 1.8)], QuackArt.ink, 2.9)
                strokeLine(ctx, [P(0.6, y), P(4.4, y - 2), P(7.4, y - 1.8)], dark, 2)
            }
            ctx.setLineCap(.butt)
        }.layer(at: .zero)
        group.addSublayer(body)
        QuackPose.loop(group, "transform.rotation.z", [-0.05, 0.05, -0.05], period: period)
        group.position = P(W * 0.48, 0)
        all.addSublayer(group)
        return scene.cross(facing(all, leftward: leftward, width: W), width: W, at: t, pace: v, leftward: leftward)
    }

    /// Late for something, with a nut nearly as big as it is.
    static func squirrelDash(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let scale = scene.pixelScale * Layout.nearZoom, leftward = scene.rng.chance(0.6), W: CGFloat = 54
        let run = dashing(nut: 4.6, coat: scene.rng.int(0, 9), scale: scale), all = plainLayer()
        run.position = P(26, 0)
        all.addSublayer(run)
        return scene.cross(facing(all, leftward: leftward, width: W), width: W, at: t, pace: 74, leftward: leftward)
    }

    /// Somebody in a scarf, with a long low dog in a tartan coat going on ahead.
    static func dogWalker(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let scale = scene.pixelScale * Layout.nearZoom, leftward = scene.rng.chance(0.65)
        let v = pace(leftward, 15, 27), W: CGFloat = 78, all = plainLayer()
        var who = Person.somebody(34, &scene.rng)
        who.umbrella = Env.raining
        who.reach = P(8.6, 16)
        let period = CFTimeInterval(24 / v)
        let man = walking(who, period: period, phase: 0, scale: scale)
        man.position = P(20, 0)
        // the lead
        let hand = who.umbrella ? P(4, 19) : P(8.6, 16)
        all.addSublayer(part("lead-\(who.umbrella)", R(0, 0, 40, 24), scale) { ctx in
            let p = CGMutablePath()
            p.move(to: hand)
            p.addQuadCurve(to: P(36, 10), control: P(20, 7))
            ctx.addPath(p)
            ctx.setStrokeColor(RGBA(0x8A2420).cg)
            ctx.setLineWidth(0.75)
            ctx.strokePath()
        }.layer(at: P(20, 0)))
        all.addSublayer(man)
        let dog = plainLayer(), coat = scene.rng.pick([RGBA(0x8A4A22), RGBA(0x3A2A26), RGBA(0xC07A3A)]), quick = CFTimeInterval(7.4 / v)
        for x: CGFloat in [-8.4, 6.6] {
            legs("dog-\(Int(coat.r * 99))", hip: P(x, 4.4), apart: 0.8, width: 1.9, color: coat.scaled(0.8), boot: coat.scaled(0.7), foot: 0.8, period: quick, phase: x > 0 ? 0.25 : 0, swing: 0.5, scale: scale, into: dog)
        }
        let wag = part("dog-tail-\(Int(coat.r * 99))", R(-9, -1.5, 10, 7), scale) { ctx in
            ctx.setLineCap(.round)
            for (c, w) in [(QuackArt.ink, CGFloat(2)), (coat, 1.2)] { strokeLine(ctx, [P(0, 0), P(-4, 1.6), P(-7.4, 4.4)], c, w) }
        }.layer(at: P(-11, 7.6))
        QuackPose.loop(wag, "transform.rotation.z", [-0.25, 0.3, -0.25], period: 0.34)
        dog.addSublayer(wag)
        dog.addSublayer(part("dog-\(Int(coat.r * 99))", R(-13, 1, 33, 17), scale) { ctx in
            let body = QuackArt.smooth([P(-11.4, 4.6), P(-11.6, 8.6), P(-6, 9.6), P(4, 9.2), P(9, 10.2), P(10.4, 6), P(7.4, 3.2), P(-6, 3.2)])
            let head = QuackArt.smooth([P(7, 8.4), P(7.4, 13), P(10.8, 14.8), P(13.6, 13.4), P(18.2, 11.4), P(18, 9.8), P(13, 9), P(10, 7.4)])
            let ear = QuackArt.smooth([P(8.4, 13.8), P(6, 11.4), P(6.4, 7.8), P(8.8, 7.6), P(10.2, 11.6)])
            QuackArt.outline(ctx, [body, head, ear], width: 0.45)
            QuackArt.cloth(ctx, [body, head], box: R(-12, 3, 31, 12), top: coat.mix(.white, 0.12), bottom: coat.scaled(0.75), seed: 341)
            fill(ctx, ear, coat.scaled(0.66))
            let jacket = [P(-7.4, 10.2), P(5, 10.2), P(5.4, 4.4), P(-7.6, 4.4)]
            clipped(ctx, to: jacket) {
                ctx.addPath(body)
                ctx.clip()
                fillRect(ctx, R(-8, 3, 15, 8), who.scarf)
                for k in 0..<5 { fillRect(ctx, R(-7.4 + CGFloat(k) * 2.8, 3, 1, 8), who.coat.with(0.6)) }
                for k in 0..<3 { fillRect(ctx, R(-8, 4 + CGFloat(k) * 2.2, 15, 0.8), who.coat.with(0.6)) }
            }
            fillCircle(ctx, P(12, 12.6), 0.65, RGBA(0x0B0C14))
            fillCircle(ctx, P(18, 11), 0.85, RGBA(0x14101A))
            strokeLine(ctx, [P(8, 8.4), P(10.2, 9.6)], RGBA(0xC8242A), 1.2)
        }.layer(at: .zero))
        dog.position = P(53, 0)
        QuackPose.loop(dog, "transform.translation.y", [0, 0.7, 0], period: quick)
        all.addSublayer(dog)
        return scene.cross(facing(all, leftward: leftward, width: W), width: W, at: t, pace: v, leftward: leftward)
    }

    /// The daycare out for its walk, everybody holding on to the rope.
    static func schoolWalk(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let scale = scene.pixelScale * Layout.nearZoom, leftward = scene.rng.chance(0.65)
        let v = pace(leftward, 12, 25), n = scene.rng.int(4, 5), step: CGFloat = 16
        let W = 34 + CGFloat(n) * step, all = plainLayer()
        let brights = [RGBA(0xE0402E), RGBA(0xF4B92E), RGBA(0x2F86C0), RGBA(0x4A9A4E), RGBA(0xE86A9A), RGBA(0xF08422)]
        let start = scene.rng.int(0, 5)
        for i in 0..<n {
            var c = Person.somebody(scene.rng.pick([19, 20, 21]), &scene.rng)
            c.coat = brights[(start + i) % brights.count]
            c.pack = brights[(start + i + 2) % brights.count]
            c.style = [0, 3, 0, 2][i % 4]
            c.reach = P(5, 8.6)
            let l = walking(c, period: CFTimeInterval(14 / v), phase: scene.rng.unit(), scale: scale)
            l.position = P(12 + CGFloat(i) * step, 0)
            all.addSublayer(l)
        }
        var lead = Person.somebody(34, &scene.rng)
        lead.style = 2
        lead.reach = P(-6.4, 13)
        let l = walking(lead, period: CFTimeInterval(24 / v), phase: 0.2, scale: scale)
        l.position = P(W - 16, 0)
        all.addSublayer(l)
        all.addSublayer(part("rope-\(n)", R(0, 0, W, 16), scale) { ctx in
            var pts: [CGPoint] = []
            for i in 0..<n {
                pts.append(P(17 + CGFloat(i) * step, 8.6))
                if i < n - 1 { pts.append(P(17 + (CGFloat(i) + 0.5) * step, 7.4)) }
            }
            pts.append(P(W - 22.4, 13))
            strokeLine(ctx, pts, RGBA(0x5A3A12), 1.3)
            strokeLine(ctx, pts, RGBA(0xF4DC8A), 0.7)
        }.layer(at: .zero))
        return scene.cross(facing(all, leftward: leftward, width: W), width: W, at: t, pace: v, leftward: leftward)
    }

    private static var turn: Int?
    static func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        let n = (turn ?? scene.rng.int(0, 3)) + 1                    // they take turns, whoever is first
        turn = n
        let day = Env.daypart == .day && !Env.raining
        switch n % 4 {
        case 0: return day ? schoolWalk(scene, at: t) : raccoon(scene, at: t)
        case 1: return dogWalker(scene, at: t)
        case 2: return Env.isNight ? raccoon(scene, at: t) : squirrelDash(scene, at: t)
        default: return day && scene.rng.chance(0.4) ? dogWalker(scene, at: t) : raccoon(scene, at: t)
        }
    }

    // MARK: - Geese

    /// One goose flying right, its wings going. Hinge in the middle of its back.
    private static func goose(_ scale: CGFloat, period: CFTimeInterval, phase: CGFloat) -> CALayer {
        // at night they are a shade lighter than the sky, or nobody would see them but for the moon
        let lit: (UInt32) -> RGBA = { Env.isNight ? RGBA($0).mix(RGBA(0x8A94BC), 0.45).scaled(0.8) : Light.daylit($0) }
        func piece(_ name: String, _ box: CGRect, _ draw: @escaping (CGContext) -> Void) -> QuackArt.Part {
            let bmp = ArtCache.bitmap("fall-goose-\(name)-\(Int(scale * 100))") {
                makeBitmap(box.width, box.height, scale: scale, tone: Light.near) { ctx in
                    ctx.translateBy(x: -box.minX, y: -box.minY)
                    draw(ctx)
                }
            }
            return QuackArt.Part(bmp: bmp, origin: P(-box.minX, -box.minY))
        }
        func wing(_ near: Bool) -> QuackArt.Part {
            piece(near ? "near" : "far", R(-17, -2, 24, 27)) { ctx in
                let w = QuackArt.smooth([P(6, -0.6), P(4.6, 6), P(-1, 15), P(-9, 22.6), P(-14.6, 24), P(-12.6, 17), P(-9.4, 9), P(-7, 0)])
                fill(ctx, w, lit(near ? 0x8A7260 : 0x5E4E44))
                for k in 0..<4 {
                    let t = CGFloat(k) / 4
                    strokeLine(ctx, [P(-6 - t * 2, 2 + t * 8), P(-12.6 - t * 1.6, 12 + t * 11)], lit(0x3A302C).with(0.6), 0.8)
                }
                strokeLine(ctx, [P(5.4, 1), P(4, 6.4), P(-1, 15), P(-8, 21.6)], lit(near ? 0xB49C86 : 0x7A685A), 1.1)
            }
        }
        let g = plainLayer(), body = plainLayer()
        func add(_ near: Bool) {
            let l = wing(near).layer(at: P(near ? 1 : 3, 1.4))
            QuackPose.loop(l, "transform.scale.y", near ? [1, -0.72, 1] : [0.9, -0.62, 0.9], period: period, phase: phase)
            body.addSublayer(l)
        }
        add(false)
        body.addSublayer(piece("body", R(-22, -8, 52, 15)) { ctx in
            let trunk = QuackArt.smooth([P(-16, 0.6), P(-9, 4), P(2, 4.6), P(10, 2.6), P(12, 0.4), P(8, -3.6), P(-2, -5.4), P(-10, -3.6)])
            fill(ctx, QuackArt.smooth([P(-14, 2), P(-21, 2.4), P(-21, -0.4), P(-13, -2)]), lit(0x1E1C22))
            fill(ctx, trunk, lit(0x8E7A68))
            fill(ctx, QuackArt.smooth([P(-15, -0.4), P(-8, -1.6), P(-4, -4.6), P(-10, -4)]), lit(0xF4F0EA))
            fill(ctx, QuackArt.smooth([P(4, -4.2), P(11.6, -0.6), P(10, 2.2), P(5, 0.6)]), lit(0xD8CCBC))
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(10, 0.8), P(16, 1.8), P(21, 2.6)], lit(0x17161C), 3.4)
            ctx.setLineCap(.butt)
            fill(ctx, QuackArt.ellipse(P(23, 3), 2.9, 2.2, rot: 0.1), lit(0x17161C))
            fill(ctx, QuackArt.ellipse(P(21.8, 2.1), 1.3, 1.7, rot: 0.3), lit(0xF6F4F0))
            fillPoly(ctx, [P(25, 3.9), P(29.4, 2.3), P(25, 1.8)], lit(0x17161C))
        }.layer(at: .zero))
        add(true)
        QuackPose.loop(body, "transform.translation.y", [-1.6, 1.6, -1.6], period: period, phase: phase + 0.1)
        g.addSublayer(body)
        return g
    }

    /// Canada geese on their way south, in a V, with one behind who had to stop for something. They pass in front of the moon if there is one.
    @discardableResult
    static func geese(_ scene: TorontoScene, at t: CFTimeInterval, count wanted: Int? = nil) -> CFTimeInterval {
        var r = scene.rng.fork()
        let size = r.range(0.84, 1.06), n = wanted ?? r.int(9, 13), leftward = r.chance(0.5)
        let gapX: CGFloat = 41 * size, rise: CGFloat = 15 * size
        let half = CGFloat(n / 2), late: CGFloat = 130 * size
        let W = half * gapX + late + 70 * size, mid = half * rise * 0.8 + 30
        let flock = plainLayer()
        for i in 0..<n {
            let back = CGFloat((i + 1) / 2), up = i % 2 == 0
            let g = goose(scene.pixelScale * size, period: CFTimeInterval(r.range(0.66, 0.78)), phase: back * 0.16 + r.range(0, 0.1))
            g.transform = CATransform3DMakeScale(size, size, 1)
            g.position = P(W - 34 * size - back * gapX + r.range(-4, 4), mid + (up ? back * rise : -back * rise * 0.72) + r.range(-3, 3))
            flock.addSublayer(g)
        }
        let straggler = goose(scene.pixelScale * size, period: 0.46, phase: 0)
        straggler.transform = CATransform3DMakeScale(size, size, 1)
        straggler.position = P(26 * size, mid - 20)
        QuackPose.loop(straggler, "transform.translation.x", [0, 26, 0], period: 5.2)
        flock.addSublayer(straggler)
        // level with the moon (or the sun) as the leader gets to it
        let orb = scene.moonPos, tilt = r.range(-26, 60)
        let along = max(0.1, min(0.9, leftward ? (scene.wu - orb.x) / scene.wu : orb.x / scene.wu))
        let meet = max(742, min(900, orb.y)) - mid
        return scene.fly(facing(flock, leftward: leftward, width: W), width: W, at: t, from: meet - tilt * along, to: meet + tilt * (1 - along), speed: r.range(66, 84), leftward: leftward, bob: 5, bobPeriod: 6)
    }
}
