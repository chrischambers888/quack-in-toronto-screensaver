import AppKit
import QuartzCore

/// What Quack gets up to in the fall.
extension QuackDirector {

    static var fallActs: [Act] {
        let p = FallLook.progress, dry = Env.weather.precip == .none && !Env.weather.thunder
        var list: [Act] = [.anywhere("falltakeoff") { $0.fallTakeoff($1) }]
        if !Env.isNight { list.append(.anywhere("falltug") { $0.fallTug($1) }) }                  // squirrels are asleep by then
        if dry {
            list += [
                .anywhere("fallchase") { $0.fallChase($1) },
                .at("fallpie", place: "fallfarm-bale") { $0.fallPie($1, $2) },
                .at("fallbob", place: "fallfarm-tub") { $0.fallBob($1, $2) },
            ]
        }
        if FallLook.harvest { list.append(.anywhere("fallpumpkin") { $0.fallPumpkin($1) }) }
        if dry && p > 0.24 { list.append(.anywhere("fallrake") { $0.fallRake($1) }) }
        // only while the ginkgo is yellow, and still has everything to let go of
        if p > 0.5 && FallLook.foliage(.ginkgo, ahead: 0.04).density > 0.7 {
            list.append(.at("fallburied", { if case .place(let n) = $0 { return n.hasPrefix("fallfarm-tree-") } else { return false } }) { $0.fallBuried($1, $2) })
        }
        return list
    }

    // MARK: - Helpers

    /// Moves `l` through points given where they are on the street at time `t0`; the street carries it along all the while.
    /// At the last of them it either stays put, to slide away with the shops, or is taken away.
    private func fallFly(_ l: CALayer, _ pts: [(t: CFTimeInterval, p: CGPoint)], since t0: CFTimeInterval, stays: Bool, inFront: Bool = true) {
        guard let first = pts.first, var last = pts.last else { return }
        var all = pts
        if stays {
            last = (max(last.t + 0.1, t0 + CFTimeInterval((last.p.x + 90) / v0)), last.p)
            all.append(last)
        }
        let span = max(0.05, last.t - first.t)
        func seen(_ k: (t: CFTimeInterval, p: CGPoint)) -> CGPoint { P(k.p.x - v0 * CGFloat(k.t - t0), k.p.y) }
        let a = CAKeyframeAnimation(keyPath: "position")
        a.values = all.map { NSValue(point: seen($0)) }
        a.keyTimes = all.map { NSNumber(value: max(0, min(1, ($0.t - first.t) / span))) }
        a.duration = span
        a.beginTime = first.t
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.position = seen(last)
        l.add(a, forKey: "flight")
        if inFront { holder.addSublayer(l) } else { holder.insertSublayer(l, below: root) }
        after(max(0.05, last.t - scene.now)) { l.removeFromSuperlayer() }
    }

    /// Where he is on the street, by the street's own measure at time `t0`.
    private func fallHere(_ s: Script, since t0: CFTimeInterval) -> CGFloat { s.p.x + v0 * CGFloat(s.t - t0) }

    /// Puts something on him for a little while without disturbing what he has bought. A leaf will not stay on a hat.
    private func fallWear(_ w: Wear, for seconds: CFTimeInterval, regardless: Bool = false) {
        if !regardless && wearing.contains(where: { $0.slot == w.slot && $0.name != w.name }) { return }
        outfit.removeAll { $0.name == w.name }
        outfit.append(w)
        gearUntil = max(gearUntil, scene.now + seconds + 1)
        dress()
        after(seconds) { [unowned self] in
            self.outfit.removeAll { $0.name == w.name }
            self.dress()
        }
    }

    private func fallLeafLayer(_ i: Int, ginkgo: Bool = false) -> CALayer {
        let n = i % 7
        let b = FallArt.cached("act-leaf-\(n)-\(ginkgo)", kit.scale) {
            makeBitmap(9, 9, scale: kit.scale, tone: Light.near) { ctx in
                let (colors, _) = FallLook.carpet(.ginkgo), h = (CGFloat(n) + 0.5) / 7
                FallArt.leaf(ctx, ginkgo ? .ginkgo : FallLook.looseLeaf(h * 0.8), at: P(4.5, 4.5), ginkgo ? 5.4 : 6.8, turn: 0, FallArt.out(ginkgo ? colors[n % colors.count] : FallLook.loose(h, 0.75)))
            }
        }
        return centeredImageLayer(b, center: .zero)
    }

    /// A heap of leaves, hinged at the middle of its foot.
    private func fallHeap(w: CGFloat, h: CGFloat, ginkgo: Bool) -> CALayer {
        let b = FallArt.cached("act-heap-\(Int(w))-\(ginkgo)", kit.scale) {
            makeBitmap(w + 10, h + 9, scale: kit.scale, tone: Light.near) { ctx in
                var r = RNG(77)
                ctx.translateBy(x: w / 2 + 5, y: 3)
                FallArt.pile(ctx, w: w, h: h, leafSize: 4.4, only: ginkgo ? (.ginkgo, FallLook.carpet(.ginkgo).colors) : nil, lit: FallArt.out, rng: &r)
            }
        }
        return QuackArt.Part(bmp: b, origin: P(w / 2 + 5, 3)).layer(at: .zero)
    }

    /// Leaves thrown up from `p` (where that is now), to come down round about.
    private func fallBurst(at p: CGPoint, count: Int, height: CGFloat, spread: CGFloat, ginkgo: Bool = false) {
        let now = scene.now
        let group = plainLayer()
        for i in 0..<count {
            let l = fallLeafLayer(i, ginkgo: ginkgo)
            let dx = rng.range(-1, 1) * spread, up = height * rng.range(0.5, 1), dur = CFTimeInterval(rng.range(1.2, 2.3)), sway = rng.range(1.5, 4), lag = rng.range(0, 6)
            let n = 12
            let fly = CAKeyframeAnimation(keyPath: "position")
            fly.values = (0...n).map { k -> NSValue in
                let t = CGFloat(k) / CGFloat(n)
                let y = t < 0.25 ? up * sin(t / 0.25 * .pi / 2) : lerp(up, rng.range(-3, 0) - p.y - 7, (t - 0.25) / 0.75)
                return NSValue(point: P(p.x + dx * min(1, t * 1.7) + sway * sin(t * 9 + lag) * t - v0 * t * CGFloat(dur), p.y + y))
            }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.04, 0.86, 1]
            for a in [fly, fade] {
                a.duration = dur
                a.beginTime = now
                a.fillMode = .both
                a.isRemovedOnCompletion = false
            }
            l.opacity = 0
            l.add(fly, forKey: "fly")
            l.add(fade, forKey: "fade")
            FallAir.tumble(l, spin: i % 2 == 0 ? 1 : -1, turns: 1, flips: 2, period: CFTimeInterval(rng.range(0.7, 1.3)), phase: rng.unit(), from: 0)
            group.addSublayer(l)
        }
        holder.addSublayer(group)
        after(2.5) { group.removeFromSuperlayer() }
    }

    // MARK: - Leaves

    /// Rakes up a fine heap, looks at it, and does the only thing there is to do with one. The rake has the last word.
    func fallRake(_ s: Script) {
        let g = QuackDirector.ground, t0 = s.t
        let x0 = s.p.x
        let heapAt = P(x0 + 33, g - 3.4), rakeAt = P(x0 + 1, g - 2)
        s.face(1)
        s.pose(.walk)
        s.cue { [unowned self] in
            self.carry(.fallRake, for: 30)
            let heap = self.fallHeap(w: 36, h: 17, ginkgo: false)
            let grow = CAKeyframeAnimation(keyPath: "transform.scale")
            grow.values = [0.06, 0.06, 0.42, 0.42, 0.74, 0.74, 1.04, 1]
            grow.keyTimes = [0, 0.14, 0.24, 0.46, 0.56, 0.8, 0.94, 1]
            grow.duration = 3.5
            grow.beginTime = t0
            grow.fillMode = .both
            heap.add(grow, forKey: "grow")
            self.leave(heap, at: heapAt, since: t0, inFront: true)
        }
        for i in 0..<3 {                                            // a long pull, and a step back
            s.key(.tilt, [(0, i == 0 ? 0 : 0.1), (0.5, -0.16), (0.6, -0.16)] + (i < 2 ? [(1.1, 0.1)] : []))
            s.cue(0.45) { [unowned self] in self.fallBurst(at: P(heapAt.x - self.v0 * CGFloat(self.scene.now - t0) - 8, g + 2), count: 5, height: 9, spread: 9) }
            s.shift(dx: 11, toY: g, over: 0.58)
            if i < 2 { s.shift(dx: -11, toY: g, over: 0.52) }
        }
        s.key(.tilt, [(0, -0.16), (0.2, 0)])
        // puts it down, where he will remember it
        s.cue { [unowned self] in
            self.carry(nil, for: 1)
            let len: CGFloat = 27
            let b = FallArt.cached("act-rake", self.kit.scale) {
                makeBitmap(len + 4, 14, scale: self.kit.scale, tone: Light.near) { FallProps.rake($0, from: P(len + 1, 7), to: P(1, 7)) }
            }
            let l = QuackArt.Part(bmp: b, origin: P(len + 1, 7)).layer(at: .zero)
            l.name = "fallrake"
            self.leave(l, at: rakeAt, since: t0, inFront: true)
        }
        s.move(-23, speed: 30, as: .walk)
        s.pose(.front)
        s.face(1)
        s.hop(6, 0.34, at: 0.1)
        s.stand(0.5)
        s.move(x0 + 15 - fallHere(s, since: t0), speed: 42, as: .run)
        let leapT: CFTimeInterval = 0.55
        s.key(.tilt, [(0, 0), (leapT * 0.5, -1.5), (leapT, -3.1416)])
        s.key(.lift, [(0, 0), (leapT * 0.45, 32), (leapT, 31)])
        s.cue(leapT) { [unowned self] in self.fallBurst(at: P(heapAt.x - self.v0 * CGFloat(self.scene.now - t0), g + 9), count: 22, height: 24, spread: 24) }
        s.shift(dx: heapAt.x - fallHere(s, since: t0), toY: g - 2, over: leapT)
        s.stand(1.9)                                                 // bliss
        s.key(.tilt, [(0, -3.1416), (0.28, -1.2), (0.45, 0)])
        s.key(.lift, [(0, 31), (0.2, 38), (0.45, 0)])
        s.cue { [unowned self] in
            self.fallBurst(at: P(heapAt.x - self.v0 * CGFloat(self.scene.now - t0), g + 9), count: 14, height: 18, spread: 20)
            self.fallWear(.fallLeaf, for: 26)
        }
        s.shift(dx: -19, toY: g, over: 0.45)
        s.pose(.front)
        s.hop(6, 0.4, at: 0.2)
        s.stand(0.8)
        // and steps back to admire it
        s.move(rakeAt.x + 1 - fallHere(s, since: t0), speed: 21, as: .walk)
        let hit = s.t + 0.16
        s.cue { [unowned self] in
            guard let l = self.holder.sublayers?.last(where: { $0.name == "fallrake" }) else { return }
            let up = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            up.values = [0, -1.42, -1.3, -1.36, -0.9, 0]
            up.keyTimes = [0, 0.13, 0.2, 0.5, 0.72, 1]
            up.duration = 1.2
            up.beginTime = hit - 0.16
            l.add(up, forKey: "up")
        }
        s.key(.tilt, [(0.14, 0), (0.24, -0.34), (0.5, -0.24), (1.0, 0)])
        s.key(.sx, [(0.14, 1), (0.2, 0.84), (0.34, 1.05), (0.44, 1)])
        s.cue(0.22) { [unowned self] in self.stars(for: 1.5) }
        s.stand(1.0)
        s.pose(.front)
        s.wobble(0.13, times: 4)
        s.stand(0.9)
        s.still = true
    }

    /// The best leaf of the year is just out of reach. So it is the next time. When he has given up, it comes to him.
    func fallChase(_ s: Script) {
        let g = QuackDirector.ground, t0 = s.t
        var pts: [(t: CFTimeInterval, p: CGPoint)] = []
        func drift(to p: CGPoint, over dur: CFTimeInterval, arc: CGFloat, from t: CFTimeInterval) {
            guard let a = pts.last?.p else { return }
            for i in 1...10 {
                let u = CGFloat(i) / 10
                pts.append((t + dur * CFTimeInterval(u), P(lerp(a.x, p.x, u) + 3 * sin(u * 9) * (1 - u), lerp(a.y, p.y, u) + arc * 4 * u * (1 - u))))
            }
        }
        // it comes down in front of him
        let x0 = s.p.x
        pts.append((t0, P(x0 + 64, g + 78)))
        drift(to: P(x0 + 30, g + 2), over: 1.5, arc: 6, from: t0)
        s.face(1)
        s.pose(.front)
        s.key(.tilt, [(0.2, 0), (0.5, -0.2), (1.1, -0.1), (1.4, 0)])
        s.stand(1.35)
        var leafX = x0 + 30
        for (hop, away) in [(CGFloat(0), CGFloat(40)), (13, 46), (22, 24)] {
            s.move(leafX - 15 - fallHere(s, since: t0), speed: 36, as: .run)
            pts.append((s.t + 0.12, P(leafX, pts.last?.p.y ?? g + 2)))      // it waits until the last moment
            if away > 24 {
                s.key(.tilt, [(0, 0), (0.18, -0.5), (0.34, -0.36), (0.6, 0)])
                drift(to: P(leafX + away, g + 2 + hop), over: 0.85, arc: 17, from: s.t + 0.12)
                s.leap(toY: g, arc: 10 + hop * 0.5, over: 0.42, dx: 12)
                s.key(.sy, [(0, 0.82), (0.16, 1.05), (0.26, 1)])
                s.stand(0.3)
                leafX += away
            } else {                                                // a real jump, and it goes straight up
                drift(to: P(leafX + away, g + 80), over: 1.5, arc: 10, from: s.t + 0.1)
                s.leap(toY: g, arc: 42, over: 0.72, dx: 13)
                s.key(.sy, [(0, 0.72), (0.18, 1.08), (0.3, 1)])
                leafX += away
            }
        }
        // well, there are other leaves
        s.pose(.front)
        s.key(.sy, [(0.3, 1), (0.7, 0.9), (2.3, 0.9), (2.5, 1)])
        s.key(.tilt, [(0.3, 0), (0.7, 0.1), (2.2, 0.1), (2.5, 0)])
        let landing = s.t + 2.25
        let top = P(fallHere(s, since: t0) + 0.6, g + 39 * QuackDirector.size)
        if let high = pts.last, high.t < landing - 0.5 { drift(to: top, over: landing - high.t, arc: -4, from: high.t) }
        let flight = pts
        s.cue(-max(0, s.t - t0)) { [unowned self] in
            let l = self.fallLeafLayer(3)
            let turning = plainLayer()
            turning.addSublayer(l)
            FallAir.tumble(l, spin: 1, turns: 0, flips: 2, period: 2.1, phase: 0.1, from: 0.3)
            turning.transform = CATransform3DMakeScale(1.25, 1.25, 1)
            self.fallFly(turning, flight, since: t0, stays: false)
        }
        s.stand(2.25)
        s.cue { [unowned self] in self.fallWear(.fallLeaf, for: 34) }
        s.stand(1.0)
        s.hop(4, 0.34, at: 0.1)                                      // none the wiser
        s.stand(0.7)
        s.still = true
    }

    /// Ginkgos drop the lot in one go. He happens to be underneath.
    func fallBuried(_ s: Script, _ sp: Spot) {
        guard case .place(let name) = sp.kind, let n = Int(name.dropFirst("fallfarm-tree-".count)) else { return }
        let g = QuackDirector.ground
        s.go(to: sp.abs + 5, speed: 30)
        s.pose(.front)
        s.face(1)
        s.key(.tilt, [(0.3, 0), (0.6, -0.16), (1.3, -0.16), (1.6, 0.12), (2.0, 0)])     // it has gone very quiet
        s.stand(2.1)
        let t1 = s.t, heapAt = P(s.p.x, g - 4)
        s.cue { [unowned self] in
            guard let crown = FallFarm.crown(n) else { return }
            let now = self.scene.now
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [1, 0.85, 0]
            fade.keyTimes = [0, 0.4, 1]
            fade.duration = 0.7
            fade.beginTime = now
            fade.fillMode = .both
            fade.isRemovedOnCompletion = false
            crown.layer.opacity = 0
            crown.layer.add(fade, forKey: "fallen")
            self.fallShower(foot: P(self.holderX(sp.abs, at: now), g + 6), box: crown.box)
            let heap = self.fallHeap(w: 54, h: 30, ginkgo: true)
            let grow = CAKeyframeAnimation(keyPath: "transform.scale.y")
            grow.values = [0.02, 0.1, 0.9, 1]
            grow.keyTimes = [0, 0.28, 0.85, 1]
            grow.duration = 2.2
            grow.beginTime = now
            grow.fillMode = .both
            heap.add(grow, forKey: "grow")
            QuackPose.loop(heap, "transform.rotation.z", [0, 0, 0.02, -0.025, 0.02, 0], period: 1.3)
            self.leave(heap, at: heapAt, since: t1, inFront: true)
        }
        s.key(.sy, [(0.5, 1), (1.6, 0.86), (3.1, 0.86), (3.4, 1)])
        s.stand(3.7)
        s.cue { [unowned self] in
            self.fallBurst(at: P(heapAt.x - self.v0 * CGFloat(self.scene.now - t1), g + 20), count: 26, height: 26, spread: 30, ginkgo: true)
            self.fallWear(.fallLeaf, for: 30)
        }
        s.leap(toY: g, arc: 34, over: 0.62, dx: 36)
        s.key(.sy, [(0, 0.74), (0.18, 1.08), (0.3, 1)])
        s.stand(0.5)
        s.wobble(0.15, times: 6)
        s.stand(1.1)
        s.still = true
    }

    /// Everything that was on the tree, on its way down.
    private func fallShower(foot: CGPoint, box: CGRect) {
        let now = scene.now
        let group = plainLayer()
        for i in 0..<108 {
            let l = fallLeafLayer(i, ginkgo: true)
            let a = P(foot.x + box.minX + box.width * rng.range(0.04, 0.96), foot.y + box.minY + box.height * rng.range(0.05, 0.95))
            let b = P(foot.x + 5 + rng.gauss() * 15, foot.y - 10 + rng.range(0, 12)), dur = CFTimeInterval(rng.range(1.3, 2.3)), wait = CFTimeInterval(rng.range(0, 0.6)), sway = rng.range(2, 6), lag = rng.range(0, 6)
            let fly = CAKeyframeAnimation(keyPath: "position")
            fly.values = (0...10).map { k -> NSValue in
                let t = CGFloat(k) / 10
                return NSValue(point: P(lerp(a.x, b.x, t * t) + sway * sin(t * 11 + lag) - v0 * (CGFloat(wait) + t * CGFloat(dur)), lerp(a.y, b.y, t * (0.5 + 0.5 * t))))
            }
            fly.duration = dur
            fly.beginTime = now + wait
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.05, 0.94, 1]
            fade.duration = dur
            fade.beginTime = now + wait
            for m in [fly, fade] {
                m.fillMode = .both
                m.isRemovedOnCompletion = false
            }
            l.opacity = 0
            l.add(fly, forKey: "fly")
            l.add(fade, forKey: "fade")
            FallAir.tumble(l, spin: i % 2 == 0 ? 1 : -1, turns: 1, flips: 2, period: CFTimeInterval(rng.range(0.8, 1.5)), phase: rng.unit(), from: 0)
            group.addSublayer(l)
        }
        holder.addSublayer(group)
        after(3.2) { group.removeFromSuperlayer() }
    }

    // MARK: - Animals

    /// He saw it first. The squirrel has been saving up for the winter and does not see it that way.
    func fallTug(_ s: Script) {
        let g = QuackDirector.ground, k = QuackDirector.size, t0 = s.t, x0 = s.p.x
        let nut: CGFloat = 4.8, coat = rng.int(0, 9)
        let prize = P(x0 + 42, g + nut * k * 1.2)
        func acornLayer(_ turn: CGFloat) -> CALayer {
            QuackArt.part(R(-7, -8, 14, 16), scale: kit.scale) { FallLife.acorn($0, .zero, nut, turn: turn) }.layer(at: .zero)
        }
        let lying = acornLayer(1.2), runner = plainLayer(), pulling = plainLayer()
        lying.transform = CATransform3DMakeScale(k, k, 1)
        s.cue { [unowned self] in
            self.pop(lying, at: t0)
            lying.transform = CATransform3DMakeScale(k, k, 1)
            self.leave(lying, at: prize, since: t0)
        }
        s.pose(.front)
        s.face(1)
        s.hop(5, 0.34, at: 0.35)
        s.stand(0.8)
        let arrive = s.t + 1.0
        s.cue { [unowned self] in                                    // here it comes
            let l = FallLife.dashing(nut: 0, coat: coat, scale: self.kit.scale)
            let sized = plainLayer()
            sized.addSublayer(l)
            sized.transform = CATransform3DMakeScale(-k * 1.25, k * 1.25, 1)
            runner.addSublayer(sized)
            let show = CABasicAnimation(keyPath: "opacity")                      // there is nothing there for it to come out from behind
            show.fromValue = 0
            show.toValue = 1
            show.duration = 0.3
            show.beginTime = self.scene.now
            show.fillMode = .backwards
            runner.add(show, forKey: "show")
            self.fallFly(runner, [(arrive - 1.0, P(x0 + 190, g)), (arrive, P(x0 + 54, g))], since: t0, stays: false)
        }
        s.move(prize.x - 18 - x0, speed: 24, as: .walk)
        if s.t < arrive { s.stand(arrive - s.t) }
        s.cue { [unowned self] in
            runner.removeFromSuperlayer()
            lying.removeFromSuperlayer()
            let sq = QuackArt.part(R(-14, -1, 24, 21), scale: self.kit.scale * 1.25) { FallLife.drawSquirrel($0, coat: FallProps.coat(coat), acorn: false) }.layer(at: .zero)
            QuackPose.loop(sq, "transform.rotation.z", [0.06, 0.26, 0.1, 0.22, 0.06], period: 0.9)
            let facing = plainLayer()
            facing.transform = CATransform3DMakeScale(-1.25, 1.25, 1)
            facing.position = P(45, 0)
            facing.addSublayer(sq)
            pulling.addSublayer(facing)
            let a = acornLayer(0.3)
            a.position = P(33, 13)
            QuackPose.loop(a, "transform.rotation.z", [-0.2, 0.2, -0.2], period: 0.3)
            pulling.addSublayer(a)
            self.fx.addSublayer(pulling)
        }
        s.pose(.run)
        s.face(1)
        s.key(.tilt, [(-0.01, 0), (0, -0.3), (0.1, -0.48)])
        for (i, (dx, dur)) in [(CGFloat(-7), 0.6), (11, 0.7), (-9, 0.6), (5, 0.35), (-6, 0.35), (4, 0.3), (-3, 0.25), (7, 0.6)].enumerated() {
            s.key(.tilt, [(dur, i % 2 == 0 ? -0.36 : -0.52)])
            s.shift(dx: dx, toY: g, over: dur)
        }
        // and somebody lets go
        let off = s.t, from = fallHere(s, since: t0) + 45 * k
        s.cue { [unowned self] in
            pulling.removeFromSuperlayer()
            let l = FallLife.dashing(nut: nut, coat: coat, scale: self.kit.scale)
            let sized = plainLayer(), away = plainLayer()
            sized.addSublayer(l)
            sized.transform = CATransform3DMakeScale(k * 1.25, k * 1.25, 1)
            away.addSublayer(sized)
            let out = self.W * 1.1 + 130, pace: CGFloat = 150
            self.fallFly(away, [(off, P(from, g)), (off + CFTimeInterval((out - from) / pace), P(out, g))], since: t0, stays: false)
        }
        s.key(.tilt, [(0, -0.45), (0.2, 0.6), (0.4, 1.57), (1.9, 1.57), (2.2, 0.3), (2.35, 0)])
        s.key(.lift, [(0, 0), (0.2, 9), (0.4, 3.2), (0.5, 5), (0.62, 3.2), (1.9, 3.2), (2.2, 4), (2.35, 0)])
        s.cue(0.45) { [unowned self] in self.stars(for: 1.4) }
        s.shift(dx: -16, toY: g, over: 0.42)
        s.stand(2.0)
        s.pose(.front)
        s.key(.tilt, [(0.3, 0), (0.6, 0.12), (1.0, 0.12), (1.3, 0)])
        s.stand(1.4)
        s.still = true
    }

    /// Geese go over. He has wings, has he not?
    func fallTakeoff(_ s: Script) {
        let g = QuackDirector.ground
        s.cue { [unowned self] in FallLife.geese(self.scene, at: self.scene.now) }
        s.pose(.front)
        s.face(1)
        s.key(.tilt, [(0.3, 0), (0.7, 0.16), (1.5, 0.16), (1.9, -0.12), (2.5, 0)])
        s.hop(4, 0.32, at: 1.9)
        s.stand(2.6)
        s.move(20, speed: 38, as: .run)
        for (arc, dur, dx) in [(CGFloat(10), 0.42, CGFloat(20)), (20, 0.52, 26)] {
            s.key(.tilt, [(0, 0), (dur * 0.4, 0.2), (dur, 0)])
            s.leap(toY: g, arc: arc, over: dur, dx: dx)
            s.move(9, speed: 42, as: .run)
        }
        // up! For as long as he does not think about it
        let air: CFTimeInterval = 2.0
        var flaps: [(CFTimeInterval, CGFloat)] = []
        for i in 0...16 { flaps.append((CFTimeInterval(i) * air / 17, i % 2 == 0 ? 1 : 0.9)) }
        s.key(.sy, flaps)
        s.key(.lift, [(0, 0), (0.3, 30), (0.6, 46), (0.9, 50), (1.1, 54), (1.3, 52), (1.5, 57), (1.7, 56), (1.85, 40), (2.0, 0)])
        s.key(.tilt, [(0, 0), (0.3, 0.28), (1.0, 0.1), (1.6, 0), (1.72, -0.3), (2.0, -1.35)])
        s.shift(dx: 44, toY: g, over: air)
        s.key(.tilt, [(0, -1.45), (1.1, -1.45), (1.4, -0.2), (1.55, 0)])
        s.key(.lift, [(0, 2), (0.1, 5), (0.22, 2), (1.1, 2), (1.4, 4), (1.55, 0)])
        s.key(.sy, [(0, 0.78), (0.14, 1.06), (0.26, 1)])
        s.cue { [unowned self] in
            self.stars(for: 1.5)
            if FallLook.fallen > 0.25 { self.fallBurst(at: P(self.pos(at: self.scene.now).x + 8, g + 2), count: 9, height: 13, spread: 20) }
        }
        s.stand(1.6)
        s.pose(.front)
        s.wobble(0.12, times: 4)
        s.stand(1.3)
        s.still = true
    }

    // MARK: - From the field

    /// The biggest one on the stall, and no way to carry it. It would rather be off on its own.
    func fallPumpkin(_ s: Script) {
        let g = QuackDirector.ground, k = QuackDirector.size, t0 = s.t, radius: CGFloat = 14
        func ball(spin: CFTimeInterval) -> CALayer {
            let l = QuackArt.part(R(-17, -16, 34, 34), scale: kit.scale) { ctx in
                QuackArt.outline(ctx, [QuackArt.ellipse(.zero, 14.4, 12.6)], width: 0.5)
                FallArt.pumpkin(ctx, P(0, -12.4), 29, FallArt.pumpkins[1], lit: FallArt.plain, squat: 0.86)
            }.layer(at: .zero)
            if spin > 0 {
                let turn = CABasicAnimation(keyPath: "transform.rotation.z")
                turn.fromValue = 0
                turn.toValue = -2 * CGFloat.pi
                turn.duration = spin
                turn.beginTime = t0 + 0.6
                turn.repeatCount = .infinity
                l.add(turn, forKey: "roll")
            }
            return l
        }
        let pushed = ball(spin: 2.8)                                    // once round while he pushes it, which is from 0.6 on
        pushed.position = P(31, 12)
        s.cue { [unowned self] in
            self.pop(pushed, at: t0)
            self.fx.addSublayer(pushed)
        }
        s.face(1)
        s.pose(.front)
        s.hop(4, 0.32, at: 0.25)
        s.stand(0.6)
        s.key(.tilt, [(0, 0), (0.2, -0.14), (2.7, -0.14), (2.9, 0)])
        s.move(2.8 * 20, speed: 20, as: .walk)
        // off it goes
        let t1 = s.t, start = fallHere(s, since: t0) + 31 * k, speed: CGFloat = 38
        s.pose(.front)
        s.hop(7, 0.36)
        s.stand(0.5)
        // he gets round in front of it and holds up a wing
        s.move(120, speed: 92, as: .run)
        s.face(-1)
        s.pose(.front)
        s.hop(4, 0.26)
        let meet = fallHere(s, since: t0)
        let over = t1 + CFTimeInterval((meet - 14 - start) / speed)
        if over > s.t { s.stand(over - s.t) }
        let ry = 12 * k
        let path: [(t: CFTimeInterval, p: CGPoint)] = {
            var out: [(t: CFTimeInterval, p: CGPoint)] = [(t1, P(start, g + ry)), (over, P(meet - 14, g + ry))]
            for i in 1...8 {                                         // over the top of him
                let u = CGFloat(i) / 8
                out.append((over + 0.5 * CFTimeInterval(u), P(meet - 14 + 28 * u, g + ry + 11 * sin(u * .pi))))
            }
            for i in 1...6 {                                         // and along a little further, slower and slower
                let u = CGFloat(i) / 6
                out.append((over + 0.5 + 2.0 * CFTimeInterval(u), P(meet + 14 + 46 * (1 - (1 - u) * (1 - u)), g + ry)))
            }
            return out
        }()
        s.cue(t1 - s.t) { [unowned self] in
            pushed.removeFromSuperlayer()
            let sized = plainLayer(), l = ball(spin: 0)
            sized.addSublayer(l)
            l.transform = CATransform3DMakeScale(k, k, 1)
            let first = path[0].p.x, rolled = CAKeyframeAnimation(keyPath: "transform.rotation.z")
            let span = path[path.count - 1].t - t1, all = (path[path.count - 1].p.x - first) / (radius * k)
            let whole = (all / (2 * .pi)).rounded() * 2 * .pi        // it comes to rest the right way up
            rolled.values = path.map { NSNumber(value: Double(-($0.p.x - first) / (radius * k) * whole / all)) }
            rolled.keyTimes = path.map { NSNumber(value: max(0, min(1, ($0.t - t1) / span))) }
            rolled.duration = span
            rolled.beginTime = t1
            rolled.fillMode = .both
            rolled.isRemovedOnCompletion = false
            l.add(rolled, forKey: "roll")
            self.fallFly(sized, path, since: t0, stays: true)
        }
        // flat as a pancake
        s.key(.sy, [(0, 1), (0.18, 0.2), (1.2, 0.2), (1.34, 1.24), (1.5, 0.9), (1.64, 1.04), (1.76, 1)])
        s.key(.sx, [(0, 1), (0.18, 1.5), (1.2, 1.5), (1.34, 0.84), (1.5, 1.08), (1.64, 0.98), (1.76, 1)])
        s.cue(1.4) { [unowned self] in self.stars(for: 1.5) }
        s.stand(1.9)
        s.wobble(0.14, times: 5)
        s.stand(1.1)
        s.face(1)
        s.still = true
    }

    /// A bale to sit on, a whole pie, and nobody to share it with.
    func fallPie(_ s: Script, _ sp: Spot) {
        let pace: CFTimeInterval = 0.85
        s.go(to: sp.abs, speed: 30)
        s.pose(.front)
        s.face(1)
        s.leap(toY: sp.y, arc: 12, over: 0.5)
        s.cue { [unowned self] in self.carry(.fallPie, for: 40) }
        s.key(.sy, [(0, 0.86), (0.16, 1.05), (0.28, 1)])
        s.stand(0.9)
        for i in 0..<5 {                                             // head down, and up to chew
            s.key(.tilt, [(0, 0), (0.18, 0.34), (0.32, 0.34), (0.5, 0.02), (0.6, -0.03), (0.7, 0.02), (0.8, 0)])
            if i == 2 || i == 4 { s.cue(0.25) { [unowned self] in self.carry(i == 2 ? .fallPieHalf : .fallPieGone, for: 40) } }
            s.cue(0.3) { [unowned self] in self.fallCrumbs(ginger: RGBA(0xE0A04C), at: P(-9, 15), count: 5) }
            s.stand(pace)
        }
        s.key(.sx, [(0.2, 1), (0.7, 1.1), (1.8, 1.1), (2.3, 1)])           // full
        s.key(.tilt, [(0.2, 0), (0.7, -0.1), (1.8, -0.1), (2.2, 0)])
        s.stand(2.4)
        s.cue { [unowned self] in self.carry(nil, for: 1) }
        s.leap(toY: QuackDirector.ground, arc: 6, over: 0.45)
        s.key(.sy, [(0, 0.84), (0.16, 1.05), (0.28, 1)])
        s.stand(0.4)
        s.still = true
    }

    /// A few crumbs, or drops, falling from a point on him.
    private func fallCrumbs(ginger c: RGBA, at p: CGPoint, count: Int, up: CGFloat = 4, spread: CGFloat = 9) {
        let bit = makeBitmap(3, 3, scale: kit.scale, tone: Light.figure) { fillCircle($0, P(1.5, 1.5), 1.0, c) }
        let group = plainLayer(), now = scene.now
        for _ in 0..<count {
            let l = centeredImageLayer(bit, center: p), dx = rng.range(-1, 1) * spread, h = up * rng.range(0.5, 1.4)
            let fly = CAKeyframeAnimation(keyPath: "position")
            fly.values = (0...6).map { i -> NSValue in
                let t = CGFloat(i) / 6
                return NSValue(point: P(p.x + dx * t, p.y + h * 4 * t * (1 - t) - (p.y - 1) * t * t))
            }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [1, 1, 0]
            for a in [fly, fade] {
                a.duration = CFTimeInterval(rng.range(0.45, 0.8))
                a.beginTime = now
                a.fillMode = .both
                a.isRemovedOnCompletion = false
            }
            l.opacity = 0
            l.add(fly, forKey: "fly")
            l.add(fade, forKey: "fade")
            group.addSublayer(l)
        }
        fx.addSublayer(group)
        after(1) { group.removeFromSuperlayer() }
    }

    /// No hands. The apples know this.
    func fallBob(_ s: Script, _ sp: Spot) {
        let g = QuackDirector.ground, k = QuackDirector.size
        s.go(to: sp.abs - 25, speed: 30)
        s.face(1)
        s.pose(.front)
        s.hop(4, 0.32, at: 0.2)
        s.stand(0.7)
        let t1 = s.t, tubX = holderX(sp.abs, at: t1)
        s.cue { [unowned self] in                                    // the near side of the tub, to go in front of him
            let b = FallFarm.tub(scale: self.kit.scale, front: true)
            let near = centeredImageLayer(b, center: .zero)
            self.leave(near, at: P(tubX, sp.y - 4 + b.size.height / 2), since: t1, inFront: true)
            self.after(4.15) { near.removeFromSuperlayer() }         // he is out again, and will want to walk past it
        }
        s.pose(.run)                                                 // feet in the air and paddling
        let feet = P(-12 - g * 0, (26 - 0) / k)
        s.key(.tilt, [(0, 0), (0.25, -0.9), (0.5, -2.1)])
        s.key(.lift, [(0, 0), (0.25, 34), (0.5, feet.y)])
        s.shift(dx: tubX + feet.x - s.p.x, toY: g, over: 0.5)
        for i in 0..<3 {
            s.key(.tilt, [(0, -2.1), (0.2, -2.42), (0.75, -2.36), (1.0, -2.0), (1.25, -2.1)])
            s.key(.lift, [(0, feet.y), (0.2, feet.y - 3), (0.75, feet.y - 3), (1.0, feet.y + 2), (1.25, feet.y)])
            for dt in [0.16, 0.9] { s.cue(dt) { [unowned self] in self.fallCrumbs(ginger: RGBA(0xCFEAF8), at: P(20, 34), count: 9, up: 16, spread: 16) } }
            s.stand(i == 2 ? 1.3 : 1.25)
        }
        // got one
        s.key(.tilt, [(0, -2.1), (0.25, -1.0), (0.5, 0)])
        s.key(.lift, [(0, feet.y), (0.25, 48), (0.5, 0)])
        s.cue { [unowned self] in
            self.fallWear(.fallBobbed, for: 5, regardless: true)
            self.fallCrumbs(ginger: RGBA(0xCFEAF8), at: P(20, 34), count: 16, up: 24, spread: 24)
        }
        s.shift(dx: -17, toY: g, over: 0.5)
        s.pose(.front)
        s.key(.sy, [(0, 0.82), (0.16, 1.06), (0.28, 1)])
        s.cue(0.4) { [unowned self] in self.fallCrumbs(ginger: RGBA(0xCFEAF8), at: P(0, 26), count: 12, up: 8, spread: 22) }
        s.wobble(0.15, times: 6)
        s.hop(6, 0.4, at: 1.1)
        s.stand(2.4)
        s.still = true
    }
}
