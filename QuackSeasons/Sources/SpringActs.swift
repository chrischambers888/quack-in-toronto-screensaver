import AppKit
import QuartzCore

/// Somebody else in one of Quack's scenes: an animal or a thing that goes about the sidewalk beside him, in the same units.
/// It is given all it is going to do at once, like a `Script`, and is taken away when it has done it.
final class SpringExtra {
    let layer = plainLayer()                // where it is
    private let jig = plainLayer()          // hops and tilts
    private let flip = plainLayer()
    private let looks: [CALayer]            // one for each way it can be seen, such as standing and walking
    private var keys: [(t: CFTimeInterval, p: CGPoint)]
    private var shows: [(t: CFTimeInterval, i: Int)]
    private var faces: [(t: CFTimeInterval, f: CGFloat)]
    private var lifts: [(t: CFTimeInterval, v: CGFloat)] = [], tilts: [(t: CFTimeInterval, v: CGFloat)] = []
    private let v0: CGFloat

    init(_ looks: [CALayer], at t: CFTimeInterval, from p: CGPoint, show: Int = 0, facing: CGFloat = 1, in d: QuackDirector) {
        self.looks = looks
        keys = [(t, p)]
        shows = [(t, show)]
        faces = [(t, facing)]
        v0 = d.v0
        layer.addSublayer(jig)
        jig.addSublayer(flip)
        for l in looks { flip.addSublayer(l) }
    }

    var t: CFTimeInterval { keys[keys.count - 1].t }
    var p: CGPoint { keys[keys.count - 1].p }

    func show(_ i: Int) { shows.append((t, i)) }
    func face(_ f: CGFloat) { faces.append((t, f)) }
    /// To a point on the screen.
    func to(_ q: CGPoint, over dur: CFTimeInterval) { keys.append((t + max(0.01, dur), q)) }
    /// Keeps its place on the street, which slides away to the left.
    func stand(_ dur: CFTimeInterval) { to(P(p.x - v0 * CGFloat(dur), p.y), over: dur) }
    /// Keeps its place on the screen.
    func hold(_ dur: CFTimeInterval) { to(p, over: dur) }
    func stand(until end: CFTimeInterval) { if end > t { stand(end - t) } }
    func hop(_ h: CGFloat, _ dur: CFTimeInterval = 0.34, at dt: CFTimeInterval = 0) {
        for (k, v) in [(0.0, 0.0), (0.2, 0.64), (0.5, 1), (0.8, 0.64), (1, 0)] as [(Double, CGFloat)] { lifts.append((t + dt + dur * k, h * v)) }
    }
    func tilt(_ pts: [(CFTimeInterval, CGFloat)]) { for (dt, v) in pts { tilts.append((t + dt, v)) } }

    func install(in d: QuackDirector, above: Bool = false) {
        let end = t, start = keys[0].t
        if start > d.scene.now + 0.2 {                               // not here yet
            d.track(layer, "opacity", values: [0, 1].map { NSNumber(value: $0) }, times: [start, start + 0.3], end: end, discrete: false)
        }
        d.track(layer, "position", values: keys.map { NSValue(point: $0.p) }, times: keys.map { $0.t }, end: end, discrete: false)
        layer.position = p
        if looks.count > 1 {
            for (i, l) in looks.enumerated() {
                d.track(l, "opacity", values: shows.map { NSNumber(value: $0.i == i ? 1.0 : 0.0) }, times: shows.map { $0.t }, end: end, discrete: true)
                l.opacity = shows[shows.count - 1].i == i ? 1 : 0
            }
        }
        if faces.count > 1 { d.track(flip, "transform.scale.x", values: faces.map { NSNumber(value: Double($0.f)) }, times: faces.map { $0.t }, end: end, discrete: true) }
        flip.transform = CATransform3DMakeScale(faces[faces.count - 1].f, 1, 1)
        for (path, list) in [("transform.translation.y", lifts), ("transform.rotation.z", tilts)] where !list.isEmpty {
            var ks = list.sorted { $0.t < $1.t }
            if ks[0].t > keys[0].t { ks.insert((keys[0].t, 0), at: 0) }
            d.track(jig, path, values: ks.map { NSNumber(value: Double($0.v)) }, times: ks.map { $0.t }, end: max(end, ks[ks.count - 1].t + 0.01), discrete: false)
        }
        if above { d.holder.addSublayer(layer) } else { d.holder.insertSublayer(layer, below: d.root) }
        let l = layer
        d.after(max(0.1, end - d.scene.now)) { l.removeFromSuperlayer() }
    }
}

/// What Quack gets up to in spring.
extension QuackDirector {

    static var springActs: [Act] {
        var list: [Act] = [
            .anywhere("springducklings") { $0.springDucklings($1) },
            .anywhere("springsneeze") { $0.springSneeze($1) },
            .outing("springbicycle", ahead: false, [{ d, now in d.springBicycle(now); return true }]),
            .at("springboat", place: "pool") { $0.springBoat($1, $2) },
        ]
        // nobody flies a kite in the dark, or waters the flowers or has a picnic in the rain
        if SpringTime.fine {
            list += [.anywhere("springwater") { $0.springWater($1) }, .anywhere("springbutterfly") { $0.springButterfly($1) }]
            if Env.isDay { list.append(.anywhere("springkite") { $0.springKite($1) }) }
            list.append(.at("springpicnic", place: "springpicnic") { $0.springPicnic($1, $2) })
        }
        return list
    }

    private var springScale: CGFloat { kit.scale }

    /// Ducklings come up over the verge and fall in behind him. Whatever he does, they do. He tries one or two things.
    func springDucklings(_ s: Script) {
        let n = 5, g = QuackDirector.ground, sc = springScale
        let t0 = s.t
        s.face(1)
        s.pose(.walk)
        s.hold(3.4)                                                  // he has not noticed yet
        let noticed = s.t
        s.pose(.front)
        s.key(.tilt, [(0.3, 0), (0.55, 0.16), (1.1, 0.16), (1.35, 0)])
        s.stand(1.5)
        let first = s.t
        s.hop(11, 0.5)
        s.stand(1.7)
        let second = s.t
        for i in 0..<4 { s.face(i % 2 == 0 ? -1 : 1); s.stand(0.17) } // a twirl
        s.hop(8, 0.42)
        s.stand(1.9)
        let off = s.t
        s.pose(.walk)
        s.face(1)
        s.hold(3.6, dx: 22)
        s.pose(.front)                                               // and when he looks round again they have gone home
        s.key(.tilt, [(0.3, 0), (0.6, 0.14), (1.2, 0.14), (1.5, 0)])
        s.stand(1.8)
        s.still = true
        for i in 0..<n {
            let fi = CGFloat(i), late = CFTimeInterval(i) * 0.24, x = s0(s).x - 21 - fi * 10.5
            let e = SpringExtra([SpringCritters.chick(scale: sc, walking: false, phase: fi * 0.3), SpringCritters.chick(scale: sc, period: 0.36, phase: fi * 0.37)], at: t0, from: P(x - 34, -46), show: 1, in: self)
            e.hold(0.3 + late)
            e.to(P(x - 6, g - 1), over: 1.5)                         // over the top of the bank, across the road
            e.hop(5, 0.3, at: -0.3)
            e.to(P(x, g - 1), over: noticed + 0.12 - e.t)
            e.show(0)
            e.stand(until: first + 0.5 + late)
            e.hop(7, 0.36)
            e.stand(until: second + 0.75 + late * 0.8)
            for k in 0..<4 { e.face(k % 2 == 0 ? -1 : 1); e.stand(0.15) }
            e.hop(6, 0.34)
            e.stand(until: off + 0.2 + late * 0.5)
            e.show(1)
            e.to(P(e.p.x + 6, g - 1), over: 1.5)
            e.to(P(e.p.x - 30 - fi * 3, -48), over: 1.5)             // home for tea
            e.install(in: self)
        }
    }

    private func s0(_ s: Script) -> CGPoint { s.keys[0].p }

    /// He lets out a little more string than is wise.
    func springKite(_ s: Script) {
        let sc = springScale, f: CGFloat = s.p.x > W * 0.52 ? -1 : 1, g = QuackDirector.ground
        let reach = P(58, 92), colors = [RGBA(0xE8404E), RGBA(0xF8D040)]
        // the string and the kite are hinged at his wing, in his own units
        let rig = plainLayer(), sway = plainLayer()
        rig.position = P(f * 10, 19)
        rig.transform = CATransform3DMakeScale(f, 1, 1)
        rig.addSublayer(sway)
        sway.addSublayer(SpringCritters.part("kitestring", R(-2, -4, 64, 100), sc) { ctx in
            let line = QuackArt.smooth([.zero, P(reach.x * 0.4, reach.y * 0.24), P(reach.x * 0.76, reach.y * 0.62), reach], closed: false)
            ctx.addPath(line)
            ctx.setStrokeColor(RGBA(0xFBF6EA, 0.95).cg)
            ctx.setLineWidth(0.6)
            ctx.strokePath()
        }.layer(at: .zero))
        func kite() -> CALayer {
            let k = plainLayer()
            for j in 0..<5 {
                let bow = SpringCritters.part("quackkitebow", R(-4, -3, 8, 6), sc) { ctx in for m: CGFloat in [-1, 1] { fillPoly(ctx, [.zero, P(m * 3, 1.5), P(m * 3, -1.5)], colors[m < 0 ? 0 : 1]) } }.layer(at: P(-5 - CGFloat(j) * 2.6, -19 - CGFloat(j) * 6))
                QuackPose.loop(bow, "transform.translation.x", [-2.6, 2.6, -2.6], period: 0.9, phase: -CGFloat(j) * 0.17)
                k.addSublayer(bow)
            }
            k.addSublayer(SpringCritters.part("quackkite", R(-15, -18, 31, 34), sc) { ctx in
                let q: CGFloat = 14, m = CGMutablePath()
                m.addLines(between: [P(q * 0.24, q), P(-q * 0.74, q * 0.42), P(-q * 0.36, -q * 1.1), P(q * 0.86, q * 0.04)])
                m.closeSubpath()
                QuackArt.outline(ctx, [m], width: 0.6)
                SpringDecor.kite(ctx, .zero, q, colors, tail: false)
            }.layer(at: .zero))
            QuackPose.loop(k, "transform.rotation.z", [-0.14, 0.16, -0.14], period: 1.1)
            return k
        }
        let up = kite()
        up.position = reach
        sway.addSublayer(up)
        QuackPose.loop(sway, "transform.rotation.z", [-0.07, 0.06, -0.07], period: 2.3)
        let t0 = s.t
        fx.addSublayer(rig)
        // up it goes as he runs
        s.face(f)
        s.move(f * 62, speed: 40, as: .run)
        s.pose(.front)
        s.hop(5, 0.36, at: 0.2)
        s.stand(1.5)
        let gust = s.t
        let grow = [(t0, 0.06), (t0 + 0.4, 0.3), (gust - 1.4, 0.86), (gust, 0.9), (gust + 0.25, 1.06), (gust + 0.6, 1)] as [(CFTimeInterval, CGFloat)]
        // a gust: first it drags him along the sidewalk, and then it does not bother with the sidewalk
        s.pose(.run)
        s.key(.tilt, [(0, 0), (0.25, -0.22 * f), (0.8, -0.1 * f)])
        s.move(f * 34, speed: 62, as: .run)
        let air: [(dx: CGFloat, y: CGFloat, dt: CFTimeInterval)] = [(26, 20, 0.6), (22, 44, 0.7), (18, 32, 0.8), (20, 52, 0.8), (12, 45, 0.7)]
        var swing: [(CFTimeInterval, CGFloat)] = [], at: CFTimeInterval = 0
        for (i, a) in air.enumerated() { at += a.dt; swing.append((at, (i % 2 == 0 ? 0.34 : -0.26) * f)) }
        s.key(.tilt, swing)
        for a in air { s.jumpless(dx: f * a.dx, toY: g + a.y, over: a.dt) }
        // then the string breaks
        let snap = s.t, hand = P(s.p.x + rig.position.x * QuackDirector.size, s.p.y + 19 * QuackDirector.size)
        track(rig, "transform.scale.x", values: grow.map { NSNumber(value: Double($0.1 * f)) }, times: grow.map { $0.0 }, end: snap, discrete: false)
        track(rig, "transform.scale.y", values: grow.map { NSNumber(value: Double($0.1)) }, times: grow.map { $0.0 }, end: snap, discrete: false)
        let free = kite(), from = P(hand.x + f * reach.x * QuackDirector.size, hand.y + reach.y * QuackDirector.size)
        free.transform = CATransform3DMakeScale(f, 1, 1)
        let small = plainLayer()
        small.transform = CATransform3DMakeScale(QuackDirector.size, QuackDirector.size, 1)
        small.addSublayer(free)
        let gone = SpringExtra([small], at: snap, from: from, in: self)
        gone.to(P(from.x + f * 90, from.y + 120), over: 1.5)
        gone.to(P(from.x + f * 300, from.y + 620), over: 3.4)
        gone.tilt([(0, 0), (0.6, 0.4 * f), (1.4, -0.3 * f), (2.4, 0.3 * f), (4, 0)])
        s.cue { [weak self] in
            rig.removeFromSuperlayer()
            if let self { gone.install(in: self, above: true) }
        }
        s.pose(.front)
        s.key(.tilt, [(0, 0.1 * f), (0.3, -0.5 * f), (0.66, -6.283 * f), (0.6601, 0)])
        s.hold(0.16)                                                 // just long enough to see what has happened
        s.shift(dx: f * 8, toY: g, over: 0.5)
        s.key(.sy, [(-0.02, 1), (0.04, 0.68), (0.24, 1.08), (0.36, 1)])
        s.key(.sx, [(-0.02, 1), (0.04, 1.22), (0.24, 0.95), (0.36, 1)])
        s.cue { [weak self] in self?.stars(for: 1.8) }
        s.stand(1.9)
        s.key(.tilt, [(0, 0), (0.3, 0.12 * f), (1.4, 0.12 * f), (1.7, 0)])           // watches it go
        s.stand(2)
        s.still = true
    }

    /// Gives a seedling a drink. It was thirstier than it looked.
    func springWater(_ s: Script) {
        let sc = springScale, g = QuackDirector.ground, t0 = s.t
        let at = P(s.p.x - 22, g + 0.4), kind: SpringFlora.Kind = [.tulip, .rose, .daffodil][SpringTime.stage == .green ? 1 : (SpringTime.stage == .buds ? 2 : 0)], tall: CGFloat = 54
        carry(.springCan, for: 30)
        s.pose(.front)
        s.key(.tilt, [(0.5, 0), (0.8, 0.1), (1.5, 0.1), (1.7, 0)])
        s.stand(1.9)
        let pour = s.t
        s.cue { [weak self] in self?.carry(.springCanPouring, for: 30) }
        s.key(.tilt, [(0, 0), (0.3, 0.16), (2.5, 0.16), (2.8, 0)])
        s.stand(2.8)
        s.cue { [weak self] in self?.carry(.springCan, for: 30) }
        s.stand(0.7)
        let surge = s.t
        s.hop(12, 0.5, at: 0.22)                                     // good heavens
        s.key(.sy, [(0.9, 1), (1.0, 0.86), (1.2, 1.04), (1.3, 1)])
        s.key(.tilt, [(1.5, 0), (1.9, -0.2), (3.1, -0.2), (3.4, 0)])           // all the way up
        s.stand(3.5)
        s.cue { [weak self] in self?.carry(nil, for: 1) }
        s.hop(7, 0.4)
        s.stand(1.2)
        s.still = true

        let plant = plainLayer()
        let seedling = SpringCritters.part("giantbud", R(-8, -2, 16, 14), sc) { ctx in
            SpringFlora.plain = true
            for (a, l) in [(CGFloat(1.1), CGFloat(6)), (2.1, 6), (1.6, 8)] { SpringFlora.blade(ctx, .zero, P(cos(a) * l, sin(a) * l), 2.2, RGBA(0x6AB04E)) }
            SpringFlora.plain = false
            fillEllipse(ctx, R(-5, -1.4, 10, 2.6), RGBA(0x5A3E28))
        }.layer(at: .zero)
        let big = SpringCritters.part("giant-\(kind)", R(-26, -3, 52, tall + 22), sc) { ctx in
            SpringFlora.plain = true
            var r = RNG(3)
            fillEllipse(ctx, R(-7, -1.8, 14, 3.4), RGBA(0x5A3E28))
            SpringFlora.flower(ctx, kind, .zero, tall, lean: 0.05, rng: &r)
            SpringFlora.plain = false
        }.layer(at: .zero)
        plant.addSublayer(seedling)
        plant.addSublayer(big)
        big.opacity = 0
        leave(plant, at: at, since: t0)
        let fading = [(surge, 0.0), (surge + 0.01, 1.0)]
        track(big, "opacity", values: fading.map { NSNumber(value: $0.1) }, times: fading.map { $0.0 }, end: surge + 0.02, discrete: false)
        track(seedling, "opacity", values: fading.map { NSNumber(value: 1 - $0.1) }, times: fading.map { $0.0 }, end: surge + 0.02, discrete: false)
        big.opacity = 1
        seedling.opacity = 0
        for (path, v) in [("transform.scale.y", [0.12, 0.4, 0.36, 1.16, 0.94, 1.03, 1]), ("transform.scale.x", [0.3, 0.34, 0.42, 0.84, 1.08, 0.98, 1])] as [(String, [CGFloat])] {
            let times = [0, 0.18, 0.34, 0.62, 0.8, 0.95, 1.1].map { surge + $0 }
            track(big, path, values: v.map { NSNumber(value: Double($0)) }, times: times, end: surge + 1.1, discrete: false)
        }
        // the water
        let rain = plainLayer()
        for i in 0..<10 {
            let l = SpringCritters.part("waterdrop", R(-1, -1.6, 2, 3.2), sc) { ctx in fillEllipse(ctx, R(-0.55, -1.2, 1.1, 2.4), RGBA(0xBFE4F8)) }.layer(at: .zero), x = CGFloat(i % 5) * 1.3
            QuackPose.loop(l, "transform.translation.x", [-15.5 - x * 0.6, -19 - x], period: 0.42, phase: CGFloat(i) * 0.13, ease: false)
            QuackPose.loop(l, "transform.translation.y", [7 - x * 0.5, 4.6, 0.4], period: 0.42, phase: CGFloat(i) * 0.13, ease: false)
            rain.addSublayer(l)
        }
        rain.opacity = 0
        let falling: [(CFTimeInterval, Double)] = [(t0, 0), (pour + 0.3, 1), (pour + 2.5, 0)]
        track(rain, "opacity", values: falling.map { NSNumber(value: $0.1) }, times: falling.map { $0.0 }, end: pour + 3, discrete: true)
        let wet = plainLayer()
        wet.addSublayer(rain)
        leave(wet, at: P(s0(s).x, g), since: t0, inFront: true)
        after(pour + 3.2 - scene.now) { wet.removeFromSuperlayer() }
    }

    /// He chases it up and down, and when he has given up it comes and sits on his bill. At night it is a moth.
    func springButterfly(_ s: Script) {
        let sc = springScale, g = QuackDirector.ground, t0 = s.t, k = QuackDirector.size
        let sort: SpringCritters.Wings = Env.isNight ? .luna : rng.pick([.monarch, .blue, .swallowtail])
        let quick = SpringCritters.butterfly(sort, size: 0.92, scale: sc, period: 0.2), slow = SpringCritters.butterfly(sort, size: 0.92, scale: sc, period: 2.2)
        s.pose(.front)
        s.face(1)
        let b = SpringExtra([quick, slow], at: t0, from: P(s.p.x + 120, 62), in: self)
        func flutter(to q: CGPoint, over dur: CFTimeInterval) {      // never straight there
            let a = b.p, n = max(2, Int(dur / 0.22))
            for i in 1...n {
                let t = CGFloat(i) / CGFloat(n), last = i == n
                b.to(P(lerp(a.x, q.x, t) + (last ? 0 : rng.range(-4, 4)), lerp(a.y, q.y, t) + (last ? 0 : (i % 2 == 0 ? 5 : -5))), over: dur / CFTimeInterval(n))
            }
        }
        s.key(.tilt, [(0.9, 0), (1.3, -0.14), (1.8, -0.14), (2, 0)])
        s.stand(2)
        flutter(to: P(s.p.x + 20, 30), over: 2)
        for (i, dx) in ([56, -62, 44] as [CGFloat]).enumerated() {
            let from = s.t
            s.move(dx, speed: 46, as: .run)
            s.key(.sy, [(-0.16, 1), (-0.05, 0.86), (0.05, 1.08), (0.2, 1)])
            s.leap(toY: g, arc: 17, over: 0.5, dx: dx > 0 ? 9 : -9)            // snap
            s.stand(0.24)
            let spanT = s.t - from, next = i == 2 ? P(s.p.x + 4, 66) : P(s.p.x + (dx > 0 ? -18 : 18), 32)
            flutter(to: P(s.p.x + (dx > 0 ? 7 : -7), 27), over: spanT * 0.55)
            flutter(to: next, over: spanT * 0.45)
        }
        s.pose(.front)
        s.face(1)
        s.key(.sy, [(0, 1), (0.3, 0.88), (0.6, 0.95), (0.9, 0.87), (1.2, 0.95), (1.5, 0.88), (1.9, 1)])                   // puffed
        s.stand(2.2)
        let bill = P(s.p.x + 1.2 * k, g + 30 * k)
        flutter(to: P(bill.x + 3, bill.y + 14), over: max(0.5, s.t - b.t - 0.7))
        flutter(to: bill, over: 0.7)
        b.show(1)
        s.key(.tilt, [(0.1, 0), (0.5, 0.06), (1.4, 0.06), (1.9, -0.05), (2.8, -0.05), (3.1, 0)])                           // hardly breathing
        s.stand(3.3)
        b.stand(until: s.t - 0.1)
        b.show(0)
        flutter(to: P(b.p.x + 40, 50), over: 1.2)
        flutter(to: P(b.p.x + 150, 150), over: 3)
        b.to(P(b.p.x + 200, 560), over: 4)
        b.install(in: self, above: true)
        s.hop(7, 0.42, at: 0.4)
        s.hop(5, 0.36, at: 1)
        s.stand(1.9)
        s.still = true
    }

    /// Smells the flowers. It is a strong scent, and he is a light duck.
    func springSneeze(_ s: Script) {
        let sc = springScale, g = QuackDirector.ground
        let bunch: Carry = SpringTime.stage == .buds ? .springDaffodils : (SpringTime.stage == .blossom ? .springTulips : .springPeonies)
        carry(bunch, for: 40)
        s.pose(.front)
        s.face(1)
        s.hop(5, 0.36)
        s.stand(0.9)
        s.key(.tilt, [(0, 0), (0.3, 0.24), (1.1, 0.24), (1.4, 0)])             // a good long sniff
        s.key(.sy, [(0.4, 1), (0.9, 1.05), (1.4, 1)])
        s.stand(1.7)
        // ah… ah…
        s.key(.sy, [(0, 1), (0.35, 1.08), (0.6, 1.02), (1.05, 1.13), (1.3, 1.07), (1.75, 1.2), (1.95, 1.2), (2.03, 0.72), (2.3, 1.05), (2.45, 1)])
        s.key(.sx, [(0, 1), (0.35, 0.97), (0.6, 1), (1.05, 0.94), (1.3, 0.98), (1.75, 0.9), (1.95, 0.9), (2.03, 1.24), (2.3, 0.97), (2.45, 1)])
        s.key(.tilt, [(0, 0), (0.35, -0.08), (0.6, 0), (1.05, -0.14), (1.3, -0.04), (1.75, -0.22), (1.95, -0.22)])
        s.stand(1.98)
        // …choo
        let at = P(s.p.x - 3, g + 15)
        let colors: [UInt32] = SpringTime.stage == .buds ? [0xF9DE4E, 0xFBF0A8, 0xF2A83A] : (SpringTime.stage == .blossom ? SpringFlora.tulips : SpringFlora.peonies), tc = s.t
        s.cue { [weak self] in self?.carry(.springStalks, for: 14) }
        let burst = plainLayer()
        for i in 0..<24 {
            let a = -0.5 + 1.9 * hash01(i, 71), reach = 34 + 46 * hash01(i, 72), c = colors[i % colors.count]
            let l = SpringCritters.part("loosepetal-\(c)", R(-2, -2, 4, 4), sc) { ctx in SpringFlora.plain = true; SpringFlora.blade(ctx, P(-1.6, 0), P(1.6, 0.4), 2, RGBA(c)); SpringFlora.plain = false }.layer(at: at)
            let life = 1.6 + 1.5 * CFTimeInterval(hash01(i, 73)), end = P(at.x + cos(a) * reach - v0 * CGFloat(life), g + 1 - 4 * hash01(i, 74))
            let times = [0, 0.16, 0.45, 1].map { tc + life * $0 }
            track(l, "position", values: [at, P(at.x + cos(a) * reach * 0.7, at.y + sin(a) * reach * 0.6), P(at.x + cos(a) * reach - v0 * CGFloat(life) * 0.45, at.y + sin(a) * reach * 0.66), end].map { NSValue(point: $0) }, times: times, end: tc + life, discrete: false)
            track(l, "transform.rotation.z", values: [0, 9 * (hash01(i, 75) - 0.5)].map { NSNumber(value: Double($0)) }, times: [tc, tc + life], end: tc + life, discrete: false)
            track(l, "opacity", values: [0, 1, 1, 0].map { NSNumber(value: $0) }, times: [tc - 0.01, tc, tc + life, tc + life + 1.2], end: tc + life + 1.3, discrete: false)
            l.opacity = 0
            burst.addSublayer(l)
        }
        holder.addSublayer(burst)
        after(tc + 4.6 - scene.now) { burst.removeFromSuperlayer() }
        // backwards, head over heels, twice. He is hinged at the feet, so he has to be lifted as he goes round
        var turn: [(CFTimeInterval, CGFloat)] = [], lift: [(CFTimeInterval, CGFloat)] = []
        for i in 0...26 {
            let t = CGFloat(i) / 26, a = 4 * .pi * (1 - pow(1 - t, 1.5)), bounce = abs(sin(t * .pi * 3)) * 9 * (1 - t)
            turn.append((1.3 * CFTimeInterval(t), a))
            lift.append((1.3 * CFTimeInterval(t), 9 * (1 - cos(a)) + bounce))
        }
        turn.append((1.3001, 0))
        s.key(.tilt, turn)
        s.key(.lift, lift)
        s.shift(dx: -66, toY: g, over: 1.3)
        s.key(.sy, [(0, 0.8), (0.16, 1.07), (0.28, 1)])
        s.cue { [weak self] in self?.stars(for: 1.5) }
        s.stand(1.7)
        s.key(.tilt, [(0, 0), (0.3, 0.2), (1.5, 0.2), (1.8, 0)])               // what has become of them?
        s.stand(2)
        s.cue { [weak self] in self?.carry(nil, for: 1) }
        s.stand(0.4)
        s.still = true
    }

    /// He comes past on a bicycle somebody has lent him, with a duckling in the basket.
    func springBicycle(_ now: CFTimeInterval) {
        let sc = springScale, k = QuackDirector.size, size: CGFloat = 0.94
        let mover = plainLayer(), lean = plainLayer()
        let bike = SpringPeople.bicycle(color: 0xD85062, going: 0.62, flowers: false, scale: sc)
        bike.transform = CATransform3DMakeScale(size, size, 1)
        let pose = QuackPose(.run, kit: kit)
        pose.layer.transform = CATransform3DMakeScale(k, k, 1)
        pose.layer.position = P(-5, 7.4)
        let passenger = SpringCritters.chick(size: 0.9, scale: sc, afloat: true)
        passenger.position = P(19.4, 28.6)
        lean.addSublayer(passenger)
        lean.addSublayer(bike)
        lean.addSublayer(pose.layer)
        mover.addSublayer(lean)
        QuackPose.loop(lean, "transform.rotation.z", [-0.05, 0.045, -0.02, 0.06, -0.05], period: 1.5)
        QuackPose.loop(lean, "transform.translation.y", [0, 0.9, 0, 0.5, 0], period: 0.44)
        everyPose.append(pose)
        dress()
        holder.addSublayer(mover)
        let speed: CGFloat = 92, x0: CGFloat = -50, x1 = W + 60, g = QuackDirector.ground, dur = CFTimeInterval((x1 - x0) / speed)
        // once or twice he leaves the ground altogether
        var pts: [(CFTimeInterval, CGPoint)] = []
        let n = 60, jumps: [CGFloat] = [0.34, 0.66]
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n)
            var y = g
            for j in jumps where abs(t - j) < 0.05 { y += 13 * (1 - pow((t - j) / 0.05, 2)) }
            pts.append((now + dur * CFTimeInterval(t), P(lerp(x0, x1, t), y)))
        }
        mover.position = P(x1, g)
        track(mover, "position", values: pts.map { NSValue(point: $0.1) }, times: pts.map { $0.0 }, end: now + dur, discrete: false)

        let s = Script(self, at: now, from: P(-400, g), pose: nil, facing: 1)
        s.name = "springbicycle"
        s.hold(dur + 0.4)
        s.endPlace = .ahead
        s.cue { [weak self] in
            mover.removeFromSuperlayer()
            self?.everyPose.removeAll { $0 === pose }
        }
        install(s)
    }

    /// Lunch on the rug in the blossom garden. It is not only his lunch.
    func springPicnic(_ s: Script, _ sp: Spot) {
        let sc = springScale, g = QuackDirector.ground
        s.go(to: sp.abs - 2, speed: 23)
        s.pose(.front)
        s.face(1)
        s.leap(toY: sp.y - 4, arc: 8, over: 0.45)
        let sat = s.t
        s.cue { [weak self] in self?.carry(.springTart, for: 30) }
        s.key(.tilt, [(0.8, 0), (1.1, 0.16), (1.6, 0.16), (1.9, 0), (3.2, 0), (3.5, 0.16), (4.0, 0.16), (4.3, 0)])           // a bite, and another
        s.stand(4.6)
        // he sees what is going past
        let seen = s.t
        s.key(.tilt, [(0, 0), (0.2, -0.2), (1.5, -0.2), (1.8, 0)])
        s.stand(1.9)
        s.hop(9, 0.45)
        s.hop(6, 0.36, at: 0.65)
        s.stand(1.5)
        s.cue { [weak self] in self?.carry(nil, for: 1) }          // oh, let them have this as well
        s.key(.sy, [(0, 1), (0.2, 0.9), (0.9, 0.9), (1.1, 1)])
        s.stand(1.4)
        s.leap(toY: g, arc: 5, over: 0.4)
        s.stand(0.5)
        s.still = true

        // ants, in step, with a strawberry shortcake over their heads
        let file = plainLayer(), count = 8
        for i in 0..<count {
            let a = plainLayer()
            a.addSublayer(SpringCritters.part("ant", R(-3, -0.4, 6.4, 4), sc) { ctx in
                let c = RGBA(0x2A1A18)
                for (x, q) in [(CGFloat(-1.5), CGFloat(0.95)), (0, 0.6), (1.4, 0.75)] { fillCircle(ctx, P(x, 1.7), q, c) }
                for x: CGFloat in [-1, 0, 1] { strokeLine(ctx, [P(x * 0.6, 1.6), P(x * 1.5, 0)], c, 0.28) }
                strokeLine(ctx, [P(1.7, 2.2), P(2.7, 3.2)], c, 0.22)
                fillCircle(ctx, P(1.3, 2), 0.24, .white)
            }.layer(at: .zero))
            a.position = P(CGFloat(i) * 5.2, 0)
            QuackPose.loop(a, "transform.translation.y", [0, 0.8, 0], period: 0.24, phase: CGFloat(i) * 0.3)
            file.addSublayer(a)
        }
        let cake = SpringCritters.part("antcake", R(-7, -1, 14, 12), sc) { ctx in
            QuackArt.outline(ctx, [CGPath(rect: R(-5.4, 0, 10.8, 7.4), transform: nil)], width: 0.5)
            ctx.scaleBy(x: 1.7, y: 1.6)
            SpringDecor.shortcake(ctx, .zero)
        }.layer(at: P(12.6, 3.2))
        QuackPose.loop(cake, "transform.rotation.z", [-0.05, 0.05, -0.05], period: 0.5)
        file.addSublayer(cake)
        let x = s.p.x + v0 * CGFloat(s.t - sat)                      // where the rug was when he sat down
        let e = SpringExtra([file], at: sat + 1.6, from: P(x + 2 - v0 * 1.6, g + 3.4), in: self)
        e.to(P(x + 34 - v0 * CGFloat(seen - sat), g + 2), over: seen - sat - 1.6)
        e.to(P(e.p.x + 50 - v0 * 4, g - 1), over: 4)
        e.to(P(e.p.x + 40 - v0 * 2.4, -46), over: 2.4)               // over the road and into the long grass
        e.install(in: self, above: true)
    }

    /// Launches a paper boat on the pool in the square. She is not very well found.
    func springBoat(_ s: Script, _ sp: Spot) {
        let sc = springScale, g = QuackDirector.ground, water: CGFloat = -1
        s.go(to: sp.abs - 40, speed: 23)
        s.pose(.front)
        s.face(1)
        s.key(.sy, [(0.2, 1), (0.5, 0.84), (1.0, 0.84), (1.2, 1)])             // down to the water with her
        let launch = s.t + 0.7
        let boat = SpringCritters.part("paperboat", R(-13, -8, 26, 26), sc) { ctx in
            let hull = CGMutablePath(), sail = CGMutablePath()
            hull.addLines(between: [P(-11.4, 4.8), P(11.4, 4.8), P(7, -2.6), P(-7, -2.6)])
            hull.closeSubpath()
            sail.addLines(between: [P(-6, 4.8), P(6, 4.8), P(0, 14)])
            sail.closeSubpath()
            QuackArt.outline(ctx, [sail, hull], width: 0.5)
            fillPoly(ctx, [P(-6, 4.8), P(0, 4.8), P(0, 14)], RGBA(0xF4F0E4))
            fillPoly(ctx, [P(6, 4.8), P(0, 4.8), P(0, 14)], RGBA(0xD0CCC4))
            SpringCritters.coat(ctx, [hull], box: R(-11.4, -2.6, 23, 7.4), top: RGBA(0xFFFDF6), bottom: RGBA(0xCFCBC2), edge: 0) {
                for i in 0..<4 { strokeLine(ctx, [P(-9, 3.4 - CGFloat(i) * 1.5), P(9, 3.4 - CGFloat(i) * 1.5)], RGBA(0x8A8A92, 0.5), 0.3) }      // it was the newspaper
            }
            fillPoly(ctx, [P(0, 14), P(0, 17), P(5, 15.5)], RGBA(0xE0303A))
            strokeLine(ctx, [P(0, 13), P(0, 17.2)], QuackArt.ink, 0.4)
        }
        // she floats in a window whose sill is the water line, so that she can go down behind it
        let pane = plainLayer(), hull = boat.layer(at: P(20, 1.2))
        pane.bounds = R(0, 0, 40, 40)
        pane.masksToBounds = true
        pane.addSublayer(hull)
        let ripples = SpringCritters.part("ripples", R(-17, -2.4, 34, 4.8), sc) { ctx in
            ctx.setStrokeColor(RGBA(0xE8F4FC, 0.8).cg)
            ctx.setLineWidth(0.5)
            ctx.strokeEllipse(in: R(-14, -1.4, 28, 2.8))
            ctx.setStrokeColor(RGBA(0xE8F4FC, 0.45).cg)
            ctx.strokeEllipse(in: R(-16.4, -2, 32.8, 4))
        }.layer(at: P(20, 0))
        QuackPose.loop(ripples, "transform.scale.x", [0.86, 1.04, 0.86], period: 1.9)
        let whole = plainLayer()
        whole.addSublayer(ripples)
        whole.addSublayer(pane)
        let sail = CFTimeInterval(4.6), sunk = launch + sail + 1.9
        let e = SpringExtra([whole], at: launch, from: P(s.p.x - v0 * 0.7 + 2, water), in: self)
        e.to(P(e.p.x + 70 - v0 * CGFloat(sail), water + 2), over: sail)
        e.stand(3.6)
        e.install(in: self)
        whole.opacity = 0
        track(whole, "opacity", values: [0, 1, 1, 0].map { NSNumber(value: $0) }, times: [launch - 0.05, launch + 0.15, sunk + 0.6, sunk + 1.5], end: sunk + 1.6, discrete: false)
        let rock: [(CFTimeInterval, CGFloat)] = [(0, 0), (0.6, 0.1), (1.3, -0.09), (2.0, 0.1), (2.7, -0.08), (3.4, 0.12), (4.2, 0.1), (4.8, 0.3), (5.5, 0.62), (6.5, 0.9)]
        track(hull, "transform.rotation.z", values: rock.map { NSNumber(value: Double($0.1)) }, times: rock.map { launch + $0.0 }, end: launch + 6.5, discrete: false)
        let sink: [(CFTimeInterval, CGFloat)] = [(0, 5), (0.3, 0), (2, 0), (3.4, -1.4), (4.6, -4), (5.6, -9), (6.5, -27)]
        track(hull, "transform.translation.y", values: sink.map { NSNumber(value: Double($0.1)) }, times: sink.map { launch + $0.0 }, end: launch + 6.5, discrete: false)
        for i in 0..<6 {                                             // the last of her
            let b = SpringCritters.part("bubble", R(-1.6, -1.6, 3.2, 3.2), sc) { ctx in ctx.setStrokeColor(RGBA(0xF0FAFF, 0.95).cg); ctx.setLineWidth(0.35); ctx.strokeEllipse(in: R(-1.1, -1.1, 2.2, 2.2)); fillCircle(ctx, P(-0.3, 0.4), 0.3, .white) }.layer(at: P(15 + CGFloat(i) * 2.1, 0.6))
            b.opacity = 0
            let t = sunk - 0.5 + CFTimeInterval(i) * 0.19
            track(b, "opacity", values: [0, 1, 0].map { NSNumber(value: $0) }, times: [t, t + 0.12, t + 0.6], end: t + 0.61, discrete: false)
            track(b, "transform.translation.y", values: [0, 4.5].map { NSNumber(value: $0) }, times: [t, t + 0.6], end: t + 0.61, discrete: false)
            whole.addSublayer(b)
        }
        s.stand(1.5)
        for i in 0..<3 { s.hop(8, 0.42, at: 0.2 + CFTimeInterval(i) * 0.62) }  // she floats!
        s.stand(2.4)
        s.go(to: sp.abs - 8, speed: 20)
        s.pose(.front)
        s.stand(max(0.4, sunk - s.t))
        s.key(.sy, [(0, 1), (0.5, 0.86), (2.0, 0.86), (2.4, 1)])               // a moment's silence
        s.key(.tilt, [(0, 0), (0.5, 0.14), (2.0, 0.14), (2.4, 0)])
        s.stand(2.6)
        s.leap(toY: g, arc: 4, over: 0.3)
        s.still = true
    }
}

extension QuackDirector.Script {
    /// Carried through the air to a new height, `dx` further across the screen, whatever the street is doing.
    func jumpless(dx: CGFloat, toY y: CGFloat, over dur: CFTimeInterval) { jump(to: P(p.x + dx, y), arc: 0, over: dur) }
}
