import AppKit
import QuartzCore

/// A place along the street where Quack can do something.
struct Spot {
    enum Kind {
        case door(ShopArt.Display)
        case arena
        case window
        case stall
        case bench
        case rink(width: CGFloat)
        case sign(tops: [CGFloat])              // centres of the letters, relative to `abs`
    }
    let kind: Kind
    let abs: CGFloat                            // position along the storefront strip, in its absolute units
    let y: CGFloat                              // height there: the ground, a seat, the ice, the top of the letters
    let id: Int
}

/// Decides what Quack does next and animates him doing it.
///
/// He lives in a layer that does not scroll, so "walking along with the camera" means standing
/// still on screen with his feet going, and "standing still on the street" means sliding left
/// at exactly the speed of the storefronts. Each thing he does is a short script: a list of
/// positions, poses and one-off squashes and hops, all handed to Core Animation up front with
/// absolute start times. Nothing here runs per frame; the slow timer only notices when one
/// script has finished and writes the next.
final class QuackDirector {

    enum Place { case street, ahead, behind }

    enum Channel: String, CaseIterable {
        case alpha = "opacity"
        case lift = "transform.translation.y"
        case tilt = "transform.rotation.z"
        case sx = "transform.scale.x"
        case sy = "transform.scale.y"
        var rest: CGFloat { (self == .lift || self == .tilt) ? 0 : 1 }
    }

    static let ground: CGFloat = -7             // the sidewalk, a little in front of the shop doors
    static let size: CGFloat = 0.6              // his size on the street, against the size he is drawn
    static let debug = ProcessInfo.processInfo.environment["QUACK_DEBUG"] != nil

    /// Everything he knows how to do. He works through the whole list, in a fresh order each
    /// time round, before doing any of it twice.
    static let tasks = ["shop", "window", "arena", "stall", "bench", "skate", "perch",
                        "slip", "snowball", "carol", "snowduck", "flakes", "snowman", "angel", "bigball", "snowdive",
                        "tram", "roof", "sleigh", "slide", "peek", "chase", "wave"]
    /// The ones that can only be done where a particular place is going by.
    static let places: Set<String> = ["shop", "window", "arena", "stall", "bench", "skate", "perch"]
    /// The ones that take him out of the picture for a while. He does not set off on one of
    /// these when somewhere he still needs to visit is about to come by.
    static let outings: Set<String> = ["tram", "roof", "sleigh", "slide", "peek", "chase"]

    private static func suits(_ task: String, _ kind: Spot.Kind) -> Bool {
        switch (task, kind) {
        case ("shop", .door), ("arena", .arena), ("window", .window), ("stall", .stall), ("bench", .bench), ("skate", .rink), ("perch", .sign): return true
        default: return false
        }
    }

    private unowned let scene: TorontoScene
    private let strip: Strip
    private let plan: StreetPlan
    private let holder: CALayer                 // in front of the shops, behind the streetcar; storefront units
    private let front: CALayer                  // in front of everything on the ground; screen units
    private let kit: QuackArt.Kit
    private var rng: RNG
    let W: CGFloat                              // width of the screen in the holder's units
    let v0: CGFloat                             // speed of the street sliding past, in the holder's units

    private let root = plainLayer()             // where he is
    private let jig = plainLayer()              // hops, tumbles, squashes, fades
    private let flip = plainLayer()             // which way he faces
    private let fx = plainLayer()               // stars, notes, a snowball to push: things that go where he goes
    private var poses: [QuackPose.Kind: QuackPose] = [:]
    private var everyPose: [QuackPose] = []     // including the ones on the streetcar and the sleigh

    private var script: Script?
    private var actEnd: CFTimeInterval = 0
    private var epoch: CFTimeInterval = 0
    private var place = Place.street
    private var cues: [(t: CFTimeInterval, f: () -> Void)] = []
    private var used = Set<Int>()
    private var restless = false                // he has just stood about; time to walk

    private var pending: [String] = []          // not yet done this time round
    private var owed: [String] = []             // left over from earlier rounds: places that had not come by
    private var history: [String] = []          // what he has done, most recent last
    private var lastDone: [String: CFTimeInterval] = [:]
    private var chain: [String] = []            // the rest of a task that takes him out of the picture
    private var forced: [String]                // testing: do these first
    private var slideLeftNext = false

    private var toque = false, scarf = false, snow = false
    private var held: QuackArt.Item?
    private var gearUntil: CFTimeInterval = 0, heldUntil: CFTimeInterval = 0, snowUntil: CFTimeInterval = 0

    init(scene: TorontoScene, strip: Strip, plan: StreetPlan, holder: CALayer, front: CALayer, scale: CGFloat, seed: UInt64, forced: [String], now: CFTimeInterval) {
        self.scene = scene
        self.strip = strip
        self.plan = plan
        self.holder = holder
        self.front = front
        self.forced = forced
        rng = RNG(seed)
        W = scene.wu / strip.zoom
        v0 = strip.speed / strip.zoom
        kit = QuackArt.kit(scale: scale * strip.zoom)
        let sizer = plainLayer()
        sizer.transform = CATransform3DMakeScale(QuackDirector.size, QuackDirector.size, 1)

        holder.addSublayer(root)
        root.addSublayer(sizer)
        sizer.addSublayer(jig)
        jig.addSublayer(flip)
        sizer.addSublayer(fx)
        for kind in QuackPose.Kind.allCases where kind != .slide {
            let p = QuackPose(kind, kit: kit)
            p.layer.opacity = kind == .walk ? 1 : 0
            flip.addSublayer(p.layer)
            poses[kind] = p
            everyPose.append(p)
        }
        epoch = now
        // He starts out strolling along with us, a little left of centre.
        let s = Script(self, at: now, from: P(W * 0.42, QuackDirector.ground), pose: .walk, facing: 1)
        s.cruise(to: W * 0.44, over: 2.5)
        install(s)
    }

    /// For the test harness: what is actually on screen right now.
    func describe() -> String {
        var out: [String] = []
        for kind in QuackPose.Kind.allCases {
            guard let l = poses[kind]?.layer else { continue }
            out.append(String(format: "%@ %.0f/%.0f", "\(kind)", l.opacity, l.presentation()?.opacity ?? -1))
        }
        let p = root.presentation()?.position ?? .zero
        let rot = (jig.presentation()?.value(forKeyPath: "transform.rotation.z") as? NSNumber)?.doubleValue ?? 0
        return String(format: "T=%.2f quack shows [%@] at (%.0f, %.0f) tilt %.2f alpha %.2f", scene.now - epoch, out.joined(separator: ", "),
                      Double(p.x), Double(p.y), rot, Double(jig.presentation()?.opacity ?? -1))
    }

    // MARK: - Geometry

    /// Where a point fixed to the street is, in the holder's units, at time `t`.
    func holderX(_ abs: CGFloat, at t: CFTimeInterval) -> CGFloat { strip.screenX(abs: abs, at: t) / strip.zoom }

    private func pos(at t: CFTimeInterval) -> CGPoint { script?.pos(at: t) ?? P(W * 0.42, QuackDirector.ground) }

    // MARK: - Scripts

    final class Script {
        unowned let d: QuackDirector
        let start: CFTimeInterval
        private(set) var keys: [(t: CFTimeInterval, p: CGPoint)]
        private(set) var poses: [(t: CFTimeInterval, k: QuackPose.Kind?)]
        private(set) var faces: [(t: CFTimeInterval, f: CGFloat)]
        fileprivate var chans: [Channel: [(t: CFTimeInterval, v: CGFloat)]] = [:]
        fileprivate var cues: [(t: CFTimeInterval, f: () -> Void)] = []
        var endPlace = Place.street
        var name = ""
        var still = false                           // he ends this having stood about on the street

        init(_ d: QuackDirector, at t: CFTimeInterval, from p: CGPoint, pose: QuackPose.Kind?, facing: CGFloat) {
            self.d = d
            start = t
            keys = [(t, p)]
            poses = [(t, pose)]
            faces = [(t, facing)]
        }

        var t: CFTimeInterval { keys[keys.count - 1].t }
        var p: CGPoint { keys[keys.count - 1].p }
        var facing: CGFloat { faces[faces.count - 1].f }
        var posing: QuackPose.Kind? { poses[poses.count - 1].k }

        func pos(at time: CFTimeInterval) -> CGPoint {
            if time <= keys[0].t { return keys[0].p }
            for i in 1..<max(1, keys.count) where time <= keys[i].t {
                let a = keys[i - 1], b = keys[i]
                return lerp(a.p, b.p, CGFloat((time - a.t) / max(0.0001, b.t - a.t)))
            }
            return P(p.x + velocity * CGFloat(time - t), p.y)
        }

        /// How fast he is moving across the screen as the script ends.
        var velocity: CGFloat {
            guard keys.count > 1 else { return 0 }
            let a = keys[keys.count - 2], b = keys[keys.count - 1]
            return (b.p.x - a.p.x) / CGFloat(max(0.0001, b.t - a.t))
        }

        func pose(_ k: QuackPose.Kind?) { if k != posing { poses.append((t, k)) } }
        func face(_ f: CGFloat) { if f != facing { faces.append((t, f)) } }

        /// Stands where he is on the street, which carries him left across the screen.
        func stand(_ dur: CFTimeInterval) { keys.append((t + dur, P(p.x - d.v0 * CGFloat(dur), p.y))) }

        /// Stays where he is on the screen (or drifts by `dx`).
        func hold(_ dur: CFTimeInterval, dx: CGFloat = 0) { keys.append((t + dur, P(p.x + dx, p.y))) }

        /// Moves `dx` along the street at `speed`, in the walk or the run.
        func move(_ dx: CGFloat, speed: CGFloat, as k: QuackPose.Kind? = nil) {
            let dur = CFTimeInterval(Swift.abs(dx) / max(1, speed))
            face(dx >= 0 ? 1 : -1)
            pose(k ?? (speed > 27 ? .run : .walk))
            keys.append((t + dur, P(p.x + dx - d.v0 * CGFloat(dur), p.y)))
        }

        /// Walks to a point fixed on the street.
        func go(to abs: CGFloat, speed: CGFloat, as k: QuackPose.Kind? = nil) {
            let dx = d.holderX(abs, at: t) - p.x
            if Swift.abs(dx) > 0.6 { move(dx, speed: speed, as: k) }
        }

        /// Keeps pace with the camera while drifting to `x` on the screen.
        func cruise(to x: CGFloat, over wanted: CFTimeInterval, maxSpeed: CGFloat = 30, atMost: CFTimeInterval = 16) {
            var dur = max(0.4, wanted)
            var v = d.v0 + (x - p.x) / CGFloat(dur)
            if v > maxSpeed {
                v = maxSpeed
                dur = CFTimeInterval((x - p.x) / (maxSpeed - d.v0))
            } else if v < 9 {
                v = 9
                dur = CFTimeInterval((p.x - x) / (d.v0 - 9))
            }
            dur = max(0.3, min(dur, atMost))                    // if it is a long way, he gets part of the way there
            face(1)
            pose(v > 27 ? .run : .walk)
            keys.append((t + dur, P(p.x + (v - d.v0) * CGFloat(dur), p.y)))
        }

        func key(_ c: Channel, _ pts: [(CFTimeInterval, CGFloat)]) {
            for (dt, v) in pts { chans[c, default: []].append((t + dt, v)) }
        }

        func hop(_ h: CGFloat, _ dur: CFTimeInterval = 0.42, at dt: CFTimeInterval = 0) {
            key(.lift, [(dt, 0), (dt + dur * 0.2, h * 0.64), (dt + dur * 0.5, h), (dt + dur * 0.8, h * 0.64), (dt + dur, 0)])
            key(.sy, [(dt, 1), (dt + dur * 0.5, 1.06), (dt + dur, 0.94), (dt + dur + 0.1, 1)])
        }

        /// Shifts `dx` along the street, to height `y`, over `dur`, with no change of pose.
        func shift(dx: CGFloat, toY y: CGFloat, over dur: CFTimeInterval) {
            keys.append((t + dur, P(p.x + dx - d.v0 * CGFloat(dur), y)))
        }

        /// Jumps to a new height (a bench, the ice, the top of a letter), `dx` further along the street.
        func leap(toY y: CGFloat, arc: CGFloat, over dur: CFTimeInterval = 0.5, dx: CGFloat = 0) {
            hop(arc, dur)
            shift(dx: dx, toY: y, over: dur)
        }

        /// Jumps to a point on the screen.
        func jump(to q: CGPoint, arc: CGFloat, over dur: CFTimeInterval) {
            hop(arc, dur)
            keys.append((t + dur, q))
        }

        /// Is carried across the screen at `vx` (aboard something).
        func glide(vx: CGFloat, for dur: CFTimeInterval) { keys.append((t + dur, P(p.x + vx * CGFloat(dur), p.y))) }

        func wobble(_ amount: CGFloat, times n: Int, each: CFTimeInterval = 0.11) {
            var pts: [(CFTimeInterval, CGFloat)] = [(0, 0)]
            for i in 0..<n { pts.append((CFTimeInterval(i + 1) * each, (i % 2 == 0 ? amount : -amount) * (1 - CGFloat(i) / CGFloat(n + 1)))) }
            pts.append((CFTimeInterval(n + 1) * each, 0))
            key(.tilt, pts)
        }

        func cue(_ dt: CFTimeInterval = 0, _ f: @escaping () -> Void) { cues.append((t + dt, f)) }
    }

    private func track(_ layer: CALayer, _ keyPath: String, values: [Any], times: [CFTimeInterval], end: CFTimeInterval, discrete: Bool) {
        guard let first = times.first, end > first, !values.isEmpty else { return }
        let a = CAKeyframeAnimation(keyPath: keyPath)
        let span = end - first
        var kt = times.map { NSNumber(value: max(0, min(1, ($0 - first) / span))) }
        var vals = values
        if discrete {
            kt.append(1)
        } else if let lastTime = times.last, lastTime < end - 0.0001, let lastValue = values.last {
            vals.append(lastValue)
            kt.append(1)
        }
        a.values = vals
        a.keyTimes = kt
        a.calculationMode = discrete ? .discrete : .linear
        a.duration = span
        a.beginTime = first
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        layer.add(a, forKey: keyPath)
    }

    private func install(_ s: Script) {
        if s.keys.count < 2 { s.stand(0.3) }
        let tail: CFTimeInterval = 2                  // carry on the same way if the next script is written a moment late
        let end = s.t + tail
        var pts = s.keys.map { NSValue(point: $0.p) }
        var times = s.keys.map { $0.t }
        pts.append(NSValue(point: P(s.p.x + s.velocity * CGFloat(tail), s.p.y)))
        times.append(end)
        track(root, "position", values: pts, times: times, end: end, discrete: false)
        root.position = s.p

        for (kind, pose) in poses {
            track(pose.layer, "opacity", values: s.poses.map { NSNumber(value: $0.k == kind ? 1.0 : 0.0) }, times: s.poses.map { $0.t }, end: end, discrete: true)
            pose.layer.opacity = s.posing == kind ? 1 : 0
        }
        track(flip, "transform.scale.x", values: s.faces.map { NSNumber(value: Double($0.f)) }, times: s.faces.map { $0.t }, end: end, discrete: true)
        flip.transform = CATransform3DMakeScale(s.facing, 1, 1)

        for c in Channel.allCases {
            jig.removeAnimation(forKey: c.rawValue)
            guard var ks = s.chans[c], !ks.isEmpty else { continue }
            ks.sort { $0.t < $1.t }
            if ks[0].t > s.start + 0.0001 { ks.insert((s.start, c.rest), at: 0) }
            track(jig, c.rawValue, values: ks.map { NSNumber(value: Double($0.v)) }, times: ks.map { $0.t }, end: end, discrete: false)
        }
        cues.append(contentsOf: s.cues)
        cues.sort { $0.t < $1.t }
        if QuackDirector.debug {
            let poseLog = s.poses.map { String(format: "%.1f:%@", $0.t - s.start, $0.k.map { "\($0)" } ?? "hidden") }.joined(separator: " ")
            print(String(format: "quack @%6.1f %-10@ %5.1fs  x %4.0f→%4.0f  [%@]", s.start - epoch, s.name as NSString, s.t - s.start,
                         Double(s.keys[0].p.x), Double(s.p.x), poseLog))
        }
        script = s
        actEnd = s.t
    }

    private func begin(_ now: CFTimeInterval) -> Script {
        Script(self, at: now, from: pos(at: now), pose: script?.posing ?? .walk, facing: script?.facing ?? 1)
    }

    private func after(_ seconds: CFTimeInterval, _ f: @escaping () -> Void) {
        cues.append((scene.now + seconds, f))
        cues.sort { $0.t < $1.t }
    }

    // MARK: - The clock

    func tick(_ now: CFTimeInterval) {
        while let c = cues.first, c.t <= now {
            cues.removeFirst()
            c.f()
        }
        if (toque || scarf) && now > gearUntil {
            toque = false
            scarf = false
            dress()
        }
        if held != nil && now > heldUntil {
            held = nil
            dress()
        }
        if snow && now > snowUntil {
            snow = false
            dress()
        }
        guard now >= actEnd else { return }
        if let s = script {
            place = s.endPlace
            restless = s.still
        }
        plan.forget(before: strip.abs(screenX: -500, at: now))
        if used.count > 200 { used = used.intersection(Set(plan.spots.map { $0.id })) }
        choose(now)
    }

    private func choose(_ now: CFTimeInterval) {
        // the rest of something already begun: he has left the picture and is about to come back in style
        if let step = chain.first {
            if step == "santa!" && !scene.offerSanta(now) {
                wait(now, 1.5)                                  // the sky is busy; give it a moment
                return
            }
            chain.removeFirst()
            switch step {
            case "santa!": hitchSanta(now); return
            case "slideL!": bellySlide(now, rightward: false); return
            case "slideR!": bellySlide(now, rightward: true); return
            case "peek!": peek(now); return
            default: break
            }
        }
        switch place {
        case .ahead: arrive(now)
        case .behind: catchUp(now)
        case .street: onStreet(now)
        }
    }

    /// Out of sight, biding his time.
    private func wait(_ now: CFTimeInterval, _ seconds: CFTimeInterval) {
        let s = Script(self, at: now, from: P(place == .ahead ? W + 400 : -400, QuackDirector.ground), pose: nil, facing: 1)
        s.name = "wait"
        s.hold(seconds)
        s.endPlace = place
        install(s)
    }

    private func record(_ name: String, _ now: CFTimeInterval) {
        history.append(name)
        if history.count > 60 { history.removeFirst(history.count - 60) }
        lastDone[name] = now
    }

    private func onStreet(_ now: CFTimeInterval) {
        let s = begin(now)
        let x = s.p.x
        if x < -30 {                                            // he has been left behind
            place = .behind
            catchUp(now)
            return
        }
        if x > W + 30 {
            place = .ahead
            arrive(now)
            return
        }
        if x < W * 0.2 || (restless && x < W * 0.36) {
            hurry(s)
            install(s)
            return
        }
        if restless {                                           // a breather between one thing and the next
            stroll(s, for: CFTimeInterval(rng.range(1.6, 3)))
            install(s)
            return
        }
        while !forced.isEmpty {
            let name = forced.removeFirst()
            if start(name, s, now) {
                pending.removeAll { $0 == name }
                record(name, now)
                install(s)
                return
            }
        }
        // Work through the list: every task once, in a fresh order each time round.
        let isPlace = { (name: String) in QuackDirector.places.contains(name) }
        if !pending.contains(where: { !isPlace($0) }) {
            // Everything that can be done anywhere has been done. Whatever is left is waiting for
            // its place to come by: he still owes those, and meanwhile starts round again, with
            // whatever he did most recently put to the back of the queue.
            for name in pending where !owed.contains(name) { owed.append(name) }
            var fresh = QuackDirector.tasks
            for i in stride(from: fresh.count - 1, to: 0, by: -1) { fresh.swapAt(i, rng.int(0, i)) }
            let late = Set(history.suffix(9))
            pending = fresh.filter { !late.contains($0) } + fresh.filter { late.contains($0) }
        }
        func attempt(_ names: [String]) -> Bool {
            for name in names where start(name, s, now) {
                if let i = owed.firstIndex(of: name) { owed.remove(at: i) } else { pending.removeAll { $0 == name } }
                record(name, now)
                install(s)
                return true
            }
            return false
        }
        let recent = Set(history.suffix(7))
        var needed = owed
        for name in pending where isPlace(name) && !needed.contains(name) { needed.append(name) }
        let others = pending.filter { !isPlace($0) }
        // Is somewhere he still needs to visit on its way? (The street is laid out a little beyond the right edge.)
        let soon = needed.contains { task in
            !recent.contains(task) && plan.spots.contains { !used.contains($0.id) && QuackDirector.suits(task, $0.kind) && holderX($0.abs, at: now) > x - 40 }
        }
        // 1. A place he needs is here now: it will not be here for long, so it comes first.
        if attempt(needed.filter { !recent.contains($0) }) { return }
        // 2. Otherwise the next thing on the list, but no outings while a place he needs is nearly here.
        if attempt(others.filter { !recent.contains($0) && !(soon && QuackDirector.outings.contains($0)) }) { return }
        // 3. Nothing fits just now: a few steps, and look again.
        if soon {                                               // …walking on to meet whatever is coming
            s.name = "stroll"
            s.cruise(to: min(W * 0.7, max(x, W * 0.45) + 90), over: 2.5, maxSpeed: 36)
            install(s)
            return
        }
        if attempt(others + needed) { return }
        stroll(s, for: 3)
        install(s)
    }

    /// Begins the named task if it can be done here and now. Says whether it did.
    private func start(_ name: String, _ s: Script, _ now: CFTimeInterval) -> Bool {
        let x = s.p.x
        func spot(back: CGFloat = 60, _ want: (Spot.Kind) -> Bool) -> Spot? {
            plan.spots.first { sp in
                guard !used.contains(sp.id), want(sp.kind) else { return false }
                let hx = holderX(sp.abs, at: now)
                return hx > max(50, x - back) && hx < min(W - 30, x + 340) && abs(hx - x) > 14
            }
        }
        switch name {
        case "shop":
            guard let sp = spot({ if case .door = $0 { return true } else { return false } }) else { return false }
            visitShop(s, sp)
        case "arena":
            guard let sp = spot({ if case .arena = $0 { return true } else { return false } }) else { return false }
            visitShop(s, sp)
        case "window":
            guard let sp = spot({ if case .window = $0 { return true } else { return false } }) else { return false }
            windowShop(s, sp)
        case "stall":
            guard let sp = spot({ if case .stall = $0 { return true } else { return false } }) else { return false }
            visitStall(s, sp)
        case "bench":
            guard let sp = spot({ if case .bench = $0 { return true } else { return false } }) else { return false }
            sit(s, sp)
        case "perch":
            guard let sp = plan.spots.first(where: { sp in
                guard !used.contains(sp.id), case .sign(let tops) = sp.kind else { return false }
                let hx = holderX(sp.abs, at: now)
                return tops.contains { hx + $0 > max(60, x - 420) && hx + $0 < min(W - 30, x + 340) }
            }) else { return false }
            perch(s, sp)
        case "skate":
            guard let sp = plan.spots.first(where: { sp in
                guard !used.contains(sp.id), case .rink(let w) = sp.kind else { return false }
                let hx = holderX(sp.abs, at: now)
                return hx + 56 < x + 300 && hx + w - 226 > max(70, x - 380)
            }) else { return false }
            skate(s, sp)
        case "slip": slip(s)
        case "snowball": snowball(s)
        case "carol": carol(s)
        case "snowduck": snowDuck(s)
        case "flakes": catchFlakes(s)
        case "snowman": snowman(s)
        case "angel": angel(s)
        case "bigball": bigBall(s)
        case "snowdive": snowDive(s)
        case "tram":
            guard scene.tramFree(at: now), x > W * 0.3 else { return false }
            boardTram(s)
        case "chase":
            guard scene.tramFree(at: now) else { return false }
            chase(s)
        case "wave":
            guard scene.offerSanta(now) else { return false }
            wave(s)
        case "roof":
            guard scene.tramFree(at: now), x > W * 0.3 else { return false }
            roofRide(s)
        case "sleigh":
            dashBack(s)
            chain = ["santa!"]
        case "slide":
            if slideLeftNext {
                dashOff(s)
                chain = ["slideL!"]
            } else {
                dashBack(s)
                chain = ["slideR!"]
            }
            slideLeftNext.toggle()
        case "peek":
            dashBack(s)
            chain = ["peek!"]
        default:
            return false
        }
        s.name = name
        return true
    }

    // MARK: - Getting about

    private func stroll(_ s: Script, for seconds: CFTimeInterval) {
        s.name = "stroll"
        s.cruise(to: max(s.p.x, W * rng.range(0.4, 0.6)), over: seconds, maxSpeed: 26, atMost: seconds + 2)
        if rng.chance(0.3) { s.hop(4.5, 0.4, at: -1.0) }
    }

    private func hurry(_ s: Script) {
        s.name = "hurry"
        s.cruise(to: W * rng.range(0.44, 0.58), over: 2, maxSpeed: 48)
    }

    /// Something up ahead has caught his eye: off he goes, out of the picture.
    private func dashOff(_ s: Script) {
        s.pose(.front)
        s.hop(6, 0.36)
        s.stand(0.5)
        s.cruise(to: W + 60, over: 1, maxSpeed: 118, atMost: 30)
        s.endPlace = .ahead
    }

    /// He has remembered something, and it is back the way we came.
    private func dashBack(_ s: Script) {
        s.pose(.front)
        s.hop(6, 0.36)
        s.stand(0.5)
        let speed: CGFloat = 84
        s.move(-(s.p.x + 60) / (1 + v0 / speed), speed: speed, as: .run)
        s.endPlace = .behind
    }

    /// He got ahead of us: there he is, waiting on the sidewalk as we catch up.
    private func arrive(_ now: CFTimeInterval) {
        let s = Script(self, at: now, from: P(W + 30, QuackDirector.ground), pose: .front, facing: 1)
        s.name = "arrive"
        for i in 0..<3 { s.hop(6, 0.4, at: 2.6 + CFTimeInterval(i) * 0.8) }
        s.stand(CFTimeInterval((30 + W * rng.range(0.05, 0.1)) / v0))
        install(s)
    }

    /// He fell behind: here he comes, running flat out.
    private func catchUp(_ now: CFTimeInterval) {
        let s = Script(self, at: now, from: P(-30, QuackDirector.ground), pose: .run, facing: 1)
        s.name = "catchUp"
        s.cruise(to: W * rng.range(0.4, 0.52), over: 1, maxSpeed: 112)
        s.pose(.front)
        s.key(.sy, [(0, 1), (0.25, 0.9), (0.9, 0.9), (1.2, 1)])            // puffed
        s.stand(1.3)
        s.still = true
        install(s)
    }

    // MARK: - Shops and other places

    private func enter(_ s: Script) {
        s.pose(.back)
        s.key(.sx, [(0, 1), (0.45, 0.8)])
        s.key(.sy, [(0, 1), (0.45, 0.84)])
        s.key(.lift, [(0, 0), (0.45, 6)])
        s.key(.alpha, [(0.18, 1), (0.45, 0)])
        s.stand(0.5)
        s.pose(nil)
    }

    private func emerge(_ s: Script) {
        s.pose(.front)
        s.key(.alpha, [(0, 0), (0.25, 1)])
        s.key(.sx, [(0, 0.8), (0.3, 1.06), (0.42, 1)])
        s.key(.sy, [(0, 0.84), (0.3, 0.97), (0.42, 1)])
        s.key(.lift, [(0, 6), (0.3, 0)])
        s.stand(0.5)
    }

    private func visitShop(_ s: Script, _ sp: Spot) {
        used.insert(sp.id)
        s.go(to: sp.abs, speed: 23)
        enter(s)
        s.stand(CFTimeInterval(rng.range(2.8, 4.4)))
        let kind = sp.kind
        s.cue { [unowned self] in
            switch kind {
            case .door(let d): self.buy(d)
            default: self.carry(.bag, for: 70)
            }
        }
        emerge(s)
        s.hop(7, 0.45)                                              // pleased with himself
        s.stand(1.5)
        s.still = true
    }

    private func buy(_ d: ShopArt.Display) {
        let now = scene.now
        switch d {
        case .fashion:
            toque = true
            scarf = true
            snow = false
            gearUntil = now + CFTimeInterval(rng.range(150, 260))
            dress()
        case .bakery: carry(.baguette, for: 70)
        case .cafe: carry(.cup, for: 50)
        case .books: carry(.books, for: 70)
        case .toys: carry(.teddy, for: 80)
        case .flowers: carry(.flowers, for: 70)
        case .hockey: carry(.stick, for: 90)
        case .gifts: carry(rng.chance(0.5) ? .present : .record, for: 70)
        case .pub: carry(.pizza, for: 60)
        case .tree: carry(.tree, for: 80)
        }
    }

    private func carry(_ item: QuackArt.Item, for seconds: CGFloat) {
        held = item
        heldUntil = scene.now + CFTimeInterval(seconds * rng.range(0.8, 1.3))
        dress()
    }

    private func dress() {
        let part = held.map { kit.item($0) }
        for p in everyPose {
            p.setGear(toque: toque, scarf: scarf, snow: snow)
            p.hold(part, kind: held)
        }
    }

    private func windowShop(_ s: Script, _ sp: Spot) {
        used.insert(sp.id)
        s.go(to: sp.abs, speed: 21)
        s.pose(.back)
        s.face(1)
        s.hop(4, 0.34, at: 0.5)
        s.hop(4, 0.34, at: 0.95)
        s.key(.tilt, [(1.8, 0), (2.1, 0.12), (2.7, 0.12), (3.0, 0)])
        s.stand(CFTimeInterval(rng.range(3.2, 4.2)))
        s.still = true
    }

    private func visitStall(_ s: Script, _ sp: Spot) {
        used.insert(sp.id)
        s.go(to: sp.abs, speed: 21)
        s.pose(.back)
        s.face(1)
        s.hop(3.4, 0.3, at: 0.7)
        s.stand(2.8)
        s.cue { [unowned self] in self.carry(.cup, for: 60) }
        s.pose(.front)
        s.key(.tilt, [(0.4, 0), (0.7, -0.2), (1.3, -0.2), (1.6, 0)])           // a long sip
        s.stand(2.0)
        s.still = true
    }

    private func sit(_ s: Script, _ sp: Spot) {
        used.insert(sp.id)
        s.go(to: sp.abs, speed: 21)
        s.pose(.front)
        s.face(1)
        s.leap(toY: sp.y, arc: 12, over: 0.5)
        s.key(.tilt, [(1.5, 0), (2.2, 0.08), (3.6, -0.08), (5.0, 0.06), (6.0, 0)])
        s.stand(CFTimeInterval(rng.range(5, 7)))
        s.leap(toY: QuackDirector.ground, arc: 6, over: 0.45)
        s.still = true
    }

    private func skate(_ s: Script, _ sp: Spot) {
        guard case .rink(let width) = sp.kind else { return }
        used.insert(sp.id)
        let here = strip.abs(screenX: s.p.x * strip.zoom, at: s.t)
        let b = sp.abs + width - 56
        let a = max(sp.abs + 56, min(here + 24, b - 170)), mid = (a + b) / 2
        s.go(to: a, speed: 26)
        s.leap(toY: sp.y, arc: 8, over: 0.4)
        s.go(to: b, speed: 42, as: .skate)
        s.go(to: mid + 40, speed: 36, as: .skate)
        for i in 0..<8 {                                             // a pirouette, of a kind
            s.face(i % 2 == 0 ? 1 : -1)
            s.stand(0.13)
        }
        // …and down he goes
        s.pose(.front)
        s.key(.lift, [(0, 0), (0.14, 6), (0.32, -1.6), (0.42, 0)])
        s.key(.sy, [(0.3, 1), (0.36, 0.8), (0.54, 1.05), (0.66, 1)])
        s.key(.sx, [(0.3, 1), (0.36, 1.16), (0.54, 0.97), (0.66, 1)])
        s.cue(0.35) { [unowned self] in self.stars(for: 1.9) }
        s.stand(2.4)
        s.wobble(0.16, times: 4)
        s.stand(0.7)
        s.go(to: a + 30, speed: 34, as: .skate)
        s.go(to: b + 20, speed: 44, as: .skate)
        s.leap(toY: QuackDirector.ground, arc: 6, over: 0.4)
        s.pose(.walk)
        s.still = true
    }

    private func perch(_ s: Script, _ sp: Spot) {
        guard case .sign(let tops) = sp.kind, !tops.isEmpty else { return }
        used.insert(sp.id)
        // whichever letters he can get to before they have gone by
        let near = tops.filter {
            let hx = holderX(sp.abs + $0, at: s.t)
            return hx > max(60, s.p.x - 420) && hx < min(W - 30, s.p.x + 340)
        }
        s.go(to: sp.abs + rng.pick(near.isEmpty ? tops : near), speed: 30)
        s.pose(.front)
        s.face(1)
        s.key(.sy, [(0, 1), (0.14, 0.82), (0.24, 1.08), (0.4, 1)])            // crouch, and up onto the top of a letter
        s.stand(0.16)
        s.leap(toY: sp.y, arc: 22, over: 0.7)
        s.key(.tilt, [(1.0, 0), (1.8, 0.1), (3.2, -0.1), (4.6, 0.08), (5.4, 0)])
        s.hop(4, 0.3, at: 2.4)
        s.stand(CFTimeInterval(rng.range(5, 6.5)))
        s.leap(toY: QuackDirector.ground, arc: 10, over: 0.55)
        s.key(.sy, [(0, 0.8), (0.16, 1.06), (0.26, 1)])
        s.stand(0.4)
        s.still = true
    }

    // MARK: - Slapstick

    private func slip(_ s: Script) {
        let f = s.facing
        s.pose(.run)                                                 // feet going like the clappers
        s.key(.tilt, [(0, 0), (0.16, 0.45 * f), (0.34, 1.4 * f), (0.46, 1.57 * f), (2.0, 1.57 * f), (2.3, 0.3 * f), (2.45, 0)])
        s.key(.lift, [(0, 0), (0.16, 6), (0.34, 5), (0.46, 3.2), (0.56, 4.4), (0.66, 3.2), (2.0, 3.2), (2.3, 4), (2.45, 0)])
        s.cue(0.5) { [unowned self] in self.stars(for: 1.4) }
        s.stand(2.5)
        s.pose(.front)
        s.wobble(0.14, times: 5)                                     // shakes himself off
        s.stand(1.0)
        s.still = true
    }

    private func snowball(_ s: Script) {
        s.pose(.front)
        s.stand(0.7)
        let side: CGFloat = rng.chance(0.5) ? 1 : -1
        let hitAt = s.t + 0.85
        let target = P(s.p.x - v0 * 0.85, s.p.y + 34 * QuackDirector.size)
        s.cue { [unowned self] in self.throwSnowball(from: P(target.x + side * 230, target.y + 60), to: target, arriving: hitAt) }
        s.stand(0.85)
        s.key(.sx, [(0, 1), (0.06, 1.2), (0.2, 0.93), (0.34, 1)])
        s.key(.sy, [(0, 1), (0.06, 0.78), (0.2, 1.07), (0.34, 1)])
        s.key(.tilt, [(0, 0), (0.08, -0.16 * side), (0.3, 0.08 * side), (0.5, 0)])
        s.cue { [unowned self] in
            self.snow = true
            self.snowUntil = self.scene.now + 45
            self.dress()
            self.splat(at: target)
        }
        s.stand(1.6)
        s.wobble(0.1, times: 3)
        s.stand(0.8)
        s.still = true
    }

    private func carol(_ s: Script) {
        s.pose(.front)
        s.stand(0.4)
        var beats: [(CFTimeInterval, CGFloat)] = []
        for i in 0..<10 {
            beats.append((CFTimeInterval(i) * 0.5, 0))
            beats.append((CFTimeInterval(i) * 0.5 + 0.25, 1.8))
        }
        beats.append((5.0, 0))
        s.key(.lift, beats)
        s.key(.tilt, [(0, 0), (1.0, 0.1), (2.2, -0.1), (3.4, 0.1), (4.6, -0.06), (5.0, 0)])
        s.cue { [unowned self] in self.notes(for: 5) }
        s.stand(5.2)
        s.still = true
    }

    private func catchFlakes(_ s: Script) {
        s.pose(.front)
        s.key(.tilt, [(0, 0), (0.4, -0.3), (1.2, -0.3), (1.5, 0.3), (2.4, 0.3), (2.8, -0.22), (3.6, -0.22), (4.0, 0)])
        s.hop(4, 0.3, at: 1.3)
        s.hop(4, 0.3, at: 2.6)
        s.stand(4.3)
        s.still = true
    }

    // MARK: - Playing in the snow

    private func patting(_ s: Script, for seconds: CFTimeInterval, every gap: CFTimeInterval = 0.42) {
        var pats: [(CFTimeInterval, CGFloat)] = []
        var t: CFTimeInterval = 0
        while t < seconds - gap {
            pats.append((t, 0))
            pats.append((t + gap * 0.5, 2.6))
            t += gap
        }
        pats.append((seconds, 0))
        s.key(.lift, pats)
    }

    /// Builds a snow duck in his own image and leaves it behind on the sidewalk.
    private func snowDuck(_ s: Script) {
        s.pose(.back)
        s.face(1)
        patting(s, for: 3.9)
        let at = P(s.p.x + 17, QuackDirector.ground + 0.5)
        let t0 = s.t
        s.cue { [unowned self] in
            let l = QuackArt.snowDuck(scale: self.kit.scale).layer(at: .zero)
            let k = QuackDirector.size * 0.86
            let grow = CAKeyframeAnimation(keyPath: "transform.scale")
            grow.values = [0.05 * k, 0.45 * k, 0.5 * k, 0.8 * k, 0.84 * k, k]
            grow.keyTimes = [0, 0.3, 0.4, 0.7, 0.8, 1]
            grow.duration = 3.7
            grow.beginTime = t0
            grow.fillMode = .backwards
            l.transform = CATransform3DMakeScale(k, k, 1)
            l.add(grow, forKey: "grow")
            self.leave(l, at: at, since: t0)
        }
        s.stand(4.1)
        s.pose(.front)
        s.hop(7, 0.45, at: 0.2)
        s.stand(1.6)
        s.still = true
    }

    /// Builds a snowman, a ball at a time: bigger than he is, with a hat, a scarf and a carrot.
    private func snowman(_ s: Script) {
        s.pose(.back)
        s.face(1)
        let stages: [CFTimeInterval] = [0.6, 2.3, 4.0, 5.3]
        let at = P(s.p.x + 19, QuackDirector.ground + 0.5)
        let t0 = s.t
        s.cue { [unowned self] in
            let group = plainLayer()
            group.transform = CATransform3DMakeScale(0.74, 0.74, 1)
            for (i, part) in QuackArt.snowmanParts(scale: self.kit.scale).enumerated() {
                let l = part.layer(at: .zero)
                self.pop(l, at: t0 + stages[i])
                group.addSublayer(l)
            }
            self.leave(group, at: at, since: t0)
        }
        patting(s, for: 5.2)
        s.key(.tilt, [(5.3, 0), (5.5, -0.1), (5.9, -0.1), (6.1, 0)])           // steps back to look
        s.stand(6.3)
        s.pose(.front)
        s.hop(8, 0.45, at: 0.15)
        s.hop(6, 0.4, at: 0.75)
        s.stand(1.9)
        s.still = true
    }

    /// Flat on his back, wings and feet going: a snow angel, more or less.
    private func angel(_ s: Script) {
        let f = s.facing
        s.pose(.run)
        s.key(.tilt, [(0, 0), (0.18, 0.5 * f), (0.4, 1.57 * f), (3.5, 1.57 * f), (3.8, 0.3 * f), (3.95, 0)])
        s.key(.lift, [(0, 0), (0.18, 6), (0.4, 4.5), (3.5, 4.5), (3.8, 7), (3.95, 0)])
        let at = P(s.p.x - f * 13.5 * QuackDirector.size, QuackDirector.ground - 2.4)
        let t0 = s.t
        s.cue(0.4) { [unowned self] in
            let l = QuackArt.snowAngel(scale: self.kit.scale).layer(at: .zero)
            let k = QuackDirector.size * 1.6
            l.transform = CATransform3DMakeScale(-f * k, k, 1)
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 0
            fade.toValue = 1
            fade.duration = 2.6
            fade.beginTime = t0 + 0.5
            fade.fillMode = .backwards
            l.add(fade, forKey: "appear")
            self.leave(l, at: at, since: t0)
        }
        s.stand(4.0)
        s.pose(.front)
        s.hop(6, 0.4, at: 0.25)
        s.stand(1.5)
        s.still = true
    }

    /// Rolls a snowball along until it is nearly as big as he is, then climbs on top of it.
    private func bigBall(_ s: Script) {
        let k = QuackDirector.size
        s.face(1)
        let push: CFTimeInterval = 5.6
        let t0 = s.t
        let rolling = plainLayer()                                  // rides along in front of him, growing as it goes
        s.cue { [unowned self] in
            let ball = QuackArt.bigSnowball(scale: self.kit.scale).layer(at: P(0, 15))
            let turn = CABasicAnimation(keyPath: "transform.rotation.z")
            turn.fromValue = 0
            turn.toValue = -2 * CGFloat.pi
            turn.duration = 1.5
            turn.repeatCount = .infinity
            ball.add(turn, forKey: "roll")
            rolling.addSublayer(ball)
            let grow = CABasicAnimation(keyPath: "transform.scale")
            grow.fromValue = 0.2
            grow.toValue = 1
            let along = CABasicAnimation(keyPath: "position.x")
            along.fromValue = 15
            along.toValue = 27
            for a in [grow, along] {
                a.duration = push
                a.beginTime = t0
                a.fillMode = .both
                a.isRemovedOnCompletion = false
            }
            rolling.position = P(27, 0)
            rolling.add(grow, forKey: "grow")
            rolling.add(along, forKey: "along")
            self.fx.addSublayer(rolling)
        }
        s.move(CGFloat(push) * 21, speed: 21, as: .walk)
        // there: he leaves it standing, and scrambles up
        let parkedAt = s.t
        let centre = P(s.p.x + 27 * k, QuackDirector.ground + 15 * k)
        s.cue { [unowned self] in
            rolling.removeFromSuperlayer()
            let ball = QuackArt.bigSnowball(scale: self.kit.scale).layer(at: .zero)
            ball.transform = CATransform3DMakeScale(k, k, 1)
            self.leave(ball, at: centre, since: parkedAt)
        }
        s.pose(.front)
        s.key(.sy, [(0, 1), (0.14, 0.84), (0.26, 1.06), (0.4, 1)])
        s.stand(0.2)
        s.leap(toY: QuackDirector.ground + 29 * k, arc: 14, over: 0.55, dx: 27 * k)
        s.wobble(0.22, times: 9, each: 0.17)
        s.hop(3, 0.3, at: 1.9)
        s.stand(2.6)
        // …and comes off it rather faster than he went up
        s.key(.tilt, [(0, 0), (0.5, -6.283), (0.5001, 0)])
        s.leap(toY: QuackDirector.ground, arc: 8, over: 0.5, dx: 20 * k)
        s.key(.sy, [(0, 0.78), (0.16, 1.07), (0.28, 1)])
        s.cue { [unowned self] in self.stars(for: 1.2) }
        s.stand(1.5)
        s.still = true
    }

    /// A run, a jump, and head first into a snowdrift: feet waving, then out again wearing some of it.
    private func snowDive(_ s: Script) {
        let k = QuackDirector.size
        s.face(1)
        let runUp: CGFloat = 30, runSpeed: CGFloat = 36, jump: CGFloat = 15
        let leapT: CFTimeInterval = 0.55
        let t0 = s.t
        // where the drift is when he first sets eyes on it
        let driftAt = P(s.p.x + runUp + jump, QuackDirector.ground - 4)
        s.cue { [unowned self] in
            let heap = QuackArt.snowHeap(scale: self.kit.scale).layer(at: .zero)
            heap.transform = CATransform3DMakeScale(k * 1.5, k * 1.5, 1)
            self.leave(heap, at: driftAt, since: t0, inFront: true)
        }
        s.pose(.front)
        s.hop(5, 0.3)
        s.stand(0.45)
        s.move(runUp, speed: runSpeed, as: .run)
        // over he goes, and in: upside down, feet uppermost
        s.key(.tilt, [(0, 0), (leapT * 0.5, -1.5), (leapT, -3.1416)])
        s.key(.lift, [(0, 0), (leapT * 0.45, 30), (leapT, 31)])
        s.shift(dx: jump, toY: QuackDirector.ground - 2, over: leapT)
        s.stand(2.7)                                                 // stuck fast
        // out again
        s.key(.tilt, [(0, -3.1416), (0.28, -1.2), (0.45, 0)])
        s.key(.lift, [(0, 31), (0.2, 38), (0.45, 0)])
        s.shift(dx: -13, toY: QuackDirector.ground, over: 0.45)
        s.pose(.front)
        s.cue { [unowned self] in
            self.snow = true
            self.snowUntil = self.scene.now + 45
            self.dress()
        }
        s.wobble(0.14, times: 5)
        s.stand(1.7)
        s.still = true
    }

    // MARK: - Streetcars and sleighs

    /// The streetcar going the other way: he ambles on until it is level with him, realises it
    /// was his, turns and pelts after it, and does not catch it.
    private func chase(_ s: Script) {
        let L = TramArt.length
        let from = W + 60, to = -(L + 90)
        let speed = 64 / strip.zoom
        scene.sendStreetcar(westbound: true, times: [s.t, s.t + CFTimeInterval((from - to) / speed)], xs: [from, to], easing: [.linear])
        let level = CFTimeInterval((from + 40 + L + 10 - s.p.x) / speed)    // its tail has just gone by
        s.pose(.walk)
        s.face(1)
        s.hold(max(1, level))
        s.pose(.front)
        s.hop(6, 0.3)
        s.stand(0.45)
        s.move(-rng.range(150, 200), speed: 38, as: .run)
        s.pose(.front)
        s.key(.sy, [(0, 1), (0.3, 0.88), (1.5, 0.88), (1.8, 1)])               // puffed
        s.key(.tilt, [(0.2, 0), (0.5, 0.1), (1.5, 0.1), (1.8, 0)])
        s.stand(2.1)
        s.still = true
    }

    /// Santa goes over, and he stops to wave.
    private func wave(_ s: Script) {
        scene.flySanta(s.t, rider: nil)
        s.pose(.walk)
        s.face(1)
        s.hold(4.2)
        s.pose(.front)
        for i in 0..<6 { s.hop(6, 0.4, at: 0.3 + CFTimeInterval(i) * 0.75) }
        s.key(.tilt, [(0, 0), (0.5, -0.14), (4.6, -0.14), (5.0, 0)])
        s.stand(5.2)
        s.still = true
    }

    /// Waits at the stop. The streetcar pulls up just short of him; he trots round to the doors
    /// (which are on the far side, by the sidewalk), and rides off with his face at a window.
    private func boardTram(_ s: Script) {
        s.pose(.front)
        s.face(1)
        s.hop(5, 0.36, at: 2.2)
        s.stand(5.0)                                                 // the car is coming
        let arrive = s.t
        let dwell: CFTimeInterval = 3.0
        let L = TramArt.length
        let nose: CGFloat = 40 + L                                   // the front of a car heading east
        let stopX = s.p.x - 13 - nose
        let leaveX = stopX - v0 * CGFloat(dwell)
        let gone = arrive + dwell + 6.5
        let car = scene.sendStreetcar(westbound: false,
                                      times: [arrive - 5.0, arrive, arrive + dwell, gone],
                                      xs: [-(L + 90), stopX, leaveX, W + 70],
                                      easing: [.easeOut, .linear, .easeIn])
        // there he is, at a window
        let k = QuackDirector.size
        let window = plainLayer()
        window.frame = CGRect(x: 40 + (L - 168.2), y: 19, width: 45.4, height: 10.6)
        window.masksToBounds = true
        let face = QuackPose(.front, kit: kit)
        face.layer.transform = CATransform3DMakeScale(k, k, 1)
        face.layer.position = P(22.7, -13.6)
        window.addSublayer(face.layer)
        window.opacity = 0
        car.addSublayer(window)
        everyPose.append(face)
        dress()
        QuackPose.loop(face.layer, "transform.translation.y", [0, 0.8, 0], period: 0.9)

        s.hop(5, 0.3)
        s.stand(0.45)
        s.move(-40, speed: 30, as: .walk)                            // round the front of the car, and out of sight
        s.pose(nil)
        s.cue(0.35) { window.opacity = 1 }
        s.stand(max(0.5, arrive + dwell - s.t) + 6.5)
        s.endPlace = .ahead
        s.cue { [unowned self] in self.everyPose.removeAll { $0 === face } }
    }

    /// A streetcar comes the other way. As it draws level he jumps for the roof, and surfs it
    /// out of the picture.
    private func roofRide(_ s: Script) {
        let L = TramArt.length
        let from = W + 60, to = -(L + 90)
        let speed = 64 / strip.zoom
        scene.sendStreetcar(westbound: true, times: [s.t, s.t + CFTimeInterval((from - to) / speed)], xs: [from, to], easing: [.linear])
        let seat: CGFloat = 40 + 150                                 // how far along the car he lands
        let roofY = (Layout.railY - 5 - Layout.nearBase) / strip.zoom + 39.6
        let lead: CGFloat = 18, leapT: CFTimeInterval = 0.5
        s.pose(.walk)
        s.face(1)
        s.hold(max(1, CFTimeInterval((from + seat - (s.p.x + lead)) / speed)))
        s.pose(.front)
        s.key(.sy, [(-0.28, 1), (-0.12, 0.8), (0, 1.08), (0.16, 1)])           // a crouch, and up
        s.jump(to: P(s.p.x + lead - speed * CGFloat(leapT), roofY), arc: 20, over: leapT)
        s.key(.sy, [(0, 0.8), (0.14, 1.06), (0.26, 1)])
        let ride = CFTimeInterval((s.p.x + 50) / speed)
        var sway: [(CFTimeInterval, CGFloat)] = [(0, 0)], bob: [(CFTimeInterval, CGFloat)] = [(0, 0)]
        var t: CFTimeInterval = 0.4, k: CGFloat = 1
        while t < ride {
            sway.append((t, 0.13 * k))
            bob.append((t - 0.2, 1.6))
            bob.append((t, 0))
            k = -k
            t += 0.55
        }
        s.key(.tilt, sway)
        s.key(.lift, bob)
        s.glide(vx: -speed, for: ride)
        s.endPlace = .behind
    }

    /// Dangling from the back of Santa's sleigh on a rope.
    private func hitchSanta(_ now: CFTimeInterval) {
        let rider = plainLayer()
        let pose = QuackPose(.run, kit: kit)
        pose.layer.transform = CATransform3DMakeScale(-0.44, 0.44, 1)
        pose.layer.position = P(44, -27)
        let rope = CAShapeLayer()
        rope.actions = noActions
        let path = CGMutablePath()
        path.move(to: .zero)
        path.addQuadCurve(to: P(40, -15), control: P(17, -16))
        rope.path = path
        rope.strokeColor = RGBA(0xE2D2AE).cg
        rope.fillColor = nil
        rope.lineWidth = 0.7
        rider.addSublayer(rope)
        rider.addSublayer(pose.layer)
        QuackPose.loop(rider, "transform.rotation.z", [-0.16, 0.2, -0.16], period: 1.5)
        everyPose.append(pose)
        dress()
        let dur = scene.flySanta(now, rider: rider)

        let s = Script(self, at: now, from: P(-400, QuackDirector.ground), pose: nil, facing: 1)
        s.name = "hitchSanta"
        s.hold(dur - 2)
        s.endPlace = .behind
        s.cue { [unowned self] in self.everyPose.removeAll { $0 === pose } }
        install(s)
    }

    /// Tobogganing past on his belly along the snowbank at the front of the picture.
    private func bellySlide(_ now: CFTimeInterval, rightward: Bool) {
        let k: CGFloat = QuackDirector.size * 1.3 * strip.zoom       // nearer the camera, so a little bigger
        let mover = plainLayer()
        let turn = plainLayer()
        let pose = QuackPose(.slide, kit: kit)
        turn.addSublayer(pose.layer)
        turn.transform = CATransform3DMakeScale(rightward ? k : -k, k, 1)
        let plume = makeBitmap(70, 26, scale: 2) { ctx in
            ctx.translateBy(x: 35, y: 6)
            ctx.scaleBy(x: 1, y: 0.42)
            drawGlow(ctx, at: .zero, radius: 34, color: .white, alpha: 0.75, additive: false)
        }
        let spray = centeredImageLayer(plume, center: P((rightward ? -34 : 34) * k * 0.64, 6 * k * 0.64))
        spray.transform = CATransform3DMakeScale(k * 0.64, k * 0.64, 1)
        mover.addSublayer(spray)
        mover.addSublayer(turn)
        QuackPose.loop(spray, "opacity", [0.5, 1, 0.5], period: 0.3)
        everyPose.append(pose)
        dress()

        let speed: CGFloat = 150
        let x0: CGFloat = rightward ? -90 : scene.wu + 90, x1: CGFloat = rightward ? scene.wu + 90 : -90
        let dur = CFTimeInterval(abs(x1 - x0) / speed)
        var pts: [NSValue] = [], times: [NSNumber] = []
        let n = Int(dur / 0.09)
        for i in 0...n {
            let f = CGFloat(i) / CGFloat(n)
            let x = lerp(x0, x1, f), t = now + dur * CFTimeInterval(f)
            pts.append(NSValue(point: P(x, scene.bankY(screenX: x, at: t) - 3)))
            times.append(NSNumber(value: Double(f)))
        }
        let a = CAKeyframeAnimation(keyPath: "position")
        a.values = pts
        a.keyTimes = times
        a.duration = dur
        a.beginTime = now
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        mover.position = P(x1, 60)
        mover.add(a, forKey: "slide")
        front.addSublayer(mover)

        let s = Script(self, at: now, from: P(rightward ? W + 400 : -400, QuackDirector.ground), pose: nil, facing: 1)
        s.name = "bellySlide"
        s.hold(dur + 0.6)
        s.endPlace = rightward ? .ahead : .behind
        s.cue { [unowned self] in
            mover.removeFromSuperlayer()
            self.everyPose.removeAll { $0 === pose }
        }
        install(s)
    }

    /// Pops up right in front of the camera for a look round.
    private func peek(_ now: CFTimeInterval) {
        let k: CGFloat = 6.4
        let big = QuackArt.kit(scale: min(10, scene.pixelScale * 4.5))
        let pose = QuackPose(.front, kit: big)
        let mover = plainLayer()
        pose.layer.transform = CATransform3DMakeScale(k, k, 1)
        mover.addSublayer(pose.layer)
        let x = scene.wu * rng.range(0.25, 0.75)
        let down = -42 * k, up = -18.5 * k
        let a = CAKeyframeAnimation(keyPath: "position")
        a.values = [P(x, down), P(x, up), P(x - 26, up + 6), P(x + 30, up + 4), P(x, up), P(x, down)].map { NSValue(point: $0) }
        a.keyTimes = [0, 0.16, 0.36, 0.62, 0.82, 1]
        a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: 5)
        a.duration = 5.2
        a.beginTime = now
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        mover.position = P(x, down)
        mover.add(a, forKey: "peek")
        front.addSublayer(mover)
        // dressed as he is on the street, but with nothing in his hands
        pose.setGear(toque: toque, scarf: scarf, snow: snow)

        let s = Script(self, at: now, from: P(-400, QuackDirector.ground), pose: nil, facing: 1)
        s.name = "peekUp"
        s.hold(5.4)
        s.endPlace = .behind
        s.cue { mover.removeFromSuperlayer() }
        install(s)
    }

    // MARK: - Little effects

    /// Leaves `layer` standing on the street at `p` (where that spot was at time `t`). It slides
    /// away with the shops, and is tidied up once it is out of sight.
    private func leave(_ layer: CALayer, at p: CGPoint, since t: CFTimeInterval, inFront: Bool = false) {
        let now = scene.now
        let x0 = p.x - v0 * CGFloat(now - t)
        let life = max(1, CFTimeInterval((x0 + 140) / v0))
        layer.position = P(x0, p.y)
        let slide = CABasicAnimation(keyPath: "position.x")
        slide.fromValue = NSNumber(value: Double(x0))
        slide.toValue = NSNumber(value: Double(x0 - v0 * CGFloat(life)))
        slide.duration = life
        slide.beginTime = now
        slide.fillMode = .both
        slide.isRemovedOnCompletion = false
        layer.add(slide, forKey: "street")
        if inFront { holder.addSublayer(layer) } else { holder.insertSublayer(layer, below: root) }
        after(life) { layer.removeFromSuperlayer() }
    }

    /// Springs `layer` into being at time `t`.
    private func pop(_ layer: CALayer, at t: CFTimeInterval) {
        let a = CAKeyframeAnimation(keyPath: "transform.scale")
        a.values = [0.01, 1.2, 0.94, 1.0]
        a.keyTimes = [0, 0.55, 0.8, 1]
        a.duration = 0.4
        a.beginTime = t
        a.fillMode = .backwards
        layer.add(a, forKey: "pop")
    }

    private func stars(for seconds: CFTimeInterval) {
        let star = makeBitmap(8, 8, scale: kit.scale) { ctx in
            let pts = starPoints(P(4, 4), 3.4, 1.4)
            QuackArt.outline(ctx, [QuackArt.smooth(pts, closed: true)], width: 0.35)
            fillPoly(ctx, pts, RGBA(0xFFE680))
        }
        let ring = plainLayer()
        let path = CGPath(ellipseIn: R(-13, 36, 26, 8), transform: nil)
        for i in 0..<3 {
            let l = centeredImageLayer(star, center: P(0, 40))
            let a = CAKeyframeAnimation(keyPath: "position")
            a.path = path
            a.calculationMode = .paced
            a.duration = 0.9
            a.repeatCount = .infinity
            a.timeOffset = 0.9 * CFTimeInterval(i) / 3
            l.add(a, forKey: "orbit")
            ring.addSublayer(l)
        }
        fx.addSublayer(ring)
        after(seconds) { ring.removeFromSuperlayer() }
    }

    private func notes(for seconds: CFTimeInterval) {
        let note = makeBitmap(9, 12, scale: kit.scale) { ctx in
            let head = QuackArt.ellipse(P(3, 2.6), 2.2, 1.7, rot: 0.3)
            let stem = CGPath(rect: R(4.5, 2.6, 0.9, 7.6), transform: nil)
            let flag = QuackArt.smooth([P(5.2, 10.2), P(7.8, 8.6), P(7.4, 6.4), P(5.2, 7.6)])
            QuackArt.outline(ctx, [head, stem, flag], width: 0.35)
            ctx.setFillColor(RGBA(0xFFF4C8).cg)
            for p in [head, stem, flag] {
                ctx.addPath(p)
                ctx.fillPath()
            }
        }
        let t = scene.now
        let group = plainLayer()
        let count = Int(seconds / 0.6)
        for i in 0..<count {
            let l = centeredImageLayer(note, center: P(8, 26))
            l.opacity = 0
            let rise = CAKeyframeAnimation(keyPath: "position")
            let dx = rng.range(8, 26) * (i % 2 == 0 ? 1 : 0.5)
            rise.values = [P(9, 24), P(9 + dx * 0.5, 42), P(9 + dx, 62)].map { NSValue(point: $0) }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.15, 0.7, 1]
            for a in [rise, fade] {
                a.duration = 1.7
                a.beginTime = t + CFTimeInterval(i) * 0.6
            }
            l.add(rise, forKey: "rise")
            l.add(fade, forKey: "fade")
            group.addSublayer(l)
        }
        fx.addSublayer(group)
        after(seconds + 2) { group.removeFromSuperlayer() }
    }

    private func throwSnowball(from: CGPoint, to: CGPoint, arriving: CFTimeInterval) {
        let ball = makeBitmap(8, 8, scale: kit.scale) { ctx in
            QuackArt.outline(ctx, [QuackArt.ellipse(P(4, 4), 2.4, 2.4)], width: 0.35)
            fillCircle(ctx, P(4, 4), 2.4, RGBA(0xF4F7FF))
            fillCircle(ctx, P(4.7, 3.3), 1.4, RGBA(0xBCC8EA, 0.6))
        }
        let l = centeredImageLayer(ball, center: to)
        let now = scene.now
        let path = CGMutablePath()
        path.move(to: from)
        path.addQuadCurve(to: to, control: P((from.x + to.x) / 2, max(from.y, to.y) + 40))
        let a = CAKeyframeAnimation(keyPath: "position")
        a.path = path
        a.calculationMode = .paced
        a.duration = max(0.2, arriving - now)
        a.beginTime = now
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.add(a, forKey: "fly")
        holder.addSublayer(l)
        after(max(0.05, arriving - now)) { l.removeFromSuperlayer() }
    }

    private func splat(at p: CGPoint) {
        let bit = makeBitmap(4, 4, scale: kit.scale) { ctx in fillCircle(ctx, P(2, 2), 1.3, RGBA(0xF4F7FF)) }
        let now = scene.now
        let group = plainLayer()
        for i in 0..<9 {
            let ang = CGFloat(i) / 9 * 2 * .pi + rng.range(-0.2, 0.2)
            let reach = rng.range(7, 14)
            let l = centeredImageLayer(bit, center: p)
            let fly = CABasicAnimation(keyPath: "position")
            fly.fromValue = NSValue(point: p)
            fly.toValue = NSValue(point: P(p.x + cos(ang) * reach - v0 * 0.5, p.y + sin(ang) * reach * 0.8 - 4))
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 1
            fade.toValue = 0
            for a in [fly, fade] {
                a.duration = 0.5
                a.beginTime = now
                a.fillMode = .both
                a.isRemovedOnCompletion = false
            }
            l.add(fly, forKey: "fly")
            l.add(fade, forKey: "fade")
            group.addSublayer(l)
        }
        holder.addSublayer(group)
        after(0.7) { group.removeFromSuperlayer() }
    }
}
