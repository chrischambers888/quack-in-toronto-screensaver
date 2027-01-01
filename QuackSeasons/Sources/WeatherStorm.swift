import AppKit
import QuartzCore

/// Lightning and rainbows: what the weather puts on the sky behind the city.
extension WeatherArt {

    /// When it lightens, in seconds from the start of a round that lasts `stormRound`. Nobody should be startled by a
    /// flickering screen, so there are at least eleven seconds between one flash and the next, and each is soft.
    /// The same for everybody, and counted from the same moment, so that Quack knows when to jump.
    static let stormRound: CFTimeInterval = 241
    static let flashes: [CFTimeInterval] = [7, 23, 36, 58, 71, 94, 117, 129, 151, 172, 184, 209, 226]

    /// Seconds from `t`, by the scene's clock, to the next flash.
    static func nextFlash(after t: CFTimeInterval) -> CFTimeInterval {
        let now = t.truncatingRemainder(dividingBy: stormRound)
        for f in flashes where f >= now { return f - now }
        return flashes[0] + stormRound - now
    }

    /// Laid over the sky, behind the city: lightning if there is a storm, or a rainbow if the sun might be out.
    static func lightning(wu: CGFloat, scale: CGFloat, rng: inout RNG) -> CALayer? {
        let w = Env.weather
        if Env.isDay && w.precip == .rain && w.intensity < 0.38 && !w.thunder && !w.fog { return rainbow(wu: wu, rng: &rng) }
        guard w.thunder else { return nil }
        let holder = plainLayer()

        // the glow of it inside the cloud, in three different places
        let sheet = makeBitmap(100, 100, scale: 2) { ctx in
            ctx.drawRadialGradient(makeGradient([(0, RGBA(0xDDE2FF, 1)), (0.3, RGBA(0xC4CCFF, 0.62)), (0.65, RGBA(0xA8B2F4, 0.2)), (1, RGBA(0xA8B2F4, 0))]),
                                   startCenter: P(50, 50), startRadius: 0, endCenter: P(50, 50), endRadius: 50, options: [])
        }
        let places = [rng.range(0.1, 0.3), rng.range(0.42, 0.6), rng.range(0.72, 0.92)]
        var glows: [CALayer] = []
        for x in places {
            let l = centeredImageLayer(sheet, center: P(wu * x, rng.range(800, 880)))
            l.bounds = CGRect(x: 0, y: 0, width: rng.range(1100, 1500), height: rng.range(460, 600))
            glows.append(l)
            holder.addSublayer(l)
        }
        var bolts: [CALayer] = []
        for x in places {
            let b = bolt(scale: min(scale, 2), rng: &rng)
            let l = imageLayer(b, origin: P(wu * x - 130 + rng.range(-120, 120), 480))
            bolts.append(l)
            holder.addSublayer(l)
        }
        // which of them goes off each time, and whether the bolt itself is seen
        var lit = [[CFTimeInterval]](repeating: [], count: 3), struck = lit
        var last = -1
        for (i, t) in flashes.enumerated() {
            var k = rng.int(0, 2)
            if k == last { k = (k + 1) % 3 }
            last = k
            lit[k].append(t)
            if i % 3 == 1 || rng.chance(0.15) { struck[k].append(t) }
        }
        let most: CGFloat = 0.22
        for k in 0..<3 {
            schedule(glows[k], lit[k], [(0, 0), (0.07, 0.7 * most), (0.18, 0.3 * most), (0.3, most), (0.5, 0.45 * most), (1.0, 0)])
            schedule(bolts[k], struck[k], [(0, 0), (0.05, 0.85), (0.16, 0.25), (0.27, 1), (0.42, 0.5), (0.72, 0)])
        }
        return holder
    }

    /// Lights `l` up at each of `times` in every round, the same little curve each time.
    private static func schedule(_ l: CALayer, _ times: [CFTimeInterval], _ curve: [(CFTimeInterval, CGFloat)]) {
        l.opacity = 0
        guard !times.isEmpty else { return }
        var v: [NSNumber] = [0], k: [NSNumber] = [0]
        for t in times {
            for (dt, a) in curve {
                v.append(NSNumber(value: Double(a)))
                k.append(NSNumber(value: (t + dt) / stormRound))
            }
        }
        v.append(0)
        k.append(1)
        let a = CAKeyframeAnimation(keyPath: "opacity")
        a.values = v
        a.keyTimes = k
        a.duration = stormRound
        a.repeatCount = .infinity
        a.beginTime = 0.001                                                     // the clock's own beginning, so that everybody agrees when it is
        l.add(a, forKey: "flash")
    }

    /// A forked bolt, 260 wide and 500 high, coming down from the middle of the top.
    private static func bolt(scale: CGFloat, rng: inout RNG) -> Bitmap {
        typealias Branch = (pts: [CGPoint], w: CGFloat)
        var all: [Branch] = []
        func grow(_ from: CGPoint, _ heading: CGFloat, _ length: CGFloat, _ width: CGFloat, _ depth: Int) {
            var pts = [from], p = from, h = heading, gone: CGFloat = 0
            while gone < length {
                let step = rng.range(9, 24)
                h = heading + rng.gauss() * 0.42
                p = P(p.x + sin(h) * step, p.y - cos(h) * step)
                pts.append(p)
                gone += step
                if depth < 2 && rng.chance(depth == 0 ? 0.24 : 0.14) && gone < length * 0.85 {
                    grow(p, h + (rng.chance(0.5) ? 1 : -1) * rng.range(0.4, 0.9), (length - gone) * rng.range(0.25, 0.55), width * 0.5, depth + 1)
                }
            }
            all.append((pts, width))
        }
        grow(P(130 + rng.range(-20, 20), 498), rng.range(-0.14, 0.14), 470, 2.3, 0)
        return makeBitmap(260, 500, scale: scale) { ctx in
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)
            for (k, a) in [(CGFloat(9), CGFloat(0.05)), (5.5, 0.09), (3, 0.2)] { for b in all { strokeLine(ctx, b.pts, RGBA(0xB4BEFF, a), b.w * k) } }
            for b in all { strokeLine(ctx, b.pts, RGBA(0xF4F2FF, b.w > 2 ? 0.95 : 0.7), b.w * 0.8) }
            // lost in the cloud at the top of it
            ctx.setBlendMode(.destinationOut)
            vGradient(ctx, R(0, 400, 260, 100), [(0, RGBA(0, 0)), (1, RGBA(0, 1))])
        }
    }

    /// Faint and wide, over the whole of downtown, and only there for part of the time.
    private static func rainbow(wu: CGFloat, rng: inout RNG) -> CALayer {
        let Ro: CGFloat = 690, half: CGFloat = 820, high: CGFloat = 700, px: CGFloat = 0.6
        let pw = Int(half * 2 * px), ph = Int(high * px)
        guard let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return plainLayer() }
        let bpr = ctx.bytesPerRow, buf = raw.assumingMemoryBound(to: UInt8.self)
        let hues = [RGBA(0x8A5AD8), RGBA(0x4A7AF0), RGBA(0x38C0E0), RGBA(0x58D888), RGBA(0xF4EC60), RGBA(0xFFA848), RGBA(0xF85A50)]       // from the inside out
        func hue(_ f: CGFloat) -> RGBA {
            let x = max(0, min(0.9999, f)) * CGFloat(hues.count - 1), i = Int(x)
            return hues[i].mix(hues[i + 1], x - CGFloat(i))
        }
        for j in 0..<ph {
            let y = high - (CGFloat(j) + 0.5) / px
            for i in 0..<pw {
                let x = (CGFloat(i) + 0.5) / px - half
                let r = (x * x + y * y).squareRoot()
                var c = RGBA.white, a: CGFloat = 0
                let f = (r - (Ro - 74)) / 74, g = (r - Ro - 62) / 96
                if f > -0.2 && f < 1.15 {
                    c = hue(f)
                    a = smooth(-0.2, 0.25, f) * smooth(1.15, 0.85, f) * 0.25
                } else if g > 0 && g < 1 {                                      // the second bow, the other way about
                    c = hue(1 - g)
                    a = sin(g * .pi) * 0.07
                }
                if r < Ro - 60 { a = max(a, 0.05 * smooth(Ro - 320, Ro - 60, r)); if f <= -0.2 { c = .white } }      // and the sky is paler inside it
                a *= smooth(160, 420, y)
                if a < 0.003 { continue }
                let p = buf + j * bpr + i * 4
                p[0] = UInt8(c.b * a * 255); p[1] = UInt8(c.g * a * 255); p[2] = UInt8(c.r * a * 255); p[3] = UInt8(min(255, a * 255 + 0.999))
            }
        }
        guard let img = ctx.makeImage() else { return plainLayer() }
        let l = imageLayer(Bitmap(image: img, size: CGSize(width: half * 2, height: high)), origin: P(wu * rng.range(0.42, 0.6) - half, 240))
        Anim.keyframes(l, values: [0, 1, 1, 0, 0], keyTimes: [0, 0.14, 0.4, 0.56, 1], duration: 170, phase: rng.range(0.08, 0.3))
        return l
    }
}
