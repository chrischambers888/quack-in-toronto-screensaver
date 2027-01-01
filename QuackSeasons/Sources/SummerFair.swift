import AppKit
import QuartzCore
import CoreText

/// The Ex, the fair that ends the summer: the gates, a game or two, a big wheel, a big top, and a wooden roller coaster behind.
/// Laid out in the storefront strip's units, where y = 0 is the sidewalk.
enum SummerFair {

    static let width: CGFloat = 708

    private static func c(_ hex: UInt32, _ a: CGFloat = 1) -> RGBA { SummerArt.c(hex, a) }
    private static var busy: Bool { Env.weather.precip == .none }
    private static var skins: [UInt32] { SummerBeach.skins }

    static func build(_ plan: StreetPlan) {
        let s = plan.scale
        plan.add { r, x in
            var layers = coaster(at: x, scale: s, rng: &r)
            if Light.lamp > 0.25 { layers.append((0, haze().placed(at: P(x - 40, -12)))) }
            layers += gates(at: x, scale: s, rng: &r)
            return StreetPlan.item(layers, x: x, width: 160)
        }
        plan.add { r, x in StreetPlan.item(ducks(at: x, scale: s, rng: &r), x: x, width: 98) }
        plan.add { r, x in StreetPlan.item(striker(at: x, scale: s, rng: &r), x: x, width: 62) }
        plan.add { [unowned plan] r, x in
            let (layers, wheel) = wheel(at: x + 108, scale: s, rng: &r)
            plan.mark(.place("summer-wheel"), x: x + 108, y: 3)
            if let abs = plan.spots.last?.abs {
                wheels.removeAll { $0.plan == nil || $0.hub.superlayer == nil && $0.abs < abs - 4000 }
                wheels.append(Wheel(plan: plan, abs: abs, hub: wheel.hub, cars: wheel.cars))
            }
            return StreetPlan.item(layers, x: x, width: 216)
        }
        plan.add { r, x in StreetPlan.item(bigTop(at: x, scale: s, rng: &r), x: x, width: 126) }
        plan.add { r, x in StreetPlan.item(cart(at: x, scale: s, rng: &r), x: x, width: 46) }
    }

    /// A picture of one pitch, with its lights.
    private static func cell(at x: CGFloat, width: CGFloat, height: CGFloat, scale: CGFloat, rng: inout RNG, pattern: Int = 0,
                             _ draw: (CGContext, FX, inout RNG) -> Void) -> CALayer {
        var r = rng.fork()
        let pad: CGFloat = 14, drop: CGFloat = 7
        let fx = FX()
        fx.offset = P(pad, drop)
        let bmp = makeBitmap(width + 2 * pad, drop + height, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: drop)
            draw(ctx, fx, &r)
        }
        return fx.finish(bmp, scale: scale, rng: &r, pattern: pattern).placed(at: P(x - pad, -drop))
    }

    /// An animation told as what happens when: pairs of a time and a value, over `period` seconds. These all start together at the
    /// beginning of the world, so that things which belong together stay together.
    static func timed(_ l: CALayer, _ keyPath: String, _ keys: [(CFTimeInterval, CGFloat)], period: CFTimeInterval, curves: [CAMediaTimingFunctionName]? = nil) {
        let a = CAKeyframeAnimation(keyPath: keyPath)
        a.values = keys.map { NSNumber(value: Double($0.1)) }
        a.keyTimes = keys.map { NSNumber(value: $0.0 / period) }
        if let curves { a.timingFunctions = curves.map { CAMediaTimingFunction(name: $0) } }
        a.duration = period
        a.beginTime = 0.001
        a.repeatCount = .infinity
        l.add(a, forKey: keyPath)
    }

    /// All those bulbs light up the air, and the ground in front.
    private static func haze() -> CALayer {
        let W = width + 80
        let l = imageLayer(ArtCache.bitmap("summer-haze") {
            makeBitmap(W, 190, scale: 0.5) { ctx in
                for (x, hue, k) in [(CGFloat(110), UInt32(0xFFD28A), CGFloat(0.5)), (246, 0xFFB46A, 0.6), (430, 0xFF9AB0, 0.55), (560, 0xFFC070, 0.5), (668, 0xFFB46A, 0.75)] {
                    drawGlow(ctx, at: P(x, 62), radius: 125, color: RGBA(hue), alpha: k)
                }
            }
        }, origin: .zero)
        l.zPosition = -1
        return l
    }

    private static func pool(_ ctx: CGContext, _ x: CGFloat, _ half: CGFloat, _ hex: UInt32 = 0xFFD28A, _ k: CGFloat = 0.8) {
        drawPool(ctx, at: P(x, 0), rx: half, ry: 7, color: RGBA(hex), alpha: k)
    }

    // MARK: - People

    /// Somebody about `h` high, standing with the feet at `b`. `arms` are where the hands are, in fractions of the height.
    static func person(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, skin: UInt32, top: UInt32, legs: UInt32, hair: UInt32, arms: [CGPoint],
                       stride: CGFloat = 0.07, skirt: Bool = false, hat: UInt32? = nil, long: Bool = false) {
        ctx.setLineCap(.round)
        for s: CGFloat in [-1, 1] {
            strokeLine(ctx, [P(b.x + s * h * 0.05, b.y + h * 0.42), P(b.x + s * h * stride, b.y + h * 0.03)], skirt ? c(skin) : c(legs).scaled(s > 0 ? 0.85 : 1), h * 0.085)
            strokeLine(ctx, [P(b.x + s * h * stride, b.y + h * 0.015), P(b.x + s * h * (stride + 0.03), b.y + h * 0.015)], c(0xF4F4F4), h * 0.05)
        }
        ctx.setLineCap(.butt)
        if long { fillRound(ctx, R(b.x - h * 0.1, b.y + h * 0.66, h * 0.2, h * 0.24), h * 0.07, c(hair)) }
        if skirt { fillPoly(ctx, [P(b.x - h * 0.15, b.y + h * 0.26), P(b.x + h * 0.15, b.y + h * 0.26), P(b.x + h * 0.08, b.y + h * 0.52), P(b.x - h * 0.08, b.y + h * 0.52)], c(legs)) }
        fillRound(ctx, R(b.x - h * 0.115, b.y + h * 0.42, h * 0.23, h * 0.34), h * 0.07, c(top))
        fillRect(ctx, R(b.x + h * 0.055, b.y + h * 0.45, h * 0.06, h * 0.26), RGBA(0x10142A, 0.14))
        ctx.setLineCap(.round)
        for a in arms {
            let sh = P(b.x + (a.x < 0 ? -1 : 1) * h * 0.1, b.y + h * 0.7), hand = P(b.x + a.x * h, b.y + a.y * h)
            let mid = P((sh.x + hand.x) / 2 + (a.x < 0 ? -1 : 1) * h * 0.03, (sh.y + hand.y) / 2 - h * 0.03)
            strokeLine(ctx, [sh, mid, hand], c(skin), h * 0.06)
            strokeLine(ctx, [sh, lerp(sh, mid, 0.7)], c(top), h * 0.08)
        }
        ctx.setLineCap(.butt)
        fillRect(ctx, R(b.x - h * 0.03, b.y + h * 0.74, h * 0.06, h * 0.06), c(skin).scaled(0.9))
        fillCircle(ctx, P(b.x, b.y + h * 0.87), h * 0.1, c(skin))
        ctx.saveGState()
        ctx.clip(to: R(b.x - h * 0.2, b.y + h * 0.885, h * 0.4, h * 0.2))
        fillCircle(ctx, P(b.x, b.y + h * 0.88), h * 0.112, c(hat ?? hair))
        ctx.restoreGState()
        if let hat { fillRect(ctx, R(b.x - h * 0.15, b.y + h * 0.88, h * 0.3, h * 0.03), c(hat).scaled(0.85)) }
    }

    static func floss(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, _ hex: UInt32) {
        strokeLine(ctx, [b, P(b.x, b.y + s * 0.6)], c(0xFFF6E0), s * 0.1)
        for (dx, dy, k) in [(CGFloat(-0.22), CGFloat(0.8), CGFloat(0.28)), (0.22, 0.84, 0.28), (0, 0.72, 0.3), (-0.08, 1.12, 0.3), (0.14, 1.16, 0.24), (0, 1.4, 0.18)] {
            fillCircle(ctx, P(b.x + dx * s, b.y + dy * s), k * s, c(hex))
        }
        fillCircle(ctx, P(b.x - 0.14 * s, b.y + 1.14 * s), 0.13 * s, c(0xFFFFFF, 0.4))
    }

    private static func bunting(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, sag: CGFloat, size: CGFloat, hues: [UInt32] = [0xF0444E, 0xFFD23C, 0x2AA8C8, 0xFFFFFF, 0x3AA868]) {
        let n = max(3, Int(abs(b.x - a.x) / (size * 1.5)))
        var line: [CGPoint] = []
        for i in 0...n {
            let t = CGFloat(i) / CGFloat(n)
            line.append(P(lerp(a.x, b.x, t), lerp(a.y, b.y, t) - sag * 4 * t * (1 - t)))
        }
        strokeLine(ctx, line, c(0xF4F0E4), 0.45)
        for i in 0..<n {
            let p = line[i], q = line[i + 1], m = P((p.x + q.x) / 2, (p.y + q.y) / 2)
            fillPoly(ctx, [P(lerp(p.x, q.x, 0.14), lerp(p.y, q.y, 0.14)), P(lerp(p.x, q.x, 0.86), lerp(p.y, q.y, 0.86)), P(m.x + 0.4, m.y - size)], c(hues[i % hues.count]))
        }
    }

    // MARK: - The roller coaster

    private static func track(_ x: CGFloat) -> CGFloat {
        let t = x / width
        return 62 + 26 * sin(t * 15 + 1.1) * (1 - 0.35 * t) + 9 * sin(t * 33)
    }

    /// Painted wood, all the way along behind everything else, with a train that comes round now and then.
    private static func coaster(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        let from: CGFloat = 56, to = width - 60
        let post = c(0xF4EEE0).mix(Light.haze, 0.22), brace = c(0xB8BCC4).mix(Light.haze, 0.3)
        let fx = FX()
        var r = rng.fork()
        let bmp = makeBitmap(width, 106, scale: scale, tone: Light.near) { ctx in
            var px = from
            while px < to {
                let h = track(px), h2 = track(px + 9)
                var y: CGFloat = 0
                while y < min(h, h2) - 8 {
                    strokeLine(ctx, [P(px, y), P(px + 9, y + 11)], brace, 0.4)
                    strokeLine(ctx, [P(px + 9, y), P(px, y + 11)], brace, 0.4)
                    strokeLine(ctx, [P(px, y + 11), P(px + 9, y + 11)], brace, 0.55)
                    y += 11
                }
                fillRect(ctx, R(px - 0.5, 0, 1, h), post)
                px += 9
            }
            var rail: [CGPoint] = []
            px = from
            while px <= to { rail.append(P(px, track(px))); px += 2 }
            ctx.setLineJoin(.round)
            strokeLine(ctx, rail.map { P($0.x, $0.y - 1.6) }, post, 2)
            strokeLine(ctx, rail, c(0xE0404A).mix(Light.haze, 0.15), 1.1)
            strokeLine(ctx, rail.map { P($0.x, $0.y + 3.4) }, post, 0.4)
            px = from + 4
            while px < to { fx.bulb(P(px, track(px) + 3.4), px.truncatingRemainder(dividingBy: 24) < 12 ? RGBA(0xFFE2A0) : RGBA(0xFF8A6A), rad: 0.85); px += 12 }
        }
        var out: Placed = [(0, fx.finish(bmp, scale: scale, rng: &r, pattern: 0).placed(at: P(x, 0)))]

        // the train: along the whole track in nine seconds, slow over the tops, then out of sight behind the tent for a while
        let car = SummerArt.cached("coastercar", scale) {
            makeBitmap(17, 16, scale: scale, tone: Light.near) { ctx in
                for i in 0..<2 {
                    let p = P(5.4 + CGFloat(i) * 6, 6)
                    strokeLine(ctx, [P(p.x - 0.8, p.y + 1), P(p.x - 2.2, p.y + 7.4)], c(skins[i]), 1)             // hands up
                    strokeLine(ctx, [P(p.x + 0.8, p.y + 1), P(p.x - 0.4, p.y + 7.8)], c(skins[i]), 1)
                    fillRound(ctx, R(p.x - 1.6, p.y - 2, 3.2, 4.4), 1, c([0xFFD23C, 0x3AC0B8][i]))
                    fillCircle(ctx, P(p.x, p.y + 3.6), 1.6, c(skins[i]))
                    fillEllipse(ctx, R(p.x - 1.8, p.y + 3.8, 3.3, 1.9), c([0x2A1A12, 0x9A5A2A][i]))
                }
                fillPoly(ctx, [P(1, 2), P(15, 2), P(16.4, 7.2), P(14, 6), P(2, 6), P(0.6, 7.6)], c(0xE0303A))
                fillRect(ctx, R(1.4, 3.6, 13.8, 1), c(0xFFD23C))
                for wx: CGFloat in [3.6, 12.4] { fillCircle(ctx, P(wx, 1.6), 1.4, c(0x2A2E38)) }
            }
        }
        let period: CFTimeInterval = 21, run: CFTimeInterval = 11
        let holder = plainLayer().placed(at: P(x, 0))
        var xs: [CGFloat] = [], clock: [CGFloat] = [0], px = from + 6
        while px <= to - 6 {
            xs.append(px)
            if xs.count > 1 { clock.append(clock[clock.count - 1] + 1 / (26 + 1.15 * max(0, 96 - track(px)))) }
            px += 6
        }
        guard let whole = clock.last, whole > 0 else { return out }
        for i in 0..<3 {
            let l = imageLayer(car, origin: .zero)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.02)
            l.opacity = 0
            let start = 0.5 + CFTimeInterval(i) * 0.27
            let times = [0] + clock.map { NSNumber(value: (start + run * CFTimeInterval($0 / whole)) / period) } + [1]
            func key(_ path: String, _ v: [CGFloat]) -> CAKeyframeAnimation {
                let a = CAKeyframeAnimation(keyPath: path)
                a.values = ([v[0]] + v + [v[v.count - 1]]).map { NSNumber(value: Double($0)) }
                a.keyTimes = times
                return a
            }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0, 1, 1, 0, 0]
            fade.keyTimes = [0, NSNumber(value: start / period), NSNumber(value: (start + 0.3) / period), NSNumber(value: (start + run - 0.3) / period), NSNumber(value: (start + run) / period), 1]
            let g = CAAnimationGroup()
            g.animations = [key("position.x", xs), key("position.y", xs.map { track($0) + 0.4 }), key("transform.rotation.z", xs.map { atan2(track($0 + 2) - track($0 - 2), 4) }), fade]
            g.duration = period
            g.beginTime = 0.001
            g.repeatCount = .infinity
            l.add(g, forKey: "run")
            holder.addSublayer(l)
        }
        out.append((0, holder))
        return out
    }

    // MARK: - The gates

    /// The gates at the east end of the grounds: a great arch with an angel on it and a row of columns to either side.
    private static func gates(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        let l = cell(at: x, width: 160, height: 132, scale: scale, rng: &rng) { ctx, fx, r in
            let stone = c(0xEADFC8), pale = c(0xFAF2E0), shade = c(0xB8A98C), deep = c(0x6E6450), cx: CGFloat = 78
            fillRect(ctx, R(4, -3, 148, 5), shade)
            pool(ctx, cx, 76)
            for s: CGFloat in [-1, 1] {
                let inner = cx + s * 19, outer = cx + s * 60
                let a = min(inner, outer), b = max(inner, outer)
                fillRect(ctx, R(a, 30, b - a, 8), stone)                     // what the columns carry
                fillRect(ctx, R(a, 36.6, b - a, 1.6), pale)
                fillRect(ctx, R(a, 30, b - a, 1), shade)
                for i in 0..<6 {
                    let px = a + 3.6 + CGFloat(i) * (b - a - 7.2) / 5
                    fillRect(ctx, R(px - 1.9, 2, 3.8, 28), stone)
                    fillRect(ctx, R(px - 1.9, 2, 1.2, 28), pale)
                    fillRect(ctx, R(px + 0.9, 2, 1, 28), shade)
                    fillRect(ctx, R(px - 2.6, 28.4, 5.2, 1.8), pale)
                    fillRect(ctx, R(px - 2.6, 2, 5.2, 1.6), shade)
                    strokeLine(ctx, [P(px, 38), P(px, 54)], c(0xD8DCE4), 0.55)     // a flag for each
                    let hue = c([0xE0303A, 0xFFFFFF, 0x2A78C8, 0xFFC93C, 0x2E9A5A, 0xE0303A][i])
                    fillPoly(ctx, [P(px + 0.3, 53.6), P(px + 7, 52.2 + CGFloat(i % 2)), P(px + 6.6, 47.6 + CGFloat(i % 2)), P(px + 0.3, 48.8)], hue)
                    fillPoly(ctx, [P(px + 4.4, 52.8 + CGFloat(i % 2) * 0.6), P(px + 7, 52.2 + CGFloat(i % 2)), P(px + 6.6, 47.6 + CGFloat(i % 2)), P(px + 4.2, 48.2 + CGFloat(i % 2) * 0.6)], RGBA(0x10142A, 0.14))
                    drawGlow(ctx, at: P(px, 6), radius: 9, color: RGBA(0xFFD890), alpha: 0.55)
                }
                let end = R(cx + s * 67 - 8, 0, 16, 44)                       // a small arch at the far end
                fillRect(ctx, end, stone)
                fillRect(ctx, R(end.minX, end.minY, 3, 44), pale)
                fillRect(ctx, R(end.maxX - 4, end.minY, 4, 44), shade)
                fillRect(ctx, R(end.minX - 1.4, 42, 18.8, 3), pale)
                ctx.setFillColor(deep.cg)
                ctx.addPath(CGPath(roundedRect: R(end.midX - 3.8, -8, 7.6, 32), cornerWidth: 3.8, cornerHeight: 3.8, transform: nil))
                ctx.saveGState()
                ctx.clip(to: R(end.minX, 0, 16, 44))
                ctx.fillPath()
                ctx.restoreGState()
            }
            // the great arch: the way through it is open to the sky
            ctx.beginPath()
            ctx.addRect(R(cx - 20, 0, 40, 66))
            ctx.move(to: P(cx - 9.6, -1))
            ctx.addLine(to: P(cx - 9.6, 30))
            ctx.addArc(center: P(cx, 30), radius: 9.6, startAngle: .pi, endAngle: 0, clockwise: true)
            ctx.addLine(to: P(cx + 9.6, -1))
            ctx.closePath()
            ctx.setFillColor(stone.cg)
            ctx.fillPath(using: .evenOdd)
            fillRect(ctx, R(cx - 20, 0, 3.4, 62), pale)
            fillRect(ctx, R(cx + 15.6, 0, 4.4, 62), shade)
            ctx.beginPath()
            ctx.addArc(center: P(cx, 30), radius: 10.8, startAngle: 0, endAngle: .pi, clockwise: false)
            ctx.setStrokeColor(pale.cg)
            ctx.setLineWidth(1.8)
            ctx.strokePath()
            fillRect(ctx, R(cx - 22, 61, 44, 4.6), pale)
            fillRect(ctx, R(cx - 22, 61, 44, 1), shade)
            fillRect(ctx, R(cx - 15, 65.6, 30, 6), stone)
            fillRect(ctx, R(cx - 9, 71.6, 18, 5), pale)
            // the angel, holding up a lamp and a wreath
            let w = P(cx, 76.6)
            for s: CGFloat in [-1, 1] {
                ctx.addPath(QuackArt.smooth([P(w.x + s * 1, w.y + 9), P(w.x + s * 6, w.y + 18), P(w.x + s * 13, w.y + 22), P(w.x + s * 11.6, w.y + 14), P(w.x + s * 8, w.y + 7.6), P(w.x + s * 2, w.y + 5)]))
                ctx.setFillColor((s < 0 ? pale : stone).cg)
                ctx.fillPath()
                for k in 0..<3 { strokeLine(ctx, [P(w.x + s * (3.4 + CGFloat(k) * 1.4), w.y + 8.6 + CGFloat(k) * 0.8), P(w.x + s * (7 + CGFloat(k) * 2), w.y + 16.4 + CGFloat(k))], shade, 0.35) }
            }
            fillPoly(ctx, [P(w.x - 4, w.y), P(w.x + 4, w.y), P(w.x + 1.8, w.y + 11.6), P(w.x - 1.8, w.y + 11.6)], pale)
            fillPoly(ctx, [P(w.x + 1, w.y), P(w.x + 4, w.y), P(w.x + 1.8, w.y + 11.6), P(w.x + 0.6, w.y + 11.6)], shade)
            fillCircle(ctx, P(w.x, w.y + 13.4), 1.7, pale)
            strokeLine(ctx, [P(w.x + 1, w.y + 11), P(w.x + 3.6, w.y + 19.6)], pale, 1)
            strokeLine(ctx, [P(w.x - 1, w.y + 11), P(w.x - 4.4, w.y + 13.4)], pale, 1)
            drawGlow(ctx, at: P(w.x + 3.8, w.y + 20.6), radius: 9, color: RGBA(0xFFE08A), alpha: 1)
            fillCircle(ctx, P(w.x + 3.8, w.y + 20.6), 1.2, RGBA(0xFFF0B0))
            // the name, in lights
            fillRound(ctx, R(cx - 17.6, 43.4, 35.2, 15.6), 2, c(0xB8202C))
            fillRound(ctx, R(cx - 16.4, 44.6, 32.8, 13.2), 1.4, c(0xD8303A))
            drawLitLabel(ctx, "THE EX", font: fittedFont("Rockwell-ExtraBold", "THE EX", maxWidth: 28, maxSize: 11), center: P(cx, 51.2), color: RGBA(0xFFF2C0), blur: 3)
            for i in 0..<9 { for y: CGFloat in [44, 58.4] { fx.bulb(P(cx - 16 + CGFloat(i) * 4, y), RGBA(0xFFE2A0), rad: 0.9) } }
            for y: CGFloat in [47.6, 51.2, 54.8] { for s: CGFloat in [-1, 1] { fx.bulb(P(cx + s * 17, y), RGBA(0xFFE2A0), rad: 0.9) } }
            drawGlow(ctx, at: P(cx, 24), radius: 30, color: RGBA(0xFFD890), alpha: 0.35)
            bunting(ctx, P(cx + 74, 40), P(171, 47), sag: 2, size: 4.6)
            if busy {
                person(ctx, P(32, -2), 29, skin: skins[2], top: 0x3A8AD8, legs: 0x2A3A5A, hair: 0x181010, arms: [P(-0.2, 0.44), P(0.16, 0.5)], hat: 0xFFFFFF)
                SummerBeach.child(ctx, P(42, -2), 18, skin: skins[2], suit: 0xFFC93C, hair: 0x181010, arms: [P(-0.3, 0.72), P(0.3, 0.9)])
                floss(ctx, P(47.4, 13), 7, 0xFF9AC8)
                person(ctx, P(122, -1), 28, skin: skins[0], top: 0xF06A8A, legs: 0xFFFFFF, hair: 0xC88A3A, arms: [P(-0.2, 0.44), P(0.2, 0.44)], skirt: true, long: true)
                person(ctx, P(132, -2), 30, skin: skins[1], top: 0x2E9A6A, legs: 0xC8A878, hair: 0x2A1A12, arms: [P(-0.18, 0.46), P(0.2, 0.44)])
            }
        }
        return [(1, l)]
    }

    // MARK: - Games

    private static func striped(_ ctx: CGContext, _ rc: CGRect, _ a: RGBA, _ b: RGBA, n: Int, lap: CGFloat) {
        let w = rc.width / CGFloat(n)
        for i in 0..<n {
            let x = rc.minX + CGFloat(i) * w, hue = i % 2 == 0 ? a : b
            fillRect(ctx, R(x, rc.minY, w + 0.05, rc.height), hue)
            fillEllipse(ctx, R(x, rc.minY - lap, w, lap * 2), hue.scaled(0.9))
        }
        hGradient(ctx, rc, [(0, RGBA(0xFFFFFF, 0.14)), (0.4, RGBA(0xFFFFFF, 0)), (1, RGBA(0x0A1030, 0.2))])
    }

    /// Hook a duck: a stall of plush toys, and rubber ducks going by in a trough.
    private static func ducks(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        let back = cell(at: x, width: 98, height: 82, scale: scale, rng: &rng) { ctx, fx, r in
            pool(ctx, 48, 60)
            fillRect(ctx, R(6, 0, 84, 50), c(0x24607E))
            vGradient(ctx, R(9, 14, 78, 38), [(0, RGBA(0xFFF0C0).mix(c(0xFFE8B8), 1 - Light.lamp)), (1, c(0xF8B860))])
            for i in 0..<13 { fillRect(ctx, R(9 + CGFloat(i) * 6, 14, 3, 38), c(0xFF8A4A, 0.16)) }
            // what there is to win
            for i in 0..<4 { ShopArt.teddy(ctx, P(17 + CGFloat(i) * 8.4, 33), 5.4) }
            for i in 0..<4 { SummerShops.rubberDuck(ctx, P(54 + CGFloat(i) * 9, 33.4), 5) }
            fillRect(ctx, R(9, 32, 78, 1.2), c(0x8A4A22))
            for i in 0..<5 { SummerArt.beachBall(ctx, P(16 + CGFloat(i) * 7.6, 26), 3.2, daylit: false) }
            for i in 0..<4 { SummerShops.pinwheel(ctx, P(56 + CGFloat(i) * 8.6, 26.4), 3.6, turn: CGFloat(i) * 0.3) }
            if busy { person(ctx, P(29, 2), 29, skin: skins[3], top: 0xF0444E, legs: 0x222222, hair: 0x140E0C, arms: [P(-0.3, 0.56), P(0.34, 0.86)], hat: 0xFFF2DC) }
            drawGlow(ctx, at: P(48, 32), radius: 48, color: RGBA(0xFFE2A0), alpha: 0.25)
            _ = r.next()
            fillRect(ctx, R(7, 12.6, 82, 2), c(0x2AA0C8))                     // water
        }
        let front = cell(at: x, width: 98, height: 82, scale: scale, rng: &rng) { ctx, fx, r in
            fillRect(ctx, R(4, -4, 88, 17.4), c(0x1E88B0))                     // the trough
            fillRect(ctx, R(4, 11.6, 88, 2), c(0xF4F8FA))
            for i in 0..<11 { fillEllipse(ctx, R(4.6 + CGFloat(i) * 8, 2, 8, 5), c(0x8AD8F0, 0.6)) }
            fillRect(ctx, R(4, -4, 88, 4.6), c(0x16688A))
            drawLabel(ctx, "3 TRIES $2", font: makeFont("AvenirNextCondensed-Heavy", 4), center: P(48, 8.6), color: c(0xFFFFFF))
            for px: CGFloat in [4, 88] {
                fillRect(ctx, R(px, 0, 4, 60), c(0xF8F4EC))
                for k in 0..<8 { fillPoly(ctx, [P(px, CGFloat(k) * 7.4), P(px + 4, CGFloat(k) * 7.4 + 3), P(px + 4, CGFloat(k) * 7.4 + 6), P(px, CGFloat(k) * 7.4 + 3)], c(0xE8404E)) }
            }
            striped(ctx, R(0, 49, 96, 12), c(0xE8404E), c(0xFFF8EC), n: 12, lap: 2.4)
            fillRound(ctx, R(10, 60, 76, 14), 2.4, c(0x1E4E8A))
            fillRound(ctx, R(11.2, 61.2, 73.6, 11.6), 1.8, c(0x2A6AB8))
            drawLitLabel(ctx, "HOOK-A-DUCK", font: fittedFont("Rockwell-ExtraBold", "HOOK-A-DUCK", maxWidth: 62, maxSize: 9), center: P(48, 67), color: RGBA(0xFFE680), blur: 3)
            for i in 0..<16 { for y: CGFloat in [60.6, 73.4] { fx.bulb(P(12 + CGFloat(i) * 4.8, y), i % 2 == 0 ? RGBA(0xFFE2A0) : RGBA(0xFF8A7A), rad: 0.85) } }
            if busy {                                                          // somebody having a go
                person(ctx, P(68, -4), 27, skin: skins[4], top: 0x8A5AC8, legs: 0x3A5A8A, hair: 0x7A3A1A, arms: [P(-0.34, 0.7), P(-0.24, 0.62)], long: true)
                strokeLine(ctx, [P(59, 14.6), P(40, 22)], c(0xC89A60), 0.6)
                strokeLine(ctx, [P(40, 22), P(39.6, 17.4)], c(0xFFFFFF), 0.3)
            }
            bunting(ctx, P(96, 58), P(112, 62), sag: 1, size: 4)
            _ = r.next()
        }
        let bird = SummerArt.cached("troughduck", scale) { makeBitmap(13, 10, scale: scale, tone: Light.near) { ctx in SummerShops.rubberDuck(ctx, P(5.6, 0.6), 5.4) } }
        let stream = plainLayer().placed(at: P(x, 12.6))
        let n = 6, period: CFTimeInterval = 17
        for i in 0..<n {
            let l = imageLayer(bird, origin: P(4, 0)), k = CGFloat(i) / CGFloat(n)
            QuackPose.loop(l, "transform.translation.x", [0, 76], period: period, phase: k, ease: false)
            Anim.keyframes(l, values: [0, 1, 1, 0], keyTimes: [0, 0.05, 0.95, 1], duration: period, phase: k)
            QuackPose.loop(l, "transform.rotation.z", [-0.1, 0.1, -0.1], period: 1.9, phase: k * 2.3)
            stream.addSublayer(l)
        }
        return [(1, back), (1, stream), (1, front)]
    }

    /// Test your quack: a hammer, a puck and a bell. Two feeble blows, and a good one.
    private static func striker(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        let tx: CGFloat = 44, top: CGFloat = 103
        let base = cell(at: x, width: 62, height: 124, scale: scale, rng: &rng) { ctx, fx, r in
            pool(ctx, 34, 36, 0xFFB0C0)
            fillRect(ctx, R(tx - 8, -2, 16, 5), c(0x7A3A1E))
            fillRound(ctx, R(tx - 6.4, 0, 12.8, top + 4), 1.6, c(0xB8202C))
            fillRound(ctx, R(tx - 5, 2, 10, top), 1, c(0xFFF4DC))
            let bands: [(UInt32, String)] = [(0x8AC8E8, "EGG"), (0x6AC88A, "CHICK"), (0xFFD23C, "DUCK"), (0xFF9A3C, "GOOSE"), (0xF0444E, "SWAN")]
            for (i, b) in bands.enumerated() {
                let rc = R(tx - 5, 12 + CGFloat(i) * 18, 10, 17.4)
                fillRect(ctx, rc, c(b.0))
                drawLabel(ctx, b.1, font: fittedFont("AvenirNextCondensed-Heavy", b.1, maxWidth: 8.6, maxSize: 4), center: P(tx, rc.midY), color: c(0x2A1A1E))
            }
            fillRect(ctx, R(tx - 0.5, 6, 1, top - 6), c(0x3A2A2A, 0.6))
            fillPoly(ctx, starPoints(P(tx, top + 9), 9, 4.2), c(0xFFC93C))
            fillCircle(ctx, P(tx, top + 9), 4, c(0xE8ECF0))                     // the bell
            fillCircle(ctx, P(tx - 1.2, top + 10.2), 1.3, c(0xFFFFFF))
            for i in 0..<13 { for s: CGFloat in [-1, 1] { fx.bulb(P(tx + s * 6, 6 + CGFloat(i) * 8), i % 2 == 0 ? RGBA(0xFFE2A0) : RGBA(0xFF8AC8), rad: 0.95) } }
            fillRound(ctx, R(11, -3, 15, 6.4), 1.4, c(0x6A4A2A))                 // what you hit
            fillEllipse(ctx, R(11.6, 2, 13.8, 2.8), c(0xFFC93C))
            fillRect(ctx, R(25, -1, 12, 1.6), c(0x3A3A44))
            _ = r.next()
        }
        var out: Placed = [(1, base)]
        let puck = SummerArt.cached("puck", scale) {
            makeBitmap(11, 5, scale: scale, tone: Light.near) { ctx in
                fillRound(ctx, R(0.5, 0.5, 10, 4), 1.2, c(0x1E2430))
                fillRect(ctx, R(0.5, 2.6, 10, 0.9), c(0xFFFFFF, 0.5))
            }
        }
        let period: CFTimeInterval = 11, blows: [(CFTimeInterval, CGFloat)] = [(1.6, 0.34), (4.9, 0.62), (8.2, 1)]
        let p = imageLayer(puck, origin: P(x + tx - 5.5, 6))
        var rise: [(CFTimeInterval, CGFloat)] = [(0, 0)], curves: [CAMediaTimingFunctionName] = []
        for (t, k) in blows {
            let up = 0.24 + 0.3 * CFTimeInterval(k)
            rise += [(t, 0), (t + up, (top - 9) * k), (t + up + 0.75, 0)]
            curves += [.linear, .easeOut, .easeIn]
        }
        rise.append((period, 0))
        curves.append(.linear)
        timed(p, "transform.translation.y", rise, period: period, curves: curves)
        out.append((1, p))

        let flash = SummerArt.cached("ding", scale) {
            makeBitmap(44, 44, scale: scale) { ctx in
                drawGlow(ctx, at: P(22, 22), radius: 21, color: RGBA(0xFFE68A), alpha: 0.9, lamp: false)
                for i in 0..<10 {
                    let a = CGFloat(i) / 10 * 2 * .pi + 0.2
                    strokeLine(ctx, [P(22 + cos(a) * 11, 22 + sin(a) * 11), P(22 + cos(a) * 18, 22 + sin(a) * 18)], RGBA(0xFFF0A0), 1.5)
                }
            }
        }
        let f = centeredImageLayer(flash, center: P(x + tx, top + 9))
        f.opacity = 0
        let hit = blows[2].0 + 0.54
        timed(f, "opacity", [(0, 0), (hit, 0), (hit + 0.05, 1), (hit + 0.5, 0.9), (hit + 1, 0), (period, 0)], period: period)
        timed(f, "transform.scale", [(0, 0.5), (hit, 0.5), (hit + 0.3, 1.1), (hit + 1, 1.25), (period, 1.25)], period: period)
        out.append((1, f))
        guard busy else { return out }

        // the strong man, whose arms and hammer are a picture of their own, hinged at his shoulder
        let man = SummerArt.cached("strongman", scale) {
            makeBitmap(24, 36, scale: scale, tone: Light.near) { ctx in
                let b = P(11, 1)
                ctx.setLineCap(.round)
                for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * 1.8, b.y + 13), P(b.x + s * 4, b.y + 1)], c(0x24407E), 3.8) }
                ctx.setLineCap(.butt)
                fillRound(ctx, R(b.x - 5, b.y + 11.4, 10, 12.4), 3.4, c(0xFFFFFF))
                for k in 0..<4 { fillRect(ctx, R(b.x - 5, b.y + 13 + CGFloat(k) * 2.7, 10, 1.3), c(0xE0303A)) }
                fillRect(ctx, R(b.x - 4.6, b.y + 11, 9.2, 1.9), c(0x2A1A12))
                fillCircle(ctx, P(b.x, b.y + 27.4), 3.3, c(skins[4]))
                fillRound(ctx, R(b.x - 3.1, b.y + 29, 6.2, 2.2), 1, c(0x2A1A12))
                ctx.beginPath()                                                // the moustache
                ctx.move(to: P(b.x - 3.4, b.y + 27.4))
                ctx.addQuadCurve(to: P(b.x + 0.6, b.y + 26.4), control: P(b.x - 1.4, b.y + 24.6))
                ctx.addQuadCurve(to: P(b.x + 4.6, b.y + 27.4), control: P(b.x + 2.6, b.y + 24.6))
                ctx.setStrokeColor(c(0x2A1A12).cg)
                ctx.setLineWidth(1)
                ctx.strokePath()
                fillCircle(ctx, P(b.x + 1.6, b.y + 28), 0.45, c(0x1A1210))
            }
        }
        let hammer = SummerArt.cached("hammer", scale) {
            makeBitmap(32, 16, scale: scale, tone: Light.near) { ctx in
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(4, 8), P(13, 7.6)], c(skins[4]), 3.4)
                ctx.setLineCap(.butt)
                strokeLine(ctx, [P(10, 7.8), P(28, 7.8)], c(0xB88A54), 1.2)
                fillRound(ctx, R(24.4, 1.6, 6.4, 12.6), 1.2, c(0x8A5A32))
                fillRect(ctx, R(24.4, 3, 6.4, 1.2), c(0x3A3A44))
                fillRect(ctx, R(24.4, 11.6, 6.4, 1.2), c(0x3A3A44))
            }
        }
        // he stands to the left and swings to the right
        let stand = plainLayer().placed(at: P(x - 4, -3))
        stand.addSublayer(imageLayer(man, origin: P(-11, -1)))
        let h = imageLayer(hammer, origin: .zero)
        h.anchorPoint = CGPoint(x: 4 / 32, y: 0.5)
        h.position = P(1, 21)
        var swing: [(CFTimeInterval, CGFloat)] = [(0, -0.9)]
        for (t, _) in blows { swing += [(t - 1.2, -0.9), (t - 0.5, 2.1), (t - 0.2, 2.2), (t, -0.62), (t + 0.5, -0.66)] }
        swing.append((period, -0.9))
        timed(h, "transform.rotation.z", swing, period: period)
        stand.addSublayer(h)
        out.append((1, stand))
        return out
    }

    // MARK: - The wheel

    struct Wheel {
        weak var plan: StreetPlan?
        let abs: CGFloat
        let hub: CALayer
        let cars: [CALayer]
    }
    /// The wheels there are, so that Quack can have a ride.
    static var wheels: [Wheel] = []

    static let turn: CFTimeInterval = 21, seats = 12
    private static let radius: CGFloat = 92, axle: CGFloat = 126

    /// How high the pins that the cars hang from get.
    static var topY: CGFloat { axle + radius }

    /// Turns whoever is in it out of a car.
    static func empty(_ car: CALayer, scale: CGFloat) {
        guard let i = wheels.compactMap({ $0.cars.firstIndex(of: car) }).last else { return }
        car.sublayers?.last?.contents = gondola(i % 4, riders: false, scale: scale).image
    }

    /// The angle car `i` is at, counted from straight down, at time `t`; the wheel goes round clockwise, so cars go up on the left.
    static func carAngle(_ i: Int, at t: CFTimeInterval) -> CGFloat {
        let k = CGFloat((t - 0.001) / turn) + CGFloat(i) / CGFloat(seats)
        return (k - k.rounded(.down)) * 2 * .pi
    }

    private static func spin(_ l: CALayer, _ way: CGFloat) {
        let a = CABasicAnimation(keyPath: "transform.rotation.z")
        a.fromValue = NSNumber(value: 0.0)
        a.toValue = NSNumber(value: Double(way) * 2 * .pi)
        a.duration = turn
        a.beginTime = 0.001
        a.repeatCount = .infinity
        l.add(a, forKey: "turn")
    }

    private static func wheel(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> (Placed, (hub: CALayer, cars: [CALayer])) {
        var r = rng.fork()
        let Rr = radius, W = 2 * Rr + 16
        // the frame, and the lights on it, which are only split into three to chase each other
        let fx = FX()
        fx.offset = P(W / 2, W / 2)
        let frame = makeBitmap(W, W, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: W / 2, y: W / 2)
            let steel = c(0xF6F8FC), shade = c(0xA8B4C8)
            for i in 0..<seats * 2 {
                let a = CGFloat(i) / CGFloat(seats * 2) * 2 * .pi, b = a + .pi / CGFloat(seats), major = i % 2 == 0
                strokeLine(ctx, [P(cos(a) * 9, sin(a) * 9), P(cos(a) * Rr, sin(a) * Rr)], major ? steel : shade, major ? 1.5 : 0.6)
                strokeLine(ctx, [P(cos(a) * (Rr - 8), sin(a) * (Rr - 8)), P(cos(b) * Rr, sin(b) * Rr)], shade, 0.6)
                strokeLine(ctx, [P(cos(a) * Rr, sin(a) * Rr), P(cos(b) * (Rr - 8), sin(b) * (Rr - 8))], shade, 0.6)
            }
            for (rr, w) in [(Rr, CGFloat(1.9)), (Rr - 8, 1.3), (Rr * 0.52, 0.9)] {
                ctx.setStrokeColor(steel.cg)
                ctx.setLineWidth(w)
                ctx.strokeEllipse(in: R(-rr, -rr, 2 * rr, 2 * rr))
            }
            for i in 0..<seats {                                             // a pennant of colour at the root of each spoke
                let a = (CGFloat(i) + 0.5) / CGFloat(seats) * 2 * .pi, b = CGFloat.pi / CGFloat(seats) * 0.86
                fillPoly(ctx, [P(cos(a - b) * 12, sin(a - b) * 12), P(cos(a) * Rr * 0.5, sin(a) * Rr * 0.5), P(cos(a + b) * 12, sin(a + b) * 12)],
                         c([0xFF5A6A, 0xFFC93C, 0x2AB8C8][i % 3], 0.85))
            }
            for i in 0..<72 {
                let a = CGFloat(i) / 72 * 2 * .pi
                fillCircle(ctx, P(cos(a) * Rr, sin(a) * Rr), 1, c(0xFFF6D8))
                fx.bulb(P(cos(a) * Rr, sin(a) * Rr), [RGBA(0xFFE2A0), RGBA(0xFF7A8A), RGBA(0x5AE0F0)][i % 3], rad: 1.5)
            }
        }
        let hub = fx.finish(frame, scale: scale, rng: &r, pattern: 0)
        hub.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        hub.position = P(x, axle)
        // the spokes light up in two sets of colours, one melting into the other
        if Light.lamp > 0.25 {
            let looks: [[UInt32]] = [[0xFF4A6A, 0xFFB43C], [0x2AD8E8, 0xB06AFF], [0xFFF0C0, 0xFF8AC0]]
            let sets: [CALayer] = looks.enumerated().map { k, pair in
                let b = SummerArt.cached("spokes\(k)", scale) {
                    makeBitmap(W, W, scale: min(scale, 2)) { ctx in
                        ctx.translateBy(x: W / 2, y: W / 2)
                        ctx.setBlendMode(.plusLighter)
                        for i in 0..<seats {
                            let a = CGFloat(i) / CGFloat(seats) * 2 * .pi, hue = RGBA(pair[i % 2])
                            strokeLine(ctx, [P(cos(a) * 12, sin(a) * 12), P(cos(a) * (Rr - 9), sin(a) * (Rr - 9))], hue.with(0.22 * Light.lamp), 7)
                            var d: CGFloat = 14
                            while d < Rr - 10 {
                                fillCircle(ctx, P(cos(a) * d, sin(a) * d), 1.9, hue.with(0.4 * Light.lamp))
                                fillCircle(ctx, P(cos(a) * d, sin(a) * d), 1.1, hue.mix(.white, 0.5).with(Light.lamp))
                                d += 5
                            }
                        }
                    }
                }
                let l = centeredImageLayer(b, center: P(W / 2, W / 2))
                hub.addSublayer(l)
                return l
            }
            cycleFade(sets, hold: 4.5, fade: 1.6, phase: r.unit())
        }
        spin(hub, -1)

        var cars: [CALayer] = []
        for i in 0..<seats {
            let a = -CGFloat.pi / 2 - CGFloat(i) / CGFloat(seats) * 2 * .pi
            let hang = plainLayer().placed(at: P(W / 2 + cos(a) * Rr, W / 2 + sin(a) * Rr))
            let look = i % 4, riders = busy && hash01(i, r.next()) < 0.66
            hang.addSublayer(imageLayer(gondola(look, riders: riders, scale: scale), origin: P(-13, -29.5)))
            spin(hang, 1)
            hub.addSublayer(hang)
            cars.append(hang)
        }

        let back = SummerArt.cached("wheelback", scale) {
            makeBitmap(124, axle + 6, scale: scale, tone: Light.near) { ctx in
                for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(62 + s * 44, 0), P(62, axle)], c(0x8A98B4), 3) }
                strokeLine(ctx, [P(62 - 24, axle * 0.45), P(62 + 24, axle * 0.45)], c(0x8A98B4), 1.6)
            }
        }
        let front = cell(at: x - 108, width: 216, height: 150, scale: scale, rng: &rng, pattern: 1) { ctx, fx, r in
            let m: CGFloat = 108
            pool(ctx, 62, 62)
            pool(ctx, 160, 62)
            for s: CGFloat in [-1, 1] {
                strokeLine(ctx, [P(m + s * 56, 0), P(m, axle)], c(0xF6F8FC), 3.6)
                strokeLine(ctx, [P(m + s * 56 + 1, 0), P(m + 1, axle)], c(0xA8B4C8), 1)
                fillRect(ctx, R(m + s * 56 - 5, -3, 10, 5), c(0x6A7690))
                for k in 1..<10 { fx.bulb(P(m + s * 56 * (1 - CGFloat(k) / 10), axle * CGFloat(k) / 10), RGBA(0xFFE2A0), rad: 1.05) }
            }
            fillCircle(ctx, P(m, axle), 13, c(0xE0303A))
            fillCircle(ctx, P(m, axle), 11, c(0xFFF4DC))
            SummerShops.rubberDuck(ctx, P(m - 1.6, axle - 6.4), 8.4)
            for i in 0..<12 { fx.bulb(P(m + cos(CGFloat(i) / 6 * .pi) * 12, axle + sin(CGFloat(i) / 6 * .pi) * 12), RGBA(0xFFE2A0), rad: 0.95) }
            // the platform, and the steps up to it
            fillRect(ctx, R(m - 34, -4, 68, 7), c(0x9A6A3E))
            fillRect(ctx, R(m - 34, 1.6, 68, 1.6), c(0xC89A62))
            for i in 0..<14 { fillRect(ctx, R(m - 34 + CGFloat(i) * 5, -4, 0.5, 5.6), c(0x5A3A20, 0.8)) }
            fillRect(ctx, R(m - 42, -4, 8, 4), c(0x7A5230))
            fillRect(ctx, R(m + 34, -4, 8, 4), c(0x7A5230))
            for s: CGFloat in [-1, 1] { for k in 0..<3 { fillRect(ctx, R(m + s * (22 + CGFloat(k) * 5) - 0.5, 3, 1, 10), c(0xE0303A)) }
                strokeLine(ctx, [P(m + s * 21.6, 12.6), P(m + s * 33, 12.6)], c(0xE0303A), 1.1) }
            // tickets
            let bx: CGFloat = 20
            fillRect(ctx, R(bx - 9, -2, 18, 34), c(0xFFF4DC))
            for i in 0..<4 { fillRect(ctx, R(bx - 9 + CGFloat(i) * 5.1, -2, 2.6, 13), c(0xE8404E)) }
            fillRect(ctx, R(bx - 6.6, 13.6, 13.2, 12), Light.lamp > 0.4 ? RGBA(0xFFE0A0) : c(0x3A5A70))
            if busy { fillRound(ctx, R(bx - 3, 12.6, 6, 6), 2, c(0x2AA8B0)); fillCircle(ctx, P(bx, 20.6), 2.4, c(skins[1])); fillEllipse(ctx, R(bx - 2.7, 21.2, 5.4, 2.6), c(0x4A2A1A)) }
            fillRect(ctx, R(bx - 8, 12, 16, 1.6), c(0xB8202C))
            fillPoly(ctx, [P(bx - 12, 31), P(bx + 12, 31), P(bx, 43)], c(0xE8404E))
            fillPoly(ctx, [P(bx - 5, 31), P(bx + 5, 31), P(bx, 43)], c(0xFFF4DC))
            fillRect(ctx, R(bx - 11, 26.4, 22, 5), c(0x24407E))
            drawLabel(ctx, "TICKETS", font: fittedFont("AvenirNextCondensed-Heavy", "TICKETS", maxWidth: 19, maxSize: 4.4), center: P(bx, 28.9), color: c(0xFFE680))
            for i in 0..<6 { fx.bulb(P(bx - 11 + CGFloat(i) * 4.4, 26), RGBA(0xFFE2A0), rad: 0.8) }
            guard busy else { return }
            person(ctx, P(36, -3), 30, skin: skins[0], top: 0xFF9A3C, legs: 0x3A5A8A, hair: 0x5A3018, arms: [P(-0.3, 0.6), P(0.18, 0.46)], hat: r.chance(0.5) ? 0xE0303A : nil)
            person(ctx, P(48, -3), 28, skin: skins[3], top: 0xFFE25A, legs: 0xF06AA0, hair: 0x140E0C, arms: [P(-0.2, 0.46), P(0.24, 0.62)], skirt: true, long: true)
            SummerBeach.child(ctx, P(57, -3), 17, skin: skins[3], suit: 0x3AC08A, hair: 0x140E0C, arms: [P(-0.3, 0.7), P(0.3, 0.4)])
            person(ctx, P(176, -2), 29, skin: skins[2], top: 0x4A9AE8, legs: 0x2A2A38, hair: 0x1A1210, arms: [P(-0.16, 0.5), P(0.3, 0.72)])
            floss(ctx, P(185, 18.6), 7.6, 0x8AD0FF)
            person(ctx, P(190, -3), 27, skin: skins[0], top: 0xFFFFFF, legs: 0xE0505A, hair: 0xE0A84A, arms: [P(-0.2, 0.5), P(0.2, 0.46)], skirt: true, long: true)
        }
        return ([(0, imageLayer(back, origin: P(x - 62, 0))), (0, hub), (1, front)], (hub, cars))
    }

    /// One car: a roof, two posts and a tub, open between so that whoever is inside, put behind it, can be seen.
    private static func gondola(_ look: Int, riders: Bool, scale: CGFloat) -> Bitmap {
        SummerArt.cached("gondola\(look)\(riders ? "r" : "")", scale) {
            makeBitmap(26, 31, scale: scale, tone: Light.near) { ctx in
                let hue = c([0xF0444E, 0xFFC02E, 0x22A8B8, 0x8A5AD0][look]), pale = c(0xFFF8EC)
                if riders {
                    for i in 0..<2 {
                        let px = 9 + CGFloat(i) * 8
                        fillRound(ctx, R(px - 2.6, 7, 5.2, 7), 2, c([0x3A8AD8, 0xFF8A5A, 0x5AB868, 0xF06AA8][(look + i) % 4]))
                        fillCircle(ctx, P(px, 16), 2.5, c(skins[(look + i * 2) % 5]))
                        fillEllipse(ctx, R(px - 2.8, 16.6, 5.6, 2.8), c([0x2A1A12, 0x9A5A2A, 0x140E0C, 0xE0A84A][(look * 2 + i) % 4]))
                    }
                }
                for px: CGFloat in [3.6, 21.2] { fillRect(ctx, R(px, 9, 1.2, 15), c(0xD8DEE8)) }
                fillPoly(ctx, [P(1.6, 10.6), P(24.4, 10.6), P(21.6, 1.4), P(4.4, 1.4)], hue)
                fillPoly(ctx, [P(2, 9), P(24, 9), P(23.4, 7), P(2.6, 7)], pale)
                fillPoly(ctx, [P(18, 1.4), P(21.6, 1.4), P(24.4, 10.6), P(20.4, 10.6)], RGBA(0x0A1030, 0.18))
                fillRect(ctx, R(1, 10, 24, 1.3), pale)
                fillPoly(ctx, [P(0.6, 23), P(25.4, 23), P(13, 30)], hue)
                fillPoly(ctx, [P(9, 23), P(17, 23), P(13, 30)], pale)
                for i in 0..<6 { fillEllipse(ctx, R(0.6 + CGFloat(i) * 4.14, 21.6, 4.14, 2.8), i % 2 == 0 ? hue : pale) }
                if Light.lamp > 0.25 { drawGlow(ctx, at: P(13, 18), radius: 13, color: RGBA(0xFFE2A0), alpha: 0.45) }
            }
        }
    }

    // MARK: - The big top, and sweets

    private static func bigTop(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        let l = cell(at: x, width: 126, height: 146, scale: scale, rng: &rng) { ctx, fx, r in
            let m: CGFloat = 63, red = c(0xE0404A), cream = c(0xFFF4E0), n = 12
            // walls
            for i in 0..<n {
                let a = CGFloat(i) / CGFloat(n), b = CGFloat(i + 1) / CGFloat(n)
                func at(_ t: CGFloat, _ half: CGFloat) -> CGFloat { m - cos(t * .pi) * half }          // round, so the stripes bunch at the sides
                fillPoly(ctx, [P(at(a, 52), -3), P(at(b, 52), -3), P(at(b, 56), 46), P(at(a, 56), 46)], i % 2 == 0 ? red : cream)
                let edgeA = P(at(a, 60), 44), edgeB = P(at(b, 60), 44), peak = P(m, 112)
                ctx.beginPath()                                              // the roof sweeps up to the pole
                ctx.move(to: edgeA)
                ctx.addQuadCurve(to: P(lerp(edgeA.x, peak.x, 0.965), peak.y), control: P(lerp(edgeA.x, peak.x, 0.62), 66))
                ctx.addLine(to: P(lerp(edgeB.x, peak.x, 0.965), peak.y))
                ctx.addQuadCurve(to: edgeB, control: P(lerp(edgeB.x, peak.x, 0.62), 66))
                ctx.closePath()
                ctx.setFillColor((i % 2 == 0 ? cream : red).cg)
                ctx.fillPath()
                fillEllipse(ctx, R(edgeA.x, 39.4, edgeB.x - edgeA.x, 9), i % 2 == 0 ? cream.scaled(0.94) : red.scaled(0.92))
            }
            hGradient(ctx, R(m - 60, -3, 120, 47), [(0, RGBA(0x0A1030, 0.14)), (0.3, RGBA(0x0A1030, 0)), (0.62, RGBA(0x0A1030, 0.02)), (1, RGBA(0x0A1030, 0.34))])
            // lamps inside make the canvas glow
            drawGlow(ctx, at: P(m, 24), radius: 62, color: RGBA(0xFFB060), alpha: 0.5)
            drawGlow(ctx, at: P(m, 62), radius: 46, color: RGBA(0xFFC080), alpha: 0.42)
            pool(ctx, m, 66)
            // the way in
            fillPoly(ctx, [P(m - 13, -3), P(m + 13, -3), P(m + 3, 36), P(m - 3, 36)], c(0x3A1424))
            fillPoly(ctx, [P(m - 8, -3), P(m + 8, -3), P(m + 1.6, 30), P(m - 1.6, 30)], RGBA(0xFFC870, 0.25 + 0.5 * Light.lamp))
            for s: CGFloat in [-1, 1] {
                ctx.beginPath()
                ctx.move(to: P(m + s * 1, 37))
                ctx.addQuadCurve(to: P(m + s * 12, 10), control: P(m + s * 5, 17))
                ctx.addLine(to: P(m + s * 14, -3))
                ctx.addLine(to: P(m + s * 19, -3))
                ctx.addLine(to: P(m + s * 15, 37))
                ctx.closePath()
                ctx.setFillColor(c(0xB8202C).cg)
                ctx.fillPath()
                fillRect(ctx, R(m + s * 13 - 2.4, 9, 4.8, 1.8), c(0xFFC93C))
            }
            strokeLine(ctx, [P(m, 110), P(m, 134)], c(0xD8DCE4), 1)
            fillPoly(ctx, [P(m + 0.5, 133.6), P(m + 17, 129.4), P(m + 0.5, 125)], c(0xFFC93C))
            fillCircle(ctx, P(m, 134.6), 1.4, c(0xFFC93C))
            for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(m + s * 59, 44), P(m + s * 66, -4)], c(0xE8E0D0), 0.5) }
            // posters
            fillRect(ctx, R(13, 3, 24, 33), c(0x24346E))
            fillRect(ctx, R(14.2, 4.2, 21.6, 30.6), c(0xFFE8B0))
            drawLabel(ctx, "THE GREAT", font: makeFont("AvenirNextCondensed-Heavy", 3.4), center: P(25, 32), color: c(0xB8202C))
            drawLabel(ctx, "QUACKINI", font: fittedFont("Rockwell-ExtraBold", "QUACKINI", maxWidth: 19.6, maxSize: 5), center: P(25, 27.8), color: c(0xB8202C))
            SummerShops.rubberDuck(ctx, P(24.4, 7), 9)
            fillRect(ctx, R(24.2, 19.6, 6.6, 0.9), c(0x16161E))                // in a top hat
            fillRect(ctx, R(25.4, 20, 4.2, 4.6), c(0x16161E))
            fillRect(ctx, R(25.4, 20.6, 4.2, 0.9), c(0xE0303A))
            for q in [P(17.4, 21), P(18.6, 9), P(33.6, 13), P(32.8, 23)] { fillPoly(ctx, starPoints(q, 1.5, 0.6), c(0xFF9A2E)) }
            fillRect(ctx, R(89, 3, 24, 33), c(0x24346E))
            fillRect(ctx, R(90.2, 4.2, 21.6, 30.6), c(0xBFE8F0))
            drawLabel(ctx, "TONIGHT", font: fittedFont("Rockwell-ExtraBold", "TONIGHT", maxWidth: 19, maxSize: 5), center: P(101, 31.2), color: c(0x24346E))
            drawLabel(ctx, "GOOSE ON A WIRE", font: fittedFont("AvenirNextCondensed-Heavy", "GOOSE ON A WIRE", maxWidth: 19.6, maxSize: 4), center: P(101, 26.8), color: c(0xB8202C))
            strokeLine(ctx, [P(91, 9.4), P(111, 9.4)], c(0x24346E), 0.5)
            ctx.saveGState()
            ctx.translateBy(x: 101.6, y: 9.4)
            fillEllipse(ctx, R(-5, 2.2, 9.4, 5), c(0x8A7460))
            strokeLine(ctx, [P(0, 0.2), P(0, 3)], c(0x1A1A20), 0.8)
            ctx.addPath(QuackArt.smooth([P(-4, 5), P(-5.6, 9), P(-4.6, 13), P(-7, 13.2)], closed: false))
            ctx.setStrokeColor(c(0x1A1A20).cg)
            ctx.setLineWidth(1.5)
            ctx.strokePath()
            fillCircle(ctx, P(-5, 13), 1.3, c(0x1A1A20))
            strokeLine(ctx, [P(-9, 6), P(9, 5)], c(0xB8202C), 0.6)             // its pole
            ctx.restoreGState()
            for s: CGFloat in [-1, 1] {
                fx.string(ctx, [P(m + s * 1.5, 110), P(m + s * 59, 46)], sag: 9, spacing: 5.4, span: 90, colors: FX.warmWhite, rad: 1.15, wire: RGBA(0x5A2A20, 0.5))
            }
            fx.string(ctx, [P(3, 40), P(123, 40)], sag: 2.4, spacing: 5, span: 20, colors: [RGBA(0xFFE2A0), RGBA(0xFF9A5A)], rad: 1, wire: nil)
            if busy { person(ctx, P(41.6, -4), 31, skin: skins[4], top: 0xB8202C, legs: 0xF4F4F4, hair: 0x2A1A12, arms: [P(-0.34, 0.9), P(0.2, 0.5)], hat: 0x16161E) }
            _ = r.next()
        }
        return [(1, l)]
    }

    private static func cart(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        let l = cell(at: x, width: 46, height: 70, scale: scale, rng: &rng) { ctx, fx, r in
            pool(ctx, 23, 34, 0xFFB0D0)
            if busy { person(ctx, P(32, 0), 30, skin: skins[0], top: 0xFFFFFF, legs: 0x3A3A48, hair: 0x8A4A22, arms: [P(-0.24, 0.66), P(0.3, 0.6)], hat: 0xFF7AB0) }
            for px: CGFloat in [5, 37] { fillRect(ctx, R(px, 18, 1.3, 30), c(0xF4F4F8)) }
            fillRect(ctx, R(3, 4, 37, 16), c(0xFF8AC0))
            for i in 0..<4 { fillRect(ctx, R(3 + CGFloat(i) * 9.25, 4, 4.6, 16), c(0xFFE0EE)) }
            fillRect(ctx, R(1.6, 19, 39.8, 2), c(0xFFFFFF))
            fillRect(ctx, R(3, 4, 37, 2), c(0xD85A98))
            for wx: CGFloat in [11, 32] {
                ctx.setStrokeColor(c(0x3A3A48).cg)
                ctx.setLineWidth(1.3)
                ctx.strokeEllipse(in: R(wx - 6, -5, 12, 12))
                for k in 0..<4 { strokeLine(ctx, [P(wx + cos(CGFloat(k) * .pi / 4) * 6, 1 + sin(CGFloat(k) * .pi / 4) * 6), P(wx - cos(CGFloat(k) * .pi / 4) * 6, 1 - sin(CGFloat(k) * .pi / 4) * 6)], c(0x8A8A98), 0.5) }
            }
            for (i, px) in [CGFloat(8), 15.5, 23].enumerated() { floss(ctx, P(px, 21), 9.4, [0xFF9AC8, 0x8AD0FF, 0xFFB0D4][i]) }
            fillRound(ctx, R(5, 8, 33, 8), 2, c(0xFFFFFF))
            drawLabel(ctx, "COTTON CANDY", font: fittedFont("AvenirNextCondensed-Heavy", "COTTON CANDY", maxWidth: 30, maxSize: 5.4), center: P(21.5, 12), color: c(0xD8307A))
            striped(ctx, R(0, 47, 43, 9), c(0xFF7AB0), c(0xFFFFFF), n: 8, lap: 2)
            for i in 0..<9 { fx.bulb(P(1.6 + CGFloat(i) * 5, 45), RGBA(0xFFE2A0), rad: 0.85) }
            drawGlow(ctx, at: P(22, 34), radius: 24, color: RGBA(0xFFC8E0), alpha: 0.5)
            _ = r.next()
        }
        let bunch = self.bunch(scale: scale)
        bunch.position = P(x + 41, 19)
        QuackPose.loop(bunch, "transform.rotation.z", [-0.07, 0.05, -0.03, 0.08, -0.07], period: 7.5)
        return [(1, l), (1, bunch)]
    }

    /// Six balloons on their strings, hinged where somebody holds them.
    static func bunch(scale: CGFloat) -> CALayer {
        let b = SummerArt.cached("balloons", scale) {
            makeBitmap(38, 62, scale: scale, tone: Light.near) { ctx in
                let knots: [(CGFloat, CGFloat, UInt32)] = [(10, 38, 0xF0444E), (27, 40, 0x2A9AE0), (18, 47, 0xFFD23C), (8, 50, 0x3AC08A), (28, 53, 0xF06AA8), (19, 34, 0x9A6AE0)]
                for (bx, by, _) in knots { strokeLine(ctx, [P(19, 0), P(lerp(19, bx, 0.7), by * 0.6), P(bx, by - 5)], c(0xFFFFFF, 0.7), 0.3) }
                for (bx, by, h) in knots {
                    fillEllipse(ctx, R(bx - 5.4, by - 5.6, 10.8, 12.6), c(h))
                    fillPoly(ctx, [P(bx - 1, by - 6.6), P(bx + 1, by - 6.6), P(bx, by - 5)], c(h))
                    fillEllipse(ctx, R(bx - 3.4, by + 1.6, 2.6, 3.6), c(0xFFFFFF, 0.5))
                }
            }
        }
        let l = imageLayer(b, origin: .zero)
        l.anchorPoint = CGPoint(x: 0.5, y: 0)
        return l
    }
}
