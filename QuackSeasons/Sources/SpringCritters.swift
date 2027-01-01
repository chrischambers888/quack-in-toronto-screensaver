import AppKit
import QuartzCore

/// Everybody who is out and about now that it is warmer. Each is drawn facing right, standing on the origin, as a few layers
/// that already move by themselves, and comes at its proper size beside Quack (who is about 23 tall on the street).
enum SpringCritters {

    typealias Part = QuackArt.Part
    static let ink = QuackArt.ink

    /// A part drawn once and shared.
    static func part(_ name: String, _ box: CGRect, _ scale: CGFloat, _ draw: @escaping (CGContext) -> Void) -> Part {
        Part(bmp: ArtCache.bitmap("spring-\(name)-\(Int(scale * 100))") { QuackArt.part(box, scale: scale, draw).bmp }, origin: P(-box.minX, -box.minY))
    }

    /// Fur or feathers: an outline, a soft gradient, light from the upper left.
    static func coat(_ ctx: CGContext, _ paths: [CGPath], box: CGRect, top: RGBA, bottom: RGBA, edge: CGFloat = 0.4, extra: (() -> Void)? = nil) {
        if edge > 0 { QuackArt.outline(ctx, paths, width: edge) }
        ctx.saveGState()
        for p in paths { ctx.addPath(p) }
        ctx.clip()
        ctx.drawLinearGradient(makeGradient([(0, bottom), (0.6, top.mix(bottom, 0.25)), (1, top)]), start: P(0, box.minY), end: P(0, box.maxY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        drawGlow(ctx, at: P(box.minX + box.width * 0.3, box.maxY - box.height * 0.2), radius: box.width * 0.5, color: .white, alpha: 0.16, additive: false)
        extra?()
        ctx.restoreGState()
    }

    static func fill(_ ctx: CGContext, _ p: CGPath, _ c: RGBA) {
        ctx.addPath(p)
        ctx.setFillColor(c.cg)
        ctx.fillPath()
    }

    static func eye(_ ctx: CGContext, _ c: CGPoint, _ q: CGFloat) {
        fillCircle(ctx, c, q, RGBA(0x0B0C14))
        fillCircle(ctx, P(c.x - q * 0.3, c.y + q * 0.35), q * 0.34, RGBA(0xFFFFFF, 0.9))
    }

    private static func group(_ size: CGFloat) -> CALayer {
        let l = plainLayer()
        if size != 1 { l.transform = CATransform3DMakeScale(size, size, 1) }
        return l
    }

    /// Two feet going and a body that rocks over them.
    private static func waddler(trunk: Part, foot: Part, feet: [CGPoint], stride: CGFloat, rock: CGFloat, period: CFTimeInterval, phase: CGFloat, walking: Bool) -> CALayer {
        let all = plainLayer()
        for (i, at) in feet.enumerated() {
            let f = foot.layer(at: at)
            if walking {
                let ph = phase + (i == 0 ? 0.5 : 0)
                QuackPose.loop(f, "transform.translation.x", [-stride, stride, -stride], period: period, phase: ph, ease: false)
                QuackPose.loop(f, "transform.translation.y", [0, stride * 0.6, 0, 0, 0], period: period, phase: ph)
            }
            all.addSublayer(f)
        }
        let body = trunk.layer(at: .zero)
        if walking {
            QuackPose.loop(body, "transform.rotation.z", [-rock, rock, -rock], period: period, phase: phase)
            QuackPose.loop(body, "transform.translation.y", [0, rock * 6, 0, rock * 6, 0], period: period, phase: phase)
        } else {
            QuackPose.loop(body, "transform.scale.y", [1, 1.03, 1], period: 2.4, phase: phase)
        }
        all.addSublayer(body)
        return all
    }

    // MARK: Ducks

    enum Chick { case duckling, gosling }

    /// About 8 tall.
    static func chick(_ kind: Chick = .duckling, size: CGFloat = 1, scale: CGFloat, walking: Bool = true, afloat: Bool = false, period: CFTimeInterval = 0.4, phase: CGFloat = 0) -> CALayer {
        let s = scale * size, goose = kind == .gosling, low: CGFloat = afloat ? 2.8 : 0.4
        let trunk = part((goose ? "gosling" : "duckling") + (afloat ? "afloat" : ""), R(-6, low, 13.5, 11 - low), s) { ctx in
            let body = QuackArt.smooth([P(-5.2, 5.4), P(-3.4, 2.4), P(0.6, 1.2), P(3.6, 2.6), P(4, 5), P(1.6, 6.4), P(-2.4, 5.8)])
            let head = QuackArt.ellipse(P(2.6, 7.6), 2.4, 2.25), bill = QuackArt.smooth([P(4.5, 8), P(6.8, 7.3), P(6.6, 6.5), P(4.4, 6.6)])
            QuackArt.outline(ctx, [bill, body, head], width: 0.34)
            fill(ctx, bill, goose ? RGBA(0x3A3A40) : RGBA(0xE88A34))
            coat(ctx, [body, head], box: R(-5.2, 1.2, 10, 8.8), top: goose ? RGBA(0xE6D868) : RGBA(0xFCE25A), bottom: goose ? RGBA(0xB8AC58) : RGBA(0xE8B838), edge: 0) {
                let brown = goose ? RGBA(0x7A7448, 0.75) : RGBA(0x8A6430, 0.72)
                fill(ctx, QuackArt.ellipse(P(-1.6, 6.4), 3.8, 1.9, rot: 0.1), brown)                // a brown back and a brown cap
                fill(ctx, QuackArt.ellipse(P(2, 9.5), 2.1, 1), brown)
                if !goose { QuackArt.crease(ctx, [P(0.6, 8), P(2.4, 7.9), P(4.6, 7.5)], brown, 0.45) }
            }
            QuackArt.crease(ctx, [P(-2.8, 4.6), P(-1, 3.4), P(1, 3.8), P(0.8, 5)], ink.with(0.55), 0.32)     // a stub of a wing
            eye(ctx, P(3.4, 8), 0.5)
        }
        if afloat {
            let all = group(size), b = trunk.layer(at: P(0, -low))
            QuackPose.loop(b, "transform.rotation.z", [-0.07, 0.07, -0.07], period: 1.1, phase: phase)
            all.addSublayer(b)
            return all
        }
        let foot = part(goose ? "goslingfoot" : "ducklingfoot", R(-1.5, -2, 4.4, 2.8), s) { ctx in webbed(ctx, 1, goose ? RGBA(0x4A4A50) : RGBA(0xF0943A)) }
        let all = group(size)
        all.addSublayer(waddler(trunk: trunk, foot: foot, feet: [P(-0.6, 1.9), P(0.9, 1.7)], stride: 0.8, rock: 0.11, period: period, phase: phase, walking: walking))
        return all
    }

    private static func webbed(_ ctx: CGContext, _ q: CGFloat, _ c: RGBA) {
        let f = QuackArt.smooth([P(-0.3 * q, 0.5 * q), P(-0.6 * q, -1.2 * q), P(0.6 * q, -1.7 * q), P(2.3 * q, -1.5 * q), P(1.2 * q, -0.9 * q), P(0.4 * q, 0.5 * q)])
        QuackArt.outline(ctx, [f], width: 0.26)
        fill(ctx, f, c)
    }

    /// Somebody's mother: a mallard, about 16 tall.
    static func mallard(size: CGFloat = 1, scale: CGFloat, walking: Bool = true, drake: Bool = false, afloat: Bool = false, phase: CGFloat = 0) -> CALayer {
        let s = scale * size, low: CGFloat = afloat ? 4.6 : 1           // on the water, the picture stops at the water line
        let trunk = part((drake ? "drake" : "mallard") + (afloat ? "afloat" : ""), R(-14, low, 30, 18.5 - low), s) { ctx in
            let body = QuackArt.smooth([P(-13, 10.2), P(-10, 6.2), P(-4, 2.8), P(3, 2.8), P(7.6, 5.6), P(8, 9), P(4, 10.6), P(-3, 10.2), P(-9, 9.6)])
            let neck = QuackArt.smooth([P(3, 9), P(5.4, 13), P(5.6, 16.4), P(8.6, 17.6), P(11, 15.8), P(10.6, 13.4), P(9, 11), P(8, 7.4), P(5, 6.4)])
            let bill = QuackArt.smooth([P(10.4, 15.8), P(13, 14.4), P(15, 14), P(14.6, 13), P(12, 12.8), P(10.2, 13.4)])
            QuackArt.outline(ctx, [bill, body, neck], width: 0.42)
            fill(ctx, bill, drake ? RGBA(0xE8C440) : RGBA(0xE08A38))
            coat(ctx, [body], box: R(-13, 2.8, 21, 8), top: drake ? RGBA(0xC4C0BC) : RGBA(0xB08458), bottom: drake ? RGBA(0x8C8884) : RGBA(0x7A5636), edge: 0) {
                if drake { fill(ctx, QuackArt.ellipse(P(6, 7.6), 4.2, 4.4), RGBA(0x6E3A26)); fill(ctx, QuackArt.ellipse(P(-12, 9), 3, 2), RGBA(0x1C1C24)) }
                else { for i in 0..<44 { fillCircle(ctx, P(-12 + 20 * hash01(i, 3), 3 + 7 * hash01(i, 4)), 0.45, RGBA(0x4A3220, 0.5)) } }
            }
            coat(ctx, [neck], box: R(3, 6.4, 8, 11), top: drake ? RGBA(0x2E8A5A) : RGBA(0xB88E60), bottom: drake ? RGBA(0x145A3C) : RGBA(0x96704A), edge: 0) {
                if drake { QuackArt.crease(ctx, [P(3, 9.6), P(6, 9), P(9.4, 10.2)], RGBA(0xF4F2EC), 0.9) }
                else { fill(ctx, QuackArt.ellipse(P(7.6, 17.2), 3.2, 1.1), RGBA(0x5A3E26)); QuackArt.crease(ctx, [P(5, 15), P(8, 15.2), P(11, 15)], RGBA(0x5A3E26), 0.5) }
            }
            let wing = QuackArt.smooth([P(-11, 9.4), P(-5, 5.2), P(1.6, 5), P(4.4, 7.6), P(2, 9.8), P(-4, 9.8)])
            coat(ctx, [wing], box: R(-11, 5, 15, 5), top: drake ? RGBA(0xA8A09A) : RGBA(0x9A7048), bottom: drake ? RGBA(0x787069) : RGBA(0x684628), edge: 0.3) {
                fill(ctx, QuackArt.smooth([P(-6.6, 7.2), P(-3, 5.4), P(-1.4, 6.2), P(-5, 8.2)]), RGBA(0xF4F4F4))
                fill(ctx, QuackArt.smooth([P(-6, 7.2), P(-3.1, 5.8), P(-2, 6.3), P(-4.9, 7.8)]), RGBA(0x3A5ACC))
            }
            eye(ctx, P(8.8, 15.5), 0.62)
        }
        if afloat {
            let all = group(size), b = trunk.layer(at: P(0, -low))
            QuackPose.loop(b, "transform.rotation.z", [-0.03, 0.03, -0.03], period: 2.2, phase: phase)
            all.addSublayer(b)
            return all
        }
        let foot = part("mallardfoot", R(-2.5, -3, 7, 4.4), s) { ctx in webbed(ctx, 1.5, RGBA(0xE88A34)) }
        let all = group(size)
        all.addSublayer(waddler(trunk: trunk, foot: foot, feet: [P(-1.4, 3), P(1.6, 2.7)], stride: 1.5, rock: 0.07, period: 0.56, phase: phase, walking: walking))
        return all
    }

    // MARK: Birds

    enum RobinDoing { case tugging, singing, bathing, sitting }

    /// An American robin, about 12 tall. If it is tugging, there is a worm.
    static func robin(_ doing: RobinDoing, size: CGFloat = 1, scale: CGFloat, phase: CGFloat = 0) -> CALayer {
        let s = scale * size, all = group(size)
        let trunk = part("robin\(doing == .singing ? "s" : "")", R(-11, 0, 22, 15), s) { ctx in
            let tail = QuackArt.smooth([P(-5, 6), P(-10.2, 4.2), P(-9.8, 2.8), P(-4.4, 3.6)])
            let body = QuackArt.smooth([P(-6, 5.6), P(-3.4, 2.4), P(1.2, 1.6), P(4.8, 3.8), P(5.4, 7.4), P(3.4, 9.2), P(-1.4, 8.4)])
            let head = QuackArt.ellipse(P(4, 10.2), 2.9, 2.7)
            let open = doing == .singing
            let upper = QuackArt.smooth([P(6.2, 11), P(9.6, open ? 11.8 : 10), P(6.4, 10)]), lower = QuackArt.smooth([P(6.2, 10.2), P(9, open ? 9 : 9.6), P(6, 9)])
            QuackArt.outline(ctx, [tail, body, head, upper, lower], width: 0.36)
            fill(ctx, tail, RGBA(0x3A3A42))
            fill(ctx, lower, RGBA(0xD89A28))
            fill(ctx, upper, RGBA(0xF2BE3A))
            coat(ctx, [body], box: R(-6, 1.6, 12, 8), top: RGBA(0xE8703A), bottom: RGBA(0xC04E22), edge: 0) { fillEllipse(ctx, R(-5, -0.2, 5.4, 4), RGBA(0xF2EAE0)) }
            coat(ctx, [head], box: R(1, 7.4, 6, 5.6), top: RGBA(0x4A4A54), bottom: RGBA(0x2E2E38), edge: 0)
            coat(ctx, [QuackArt.smooth([P(-7.4, 5), P(-3, 4), P(1.4, 4.6), P(2.6, 7.4), P(0.6, 9.6), P(-3, 8)])], box: R(-7.4, 4, 10, 5.6), top: RGBA(0x6E6A70), bottom: RGBA(0x4A464E), edge: 0.24)
            fillCircle(ctx, P(4.9, 10.8), 0.92, RGBA(0xF4F2EC))
            eye(ctx, P(5, 10.8), 0.62)
        }
        let body = trunk.layer(at: .zero)
        if doing != .sitting {
            let legs = part("robinlegs", R(-3, -0.6, 7, 4), s) { ctx in
                ctx.setLineCap(.round)
                for x: CGFloat in [-0.4, 1.8] { strokeLine(ctx, [P(x, 3), P(x + 0.3, 0.4), P(x + 1.8, 0.1)], RGBA(0xA8782E), 0.55) }
            }
            all.addSublayer(legs.layer(at: .zero))
        }
        switch doing {
        case .tugging:
            let worm = part("worm", R(-7, -0.5, 9, 11), s) { ctx in
                let path = [P(0, 0), P(0.5, 3), P(-1.4, 5.6), P(-2.6, 8.6)]
                QuackArt.crease(ctx, path, ink, 1.7)
                QuackArt.crease(ctx, path, RGBA(0xE08A90), 1.05)
            }.layer(at: P(11.6, 0.2))
            // it leans back, the worm stretches, and now and then the worm wins
            let pull: [CGFloat] = [0, 0.2, 0.16, 0.26, 0.2, 0.34, 0.1, 0]
            QuackPose.loop(body, "transform.rotation.z", pull, period: 3.4, phase: phase)
            QuackPose.loop(worm, "transform.rotation.z", pull.map { $0 * 0.9 }, period: 3.4, phase: phase)
            QuackPose.loop(worm, "transform.scale.y", pull.map { 1 + $0 * 0.7 }, period: 3.4, phase: phase)
            all.addSublayer(worm)
        case .singing:
            QuackPose.loop(body, "transform.rotation.z", [0.05, 0.28, 0.22, 0.3, 0.05, 0.05], period: 2.8, phase: phase)
        case .bathing:
            QuackPose.loop(body, "transform.rotation.z", [0, -0.35, 0.1, -0.3, 0.08, 0, 0, 0, 0], period: 3.6, phase: phase)
            QuackPose.loop(body, "transform.translation.y", [-1.6, -2.6, -1.4, -2.6, -1.6, -1.6, -1.6, -1.6, -1.6], period: 3.6, phase: phase)
        case .sitting:
            QuackPose.loop(body, "transform.rotation.z", [0, 0, 0.12, 0.12, 0, 0], period: 7, phase: phase)
        }
        all.addSublayer(body)
        return all
    }

    /// A Canada goose, about 32 tall and entirely sure of itself.
    static func goose(size: CGFloat = 1, scale: CGFloat, walking: Bool = false, phase: CGFloat = 0) -> CALayer {
        let s = scale * size, all = group(size)
        let trunk = part("goose", R(-22, 2, 38, 18), s) { ctx in
            let body = QuackArt.smooth([P(-20.6, 12.4), P(-15, 7.4), P(-6, 3.6), P(4, 4), P(10.6, 8), P(11.4, 13), P(6, 16), P(-4, 15.6), P(-13, 14)])
            QuackArt.outline(ctx, [body], width: 0.5)
            coat(ctx, [body], box: R(-20, 3.6, 31, 12.4), top: RGBA(0xA89478), bottom: RGBA(0xD8CCB8), edge: 0) {
                fill(ctx, QuackArt.ellipse(P(-16, 7.4), 6.6, 3.8), RGBA(0xF6F2EA))
                fill(ctx, QuackArt.ellipse(P(-20, 12), 5, 2.4, rot: -0.3), RGBA(0x24242C))
            }
            let wing = QuackArt.smooth([P(-18.6, 12.8), P(-9, 7), P(3, 6.6), P(7.4, 11), P(3, 15), P(-7, 15)])
            coat(ctx, [wing], box: R(-18, 6.6, 26, 9), top: RGBA(0x8E7658), bottom: RGBA(0x6A543C), edge: 0.34) {
                for i in 0..<6 { QuackArt.crease(ctx, [P(-13 + CGFloat(i) * 3.4, 14), P(-14 + CGFloat(i) * 3.4, 10.6), P(-11 + CGFloat(i) * 3.4, 7.6)], RGBA(0xC8B498, 0.6), 0.5) }
            }
        }
        // the neck hinges where it meets the breast
        let neck = part("gooseneck", R(-5, -5, 20, 25), s) { ctx in
            let n = QuackArt.smooth([P(-3.6, -3), P(-2.4, 4), P(-1.6, 11), P(-0.6, 16), P(3.6, 18.6), P(7.4, 16.8), P(7.2, 13.6), P(3.4, 12), P(2.6, 7), P(4, 1), P(3, -3.6)])
            let bill = QuackArt.smooth([P(6.8, 16.8), P(10.8, 14.6), P(12.2, 13.6), P(10, 12.8), P(6.6, 13.4)])
            QuackArt.outline(ctx, [bill, n], width: 0.5)
            fill(ctx, bill, RGBA(0x2A2A32))
            coat(ctx, [n], box: R(-3.6, -3.6, 11, 22), top: RGBA(0x3A3A46), bottom: RGBA(0x1E1E28), edge: 0) {
                fill(ctx, QuackArt.smooth([P(1.4, 12.6), P(4.6, 12.2), P(5.2, 15), P(3.4, 17.4), P(2, 15.6)]), RGBA(0xF8F6F0))       // the chinstrap
            }
            eye(ctx, P(5.4, 16.2), 0.7)
            fillCircle(ctx, P(5.1, 16.5), 0.24, .white)
        }
        let foot = part("goosefoot", R(-4, -5, 10, 7), s) { ctx in webbed(ctx, 2.4, RGBA(0x3A3A42)) }
        for (i, at) in [P(-2.4, 4.4), P(1.8, 4)].enumerated() {
            let f = foot.layer(at: at)
            if walking {
                QuackPose.loop(f, "transform.translation.x", [-2.6, 2.6, -2.6], period: 0.8, phase: phase + (i == 0 ? 0.5 : 0), ease: false)
                QuackPose.loop(f, "transform.translation.y", [0, 1.6, 0, 0, 0], period: 0.8, phase: phase + (i == 0 ? 0.5 : 0))
            }
            all.addSublayer(f)
        }
        let n = neck.layer(at: P(8.4, 12.4)), body = trunk.layer(at: .zero)
        if walking {
            QuackPose.loop(n, "transform.rotation.z", [-0.1, 0.06, -0.1], period: 0.4, phase: phase)
            QuackPose.loop(body, "transform.rotation.z", [-0.03, 0.03, -0.03], period: 0.8, phase: phase)
        } else {
            // has a look round, then a mouthful of grass
            QuackPose.loop(n, "transform.rotation.z", [0.04, 0.1, 0.04, 0.04, -1.9, -1.78, -1.92, -1.8, 0.04, 0.04], period: 9, phase: phase)
        }
        all.addSublayer(n)
        all.addSublayer(body)
        return all
    }

    /// In flight, wings going, about 50 from bill to tail. Facing right.
    static func flyingGoose(size: CGFloat = 1, scale: CGFloat, phase: CGFloat) -> CALayer {
        let s = scale * size, all = group(size)
        func wing(_ far: Bool) -> CALayer {
            let l = part("goosewing\(far ? "f" : "")", R(-17, -2, 22, 29), s) { ctx in
                let w = QuackArt.smooth([P(-5, 0), P(-9, 9), P(-15, 20), P(-15.6, 25.4), P(-10, 23), P(-3, 15), P(2.6, 6), P(3.6, 0)])
                coat(ctx, [w], box: R(-16, 0, 20, 25), top: far ? RGBA(0x5E4C38) : RGBA(0x6E5840), bottom: far ? RGBA(0x7A6650) : RGBA(0xA48C6E), edge: 0.5) {
                    for i in 0..<5 { QuackArt.crease(ctx, [P(-13 + CGFloat(i) * 2.6, 23 - CGFloat(i) * 3.6), P(-6 + CGFloat(i) * 1.4, 4)], RGBA(0x4A3A28, 0.5), 0.5) }
                }
            }.layer(at: P(far ? 2 : -0.4, far ? 2.6 : 1.6))
            QuackPose.loop(l, "transform.scale.y", [0.96, 0.1, -0.66, 0.1, 0.96], period: 0.92, phase: phase + (far ? 0.03 : 0))
            QuackPose.loop(l, "transform.rotation.z", [0.1, -0.16, 0.1], period: 0.92, phase: phase)
            return l
        }
        all.addSublayer(wing(true))
        let body = part("gooseflying", R(-24, -6, 52, 13), s) { ctx in
            let neck = QuackArt.smooth([P(8, 2), P(16, 2.2), P(21, 3.8), P(24.4, 2.8), P(24, 0), P(20, -0.8), P(14, -1.6), P(8, -2.6)])
            let bill = QuackArt.smooth([P(23.6, 2.6), P(27.4, 0.8), P(27, 0), P(23.6, -0.2)])
            let trunk = QuackArt.smooth([P(-23, 0.6), P(-14, -3.4), P(0, -5), P(9, -3), P(10.6, 0.4), P(6, 3.4), P(-6, 4), P(-16, 2.6)])
            QuackArt.outline(ctx, [neck, bill, trunk], width: 0.5)
            fill(ctx, bill, RGBA(0x2A2A32))
            coat(ctx, [trunk], box: R(-23, -5, 34, 9), top: RGBA(0x9A8468), bottom: RGBA(0xE0D6C4), edge: 0) {
                fill(ctx, QuackArt.ellipse(P(-21, 0.6), 5, 1.9, rot: -0.1), RGBA(0x24242C))
                fill(ctx, QuackArt.ellipse(P(-14, -3), 4.6, 2), RGBA(0xF8F4EC))
            }
            coat(ctx, [neck], box: R(8, -2.6, 17, 6.6), top: RGBA(0x3A3A46), bottom: RGBA(0x1E1E28), edge: 0) { fill(ctx, QuackArt.ellipse(P(20.4, 0.4), 1.5, 2.1, rot: 0.3), RGBA(0xF8F6F0)) }
            eye(ctx, P(23, 2), 0.5)
        }.layer(at: .zero)
        all.addSublayer(body)
        all.addSublayer(wing(false))
        QuackPose.loop(all, "transform.translation.y", [0, -1.6, 0], period: 0.92, phase: phase + 0.2)
        return all
    }

    // MARK: Fur

    /// A cottontail, about 20 tall with its ears up, getting through the clover.
    static func rabbit(size: CGFloat = 1, scale: CGFloat, phase: CGFloat = 0) -> CALayer {
        let s = scale * size, all = group(size)
        let fur = RGBA(0xA88A6A), under = RGBA(0x86694C), pale = RGBA(0xF2E8DA)
        let body = part("rabbit", R(-14, -1, 25, 16), s) { ctx in
            let tail = QuackArt.ellipse(P(-10.4, 4.6), 2.7, 2.6), trunk = QuackArt.smooth([P(-10.4, 3), P(-9, 9), P(-3.4, 12.8), P(3.2, 11), P(6.6, 6.6), P(6, 1.2), P(0, 0), P(-8, 0)])
            QuackArt.outline(ctx, [tail, trunk], width: 0.42)
            fill(ctx, tail, pale)
            coat(ctx, [trunk], box: R(-10.4, 0, 17, 13), top: fur, bottom: under, edge: 0) { fillEllipse(ctx, R(-2, -2, 9, 4.6), pale.with(0.8)) }
            QuackArt.crease(ctx, [P(-1.6, 1.2), P(-1, 5), P(-4, 7.8), P(-7.4, 7)], ink.with(0.5), 0.4)
            let foot = QuackArt.ellipse(P(-3.4, 0.5), 3.8, 1.2), paw = QuackArt.ellipse(P(5.6, 0.5), 2.1, 1)
            for p in [foot, paw] { coat(ctx, [p], box: R(-8, -0.6, 16, 2.4), top: fur, bottom: under, edge: 0.34) }
        }.layer(at: .zero)
        let head = plainLayer()
        head.position = P(5.2, 9.6)
        for (i, rot) in [CGFloat(0.34), 0.04].enumerated() {
            let ear = part("rabbitear", R(-2.6, -1, 5.2, 12.6), s) { ctx in
                let e = QuackArt.smooth([P(-1, 0), P(-1.9, 5), P(-0.6, 10.6), P(1.3, 6), P(1, 0)])
                coat(ctx, [e], box: R(-2, 0, 4, 11), top: fur, bottom: under, edge: 0.38) { fill(ctx, QuackArt.ellipse(P(-0.3, 5), 0.8, 4), RGBA(0xE8B0A8)) }
            }.layer(at: P(-1 + CGFloat(i) * 1.5, 3.4))
            QuackPose.loop(ear, "transform.rotation.z", i == 0 ? [rot, rot, rot + 0.5, rot, rot, rot + 0.3, rot] : [rot, rot, rot, rot - 0.2, rot, rot, rot], period: 4.6, phase: phase)
            head.addSublayer(ear)
        }
        head.addSublayer(part("rabbithead", R(-5, -5, 12.5, 10.5), s) { ctx in
            let h = QuackArt.smooth([P(-4, 0.6), P(-2.2, 4), P(2, 4.2), P(5.4, 1.4), P(5.8, -1), P(3, -3.2), P(-1.6, -3.4)])
            coat(ctx, [h], box: R(-4, -3.4, 10, 7.6), top: fur, bottom: under, edge: 0.42) { fillEllipse(ctx, R(2, -4.4, 5, 3.6), pale) }
            fillCircle(ctx, P(5.7, 0.2), 0.56, RGBA(0xD87A80))
            eye(ctx, P(2, 1.4), 0.86)
            for dy: CGFloat in [-0.4, 0.3] { strokeLine(ctx, [P(4.6, -0.6), P(7.2, -0.8 + dy)], RGBA(0xFFFFFF, 0.7), 0.16) }
        }.layer(at: .zero))
        QuackPose.loop(head, "transform.rotation.z", [0, 0, 0, -0.5, -0.42, -0.5, -0.42, -0.5, 0, 0], period: 6.2, phase: phase)
        all.addSublayer(body)
        all.addSublayer(head)
        return all
    }

    /// One of Toronto's black squirrels, with a tulip bulb that somebody planted in the fall.
    static func squirrel(size: CGFloat = 1, scale: CGFloat, phase: CGFloat = 0) -> CALayer {
        let s = scale * size, all = group(size), fur = RGBA(0x4A4048), dark = RGBA(0x28222A)
        let tail = part("squirreltail", R(-11, -1, 14, 20), s) { ctx in
            let t = QuackArt.smooth([P(0, 0), P(-4.4, 1.4), P(-5.6, 6.6), P(-4.4, 11), P(-7.2, 14.6), P(-8.6, 16.8), P(-4.4, 17.8), P(0.6, 15), P(1.6, 9.6), P(0.2, 5), P(2, 1.6)])
            coat(ctx, [t], box: R(-9, 0, 11, 18), top: fur.scaled(1.25), bottom: dark, edge: 0.4) {
                for i in 0..<5 { QuackArt.crease(ctx, [P(-3 + CGFloat(i) * 0.9, 2), P(-3.4 + CGFloat(i) * 0.9, 9), P(-5 + CGFloat(i) * 1.2, 16)], RGBA(0x9A8C94, 0.3), 0.35) }
            }
        }.layer(at: P(-4, 1))
        QuackPose.loop(tail, "transform.rotation.z", [0, 0, 0.16, -0.04, 0.14, 0, 0, 0], period: 3.8, phase: phase)
        all.addSublayer(tail)
        let body = part("squirrel", R(-7, -1, 17, 18), s) { ctx in
            let trunk = QuackArt.smooth([P(-5, 1), P(-5, 6), P(-1.6, 10.4), P(1.8, 10.4), P(3.4, 6.4), P(3, 1), P(-1, 0)])
            let head = QuackArt.smooth([P(-1.4, 11), P(-0.6, 14), P(2.2, 14.8), P(5, 12.6), P(6, 11), P(3.6, 9.4), P(0.4, 9.2)]), ear = QuackArt.smooth([P(-0.4, 13.4), P(-0.4, 16.4), P(1.4, 14.6)])
            QuackArt.outline(ctx, [ear, trunk, head], width: 0.4)
            fill(ctx, ear, fur)
            coat(ctx, [trunk, head], box: R(-5, 0, 11, 15), top: fur, bottom: dark, edge: 0)
            let bulb = QuackArt.smooth([P(4.4, 4.6), P(6.6, 4.2), P(8, 6), P(6.9, 7.8), P(6.2, 9.6), P(5.4, 7.8), P(4, 6.4)])
            coat(ctx, [bulb], box: R(4, 4, 4, 5.6), top: RGBA(0xD89A56), bottom: RGBA(0xA0622C), edge: 0.34)
            QuackArt.crease(ctx, [P(6.2, 9.2), P(6.4, 11), P(7.2, 12)], RGBA(0x6AB04A), 0.7)
            QuackArt.crease(ctx, [P(1.4, 7.4), P(3.4, 6.6), P(5, 6.4)], ink, 1.9)
            QuackArt.crease(ctx, [P(1.4, 7.4), P(3.4, 6.6), P(5, 6.4)], fur.scaled(1.2), 1.2)
            coat(ctx, [QuackArt.ellipse(P(0.6, 0.5), 3.4, 1.1)], box: R(-3, -0.6, 7, 2.2), top: fur, bottom: dark, edge: 0.34)
            eye(ctx, P(2.9, 12.2), 0.7)
        }.layer(at: .zero)
        QuackPose.loop(body, "transform.rotation.z", [0, 0.03, 0, 0.03, 0, 0, 0, 0], period: 1.9, phase: phase)
        all.addSublayer(body)
        return all
    }

    /// A raccoon, who owns the place after dark. Walking: about 17 tall and 34 long.
    static func raccoon(size: CGFloat = 1, scale: CGFloat, carrying: Bool = false, phase: CGFloat = 0, period: CFTimeInterval = 0.5) -> CALayer {
        let s = scale * size, all = group(size), fur = RGBA(0x9A98A0), dark = RGBA(0x62606A), black = RGBA(0x26242C)
        let tail = part("raccoontail", R(-17, -4, 19, 10), s) { ctx in
            let t = QuackArt.smooth([P(1, 2), P(-5, 4.2), P(-12, 4.6), P(-16, 2), P(-14, -1), P(-7, -2), P(0, -2)])
            coat(ctx, [t], box: R(-16, -2, 17, 6.6), top: fur, bottom: dark, edge: 0.42) { for i in 0..<4 { fillRect(ctx, R(-15.6 + CGFloat(i) * 4, -4, 1.9, 10), black) } }
        }.layer(at: P(-9.4, 9))
        QuackPose.loop(tail, "transform.rotation.z", [-0.12, 0.14, -0.12], period: period * 2, phase: phase)
        all.addSublayer(tail)
        let leg = part("raccoonleg", R(-2.6, -6.4, 6.4, 8), s) { ctx in
            let l = QuackArt.smooth([P(-1.6, 1), P(-1.5, -4.2), P(-0.6, -5.6), P(2.8, -5.6), P(2.4, -4.2), P(1.3, -3.6), P(1.7, 1)])
            coat(ctx, [l], box: R(-2, -5.6, 5, 7), top: dark, bottom: black, edge: 0.38)
        }
        for (i, x) in [CGFloat(-7), 4.4, -4.6, 7].enumerated() {
            let l = leg.layer(at: P(x, 5.6))
            if i < 2 { l.opacity = 0.9 }
            QuackPose.loop(l, "transform.rotation.z", [-0.5, 0.5, -0.5], period: period, phase: phase + (i == 0 || i == 3 ? 0 : 0.5))
            all.addSublayer(l)
        }
        let body = part("raccoon\(carrying ? "c" : "")", R(-12, 2, 34, 17), s) { ctx in
            let trunk = QuackArt.smooth([P(-10.8, 7), P(-9, 12.6), P(-2, 15.6), P(5, 13.6), P(9, 10), P(8.4, 5), P(0, 3.6), P(-8, 4)])
            let head = QuackArt.smooth([P(6, 9), P(6.4, 14), P(10, 16.4), P(14, 14.6), P(17.8, 10.4), P(17, 8.6), P(12, 7), P(8, 6.8)])
            let ears = [QuackArt.ellipse(P(7.6, 15.6), 1.7, 1.9), QuackArt.ellipse(P(12, 16), 1.6, 1.8)]
            QuackArt.outline(ctx, [trunk, head] + ears, width: 0.42)
            for e in ears { fill(ctx, e, dark) }
            coat(ctx, [trunk], box: R(-11, 3.6, 20, 12), top: fur, bottom: dark, edge: 0)
            coat(ctx, [head], box: R(6, 6.8, 12, 10), top: fur.scaled(1.1), bottom: fur, edge: 0) {
                fill(ctx, QuackArt.smooth([P(8, 12.8), P(12, 14), P(16, 11.4), P(15, 9.2), P(11, 9.2), P(7.6, 9.8)]), RGBA(0xF4F2EE))
                fill(ctx, QuackArt.smooth([P(7.4, 11.2), P(11.6, 13.2), P(15.4, 11.4), P(13.4, 9.6), P(10, 9.4)]), black)
            }
            fillCircle(ctx, P(17.4, 9.8), 0.9, black)
            eye(ctx, P(12.6, 11.3), 0.8)
            fillCircle(ctx, P(12.5, 11.4), 0.42, RGBA(0xFFF2B0))
            if carrying {                                                   // a butter tart, not paid for
                let tart = R(15, 4.6, 6.4, 3.8)
                QuackArt.outline(ctx, [CGPath(ellipseIn: tart, transform: nil)], width: 0.36)
                SpringDecor.tart(ctx, P(18.2, 4.6), 3.2, RGBA(0xD8902E))
            }
        }.layer(at: .zero)
        QuackPose.loop(body, "transform.translation.y", [0, 0.9, 0, 0.9, 0], period: period, phase: phase)
        all.addSublayer(body)
        return all
    }

    // MARK: Butterflies

    enum Wings: CaseIterable { case monarch, blue, white, swallowtail, luna }

    /// Seen from above and a little to one side, its wings opening and closing: about 9 across.
    static func butterfly(_ kind: Wings, size: CGFloat = 1, scale: CGFloat, period: CFTimeInterval = 0.26, phase: CGFloat = 0) -> CALayer {
        let s = scale * size, all = group(size)
        let wing = part("butterfly-\(kind)", R(-0.6, -5.5, 6.6, 10.6), s) { ctx in
            let fore = QuackArt.smooth([P(0, 0.4), P(1.4, 3.4), P(4.6, 4.5), P(5.2, 2.8), P(3.6, 0.3), P(0, -0.4)])
            let hind = kind == .luna || kind == .swallowtail ? QuackArt.smooth([P(0, 0), P(3.4, -0.4), P(3.5, -2.4), P(2.2, -3.2), P(2.4, -5), P(1.4, -3.3), P(0.4, -2)])
                                                             : QuackArt.smooth([P(0, 0), P(3.5, -0.2), P(3.9, -2.2), P(2.2, -3.4), P(0.5, -2.2)])
            let c: RGBA, rim: RGBA
            switch kind {
            case .monarch: (c, rim) = (RGBA(0xF28A28), RGBA(0x20181C))
            case .blue: (c, rim) = (RGBA(0x6E9CF0), RGBA(0x2A3A78))
            case .white: (c, rim) = (RGBA(0xFBF8EC), RGBA(0x8A8A90))
            case .swallowtail: (c, rim) = (RGBA(0xF8DC4E), RGBA(0x24202A))
            case .luna: (c, rim) = (RGBA(0xBCECB4), RGBA(0x6A9A78))
            }
            QuackArt.outline(ctx, [hind, fore], width: 0.26)
            coat(ctx, [hind], box: R(0, -5, 4, 5), top: c, bottom: c.scaled(0.84), edge: 0)
            coat(ctx, [fore], box: R(0, -0.4, 5.2, 5), top: c, bottom: c.scaled(0.92), edge: 0)
            ctx.saveGState()
            ctx.addPath(fore)
            ctx.addPath(hind)
            ctx.clip()
            ctx.setStrokeColor(rim.with(kind == .white ? 0.4 : 0.9).cg)
            ctx.setLineWidth(kind == .luna || kind == .white ? 0.4 : 0.9)
            for p in [fore, hind] { ctx.addPath(p); ctx.strokePath() }
            if kind == .monarch || kind == .swallowtail { for a in [P(4.4, 3), P(3.4, 0.8), P(3.4, -2)] { strokeLine(ctx, [.zero, a], rim.with(0.8), 0.3) } }
            if kind == .white || kind == .luna { fillCircle(ctx, P(3.2, 2.2), 0.5, kind == .luna ? RGBA(0xE8889A) : RGBA(0x3A3A44)) }
            ctx.restoreGState()
        }
        for side: CGFloat in [-1, 1] {
            let holder = plainLayer()
            holder.transform = CATransform3DMakeScale(side, 1, 1)
            let w = wing.layer(at: P(0.1, 0))
            QuackPose.loop(w, "transform.scale.x", [1, 0.16, 1], period: period, phase: phase)
            holder.addSublayer(w)
            all.addSublayer(holder)
        }
        all.addSublayer(part("butterflybody", R(-1.4, -3, 2.8, 7), s) { ctx in
            fill(ctx, QuackArt.ellipse(P(0, -0.1), 0.42, 2.2), RGBA(0x241C22))
            for x: CGFloat in [-1, 1] { QuackArt.crease(ctx, [P(0, 1.8), P(x * 0.4, 2.8), P(x * 0.9, 3.4)], RGBA(0x241C22), 0.18) }
        }.layer(at: .zero))
        return all
    }
}
