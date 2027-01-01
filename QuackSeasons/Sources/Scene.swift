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
    /// Where the next item will be placed. A strip that follows a fixed plan may start well to
    /// the left of the screen so that a chosen item lands at a chosen place.
    var frontier: CGFloat = -70
    var clampFrontier = true
    /// Magnification of the strip's contents. Items are placed in the strip's own units; the
    /// scrolling speed is always in screen units.
    let zoom: CGFloat

    private var items: [StripItem] = []
    private var originShift: CGFloat = 0
    private var t0: CFTimeInterval = 0
    private static let segment: CFTimeInterval = 420
    private static let rebaseAfter: CFTimeInterval = 300

    init(speed: CGFloat, planeCount: Int, rng: RNG, zoom: CGFloat = 1) {
        self.speed = speed
        self.rng = rng
        self.zoom = zoom
        if zoom != 1 { layer.transform = CATransform3DMakeScale(zoom, zoom, 1) }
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

    /// Where a point fixed to the strip (given in its absolute units) is on screen at time `t`.
    func screenX(abs: CGFloat, at t: CFTimeInterval) -> CGFloat { zoom * (abs - originShift) - speed * CGFloat(t - t0) }
    /// The strip's absolute coordinate that is at `x` on screen at time `t`.
    func abs(screenX x: CGFloat, at t: CFTimeInterval) -> CGFloat { (x + speed * CGFloat(t - t0)) / zoom + originShift }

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

    func update(now: CFTimeInterval, viewWidth screenWidth: CGFloat) {
        var o = offset(at: now) / zoom               // everything below is in the strip's own units
        let viewWidth = screenWidth / zoom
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
        if clampFrontier && frontier < o - 70 { frontier = o - 70 }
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
    var tramSoon = false
    var first: String? = nil        // testing: which street scene to open on
    var acts: [String] = []         // testing: things for Quack to do first, in order
    var walkerSoon = false          // testing: send the first passer-by along at once
    var fadeIn: CFTimeInterval = 2.2
    var caption = true              // the word of the day and the weather, now and then, on the left
}

/// The whole picture, as a layer tree in a 1000-unit-tall design space scaled to the view.
final class TorontoScene {
    let root = plainLayer()
    let wu: CGFloat                              // view width in design units
    private let world = plainLayer()
    private let scale: CGFloat                   // pixels per design unit
    var rng: RNG
    private(set) var strips: [Strip] = []
    private let skyHolder = plainLayer()         // things crossing the sky, behind the city
    private let lifeHolder = plainLayer()        // passers-by: in front of the shops, behind Quack
    private let airHolder = plainLayer()         // things in the air in front of the shops
    private let tramHolder = plainLayer()
    private var caption: Caption?
    private var chores: [(t: CFTimeInterval, f: () -> Void)] = []
    private var nextFlyover: CFTimeInterval = 0
    private var nextWalker: CFTimeInterval = 0
    private var nextTram: CFTimeInterval = 0
    private(set) var moonPos = CGPoint.zero      // or the sun, by day
    private var skyline: Strip?
    private var plan: StreetPlan?

    // Quack
    private let quackHolder = plainLayer()       // on the sidewalk: in front of the shops, behind the streetcar
    private let quackFront = plainLayer()        // in front of everything on the ground
    private var director: QuackDirector?
    private var storefronts: Strip?
    private var kerb: Strip?
    private var tramBusyUntil: CFTimeInterval = 0
    private var lastSanta: CFTimeInterval = -1000
    private var santaAloftUntil: CFTimeInterval = 0
    var pixelScale: CGFloat { scale }
    var quackState: String { director?.describe() ?? "no duck" }

    private let groundSeed: UInt64
    private var nextProp: CGFloat = -40
    private var lastLamp: CGFloat = -10_000
    private var lastTree: CGFloat = -10_000

    var now: CFTimeInterval { world.convertTime(CACurrentMediaTime(), from: nil) }

    init(size: CGSize, backingScale: CGFloat, options: SceneOptions) {
        let u = max(0.05, size.height / 1000)
        wu = size.width / u
        scale = u * max(1, backingScale)
        rng = RNG(options.seed)
        groundSeed = rng.next()

        root.bounds = CGRect(origin: .zero, size: size)
        root.masksToBounds = true
        root.backgroundColor = RGBA(0x030614).cg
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

        if Env.isNight {
            let star = SkyArt.twinkleStar(scale: scale)
            for _ in 0..<Int(max(6, wu / 55) * max(0, 1 - Env.weather.cloud * 0.95)) {
                let l = centeredImageLayer(star, center: P(rng.range(0, wu), rng.range(640, 985)))
                let s = rng.range(7, 15)
                l.bounds = CGRect(x: 0, y: 0, width: s, height: s)
                Anim.pulse(l, lo: rng.range(0.12, 0.4), hi: rng.range(0.75, 1), period: CFTimeInterval(rng.range(1.6, 5)), phase: rng.unit())
                world.addSublayer(l)
            }
        }

        moonPos = SkyArt.placeOrb(wu: wu, rng: &rng)
        if let orb = SkyArt.orb(scale: scale) { world.addSublayer(centeredImageLayer(orb, center: moonPos)) }

        for (i, band) in CloudArt.bands().enumerated() {
            world.addSublayer(CloudArt.layer(band, wu: wu, scale: scale, rng: &rng))
            if i == 0 { world.addSublayer(skyHolder) }          // whatever flies goes behind the nearer clouds
        }
        if let l = WeatherArt.lightning(wu: wu, scale: scale, rng: &rng) { world.addSublayer(l) }

        let haze = Light.haze
        addTowers(.far, now: t)
        world.addSublayer(SkyArt.fog(wu: wu, y0: 0, y1: 660, color: haze, alpha: 0.50))
        addSkyline(now: t)
        addTowers(.skyFront, now: t)
        world.addSublayer(SkyArt.fog(wu: wu, y0: 0, y1: 560, color: haze, alpha: 0.32))
        addMiddle(now: t)
        addAir(.far)
        world.addSublayer(SkyArt.fog(wu: wu, y0: 0, y1: 440, color: Light.hazeNear, alpha: 0.24))
        world.addSublayer(StreetArt.road(wu: wu, scale: scale))
        if let l = WeatherArt.onRoad(wu: wu, scale: scale, rng: &rng) { world.addSublayer(l) }
        addStorefronts(options, now: t)
        world.addSublayer(lifeHolder)
        world.addSublayer(quackHolder)
        world.addSublayer(tramHolder)
        world.addSublayer(airHolder)
        addAir(.mid)
        addStreet(now: t)
        world.addSublayer(quackFront)
        if options.caption {
            let c = Caption(wu: wu, scale: scale, now: t)
            caption = c
            world.addSublayer(c.layer)
        }
        addAir(.near)
        let edge = SkyArt.vignette(wu: wu, scale: scale)
        edge.opacity = Env.isDay ? 0.35 : (Env.isNight ? 1 : 0.7)
        world.addSublayer(edge)

        nextFlyover = t + CFTimeInterval(options.santaSoon ? 0.5 : rng.range(Env.dressing.flyoverEvery) * 0.6)
        nextWalker = t + CFTimeInterval(options.walkerSoon ? 0.3 : rng.range(Env.dressing.passerbyEvery) * 0.5)
        nextTram = t + CFTimeInterval(options.tramSoon ? 0.3 : rng.range(40, 70))

        if let strip = storefronts, let plan {
            quackHolder.position = P(0, Layout.nearBase)
            quackHolder.transform = CATransform3DMakeScale(strip.zoom, strip.zoom, 1)
            lifeHolder.position = quackHolder.position
            lifeHolder.transform = quackHolder.transform
            director = QuackDirector(scene: self, strip: strip, plan: plan, holder: quackHolder, front: quackFront,
                                     scale: scale, seed: rng.next(), forced: options.acts, now: t)
        }

        guard options.fadeIn > 0 else { return }
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = NSNumber(value: 0.0)
        fade.toValue = NSNumber(value: 1.0)
        fade.duration = options.fadeIn
        fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
        root.add(fade, forKey: "fadeIn")
    }

    /// The weather, and whatever the season has drifting about, at one depth.
    private func addAir(_ depth: Dressing.Depth) {
        if let l = Env.dressing.ambience(depth, wu: wu, scale: scale, rng: &rng) { world.addSublayer(l) }
        if let l = WeatherArt.falling(depth, wu: wu, scale: scale, rng: &rng) { world.addSublayer(l) }
    }

    private func install(_ strip: Strip, now t: CFTimeInterval) {
        strip.start(now: t)
        strip.update(now: t, viewWidth: wu)
        world.addSublayer(strip.layer)
        strips.append(strip)
    }

    /// A row of ordinary towers, generated without end.
    private func addTowers(_ st: DepthStyle, now t: CFTimeInterval) {
        let strip = Strip(speed: st.speed, planeCount: 1, rng: rng.fork())
        strip.layer.position = P(0, st.baseY)
        let s = scale
        strip.generate = { r, x, _ in
            let b = BuildingArt.make(&r, st, scale: s)
            b.layer.position = P(x - b.padX, 0)
            let gap = r.chance(st.plazaChance) ? r.range(st.plaza) : r.range(st.gaps)
            return StripItem(layers: [(0, b.layer)], maxX: x + b.width + b.padX, next: x + b.width + gap)
        }
        install(strip, now: t)
    }

    /// A clump of ordinary towers packed into one item.
    private static func clump(_ r: inout RNG, width: CGFloat, style: DepthStyle, scale: CGFloat) -> ArtOut {
        let c = plainLayer()
        var x: CGFloat = 0
        while x < width - 22 {
            let b = BuildingArt.make(&r, style, scale: scale)
            b.layer.position = P(x - b.padX, 0)
            c.addSublayer(b.layer)
            x += b.width + r.range(style.gaps)
        }
        return ArtOut(layer: c, width: width, padX: 0)
    }

    /// The skyline. Unlike everything else this follows a fixed plan, laid out west to east as it
    /// is seen from the lake, and repeats once it has all gone by. The period is a little more
    /// than the width of the screen, so there are never two CN Towers in view.
    private func addSkyline(now t: CFTimeInterval) {
        let s = scale
        typealias Make = (inout RNG) -> ArtOut
        var plan: [(x: CGFloat, span: CGFloat, plane: Int, make: Make)] = []
        func put(_ x: CGFloat, _ span: CGFloat, _ plane: Int, _ make: @escaping Make) { plan.append((x, span, plane, make)) }
        func condos(_ x0: CGFloat, _ x1: CGFloat) {
            var x = x0
            while x < x1 - 26 {
                let w = min(190, x1 - x)
                put(x, w + 70, 0) { TorontoScene.clump(&$0, width: w, style: .skyTall, scale: s) }
                x += w
            }
        }
        put(0, 430, 1) { Landmarks.rogersCentre(scale: s, rng: &$0) }
        let cnX: CGFloat = 392
        put(cnX, 220, 1) { Landmarks.cnTower(scale: s, rng: &$0) }
        condos(500, 714)
        put(722, 66, 0) { Landmarks.tdTower(w: 50, metres: 154, sign: false, scale: s, rng: &$0) }
        put(766, 62, 1) { Landmarks.royalBankPlaza(w: 46, metres: 112, sign: false, scale: s, rng: &$0) }
        put(800, 72, 0) { Landmarks.tdTower(w: 56, metres: 223, sign: true, scale: s, rng: &$0) }
        put(846, 76, 1) { Landmarks.royalBankPlaza(w: 60, metres: 180, sign: true, scale: s, rng: &$0) }
        put(898, 66, 0) { Landmarks.tdTower(w: 50, metres: 183, sign: false, scale: s, rng: &$0) }
        put(946, 90, 0) { Landmarks.firstCanadianPlace(scale: s, rng: &$0) }
        put(1016, 70, 1) { Landmarks.glassTower(w: 54, metres: 218, tint: RGBA(0x1C3F78), crownLit: true, scale: s, rng: &$0) }
        put(1064, 78, 0) { Landmarks.scotiaPlaza(scale: s, rng: &$0) }
        put(1120, 60, 1) { Landmarks.commerceCourtNorth(scale: s, rng: &$0) }
        put(1158, 76, 0) { Landmarks.commerceCourtWest(scale: s, rng: &$0) }
        put(1214, 70, 1) { Landmarks.brookfieldTower(w: 54, metres: 208, crown: Env.dressing.flood[2], scale: s, rng: &$0) }
        put(1262, 74, 0) { Landmarks.brookfieldTower(w: 58, metres: 261, crown: Env.dressing.flood[0], scale: s, rng: &$0) }
        put(1326, 44, 1) { Landmarks.glassTower(w: 28, metres: 176, tint: RGBA(0x333C66), crownLit: false, scale: s, rng: &$0) }
        condos(1358, 1432)
        // Yonge Street runs between Brookfield Place and these two: the L Tower on the north side
        // of The Esplanade, and number 25 in front of it on the south side.
        put(1436, 78, 1) { Landmarks.lTower(scale: s, rng: &$0) }
        put(1476, 132, 1) { Landmarks.esplanade25(scale: s, rng: &$0) }
        let lastX: CGFloat = 1584
        let period = max(wu + 200, lastX + 100)
        condos(lastX, period - 4)
        plan.sort { $0.x < $1.x }

        let strip = Strip(speed: 5, planeCount: 2, rng: rng.fork())
        strip.layer.position = P(0, Layout.skyBase)
        strip.clampFrontier = false
        // Open on the postcard: dome and tower on the left, the bank towers filling the rest,
        // and home just coming into view on the right.
        var start = max(wu * 0.27, 432) - (cnX + 40)
        while start > -80 { start -= period }
        strip.frontier = start
        var i = 0
        skyline = strip
        strip.generate = { [unowned self] r, x, absX in
            let cur = plan[i]
            let nextX = i + 1 < plan.count ? plan[i + 1].x : period + plan[0].x
            let advance = max(1, nextX - cur.x)
            i = (i + 1) % plan.count
            if x + cur.span < -90 { return StripItem(layers: [], maxX: x, next: x + advance) }   // already off-screen at the start
            let out = cur.make(&r)
            out.layer.position = P(x - out.padX, 0)
            return StripItem(layers: [(cur.plane, out.layer)], maxX: x + max(cur.span, out.width + out.padX), next: x + advance)
        }
        install(strip, now: t)
    }

    /// Thirty-storey towers a few blocks back, with a civic landmark among them every so often.
    private func addMiddle(now t: CFTimeInterval) {
        let st = DepthStyle.mid
        let strip = Strip(speed: st.speed, planeCount: 1, rng: rng.fork())
        strip.layer.position = P(0, st.baseY)
        let s = scale
        var nextMark = wu * 0.56
        var mark = 0
        strip.generate = { r, x, absX in
            if absX >= nextMark {
                let out: ArtOut
                switch mark % 3 {
                case 0: out = Civic.royalYork(scale: s, rng: &r)
                case 1: out = Civic.oldCityHall(scale: s, rng: &r)
                default: out = Civic.cityHall(scale: s, rng: &r)
                }
                mark += 1
                nextMark = absX + out.width + r.range(900, 1300)
                out.layer.position = P(x + 16 - out.padX, 0)
                return StripItem(layers: [(0, out.layer)], maxX: x + 16 + out.width + out.padX, next: x + out.width + 32)
            }
            let b = BuildingArt.make(&r, st, scale: s)
            b.layer.position = P(x - b.padX, 0)
            let gap = r.chance(st.plazaChance) ? r.range(st.plaza) : r.range(st.gaps)
            return StripItem(layers: [(0, b.layer)], maxX: x + b.width + b.padX, next: x + b.width + gap)
        }
        install(strip, now: t)
    }

    /// The street itself: storefronts, the arena, a park, the Christmas market, the square.
    private func addStorefronts(_ options: SceneOptions, now t: CFTimeInterval) {
        let zoom = Layout.nearZoom
        let p = StreetPlan(scale: scale * zoom, viewWidth: wu / zoom, first: options.first, seed: rng.next())
        plan = p
        tramHolder.transform = CATransform3DMakeScale(zoom, zoom, 1)
        let strip = Strip(speed: 20, planeCount: 3, rng: rng.fork(), zoom: zoom)
        strip.layer.position = P(0, Layout.nearBase)
        strip.generate = { r, x, absX in WeatherArt.reflected(p.next(&r, x: x, absX: absX), from: x) }
        storefronts = strip
        install(strip, now: t)
    }

    private func addStreet(now t: CFTimeInterval) {
        let strip = Strip(speed: 36, planeCount: 4, rng: rng.fork())
        strip.generate = { [unowned self] r, x, absX in self.streetItem(&r, x: x, absX: absX) }
        kerb = strip
        install(strip, now: t)
    }

    /// One 240-unit slab of snowbank at the kerb, plus whatever stands on it. This is kept
    /// sparse and low: it passes in front of the shop windows.
    private func streetItem(_ r: inout RNG, x: CGFloat, absX: CGFloat) -> StripItem {
        let tileW: CGFloat = 240
        var layers: Placed = []
        let ground = StreetArt.groundTile(absX: absX, width: tileW, scale: scale, seed: groundSeed)
        layers.append((1, imageLayer(ground, origin: P(x - 1, 0))))

        if nextProp < absX { nextProp = absX + r.range(0, 60) }
        while nextProp < absX + tileW {
            let ax = nextProp
            let g = P(x + (ax - absX), StreetArt.groundY(ax, groundSeed))
            var advance = r.range(110, 200)
            if ax - lastLamp > 430 {
                layers += WeatherArt.shine(at: g, scale: scale)
                layers += StreetArt.lamp(at: g, scale: scale, rng: &r)
                lastLamp = ax
                advance = r.range(95, 150)
            } else {
                let roll = r.unit()
                if roll < 0.22 && ax - lastTree > 520 {
                    layers += Env.dressing.tree(at: g, scale: scale, rng: &r)
                    lastTree = ax
                    advance = r.range(150, 230)
                } else if roll >= 0.58, roll < 0.92, let p = Env.dressing.prop(at: g, scale: scale, rng: &r) {
                    layers += p.layers
                    advance = p.advance
                } else if roll < 0.27 || (roll >= 0.58 && roll < 0.66) {
                    layers += StreetArt.mailbox(at: g, scale: scale)
                    advance = r.range(90, 170)
                } else if roll < 0.38 {
                    layers += StreetArt.hydrant(at: g, scale: scale)
                    advance = r.range(80, 160)
                } else if roll < 0.50 {
                    layers += StreetArt.bench(at: g, scale: scale)
                    advance = r.range(100, 180)
                } else if roll < 0.58 {
                    layers += StreetArt.stopPole(at: g, scale: scale)
                    advance = r.range(110, 190)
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
        while let c = chores.first, c.t <= t {
            chores.removeFirst()
            c.f()
        }
        if t >= nextFlyover {
            let dur = Env.dressing.flyover(self, at: t)
            nextFlyover = t + dur + CFTimeInterval(rng.range(Env.dressing.flyoverEvery))
        }
        if t >= nextWalker {
            let dur = Env.dressing.passerby(self, at: t)
            nextWalker = t + dur + CFTimeInterval(rng.range(Env.dressing.passerbyEvery))
        }
        if let caption, caption.wantsShowing(at: t) { caption.show(at: t) }
        if t >= nextTram {
            nextTram = t + launchStreetcar(t) + CFTimeInterval(rng.range(50, 110))
        }
        director?.tick(t)
        TownClock.update()
        CATransaction.commit()
    }

    // MARK: Things that come and go

    enum Place {
        case sky                                 // behind the city, in front of the further clouds: the screen's units
        case life                                // on the sidewalk, in front of the shops and behind Quack: the street's units, y = 0 the sidewalk
        case air                                 // in front of the shops, Quack and the streetcar: the screen's units
        case front                               // in front of everything on the ground: the screen's units
    }

    /// Puts something in the picture and takes it away again after `seconds`. `layer` keeps its own position and animations.
    func show(_ layer: CALayer, in place: Place, for seconds: CFTimeInterval) {
        switch place {
        case .sky: skyHolder.addSublayer(layer)
        case .life: lifeHolder.addSublayer(layer)
        case .air: airHolder.addSublayer(layer)
        case .front: quackFront.addSublayer(layer)
        }
        after(seconds) { layer.removeFromSuperlayer() }
    }

    func after(_ seconds: CFTimeInterval, _ f: @escaping () -> Void) {
        chores.append((now + seconds, f))
        chores.sort { $0.t < $1.t }
    }

    /// Moves a layer in a straight line, from time `t`, as the render server sees it.
    private func travel(_ l: CALayer, from a: CGPoint, to b: CGPoint, at t: CFTimeInterval, over dur: CFTimeInterval) {
        let m = CABasicAnimation(keyPath: "position")
        m.fromValue = NSValue(point: a)
        m.toValue = NSValue(point: b)
        m.duration = dur
        m.beginTime = t
        m.fillMode = .both
        m.isRemovedOnCompletion = false
        l.position = b
        l.add(m, forKey: "travel")
    }

    /// Sends something right across the sky, behind the city: from one side to the other, at height `from` on the way in
    /// and `to` on the way out (the skyline's rooftops are at about 640; 1000 is the top of the screen).
    /// `content` is `width` wide with its bottom left corner at the origin, drawn facing the way it is going.
    /// It sways up and down by `bob`. Returns how long the crossing takes.
    @discardableResult
    func fly(_ content: CALayer, width: CGFloat, at t: CFTimeInterval, from: CGFloat, to: CGFloat, speed: CGFloat, leftward: Bool,
             bob: CGFloat = 0, bobPeriod: CFTimeInterval = 2.6, in place: Place = .sky) -> CFTimeInterval {
        let rider = plainLayer(), swayer = plainLayer()
        swayer.addSublayer(content)
        rider.addSublayer(swayer)
        if bob > 0 { QuackPose.loop(swayer, "transform.translation.y", [-bob, bob, -bob], period: bobPeriod) }
        let out = -width - 20, far = wu + 20
        let dur = CFTimeInterval((far - out) / max(1, speed))
        travel(rider, from: P(leftward ? far : out, from), to: P(leftward ? out : far, to), at: t, over: dur)
        show(rider, in: place, for: max(0, t - now) + dur + 0.5)
        return dur
    }

    /// Sends somebody along the sidewalk, from one side of the picture to the other. `pace` is how fast they walk over the
    /// ground, in the street's units a second (Quack strolls at 16 to 26, and runs at 38 or more): since the street itself slides left
    /// at 16, anybody going right at less than about 24 would hang about for ever, and is not allowed to.
    /// `content` is `width` wide, standing on the origin at its bottom left corner, drawn facing the way it is going.
    /// Quack is about 23 units tall here; a door is about 40. Returns how long the crossing takes.
    @discardableResult
    func cross(_ content: CALayer, width: CGFloat, at t: CFTimeInterval, pace: CGFloat, leftward: Bool, y: CGFloat = -4) -> CFTimeInterval {
        let v0: CGFloat = 20 / Layout.nearZoom, W = wu / Layout.nearZoom
        let v = leftward ? pace + v0 : max(8, pace - v0)
        let out = -width - 10, far = W + 10
        let dur = CFTimeInterval((far - out) / v)
        let walker = plainLayer()
        walker.addSublayer(content)
        travel(walker, from: P(leftward ? far : out, y), to: P(leftward ? out : far, y), at: t, over: dur)
        show(walker, in: .life, for: max(0, t - now) + dur + 0.5)
        return dur
    }

    /// New weather that is not different enough to draw the scene again for.
    func refreshCaption() { caption?.refresh(at: now) }

    /// A streetcar rumbles along the tracks in front of the shops. Returns how long it is in view.
    private func launchStreetcar(_ t: CFTimeInterval) -> CFTimeInterval {
        let zoom = Layout.nearZoom                  // the holder is magnified to match the storefronts
        let westbound = rng.chance(0.5)
        let w = TramArt.length + 80
        // The street slides left at 20 units a second, so a car going our way only gains on us slowly.
        let from: CGFloat = westbound ? wu / zoom + 50 : -w
        let to: CGFloat = westbound ? -w : wu / zoom + 50
        let speed: CGFloat = (westbound ? 64 : 30) / zoom
        let duration = CFTimeInterval(abs(to - from) / speed)
        sendStreetcar(westbound: westbound, times: [t, t + duration], xs: [from, to], easing: [.linear])
        return duration
    }

    /// Runs a streetcar through the given positions (in the streetcar holder's units) at the given times.
    @discardableResult
    func sendStreetcar(westbound: Bool, times: [CFTimeInterval], xs: [CGFloat], easing: [CAMediaTimingFunctionName]) -> CALayer {
        let zoom = Layout.nearZoom
        tramHolder.sublayers?.forEach { $0.removeFromSuperlayer() }
        let car = TramArt.streetcar(westbound: westbound, scale: scale * zoom, rng: &rng)
        let first = times[0], last = times[times.count - 1]
        car.position = P(xs[xs.count - 1], (Layout.railY - 5) / zoom)
        let a = CAKeyframeAnimation(keyPath: "position.x")
        a.values = xs.map { NSNumber(value: Double($0)) }
        a.keyTimes = times.map { NSNumber(value: ($0 - first) / max(0.001, last - first)) }
        a.timingFunctions = easing.map { CAMediaTimingFunction(name: $0) }
        a.duration = last - first
        a.beginTime = first
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        car.add(a, forKey: "run")
        tramHolder.addSublayer(car)
        tramBusyUntil = last
        nextTram = max(nextTram, last + CFTimeInterval(rng.range(40, 90)))
        return car
    }

    /// True when the tracks are clear.
    func tramFree(at t: CFTimeInterval) -> Bool { t > tramBusyUntil + 3 }

    /// True when Santa could reasonably come by again.
    func offerSanta(_ t: CFTimeInterval) -> Bool { t - lastSanta > 45 && t > santaAloftUntil + 5 }

    /// Height of the snowbank at the front of the picture, at `x` on screen at time `t`.
    func bankY(screenX x: CGFloat, at t: CFTimeInterval) -> CGFloat {
        guard let k = kerb else { return 70 }
        return StreetArt.groundY(k.abs(screenX: x, at: t), groundSeed)
    }

    /// Sends the sleigh across the sky, in front of the moon. Returns how long the crossing takes.
    @discardableResult
    func flySanta(_ t: CFTimeInterval, rider: CALayer?) -> CFTimeInterval {
        skyHolder.sublayers?.forEach { $0.removeFromSuperlayer() }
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
            skyHolder.addSublayer(l)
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
        if let rider {                                  // somebody hanging on behind
            rider.position = P(SantaArt.size.width - 12, 30)
            sleigh.addSublayer(rider)
        }
        skyHolder.addSublayer(sleigh)
        lastSanta = t
        santaAloftUntil = t + duration
        nextFlyover = max(nextFlyover, t + duration + CFTimeInterval(rng.range(Env.dressing.flyoverEvery)))
        return duration
    }
}
