import AppKit
import QuartzCore

/// Everything that sits behind the city: the sky gradient, stars, the moon, drifting cloud, haze.
enum SkyArt {

    /// Sky colour by height: 0 is the bottom of the screen, 1 the top.
    static let nightStops: [(CGFloat, RGBA)] = [
        (0.00, RGBA(0x9A86A8)), (0.14, RGBA(0x6C6CA2)), (0.30, RGBA(0x44528E)), (0.46, RGBA(0x2C3F7A)),
        (0.60, RGBA(0x1B2C60)), (0.74, RGBA(0x101D46)), (0.88, RGBA(0x08112C)), (1.00, RGBA(0x030614)),
    ]

    static func color(at t: CGFloat) -> RGBA {
        let stops = Light.sky
        if t <= stops[0].0 { return stops[0].1 }
        for i in 1..<stops.count where t <= stops[i].0 {
            let (t0, c0) = stops[i - 1], (t1, c1) = stops[i]
            return c0.mix(c1, (t - t0) / (t1 - t0))
        }
        return stops[stops.count - 1].1
    }

    /// The sky itself. Written pixel by pixel in floating point and dithered, because a dark
    /// gradient stretched across a whole display bands visibly at 8 bits otherwise.
    static func backdrop(wu: CGFloat, scale: CGFloat, rng: inout RNG) -> CALayer {
        var s = scale
        let total = wu * 1000 * s * s
        if total > 9_000_000 { s *= (9_000_000 / total).squareRoot() }
        let pw = max(2, Int((wu * s).rounded(.up))), ph = max(2, Int((1000 * s).rounded(.up)))
        guard let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return plainLayer() }
        let bpr = ctx.bytesPerRow
        let buf = raw.assumingMemoryBound(to: UInt8.self)

        // The city's glow is uneven along the horizon: brighter over some districts.
        struct Blob { var c: CGFloat; var w: CGFloat; var a: CGFloat }
        var blobs: [Blob] = []
        for _ in 0..<max(2, Int(wu / 620)) {
            blobs.append(Blob(c: rng.range(0, wu), w: rng.range(320, 820), a: rng.range(0.45, 1.0)))
        }
        var colGlow = [Float](repeating: 0, count: pw)
        for x in 0..<pw {
            let ux = (CGFloat(x) + 0.5) / s
            var g: CGFloat = 0
            for b in blobs {
                let d = (ux - b.c) / b.w
                g += b.a * exp(-d * d)
            }
            colGlow[x] = Float(min(g, 1.5)) - 0.45
        }

        var seed = UInt32(truncatingIfNeeded: rng.next()) | 1
        for j in 0..<ph {
            let t = 1 - (CGFloat(j) + 0.5) / CGFloat(ph)
            let c = color(at: t)
            let lift = Float(max(0, 1 - t / 0.66))
            let l2 = lift * lift
            let br = Float(c.r) * 255, bg = Float(c.g) * 255, bb = Float(c.b) * 255
            let hg = Float(Light.horizonGlow)
            let wr = 44 * l2 * hg, wg = 20 * l2 * hg, wb = 12 * l2 * hg
            let row = buf + j * bpr
            for x in 0..<pw {
                seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
                let n = Float(seed & 0xFFFF) / 65536 + Float((seed >> 16) & 0xFFFF) / 65536 - 1
                let g = colGlow[x]
                let o = x * 4
                row[o] = UInt8(max(0, min(255, bb + wb * g + n + 0.5)))
                row[o + 1] = UInt8(max(0, min(255, bg + wg * g + n + 0.5)))
                row[o + 2] = UInt8(max(0, min(255, br + wr * g + n + 0.5)))
                row[o + 3] = 255
            }
        }

        // Stars, thinning out toward the bright horizon.
        ctx.scaleBy(x: s, y: s)
        let tints = [RGBA(0xFFFFFF), RGBA(0xBFD0FF), RGBA(0xFFE9C8), RGBA(0xDDE6FF)]
        let starry: CGFloat = Env.isNight ? max(0, 1 - Env.weather.cloud * 0.95) : 0
        for _ in 0..<Int(wu * 0.17 * starry) {
            let u = rng.unit()
            let y = 1000 - pow(u, 1.5) * 600
            let x = rng.range(0, wu)
            let fade = smooth(400, 640, y)
            let b = rng.unit()
            let rad = 0.42 + pow(b, 4) * 1.15
            let alpha = (0.28 + 0.72 * pow(b, 1.6)) * fade
            let col = rng.pick(tints)
            if rad > 0.95 { drawGlow(ctx, at: P(x, y), radius: rad * 5, color: col, alpha: alpha * 0.32) }
            fillCircle(ctx, P(x, y), rad, col.with(alpha))
        }

        guard let img = ctx.makeImage() else { return plainLayer() }
        let l = imageLayer(Bitmap(image: img, size: CGSize(width: wu, height: 1000)), origin: .zero)
        l.isOpaque = true
        return l
    }

    /// A handful of brighter stars that shimmer.
    static func twinkleStar(scale: CGFloat) -> Bitmap {
        makeBitmap(18, 18, scale: scale) { ctx in
            let c = P(9, 9)
            drawGlow(ctx, at: c, radius: 8.5, color: RGBA(0xCFDCFF), alpha: 0.5)
            ctx.setBlendMode(.plusLighter)
            let arm = makeGradient([(0, RGBA(0xFFFFFF, 0)), (0.5, RGBA(0xFFFFFF, 0.75)), (1, RGBA(0xFFFFFF, 0))])
            ctx.saveGState()
            ctx.clip(to: CGRect(x: 1.5, y: 8.7, width: 15, height: 0.6))
            ctx.drawLinearGradient(arm, start: P(1.5, 9), end: P(16.5, 9), options: [])
            ctx.restoreGState()
            ctx.saveGState()
            ctx.clip(to: CGRect(x: 8.7, y: 1.5, width: 0.6, height: 15))
            ctx.drawLinearGradient(arm, start: P(9, 1.5), end: P(9, 16.5), options: [])
            ctx.restoreGState()
            ctx.setBlendMode(.normal)
            fillCircle(ctx, c, 1.15, .white)
        }
    }

    static let moonRadius: CGFloat = 40
    static let moonHalo: CGFloat = 330

    /// The moon with a wide dithered halo, as if seen through thin winter cloud. `phase` runs from 0, new, by way of
    /// 0.5, full, to 1; left out, it is full.
    static func moon(scale: CGFloat, phase: CGFloat = 0.5) -> Bitmap {
        let R = moonRadius, HR = moonHalo
        let s = min(scale, 2.5)
        let pw = max(2, Int((HR * 2 * s).rounded(.up)))
        guard let ctx = CGContext(data: nil, width: pw, height: pw, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return .empty }
        let bpr = ctx.bytesPerRow
        let buf = raw.assumingMemoryBound(to: UInt8.self)
        let hc = RGBA(0xC2CEFF)
        let full = abs(phase - 0.5) < 0.02, shine = full ? 1 : 0.2 + 0.8 * moonlight(phase)
        var seed: UInt32 = 0x9E3779B9
        for j in 0..<pw {
            let row = buf + j * bpr
            let dy = (CGFloat(j) + 0.5) / s - HR
            for i in 0..<pw {
                let dx = (CGFloat(i) + 0.5) / s - HR
                let q = max(0, 1 - (dx * dx + dy * dy).squareRoot() / HR)
                let q2 = q * q
                let a = Float((0.30 * q2 * q2 * q + 0.085 * q2) * shine)
                seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
                let n = Float(seed & 0xFFFF) / 65536 + Float((seed >> 16) & 0xFFFF) / 65536 - 1
                let av = max(0, min(255, a * 255 + n * 0.7 + 0.5))
                let o = i * 4
                row[o] = UInt8(min(av, max(0, Float(hc.b) * a * 255 + n * 0.7 + 0.5)))
                row[o + 1] = UInt8(min(av, max(0, Float(hc.g) * a * 255 + n * 0.7 + 0.5)))
                row[o + 2] = UInt8(min(av, max(0, Float(hc.r) * a * 255 + n * 0.7 + 0.5)))
                row[o + 3] = UInt8(av)
            }
        }
        ctx.scaleBy(x: s, y: s)
        let c = P(HR, HR)
        drawGlow(ctx, at: c, radius: R * 2.6, color: RGBA(0xDCE4FF), alpha: 0.55 * shine)
        ctx.saveGState()
        ctx.addEllipse(in: CGRect(x: c.x - R, y: c.y - R, width: R * 2, height: R * 2))
        ctx.clip()
        let disc = makeGradient([(0, RGBA(0xFFFEF6)), (0.7, RGBA(0xF1F2F4)), (1, RGBA(0xD6DBEA))])
        ctx.drawRadialGradient(disc, startCenter: P(c.x - R * 0.28, c.y + R * 0.3), startRadius: 0,
                               endCenter: c, endRadius: R * 1.05, options: [.drawsAfterEndLocation])
        // Maria: a few soft grey seas.
        let seas: [(CGFloat, CGFloat, CGFloat)] = [(-0.28, 0.32, 0.36), (0.14, 0.46, 0.24), (0.34, 0.06, 0.30),
                                                   (-0.08, -0.26, 0.34), (0.38, -0.42, 0.18), (-0.52, -0.12, 0.17)]
        for (sx, sy, sr) in seas {
            drawGlow(ctx, at: P(c.x + sx * R, c.y + sy * R), radius: sr * R * 1.5, color: RGBA(0x7F8BAE), alpha: 0.34, additive: false)
        }
        let limb = makeGradient([(0, RGBA(0x8791B5, 0)), (0.72, RGBA(0x8791B5, 0)), (1, RGBA(0x8791B5, 0.42))])
        ctx.drawRadialGradient(limb, startCenter: c, startRadius: 0, endCenter: c, endRadius: R, options: [])
        ctx.restoreGState()
        if !full { shadeMoon(buf, bpr, pw, scale: s, phase: phase, shine: shine) }
        guard let img = ctx.makeImage() else { return .empty }
        return Bitmap(image: img, size: CGSize(width: HR * 2, height: HR * 2))
    }

    /// How much of the moon is lit, 0…1.
    static func moonlight(_ phase: CGFloat) -> CGFloat { (1 - cos(2 * .pi * phase)) / 2 }

    /// The phase of the moon on a date, good to a few hours: 0 new, 0.25 first quarter, 0.5 full.
    static func moonPhase(on date: Date) -> CGFloat {
        let month = 29.530588853, newMoon = 947182440.0                      // 6 January 2000, 18:14 UTC
        let n = (date.timeIntervalSince1970 - newMoon) / 86400 / month
        return CGFloat(n - n.rounded(.down))
    }

    /// Takes the sunlight off the part of the disc that is turned away from the sun, leaving only a little earthshine.
    /// Waxing, the light is on the right, and leans over as it does from this far north.
    private static func shadeMoon(_ buf: UnsafeMutablePointer<UInt8>, _ bpr: Int, _ pw: Int, scale s: CGFloat, phase: CGFloat, shine: CGFloat) {
        let R = moonRadius, lean: CGFloat = phase < 0.5 ? -0.42 : 0.42
        let sun = (x: sin(2 * .pi * phase), z: -cos(2 * .pi * phase))
        // the glow in the air is in front of the dark side as much as around it, or that would look like a hole in the sky
        let night = color(at: 0.83).mix(RGBA(0xC2CEFF), 0.05 + 0.33 * shine)
        let lo = max(0, Int((moonHalo - R - 1) * s)), hi = min(pw - 1, Int((moonHalo + R + 1) * s))
        guard lo < hi else { return }
        for j in lo...hi {
            let y = (moonHalo - (CGFloat(j) + 0.5) / s) / R
            for i in lo...hi {
                let x = ((CGFloat(i) + 0.5) / s - moonHalo) / R
                let d2 = x * x + y * y
                if d2 > 1.03 { continue }
                let z = max(0, 1 - d2).squareRoot()
                let along = x * cos(lean) + y * sin(lean)
                let lit = smooth(-0.04, 0.16, along * sun.x + z * sun.z)
                if lit > 0.999 { continue }
                let p = buf + j * bpr + i * 4
                let inside = smooth(1.03, 0.97, d2) * (1 - lit)
                for (k, v) in [night.b, night.g, night.r].enumerated() { p[k] = UInt8(max(0, min(255, CGFloat(p[k]) * (1 - inside) + v * 255 * inside))) }
                p[3] = UInt8(max(0, min(255, CGFloat(p[3]) * (1 - inside) + 255 * inside)))
            }
        }
    }

    /// Where the moon hangs, or the sun: high up by day, low over the rooftops at either end of it.
    static func placeOrb(wu: CGFloat, rng: inout RNG) -> CGPoint {
        switch Env.daypart {
        case .night, .day: return P(wu * rng.range(0.68, 0.86), rng.range(800, 868))
        case .dawn: return P(wu * rng.range(0.70, 0.86), rng.range(600, 640))
        case .dusk: return P(wu * rng.range(0.12, 0.28), rng.range(590, 630))
        }
    }

    /// The moon or the sun, if it can be seen through the cloud. The picture is centred on it.
    static func orb(scale: CGFloat) -> Bitmap? {
        if Env.isNight {
            if Env.holiday == .christmas || Env.holiday == .halloween { return moon(scale: scale) }      // always full, for somebody to fly in front of
            let phase = moonPhase(on: Env.now.date)
            return Env.weather.sky == .overcast || moonlight(phase) < 0.03 ? nil : moon(scale: scale, phase: phase)
        }
        return Env.weather.sky == .overcast ? nil : sun(scale: scale)
    }

    /// The sun: small, high and dazzling by day, big and mellow when it is down among the rooftops.
    static func sun(scale: CGFloat) -> Bitmap {
        let low = !Env.isDay, dawn = Env.daypart == .dawn
        let reach: CGFloat = low ? 560 : 420, s = min(scale, low ? 0.9 : 1.3)
        let pw = max(2, Int((reach * 2 * s).rounded(.up)))
        guard let ctx = CGContext(data: nil, width: pw, height: pw, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return .empty }
        let bpr = ctx.bytesPerRow, buf = raw.assumingMemoryBound(to: UInt8.self)
        let R: CGFloat = low ? 66 : 37
        let veil = smooth(0.4, 0.8, Env.weather.cloud)                          // how much cloud is in front of it
        let core = low ? (dawn ? RGBA(0xFFF6DC) : RGBA(0xFFEDB8)) : RGBA(0xFFFEF2)
        let foot = low ? (dawn ? RGBA(0xFFCB96) : RGBA(0xFF8E50)) : RGBA(0xFFF6C8)
        let near = low ? (dawn ? RGBA(0xFFDDA8) : RGBA(0xFFB060)) : RGBA(0xFFF2B4)
        let wide = low ? (dawn ? RGBA(0xFFC6A0) : RGBA(0xFF8A56)) : RGBA(0xFFF6D6)
        var seed: UInt32 = 0x9E3779B9
        for j in 0..<pw {
            let row = buf + j * bpr
            let y = reach - (CGFloat(j) + 0.5) / s
            for i in 0..<pw {
                let x = (CGFloat(i) + 0.5) / s - reach
                let d = (x * x + y * y).squareRoot()
                let edge = smooth(1, 0.55, d / reach)
                if edge <= 0 { continue }
                // the glow spreads sideways when the light comes to us through a lot of air
                let g = low ? (x * x * 0.34 + y * y * 1.25).squareRoot() : d
                let a1 = (low ? 0.62 : 0.95) * exp(-max(0, g - R * 0.8) / (low ? 62 : 24))
                var a2 = (low ? 0.50 : 0.42) * exp(-g / (low ? 210 : 120))
                if !low {                                                       // a few long soft rays
                    let th = atan2(y, x)
                    let ray = pow(max(0, cos(th * 7 + 0.5)), 5) * 0.7 + pow(max(0, cos(th * 11 + 2.1)), 7) * 0.5 + pow(max(0, cos(th * 4 + 1.2)), 9) * 0.5
                    a2 += 0.16 * ray * exp(-max(0, d - R) / 110)
                }
                var disc = smooth(R + (low ? 1.5 : 4), R - (low ? 1.5 : 5), d) * (1 - 0.45 * veil)
                if low && y < R * 0.2 {                                          // bars of haze across the lower half of it
                    let k = (R * 0.2 - y) / (R * 1.2)
                    let bar = pow(max(0, sin((y * y * 0.0022 + y * 0.36))), 2)
                    disc *= 1 - min(0.8, k * 0.9) * bar
                }
                let glowA = min(0.97, 1 - (1 - a1) * (1 - a2)) * edge * (1 - 0.35 * veil)
                let gc = wide.mix(near, min(1, a1 * 1.2))
                let dc = foot.mix(core, smooth(-R, R * 0.7, y))
                let a = disc + glowA * (1 - disc)
                if a < 0.003 { continue }
                seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
                let n = (CGFloat(seed & 0xFFFF) / 65536 + CGFloat((seed >> 16) & 0xFFFF) / 65536 - 1) * 0.7 + 0.5
                let av = max(0, min(255, a * 255 + n))
                let o = i * 4
                row[o] = UInt8(max(0, min(av, (dc.b * disc + gc.b * glowA * (1 - disc)) * 255 + n)))
                row[o + 1] = UInt8(max(0, min(av, (dc.g * disc + gc.g * glowA * (1 - disc)) * 255 + n)))
                row[o + 2] = UInt8(max(0, min(av, (dc.r * disc + gc.r * glowA * (1 - disc)) * 255 + n)))
                row[o + 3] = UInt8(av)
            }
        }
        guard let img = ctx.makeImage() else { return .empty }
        return Bitmap(image: img, size: CGSize(width: reach * 2, height: reach * 2))
    }

    /// Haze between two depth layers: this is what makes the far towers recede. In a fog it goes all the way up,
    /// and the tops of things are lost in it before the feet of them are.
    static func fog(wu: CGFloat, y0: CGFloat, y1: CGFloat, color: RGBA, alpha: CGFloat) -> CALayer {
        let g = CAGradientLayer()
        g.actions = noActions
        g.anchorPoint = .zero
        g.position = P(0, y0)
        g.startPoint = CGPoint(x: 0.5, y: 0)
        g.endPoint = CGPoint(x: 0.5, y: 1)
        if Env.weather.fog {
            let stops: [(CGFloat, CGFloat)]                         // height on the screen, and how thick it is there
            if y1 > 600 { stops = [(0, 0.9), (420, 0.82), (640, 0.7), (1000, 0.6)] }                            // behind the skyline
            else if y1 > 500 { stops = [(0, 0.7), (400, 0.5), (560, 0.44), (690, 0.56), (790, 0.86), (870, 0.97), (1000, 1)] }   // in front of it
            else { stops = [(0, 0.5), (330, 0.36), (520, 0.18), (700, 0)] }                                     // in front of the nearer towers
            g.bounds = CGRect(x: 0, y: 0, width: wu, height: 1000 - y0)
            g.colors = stops.map { self.color(at: $0.0 / 1000).mix(color, smooth(820, 560, $0.0)).with($0.1).cg }
            g.locations = stops.map { NSNumber(value: Double($0.0 / (1000 - y0))) }
            return g
        }
        // in a heavy fall the air is thick with it a good way up
        let w = Env.weather, thick = w.precip == .none ? 0 : smooth(0.6, 1, w.intensity) * (w.precip == .snow ? 0.75 : 0.25)
        g.bounds = CGRect(x: 0, y: 0, width: wu, height: (y1 - y0) * (1 + thick))
        let alpha = min(0.95, alpha * Light.hazeAmount)
        g.colors = [color.with(alpha).cg, color.with(alpha * 0.45).cg, color.with(0).cg]
        g.locations = [0, 0.45, 1]
        return g
    }

    /// Darkened corners, to pull the eye toward the middle of the frame.
    static func vignette(wu: CGFloat, scale: CGFloat) -> CALayer {
        let bmp = makeBitmap(wu, 1000, scale: min(scale, 0.25)) { ctx in
            ctx.saveGState()
            ctx.translateBy(x: wu / 2, y: 520)
            ctx.scaleBy(x: wu / 2, y: 560)
            let g = makeGradient([(0, RGBA(0x02030A, 0)), (0.62, RGBA(0x02030A, 0)), (0.86, RGBA(0x02030A, 0.13)), (1, RGBA(0x02030A, 0.34))])
            ctx.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 1.22,
                                   options: [.drawsAfterEndLocation])
            ctx.restoreGState()
        }
        let l = imageLayer(bmp, origin: .zero)
        l.bounds = CGRect(x: 0, y: 0, width: wu, height: 1000)
        return l
    }
}
