import AppKit
import QuartzCore

struct StripItem {
    var layers: [(plane: Int, layer: CALayer)]
    var maxX: CGFloat           // right-most extent, for culling
    var next: CGFloat           // where the following item starts
}

/// One endlessly scrolling parallax band.
///
/// The band's layer slides left under a single long linear animation, so the motion is
/// interpolated by the render server at the display's refresh rate. A slow timer only has to
/// keep content generated ahead of the right edge and discard what has left on the left.
final class Strip {
    let layer = plainLayer()
    let planes: [CALayer]
    let speed: CGFloat
    var rng: RNG
    var generate: ((inout RNG, CGFloat, CGFloat) -> StripItem)?

    private var items: [StripItem] = []
    private var frontier: CGFloat = -70
    private var originShift: CGFloat = 0
    private var t0: CFTimeInterval = 0
    private static let segment: CFTimeInterval = 420
    private static let rebaseAfter: CFTimeInterval = 300

    init(speed: CGFloat, planeCount: Int, rng: RNG) {
        self.speed = speed
        self.rng = rng
        var p: [CALayer] = []
        for _ in 0..<planeCount {
            let l = plainLayer()
            layer.addSublayer(l)
            p.append(l)
        }
        planes = p
    }

    var itemCount: Int { items.count }
    func offset(at now: CFTimeInterval) -> CGFloat { speed * CGFloat(now - t0) }

    func start(now: CFTimeInterval) { install(now) }

    private func install(_ now: CFTimeInterval) {
        t0 = now
        let a = CABasicAnimation(keyPath: "position.x")
        a.fromValue = NSNumber(value: 0.0)
        a.toValue = NSNumber(value: Double(-speed) * Strip.segment)
        a.duration = Strip.segment
        a.beginTime = now
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        layer.add(a, forKey: "scroll")
    }

    func update(now: CFTimeInterval, viewWidth: CGFloat) {
        var o = offset(at: now)
        if now - t0 > Strip.rebaseAfter {
            // Slide everything back toward the origin and restart the animation from "now".
            // Both describe the same position at every instant, so there is no visible jump,
            // and coordinates never grow large enough to lose sub-pixel precision.
            for i in items.indices {
                for l in items[i].layers { l.layer.position.x -= o }
                items[i].maxX -= o
            }
            frontier -= o
            originShift += o
            install(now)
            o = 0
        }
        if frontier < o - 70 { frontier = o - 70 }
        var guardCount = 0
        while frontier < o + viewWidth + 260, guardCount < 400, let gen = generate {
            let item = gen(&rng, frontier, frontier + originShift)
            for l in item.layers { planes[min(l.plane, planes.count - 1)].addSublayer(l.layer) }
            items.append(item)
            frontier = max(item.next, frontier + 1)
            guardCount += 1
        }
        items.removeAll { item in
            guard item.maxX < o - 40 else { return false }
            for l in item.layers { l.layer.removeFromSuperlayer() }
            return true
        }
    }
}

struct SceneOptions {
    var seed: UInt64
    var timeScale: Float = 1        // > 1 fast-forwards everything (used for testing)
    var santaSoon = false
}

/// The whole picture, as a layer tree in a 1000-unit-tall design space scaled to the view.
final class SkylineScene {
    let root = plainLayer()
    let wu: CGFloat                              // view width in design units
    private let world = plainLayer()
    private let scale: CGFloat                   // pixels per design unit
    private var rng: RNG
    private(set) var strips: [Strip] = []
    private let santaHolder = plainLayer()
    private var nextSanta: CFTimeInterval = 0
    private var moonPos = CGPoint.zero

    private let groundSeed: UInt64
    private var nextProp: CGFloat = -40
    private var lastLamp: CGFloat = -10_000
    private var lastGrand: CGFloat = -1500

    var now: CFTimeInterval { world.convertTime(CACurrentMediaTime(), from: nil) }

    init(size: CGSize, backingScale: CGFloat, options: SceneOptions) {
        let u = max(0.05, size.height / 1000)
        wu = size.width / u
        scale = u * max(1, backingScale)
        rng = RNG(options.seed)
        groundSeed = rng.next()

        root.bounds = CGRect(origin: .zero, size: size)
        root.masksToBounds = true
        root.backgroundColor = RGBA(0x03050F).cg
        world.bounds = CGRect(x: 0, y: 0, width: wu, height: 1000)
        world.transform = CATransform3DMakeScale(u, u, 1)
        world.speed = options.timeScale
        root.addSublayer(world)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        build(options)
        CATransaction.commit()
    }

    // MARK: Assembly, back to front

    private func build(_ options: SceneOptions) {
        let t = now
        world.addSublayer(SkyArt.backdrop(wu: wu, scale: scale, rng: &rng))

        let star = SkyArt.twinkleStar(scale: scale)
        for _ in 0..<max(6, Int(wu / 55)) {
            let l = centeredImageLayer(star, center: P(rng.range(0, wu), rng.range(610, 985)))
            let s = rng.range(7, 15)
            l.bounds = CGRect(x: 0, y: 0, width: s, height: s)
            Anim.pulse(l, lo: rng.range(0.12, 0.4), hi: rng.range(0.75, 1), period: CFTimeInterval(rng.range(1.6, 5)), phase: rng.unit())
            world.addSublayer(l)
        }

        moonPos = P(wu * rng.range(0.6, 0.8), rng.range(800, 860))
        world.addSublayer(centeredImageLayer(SkyArt.moon(scale: scale), center: moonPos))

        addClouds(y: 570, height: 400, speed: 2.2, clusters: 9, opacity: 0.95)
        world.addSublayer(santaHolder)
        addClouds(y: 520, height: 360, speed: 4.6, clusters: 6, opacity: 0.8)

        let fogColor = RGBA(0x8A5078)
        addBuildings(.far2, now: t)
        world.addSublayer(SkyArt.fog(wu: wu, y0: 0, y1: 600, color: fogColor, alpha: 0.5))
        addBuildings(.far, now: t)
        world.addSublayer(SkyArt.fog(wu: wu, y0: 0, y1: 540, color: fogColor, alpha: 0.36))
        addBuildings(.mid, now: t)
        world.addSublayer(SnowArt.layer(wu: wu, scale: scale, depth: SnowArt.far, cap: 600, rng: &rng))
        world.addSublayer(SkyArt.fog(wu: wu, y0: 0, y1: 420, color: RGBA(0x5A3A6E), alpha: 0.26))
        addBuildings(.near, now: t)
        world.addSublayer(SnowArt.layer(wu: wu, scale: scale, depth: SnowArt.mid, cap: 300, rng: &rng))
        addStreet(now: t)
        world.addSublayer(SnowArt.layer(wu: wu, scale: scale, depth: SnowArt.near, cap: 70, rng: &rng))
        world.addSublayer(SkyArt.vignette(wu: wu, scale: scale))

        nextSanta = t + CFTimeInterval(options.santaSoon ? 0.5 : rng.range(45, 80))

        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = NSNumber(value: 0.0)
        fade.toValue = NSNumber(value: 1.0)
        fade.duration = 2.2
        fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
        root.add(fade, forKey: "fadeIn")
    }

    private func addClouds(y: CGFloat, height: CGFloat, speed: CGFloat, clusters: Int, opacity: Float) {
        let period: CGFloat = 2400
        let bmp = SkyArt.cloudStrip(period: period, height: height, scale: scale, clusters: clusters,
                                    tint: RGBA(0x4C467C), under: RGBA(0xA26C84), rng: &rng)
        let holder = plainLayer()
        holder.position = P(0, y)
        holder.opacity = opacity
        for i in 0..<(Int((wu / period).rounded(.up)) + 1) {
            let l = imageLayer(bmp, origin: P(CGFloat(i) * period, 0))
            l.bounds = CGRect(x: 0, y: 0, width: period + 0.5, height: height)
            holder.addSublayer(l)
        }
        let a = CABasicAnimation(keyPath: "position.x")
        a.fromValue = NSNumber(value: 0.0)
        a.toValue = NSNumber(value: Double(-period))
        a.duration = CFTimeInterval(period / speed)
        a.repeatCount = .infinity
        a.timeOffset = a.duration * CFTimeInterval(rng.unit())
        holder.add(a, forKey: "drift")
        world.addSublayer(holder)
    }

    private func addBuildings(_ st: DepthStyle, now t: CFTimeInterval) {
        let strip = Strip(speed: st.speed, planeCount: 1, rng: rng.fork())
        strip.layer.position = P(0, st.baseY)
        let s = scale
        strip.generate = { r, x, _ in
            let b = BuildingArt.make(&r, st, scale: s)
            b.layer.position = P(x - b.padX, 0)
            let gap = r.chance(st.plazaChance) ? r.range(st.plaza) : r.range(st.gaps)
            return StripItem(layers: [(0, b.layer)], maxX: x + b.width + b.padX, next: x + b.width + gap)
        }
        strip.start(now: t)
        strip.update(now: t, viewWidth: wu)
        world.addSublayer(strip.layer)
        strips.append(strip)
    }

    private func addStreet(now t: CFTimeInterval) {
        let strip = Strip(speed: 36, planeCount: 4, rng: rng.fork())
        strip.generate = { [unowned self] r, x, absX in self.streetItem(&r, x: x, absX: absX) }
        strip.start(now: t)
        strip.update(now: t, viewWidth: wu)
        world.addSublayer(strip.layer)
        strips.append(strip)
    }

    /// One 240-unit slab of snowbank, plus whatever stands on it.
    private func streetItem(_ r: inout RNG, x: CGFloat, absX: CGFloat) -> StripItem {
        let tileW: CGFloat = 240
        var layers: [(plane: Int, layer: CALayer)] = []
        let ground = StreetArt.groundTile(absX: absX, width: tileW, scale: scale, seed: groundSeed)
        layers.append((1, imageLayer(ground, origin: P(x - 1, 0))))

        if nextProp < absX { nextProp = absX + r.range(0, 60) }
        while nextProp < absX + tileW {
            let ax = nextProp
            let g = P(x + (ax - absX), StreetArt.groundY(ax, groundSeed))
            var advance = r.range(120, 220)
            if ax - lastLamp > 400 {
                layers += StreetArt.lamp(at: g, scale: scale, rng: &r)
                lastLamp = ax
                advance = r.range(95, 150)
            } else {
                let roll = r.unit()
                if roll < 0.07 && ax - lastGrand > 2600 {
                    layers += StreetArt.fir(at: g, height: r.range(300, 380), decorated: true, grand: true, scale: scale, rng: &r)
                    lastGrand = ax
                    advance = r.range(190, 260)
                } else if roll < 0.38 {
                    layers += StreetArt.bareTree(at: g, scale: scale, rng: &r)
                    advance = r.range(150, 240)
                } else if roll < 0.68 {
                    // a small stand of firs
                    let n = r.int(1, 3)
                    var fx = ax
                    for i in 0..<n {
                        let gp = P(x + (fx - absX), StreetArt.groundY(fx, groundSeed))
                        layers += StreetArt.fir(at: gp, height: r.range(80, 190), decorated: r.chance(0.28), grand: false, scale: scale, rng: &r)
                        fx += r.range(38, 70)
                        if i == n - 1 { advance = fx - ax + r.range(60, 150) }
                    }
                } else if roll < 0.74 {
                    layers += StreetArt.snowman(at: g, scale: scale, rng: &r)
                    advance = r.range(90, 170)
                } else if roll < 0.82 {
                    layers += StreetArt.bench(at: g, scale: scale)
                    advance = r.range(100, 180)
                }
            }
            nextProp = ax + advance
        }
        var maxX = x + tileW + 2
        for l in layers { maxX = max(maxX, l.layer.frame.maxX) }
        return StripItem(layers: layers, maxX: maxX, next: x + tileW)
    }

    // MARK: Upkeep

    /// Called a few times a second. Nothing here is per-frame work.
    func tick() {
        let t = now
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for s in strips { s.update(now: t, viewWidth: wu) }
        if t >= nextSanta {
            launchSanta(t)
            nextSanta = t + CFTimeInterval(rng.range(230, 420))
        }
        CATransaction.commit()
    }

    private func launchSanta(_ t: CFTimeInterval) {
        santaHolder.sublayers?.forEach { $0.removeFromSuperlayer() }
        let bmp = SantaArt.sleigh(scale: scale)
        let w = SantaArt.size.width
        let start = P(wu + w, moonPos.y - rng.range(120, 220))
        let end = P(-w * 1.6, min(960, moonPos.y + rng.range(-40, 90)))
        // A quadratic curve that passes exactly through the moon.
        let tm = max(0.15, min(0.85, (start.x - moonPos.x) / (start.x - end.x)))
        let k = 2 * (1 - tm) * tm
        let control = P((moonPos.x - (1 - tm) * (1 - tm) * start.x - tm * tm * end.x) / k,
                        (moonPos.y - (1 - tm) * (1 - tm) * start.y - tm * tm * end.y) / k)
        let path = CGMutablePath()
        path.move(to: start)
        path.addQuadCurve(to: end, control: control)
        let speed: CGFloat = 105
        let duration = CFTimeInterval((start.x - end.x) / speed)

        func fly(_ l: CALayer, delay: CFTimeInterval) {
            let a = CAKeyframeAnimation(keyPath: "position")
            a.path = path
            a.calculationMode = .paced
            a.duration = duration
            a.beginTime = t + delay
            a.fillMode = .both
            a.isRemovedOnCompletion = false
            l.position = end
            l.add(a, forKey: "fly")
        }

        let sparkle = SantaArt.sparkle(scale: scale)
        for i in 0..<16 {
            let l = centeredImageLayer(sparkle, center: end)
            let s = rng.range(5, 11) * (1 - CGFloat(i) / 26)
            l.bounds = CGRect(x: 0, y: 0, width: s, height: s)
            l.transform = CATransform3DMakeTranslation(0, rng.range(-9, 9), 0)
            fly(l, delay: CFTimeInterval((w * 0.52 + CGFloat(i) * rng.range(9, 15)) / speed))
            let tw = CABasicAnimation(keyPath: "opacity")
            tw.fromValue = NSNumber(value: Double(rng.range(0.05, 0.3)))
            tw.toValue = NSNumber(value: Double(1 - CGFloat(i) / 22))
            tw.duration = CFTimeInterval(rng.range(0.25, 0.6))
            tw.autoreverses = true
            tw.repeatCount = .infinity
            tw.timeOffset = tw.duration * CFTimeInterval(rng.unit())
            l.add(tw, forKey: "twinkle")
            santaHolder.addSublayer(l)
        }
        let sleigh = centeredImageLayer(bmp, center: end)
        sleigh.bounds = CGRect(origin: .zero, size: SantaArt.size)
        fly(sleigh, delay: 0)
        let bob = CABasicAnimation(keyPath: "transform.translation.y")
        bob.fromValue = NSNumber(value: -5.0)
        bob.toValue = NSNumber(value: 5.0)
        bob.duration = 1.3
        bob.autoreverses = true
        bob.repeatCount = .infinity
        bob.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        sleigh.add(bob, forKey: "bob")
        santaHolder.addSublayer(sleigh)
    }
}
