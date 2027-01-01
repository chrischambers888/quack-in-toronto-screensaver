import AppKit
import QuartzCore

/// The animals of Easter, and the people out in their new hats. They are made like Quack, of hinged parts that move by
/// themselves, and all but the people are measured in his units (he stands 38 tall) with the origin on the ground between their feet.
enum EasterFolk {

    struct Fur {
        let name: String
        let top: RGBA, bottom: RGBA
        static let white = Fur(name: "white", top: RGBA(0xFFFCF6), bottom: RGBA(0xCFC6D2))
        static let brown = Fur(name: "brown", top: RGBA(0xC89A6C), bottom: RGBA(0x8A5E3C))
        static let grey = Fur(name: "grey", top: RGBA(0xB9BAC6), bottom: RGBA(0x7E8096))
        static let all = [white, brown, grey]
    }
    static let blush = RGBA(0xF7A8BC)
    static let chickTop = RGBA(0xFFEB86), chickBottom = RGBA(0xF2BE36), beak = RGBA(0xF58A2C)

    /// A part that is drawn once for each resolution and shared.
    static func part(_ key: String, _ box: CGRect, scale: CGFloat, _ draw: @escaping (CGContext) -> Void) -> QuackArt.Part {
        let bmp = ArtCache.bitmap("easter-\(key)-\(Int(scale * 100))") { QuackArt.part(box, scale: scale, draw).bmp }
        return QuackArt.Part(bmp: bmp, origin: P(-box.minX, -box.minY))
    }

    static func shadow(_ w: CGFloat, scale: CGFloat) -> CALayer {
        let bmp = ArtCache.bitmap("easter-shadow") {
            makeBitmap(44, 10, scale: 3) { ctx in
                ctx.translateBy(x: 22, y: 5)
                ctx.scaleBy(x: 1, y: 0.22)
                drawGlow(ctx, at: .zero, radius: 21, color: RGBA(0x0A1030), alpha: 0.5, additive: false)
            }
        }
        let l = centeredImageLayer(bmp, center: P(0, 0.4))
        l.bounds = CGRect(x: 0, y: 0, width: w, height: w * 0.23)
        return l
    }

    /// One hop and a breath, sampled evenly: 0 on the ground, 1 at the top.
    static let arc: [CGFloat] = [0, 0.44, 0.75, 0.94, 1, 0.94, 0.75, 0.44, 0, 0, 0, 0]

    // MARK: - Rabbits

    private static func fur(_ ctx: CGContext, _ paths: [CGPath], _ f: Fur, box: CGRect, seed: UInt64, extra: (() -> Void)? = nil) {
        QuackArt.cloth(ctx, paths, box: box, top: f.top, bottom: f.bottom, seed: seed, extra: extra)
    }

    static func ear(_ f: Fur, flopped: Bool, scale: CGFloat) -> QuackArt.Part {
        part("ear-\(f.name)-\(flopped)", R(-12, -3, 18, 24), scale: scale) { ctx in
            let shape = flopped ? QuackArt.smooth([P(1.9, -1), P(2.6, 5), P(1.6, 10.6), P(-2.6, 12.4), P(-7.6, 9.4), P(-9.8, 4.6), P(-7.4, 3.0), P(-4.2, 6.2), P(-2.4, 5.4), P(-2, -1)])
                                : QuackArt.smooth([P(-1.9, -1), P(-3.1, 6), P(-2.5, 13), P(0, 18.4), P(2.4, 13), P(2.8, 6), P(1.8, -1)])
            let inner = flopped ? QuackArt.smooth([P(0.9, 1), P(1.1, 6), P(-0.2, 9.4), P(-2.2, 9.6), P(-0.9, 5.6), P(-0.8, 1)])
                                : QuackArt.smooth([P(-0.8, 1), P(-1.5, 7), P(-1.0, 12.4), P(0.1, 15.2), P(1.1, 12.4), P(1.4, 7), P(0.8, 1)])
            QuackArt.outline(ctx, [shape])
            fur(ctx, [shape], f, box: R(-10, -1, 13, 20), seed: 301) { EasterArt.fill(ctx, inner, blush.with(0.9)) }
        }
    }

    /// A waistcoat with gold buttons, on whatever the context is clipped to.
    private static func waistcoat(_ ctx: CGContext, _ c: RGBA, from y0: CGFloat, to y1: CGFloat, opening x: CGFloat, lean: CGFloat) {
        ctx.saveGState()
        ctx.clip(to: R(-20, y0, 40, y1 - y0))
        fillRect(ctx, R(-20, y0, 40, y1 - y0), c)
        fillRect(ctx, R(-20, y0, 40, 1.1), c.scaled(0.76))
        fillPoly(ctx, [P(x - 1.6, y1), P(x + 4.6, y1), P(x + lean + 0.6, y0 + 5)], RGBA(0xFFFDF6))
        QuackArt.crease(ctx, [P(x + lean + 0.6, y0 + 5), P(x + lean, y0)], c.scaled(0.66), 0.5)
        for k in 0..<2 { fillCircle(ctx, P(x + lean - 1.0, y0 + 1.9 + CGFloat(k) * 2.5), 0.62, EasterArt.gold) }
        ctx.restoreGState()
    }

    enum Gait { case stand, hop(CFTimeInterval), still }

    /// A rabbit on its hind legs, side on and facing right. What it carries hangs from its paw.
    static func rabbit(_ f: Fur, coat: RGBA? = nil, holding: QuackArt.Part? = nil, gait: Gait = .stand, high: CGFloat = 9, scale: CGFloat) -> CALayer {
        let root = plainLayer(), all = plainLayer()
        root.addSublayer(shadow(26, scale: scale))
        root.addSublayer(all)
        let foot = part("foot-\(f.name)", R(-5, -4, 18, 7), scale: scale) { ctx in
            let s = QuackArt.smooth([P(-3, 1.4), P(-3.8, -1.0), P(0, -2.5), P(8.6, -2.5), P(11.2, -1.2), P(9.6, 0.8), P(4, 1.8)])
            QuackArt.outline(ctx, [s])
            fur(ctx, [s], f, box: R(-4, -2.5, 15, 4.4), seed: 302)
        }.layer(at: P(-2.6, 2.7))
        let bodyKey = "body-\(f.name)-\(coat?.key ?? 0)"
        let body = part(bodyKey, R(-15.5, 0.5, 27, 26), scale: scale) { ctx in
            let tail = QuackArt.ellipse(P(-10.8, 7.6), 3.4, 3.2)
            let b = QuackArt.smooth([P(-6, 2.4), P(-10, 7), P(-9.6, 14), P(-6.4, 21), P(-1, 25), P(4, 24.4), P(7.4, 19.4), P(9.2, 12.5), P(7.6, 5.4), P(4, 2.0)])
            QuackArt.outline(ctx, [tail, b])
            fur(ctx, [tail], .white, box: R(-14.4, 4.2, 7, 7), seed: 303)
            fur(ctx, [b], f, box: R(-10.4, 2, 20, 23), seed: 304) {
                EasterArt.fill(ctx, QuackArt.ellipse(P(5.6, 10.6), 5, 8.6), RGBA(0xFFFDF8, 0.72))
                if let coat { waistcoat(ctx, coat, from: 8.2, to: 24, opening: 5.4, lean: 1.4) }
                QuackArt.crease(ctx, [P(0.6, 3.2), P(3.2, 7.6), P(-1.6, 11), P(-6.4, 9.2)], RGBA(0x3A2A4A, coat == nil ? 0.3 : 0), 0.5)      // the haunch
            }
            if coat != nil {
                QuackArt.outline(ctx, [QuackArt.ellipse(P(6.3, 23.4), 2.3, 1.7)], width: 0.4)
                EasterArt.bow(ctx, P(6.3, 23.4), 2.4, EasterArt.pink)
            }
        }.layer(at: .zero)
        let head = plainLayer()
        head.position = P(1.2, 23)
        let behind = ear(f, flopped: true, scale: scale).layer(at: P(-1.6, 9.6)), front = ear(f, flopped: false, scale: scale).layer(at: P(1.2, 10.2))
        let face = part("face-\(f.name)", R(-8.5, -3, 24, 16), scale: scale) { ctx in
            let skull = QuackArt.ellipse(P(2.4, 5), 7.5, 6.3), muzzle = QuackArt.ellipse(P(8.0, 3.1), 3.9, 3.2)
            QuackArt.outline(ctx, [skull, muzzle])
            fillRect(ctx, R(8.4, -1.7, 1.9, 2.4), QuackArt.ink)
            fillRect(ctx, R(8.7, -1.4, 1.3, 2.2), .white)                                       // teeth
            fur(ctx, [skull, muzzle], f, box: R(-5.2, -1.4, 17.4, 12.8), seed: 305) {
                EasterArt.fill(ctx, QuackArt.ellipse(P(8.6, 2.6), 4, 3), RGBA(0xFFFDF8, 0.72))
                fillCircle(ctx, P(4.4, 2.2), 1.9, blush.with(0.45))
            }
            QuackArt.crease(ctx, [P(7.0, 1.3), P(8.9, 0.8), P(10.6, 2.2), P(11.2, 3.6)], QuackArt.ink.with(0.8), 0.5)
            for dy: CGFloat in [-0.6, 0.5] { QuackArt.crease(ctx, [P(8, 2.6 + dy * 0.4), P(11, 2.2 + dy), P(14, 1.6 + dy * 2)], RGBA(0x6A607A, 0.5), 0.25) }
            EasterArt.fill(ctx, QuackArt.ellipse(P(11.3, 4.6), 1.25, 1.0), RGBA(0xE8708E))
            EasterArt.fill(ctx, QuackArt.ellipse(P(5.4, 6.5), 1.25, 1.75), RGBA(0x14101E))
            fillCircle(ctx, P(5.0, 7.2), 0.42, .white)
        }.layer(at: .zero)
        head.addSublayer(behind)
        head.addSublayer(front)
        head.addSublayer(face)
        let arm = part("arm-\(f.name)", R(-3, -9, 13, 12), scale: scale) { ctx in
            let s = QuackArt.smooth([P(-1.8, 1), P(-1.6, -2.6), P(3, -6), P(6.6, -6.6), P(8.2, -4.8), P(6.8, -3), P(3.6, -2), P(1.8, 1)])
            QuackArt.outline(ctx, [s])
            fur(ctx, [s], f, box: R(-2, -7, 10, 8), seed: 306)
        }.layer(at: P(1.8, 18.4))
        if let holding { arm.insertSublayer(holding.layer(at: P(3 + 6.6, 9 - 4.9)), at: 0) }      // a part's own corner is at (-3, -9)
        all.addSublayer(foot)
        all.addSublayer(body)
        all.addSublayer(head)
        all.addSublayer(arm)
        switch gait {
        case .hop(let period):
            QuackPose.loop(all, "transform.translation.y", arc.map { $0 * high }, period: period, ease: false)
            QuackPose.loop(all, "transform.rotation.z", [0.1, 0.14, 0.08, 0, -0.06, -0.12, -0.14, -0.1, 0, 0.04, 0, 0.1], period: period, ease: false)
            QuackPose.loop(all, "transform.scale.y", [1, 1.05, 1.04, 1.02, 1, 1, 1.01, 1.03, 0.97, 0.88, 0.94, 1], period: period, ease: false)
            QuackPose.loop(foot, "transform.rotation.z", [0, -0.8, -0.9, -0.6, -0.2, 0.2, 0.35, 0.25, 0, 0, 0, 0], period: period, ease: false)
            QuackPose.loop(behind, "transform.rotation.z", [0.35, 0.6, 0.7, 0.6, 0.4, 0.1, -0.1, -0.2, 0.0, 0.4, 0.5, 0.35], period: period, ease: false)
            QuackPose.loop(front, "transform.rotation.z", [0.1, 0.4, 0.5, 0.4, 0.2, -0.05, -0.2, -0.25, 0.0, 0.25, 0.25, 0.1], period: period, phase: 0.04, ease: false)
            QuackPose.loop(arm, "transform.rotation.z", [0, 0.15, 0.2, 0.15, 0, -0.1, -0.2, -0.15, 0.05, 0.1, 0.05, 0], period: period, ease: false)
        case .stand:
            QuackPose.loop(head, "transform.rotation.z", [0, 0.05, 0, -0.04, 0], period: 3.1)
            QuackPose.loop(front, "transform.rotation.z", [0.05, 0.05, 0.25, 0.02, 0.05, 0.05], period: 3.7)
            QuackPose.loop(behind, "transform.rotation.z", [0.3, 0.42, 0.3], period: 2.7)
            QuackPose.loop(all, "transform.translation.y", [0, 0.5, 0], period: 2.3)
        case .still:
            behind.transform = CATransform3DMakeRotation(0.3, 0, 0, 1)
        }
        return root
    }

    /// The same rabbit as one still picture, for crowds: whoever uses it does the moving.
    static func stillRabbit(_ f: Fur, front: Bool, scale: CGFloat) -> CALayer {
        let box = R(-19, -5, 40, 58)
        let bmp = ArtCache.bitmap("easter-still-\(f.name)-\(front)-\(Int(scale * 100))") {
            makeBitmap(box.width, box.height, scale: scale) { ctx in
                ctx.translateBy(x: -box.minX, y: -box.minY)
                (front ? rabbitFront(f, feet: false, scale: scale) : rabbit(f, gait: .still, scale: scale)).render(in: ctx)
            }
        }
        return QuackArt.Part(bmp: bmp, origin: P(-box.minX, -box.minY)).layer(at: .zero)
    }

    /// A rabbit seen from the front, sitting up. `wave` has it waving one paw.
    static func rabbitFront(_ f: Fur, coat: RGBA? = nil, wave: Bool = false, feet: Bool = true, scale: CGFloat) -> CALayer {
        let root = plainLayer()
        if feet {
            root.addSublayer(shadow(26, scale: scale))
            for d: CGFloat in [-1, 1] {
                root.addSublayer(part("pad-\(f.name)-\(d > 0)", R(-6, -4, 12, 8), scale: scale) { ctx in
                    let s = QuackArt.ellipse(.zero, 4.8, 2.7, rot: d * 0.1)
                    QuackArt.outline(ctx, [s])
                    fur(ctx, [s], f, box: R(-5, -3, 10, 6), seed: 311) { EasterArt.fill(ctx, QuackArt.ellipse(P(0, -0.2), 2.4, 1.3), blush.with(0.8)) }
                }.layer(at: P(d * 5.6, 2.8)))
            }
        }
        for d: CGFloat in [-1, 1] {
            let waving = wave && d > 0
            let a = part("paw-\(f.name)-\(d > 0)", R(-5, -11, 10, 13), scale: scale) { ctx in
                let s = QuackArt.ellipse(P(d * 1.2, -4.6), 2.5, 5.4, rot: d * 0.3)
                QuackArt.outline(ctx, [s])
                fur(ctx, [s], f, box: R(-4, -10, 8, 11), seed: 312)
            }.layer(at: P(d * 7.6, 18.6))
            if waving { QuackPose.loop(a, "transform.rotation.z", [2.1, 2.9, 2.1], period: 0.7) }
            root.addSublayer(a)
        }
        root.insertSublayer(part("front-\(f.name)-\(coat?.key ?? 0)", R(-12, 0, 24, 26), scale: scale) { ctx in
            let b = QuackArt.ellipse(P(0, 12.4), 9.8, 11.6)
            QuackArt.outline(ctx, [b])
            fur(ctx, [b], f, box: R(-10, 1, 20, 23), seed: 313) {
                EasterArt.fill(ctx, QuackArt.ellipse(P(0, 9.6), 5.8, 8.4), RGBA(0xFFFDF8, 0.75))
                if let coat { waistcoat(ctx, coat, from: 7.6, to: 24, opening: -1.5, lean: 0.9) }
            }
        }.layer(at: .zero), at: feet ? 3 : 0)
        let head = plainLayer()
        head.position = P(0, 21)
        for (d, flopped) in [(CGFloat(-1), true), (CGFloat(1), false)] {
            let e = ear(f, flopped: flopped, scale: scale).layer(at: P(d * 3.9, 12.4))
            QuackPose.loop(e, "transform.rotation.z", flopped ? [0.1, 0.24, 0.1] : [-0.16, -0.16, 0.02, -0.18, -0.16], period: flopped ? 2.7 : 3.9)
            head.addSublayer(e)
        }
        head.addSublayer(part("mug-\(f.name)", R(-12.5, -3, 25, 18), scale: scale) { ctx in
            let skull = QuackArt.ellipse(P(0, 6.8), 8.9, 7.2), jowl = QuackArt.ellipse(P(0, 3.6), 7.6, 4.8)
            QuackArt.outline(ctx, [skull, jowl])
            fillRect(ctx, R(-1.7, -2.3, 3.4, 3.2), QuackArt.ink)
            fillRect(ctx, R(-1.35, -2, 1.25, 3), .white)
            fillRect(ctx, R(0.1, -2, 1.25, 3), .white)
            fur(ctx, [skull, jowl], f, box: R(-9, -1.2, 18, 15.2), seed: 314) {
                for d: CGFloat in [-1, 1] {
                    fillCircle(ctx, P(d * 6, 3.8), 2.1, blush.with(0.5))
                    EasterArt.fill(ctx, QuackArt.ellipse(P(d * 2.3, 2.6), 3.0, 2.4), RGBA(0xFFFDF8, 0.85))
                }
            }
            QuackArt.crease(ctx, [P(-3.4, 1.8), P(-1.8, 0.7), P(0, 2.4), P(1.8, 0.7), P(3.4, 1.8)], QuackArt.ink.with(0.8), 0.5)
            EasterArt.fill(ctx, QuackArt.smooth([P(-1.5, 4.9), P(0, 5.3), P(1.5, 4.9), P(0, 3.2)]), RGBA(0xE8708E))
            for d: CGFloat in [-1, 1] {
                for dy: CGFloat in [-0.5, 0.6] { QuackArt.crease(ctx, [P(d * 3.6, 3 + dy * 0.4), P(d * 7.5, 3 + dy), P(d * 11.2, 2.6 + dy * 2.2)], RGBA(0x6A607A, 0.45), 0.25) }
                EasterArt.fill(ctx, QuackArt.ellipse(P(d * 4.0, 8.0), 1.35, 1.9), RGBA(0x14101E))
                fillCircle(ctx, P(d * 4.0 - 0.4, 8.8), 0.45, .white)
            }
        }.layer(at: .zero))
        QuackPose.loop(head, "transform.rotation.z", [-0.05, 0.05, -0.05], period: 3.3)
        root.addSublayer(head)
        return root
    }

    // MARK: - Poultry

    /// A chick, side on, facing right: about 13 tall. `hat` leaves it with a piece of shell on its head.
    static func chick(walking: Bool, hat: EasterArt.Coat? = nil, period: CFTimeInterval = 0.3, scale: CGFloat) -> CALayer {
        let root = plainLayer(), all = plainLayer()
        root.addSublayer(shadow(11, scale: scale))
        for i in 0..<2 {
            let leg = part("chickleg", R(-2, -4, 5, 5), scale: scale) { ctx in
                ctx.setLineCap(.round)
                for (c, w) in [(QuackArt.ink, CGFloat(1.5)), (beak, CGFloat(0.7))] { strokeLine(ctx, [P(0, 0), P(0, -2.9), P(1.9, -2.9)], c, w) }
            }.layer(at: P(i == 0 ? -1.2 : 1.1, 3.4))
            root.addSublayer(leg)
            if walking { QuackPose.loop(leg, "transform.rotation.z", [-0.6, 0.6, -0.6], period: period, phase: CGFloat(i) * 0.5, ease: false) }
        }
        root.addSublayer(all)
        all.addSublayer(part("chick", R(-7.5, 1.5, 16, 14), scale: scale) { ctx in
            let body = QuackArt.smooth([P(-3.4, 2.8), P(-5.4, 5.2), P(-6.8, 8.4), P(-3.8, 7.8), P(-1, 8.0), P(0.6, 11.6), P(3.4, 13.2), P(6, 11.6), P(6.2, 8.8), P(4.6, 6.6), P(4, 3.8), P(1, 2.4)])
            let bk = QuackArt.smooth([P(5.9, 11.0), P(8.2, 9.8), P(5.9, 8.9)])
            QuackArt.outline(ctx, [body, bk], width: 0.45)
            EasterArt.soft(ctx, [bk], beak.scaled(1.15), beak.scaled(0.9))
            QuackArt.cloth(ctx, [body], box: R(-6.8, 2.4, 13, 11), top: chickTop, bottom: chickBottom, seed: 321) { fillCircle(ctx, P(4.2, 8.9), 0.95, RGBA(0xF79A5A, 0.5)) }
            fillCircle(ctx, P(4.1, 10.8), 0.72, RGBA(0x14101E))
            fillCircle(ctx, P(3.9, 11.1), 0.24, .white)
            QuackArt.crease(ctx, [P(2.6, 13.2), P(2.0, 14.6)], chickBottom, 0.5)
            QuackArt.crease(ctx, [P(3.2, 13.3), P(3.4, 14.8)], chickBottom, 0.5)
        }.layer(at: .zero))
        let wing = part("chickwing", R(-5, -3, 7, 5), scale: scale) { ctx in
            let w = QuackArt.smooth([P(0.8, 0.8), P(-1.4, 1.0), P(-4.2, -0.4), P(-2, -2.0), P(0.6, -1.2)])
            QuackArt.outline(ctx, [w], width: 0.3)
            EasterArt.soft(ctx, [w], RGBA(0xFFE070), RGBA(0xE8AC28))
        }.layer(at: P(0.6, 6.4))
        all.addSublayer(wing)
        QuackPose.loop(wing, "transform.rotation.z", walking ? [0, -0.9, 0] : [0, 0, -0.5, 0, 0, 0], period: walking ? period : 2.3)
        if let hat {
            all.addSublayer(part("chickhat-\(hat.look)-\(hat.base.key)", R(-5, -2.5, 10, 8), scale: scale) { ctx in
                ctx.translateBy(x: 0, y: -2.6)
                EasterArt.shell(ctx, 11.5, hat, cut: 0.12, upper: true, tint: EasterArt.asIs, edge: 0.4)
            }.layer(at: P(3.2, 12.2)))
        }
        QuackPose.loop(all, "transform.translation.y", walking ? [0, 0.9, 0] : [0, 0.25, 0], period: walking ? period * 0.5 : 1.3)
        return root
    }

    /// A chick's head and shoulders from the front, for coming out of an egg. Hinge at the bottom; 11 tall, 11 wide.
    static func chickFront(scale: CGFloat) -> QuackArt.Part {
        part("chickfront", R(-7.5, -1, 15, 15), scale: scale) { ctx in
            let b = QuackArt.smooth([P(-5.4, 0), P(-5.6, 5.4), P(-4.2, 9.4), P(0, 11.4), P(4.2, 9.4), P(5.6, 5.4), P(5.4, 0)])
            QuackArt.outline(ctx, [b], width: 0.45)
            QuackArt.cloth(ctx, [b], box: R(-5.6, 0, 11.2, 11.4), top: chickTop, bottom: chickBottom, seed: 322) {
                for d: CGFloat in [-1, 1] { fillCircle(ctx, P(d * 3.6, 5.2), 1.1, RGBA(0xF79A5A, 0.5)) }
            }
            let bk = QuackArt.smooth([P(-1.5, 6.0), P(0, 6.9), P(1.5, 6.0), P(0, 4.3)])
            QuackArt.outline(ctx, [bk], width: 0.3)
            EasterArt.fill(ctx, bk, beak)
            for d: CGFloat in [-1, 1] {
                fillCircle(ctx, P(d * 2.3, 7.4), 0.85, RGBA(0x14101E))
                fillCircle(ctx, P(d * 2.3 - 0.25, 7.8), 0.28, .white)
            }
            for dx: CGFloat in [-0.9, 0.1, 1.0] { QuackArt.crease(ctx, [P(dx * 0.5, 11.2), P(dx * 1.5, 13.2)], chickBottom, 0.5) }
        }
    }

    /// An egg that hatches over and over again: a lid of shell goes up, there is somebody under it, and down it comes.
    /// `h` is how tall the egg is; the origin is the middle of its foot.
    static func hatching(_ coat: EasterArt.Coat, _ h: CGFloat, phase: CGFloat, period: CFTimeInterval = 6.5, scale: CGFloat) -> CALayer {
        let root = plainLayer(), cut: CGFloat = 0.06
        let key = "\(coat.look)-\(coat.base.key)-\(coat.a.key)-\(Int(h * 10))"
        let box = R(-h * 0.45, -h * 0.55, h * 0.9, h * 1.1), centre = P(0, h * 0.48)
        let inside = part("hatchin-\(key)", box, scale: scale) { ctx in                              // the dark of the inside, behind the chick
            ctx.saveGState()
            ctx.clip(to: R(-h, -h, h * 2, h * (1 + cut) + h * 0.02))
            EasterArt.fill(ctx, EasterArt.eggPath(.zero, h * 0.98), RGBA(0x6A5064))
            ctx.restoreGState()
        }.layer(at: centre)
        let riser = plainLayer()
        riser.position = P(0, h * 0.1)
        let body = EasterFolk.chickFront(scale: scale).layer(at: .zero)
        let k = h / 21
        body.transform = CATransform3DMakeScale(k, k, 1)
        riser.addSublayer(body)
        riser.addSublayer(part("hatchtop-\(key)", box, scale: scale) { ctx in EasterArt.shell(ctx, h, coat, cut: cut, upper: true, tint: EasterArt.asIs, edge: 0.45) }
            .layer(at: P(0, centre.y - h * 0.1)))
        let below = part("hatchlow-\(key)", box, scale: scale) { ctx in EasterArt.shell(ctx, h, coat, cut: cut, upper: false, tint: EasterArt.asIs, edge: 0.45) }.layer(at: centre)
        for l in [inside, riser, below] { root.addSublayer(l) }
        let up = h * 0.34
        QuackPose.loop(riser, "transform.translation.y", [0, 0, 0, up, up * 0.94, up, up * 0.94, up, 0, 0], period: period, phase: phase)
        QuackPose.loop(riser, "transform.rotation.z", [0, 0, 0, 0.1, -0.16, -0.16, 0.16, 0.1, 0, 0], period: period, phase: phase)
        QuackPose.loop(root, "transform.rotation.z", [0, 0.05, -0.05, 0, 0, 0, 0, 0, 0, 0], period: period, phase: phase)
        return root
    }

    /// A hen, stepping along: about 26 tall.
    static func hen(scale: CGFloat) -> CALayer {
        let root = plainLayer(), all = plainLayer()
        root.addSublayer(shadow(24, scale: scale))
        for i in 0..<2 {
            let leg = part("henleg", R(-3, -8, 8, 9), scale: scale) { ctx in
                ctx.setLineCap(.round)
                for (c, w) in [(QuackArt.ink, CGFloat(2.0)), (beak, CGFloat(1.0))] { strokeLine(ctx, [P(0, 0), P(0, -6.2), P(3.4, -6.2)], c, w) }
            }.layer(at: P(i == 0 ? -2 : 2, 7))
            root.addSublayer(leg)
            QuackPose.loop(leg, "transform.rotation.z", [-0.5, 0.5, -0.5], period: 0.62, phase: CGFloat(i) * 0.5, ease: false)
        }
        root.addSublayer(all)
        all.addSublayer(part("hen", R(-17, 4, 31, 20), scale: scale) { ctx in
            let tail = QuackArt.smooth([P(-9, 12), P(-15.4, 15.6), P(-15.8, 20.4), P(-11.8, 20.2), P(-10.6, 22.4), P(-7, 20), P(-4.6, 15)])
            let body = QuackArt.smooth([P(-10, 13), P(-10.6, 9), P(-6, 5.6), P(2, 5.2), P(8.6, 8.4), P(11, 14), P(8.6, 19.4), P(3.6, 19), P(0, 14.4), P(-5, 15)])
            QuackArt.outline(ctx, [tail, body])
            QuackArt.cloth(ctx, [tail], box: R(-16, 12, 12, 11), top: RGBA(0xD8895A), bottom: RGBA(0x7A3A20), seed: 331)
            QuackArt.cloth(ctx, [body], box: R(-11, 5, 22, 15), top: RGBA(0xF4D8B4), bottom: RGBA(0xB87848), seed: 332) {
                for i in 0..<9 { QuackArt.crease(ctx, [P(3 + hash01(i, 3) * 6, 8 + hash01(i, 4) * 9), P(3.8 + hash01(i, 3) * 6, 7.2 + hash01(i, 4) * 9), P(4.6 + hash01(i, 3) * 6, 8 + hash01(i, 4) * 9)], RGBA(0x8A4A28, 0.5), 0.35) }
            }
            let wing = QuackArt.smooth([P(3, 13.6), P(-2, 14.6), P(-8, 12), P(-5, 8.6), P(1.4, 8.6)])
            QuackArt.outline(ctx, [wing], width: 0.4)
            QuackArt.cloth(ctx, [wing], box: R(-8, 8, 11, 7), top: RGBA(0xE0A070), bottom: RGBA(0x9A5A34), seed: 333)
        }.layer(at: .zero))
        let head = part("henhead", R(-5, -3, 14, 13), scale: scale) { ctx in
            let comb = QuackArt.smooth([P(-2.6, 5.4), P(-2.8, 8.2), P(-1, 7.2), P(0.4, 9.2), P(1.8, 7.2), P(3.4, 7.8), P(3, 5)])
            let skull = QuackArt.ellipse(P(0.4, 2.4), 3.9, 3.9), bk = QuackArt.smooth([P(3.7, 3.6), P(7.2, 2.0), P(3.8, 0.9)]), wattle = QuackArt.ellipse(P(3.6, -0.8), 1.2, 1.7)
            QuackArt.outline(ctx, [comb, skull, bk, wattle], width: 0.5)
            EasterArt.soft(ctx, [comb, wattle], RGBA(0xF0505A), RGBA(0xB82434))
            QuackArt.cloth(ctx, [skull], box: R(-3.6, -1.6, 8, 8), top: RGBA(0xFBE6C8), bottom: RGBA(0xD8A070), seed: 334)
            EasterArt.fill(ctx, bk, beak)
            fillCircle(ctx, P(1.9, 3.2), 0.85, RGBA(0x14101E))
            fillCircle(ctx, P(1.65, 3.5), 0.28, .white)
        }.layer(at: P(7, 18.6))
        all.addSublayer(head)
        QuackPose.loop(head, "transform.translation.x", [-1.3, 1.6, -1.3], period: 0.62)
        QuackPose.loop(all, "transform.translation.y", [0, 0.8, 0], period: 0.31)
        return root
    }

    // MARK: - Eggs on the march

    enum Job { case flag, drum, trumpet, late }

    /// An egg with legs, and something to do in the band: about 27 tall without its hat, facing right.
    static func bandsman(_ coat: EasterArt.Coat, _ job: Job, scale: CGFloat) -> CALayer {
        let root = plainLayer(), all = plainLayer()
        let stride: CFTimeInterval = 0.56
        root.addSublayer(shadow(20, scale: scale))
        for i in 0..<2 {
            let leg = part("eggleg", R(-3, -9, 10, 11), scale: scale) { ctx in
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(0, 0), P(0, -6)], QuackArt.ink, 1.5)
                let boot = QuackArt.smooth([P(-1.6, -5), P(-1.7, -7.8), P(4.4, -7.8), P(4.6, -6.2), P(1.4, -5)])
                QuackArt.outline(ctx, [boot], width: 0.3)
                EasterArt.soft(ctx, [boot], RGBA(0x7A4AB0), RGBA(0x4A2A78))
            }.layer(at: P(i == 0 ? -3.2 : 3, 8))
            root.addSublayer(leg)
            QuackPose.loop(leg, "transform.rotation.z", [-0.55, 0.9, -0.55], period: stride, phase: CGFloat(i) * 0.5)
        }
        root.addSublayer(all)
        let h: CGFloat = 23
        all.addSublayer(part("bandsman-\(coat.look)-\(coat.base.key)-\(job)", R(-12, 4, 26, 36), scale: scale) { ctx in
            EasterArt.egg(ctx, P(0, 6 + h / 2), h, coat, tint: EasterArt.asIs, edge: 0.5)
            EasterArt.fill(ctx, QuackArt.ellipse(P(3.2, 19.4), 4.4, 3.8), RGBA(0xFFFDF6))                        // a clear patch for a face
            for x: CGFloat in [2.2, 5.2] { EasterArt.fill(ctx, QuackArt.ellipse(P(x, 20.6), 0.75, 1.1), RGBA(0x14101E)) }
            if job == .late { QuackArt.crease(ctx, [P(2.4, 17.4), P(4, 18), P(5.4, 17.3)], QuackArt.ink, 0.5) } else { QuackArt.crease(ctx, [P(2.0, 18.2), P(3.8, 17.1), P(5.6, 18.2)], QuackArt.ink, 0.5) }
            if job == .late {                                                                                    // somebody has had a bump
                strokeLine(ctx, [P(-5.6, 24), P(-3, 22), P(-4, 19.6), P(-1.6, 18)], QuackArt.ink, 0.55)
                ctx.saveGState()
                ctx.translateBy(x: -3.4, y: 21)
                ctx.rotate(by: 0.7)
                fillRound(ctx, R(-3.4, -1.1, 6.8, 2.2), 1, RGBA(0xF0C8A0))
                fillRect(ctx, R(-1, -1.1, 2, 2.2), RGBA(0xE0A878))
                ctx.restoreGState()
                return
            }
            let hat = CGPath(roundedRect: R(-3.9, 27.4, 8.6, 7.4), cornerWidth: 1, cornerHeight: 1, transform: nil), peak = QuackArt.ellipse(P(3.6, 27.6), 3.2, 0.9)
            let plume = QuackArt.smooth([P(-0.4, 34.6), P(-1.6, 37.6), P(0.6, 39.4), P(2.2, 37.4), P(1.2, 34.6)])
            QuackArt.outline(ctx, [hat, peak, plume], width: 0.45)
            EasterArt.soft(ctx, [hat], RGBA(0xF06A9A), RGBA(0xB83A70))
            fillRect(ctx, R(-3.9, 28.6, 8.6, 1.2), EasterArt.gold)
            EasterArt.fill(ctx, peak, RGBA(0x2A1A3A))
            EasterArt.soft(ctx, [plume], .white, EasterArt.butter)
        }.layer(at: .zero))
        switch job {
        case .flag:
            let pole = part("bandflag", R(-2, -12, 24, 44), scale: scale) { ctx in
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(0, -10), P(0, 30)], QuackArt.ink, 1.7)
                strokeLine(ctx, [P(0, -10), P(0, 30)], RGBA(0xE8C890), 0.8)
                let cloth = QuackArt.smooth([P(0.6, 29), P(6, 30.4), P(12, 28.4), P(19.6, 29.6), P(19, 23.4), P(19.6, 17.6), P(12, 16.2), P(6, 18.2), P(0.6, 17)])
                QuackArt.outline(ctx, [cloth], width: 0.4)
                EasterArt.soft(ctx, [cloth], EasterArt.butter, EasterArt.butter.scaled(0.88))
                EasterArt.rabbitFace(ctx, P(9.8, 23.2), 4.8, RGBA(0xE0588C))
            }.layer(at: P(8.6, 15))
            QuackPose.loop(pole, "transform.rotation.z", [-0.1, -0.02, -0.1], period: stride)
            all.addSublayer(pole)
        case .drum:
            all.addSublayer(part("banddrum", R(-7, -7, 14, 14), scale: scale) { ctx in
                let side = CGPath(roundedRect: R(-5.6, -4.6, 11.2, 8.6), cornerWidth: 1.4, cornerHeight: 1.4, transform: nil)
                QuackArt.outline(ctx, [side], width: 0.45)
                fillRound(ctx, R(-5.6, -4.6, 11.2, 8.6), 1.4, EasterArt.sky)
                strokeLine(ctx, [P(-5.4, -3.6), P(-3.6, 3), P(-1.8, -3.6), P(0, 3), P(1.8, -3.6), P(3.6, 3), P(5.4, -3.6)], .white, 0.5)
                fillRect(ctx, R(-5.6, 2.8, 11.2, 1.3), EasterArt.gold)
                fillRect(ctx, R(-5.6, -4.6, 11.2, 1.3), EasterArt.gold)
            }.layer(at: P(10.4, 11.5)))
            for i in 0..<2 {
                let stick = part("bandstick", R(-1, -1.5, 10, 4), scale: scale) { ctx in
                    ctx.setLineCap(.round)
                    strokeLine(ctx, [P(0, 0), P(7, 0)], QuackArt.ink, 1.3)
                    fillCircle(ctx, P(7.4, 0), 1.2, QuackArt.ink)
                    fillCircle(ctx, P(7.4, 0), 0.8, .white)
                }.layer(at: P(5.4, 17.6 + CGFloat(i)))
                QuackPose.loop(stick, "transform.rotation.z", [0.5, -0.24, 0.5], period: stride * 0.5, phase: CGFloat(i) * 0.5)
                all.addSublayer(stick)
            }
        case .trumpet:
            let horn = part("bandhorn", R(-1, -5, 17, 10), scale: scale) { ctx in
                ctx.setLineCap(.round)
                let bell = QuackArt.smooth([P(8, 0.7), P(12, 1.8), P(14.4, 4), P(14.4, -4), P(12, -1.8), P(8, -0.7)])
                strokeLine(ctx, [P(0, 0), P(9, 0)], QuackArt.ink, 2.2)
                QuackArt.outline(ctx, [bell], width: 0.45)
                strokeLine(ctx, [P(0, 0), P(9, 0)], EasterArt.gold, 1.2)
                strokeLine(ctx, [P(3, -1.8), P(7, -1.8)], EasterArt.gold.scaled(0.8), 0.9)
                EasterArt.soft(ctx, [bell], RGBA(0xFFE08A), EasterArt.gold.scaled(0.85))
            }.layer(at: P(6.8, 17.6))
            QuackPose.loop(horn, "transform.rotation.z", [0.1, 0.34, 0.1], period: stride * 2)
            all.addSublayer(horn)
        case .late: break
        }
        QuackPose.loop(all, "transform.translation.y", [0, 1.5, 0], period: stride * 0.5)
        QuackPose.loop(all, "transform.rotation.z", job == .late ? [-0.14, 0.1, -0.14] : [-0.05, 0.05, -0.05], period: stride)
        return root
    }

    // MARK: - People, in the street's own units: a grown one is about 33 tall

    /// Somebody walking to the right in a hat they are very pleased with, or standing about looking for eggs.
    static func stroller(_ i: Int, tall h: CGFloat = 33, child: Bool = false, walking: Bool = true, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let root = plainLayer(), all = plainLayer()
        let coat = [RGBA(0x6FB7E0), RGBA(0xF2A0BE), RGBA(0x9A86D8), RGBA(0xF4D27A), RGBA(0x86C8A4), RGBA(0xF0906E)][i % 6]
        let skin = r.pick([RGBA(0xEDC2A2), RGBA(0xC68A62), RGBA(0x8A5A3C), RGBA(0xF4D4BC)])
        let hair = r.pick([RGBA(0x3A241A), RGBA(0xB8682E), RGBA(0x1C1620), RGBA(0xD8C8B8)])
        let skirt = i % 2 == 0, step = CFTimeInterval(child ? 0.72 : 0.95)
        let key = "stroller-\(i)-\(child)-\(Int(h))-\(skin.key)-\(hair.key)"
        root.addSublayer(shadow(h * 0.5, scale: scale))
        for k in 0..<2 {
            let leg = part("strleg-\(skirt)-\(Int(h))-\(skirt ? skin.key : 0)", R(-h * 0.08, -h * 0.5, h * 0.24, h * 0.52), scale: scale) { ctx in
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(0, 0), P(0, -h * 0.4)], skirt ? skin.scaled(0.9) : RGBA(0x3A4468), h * (skirt ? 0.06 : 0.1))
                fillRound(ctx, R(-h * 0.05, -h * 0.46, h * 0.16, h * 0.06), h * 0.03, RGBA(0x3A2430))
            }.layer(at: P(k == 0 ? -h * 0.03 : h * 0.03, h * 0.46))
            if walking { QuackPose.loop(leg, "transform.rotation.z", [-0.42, 0.42, -0.42], period: step, phase: CGFloat(k) * 0.5) }
            root.addSublayer(leg)
        }
        root.addSublayer(all)
        var hr = r.fork()
        all.addSublayer(part(key, R(-h * 0.5, h * 0.2, h, h * 1.1), scale: scale) { ctx in
            let hip = skirt ? h * 0.24 : h * 0.36
            let body = QuackArt.smooth([P(-h * (skirt ? 0.2 : 0.12), hip), P(-h * 0.1, h * 0.56), P(-h * 0.1, h * 0.72), P(0, h * 0.77), P(h * 0.1, h * 0.72), P(h * 0.1, h * 0.56), P(h * (skirt ? 0.2 : 0.12), hip), P(0, hip - h * 0.015)])
            EasterArt.soft(ctx, [body], coat.mix(.white, 0.2), coat.scaled(0.78))
            if skirt { strokeLine(ctx, [P(-h * 0.19, hip + h * 0.05), P(0, hip + h * 0.035), P(h * 0.19, hip + h * 0.05)], RGBA(0xFFFFFF, 0.7), h * 0.02) }
            fillRect(ctx, R(-h * 0.11, h * 0.53, h * 0.22, h * 0.025), coat.scaled(0.6))
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(-h * 0.02, h * 0.7), P(h * 0.03, h * 0.56), P(h * 0.15, h * 0.56)], coat.scaled(0.68), h * 0.075)
            fillCircle(ctx, P(h * 0.17, h * 0.56), h * 0.035, skin)
            fillRect(ctx, R(-h * 0.025, h * 0.74, h * 0.05, h * 0.06), skin.scaled(0.85))
            fillCircle(ctx, P(-h * 0.02, h * 0.855), h * 0.098, hair)
            fillCircle(ctx, P(h * 0.012, h * 0.845), h * 0.088, skin)
            fillCircle(ctx, P(h * 0.1, h * 0.84), h * 0.018, skin.scaled(0.92))
            fillCircle(ctx, P(h * 0.055, h * 0.86), h * 0.011, RGBA(0x1A1020))
            if child {                                                                                          // ears on a band, and a basket of their own
                for d: CGFloat in [-1, 1] { EasterArt.fill(ctx, QuackArt.ellipse(P(d * h * 0.045, h * 1.05), h * 0.034, h * 0.13, rot: d * -0.16), .white) }
                for d: CGFloat in [-1, 1] { EasterArt.fill(ctx, QuackArt.ellipse(P(d * h * 0.045, h * 1.04), h * 0.015, h * 0.09, rot: d * -0.16), blush) }
                strokeLine(ctx, [P(-h * 0.085, h * 0.9), P(0, h * 0.955), P(h * 0.085, h * 0.9)], RGBA(0xE0588C), h * 0.035)
                EasterArt.basket(ctx, P(h * 0.2, h * 0.34), width: h * 0.24, eggs: (0..<4).map { EasterArt.coat($0 + i * 3, 77) }, tint: EasterArt.asIs)
            } else if i % 4 == 3 {                                                                              // a topper, with an egg on it
                fillRound(ctx, R(-h * 0.15, h * 0.905, h * 0.32, h * 0.03), h * 0.015, RGBA(0x5A4A7A))
                fillRect(ctx, R(-h * 0.09, h * 0.925, h * 0.2, h * 0.2), RGBA(0x5A4A7A))
                fillRect(ctx, R(-h * 0.09, h * 0.935, h * 0.2, h * 0.045), EasterArt.butter)
                EasterArt.egg(ctx, P(h * 0.07, h * 1.0), h * 0.13, EasterArt.coat(i, 9), rot: -0.3, tint: EasterArt.asIs)
            } else {
                EasterArt.bonnet(ctx, P(0, h * 0.92), h * (0.52 + 0.1 * CGFloat(i % 3)), band: EasterArt.pastels[(i + 2) % 5], tint: EasterArt.asIs, rng: &hr)
                if i % 3 == 0 { EasterArt.egg(ctx, P(0, h * 1.13), h * 0.13, EasterArt.coat(i, 8), tint: EasterArt.asIs) }
                if i % 3 == 1 { for s in EasterArt.sittingRabbit(P(0, h * 1.07), h * 0.17) { EasterArt.fill(ctx, s, .white) } }
            }
        }.layer(at: .zero))
        if walking {
            QuackPose.loop(all, "transform.translation.y", [0, h * 0.022, 0], period: step * 0.5)
            QuackPose.loop(all, "transform.rotation.z", [-0.02, 0.02, -0.02], period: step)
        } else {                                                        // has a look in the grass, and straightens up again
            QuackPose.loop(all, "transform.rotation.z", [0, 0, -0.3, -0.34, -0.3, 0, 0.03, 0], period: CFTimeInterval(r.range(4.5, 7)), phase: r.unit())
        }
        return root
    }
}
