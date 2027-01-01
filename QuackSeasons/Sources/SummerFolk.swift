import AppKit
import QuartzCore

/// Who goes by in summer: an ice-cream tricycle, a skateboarder, joggers, a dog with far too much stick, and after dark the raccoons.
/// Everybody is drawn facing right, standing on y = 0, in the street's units: a grown-up is about 30 high.
enum SummerFolk {

    /// True colours, for the `figure` tone.
    private static func c(_ hex: UInt32, _ a: CGFloat = 1) -> RGBA { RGBA(hex, a) }

    static func passerby(_ scene: TorontoScene, at t: CFTimeInterval) -> CFTimeInterval {
        guard Env.weather.precip == .none, !Env.weather.thunder else { return 0 }
        let s = scene.pixelScale * Layout.nearZoom
        let (who, width, pace): (CALayer, CGFloat, ClosedRange<CGFloat>)
        switch (Env.isNight, scene.rng.int(0, 9)) {
        case (true, 0...5): (who, width, pace) = raccoons(scale: s)
        case (true, 6...7): (who, width, pace) = skateboarder(scale: s)
        case (true, _): (who, width, pace) = joggers(scale: s)
        case (false, 0...2): (who, width, pace) = tricycle(scale: s)
        case (false, 3...5): (who, width, pace) = walkies(scale: s)
        case (false, 6...7): (who, width, pace) = skateboarder(scale: s)
        default: (who, width, pace) = joggers(scale: s)
        }
        let leftward = scene.rng.chance(0.5)
        let holder = plainLayer()
        if leftward {
            who.transform = CATransform3DMakeScale(-1, 1, 1)
            who.position = P(width, 0)
        }
        holder.addSublayer(who)
        return scene.cross(holder, width: width, at: t, pace: scene.rng.range(pace), leftward: leftward, y: -5)
    }

    private static func picture(_ name: String, _ box: CGRect, _ scale: CGFloat, _ draw: @escaping (CGContext) -> Void) -> CALayer {
        let bmp = ArtCache.bitmap("summer-folk-\(name)-\(Int(scale * 100))") {
            makeBitmap(box.width, box.height, scale: scale, tone: Light.figure) { ctx in
                ctx.translateBy(x: -box.minX, y: -box.minY)
                SummerArt.plainly { draw(ctx) }
            }
        }
        let l = imageLayer(bmp, origin: .zero)
        l.anchorPoint = CGPoint(x: -box.minX / box.width, y: -box.minY / box.height)                 // so that it turns about its own origin
        l.position = .zero
        return l
    }

    // MARK: - Limbs

    private struct Look { let name: String; let skin, top, shorts, hair: UInt32; var long = false; var cap: UInt32? = nil }

    private static let looks = [
        Look(name: "a", skin: 0xD9A074, top: 0xFF6A4A, shorts: 0x24304E, hair: 0x2A1A12, long: true),
        Look(name: "b", skin: 0x8A5A3C, top: 0x2AB0B8, shorts: 0x3A3A44, hair: 0x140E0C),
        Look(name: "c", skin: 0xF2CDAE, top: 0xFFD23C, shorts: 0x2A6AB8, hair: 0xC8843A, cap: 0x2A6AB8),
    ]

    private static func limb(_ name: String, _ hex: UInt32, _ length: CGFloat, _ width: CGFloat, over: UInt32? = nil, cover: CGFloat = 0, shoe: UInt32? = nil, scale: CGFloat) -> CALayer {
        picture(name, R(-4, -length - 3, 9, length + 6), scale) { ctx in
            ctx.setLineCap(.round)
            strokeLine(ctx, [.zero, P(0, -length)], c(hex), width)
            if let over { strokeLine(ctx, [.zero, P(0, -length * cover)], c(over), width * 1.35) }
            ctx.setLineCap(.butt)
            if let shoe {
                fillRound(ctx, R(-width * 0.6, -length - 1.2, width * 2.2, 2.3), 1, c(shoe))
                fillRect(ctx, R(-width * 0.6, -length - 1.2, width * 2.2, 0.7), c(0xFFFFFF))
            }
        }
    }

    /// A leg or an arm in two parts, hung at `p`. `upper` and `lower` are the angles of the hip and the knee through one cycle.
    private static func jointed(_ a: CALayer, _ b: CALayer, at p: CGPoint, length: CGFloat, upper: [CGFloat], lower: [CGFloat], period: CFTimeInterval, phase: CGFloat, ease: Bool = true) -> CALayer {
        let joint = plainLayer().placed(at: p), knee = plainLayer().placed(at: P(0, -length))
        knee.addSublayer(b)
        joint.addSublayer(knee)
        joint.addSublayer(a)
        if upper.count > 1 { QuackPose.loop(joint, "transform.rotation.z", upper, period: period, phase: phase, ease: ease) } else { joint.transform = CATransform3DMakeRotation(upper[0], 0, 0, 1) }
        if lower.count > 1 { QuackPose.loop(knee, "transform.rotation.z", lower, period: period, phase: phase, ease: ease) } else { knee.transform = CATransform3DMakeRotation(lower[0], 0, 0, 1) }
        return joint
    }

    private static func head(_ ctx: CGContext, _ p: CGPoint, _ k: Look) {
        if k.long {                                                          // a pony tail, streaming behind
            ctx.addPath(QuackArt.smooth([P(p.x - 2, p.y + 1.6), P(p.x - 5.4, p.y + 1.4), P(p.x - 8, p.y - 1.2), P(p.x - 5.6, p.y - 1), P(p.x - 2, p.y - 0.4)]))
            ctx.setFillColor(c(k.hair).cg)
            ctx.fillPath()
        }
        fillCircle(ctx, p, 3, c(k.skin))
        fillEllipse(ctx, R(p.x + 2.3, p.y - 1, 1.4, 1.2), c(k.skin))
        ctx.saveGState()
        ctx.addRect(R(p.x - 5, p.y + 0.9, 10, 5))
        ctx.addRect(R(p.x - 5, p.y - 1.4, 4.2, 4))
        ctx.clip()
        fillCircle(ctx, P(p.x - 0.1, p.y + 0.2), 3.3, c(k.cap ?? k.hair))
        ctx.restoreGState()
        if let cap = k.cap { fillRound(ctx, R(p.x + 1, p.y + 0.8, 5, 1), 0.5, c(cap).scaled(0.85)) }
        fillCircle(ctx, P(p.x + 1.7, p.y + 0.2), 0.42, c(0x1A1210))
    }

    private static func runner(_ k: Look, period: CFTimeInterval, phase: CGFloat, scale: CGFloat) -> CALayer {
        let out = plainLayer(), hip = P(0, 14.4), shoulder = P(1.6, 22)
        let thigh: [CGFloat] = [0.85, 0.35, -0.55, -0.3, 0.85], knee: [CGFloat] = [-0.5, -0.25, -0.35, -1.85, -0.5]
        func leg(_ ph: CGFloat) -> CALayer {
            jointed(limb("thigh\(k.name)", k.skin, 6.6, 3.1, over: k.shorts, cover: 0.62, scale: scale), limb("shin\(k.name)", k.skin, 6.6, 2.4, shoe: 0xF04A5A, scale: scale),
                    at: hip, length: 6.6, upper: thigh, lower: knee, period: period, phase: ph)
        }
        func arm(_ ph: CGFloat) -> CALayer {
            jointed(limb("upper\(k.name)", k.skin, 4.6, 2, over: k.top, cover: 0.5, scale: scale), limb("fore\(k.name)", k.skin, 4.6, 1.8, scale: scale),
                    at: shoulder, length: 4.6, upper: [-0.9, 0.5, -0.9], lower: [1.5], period: period, phase: ph)
        }
        out.addSublayer(arm(phase + 0.5))
        out.addSublayer(leg(phase + 0.5))
        out.addSublayer(picture("torso\(k.name)", R(-10, 11, 22, 24), scale) { ctx in
            fillRect(ctx, R(0.8, 22.4, 2.2, 3), c(k.skin).scaled(0.9))
            fillPoly(ctx, [P(-2.6, 13.6), P(2.4, 13.6), P(4.6, 22.6), P(3.6, 24), P(-0.6, 24), P(-2, 22)], c(k.top))
            fillPoly(ctx, [P(-2.6, 13.6), P(-0.8, 13.6), P(0.4, 24), P(-0.6, 24), P(-2, 22)], RGBA(0x10142A, 0.14))
            fillRound(ctx, R(-2.9, 12.6, 5.6, 3.4), 1.3, c(k.shorts))
            head(ctx, P(3, 28), k)
        })
        out.addSublayer(leg(phase))
        out.addSublayer(arm(phase))
        let bouncer = plainLayer()
        bouncer.addSublayer(out)
        QuackPose.loop(out, "transform.translation.y", [0, 1.5, 0, 1.5, 0], period: period, phase: phase + 0.1)
        return bouncer
    }

    private static func joggers(scale: CGFloat) -> (CALayer, CGFloat, ClosedRange<CGFloat>) {
        let out = plainLayer()
        out.addSublayer(runner(looks[1], period: 0.72, phase: 0, scale: scale).placed(at: P(12, 1.4)))
        out.addSublayer(runner(looks[0], period: 0.68, phase: 0.3, scale: scale).placed(at: P(30, 0)))
        return (out, 42, 38...44)
    }

    // MARK: - On wheels

    private static func wheel(_ r: CGFloat, pace: CGFloat, scale: CGFloat) -> CALayer {
        let l = picture("wheel\(Int(r * 10))", R(-r - 1, -r - 1, 2 * r + 2, 2 * r + 2), scale) { ctx in
            for i in 0..<5 { let a = CGFloat(i) / 5 * .pi; strokeLine(ctx, [P(cos(a) * r, sin(a) * r), P(-cos(a) * r, -sin(a) * r)], c(0xC8D0DC), 0.35) }
            ctx.setStrokeColor(c(0x22262E).cg)
            ctx.setLineWidth(1.3)
            ctx.strokeEllipse(in: R(-r, -r, 2 * r, 2 * r))
            fillCircle(ctx, .zero, 1.1, c(0x8A94A4))
        }
        QuackPose.loop(l, "transform.rotation.z", [0, -2 * .pi], period: CFTimeInterval(2 * .pi * r / pace), ease: false)
        return l
    }

    /// The angles of hip and knee that put a foot at `foot`.
    private static func bend(_ hip: CGPoint, _ foot: CGPoint, _ a: CGFloat, _ b: CGFloat) -> (CGFloat, CGFloat) {
        let dx = foot.x - hip.x, dy = foot.y - hip.y, d = min(a + b - 0.01, max(abs(a - b) + 0.01, hypot(dx, dy)))
        let line = atan2(dx, -dy), inner = acos(max(-1, min(1, (a * a + d * d - b * b) / (2 * a * d)))), knee = acos(max(-1, min(1, (a * a + b * b - d * d) / (2 * a * b))))
        return (line + inner, knee - .pi)
    }

    /// A box of ice cream on two wheels, pushed along by somebody on a third.
    private static func tricycle(scale: CGFloat) -> (CALayer, CGFloat, ClosedRange<CGFloat>) {
        let out = plainLayer(), pace: CGFloat = 27, crank = P(21, 8), hip = P(13.6, 19.4), turn: CFTimeInterval = 1.5
        let k = Look(name: "ice", skin: 0xC98E62, top: 0xFFFFFF, shorts: 0x2A5A9A, hair: 0x2A1A12, cap: 0xFF7AB0)
        func leg(_ ph: CGFloat) -> CALayer {
            var upper: [CGFloat] = [], lower: [CGFloat] = []
            for i in 0...16 {
                let a = -CGFloat(i) / 16 * 2 * .pi, q = bend(hip, P(crank.x + cos(a) * 3.6, crank.y + 1.6 + sin(a) * 3.6), 7.6, 7.4)
                upper.append(q.0)
                lower.append(q.1)
            }
            return jointed(limb("icethigh", k.shorts, 7.6, 2.9, scale: scale), limb("iceshin", k.skin, 7.4, 2.2, shoe: 0xFFFFFF, scale: scale), at: hip, length: 7.6,
                           upper: upper, lower: lower, period: turn, phase: ph, ease: false)
        }
        out.addSublayer(leg(0.5))
        out.addSublayer(wheel(8, pace: pace, scale: scale).placed(at: P(9, 8)))
        out.addSublayer(picture("icebody", R(-2, 0, 74, 62), scale) { ctx in
            let frame = c(0xE8404E)
            strokeLine(ctx, [P(9, 8), P(21, 8), P(33, 17)], frame, 1.3)
            strokeLine(ctx, [P(21, 8), P(13.4, 17.4)], frame, 1.3)
            strokeLine(ctx, [P(9, 8), P(13.4, 17.4)], frame, 1)
            fillRound(ctx, R(9.4, 17, 8.4, 2), 1, c(0x3A2418))
            strokeLine(ctx, [P(33, 17), P(30, 24.6), P(26, 25)], c(0x8A94A4), 1.1)
            // the parasol
            strokeLine(ctx, [P(47, 24), P(47, 54)], c(0xD8DCE4), 1)
            SummerArt.canopy(ctx, top: P(47, 58), half: 21, height: 11, colors: [c(0xFF8AC0), c(0xFFFFFF)])
            // the box
            fillRound(ctx, R(31, 7, 33, 20), 2, c(0xFFFFFF))
            vGradient(ctx, R(31, 9, 33, 6), [(0, c(0xC8D8E8)), (1, c(0xFFFFFF))])
            fillRect(ctx, R(31, 20.4, 33, 3.4), c(0xFF8AC0))
            fillRect(ctx, R(31, 18.8, 33, 1), c(0x8AD8D0))
            fillRound(ctx, R(30, 25.4, 35, 2.4), 1, c(0xB8C8D8))
            SummerArt.cone(ctx, P(40, 8), height: 11.6, scoops: [0xFF9AB8], cherry: true)
            SummerArt.cone(ctx, P(49, 8), height: 11.6, scoops: [0xFFF2D0], cherry: false)
            SummerArt.cone(ctx, P(58, 8), height: 11.6, scoops: [0x8A5A3A], cherry: true)
            fillCircle(ctx, P(33, 29.4), 1.6, c(0xFFC93C))                    // its bell
        })
        for x: CGFloat in [40, 57] { out.addSublayer(wheel(6, pace: pace, scale: scale).placed(at: P(x, 6))) }
        out.addSublayer(picture("icerider", R(4, 16, 30, 28), scale) { ctx in
            fillRound(ctx, R(10.4, 17.6, 6.4, 4), 1.8, c(k.shorts))
            fillPoly(ctx, [P(10.8, 19), P(16.4, 19), P(20, 28.4), P(18.6, 30.4), P(14.6, 30.4), P(12.4, 28)], c(k.top))
            fillPoly(ctx, [P(16.6, 30), P(18.8, 30), P(18.2, 27.4)], c(0xFF7AB0))
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(17.4, 28.2), P(20.4, 23.6), P(26.6, 25.4)], c(k.skin), 1.9)
            strokeLine(ctx, [P(17.4, 28.2), P(19.4, 25)], c(0xE8EEF4), 2.7)
            ctx.setLineCap(.butt)
            head(ctx, P(18.6, 34), k)
        })
        out.addSublayer(leg(0))
        return (out, 70, pace...pace)
    }

    private static func skateboarder(scale: CGFloat) -> (CALayer, CGFloat, ClosedRange<CGFloat>) {
        let out = plainLayer(), k = Look(name: "sk", skin: 0xE0AC80, top: 0x6A4AC0, shorts: 0x2E3A50, hair: 0x6A3A1E, cap: 0xFFC02E)
        let board = picture("board", R(-12, -4, 24, 8), scale) { ctx in
            strokeLine(ctx, [P(-10.6, 1.4), P(-8, 0), P(8, 0), P(10.6, 1.4)], c(0xE8404E), 1.4)
            for x: CGFloat in [-6.4, 6.4] { fillCircle(ctx, P(x, -1.9), 1.6, c(0xFFF2DC)); fillCircle(ctx, P(x, -1.9), 0.6, c(0x3A3A44)) }
        }
        let rider = picture("skater", R(-13, -1, 28, 36), scale) { ctx in
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(-1, 12), P(-4.6, 7.4), P(-6, 1.6)], c(k.shorts), 3.4)
            strokeLine(ctx, [P(0.6, 12), P(5.4, 8), P(5.6, 1.6)], c(k.shorts), 3.4)
            for x: CGFloat in [-6, 5.6] { strokeLine(ctx, [P(x - 1, 1.2), P(x + 1.8, 1.2)], c(0xFFFFFF), 2.2) }
            strokeLine(ctx, [P(-1, 20), P(-6.4, 17.8), P(-10.6, 21)], c(k.skin), 1.9)           // arms out for balance
            strokeLine(ctx, [P(2.6, 20), P(7.6, 17.4), P(12, 19.6)], c(k.skin), 1.9)
            strokeLine(ctx, [P(-1, 20), P(-4.4, 18.6)], c(k.top), 2.8)
            strokeLine(ctx, [P(2.6, 20), P(5.6, 18.5)], c(k.top), 2.8)
            ctx.setLineCap(.butt)
            fillPoly(ctx, [P(-3, 11), P(2.8, 11), P(4.4, 20), P(3, 22), P(-0.8, 22), P(-2.4, 20)], c(k.top))
            fillCircle(ctx, P(0.8, 16.8), 1.7, c(0xFFC02E))
            head(ctx, P(2.4, 26), k)
        }
        let both = plainLayer().placed(at: P(14, 4))
        both.addSublayer(rider)
        both.addSublayer(board)
        out.addSublayer(both)
        // a push now and then would need another foot, so there is a jump instead
        let period: CFTimeInterval = 4.6
        QuackPose.loop(both, "transform.translation.y", [0, 0, 0, 0, 0, 0, 11, 0, 0, 0, 0], period: period)
        QuackPose.loop(rider, "transform.scale.y", [1, 0.98, 1, 0.98, 1, 0.84, 1.05, 0.84, 1, 0.98, 1], period: period)
        QuackPose.loop(board, "transform.rotation.z", [0, 0, 0, 0, 0, 0, 0.3, 0, 0, 0, 0], period: period)
        return (out, 30, 44...50)
    }

    // MARK: - On four legs

    private static func paws(_ name: String, _ hex: UInt32, sock: UInt32, length: CGFloat, width: CGFloat, hind: CGPoint, fore: CGPoint, period: CFTimeInterval, near: Bool, scale: CGFloat) -> [CALayer] {
        [(hind, near ? CGFloat(0) : 0.1), (fore, near ? 0.48 : 0.58)].map { p, ph in
            let l = picture("\(name)\(near ? "n" : "f")", R(-3, -length - 1.4, 7, length + 4), scale) { ctx in
                ctx.setLineCap(.round)
                strokeLine(ctx, [.zero, P(-0.3, -length)], near ? c(hex) : c(hex).scaled(0.78), width)
                strokeLine(ctx, [P(-0.2, -length * 0.66), P(-0.3, -length), P(0.9, -length)], near ? c(sock) : c(sock).scaled(0.78), width * 0.9)
                ctx.setLineCap(.butt)
            }
            l.position = P(p.x + (near ? 0 : 1.2), p.y)
            QuackPose.loop(l, "transform.rotation.z", [-0.85, 0.85, -0.85], period: period, phase: ph)
            return l
        }
    }

    /// The dog found it himself. Whoever belongs to the dog runs after.
    private static func walkies(scale: CGFloat) -> (CALayer, CGFloat, ClosedRange<CGFloat>) {
        let out = plainLayer(), dog = plainLayer(), beat: CFTimeInterval = 0.52
        for l in paws("dogleg", 0xE0A04A, sock: 0xF4D090, length: 7, width: 2.3, hind: P(-6, 8.4), fore: P(5, 8), period: beat, near: false, scale: scale) { dog.addSublayer(l) }
        let tail = picture("dogtail", R(-12, -2, 14, 14), scale) { ctx in
            ctx.addPath(QuackArt.smooth([P(0.6, -1), P(-4, 1.4), P(-8, 6), P(-10.4, 10), P(-7, 8.6), P(-3, 5.4), P(1, 1.4)]))
            ctx.setFillColor(c(0xF0BC68).cg)
            ctx.fillPath()
        }
        tail.position = P(-7.6, 11)
        QuackPose.loop(tail, "transform.rotation.z", [-0.3, 0.35, -0.3], period: 0.34)
        dog.addSublayer(tail)
        dog.addSublayer(picture("dogbody", R(-11, 4, 28, 22), scale) { ctx in
            ctx.addPath(QuackArt.smooth([P(-9, 10.4), P(-7, 13.4), P(0, 13.6), P(6, 14.4), P(9, 12), P(8, 7.4), P(4, 6), P(-3, 7.4), P(-8, 7)]))
            ctx.setFillColor(c(0xE8AC54).cg)
            ctx.fillPath()
            fillEllipse(ctx, R(2.6, 5.8, 6.4, 5.4), c(0xF6CE88))               // a pale front
            ctx.addPath(QuackArt.smooth([P(5, 12), P(6, 17), P(9, 19.6), P(12.4, 18.6), P(16, 16.2), P(15.6, 14.4), P(11.6, 13.8), P(9, 11)]))
            ctx.setFillColor(c(0xE8AC54).cg)
            ctx.fillPath()
            ctx.addPath(QuackArt.smooth([P(7, 18.6), P(9.4, 18), P(9, 13.4), P(7, 12.2), P(5.4, 14.6)]))
            ctx.setFillColor(c(0xC07E30).cg)
            ctx.fillPath()
            fillCircle(ctx, P(11.2, 17), 0.6, c(0x1A1210))
            fillCircle(ctx, P(15.7, 16), 0.9, c(0x1A1210))
            strokeLine(ctx, [P(5.6, 13.4), P(9.4, 11.4)], c(0xE0303A), 1.4)
        })
        // about three times as long as he is
        let stick = picture("stick", R(-24, -6, 50, 14), scale) { ctx in
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(-22, -2), P(-6, 0.4), P(8, -0.4), P(23, 1.6)], c(0x8A5A32), 1.7)
            strokeLine(ctx, [P(-22, -1.6), P(-6, 0.8), P(8, 0), P(23, 2)], c(0xB8824E), 0.6)
            strokeLine(ctx, [P(13, 0.4), P(18, 5.4)], c(0x8A5A32), 1.1)
            strokeLine(ctx, [P(-13, -0.6), P(-17, 3.6)], c(0x8A5A32), 1.1)
            ctx.setLineCap(.butt)
            SummerArt.leaf(ctx, P(18, 5.4), 0.9, 4.4, 1.9, c(0x5AA84E))
            SummerArt.leaf(ctx, P(-17, 3.6), 2.2, 3.8, 1.7, c(0x4A9844))
        }
        stick.position = P(13.4, 14.2)
        QuackPose.loop(stick, "transform.rotation.z", [-0.1, 0.12, -0.1], period: beat)
        dog.addSublayer(stick)
        for l in paws("dogleg", 0xE0A04A, sock: 0xF4D090, length: 7, width: 2.3, hind: P(-6, 8.4), fore: P(5, 8), period: beat, near: true, scale: scale) { dog.addSublayer(l) }
        let bound = plainLayer().placed(at: P(66, 0.4))
        bound.addSublayer(dog)
        QuackPose.loop(dog, "transform.translation.y", [0, 2.2, 0], period: beat)
        QuackPose.loop(dog, "transform.rotation.z", [-0.07, 0.07, -0.07], period: beat, phase: 0.2)
        out.addSublayer(bound)
        out.addSublayer(runner(looks[2], period: 0.62, phase: 0, scale: scale).placed(at: P(14, 0)))
        return (out, 92, 40...46)
    }

    /// Two raccoons, and a slice which was somebody else's supper.
    private static func raccoons(scale: CGFloat) -> (CALayer, CGFloat, ClosedRange<CGFloat>) {
        let out = plainLayer()
        out.addSublayer(raccoon(slice: false, phase: 0.35, scale: scale).placed(at: P(18, 0)))
        out.addSublayer(raccoon(slice: true, phase: 0, scale: scale).placed(at: P(54, 0)))
        return (out, 76, 40...46)
    }

    private static func raccoon(slice: Bool, phase: CGFloat, scale: CGFloat) -> CALayer {
        let it = plainLayer(), beat: CFTimeInterval = 0.5
        func legs(_ near: Bool) { for l in paws("coonleg", 0x6E727E, sock: 0x24262E, length: 4.8, width: 2.6, hind: P(-6, 6), fore: P(5.4, 5.8), period: beat, near: near, scale: scale) { it.addSublayer(l) } }
        legs(false)
        let tail = picture("coontail", R(-17, -3, 19, 14), scale) { ctx in
            let shape = QuackArt.smooth([P(0.6, -1.4), P(-6, -0.4), P(-12, 2.4), P(-15.6, 7.4), P(-12.4, 9.8), P(-7, 6.4), P(0.4, 2.4)])
            QuackArt.outline(ctx, [shape], width: 0.4)
            ctx.saveGState()
            ctx.addPath(shape)
            ctx.clip()
            fillRect(ctx, R(-17, -3, 19, 14), c(0x9A9EAA))
            for i in 0..<4 { let x = -3.4 - CGFloat(i) * 3.6; fillPoly(ctx, [P(x, -4), P(x - 1.9, -4), P(x - 3.6 + CGFloat(i), 12), P(x - 1.4 + CGFloat(i), 12)], c(0x24262E)) }
            ctx.restoreGState()
        }
        tail.position = P(-7.4, 8.6)
        QuackPose.loop(tail, "transform.rotation.z", [-0.16, 0.2, -0.16], period: beat * 2, phase: phase)
        it.addSublayer(tail)
        it.addSublayer(picture(slice ? "coonslice" : "coon", R(-12, 1, 32, 22), scale) { ctx in
            let body = QuackArt.smooth([P(-9.4, 7.4), P(-7, 12.4), P(-1, 14.4), P(5, 13), P(8.6, 10), P(7, 5.6), P(0, 4.2), P(-7, 4.4)])
            let skull = QuackArt.smooth([P(4.6, 11), P(5.4, 15.4), P(9, 17.4), P(13, 15.4), P(17, 11.6), P(15.6, 10), P(11, 9), P(6.4, 8.8)])
            let ears = [QuackArt.smooth([P(5.2, 15), P(5, 18.6), P(8, 17.2)]), QuackArt.smooth([P(9.4, 16.8), P(10.8, 19.4), P(12.4, 16.2)])]
            QuackArt.outline(ctx, [body, skull] + ears, width: 0.45)
            func fill(_ p: CGPath, _ hex: UInt32) { ctx.addPath(p); ctx.setFillColor(c(hex).cg); ctx.fillPath() }
            fill(body, 0x8A8E9A)
            ctx.saveGState()
            ctx.addPath(body)
            ctx.clip()
            fillEllipse(ctx, R(-9, 10.4, 17, 7), c(0x6A6E7A))
            fillEllipse(ctx, R(-7, 2.4, 13, 4.6), c(0xB4B8C2))
            ctx.restoreGState()
            for e in ears { fill(e, 0x5A5E6A) }
            fill(skull, 0xA4A8B4)
            ctx.saveGState()
            ctx.addPath(skull)
            ctx.clip()
            fillPoly(ctx, [P(5, 12.8), P(9, 15.2), P(14.6, 13.6), P(14, 11.8), P(10, 11), P(6.4, 10.4)], c(0xF4F4F6))
            fillPoly(ctx, [P(6, 12.4), P(9.6, 14.4), P(13.6, 13.2), P(13, 11.9), P(10, 11.4), P(7.4, 10.8)], c(0x1C1E26))           // the mask
            fillPoly(ctx, [P(12, 11.4), P(17, 12), P(17, 9), P(11, 8.6)], c(0xF0F0F2))
            ctx.restoreGState()
            fillCircle(ctx, P(11, 12.9), 0.95, RGBA(0xFFF2B0))
            fillCircle(ctx, P(11.3, 12.9), 0.5, RGBA(0x0A0A10))
            fillCircle(ctx, P(16.6, 11.5), 0.9, c(0x16161E))
            if slice {
                let tip = P(13.6, 2.2)
                fillPoly(ctx, [P(13.4, 10.2), P(20, 8.4), tip], c(0xFFC84A))
                strokeLine(ctx, [P(13, 10.4), P(20, 8.4)], c(0xC07830), 1.9)
                for q in [P(15, 8), P(17.4, 7.2), P(15, 5)] { fillCircle(ctx, q, 0.95, c(0xD8342A)) }
                strokeLine(ctx, [P(17.4, 5.8), P(17.6, 3.6)], c(0xFFD870), 0.6)                 // the cheese is still hot
            }
        })
        legs(true)
        let holder = plainLayer()
        holder.addSublayer(it)
        QuackPose.loop(it, "transform.translation.y", [0, 2, 0], period: beat, phase: phase)
        QuackPose.loop(it, "transform.rotation.z", [-0.1, 0.09, -0.1], period: beat, phase: phase + 0.2)
        return holder
    }
}
