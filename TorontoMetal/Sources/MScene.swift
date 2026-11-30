import AppKit
import QuartzCore
import Metal

/// One endlessly scrolling band of scenery.
///
/// Where it has got to is simply `speed × time`, worked out afresh each frame in double
/// precision, so there is nothing to drift and no animation to restart. New scenery is drawn on
/// a background queue several seconds before it scrolls into view, so drawing a building never
/// holds up a frame.
final class MStrip {
    let speed: Double
    let zoom: Double
    let baseY: Double
    let planeCount: Int
    var clampFrontier = true
    static let lookahead = 420.0

    private(set) var items: [MItem] = []                // main thread
    private var busy = false                            // main thread
    private let lock = NSLock()
    private var pending: [MItem] = []                   // under the lock

    // Touched only on the generation queue.
    private var rng: RNG
    private var frontier: Double
    private let generate: (inout RNG, CGFloat, CGFloat) -> StripItem
    private let converter: LayerConverter

    init(speed: Double, planeCount: Int, zoom: Double = 1, baseY: Double = 0, frontier: Double = -70, rng: RNG,
         converter: LayerConverter, generate: @escaping (inout RNG, CGFloat, CGFloat) -> StripItem) {
        self.speed = speed
        self.planeCount = planeCount
        self.zoom = zoom
        self.baseY = baseY
        self.frontier = frontier
        self.rng = rng
        self.converter = converter
        self.generate = generate
    }

    var spriteCount: Int { items.reduce(0) { $0 + $1.spriteCount } }

    /// Generation queue: draw scenery until it reaches `target` (in the strip's own units).
    private func fill(to target: Double, from o: Double) {
        if clampFrontier && frontier < o - 70 { frontier = o - 70 }
        var made = 0
        while frontier < target, made < 400 {
            // The pool and the explicit transaction make sure the drawing's own bitmap is freed the
            // moment it is on the GPU. Without the transaction, Core Animation would hold on to every
            // layer the art code touched until this thread's run loop turned, and it has none.
            autoreleasepool {
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                defer { CATransaction.commit() }
                let raw = generate(&rng, CGFloat(frontier), CGFloat(frontier))
                if !raw.layers.isEmpty {
                    let item = converter.item(from: raw.layers, planeCount: planeCount, x0: frontier, maxX: Double(raw.maxX))
                    lock.lock()
                    pending.append(item)
                    lock.unlock()
                }
                frontier = max(Double(raw.next), frontier + 1)
            }
            made += 1
        }
    }

    private func adopt() {
        lock.lock()
        let fresh = pending
        pending.removeAll()
        lock.unlock()
        items.append(contentsOf: fresh)
    }

    /// Main thread, a few times a second: take delivery of new scenery, drop what has gone by,
    /// and ask for more. `sync` waits for the drawing (used when the scene is first built).
    func update(time t: Double, viewWidth: Double, sync: Bool) {
        let o = speed * t / zoom
        let target = o + viewWidth / zoom + MStrip.lookahead
        if sync {
            MScene.genQueue.sync { self.fill(to: target, from: o) }
        } else if !busy {
            busy = true
            MScene.genQueue.async { [weak self] in
                self?.fill(to: target, from: o)
                DispatchQueue.main.async { self?.busy = false }
            }
        }
        adopt()
        items.removeAll { $0.maxX < o - 40 }
    }

    @inline(__always)
    func emit(_ b: inout FrameBuilder, time t: Double, stamp: Int, screenWidth: Double) {
        let o = speed * t
        let z = Float(zoom), y = Float(baseY)
        for plane in 0..<planeCount {
            for item in items {
                let dx = item.x0 * zoom - o
                if dx + Double(item.minRel) * zoom > screenWidth || dx + Double(item.maxRel) * zoom < 0 { continue }
                item.prepare(t, stamp: stamp)
                b.add(item, plane: plane, zoom: z, dx: Float(dx), dy: y)
            }
        }
    }
}

struct SnowBatch {
    let buffer: MTLBuffer
    let count: Int
    let tex: Tex
}

/// The picture: the same sky, city and street as the layer-based saver, built from the same
/// art code, but kept as sprites and drawn by the GPU in one pass.
final class MScene {
    /// All drawing of scenery happens here, one piece at a time, off the main thread.
    static let genQueue = DispatchQueue(label: "local.screensaver.TorontoMetal.scenery", qos: .userInitiated)
    /// Every snowflake's fall and sway repeat a whole number of times in this many seconds, so the
    /// clock handed to the GPU can wrap round without any flake jumping.
    static let masterPeriod = 1200.0

    let wu: Double                              // view width in design units (the height is always 1000)
    let unit: CGFloat                           // pixels per design unit
    let store: TextureStore
    private let converter: LayerConverter
    private enum Element {
        case fixed(MItem)
        case strip(MStrip)
        case snow(Int)
    }
    private var elements: [Element] = []
    private(set) var strips: [MStrip] = []
    private(set) var snow: [SnowBatch] = []
    private var ticks = 0

    var flakeCount: Int { snow.reduce(0) { $0 + $1.count } }
    var spriteCount: Int {
        strips.reduce(0) { $0 + $1.spriteCount } + elements.reduce(0) { if case let .fixed(i) = $1 { return $0 + i.spriteCount }; return $0 }
    }

    init(size: CGSize, backingScale: CGFloat, seed: UInt64, device: MTLDevice, snowMultiplier: Double = 1) {
        let u = max(0.05, size.height / 1000)
        wu = Double(size.width / u)
        unit = u * max(1, backingScale)
        store = TextureStore(device: device)
        converter = LayerConverter(store: store)
        MScene.genQueue.sync {
            autoreleasepool {
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                self.build(seed: seed, device: device, snowMultiplier: snowMultiplier)
                CATransaction.commit()
            }
        }
        for s in strips { s.update(time: 0, viewWidth: wu, sync: true) }
    }

    // MARK: Frame

    func emit(_ b: inout FrameBuilder, time t: Double, stamp: Int) {
        for e in elements {
            switch e {
            case let .fixed(item):
                item.prepare(t, stamp: stamp)
                b.add(item, plane: 0, zoom: 1, dx: 0, dy: 0)
            case let .strip(s):
                s.emit(&b, time: t, stamp: stamp, screenWidth: wu)
            case let .snow(i):
                b.snow(i)
            }
        }
    }

    /// A few times a second. `sync` is for the test harness, which jumps about in time.
    func tick(time t: Double, sync: Bool = false) {
        for s in strips { s.update(time: t, viewWidth: wu, sync: sync) }
        ticks += 1
        if ticks % 20 == 0 {
            let store = self.store
            MScene.genQueue.async { store.sweep() }
        }
    }

    // MARK: Assembly, back to front (on the generation queue)

    private func fixed(_ layers: @autoclosure () -> [CALayer]) {
        autoreleasepool {
            elements.append(.fixed(converter.item(from: layers().map { (plane: 0, layer: $0) }, planeCount: 1, x0: 0, maxX: wu)))
        }
    }

    @discardableResult
    private func strip(speed: CGFloat, planes: Int, zoom: CGFloat = 1, baseY: CGFloat = 0, frontier: CGFloat = -70, clamp: Bool = true,
                       rng: RNG, _ generate: @escaping (inout RNG, CGFloat, CGFloat) -> StripItem) -> MStrip {
        let s = MStrip(speed: Double(speed), planeCount: planes, zoom: Double(zoom), baseY: Double(baseY), frontier: Double(frontier),
                       rng: rng, converter: converter, generate: generate)
        s.clampFrontier = clamp
        strips.append(s)
        elements.append(.strip(s))
        return s
    }

    private func build(seed: UInt64, device: MTLDevice, snowMultiplier: Double) {
        // The order below, and every draw from `rng`, follows TorontoScene.build exactly, so a
        // given seed grows the same city in both savers and the two can be compared directly.
        var rng = RNG(seed)
        let groundSeed = rng.next()
        let wu = CGFloat(self.wu), scale = unit

        autoreleasepool {
            var sky: [CALayer] = [SkyArt.backdrop(wu: wu, scale: scale, rng: &rng)]
            let star = SkyArt.twinkleStar(scale: scale)
            for _ in 0..<max(6, Int(wu / 55)) {
                let l = centeredImageLayer(star, center: P(rng.range(0, wu), rng.range(640, 985)))
                let s = rng.range(7, 15)
                l.bounds = CGRect(x: 0, y: 0, width: s, height: s)
                Anim.pulse(l, lo: rng.range(0.12, 0.4), hi: rng.range(0.75, 1), period: CFTimeInterval(rng.range(1.6, 5)), phase: rng.unit())
                sky.append(l)
            }
            let moonPos = P(wu * rng.range(0.68, 0.86), rng.range(800, 868))
            sky.append(centeredImageLayer(SkyArt.moon(scale: scale), center: moonPos))
            fixed(sky)
        }

        clouds(y: 590, height: 400, speed: 2.2, clusters: 9, opacity: 0.95, rng: &rng)
        clouds(y: 540, height: 360, speed: 4.6, clusters: 6, opacity: 0.8, rng: &rng)

        let haze = DepthStyle.haze
        towers(.far, rng: &rng)
        fixed([SkyArt.fog(wu: wu, y0: 0, y1: 660, color: haze, alpha: 0.50)])
        skyline(rng: &rng)
        towers(.skyFront, rng: &rng)
        fixed([SkyArt.fog(wu: wu, y0: 0, y1: 560, color: haze, alpha: 0.32)])
        middle(rng: &rng)
        snowfall(SnowArt.far, cap: 600, multiplier: snowMultiplier, device: device, rng: &rng)
        fixed([SkyArt.fog(wu: wu, y0: 0, y1: 440, color: RGBA(0x33497F), alpha: 0.24)])
        fixed([StreetArt.road(wu: wu, scale: scale)])
        storefronts(rng: &rng)
        snowfall(SnowArt.mid, cap: 300, multiplier: snowMultiplier, device: device, rng: &rng)
        kerb(groundSeed: groundSeed, rng: &rng)
        snowfall(SnowArt.near, cap: 70, multiplier: snowMultiplier, device: device, rng: &rng)
        fixed([SkyArt.vignette(wu: wu, scale: scale)])
    }

    private func clouds(y: CGFloat, height: CGFloat, speed: CGFloat, clusters: Int, opacity: Float, rng: inout RNG) {
        let period: CGFloat = 2400
        let bmp = SkyArt.cloudStrip(period: period, height: height, scale: unit, clusters: clusters,
                                    tint: RGBA(0x3F4E88), under: RGBA(0x8E7CA8), rng: &rng)
        let phase = rng.unit()
        // The band's opacity is carried by each tile, so the GPU never needs an off-screen pass.
        strip(speed: speed, planes: 1, baseY: y, frontier: -period * phase, clamp: false, rng: rng.fork0()) { _, x, _ in
            let l = imageLayer(bmp, origin: P(x, 0))
            l.bounds = CGRect(x: 0, y: 0, width: period, height: height)
            l.opacity = opacity
            return StripItem(layers: [(0, l)], maxX: x + period, next: x + period)
        }
    }

    /// A row of ordinary towers, generated without end.
    private func towers(_ st: DepthStyle, rng: inout RNG) {
        let s = unit
        strip(speed: st.speed, planes: 1, baseY: st.baseY, rng: rng.fork()) { r, x, _ in
            let b = BuildingArt.make(&r, st, scale: s)
            b.layer.position = P(x - b.padX, 0)
            let gap = r.chance(st.plazaChance) ? r.range(st.plaza) : r.range(st.gaps)
            return StripItem(layers: [(0, b.layer)], maxX: x + b.width + b.padX, next: x + b.width + gap)
        }
    }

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

    /// The skyline, west to east as seen from the lake. Same plan as the layer-based saver.
    private func skyline(rng: inout RNG) {
        let s = unit, wu = CGFloat(self.wu)
        typealias Make = (inout RNG) -> ArtOut
        var plan: [(x: CGFloat, span: CGFloat, plane: Int, make: Make)] = []
        func put(_ x: CGFloat, _ span: CGFloat, _ plane: Int, _ make: @escaping Make) { plan.append((x, span, plane, make)) }
        func condos(_ x0: CGFloat, _ x1: CGFloat) {
            var x = x0
            while x < x1 - 26 {
                let w = min(190, x1 - x)
                put(x, w + 70, 0) { MScene.clump(&$0, width: w, style: .skyTall, scale: s) }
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
        put(1214, 70, 1) { Landmarks.brookfieldTower(w: 54, metres: 208, crown: RGBA(0x30E070), scale: s, rng: &$0) }
        put(1262, 74, 0) { Landmarks.brookfieldTower(w: 58, metres: 261, crown: RGBA(0xFF3848), scale: s, rng: &$0) }
        put(1326, 44, 1) { Landmarks.glassTower(w: 28, metres: 176, tint: RGBA(0x333C66), crownLit: false, scale: s, rng: &$0) }
        condos(1358, 1432)
        put(1436, 78, 1) { Landmarks.lTower(scale: s, rng: &$0) }
        put(1476, 132, 1) { Landmarks.esplanade25(scale: s, rng: &$0) }
        let lastX: CGFloat = 1584
        let period = max(wu + 200, lastX + 100)
        condos(lastX, period - 4)
        plan.sort { $0.x < $1.x }

        var start = max(wu * 0.27, 432) - (cnX + 40)
        while start > -80 { start -= period }
        var i = 0
        strip(speed: 5, planes: 2, baseY: Layout.skyBase, frontier: start, clamp: false, rng: rng.fork()) { r, x, _ in
            let cur = plan[i]
            let nextX = i + 1 < plan.count ? plan[i + 1].x : period + plan[0].x
            let advance = max(1, nextX - cur.x)
            i = (i + 1) % plan.count
            if x + cur.span < -90 { return StripItem(layers: [], maxX: x, next: x + advance) }
            let out = cur.make(&r)
            out.layer.position = P(x - out.padX, 0)
            return StripItem(layers: [(cur.plane, out.layer)], maxX: x + max(cur.span, out.width + out.padX), next: x + advance)
        }
    }

    /// Thirty-storey towers a few blocks back, with a civic landmark among them every so often.
    private func middle(rng: inout RNG) {
        let st = DepthStyle.mid
        let s = unit
        var nextMark = CGFloat(wu) * 0.56
        var mark = 0
        strip(speed: st.speed, planes: 1, baseY: st.baseY, rng: rng.fork()) { r, x, absX in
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
    }

    /// The street itself: storefronts, the arena, a park, the Christmas market, the square.
    private func storefronts(rng: inout RNG) {
        let zoom = Layout.nearZoom
        let plan = StreetPlan(scale: unit * zoom, viewWidth: CGFloat(wu) / zoom, first: nil, seed: rng.next())
        strip(speed: 20, planes: 3, zoom: zoom, baseY: Layout.nearBase, rng: rng.fork()) { r, x, absX in
            let item = plan.next(&r, x: x, absX: absX)
            plan.forget(before: absX - 4000)                // nobody is walking the street yet
            return item
        }
    }

    /// Snowbank at the kerb, and whatever stands on it: lamps, trees, snowmen.
    private func kerb(groundSeed: UInt64, rng: inout RNG) {
        let scale = unit
        var nextProp: CGFloat = -40
        var lastLamp: CGFloat = -10_000
        var lastTree: CGFloat = -10_000
        strip(speed: 36, planes: 4, rng: rng.fork()) { r, x, absX in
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
                    layers += StreetArt.lamp(at: g, scale: scale, rng: &r)
                    lastLamp = ax
                    advance = r.range(95, 150)
                } else {
                    let roll = r.unit()
                    if roll < 0.22 && ax - lastTree > 520 {
                        layers += StreetArt.bareTree(at: g, scale: scale, rng: &r)
                        lastTree = ax
                        advance = r.range(150, 230)
                    } else if roll < 0.27 {
                        layers += StreetArt.mailbox(at: g, scale: scale)
                        advance = r.range(90, 170)
                    } else if roll < 0.40 {
                        layers += StreetArt.hydrant(at: g, scale: scale)
                        advance = r.range(80, 160)
                    } else if roll < 0.58 {
                        layers += StreetArt.snowman(at: g, scale: scale, rng: &r)
                        advance = r.range(110, 190)
                    } else if roll < 0.70 {
                        layers += StreetArt.bench(at: g, scale: scale)
                        advance = r.range(100, 180)
                    } else if roll < 0.84 {
                        layers += StreetArt.fir(at: g, height: r.range(46, 78), decorated: r.chance(0.6), grand: false, scale: scale, rng: &r)
                        advance = r.range(90, 170)
                    } else if roll < 0.92 {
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
    }

    /// Falling snow at one depth. The flakes are a table of numbers handed to the GPU once.
    private func snowfall(_ d: SnowArt.Depth, cap: Int, multiplier: Double, device: MTLDevice, rng: inout RNG) {
        let wu = CGFloat(self.wu)
        let base = min(cap, Int(d.density * wu * 1000 / 1_000_000))
        let total = max(base, Int(Double(base) * multiplier))
        let mean = (d.size.lowerBound + d.size.upperBound) / 2
        let img = SnowArt.flake(scale: unit, size: mean, soft: d.soft)
        var extra = RNG(rng.peek() ^ 0xA5A5_5A5A)
        var flakes: [FlakeInstance] = []
        flakes.reserveCapacity(total)
        let P0 = MScene.masterPeriod
        func one(_ r: inout RNG) {
            let size = r.range(d.size)
            let drift = r.range(d.drift)
            let dur = Double(r.range(d.fall)) * Double(0.8 + 0.4 * (1 - (size - d.size.lowerBound) / (d.size.upperBound - d.size.lowerBound)))
            let x0 = r.range(-20, wu - drift + 20)
            let phase = r.unit()
            let alpha = r.range(d.alpha)
            let amp = r.range(d.sway)
            let swayHalf = Double(r.range(1.3, 2.9))
            let swayPhase = r.unit()
            flakes.append(FlakeInstance(a: SIMD4(Float(x0), Float(drift), Float(max(1, (P0 / dur).rounded())), Float(phase)),
                                        b: SIMD4(Float(amp), Float(max(1, (P0 / (swayHalf * 2)).rounded())), Float(swayPhase), Float(size)),
                                        c: SIMD4(Float(alpha), 0, 0, 0)))
        }
        for _ in 0..<base { one(&rng) }
        for _ in base..<total { one(&extra) }
        guard let image = img.image, let tex = TextureStore.make(device: device, image: image), !flakes.isEmpty,
              let buffer = device.makeBuffer(bytes: flakes, length: flakes.count * MemoryLayout<FlakeInstance>.stride, options: .storageModeShared) else {
            elements.append(.snow(snow.count))
            snow.append(SnowBatch(buffer: device.makeBuffer(length: 64, options: .storageModeShared)!, count: 0, tex: store.white))
            return
        }
        elements.append(.snow(snow.count))
        snow.append(SnowBatch(buffer: buffer, count: flakes.count, tex: tex))
    }
}

extension RNG {
    /// A generator for something that does not use one, taken without disturbing the sequence.
    func fork0() -> RNG { RNG(0) }
    /// The next value, without consuming it.
    func peek() -> UInt64 {
        var copy = self
        return copy.next()
    }
}
