import AppKit
import QuartzCore

/// What comes down out of the sky, at three depths: behind the shops, in front of them, and right before the camera.
///
/// Rain is not made of drops. It is a few tall pictures of streaks that repeat both ways, each falling in
/// a loop at its own speed and slant, which costs the machine next to nothing however hard it comes down.
enum WeatherArt {

    /// Which way things are blown: -1 to the left, 1 to the right.
    static var way: CGFloat { Env.weather.leftward ? -1 : 1 }

    static func falling(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> CALayer? {
        let w = Env.weather
        var layers: [CALayer] = []
        switch w.precip {
        case .none: break
        case .snow: layers += snow(depth, wu: wu, scale: scale, rng: &rng)
        case .rain: layers += rain(depth, wu: wu, scale: scale, rng: &rng)
        case .sleet: layers += sleet(depth, wu: wu, scale: scale, rng: &rng)
        }
        if w.fog { layers += banks(depth, wu: wu, scale: scale, rng: &rng) }
        if w.wind > 0.45 { layers += blown(depth, wu: wu, scale: scale, rng: &rng) }
        if layers.count < 2 { return layers.first }
        let holder = plainLayer()
        for l in layers { holder.addSublayer(l) }
        return holder
    }

    // MARK: - Sheets

    /// A picture that repeats both ways, sliding past for ever along its own slant.
    struct Sheet {
        var tile: Bitmap
        var speed: CGFloat                          // units a second, measured straight down
        var slant: CGFloat                          // how far sideways it goes for each unit down; negative to the left
        var opacity: CGFloat = 1
        var swell: CFTimeInterval = 0               // seconds between one gust and the next, if it comes and goes
    }

    static func sheet(_ s: Sheet, wu: CGFloat, rng: inout RNG) -> CALayer {
        let W = s.tile.size.width, H = s.tile.size.height
        let holder = plainLayer(), mover = plainLayer()
        holder.allowsGroupOpacity = false                                       // it is all the same to the eye, and spares a pass over the whole screen
        mover.allowsGroupOpacity = false
        // leaning it over, rather than turning it, keeps the join between the tiles square and the number of them down
        holder.transform = CATransform3DMakeAffineTransform(CGAffineTransform(a: 1, b: 0, c: -s.slant, d: 1, tx: 0, ty: 0))
        let reach = abs(s.slant) * (1000 + H)
        let x0 = (s.slant > 0 ? 0 : -reach) - W * rng.unit()
        let cols = Int(((wu + reach + W) / W).rounded(.up)), rows = Int((1000 / H).rounded(.up)) + 1
        for j in 0..<rows {
            for i in 0..<cols {
                let l = imageLayer(s.tile, origin: P(x0 + CGFloat(i) * W, CGFloat(j) * H))
                l.opacity = Float(s.opacity)
                l.edgeAntialiasingMask = []
                mover.addSublayer(l)
            }
        }
        let fall = CABasicAnimation(keyPath: "position.y")
        fall.fromValue = NSNumber(value: 0.0)
        fall.toValue = NSNumber(value: Double(-H))
        fall.duration = CFTimeInterval(H / s.speed)
        fall.repeatCount = .infinity
        fall.timeOffset = fall.duration * CFTimeInterval(rng.unit())
        mover.add(fall, forKey: "fall")
        holder.addSublayer(mover)
        if s.swell > 0 { Anim.pulse(holder, lo: 0.45, hi: 1, period: s.swell, phase: rng.unit()) }
        return holder
    }

    // MARK: - Rain

    private static let tileW: CGFloat = 800, tileH: CGFloat = 1000

    /// The colour of falling water: it has none of its own, only what the sky or the city lends it. By day each
    /// streak has a dark side too, to show up against a pale sky as well as a dark wall.
    private static var water: (light: RGBA, dark: RGBA?) {
        switch Env.daypart {
        case .day: return (RGBA(0xF6FAFD), RGBA(0x3C4A5A))
        case .dawn: return (RGBA(0xF6E6EA), RGBA(0x5A5068))
        case .dusk: return (RGBA(0xE8D4E0), nil)
        case .night: return (RGBA(0xBACAF2), nil)
        }
    }

    /// One tile of streaks. `soft` ones are out of focus.
    private static func streaks(count: Int, length: ClosedRange<CGFloat>, width: CGFloat, alpha: ClosedRange<CGFloat>, scale: CGFloat, soft: Bool, rng: inout RNG) -> Bitmap {
        let look = water
        let one = makeBitmap(8, 64, scale: max(1, min(4, scale * 2))) { ctx in
            func line(_ x: CGFloat, _ w: CGFloat, _ c: RGBA) {
                for k in 0..<3 {                                                // a soft edge, near enough
                    let ww = w * (1 - CGFloat(k) * 0.3)
                    vGradient(ctx, R(x - ww / 2, 0, ww, 64), [(0, c.with(0)), (0.1, c.with(0.42)), (0.35, c.with(0.3)), (1, c.with(0))])
                }
            }
            if let d = look.dark { line(5.4, soft ? 4 : 2.6, d.with(0.5)) }
            line(3.4, soft ? 5 : 3, look.light)
        }
        guard let img = one.image else { return .empty }
        return makeBitmap(tileW, tileH, scale: scale) { ctx in
            ctx.interpolationQuality = .medium
            for _ in 0..<count {
                let L = rng.range(length), w = width * rng.range(0.8, 1.25) * 2.4
                let x = rng.range(1, tileW - w - 1), y = rng.range(0, tileH)
                ctx.setAlpha(rng.range(alpha))
                ctx.draw(img, in: R(x, y, w, L))
                if y + L > tileH { ctx.draw(img, in: R(x, y - tileH, w, L)) }
            }
        }
    }

    private static func rain(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> [CALayer] {
        let w = Env.weather, i = w.intensity
        // from a drizzle that hardly falls at all to rods
        let len = lerp(13, 74, smooth(0.15, 1, i)), v = lerp(430, 1500, smooth(0.1, 1, i)), n = lerp(0.75, 1.9, i)
        let slant = way * (0.04 + w.wind * 0.62)
        let dim: CGFloat = Env.isDay ? 0.9 : 1
        var out: [CALayer] = []
        func add(_ count: CGFloat, _ length: CGFloat, _ width: CGFloat, _ alpha: ClosedRange<CGFloat>, px: CGFloat, speed: CGFloat, lean: CGFloat, soft: Bool = false, swell: CFTimeInterval = 0) {
            let tile = streaks(count: Int(count), length: (length * 0.6)...(length * 1.3), width: width, alpha: alpha, scale: min(scale, px), soft: soft, rng: &rng)
            out.append(sheet(Sheet(tile: tile, speed: speed, slant: slant * lean, opacity: dim, swell: swell), wu: wu, rng: &rng))
        }
        switch depth {
        case .far:
            add(360 * n, len * 0.55, 0.62, 0.25...0.6, px: 1.5, speed: v * 0.62, lean: 0.94)
            if i > 0.7 { add(300 * n, len * 0.75, 0.7, 0.2...0.5, px: 1.4, speed: v * 0.74, lean: 1.1, swell: 11) }
        case .mid:
            add(120 * n, len, 0.95, 0.35...0.85, px: 1.6, speed: v, lean: 1)
            if i > 0.3 { add(70 * n, len * 1.25, 1.05, 0.3...0.7, px: 1.4, speed: v * 1.2, lean: 1.12, swell: i > 0.7 ? 7 : 0) }
            out.append(splashes(Int(wu / 1000 * lerp(7, 17, i)), y: 88...101, size: lerp(0.7, 1.15, i), wu: wu, scale: scale, rng: &rng))
        case .near:
            if i > 0.3 { add(13 * n, len * 2.3, 2.6, 0.2...0.5, px: 1, speed: v * 1.75, lean: 1.06, soft: true) }
            out.append(splashes(Int(wu / 1000 * lerp(3, 8, i)), y: 12...52, size: lerp(0.8, 1.2, i), grass: true, wu: wu, scale: scale, rng: &rng))
        }
        return out
    }

    // MARK: - Sleet

    /// Needles of ice among thin rain, and grains of it that bounce.
    private static func sleet(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> [CALayer] {
        let w = Env.weather, i = w.intensity, n = lerp(0.7, 1.4, i)
        let slant = way * (0.05 + w.wind * 0.7)
        var out: [CALayer] = []
        func grains(_ count: CGFloat, _ size: ClosedRange<CGFloat>, _ alpha: ClosedRange<CGFloat>, px: CGFloat) -> Bitmap {
            makeBitmap(tileW, tileH, scale: min(scale, px)) { ctx in
                let c = Env.isNight ? RGBA(0xDCE6FF) : RGBA(0xFFFFFF), edge = RGBA(0x50607A)
                for _ in 0..<Int(count * n) {
                    let s = rng.range(size), p = P(rng.range(6, tileW - 6), rng.range(8, tileH - 8)), a = rng.range(alpha)
                    ctx.setLineCap(.round)
                    if Env.isDay { strokeLine(ctx, [P(p.x + s * 0.3, p.y), P(p.x + s * 0.3, p.y + s * 2.6)], edge.with(a * 0.4), s) }
                    strokeLine(ctx, [p, P(p.x, p.y + s * 2.6)], c.with(a), s)
                }
            }
        }
        func rainy(_ count: CGFloat, _ length: CGFloat, _ width: CGFloat, px: CGFloat) -> Bitmap {
            streaks(count: Int(count * n), length: (length * 0.6)...(length * 1.3), width: width, alpha: 0.3...0.7, scale: min(scale, px), soft: false, rng: &rng)
        }
        switch depth {
        case .far:
            out.append(sheet(Sheet(tile: rainy(330, 20, 0.62, px: 1.4), speed: 620, slant: slant * 0.95), wu: wu, rng: &rng))
            out.append(sheet(Sheet(tile: grains(260, 0.9...1.5, 0.4...0.8, px: 1.5), speed: 470, slant: slant), wu: wu, rng: &rng))
        case .mid:
            out.append(sheet(Sheet(tile: rainy(90, 38, 0.9, px: 1.5), speed: 980, slant: slant), wu: wu, rng: &rng))
            out.append(sheet(Sheet(tile: grains(110, 1.5...2.4, 0.5...0.95, px: 1.6), speed: 720, slant: slant * 1.1), wu: wu, rng: &rng))
            out.append(splashes(Int(wu / 1000 * 15), y: 88...101, size: 1, ice: true, wu: wu, scale: scale, rng: &rng))
        case .near:
            out.append(sheet(Sheet(tile: grains(9, 4...6.5, 0.2...0.42, px: 1), speed: 1150, slant: slant * 1.05), wu: wu, rng: &rng))
            out.append(splashes(Int(wu / 1000 * 7), y: 12...52, size: 1.4, ice: true, wu: wu, scale: scale, rng: &rng))
        }
        return out
    }

    // MARK: - Where it lands

    /// Little crowns of water, or grains of ice hopping. Each one is used for half a dozen splashes in different places, one after another.
    private static func splashes(_ count: Int, y: ClosedRange<CGFloat>, size: CGFloat, ice: Bool = false, grass: Bool = false, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> CALayer {
        let crown = ArtCache.bitmap("weather-splash-\(ice)-\(grass)-\(Int(scale * 100))") {
            makeBitmap(16, 11, scale: min(4, scale * 1.3)) { ctx in
                let c = Env.isNight ? RGBA(0xCFDCFF) : (Env.isDay ? RGBA(0xFFFFFF) : RGBA(0xF6E8F0))
                if ice {
                    for (x, yy, r) in [(CGFloat(4.6), CGFloat(4.6), CGFloat(0.85)), (8.4, 7.4, 1.0), (11.8, 3.8, 0.7)] { fillCircle(ctx, P(x, yy), r, c.with(0.9)) }
                } else if grass {                                               // nothing to make a ring in
                    for (x, yy, r) in [(CGFloat(4.4), CGFloat(4.4), CGFloat(0.5)), (7.2, 7.2, 0.6), (9.8, 5.0, 0.45), (12, 6.4, 0.5)] { fillCircle(ctx, P(x, yy), r, c.with(0.7)) }
                } else {
                    ctx.setStrokeColor(c.with(0.6).cg)
                    ctx.setLineWidth(0.5)
                    ctx.strokeEllipse(in: R(2, 0.8, 12, 2.8))
                    ctx.setLineCap(.round)
                    for (x0, x1, h) in [(CGFloat(5), CGFloat(2.6), CGFloat(5.2)), (8, 8.3, 8.2), (11, 13.5, 5.8)] {
                        strokeLine(ctx, [P(x0, 2.2), P((x0 + x1) / 2, 2.2 + h * 0.7)], c.with(0.75), 0.55)
                        fillCircle(ctx, P(x1, 2.2 + h), 0.62, c.with(0.9))
                    }
                }
            }
        }
        let holder = plainLayer()
        for _ in 0..<count {
            let l = centeredImageLayer(crown, center: .zero)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.14)
            let n = 6, dur = CFTimeInterval(rng.range(2.6, 4.4))
            var places: [NSValue] = [], when: [NSNumber] = [], op: [NSNumber] = [], ot: [NSNumber] = [], sy: [NSNumber] = []
            for k in 0..<n {
                let t = Double(k) / Double(n)
                let p = P(rng.range(0, wu), rng.range(y))
                if k == 0 { l.position = p }
                places.append(NSValue(point: p))
                when.append(NSNumber(value: t))
                // up in a flash, and gone
                for (dt, a, s) in [(0.0, 0.0, 0.25), (0.022, 0.95, 0.8), (0.06, 0.7, 1.05), (0.1, 0.0, 0.7)] {
                    op.append(NSNumber(value: a))
                    sy.append(NSNumber(value: s * Double(size)))
                    ot.append(NSNumber(value: t + dt))
                }
            }
            when.append(1)
            op.append(0); sy.append(0.25); ot.append(1)
            let hop = CAKeyframeAnimation(keyPath: "position")
            hop.values = places
            hop.keyTimes = when
            hop.calculationMode = .discrete
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = op
            fade.keyTimes = ot
            let rise = CAKeyframeAnimation(keyPath: "transform.scale.y")
            rise.values = sy
            rise.keyTimes = ot
            let phase = dur * CFTimeInterval(rng.unit())
            for (key, a) in [("hop", hop), ("fade", fade), ("rise", rise)] {
                a.duration = dur
                a.repeatCount = .infinity
                a.timeOffset = phase
                l.add(a, forKey: key)
            }
            l.opacity = 0
            l.transform = CATransform3DMakeScale(size, size, 1)
            holder.addSublayer(l)
        }
        return holder
    }

    // MARK: - Snow

    private static func snow(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> [CALayer] {
        let w = Env.weather, i = w.intensity
        // 0.5 is the snow of an ordinary snowy evening
        let k = i < 0.5 ? lerp(0.2, 1, i / 0.5) : lerp(1, 1.3, (i - 0.5) / 0.5)
        let d: SnowArt.Depth, cap: CGFloat
        switch depth {
        case .far: d = SnowArt.far; cap = 600
        case .mid: d = SnowArt.mid; cap = 300
        case .near: d = SnowArt.near; cap = 70
        }
        var out = [SnowArt.layer(wu: wu, scale: scale, depth: d.thinned(k).blown(by: w.wind, way: way), cap: Int(cap * max(1, k)), rng: &rng)]
        // the rest of a heavy fall comes in sheets, like rain
        let thick = smooth(0.5, 1, i)
        if thick > 0.02 {
            let slant = way * lerp(0.25, 1.9, smooth(0.15, 1, w.wind)), v = lerp(110, 330, w.wind)
            switch depth {
            case .far:
                out.append(sheet(Sheet(tile: SnowArt.tile(Int(1150 * thick), size: 1.6...3.4, alpha: 0.35...0.8, soft: 0.3, scale: min(scale, 1.3), rng: &rng), speed: v, slant: slant), wu: wu, rng: &rng))
            case .mid:
                out.append(sheet(Sheet(tile: SnowArt.tile(Int(430 * thick), size: 3...6, alpha: 0.4...0.85, soft: 0.5, scale: min(scale, 1.2), rng: &rng), speed: v * 1.5, slant: slant * 1.1, swell: 9), wu: wu, rng: &rng))
            case .near:
                out.append(sheet(Sheet(tile: SnowArt.tile(Int(34 * thick), size: 10...24, alpha: 0.2...0.42, soft: 1, scale: 0.6, rng: &rng), speed: v * 2.4, slant: slant * 1.05), wu: wu, rng: &rng))
            }
        }
        return out
    }

    // MARK: - Fog

    /// Banks of fog sliding along between the buildings and low over the street.
    private static func banks(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> [CALayer] {
        let pale = Light.hazeNear.mix(.white, Env.isNight ? 0.10 : 0.22)
        switch depth {
        case .far:
            return [CloudArt.mist(y: 90, height: 380, thick: 0.85, tint: Light.haze.mix(.white, Env.isNight ? 0.06 : 0.16), speed: 7, wu: wu, scale: scale, rng: &rng)]
        case .mid:
            return [CloudArt.mist(y: 66, height: 190, thick: 0.46, tint: pale, speed: 12, wu: wu, scale: scale, rng: &rng)]
        case .near:
            return [CloudArt.mist(y: -30, height: 170, thick: 0.5, whole: true, tint: pale, speed: 22, wu: wu, scale: scale, rng: &rng)]
        }
    }

    // MARK: - Wind

    private static func blown(_ depth: Dressing.Depth, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> [CALayer] {
        let w = Env.weather, hard = smooth(0.45, 0.9, w.wind)
        var out: [CALayer] = []
        if Env.cover > 0.8 && !Env.raining {                                    // loose snow smoking along the ground
            let c = Light.daylit(0xF4F8FF)
            switch depth {
            case .far:
                if w.precip == .snow { out.append(CloudArt.mist(y: 90, height: 420, thick: 0.75 * hard, tint: Light.hazeNear.mix(.white, 0.25), speed: 150, wu: wu, scale: scale, rng: &rng)) }
            case .mid: out.append(CloudArt.mist(y: 78, height: 70, thick: 0.75 * hard, tint: c, speed: 230, streaky: true, wu: wu, scale: scale, rng: &rng))
            case .near: out.append(CloudArt.mist(y: 30, height: 80, thick: 0.6 * hard, tint: c, speed: 340, streaky: true, wu: wu, scale: scale, rng: &rng))
            }
        }
        if depth == .mid && w.precip != .snow { out += litter(wu: wu, scale: scale, rng: &rng) }
        return out
    }

    /// A page of yesterday's paper, a paper bag and a leaf or two, bowling along the street. Each is out of sight most of the time.
    private static func litter(wu: CGFloat, scale: CGFloat, rng: inout RNG) -> [CALayer] {
        func art(_ kind: Int) -> Bitmap {
            makeBitmap(22, 22, scale: scale, tone: Light.near) { ctx in
                ctx.translateBy(x: 11, y: 11)
                switch kind {
                case 0:                                                         // newspaper
                    let page = [P(-8, -5), P(-1, -6.4), P(7.6, -4.2), P(8.4, 4.6), P(1, 6.4), P(-7, 5.4)]
                    fillPoly(ctx, page, RGBA(0xC8C6BE))
                    fillPoly(ctx, [P(-1, -6.4), P(7.6, -4.2), P(8.4, 4.6), P(1, 6.4)], RGBA(0xA4A4A6))
                    for k in 0..<5 {
                        let y = 3.6 - CGFloat(k) * 1.9
                        strokeLine(ctx, [P(-6.4, y - 0.3), P(-1, y)], RGBA(0x50545E, 0.7), k == 0 ? 1.1 : 0.45)
                        strokeLine(ctx, [P(1.8, y), P(7, y - 0.4)], RGBA(0x50545E, 0.6), 0.45)
                    }
                case 1:                                                         // a paper bag, blown open
                    fillPoly(ctx, [P(-5, -7), P(4.4, -7.4), P(6, 5), P(-4, 6.6)], RGBA(0x9A7246))
                    fillPoly(ctx, [P(4.4, -7.4), P(7.4, -5), P(8.4, 4.4), P(6, 5)], RGBA(0x6E4E30))
                    fillPoly(ctx, [P(-4, 6.6), P(6, 5), P(8.4, 4.4), P(4.6, 7), P(1, 5.9), P(-2, 8)], RGBA(0x3A2818))
                    strokeLine(ctx, [P(-1.4, -6), P(-0.6, 4)], RGBA(0x5C4028, 0.6), 0.5)
                default:
                    let leaf = mapleLeaf(P(0, -5.5), 11)
                    fillPoly(ctx, leaf, kind == 2 ? RGBA(0xA8481E) : RGBA(0x5E7A34))
                    strokeLine(ctx, [P(0, -5.5), P(0, 3)], RGBA(0x2A1810, 0.5), 0.5)
                }
            }
        }
        var out: [CALayer] = []
        for (kind, rest) in [(0, 19.0), (1, 27.0), (2, 13.0), (3, 34.0)] as [(Int, Double)] {
            let l = centeredImageLayer(art(kind), center: P(-60, 60))
            let size: CGFloat = kind < 2 ? rng.range(0.9, 1.1) : rng.range(0.6, 0.8)
            l.transform = CATransform3DMakeScale(size, size, 1)
            // bowls along the ground, is caught by a gust, sails up, and comes down again further on
            let cross = Double((wu + 160) / rng.range(210, 320)), total = cross + rest
            let n = 44
            let hops = rng.range(2.5, 4.5), high = kind < 2 ? rng.range(40, 120) : rng.range(90, 220), ph = rng.range(0, 1)
            var pts: [NSValue] = [], times: [NSNumber] = []
            for k in 0...n {
                let f = CGFloat(k) / CGFloat(n)
                let x = way < 0 ? wu + 80 - f * (wu + 160) : -80 + f * (wu + 160)
                let hop = abs(sin((f * hops + ph) * .pi)), gust = 0.25 + 0.75 * noise1(f * 5 + CGFloat(kind) * 9, 77)
                pts.append(NSValue(point: P(x + 26 * sin(f * 23), 88 + hop * high * gust)))
                times.append(NSNumber(value: Double(f) * cross / total))
            }
            pts.append(pts[n])
            times.append(1)
            let go = CAKeyframeAnimation(keyPath: "position")
            go.values = pts
            go.keyTimes = times
            go.duration = total
            go.repeatCount = .infinity
            go.timeOffset = total * Double(rng.unit())
            l.add(go, forKey: "blow")
            QuackPose.loop(l, "transform.rotation.z", [0, way * 2 * .pi * 0.6, way * 2 * .pi], period: CFTimeInterval(rng.range(1.0, 1.9)), ease: false)
            QuackPose.loop(l, "transform.scale.x", [size, size * 0.25, size * 0.9, size * 0.4, size], period: CFTimeInterval(rng.range(1.1, 1.7)))
            out.append(l)
        }
        return out
    }
}
