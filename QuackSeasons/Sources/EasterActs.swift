import AppKit
import QuartzCore

// What Quack gets up to at Easter. Positions `dx` along the street are in the storefronts' units; anything in `fx`
// is in his own, which are `QuackDirector.size` as big.

private func easterPoints(_ pts: [CGPoint]) -> [NSValue] { pts.map { NSValue(point: $0) } }

extension QuackDirector {

    static var easterActs: [Act] {
        [
            .anywhere("easterHunt") { $0.easterHunt($1) },
            .anywhere("easterBrood") { $0.easterBrood($1) },
            .anywhere("easterRace") { $0.easterRace($1) },
            .anywhere("easterJuggle") { $0.easterJuggle($1) },
            Act(name: "easterRoll", outing: true) { d, s, _ in
                guard s.p.x < d.W * 0.72 else { return false }
                d.easterRoll(s)
                return true
            },
            Act(name: "easterTrail", outing: true) { d, s, _ in
                d.easterTrail(s)
                d.chain = [{ d, now in d.easterStuffed(now); return true }]
                return true
            },
            .anywhere("easterHop") { $0.easterHop($1) },
            .outing("easterPeek", ahead: false, [{ d, now in d.easterPeek(now); return true }]),
            .at("easterDip", place: "easterBasket") { $0.easterDip($1, $2) },
        ]
    }

    // MARK: - Helpers

    /// Nothing in his hands, not even the basket.
    private static let easterEmpty = Carry("easterEmpty") { _, _ in nil }

    /// One more for the basket.
    private func easterKeep(_ n: Int = 1) {
        if let e = Env.dressing as? EasterDressing { e.found = min(7, e.found + n) }
        carry(nil, for: 1)
    }

    /// Wraps something drawn in his units, so that it can stand on the street and still be animated in its own right.
    private func easterStage(_ content: CALayer, _ k: CGFloat = 1, flipped: Bool = false) -> CALayer {
        let box = plainLayer()
        box.addSublayer(content)
        box.transform = CATransform3DMakeScale((flipped ? -1 : 1) * k * QuackDirector.size, k * QuackDirector.size, 1)
        return box
    }

    private func easterKeys(_ l: CALayer, _ path: String, _ values: [CGFloat], _ times: [CGFloat]? = nil, at t: CFTimeInterval, for dur: CFTimeInterval, ease: Bool = false) {
        let a = CAKeyframeAnimation(keyPath: path)
        a.values = values.map { NSNumber(value: Double($0)) }
        if let times { a.keyTimes = times.map { NSNumber(value: Double($0)) } }
        if ease { a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: max(1, values.count - 1)) }
        a.duration = dur
        a.beginTime = t
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.add(a, forKey: "easter-\(path)")
    }

    private func easterEgg(_ coat: EasterArt.Coat, _ h: CGFloat, scale m: CGFloat = 1) -> CALayer {
        EasterFolk.part("loose-\(coat.look)-\(coat.base.key)-\(coat.a.key)-\(Int(h))", R(-h * 0.5, -h * 0.58, h, h * 1.16), scale: kit.scale * m) { EasterArt.egg($0, .zero, h, coat, tint: EasterArt.asIs, edge: 0.5) }.layer(at: .zero)
    }

    /// Sends an egg through the air from one point beside him to another, turning over as it goes.
    private func easterToss(_ coat: EasterArt.Coat, _ h: CGFloat, from a: CGPoint, to b: CGPoint, arc: CGFloat, over dur: CFTimeInterval, at t: CFTimeInterval, turns: CGFloat = 1) {
        let l = easterEgg(coat, h)
        let p = CAKeyframeAnimation(keyPath: "position")
        p.values = easterPoints((0...12).map { let u = CGFloat($0) / 12; return P(lerp(a.x, b.x, u), lerp(a.y, b.y, u) + arc * 4 * u * (1 - u)) })
        p.duration = dur
        p.beginTime = t
        p.fillMode = .both
        p.isRemovedOnCompletion = false
        l.position = b
        l.add(p, forKey: "toss")
        easterKeys(l, "transform.rotation.z", [0, -turns * 2 * .pi], at: t, for: dur)
        fx.addSublayer(l)
        after(max(0.05, t + dur - scene.now)) { l.removeFromSuperlayer() }
    }

    /// Takes a layer through a list of places on the screen at given times.
    private func easterWalk(_ l: CALayer, _ pts: [(t: CFTimeInterval, p: CGPoint)], inFront: Bool = true) {
        guard let last = pts.last, pts.count > 1 else { return }
        l.position = last.p
        track(l, "position", values: easterPoints(pts.map { $0.p }), times: pts.map { $0.t }, end: last.t, discrete: false)
        if inFront { holder.addSublayer(l) } else { holder.insertSublayer(l, below: root) }
        after(max(0.1, last.t - scene.now)) { l.removeFromSuperlayer() }
    }

    /// A chick that can be told when to walk and when to stand.
    private func easterChick(walks: [(CFTimeInterval, Bool)], until end: CFTimeInterval, hat: EasterArt.Coat? = nil, scale m: CGFloat = 1) -> CALayer {
        let box = plainLayer()
        for walking in [false, true] {
            let c = EasterFolk.chick(walking: walking, hat: hat, period: 0.24, scale: kit.scale * m)
            track(c, "opacity", values: walks.map { NSNumber(value: $0.1 == walking ? 1.0 : 0.0) }, times: walks.map { $0.0 }, end: end, discrete: true)
            box.addSublayer(c)
        }
        return box
    }

    /// A burst of coloured paper, over a point on the screen.
    private func easterConfetti(at p: CGPoint) {
        let now = scene.now, group = plainLayer()
        for i in 0..<18 {
            let c = EasterArt.pastels[i % 5]
            let l = EasterFolk.part("confetti-\(i % 5)", R(-1.6, -1.1, 3.2, 2.2), scale: kit.scale) { fillRect($0, R(-1.3, -0.8, 2.6, 1.6), c) }.layer(at: p)
            let dx = rng.range(-26, 26), up = rng.range(14, 34)
            let a = CAKeyframeAnimation(keyPath: "position")
            a.values = easterPoints([p, P(p.x + dx * 0.6, p.y + up), P(p.x + dx * 0.9 - v0 * 0.8, p.y + up * 0.5), P(p.x + dx - v0 * 1.9, QuackDirector.ground - 2)])
            a.keyTimes = [0, 0.2, 0.5, 1]
            a.duration = 1.9
            a.beginTime = now
            a.fillMode = .both
            a.isRemovedOnCompletion = false
            l.add(a, forKey: "fly")
            easterKeys(l, "transform.rotation.z", [0, rng.range(-9, 9)], at: now, for: 1.9)
            easterKeys(l, "opacity", [1, 1, 0], [0, 0.8, 1], at: now, for: 1.9)
            group.addSublayer(l)
        }
        holder.addSublayer(group)
        after(2) { group.removeFromSuperlayer() }
    }

    /// A good place for an egg: a tuft of grass and flowers, or a heap of snow.
    private func easterTuft(_ i: Int) -> CALayer {
        let wintry = Env.cover > 0.8
        return EasterFolk.part("tuft\(i)-\(wintry)", R(-18, -3, 36, 24), scale: kit.scale) { ctx in
            let coat = EasterArt.coat(i * 2, 77)
            if wintry {
                EasterArt.egg(ctx, P(2, 9.6), 9, coat, rot: 0.3, tint: EasterArt.asIs, edge: 0.45)
                let heap = QuackArt.smooth([P(-15, -1.4), P(-12, 4.4), P(-6, 8.4), P(-1, 8.6), P(3, 7.6), P(8, 7.8), P(12.6, 3.6), P(15, -1.4), P(0, -2.4)])
                QuackArt.outline(ctx, [heap], width: 0.45)
                QuackArt.cloth(ctx, [heap], box: R(-15, -2.4, 30, 11.4), top: .white, bottom: RGBA(0xB4C2EA), seed: UInt64(361 + i))
                return
            }
            var r = RNG(UInt64(i) &+ 91)
            EasterArt.egg(ctx, P(1, 6.6), 9, coat, rot: 0.3, tint: EasterArt.asIs, edge: 0.45)
            for pass in 0..<2 {
                var b = RNG(UInt64(i) &+ 191)
                for j in 0..<22 {
                    let x = b.range(-13, 13), h = b.range(5.5, 11) * (1 - abs(x) / 26), lean = b.range(-3, 3) + x * 0.2
                    let c = [RGBA(0x5FA848), RGBA(0x78C058), RGBA(0x458A3C)][j % 3]
                    let blade = QuackArt.smooth([P(x - 1.1, -1.6), P(x - 0.6 + lean * 0.4, h * 0.55), P(x + lean, h), P(x + 0.8 + lean * 0.4, h * 0.5), P(x + 1.1, -1.6)])
                    if pass == 0 { QuackArt.outline(ctx, [blade], width: 0.4) } else { EasterArt.fill(ctx, blade, c) }
                }
            }
            for x: CGFloat in [-9, 9.6] { EasterArt.anyFlower(ctx, P(x, -1), r.range(13, 17), tint: EasterArt.asIs, rng: &r) }
        }.layer(at: .zero)
    }

    // MARK: - Looking for eggs

    /// Two are easily found. The third has somebody sitting on it.
    func easterHunt(_ s: Script) {
        let t0 = s.t, x0 = s.p.x, spots: [CGFloat] = [36, 74, 114], y = QuackDirector.ground - 2.5
        let digs: [CFTimeInterval] = [0, 1, 2].map { _ in 1.0 }
        var tufts: [CALayer] = []
        s.face(1)
        s.pose(.front)
        s.cue { [unowned self] in
            for (i, dx) in spots.enumerated() {
                let tuft = self.easterTuft(i)
                tufts.append(tuft)
                self.pop(tuft, at: t0 + 0.1 + CFTimeInterval(i) * 0.12)
                self.leave(self.easterStage(tuft, 1.1), at: P(x0 + dx, y), since: t0, inFront: true)
            }
        }
        s.hop(6, 0.36, at: 0.3)
        s.stand(0.9)
        var at: CGFloat = 0
        for i in 0..<3 {
            s.move(spots[i] - 15 - at, speed: 30)
            at = spots[i] - 15
            let began = s.t
            s.cue { [unowned self] in
                guard i < tufts.count else { return }
                self.easterKeys(tufts[i], "transform.rotation.z", [0, 0.09, -0.09, 0.09, -0.09, 0.07, -0.05, 0], at: began, for: digs[i])
            }
            s.pose(.run)                                                // in up to the shoulders
            s.key(.tilt, [(0, 0), (0.16, -0.34), (digs[i] - 0.1, -0.34), (digs[i] + 0.06, 0)])
            s.stand(digs[i])
            s.pose(.front)
            let t = s.t
            if i < 2 {
                s.cue { [unowned self] in self.easterToss(EasterArt.coat(i * 2, 77), 9, from: P(22, 8), to: P(-18, 8), arc: 34, over: 0.7, at: t) }
                s.cue(0.7) { [unowned self] in self.easterKeep() }
                s.hop(5, 0.36, at: 0.75)
                s.stand(1.3)
            } else {
                s.cue { [unowned self] in
                    let up = plainLayer()
                    up.addSublayer(EasterFolk.rabbitFront(.white, coat: EasterArt.sky, wave: true, feet: false, scale: self.kit.scale))
                    self.easterKeys(up, "transform.scale.y", [0, 1.14, 0.94, 1, 1, 1.04, 0], [0, 0.06, 0.1, 0.14, 0.9, 0.93, 1], at: t, for: 4.1)
                    self.leave(self.easterStage(up, 0.92), at: P(x0 + spots[2] + 2, y + 1.5), since: t0)
                    self.after(4.2) { up.removeFromSuperlayer() }
                }
                s.hop(13, 0.5)                                          // nobody had mentioned this
                s.shift(dx: -11, toY: QuackDirector.ground, over: 0.5)
                s.wobble(0.1, times: 4)
                s.stand(1.1)
                let give = s.t
                s.cue { [unowned self] in self.easterToss(.golden, 11, from: P(38, 26), to: P(-18, 9), arc: 26, over: 0.85, at: give, turns: 2) }
                s.cue(0.85) { [unowned self] in self.easterKeep() }
                s.hop(9, 0.45, at: 0.95)
                s.hop(6, 0.4, at: 1.5)
                s.stand(2.4)
            }
        }
        s.still = true
    }

    /// Somebody has to sit on it. What comes out has definite ideas about who he is.
    func easterBrood(_ s: Script) {
        let k = QuackDirector.size, g = QuackDirector.ground, t0 = s.t, x0 = s.p.x, eggX: CGFloat = 24, h: CGFloat = 27
        let coat = EasterArt.Coat(look: .spots, base: EasterArt.butter, a: EasterArt.cream, b: EasterArt.lilac)
        func street(_ dx: CGFloat, _ t: CFTimeInterval) -> CGFloat { x0 + dx - v0 * CGFloat(t - t0) }
        let egg = plainLayer(), sits: CFTimeInterval = 4.2
        s.face(1)
        s.pose(.front)
        s.cue { [unowned self] in
            let whole = self.easterEgg(coat, h)
            whole.position = P(0, h * 0.5)
            egg.addSublayer(whole)
            self.pop(egg, at: t0)
            self.leave(self.easterStage(egg), at: P(x0 + eggX, g - 1), since: t0)
        }
        s.hop(5, 0.34, at: 0.45)
        s.stand(1.0)
        s.leap(toY: g + 21 * k, arc: 14, over: 0.55, dx: eggX)
        s.key(.sy, [(0, 0.84), (0.16, 1.05), (0.3, 1)])
        s.key(.tilt, [(0.4, 0), (1.1, 0.09), (1.9, -0.09), (2.7, 0.07), (3.1, 0)])      // makes himself comfortable
        let stir = s.t + 2.9
        s.cue { [unowned self] in self.easterKeys(egg, "transform.rotation.z", [0, 0.07, -0.07, 0.08, -0.08, 0.1, -0.1, 0], at: stir, for: 1.3) }
        s.hop(5, 0.24, at: 3.1)
        s.hop(8, 0.3, at: 3.5)
        s.stand(sits)
        s.leap(toY: g, arc: 13, over: 0.5, dx: -26)
        let hatch = s.t + 0.25
        s.cue(0.25) { [unowned self] in
            egg.sublayers?.forEach { $0.removeFromSuperlayer() }
            let box = R(-h * 0.45, -h * 0.55, h * 0.9, h * 1.1)
            let low = EasterFolk.part("broodlow", box, scale: self.kit.scale) { EasterArt.shell($0, h, coat, cut: -0.04, upper: false, tint: EasterArt.asIs, edge: 0.5) }.layer(at: P(0, h * 0.5))
            let lid = EasterFolk.part("broodlid", box, scale: self.kit.scale) { EasterArt.shell($0, h, coat, cut: -0.04, upper: true, tint: EasterArt.asIs, edge: 0.5) }.layer(at: P(0, h * 0.5))
            egg.addSublayer(low)
            egg.addSublayer(lid)
            self.easterKeys(lid, "position.x", [0, 12, 22, 24], [0, 0.4, 0.8, 1], at: hatch, for: 0.8)
            self.easterKeys(lid, "position.y", [h * 0.5, h * 1.3, h * 0.3, h * 0.24], [0, 0.4, 0.85, 1], at: hatch, for: 0.8)
            self.easterKeys(lid, "transform.rotation.z", [0, -1.4, -2.9, -2.8], [0, 0.4, 0.85, 1], at: hatch, for: 0.8)
        }
        s.hop(8, 0.4, at: 0.3)
        s.stand(1.5)
        // out it comes, and after him
        let lag: CFTimeInterval = 0.35
        let meet = s.t
        s.hop(4, 0.3, at: 0.2)
        s.stand(0.9)
        let off1 = s.t
        s.move(52, speed: 25)
        let stop1 = s.t, x1 = s.p.x
        s.pose(.front)
        s.stand(0.9)
        let off2 = s.t
        s.move(64, speed: 46, as: .run)
        let stop2 = s.t, x2 = s.p.x
        s.pose(.front)
        s.key(.sy, [(0, 1), (0.25, 0.9), (1.1, 0.9), (1.3, 1)])
        s.stand(1.5)
        let up = s.t, x3 = s.p.x
        s.cue(-(up - hatch)) { [unowned self] in
            let c = self.easterChick(walks: [(hatch, false), (meet - 0.1, true), (meet + 0.55, false), (off1 + lag, true), (stop1 + lag, false), (off2 + lag * 0.6, true), (stop2 + lag, false)], until: up + 0.5)
            let y = g - 2
            self.easterWalk(self.easterStage(c, 1.05), [
                (hatch, P(street(eggX, hatch), g + 3)), (meet - 0.1, P(street(eggX, meet - 0.1), g + 9)), (meet + 0.1, P(street(eggX - 6, meet + 0.1), g + 13)), (meet + 0.3, P(street(eggX - 11, meet + 0.3), y)),
                (off1 + lag, P(street(eggX - 11, off1 + lag), y)), (stop1 + lag, P(x1 - 15 - self.v0 * CGFloat(lag), y)), (off2 + lag * 0.6, P(x1 - 15 - self.v0 * CGFloat(off2 + lag * 0.6 - stop1), y)),
                (stop2 + lag, P(x2 - 15 - self.v0 * CGFloat(lag), y)), (up, P(x3 - 15, y)), (up + 0.22, P(x3 - 9 - self.v0 * 0.22, g + 33 * k + 10)), (up + 0.42, P(x3 - self.v0 * 0.42, g + 36 * k))])
        }
        s.cue(0.42) { [unowned self] in self.put(on: [.easterChick], for: 85) }
        s.key(.sy, [(0.4, 1), (0.48, 0.88), (0.62, 1.04), (0.75, 1)])
        s.stand(1.1)
        s.key(.tilt, [(0, 0), (0.4, 0.1), (1.2, 0.1), (1.5, 0)])
        s.stand(1.5)
        s.still = true
    }

    // MARK: - Sport

    /// The egg and spoon race. He has it won.
    func easterRace(_ s: Script) {
        let g = QuackDirector.ground, t0 = s.t, x0 = s.p.x, line: CGFloat = 168, last: CGFloat = 138
        func street(_ dx: CGFloat, _ t: CFTimeInterval) -> CGFloat { x0 + dx - v0 * CGFloat(t - t0) }
        let tape = plainLayer()
        s.face(1)
        s.pose(.walk)
        s.cue { [unowned self] in
            self.carry(.easterSpoon(egg: true), for: 60)
            let post = EasterFolk.part("finish", R(-26, -3, 52, 62), scale: self.kit.scale) { ctx in
                ctx.setLineCap(.round)
                for x: CGFloat in [-20, 20] {
                    strokeLine(ctx, [P(x, 0), P(x, 50)], QuackArt.ink, 3.4)
                    strokeLine(ctx, [P(x, 0), P(x, 50)], RGBA(0xFFF8EE), 2.1)
                    for i in 0..<6 { strokeLine(ctx, [P(x - 0.7, 3 + CGFloat(i) * 8.4), P(x + 0.7, 6 + CGFloat(i) * 8.4)], EasterArt.pink, 1.9) }
                    EasterArt.egg(ctx, P(x, 54), 8, EasterArt.coat(Int(x) + 30, 3), tint: EasterArt.asIs, edge: 0.45)
                }
                let board = CGPath(roundedRect: R(-22, 37, 44, 12.4), cornerWidth: 1.6, cornerHeight: 1.6, transform: nil)
                QuackArt.outline(ctx, [board], width: 0.6)
                EasterArt.fill(ctx, board, RGBA(0xFFF9EC))
                for i in 0..<15 { for j in 0..<2 where (i + j) % 2 == 0 { for y: CGFloat in [37, 46.4] { fillRect(ctx, R(-22 + CGFloat(i) * 2.94, y + CGFloat(j) * 1.5, 2.94, 1.5), RGBA(0x2A2038)) } } }
                drawLabel(ctx, "FINISH", font: makeFont("Rockwell-Bold", 8.4), center: P(0, 43.2), color: RGBA(0xC03A78))
            }.layer(at: .zero)
            let ribbon = EasterFolk.part("tape", R(-21, -2, 42, 4), scale: self.kit.scale) { ctx in
                strokeLine(ctx, [P(-20, 0), P(0, -0.7), P(20, 0)], QuackArt.ink, 2.4)
                strokeLine(ctx, [P(-20, 0), P(0, -0.7), P(20, 0)], EasterArt.coral, 1.4)
            }.layer(at: P(0, 11))
            tape.addSublayer(ribbon)
            self.leave(self.easterStage(post), at: P(x0 + line, g + 2), since: t0)
            self.leave(self.easterStage(tape), at: P(x0 + line, g + 2), since: t0)
        }
        s.stand(0.9)
        var sway: [(CFTimeInterval, CGFloat)] = [(0, 0)]                // very, very carefully
        for i in 1...11 { sway.append((CFTimeInterval(i) * 0.42, i % 2 == 0 ? 0.07 : -0.05)) }
        sway.append((5.0, 0))
        s.key(.tilt, sway)
        s.move(last, speed: 27, as: .walk)
        let ahead = s.t
        // one step to go: he turns round to enjoy the moment
        s.pose(.front)
        s.hop(6, 0.36, at: 0.35)
        let drop = s.t + 0.5
        s.cue(0.5) { [unowned self] in
            self.carry(.easterSpoon(egg: false), for: 6)
            self.easterToss(EasterArt.Coat(look: .spots, base: EasterArt.pink, a: EasterArt.cream, b: EasterArt.butter), 10, from: P(-31, 19), to: P(-33, 2), arc: 7, over: 0.45, at: drop, turns: 0.4)
        }
        let eggAt = street(last, drop + 0.45) - 33 * QuackDirector.size
        s.cue(0.95) { [unowned self] in
            self.splat(at: P(eggAt, g + 3))
            let mess = Wear.easterYolk.make(.front, self.kit.scale)?.layer(at: .zero)
            if let mess { self.leave(self.easterStage(mess, 0.8), at: P(eggAt, g - 1.5), since: self.scene.now, inFront: true) }
        }
        s.key(.tilt, [(0.95, 0), (1.2, 0.16), (2.4, 0.16), (2.7, 0)])
        s.key(.sy, [(1.0, 1), (1.3, 0.9), (2.5, 0.9), (2.8, 1)])
        // and past him, not hurrying at all…
        let cross = ahead + 2.9, done = cross + 0.5
        let end = done + 3
        s.cue(-(ahead - t0)) { [unowned self] in
            let c = self.easterChick(walks: [(t0, false), (t0 + 0.95, true), (done, false)], until: end, hat: EasterArt.coat(3, 5))
            let spoon = EasterFolk.part("chickspoon", R(-1, -2, 12, 9), scale: self.kit.scale) { ctx in
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(0, 0), P(6.6, 0.6)], QuackArt.ink, 1.3)
                EasterArt.egg(ctx, P(7.6, 3.2), 5, EasterArt.coat(1, 5), tint: EasterArt.asIs, edge: 0.35)
                strokeLine(ctx, [P(0, 0), P(8.6, 0.8)], RGBA(0xD8A468), 0.8)
            }.layer(at: P(3.4, 6))
            c.addSublayer(spoon)
            self.easterKeys(c, "transform.translation.y", [0, 7, 0, 7, 0, 7, 0, 5, 0], at: done + 0.1, for: 2)
            let y = g - 4.5
            self.easterWalk(self.easterStage(c, 1.15), [(t0, P(x0 - 15, y)), (t0 + 0.95, P(street(-15, t0 + 0.95), y)), (ahead, P(street(74, ahead), y)), (cross, P(street(line, cross), y)),
                                                       (done, P(street(line + 17, done), y)), (end, P(street(line + 17, end), y))])
        }
        s.cue(cross - ahead) { [unowned self] in
            for l in tape.sublayers ?? [] { self.easterKeys(l, "transform.rotation.z", [0, -0.9, -0.6], at: cross, for: 0.5); self.easterKeys(l, "opacity", [1, 1, 0], [0, 0.7, 1], at: cross, for: 0.8) }
            self.easterConfetti(at: P(street(line, cross), g + 20))
        }
        s.stand(4.0)
        s.hop(6, 0.4, at: 0.1)                                          // well, good for the chick
        s.hop(5, 0.36, at: 0.65)
        s.cue(1.2) { [unowned self] in self.carry(nil, for: 1) }
        s.stand(1.9)
        s.still = true
    }

    /// Four eggs in the air. Three of them come down where he is expecting them.
    func easterJuggle(_ s: Script) {
        let show: CFTimeInterval = 5.1, period: CFTimeInterval = 1.36
        let coats = [1, 3, 9, 6].map { EasterArt.coat($0, 77) }
        s.pose(.front)
        s.face(1)
        s.cue { [unowned self] in self.carry(QuackDirector.easterEmpty, for: 30) }
        s.stand(0.5)
        s.cue { [unowned self] in
            var pts: [CGPoint] = (0...14).map { let u = CGFloat($0) / 14; return P(17 - 34 * u, 17 + 42 * 4 * u * (1 - u)) }
            var times: [CGFloat] = (0...14).map { CGFloat($0) / 14 * 0.74 }
            pts += [P(-9, 11), P(0, 9), P(9, 11), P(17, 17)]
            times += [0.82, 0.88, 0.94, 1]
            for (i, coat) in coats.enumerated() {
                let l = self.easterEgg(coat, 9.5), a = CAKeyframeAnimation(keyPath: "position")
                a.values = easterPoints(pts)
                a.keyTimes = times.map { NSNumber(value: Double($0)) }
                a.duration = period
                a.repeatCount = .infinity
                a.timeOffset = period * CFTimeInterval(i) / 4
                l.add(a, forKey: "juggle")
                QuackPose.loop(l, "transform.rotation.z", [0, 6.283], period: 0.9 + 0.13 * CFTimeInterval(i), ease: false)
                self.fx.addSublayer(l)
                self.after(show) { l.removeFromSuperlayer() }
            }
        }
        var bob: [(CFTimeInterval, CGFloat)] = []
        for i in 0..<Int(show / 0.34) { bob += [(CFTimeInterval(i) * 0.34, 0), (CFTimeInterval(i) * 0.34 + 0.17, 1.5)] }
        s.key(.lift, bob + [(show, 0)])
        s.key(.tilt, [(0, 0), (0.7, 0.07), (1.5, -0.07), (2.3, 0.08), (3.1, -0.08), (3.9, 0.09), (4.6, -0.05), (show, 0)])
        s.stand(show)
        // where did the other one go?
        let high = s.t
        s.cue { [unowned self] in
            self.carry(nil, for: 1)
            self.easterToss(coats[3], 9.5, from: P(12, 20), to: P(-1, 41), arc: 120, over: 1.9, at: high, turns: 3)
        }
        s.key(.tilt, [(0.2, 0), (0.45, 0.2), (0.85, 0.2), (1.1, -0.2), (1.5, -0.2), (1.7, 0)])
        s.stand(1.9)
        let head = P(s.p.x, s.p.y + 40 * QuackDirector.size)
        s.cue { [unowned self] in
            self.put(on: [.easterYolk], for: 50)
            self.splat(at: head)
        }
        s.key(.sy, [(0, 1), (0.07, 0.8), (0.22, 1.06), (0.36, 1)])
        s.key(.sx, [(0, 1), (0.07, 1.16), (0.22, 0.95), (0.36, 1)])
        s.stand(1.7)
        s.wobble(0.12, times: 4)
        s.stand(1.0)
        s.still = true
    }

    /// Rolls an enormous egg along, as he would a snowball. It is not for eating, as it turns out.
    func easterRoll(_ s: Script) {
        let k = QuackDirector.size, g = QuackDirector.ground, h: CGFloat = 41, out: CGFloat = 33, t0 = s.t
        let coat = EasterArt.Coat(look: .daisies, base: EasterArt.lilac, a: EasterArt.cream, b: EasterArt.pink)
        let turn: CFTimeInterval = 2.9, push = turn * 2, big = rng.chance(0.6)
        let load = plainLayer()
        s.face(1)
        s.cue { [unowned self] in
            let egg = plainLayer()
            egg.addSublayer(self.easterEgg(coat, h))
            let crack = EasterFolk.part("rollcrack", R(-h / 2, -h / 2, h, h), scale: self.kit.scale) { ctx in
                strokeLine(ctx, [P(-3, 12), P(1, 8), P(-2, 4), P(3, 0), P(0, -4), P(4, -8)], QuackArt.ink, 0.9)
                strokeLine(ctx, [P(1, 8), P(7, 9), P(9, 6)], QuackArt.ink, 0.8)
                strokeLine(ctx, [P(3, 0), P(-6, -2), P(-9, 1)], QuackArt.ink, 0.8)
            }.layer(at: .zero)
            self.track(crack, "opacity", values: [0, 1], times: [t0, t0 + push * 0.62], end: t0 + push, discrete: true)
            egg.addSublayer(crack)
            self.easterKeys(egg, "transform.rotation.z", [0, -4 * .pi], at: t0, for: push)
            self.easterKeys(egg, "position.y", (0...32).map { h * 0.5 - h * 0.13 * abs(sin(CGFloat($0) / 32 * 4 * .pi)) }, at: t0, for: push)
            egg.position = P(0, h * 0.5)
            load.addSublayer(egg)
            load.position = P(out, 0)
            self.pop(load, at: t0)
            self.fx.addSublayer(load)
        }
        s.move(CGFloat(push) * 22, speed: 22, as: .walk)
        // it has stopped, and is making noises
        let parked = s.t, eggX = s.p.x + out * k
        func street(_ dx: CGFloat, _ t: CFTimeInterval) -> CGFloat { eggX + dx - v0 * CGFloat(t - parked) }
        let egg = plainLayer(), hatch = parked + 1.5
        s.cue { [unowned self] in
            load.removeFromSuperlayer()
            let box = R(-h * 0.5, -h * 0.56, h, h * 1.12)
            let low = EasterFolk.part("rolllow", box, scale: self.kit.scale) { EasterArt.shell($0, h, coat, cut: -0.08, upper: false, tint: EasterArt.asIs, edge: 0.55) }.layer(at: P(0, h * 0.5))
            let lid = EasterFolk.part("rolllid", box, scale: self.kit.scale) { EasterArt.shell($0, h, coat, cut: -0.08, upper: true, tint: EasterArt.asIs, edge: 0.55) }.layer(at: P(0, h * 0.5))
            egg.addSublayer(low)
            egg.addSublayer(lid)
            self.easterKeys(egg, "transform.rotation.z", [0, 0.05, -0.05, 0.08, -0.08, 0.1, -0.1, 0], at: parked + 0.3, for: 1.1)
            self.easterKeys(lid, "position.x", [0, 20, 40, 42], [0, 0.45, 0.85, 1], at: hatch, for: 1)
            self.easterKeys(lid, "position.y", [h * 0.5, h * 1.7, h * 0.26, h * 0.3], [0, 0.45, 0.85, 1], at: hatch, for: 1)
            self.easterKeys(lid, "transform.rotation.z", [0, -1.4, -3.0, -2.9], [0, 0.45, 0.85, 1], at: hatch, for: 1)
            self.leave(self.easterStage(egg), at: P(eggX, g), since: parked, inFront: true)
        }
        s.key(.tilt, [(0.2, 0), (0.45, -0.16), (0.9, -0.16), (1.1, 0)])
        s.stand(1.45)
        s.hop(big ? 12 : 7, 0.45)
        s.shift(dx: -9, toY: g, over: 0.45)
        guard big else {                                                // all that egg, and this is who lives in it
            let m: CGFloat = 0.62
            let end = s.t + 5.4
            s.cue { [unowned self] in
                let c = self.easterChick(walks: [(hatch, false)], until: end, hat: EasterArt.coat(3, 5))
                self.easterKeys(c, "transform.translation.y", [0, 0, 8, 0, 8, 0, 0], [0, 0.4, 0.45, 0.5, 0.55, 0.6, 1], at: hatch, for: 4)
                self.easterWalk(self.easterStage(c, m, flipped: true), [(hatch, P(street(0, hatch), g + 5)), (hatch + 0.7, P(street(0, hatch + 0.7), g + h * k * 0.42)), (end, P(street(0, end), g + h * k * 0.42))], inFront: false)
            }
            s.pose(.walk)
            s.pose(.front)
            s.stand(1.3)
            s.move(7, speed: 20)
            s.key(.tilt, [(0.1, 0), (0.4, -0.24), (1.3, -0.24), (1.6, 0)])                 // has a closer look
            s.pose(.walk)
            s.stand(1.8)
            s.pose(.front)
            s.hop(7, 0.4, at: 0.1)
            s.hop(7, 0.4, at: 0.6)
            s.stand(1.4)
            s.still = true
            return
        }
        // out steps a chick a good deal taller than he is, and it has seen its mother
        let m: CGFloat = 3.5, grown = hatch + 0.5
        s.pose(.walk)
        s.key(.tilt, [(0, 0), (0.3, 0.2), (1.5, 0.2), (1.7, 0)])
        s.stand(1.7)
        s.pose(.front)
        s.hop(9, 0.34)
        s.stand(0.5)
        let flee = s.t
        s.move(-(s.p.x + 60) / (1 + v0 / 92), speed: 92, as: .run)
        s.endPlace = .behind
        let gone = s.t, x1 = s.p.x
        s.cue(-(gone - hatch)) { [unowned self] in
            let c = self.easterChick(walks: [(hatch, false), (flee + 0.25, true)], until: gone + 1, hat: EasterArt.coat(3, 5), scale: m)
            self.easterKeys(c, "transform.scale", [0.25, 1.08, 0.96, 1], at: hatch, for: 0.5)
            self.easterKeys(c, "transform.translation.y", [0, 3, 0, 3, 0], at: grown + 0.6, for: 0.8)
            self.easterWalk(self.easterStage(c, m, flipped: true), [(hatch, P(street(0, hatch), g + 2)), (flee + 0.25, P(street(0, flee + 0.25), g - 1)), (gone + 1, P(x1 + 30, g - 1))], inFront: false)
        }
    }

    // MARK: - Chocolate

    /// A trail of chocolate eggs. There is no telling where it goes, and he is not asking.
    func easterTrail(_ s: Script) {
        let g = QuackDirector.ground, t0 = s.t, x0 = s.p.x
        s.face(1)
        s.pose(.front)
        s.hop(7, 0.4, at: 0.5)
        s.stand(1.1)
        var eggs: [(dx: CGFloat, eaten: CFTimeInterval)] = []
        var dx: CGFloat = 0, n = 0
        while s.p.x < W + 46 && n < 46 {
            let gap: CGFloat = n == 0 ? 24 : (n < 8 ? 19 : (n < 20 ? 34 : 50)), speed = min(112, 30 + CGFloat(n) * 9)
            s.move(gap, speed: speed, as: n < 3 ? .walk : .run)
            dx += gap
            if n < 8 { s.key(.tilt, [(-0.12, 0), (0, -0.3), (0.12, 0)]) }
            eggs.append((dx, s.t))
            n += 1
        }
        if s.p.x < W + 46 { s.cruise(to: W + 60, over: 1, maxSpeed: 118, atMost: 30) }         // a very wide picture: he can smell the rest
        s.endPlace = .ahead
        s.cue(-(s.t - t0)) { [unowned self] in
            for (i, e) in eggs.enumerated() {
                let c = EasterArt.pastels[i % 5]
                let l = EasterFolk.part("choc\(i % 5)", R(-6, -2, 12, 12), scale: self.kit.scale) { ctx in
                    EasterArt.egg(ctx, P(0, 3.4), 8.6, EasterArt.Coat(look: .dipped, base: EasterArt.chocolate, a: EasterArt.chocolate, b: EasterArt.chocolate), rot: 0.9, tint: EasterArt.asIs, edge: 0.5)
                    QuackArt.crease(ctx, [P(-3.4, 2.2), P(0, 4), P(3.4, 5.6)], c, 1.3)
                    QuackArt.crease(ctx, [P(-1.4, 5.8), P(0.2, 3.8), P(1.6, 0.9)], c, 1.1)
                }.layer(at: .zero)
                self.pop(l, at: t0 + 0.1 + CFTimeInterval(i) * 0.035)
                let box = self.easterStage(l)
                self.leave(box, at: P(x0 + e.dx + 5, g - 1), since: t0, inFront: true)
                self.after(max(0.1, e.eaten - self.scene.now)) { box.removeFromSuperlayer() }
            }
        }
    }

    /// The other end of it.
    private func easterStuffed(_ now: CFTimeInterval) {
        let g = QuackDirector.ground
        put(on: [.easterBelly, .easterSmears], for: 60)
        let s = Script(self, at: now, from: P(W + 30, g), pose: .front, facing: 1)
        s.name = "stuffed"
        let foil = EasterFolk.part("wrappers", R(-46, -6, 92, 16), scale: kit.scale) { ctx in
            for i in 0..<9 {
                let x = -40 + CGFloat(i) * 10 + hash01(i, 5) * 4, y = hash01(i, 6) * 7 - 4
                let bit = QuackArt.smooth([P(x - 2.8, y), P(x - 1.6, y + 2.8), P(x + 0.4, y + 1.6), P(x + 2.4, y + 3.2), P(x + 3, y + 0.4), P(x, y - 1)])
                QuackArt.outline(ctx, [bit], width: 0.4)
                EasterArt.fill(ctx, bit, EasterArt.pastels[i % 5])
                QuackArt.crease(ctx, [P(x - 1.4, y + 0.6), P(x + 1.4, y + 1.8)], RGBA(0xFFFFFF, 0.8), 0.5)
            }
        }.layer(at: .zero)
        leave(easterStage(foil), at: P(W + 30, g - 2), since: now, inFront: true)
        let wait = CFTimeInterval((30 + W * 0.1) / v0)
        for i in 0..<Int(wait / 1.9) {                                  // hiccups
            let t = 2.0 + CFTimeInterval(i) * 1.9
            s.key(.lift, [(t, 0), (t + 0.08, 3.4), (t + 0.2, 0)])
            s.key(.sy, [(t, 1), (t + 0.08, 1.08), (t + 0.22, 0.95), (t + 0.34, 1)])
        }
        s.stand(wait)
        install(s)
    }

    // MARK: - Company

    /// A lesson from an expert. He has the ears for it, and nothing else.
    func easterHop(_ s: Script) {
        let g = QuackDirector.ground, t0 = s.t, comes = CFTimeInterval(max(3.6, min(7, s.p.x / 190))), y = g - 2.5
        s.face(1)
        s.pose(.walk)
        s.hold(comes, dx: max(-60, min(40, W * 0.46 - s.p.x)))
        let met = s.t, x0 = s.p.x
        func street(_ dx: CGFloat, _ t: CFTimeInterval) -> CGFloat { x0 + dx - v0 * CGFloat(t - met) }
        s.pose(.front)
        s.stand(0.7)
        // once to show him, and his go; then something more ambitious, and his go again
        let one = s.t
        s.stand(1.0)
        s.pose(.walk)
        s.key(.sy, [(0, 1), (0.14, 0.8), (0.24, 1.08), (0.4, 1)])
        s.stand(0.16)
        s.leap(toY: g, arc: 11, over: 0.5, dx: 30)
        s.key(.sy, [(0, 0.8), (0.16, 1.06), (0.28, 1)])
        s.pose(.front)
        s.hop(5, 0.34, at: 0.3)
        s.stand(0.9)
        let two = s.t
        s.stand(1.3)
        s.pose(.run)
        s.key(.sy, [(0, 1), (0.16, 0.74), (0.28, 1.1), (0.44, 1)])
        s.stand(0.2)
        // most of a somersault
        s.key(.tilt, [(0, 0), (0.3, -2.6), (0.62, -4.713), (0.62 + 1.9, -4.713), (0.62 + 2.2, -6.0), (0.62 + 2.35, -6.283), (0.62 + 2.3501, 0)])
        s.key(.lift, [(0, 0), (0.16, 20), (0.34, 30), (0.5, 18), (0.62, 3.2), (0.7, 5), (0.78, 3.2), (0.62 + 1.9, 3.2), (0.62 + 2.2, 5), (0.62 + 2.35, 0)])
        s.shift(dx: 26, toY: g, over: 0.62)
        s.cue { [unowned self] in self.stars(for: 1.8) }
        let flat = s.t
        s.stand(2.4)
        s.pose(.front)
        s.wobble(0.12, times: 5)
        s.stand(1.0)
        let bye = s.t
        for i in 0..<3 { s.hop(4, 0.34, at: 0.8 + CFTimeInterval(i) * 0.5) }
        s.stand(2.7)
        s.still = true
        let end = bye + CFTimeInterval(max(5, (W - s.p.x) / 150))
        s.cue(-(s.t - t0)) { [unowned self] in
            let box = plainLayer()
            let hopping = EasterFolk.rabbit(.brown, coat: EasterArt.mint, gait: .hop(0.5), high: 13, scale: self.kit.scale), standing = EasterFolk.rabbit(.brown, coat: EasterArt.mint, gait: .stand, scale: self.kit.scale)
            let still = plainLayer()
            still.addSublayer(standing)
            for (l, on) in [(hopping, [1.0, 0.0, 1.0]), (still, [0.0, 1.0, 0.0])] {
                self.track(l, "opacity", values: on.map { NSNumber(value: $0) }, times: [t0, met, bye], end: end, discrete: true)
                box.addSublayer(l)
            }
            // the demonstrations, and then it laughs until it shakes
            let T = bye - met
            func f(_ t: CFTimeInterval) -> CGFloat { CGFloat((t - met) / T) }
            self.easterKeys(still, "transform.translation.y", [0, 0, 15, 24, 15, 0, 0, 24, 36, 24, 0, 0, 2, 0, 2, 0, 2, 0, 2, 0, 0],
                            [0, f(one + 0.1), f(one + 0.25), f(one + 0.4), f(one + 0.55), f(one + 0.7), f(two + 0.2), f(two + 0.35), f(two + 0.55), f(two + 0.75), f(two + 0.9),
                             f(flat + 0.3), f(flat + 0.4), f(flat + 0.5), f(flat + 0.6), f(flat + 0.7), f(flat + 0.8), f(flat + 0.9), f(flat + 1.0), f(flat + 1.1), 1], at: met, for: T)
            self.easterKeys(still, "transform.rotation.z", [0, 0, 6.283, 6.283], [0, f(two + 0.25), f(two + 0.85), 1], at: met, for: T)
            self.easterWalk(self.easterStage(box, 0.96), [
                (t0, P(-40, y)), (met, P(x0 + 30, y)), (one + 0.1, P(street(30, one + 0.1), y)), (one + 0.7, P(street(64, one + 0.7), y)), (two + 0.2, P(street(64, two + 0.2), y)),
                (two + 0.9, P(street(98, two + 0.9), y)), (bye, P(street(98, bye), y)), (end, P(self.W + 60, y))])
        }
    }

    // MARK: - Eggs to sit in

    /// A very large egg comes up in front of everything, and there he is under the lid.
    private func easterPeek(_ now: CFTimeInterval) {
        let k: CGFloat = 6.2, sc = min(10, scene.pixelScale * 4.5), h: CGFloat = 54
        let pose = QuackPose(.front, kit: QuackArt.kit(scale: sc))
        pose.wear(wearing.filter { $0.slot != .hat })                   // the ears would not fit
        pose.hold(QuackDirector.easterEmpty)
        let coat = EasterArt.Coat(look: .zigzag, base: EasterArt.pink, a: EasterArt.cream, b: EasterArt.sky)
        let mover = plainLayer(), egg = plainLayer(), centre = P(0, 23), box = R(-21, -28, 42, 56)
        let low = EasterFolk.part("peeklow", box, scale: sc) { EasterArt.shell($0, h, coat, cut: 0.02, upper: false, tint: EasterArt.asIs, edge: 0.6) }.layer(at: centre)
        let lid = EasterFolk.part("peeklid", box, scale: sc) { EasterArt.shell($0, h, coat, cut: 0.02, upper: true, tint: EasterArt.asIs, edge: 0.6) }.layer(at: centre)
        let lift = plainLayer()
        lift.addSublayer(lid)
        egg.addSublayer(pose.layer)
        egg.addSublayer(low)
        egg.addSublayer(lift)
        egg.transform = CATransform3DMakeScale(k, k, 1)
        mover.addSublayer(egg)
        let dur: CFTimeInterval = 7.4, x = scene.wu * rng.range(0.25, 0.75), down = -54 * k, up = -9 * k
        let a = CAKeyframeAnimation(keyPath: "position")
        a.values = easterPoints([P(x, down), P(x, up), P(x, up), P(x, up), P(x, down)])
        a.keyTimes = [0, 0.1, 0.5, 0.88, 1]
        a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: 4)
        a.duration = dur
        a.beginTime = now
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        mover.position = P(x, down)
        mover.add(a, forKey: "peek")
        easterKeys(egg, "transform.rotation.z", [0, 0, 0.07, -0.07, 0.09, -0.09, 0, 0, 0.06, 0.06, -0.06, -0.06, 0, 0], [0, 0.12, 0.15, 0.18, 0.21, 0.24, 0.27, 0.4, 0.44, 0.54, 0.6, 0.7, 0.74, 1], at: now, for: dur, ease: true)
        easterKeys(lift, "transform.translation.y", [0, 0, 20, 15, 16, 16, 0, 2, 0, 0], [0, 0.28, 0.32, 0.35, 0.37, 0.78, 0.82, 0.835, 0.85, 1], at: now, for: dur)
        easterKeys(lift, "transform.rotation.z", [0, 0, 0.16, -0.08, 0.1, -0.1, 0, 0], [0, 0.28, 0.32, 0.38, 0.52, 0.68, 0.8, 1], at: now, for: dur, ease: true)
        front.addSublayer(mover)

        let s = Script(self, at: now, from: P(-400, QuackDirector.ground), pose: nil, facing: 1)
        s.name = "easterPeekUp"
        s.hold(dur + 0.2)
        s.endPlace = .behind
        s.cue { mover.removeFromSuperlayer() }
        install(s)
    }

    /// Into the big basket in the garden, for a sit among the eggs, and he comes out with more than he went in with.
    func easterDip(_ s: Script, _ sp: Spot) {
        s.go(to: sp.abs - 30, speed: 26)
        s.pose(.front)
        s.face(1)
        s.key(.sy, [(0, 1), (0.14, 0.82), (0.24, 1.08), (0.4, 1)])
        s.stand(0.18)
        s.leap(toY: sp.y, arc: 20, over: 0.6, dx: 30)
        s.key(.sy, [(0, 0.78), (0.16, 1.07), (0.3, 1)])
        let land = s.t
        s.cue { [unowned self] in                                       // the last people to sit here had the sense to take the eggs out first
            for (i, dx) in [CGFloat(-34), -22, 25, 36].enumerated() { self.easterToss(EasterArt.coat(i * 2 + 1, 51), 11, from: P(dx * 0.3, 4), to: P(dx * 1.3, -32), arc: 30 + CGFloat(i % 2) * 12, over: 0.95, at: land, turns: dx / 30) }
        }
        s.key(.tilt, [(0.9, 0), (1.5, 0.1), (2.6, -0.1), (3.7, 0.08), (4.4, 0)])
        s.hop(5, 0.34, at: 2.0)
        s.hop(5, 0.34, at: 2.5)
        s.stand(4.7)
        s.cue { [unowned self] in self.easterKeep(2) }
        s.leap(toY: QuackDirector.ground, arc: 12, over: 0.6, dx: 34)
        s.key(.sy, [(0, 0.8), (0.16, 1.06), (0.26, 1)])
        s.stand(0.9)
        s.still = true
    }
}
