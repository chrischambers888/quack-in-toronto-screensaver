import AppKit
import QuartzCore

/// What Quack gets up to in summer.
enum SummerActs {

    private static var dry: Bool { Env.weather.precip == .none && !Env.weather.thunder }

    static var all: [Act] {
        var list: [Act] = []
        if dry {
            list += [.anywhere("summer-cone", cone), .anywhere("summer-ball", juggle), Act(name: "summer-wheel", place: isWheel, start: ride)]
            if !Env.isNight {
                list += [.anywhere("summer-sprinkler", sprinkler), .at("summer-nap", place: "summer-chair", nap),
                         .at("summer-castle", place: "summer-sand", castle), .at("summer-float", place: "pool", float)]
            }
        }
        if SummerSky.fireworkNight { list.append(.anywhere("summer-fireworks", watch)) }
        return list
    }

    // MARK: - Helpers

    /// An animation that starts at `t`, for a layer that goes where he goes: pairs of seconds and values.
    private static func move(_ l: CALayer, _ keyPath: String, _ keys: [(CFTimeInterval, CGFloat)], at t: CFTimeInterval, curves: [CAMediaTimingFunctionName]? = nil) {
        guard let end = keys.last?.0, end > 0 else { return }
        let a = CAKeyframeAnimation(keyPath: keyPath)
        a.values = keys.map { NSNumber(value: Double($0.1)) }
        a.keyTimes = keys.map { NSNumber(value: $0.0 / end) }
        if let curves { a.timingFunctions = curves.map { CAMediaTimingFunction(name: $0) } }
        a.duration = end
        a.beginTime = t
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.add(a, forKey: keyPath)
    }

    /// Puts something on him and leaves the rest of what he has on alone.
    private static func add(_ w: Wear, to d: QuackDirector, for seconds: CGFloat) {
        d.put(on: d.outfit.filter { $0.slot != w.slot } + [w], for: seconds)
    }
    private static func takeOff(_ w: Wear, from d: QuackDirector) {
        guard d.outfit.contains(where: { $0.name == w.name }) else { return }
        d.outfit.removeAll { $0.name == w.name }
        d.dress()
    }

    /// Drops flying off him, `from` seconds into the script's present.
    private static func shower(_ d: QuackDirector, at t: CFTimeInterval, y: CGFloat = 20, count: Int = 14, for seconds: CFTimeInterval = 0.8) {
        let bmp = SummerArt.cached("drop", d.kit.scale) { makeBitmap(4, 4, scale: d.kit.scale) { ctx in
            fillCircle(ctx, P(2, 2), 1.7, RGBA(0x3A8AC8, 0.7))
            fillCircle(ctx, P(1.8, 2.2), 1.2, RGBA(0xE4F8FF))
        } }
        let group = plainLayer()
        for i in 0..<count {
            let l = centeredImageLayer(bmp, center: P(0, y)), a = CGFloat(i) / CGFloat(count) * .pi * 1.3 - 0.15 * .pi, far = d.rng.range(18, 32), lag = CFTimeInterval(d.rng.range(0, 0.35)) * seconds
            l.opacity = 0
            move(l, "transform.translation.x", [(0, cos(a) * 9), (seconds * 0.6, cos(a) * far)], at: t + lag, curves: [.easeOut])
            move(l, "transform.translation.y", [(0, sin(a) * 9), (seconds * 0.25, sin(a) * far * 0.8 + 4), (seconds * 0.6, sin(a) * far * 0.6 - 16)], at: t + lag, curves: [.easeOut, .easeIn])
            move(l, "opacity", [(0, 0), (0.03, 1), (seconds * 0.45, 1), (seconds * 0.6, 0)], at: t + lag)
            group.addSublayer(l)
        }
        d.fx.addSublayer(group)
        d.after(max(0, t - d.scene.now) + seconds + 0.2) { group.removeFromSuperlayer() }
    }

    // MARK: - Ice cream

    /// Two scoops. He throws the top one up for joy, and it comes down on his head.
    private static func cone(_ d: QuackDirector, _ s: QuackDirector.Script) {
        s.pose(.front)
        s.face(1)
        s.cue { [unowned d] in d.carry(SummerGear.twoScoops, for: 60) }
        s.hop(4, 0.34, at: 0.15)
        s.stand(0.9)
        for _ in 0..<3 {                                                     // a lick each
            s.key(.tilt, [(0, 0), (0.22, 0.17), (0.34, 0.2), (0.5, 0.05), (0.62, 0)])
            s.stand(0.72)
        }
        s.hop(13, 0.5, at: 0.1)
        let up = s.t + 0.34, flight: CFTimeInterval = 1.15
        s.cue(0.05) { [unowned d] in
            let part = QuackArt.part(R(-7, -6.5, 14, 13), scale: d.kit.scale) { ctx in
                let b = QuackArt.ellipse(.zero, 5.4, 4.7)
                QuackArt.outline(ctx, [b])
                ctx.addPath(b)
                ctx.setFillColor(RGBA(SummerGear.strawberry).cg)
                ctx.fillPath()
                fillEllipse(ctx, R(-3.4, 0.8, 3.4, 2.2), RGBA(0xFFFFFF, 0.5))
            }
            let l = part.layer(at: P(0, 0))
            l.opacity = 0
            move(l, "transform.translation.x", [(0, -16), (flight, 0)], at: up)
            move(l, "transform.translation.y", [(0, 32), (flight * 0.5, 88), (flight, 42)], at: up, curves: [.easeOut, .easeIn])
            move(l, "transform.rotation.z", [(0, 0), (flight, -5)], at: up)
            move(l, "opacity", [(0, 1), (flight - 0.02, 1), (flight, 0)], at: up)
            d.fx.addSublayer(l)
            d.after(up - d.scene.now + flight + 0.1) { l.removeFromSuperlayer() }
        }
        s.cue(0.34) { [unowned d] in d.carry(SummerGear.oneScoop, for: 30) }
        s.stand(0.34)
        s.key(.tilt, [(0.1, 0), (0.4, 0.07), (0.9, -0.03), (flight, 0)])      // where has it gone?
        s.stand(flight)
        s.cue { [unowned d] in add(SummerGear.scoop, to: d, for: 24) }
        s.key(.sy, [(0, 1), (0.08, 0.78), (0.24, 1.07), (0.36, 1)])
        s.key(.sx, [(0, 1), (0.08, 1.15), (0.24, 0.96), (0.36, 1)])
        s.stand(1.3)
        s.wobble(0.12, times: 4, each: 0.1)
        s.stand(1.1)
        s.hop(5, 0.36)                                                       // it might have been worse
        s.stand(1)
        s.still = true
    }

    // MARK: - The beach ball

    /// Keeps it up with his head, and catches it at the end.
    private static func juggle(_ d: QuackDirector, _ s: QuackDirector.Script) {
        s.pose(.front)
        s.face(1)
        let top: CGFloat = 47.5, beat: CFTimeInterval = 0.74, bounces = 7
        let t0 = s.t + 0.5
        var xs: [(CFTimeInterval, CGFloat)] = [(0, -15)], ys: [(CFTimeInterval, CGFloat)] = [(0, 14)], curves: [CAMediaTimingFunctionName] = []
        var t: CFTimeInterval = 0.1, lean: [(CFTimeInterval, CGFloat)] = [(0, 0)]
        xs.append((t, -15))
        ys.append((t, 14))
        curves.append(.linear)
        var spots: [CGFloat] = []
        for i in 0...bounces { spots.append(i == 0 || i == bounces ? 0 : d.rng.range(-5.5, 5.5)) }
        for i in 0...bounces {
            let high: CGFloat = i == bounces ? 62 : 26 + 6 * CGFloat(i % 3), long = beat * (i == bounces ? 1.55 : 1)
            ys.append((t + long * 0.5, top + high))
            t += long
            ys.append((t, i == bounces ? 13.5 : top))
            xs.append((t, i == bounces ? -18.8 : spots[i]))
            curves += [.easeOut, .easeIn]
            if i < bounces {
                let at = t - 0.02
                s.key(.sy, [(0.5 + at, 1), (0.5 + at + 0.07, 0.9), (0.5 + at + 0.2, 1.05), (0.5 + at + 0.32, 1)])
                lean.append((0.5 + at, spots[i] * -0.013))
            }
        }
        lean.append((t, 0.04))
        lean.append((t + 0.3, 0))
        s.key(.tilt, lean.map { ($0.0 + ($0.0 > 0 ? 0 : 0.4), $0.1) })
        let whole = t
        s.cue(0.1) { [unowned d] in
            let holder = plainLayer(), l = SummerGear.ball(8.4, scale: d.kit.scale).layer(at: .zero)
            move(holder, "transform.translation.x", xs, at: t0)
            move(holder, "transform.translation.y", ys, at: t0, curves: curves)
            move(l, "transform.rotation.z", [(0, 0), (whole, -8 * .pi)], at: t0)
            holder.addSublayer(l)
            d.fx.addSublayer(holder)
            d.pop(holder, at: t0 - 0.4)
            d.after(t0 - d.scene.now + whole) { [weak d] in
                holder.removeFromSuperlayer()
                d?.carry(SummerGear.beachBall, for: 26)
            }
        }
        s.stand(0.5 + whole)
        s.hop(7, 0.42, at: 0.15)
        s.stand(1.1)
        s.still = true
    }

    // MARK: - The sprinkler

    private static func sprinkler(_ d: QuackDirector, _ s: QuackDirector.Script) {
        let t0 = s.t, foot = P(s.p.x + 66, QuackDirector.ground + 0.6)
        s.cue { [unowned d] in
            let group = plainLayer(), art = plainLayer()
            for p in SummerArt.sprinkler(at: .zero, scale: d.scene.pixelScale * Layout.nearZoom * 0.9) { art.addSublayer(p.layer) }
            art.transform = CATransform3DMakeScale(0.9, 0.9, 1)
            group.addSublayer(art)
            d.leave(group, at: foot, since: t0)
            d.pop(art, at: t0)
        }
        s.pose(.walk)
        s.face(1)
        s.key(.lift, [(0, 0), (0.15, 5), (0.3, 0)])
        s.pose(.front)
        s.stand(0.9)
        for i in 0..<2 {
            let way: CGFloat = i == 0 ? 1 : -1, t1 = s.t + 0.85
            s.move(62 * way + (i == 0 ? 0 : 6), speed: 50, as: .run)
            s.cue(-0.6) { [unowned d] in shower(d, at: t1 - 0.2) }
            s.hop(10, 0.44, at: 0)
            s.move(44 * way, speed: 46, as: .run)
            s.stand(0.12)
        }
        // and stands right in it
        s.move(46, speed: 34, as: .run)
        s.pose(.front)
        let t2 = s.t
        s.cue { [unowned d] in
            shower(d, at: t2 + 0.2, y: 30, count: 16, for: 1.3)
            shower(d, at: t2 + 1.2, y: 30, count: 16, for: 1.3)
        }
        s.key(.tilt, [(0, 0), (0.4, 0.1), (1, -0.1), (1.6, 0.1), (2.1, 0)])
        s.hop(5, 0.36, at: 0.5)
        s.hop(5, 0.36, at: 1.3)
        s.stand(2.3)
        s.move(64, speed: 30, as: .run)
        s.pose(.front)
        let t3 = s.t
        s.cue { [unowned d] in shower(d, at: t3 + 0.1, count: 18, for: 1) }   // a good shake
        s.wobble(0.16, times: 9, each: 0.07)
        s.stand(1.3)
        s.still = true
    }

    // MARK: - At the beach

    /// Forty winks in the white chair, until a gull takes him for a post.
    private static func nap(_ d: QuackDirector, _ s: QuackDirector.Script, _ spot: Spot) {
        s.go(to: spot.abs, speed: 23)
        s.pose(.front)
        s.face(1)
        s.stand(0.3)
        s.leap(toY: spot.y + 4.5, arc: 13, over: 0.5)
        s.key(.sy, [(0, 1), (0.1, 0.88), (0.3, 1), (0.8, 0.95), (1.8, 0.985), (2.8, 0.95), (3.8, 0.985), (4.8, 0.95), (5.6, 0.95), (5.7, 1.1), (5.9, 1)])
        s.key(.tilt, [(0.4, 0), (1, 0.09), (5.6, 0.09), (5.72, -0.06), (5.9, 0)])
        let t0 = s.t
        s.cue(0.1) { [unowned d] in
            let zed = ArtCache.bitmap("summer-zed-\(Int(d.kit.scale * 100))") {
                makeBitmap(11, 11, scale: d.kit.scale) { ctx in
                    let line = [P(2.4, 8.6), P(8.2, 8.6), P(2.8, 2.4), P(8.8, 2.4)]
                    ctx.setLineJoin(.round)
                    ctx.setLineCap(.round)
                    strokeLine(ctx, line, QuackArt.ink, 3)
                    strokeLine(ctx, line, RGBA(0xFFFFFF), 1.6)
                }
            }
            let group = plainLayer()
            for i in 0..<5 {
                let l = centeredImageLayer(zed, center: P(9, 40)), at = t0 + 0.9 + CFTimeInterval(i) * 0.85
                l.opacity = 0
                move(l, "transform.translation.x", [(0, 0), (0.6, 9), (1.2, 7), (1.8, 16)], at: at)
                move(l, "transform.translation.y", [(0, 0), (1.8, 30)], at: at)
                move(l, "transform.scale", [(0, 0.5), (1.8, 1.25)], at: at)
                move(l, "opacity", [(0, 0), (0.25, 1), (1.2, 1), (1.8, 0)], at: at)
                group.addSublayer(l)
            }
            d.fx.addSublayer(group)
            d.after(5.5) { group.removeFromSuperlayer() }

            // down comes the gull, which thinks better of it when the post gets up
            let bird = plainLayer(), stand = SummerBeach.gull(scale: d.kit.scale).layer(at: .zero)
            stand.transform = CATransform3DMakeScale(-1.35, 1.35, 1)
            bird.addSublayer(stand)
            bird.opacity = 0
            let land = t0 + 3.1, off = t0 + 5.66
            move(bird, "opacity", [(0, 0), (0.05, 1)], at: land)
            move(bird, "transform.translation.x", [(0, 120), (1, -1), (off - land, -1), (off - land + 1.5, -170)], at: land, curves: [.easeOut, .linear, .easeIn])
            move(bird, "transform.translation.y", [(0, 130), (1, 35.6), (off - land, 35.6), (off - land + 1.5, 190)], at: land, curves: [.easeOut, .linear, .easeIn])
            move(stand, "transform.rotation.z", [(0, 0.5), (0.8, 0.5), (1, 0), (1.5, 0), (1.62, 0.5), (1.74, 0), (1.9, 0.5), (2.02, 0), (off - land, 0), (off - land + 0.2, -0.6), (off - land + 1.5, -0.6)], at: land)
            // its wings are only out when it is in the air
            let wings = plainLayer()
            let wing = ArtCache.bitmap("summer-napwing-\(Int(d.kit.scale * 100))") {
                makeBitmap(12, 24, scale: d.kit.scale, tone: Light.figure) { ctx in
                    let p = QuackArt.smooth([P(2, 1), P(9, 1), P(8.4, 9), P(5.4, 17), P(1.4, 22.6), P(1.6, 14)])
                    QuackArt.outline(ctx, [p], width: 0.5)
                    ctx.addPath(p)
                    ctx.setFillColor(RGBA(0xB4BCCA).cg)
                    ctx.fillPath()
                }
            }
            for k: CGFloat in [0, 2.4] {
                let w = imageLayer(wing, origin: .zero)
                w.anchorPoint = CGPoint(x: 0.5, y: 0.04)
                w.position = P(1 + k, 10)
                QuackPose.loop(w, "transform.scale.y", [1, -0.6, 1], period: 0.36, phase: k * 0.03)
                wings.addSublayer(w)
            }
            move(wings, "opacity", [(0, 1), (0.95, 1), (1.05, 0), (off - land, 0), (off - land + 0.05, 1), (off - land + 1.5, 1)], at: land)
            bird.addSublayer(wings)
            d.fx.addSublayer(bird)
            d.after(off - d.scene.now + 1.6) { bird.removeFromSuperlayer() }
        }
        s.stand(5.66)
        s.hop(9, 0.4)
        s.wobble(0.1, times: 4)
        s.stand(1.2)
        s.leap(toY: QuackDirector.ground, arc: 8, over: 0.45)
        s.stand(0.3)
        s.still = true
    }

    /// Builds a castle, and is very pleased with it for about a second.
    private static func castle(_ d: QuackDirector, _ s: QuackDirector.Script, _ spot: Spot) {
        s.go(to: spot.abs, speed: 23)
        s.leap(toY: spot.y, arc: 5, over: 0.3)
        s.pose(.back)
        s.face(1)
        d.patting(s, for: 3.8)
        let t0 = s.t, at = P(s.p.x + 20, spot.y + 0.4), lands = t0 + 6.3
        s.cue { [unowned d] in
            let scale = d.scene.pixelScale * Layout.nearZoom
            let whole = ArtCache.bitmap("summer-castle-\(Int(scale * 100))") { makeBitmap(34, 34, scale: scale, tone: Light.near) { ctx in
                let sand = SummerArt.c(0xE4C080), lit = SummerArt.c(0xF6DEA6), dark = SummerArt.c(0xB48E54)
                fillEllipse(ctx, R(1, 0, 32, 5), dark.with(0.6))
                func tower(_ x: CGFloat, _ w: CGFloat, _ h: CGFloat) {
                    fillRect(ctx, R(x, 2, w, h), sand)
                    fillRect(ctx, R(x, 2, w * 0.3, h), lit)
                    fillRect(ctx, R(x + w * 0.7, 2, w * 0.3, h), dark)
                    for i in 0..<3 { fillRect(ctx, R(x - 0.4 + CGFloat(i) * (w + 0.8 - 1.8) / 2, 2 + h, 1.8, 1.8), sand) }
                }
                tower(7, 20, 9)
                tower(3, 7, 14)
                tower(24, 7, 14)
                tower(12, 10, 19)
                fillRound(ctx, R(14.6, 2, 4.8, 7), 2.3, dark)
                for p in [P(5.6, 11), P(26.6, 11), P(16.2, 15)] { fillRound(ctx, R(p.x, p.y, 1.8, 3), 0.8, dark) }
                strokeLine(ctx, [P(17, 22), P(17, 32)], SummerArt.c(0x8A6238), 0.7)
                fillPoly(ctx, [P(17.3, 32), P(17.3, 27.4), P(24, 29.7)], SummerArt.c(0xE8303E))
            } }
            let heap = ArtCache.bitmap("summer-heap-\(Int(scale * 100))") { makeBitmap(44, 14, scale: scale, tone: Light.near) { ctx in
                fillEllipse(ctx, R(1, 0, 42, 6), SummerArt.c(0xB48E54, 0.6))
                ctx.addPath(QuackArt.smooth([P(3, 2), P(9, 6.4), P(16, 6), P(22, 8.6), P(29, 6), P(36, 6.6), P(41, 2), P(22, 0.6)]))
                ctx.setFillColor(SummerArt.c(0xE8C888).cg)
                ctx.fillPath()
                strokeLine(ctx, [P(9, 5.6), P(16, 5.4), P(22, 7.8), P(28, 5.6)], SummerArt.c(0xFBE8B8), 1)
                strokeLine(ctx, [P(25, 6), P(35, 9.4)], SummerArt.c(0x8A6238), 0.7)
                fillPoly(ctx, [P(35.4, 9.4), P(33.6, 5.2), P(39.6, 5)], SummerArt.c(0xE8303E))
            } }
            let group = plainLayer(), up = imageLayer(whole, origin: P(-17, 0)), flat = imageLayer(heap, origin: P(-22, 0))
            up.anchorPoint = CGPoint(x: 0.5, y: 0)
            up.position = .zero
            move(up, "transform.scale.y", [(0, 0.04), (0.9, 0.3), (1.2, 0.3), (2, 0.62), (2.3, 0.62), (3.3, 1.05), (3.6, 1), (lands - t0, 1), (lands - t0 + 0.09, 0.14)], at: t0)
            move(up, "opacity", [(0, 1), (lands - t0 + 0.07, 1), (lands - t0 + 0.1, 0)], at: t0)
            move(flat, "opacity", [(0, 0), (0.06, 0), (0.09, 1)], at: lands)
            group.addSublayer(up)
            group.addSublayer(flat)
            d.leave(group, at: at, since: t0, inFront: true)

            // the ball comes in over his head, does the damage, and is gone
            let street = plainLayer(), ball = SummerGear.ball(9, scale: d.kit.scale).layer(at: .zero)
            ball.opacity = 0
            let fly: CFTimeInterval = 1.05
            move(ball, "opacity", [(0, 0), (0.02, 1)], at: lands - fly)
            move(street, "transform.translation.x", [(0, -170), (fly, 0), (fly + 0.9, 74), (fly + 1.7, 126), (fly + 3, 300)], at: lands - fly)
            move(street, "transform.translation.y", [(0, 96), (fly * 0.4, 124), (fly, 10), (fly + 0.45, 50), (fly + 0.9, 7), (fly + 1.3, 24), (fly + 1.7, 7), (fly + 3, 7)], at: lands - fly,
                 curves: [.easeOut, .easeIn, .easeOut, .easeIn, .easeOut, .easeIn, .linear])
            move(ball, "transform.rotation.z", [(0, 0), (fly + 3, -16)], at: lands - fly)
            street.addSublayer(ball)
            let carrier = plainLayer()
            carrier.addSublayer(street)
            d.leave(carrier, at: at, since: t0, inFront: true)
            d.after(lands - d.scene.now + 3.2) { carrier.removeFromSuperlayer() }

            // sand everywhere
            let grain = ArtCache.bitmap("summer-grain") { makeBitmap(4, 4, scale: 4, tone: Light.near) { ctx in fillCircle(ctx, P(2, 2), 1.6, SummerArt.c(0xE8C888)) } }
            for i in 0..<12 {
                let g = centeredImageLayer(grain, center: P(0, 6)), a = CGFloat(i) / 11 * .pi, far = d.rng.range(14, 26)
                g.opacity = 0
                move(g, "opacity", [(0, 0), (0.02, 1), (0.5, 1), (0.7, 0)], at: lands)
                move(g, "transform.translation.x", [(0, 0), (0.7, cos(a) * far)], at: lands)
                move(g, "transform.translation.y", [(0, 0), (0.3, sin(a) * far * 0.9 + 3), (0.7, -5)], at: lands, curves: [.easeOut, .easeIn])
                group.addSublayer(g)
            }
        }
        s.stand(4)
        s.pose(.front)
        s.hop(8, 0.45, at: 0.2)
        s.hop(5, 0.36, at: 0.8)
        s.stand(2.3)
        s.hop(6, 0.3)                                                        // what was that?
        s.key(.tilt, [(0.5, 0), (0.7, -0.12), (1.5, -0.12), (1.7, 0)])       // he looks at where it was
        s.stand(2)
        s.pose(.back)
        s.key(.sy, [(0.3, 1), (0.6, 0.94), (1.1, 0.94), (1.3, 1)])           // and sighs
        s.stand(1.4)
        s.leap(toY: QuackDirector.ground, arc: 5, over: 0.35)
        s.pose(.front)
        s.stand(0.3)
        s.still = true
    }

    // MARK: - The pool in the square

    private static func float(_ d: QuackDirector, _ s: QuackDirector.Script, _ spot: Spot) {
        s.go(to: spot.abs - 46, speed: 23)
        s.pose(.front)
        s.face(1)
        s.cue { [unowned d] in add(SummerGear.ring, to: d, for: 60) }
        s.key(.sx, [(0, 1), (0.1, 1.12), (0.3, 1)])
        s.stand(0.9)
        let inAt = s.t + 0.5, afloat: CFTimeInterval = 6.4
        s.leap(toY: QuackDirector.ground + 4.4, arc: 17, over: 0.5, dx: 22)
        s.cue(-0.3) { [unowned d] in
            shower(d, at: inAt, y: 4, count: 18, for: 1.1)
            // the water in front of him, which hides his feet, and the rings that go out from him
            let scale = d.kit.scale
            let front = ArtCache.bitmap("summer-water-\(Int(scale * 100))") { makeBitmap(60, 13, scale: scale, tone: Light.near) { ctx in
                clipped(ctx, to: [P(0, 0), P(60, 0), P(60, 7.4), P(50, 8.4), P(44, 7), P(30, 5.6), P(16, 7), P(10, 8.4), P(0, 7.4)]) {
                    for i in 0..<9 { let k = 1 - CGFloat(i) * 0.06; fillEllipse(ctx, R(30 - 29 * k, 5 - 6 * k, 58 * k, 12 * k), RGBA(0x2E6C9C, 0.3)) }
                }
                for (x, y, w) in [(CGFloat(10), CGFloat(5.6), CGFloat(15)), (34, 4.6, 17), (20, 2.4, 20)] { fillEllipse(ctx, R(x, y, w, 0.9), RGBA(0xD8F0FF, 0.65)) }
            } }
            let ring = ArtCache.bitmap("summer-ripple-\(Int(scale * 100))") { makeBitmap(64, 15, scale: scale) { ctx in
                ctx.setStrokeColor(RGBA(0xE8F8FF, 0.8).cg)
                ctx.setLineWidth(0.8)
                ctx.strokeEllipse(in: R(1, 1, 62, 13))
            } }
            let water = plainLayer()
            water.opacity = 0
            move(water, "opacity", [(0, 0), (0.12, 1), (afloat, 1), (afloat + 0.1, 0)], at: inAt - 0.05)
            water.addSublayer(centeredImageLayer(front, center: P(0, 2)))
            for i in 0..<2 {
                let l = centeredImageLayer(ring, center: P(0, 4)), g = CAAnimationGroup(), grow = CABasicAnimation(keyPath: "transform.scale"), fade = CABasicAnimation(keyPath: "opacity")
                grow.fromValue = 0.6
                grow.toValue = 1.7
                fade.fromValue = 0.9
                fade.toValue = 0
                g.animations = [grow, fade]
                g.duration = 2.4
                g.repeatCount = .infinity
                g.timeOffset = 1.2 * CFTimeInterval(i)
                l.add(g, forKey: "spread")
                water.addSublayer(l)
            }
            d.fx.addSublayer(water)
            d.after(inAt - d.scene.now + afloat + 0.2) { water.removeFromSuperlayer() }
        }
        // he bobs, and turns a little, and drifts
        var bob: [(CFTimeInterval, CGFloat)] = [(0, 0), (0.15, -4)], roll: [(CFTimeInterval, CGFloat)] = [(0, 0)]
        for i in 1...5 {
            let t = CFTimeInterval(i) * 1.15
            bob.append((t - 0.5, i % 2 == 0 ? 0.6 : 1.4))
            bob.append((t, -1.2))
            roll.append((t, i % 2 == 0 ? 0.08 : -0.08))
        }
        bob.append((afloat - 0.1, 0))
        roll.append((afloat - 0.1, 0))
        s.key(.lift, bob)
        s.key(.tilt, roll)
        s.shift(dx: 64, toY: s.p.y, over: afloat)
        s.leap(toY: QuackDirector.ground, arc: 15, over: 0.5, dx: 20)
        let out = s.t
        s.cue(-0.2) { [unowned d] in shower(d, at: out, count: 18, for: 1.1) }
        s.wobble(0.15, times: 9, each: 0.07)
        s.stand(1.3)
        s.cue(9) { [weak d] in if let d { takeOff(SummerGear.ring, from: d) } }
        s.still = true
    }

    // MARK: - The big wheel

    private static func isWheel(_ k: Spot.Kind) -> Bool { if case .place("summer-wheel") = k { return true } else { return false } }

    /// He hops into a car as it comes by the platform, is seen going up in it, and comes down from the top by balloon.
    private static func ride(_ d: QuackDirector, _ s: QuackDirector.Script, _ now: CFTimeInterval) -> Bool {
        guard let spot = d.spot(s, now, isWheel), let wheel = SummerFair.wheels.last(where: { $0.plan === d.plan && abs($0.abs - spot.abs) < 1 }) else { return false }
        let trip = SummerFair.turn / 2
        // the wheel has to stay in the picture until he is down again
        let walk = CFTimeInterval(abs(d.holderX(spot.abs, at: s.t) - s.p.x) / 20)
        guard d.holderX(spot.abs, at: s.t + walk + trip + 7) > 90 else { return false }
        d.used.insert(spot.id)
        s.go(to: spot.abs, speed: 23)
        s.leap(toY: spot.y, arc: 7, over: 0.35)
        s.pose(.back)
        s.face(1)
        // the next car to be at the bottom, once he is ready
        let ready = s.t + 0.9, n = SummerFair.seats
        var best = 0, wait = Double.infinity
        for i in 0..<n {
            let w = CFTimeInterval((2 * .pi - SummerFair.carAngle(i, at: ready)) / (2 * .pi)) * SummerFair.turn
            if w < wait { (best, wait) = (i, w) }
        }
        guard best < wheel.cars.count else { return false }
        let board = ready + wait, top = board + trip, car = wheel.cars[best]
        s.hop(4, 0.3, at: 0.2)
        s.stand(board - 0.22 - s.t)
        s.hop(6, 0.44)
        s.key(.sx, [(0, 1), (0.22, 0.76)])
        s.key(.sy, [(0.2, 0.76)])
        s.stand(0.22)
        s.pose(nil)
        s.key(.sx, [(0, 0.76), (0.01, 1)])                                       // nobody sees him get his width back
        s.cue(-0.5) { [weak d] in
            guard let d else { return }
            // the Quack in the car is a second one, behind the front of the tub; there is room for nobody else
            let rider = QuackPose(.front, kit: d.kit), sway = plainLayer(), k = QuackDirector.size * 0.94
            rider.wear(d.wearing)
            sway.addSublayer(rider.layer)
            sway.transform = CATransform3DMakeScale(k, k, 1)
            sway.position = P(0, -28.4)
            sway.opacity = 0
            QuackPose.loop(rider.layer, "transform.rotation.z", [-0.05, 0.06, -0.05], period: 2.6)
            move(sway, "opacity", [(0, 0), (0.02, 1), (trip - 0.02, 1), (trip, 0)], at: board)
            car.insertSublayer(sway, at: 0)
            SummerFair.empty(car, scale: d.scene.pixelScale * Layout.nearZoom)
            d.after(top - d.scene.now + 0.3) { sway.removeFromSuperlayer() }
        }
        // out of sight, he goes round with it
        let summit = P(d.holderX(spot.abs, at: top), SummerFair.topY - 28.4)
        s.jump(to: summit, arc: 0, over: trip)
        s.pose(.front)
        let fall: CFTimeInterval = 4.6, t1 = s.t
        s.cue(-0.2) { [unowned d] in
            d.carry(nil, for: 1)
            let l = SummerFair.bunch(scale: d.kit.scale)
            l.position = P(-15, 9)
            let sway = plainLayer()
            sway.addSublayer(l)
            QuackPose.loop(l, "transform.rotation.z", [-0.05, 0.07, -0.05], period: 2.2)
            d.fx.addSublayer(sway)
            sway.opacity = 0
            move(sway, "opacity", [(0, 0), (0.01, 1)], at: t1)
            // he lets go as he lands, and away they go
            move(sway, "transform.translation.y", [(0, 0), (fall + 0.3, 0), (fall + 4, 560)], at: t1, curves: [.linear, .easeIn])
            move(sway, "transform.translation.x", [(0, 0), (fall + 0.3, 0), (fall + 4, 60)], at: t1, curves: [.linear, .easeIn])
            d.after(t1 - d.scene.now + fall + 4.1) { sway.removeFromSuperlayer() }
        }
        s.key(.tilt, [(0, 0), (0.5, 0.1), (1.6, -0.1), (2.7, 0.1), (3.8, -0.07), (fall, 0)])
        let drop = s.p.y - QuackDirector.ground
        s.hop(9, 0.5)
        s.shift(dx: 18, toY: s.p.y - drop * 0.12, over: fall * 0.2)
        s.shift(dx: 30, toY: QuackDirector.ground + drop * 0.07, over: fall * 0.64)
        s.shift(dx: 5, toY: QuackDirector.ground, over: fall * 0.16)
        s.key(.sy, [(0, 1), (0.08, 0.88), (0.24, 1.04), (0.36, 1)])
        s.stand(0.9)
        s.hop(7, 0.42)
        s.stand(1)
        s.still = true
        return true
    }

    // MARK: - Fireworks

    /// He stops to watch, and hops at the big ones.
    private static func watch(_ d: QuackDirector, _ s: QuackDirector.Script) {
        s.pose(.front)
        s.key(.tilt, [(0.3, 0), (0.5, 0.1), (0.9, 0.1), (1.1, 0)])           // did you hear that?
        s.cue { [unowned d] in _ = SummerSky.fireworks(d.scene, at: d.scene.now) }
        s.stand(1.3)
        s.pose(.back)
        s.face(1)
        // head back: he leans away from us, which from behind makes him a little shorter and wider
        s.key(.sy, [(0, 1), (0.5, 0.93), (11, 0.93), (11.4, 1)])
        s.key(.sx, [(0, 1), (0.5, 1.04), (11, 1.04), (11.4, 1)])
        s.key(.tilt, [(0, 0), (1, 0.07), (2.6, 0.07), (3.2, -0.07), (5, -0.07), (5.6, 0.06), (7.4, 0.06), (8, -0.05), (10, -0.05), (10.6, 0)])
        for t in [2.9, 5.3, 7.7] { s.key(.lift, [(t, 0), (t + 0.15, 5), (t + 0.32, 0)]) }
        s.stand(11.5)
        s.pose(.front)
        s.hop(8, 0.44, at: 0.1)
        s.hop(8, 0.44, at: 0.6)
        s.stand(1.4)
        s.still = true
    }
}
