import AppKit
import QuartzCore

/// Everything that sits behind the city: the sky gradient, stars, the moon, drifting cloud, haze.
enum SkyArt {

    /// Sky colour by height: 0 is the bottom of the screen, 1 the top.
    static let stops: [(CGFloat, RGBA)] = [
        (0.00, RGBA(0x9A86A8)), (0.14, RGBA(0x6C6CA2)), (0.30, RGBA(0x44528E)), (0.46, RGBA(0x2C3F7A)),
        (0.60, RGBA(0x1B2C60)), (0.74, RGBA(0x101D46)), (0.88, RGBA(0x08112C)), (1.00, RGBA(0x030614)),
    ]

    static func color(at t: CGFloat) -> RGBA {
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
            let wr = 44 * l2, wg = 20 * l2, wb = 12 * l2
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
        for _ in 0..<Int(wu * 0.17) {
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

    /// Full moon with a wide dithered halo, as if seen through thin winter cloud.
    static func moon(scale: CGFloat) -> Bitmap {
        let R = moonRadius, HR = moonHalo
        let s = min(scale, 2.5)
        let pw = max(2, Int((HR * 2 * s).rounded(.up)))
        guard let ctx = CGContext(data: nil, width: pw, height: pw, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return .empty }
        let bpr = ctx.bytesPerRow
        let buf = raw.assumingMemoryBound(to: UInt8.self)
        let hc = RGBA(0xC2CEFF)
        var seed: UInt32 = 0x9E3779B9
        for j in 0..<pw {
            let row = buf + j * bpr
            let dy = (CGFloat(j) + 0.5) / s - HR
            for i in 0..<pw {
                let dx = (CGFloat(i) + 0.5) / s - HR
                let q = max(0, 1 - (dx * dx + dy * dy).squareRoot() / HR)
                let q2 = q * q
                let a = Float(0.30 * q2 * q2 * q + 0.085 * q2)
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
        drawGlow(ctx, at: c, radius: R * 2.6, color: RGBA(0xDCE4FF), alpha: 0.55)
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
        guard let img = ctx.makeImage() else { return .empty }
        return Bitmap(image: img, size: CGSize(width: HR * 2, height: HR * 2))
    }

    /// A horizontally tileable band of thin cloud, built from many faint overlapping puffs.
    static func cloudStrip(period: CGFloat, height: CGFloat, scale: CGFloat, clusters: Int,
                           tint: RGBA, under: RGBA, rng: inout RNG) -> Bitmap {
        makeBitmap(period, height, scale: max(0.3, min(scale, 1.6) * 0.5)) { ctx in
            for _ in 0..<clusters {
                let cx = rng.range(0, period), cy = rng.range(height * 0.25, height * 0.78)
                let cw = rng.range(240, 600), chh = rng.range(22, 52)
                for _ in 0..<rng.int(20, 36) {
                    let bx = cx + rng.gauss() * cw * 0.34, by = cy + rng.gauss() * chh * 0.42
                    let rad = rng.range(46, 120), a = rng.range(0.035, 0.085)
                    let warm = rng.chance(0.35)
                    for wrap in [-period, 0, period] {
                        ctx.saveGState()
                        ctx.translateBy(x: bx + wrap, y: by)
                        ctx.scaleBy(x: 1, y: 0.36)
                        drawGlow(ctx, at: .zero, radius: rad, color: tint, alpha: a, additive: false)
                        if warm {
                            // City light catching the underside.
                            drawGlow(ctx, at: P(0, -rad * 0.55), radius: rad * 0.8, color: under, alpha: a * 0.6, additive: false)
                        }
                        ctx.restoreGState()
                    }
                }
            }
        }
    }

    /// Haze between two depth layers: this is what makes the far towers recede.
    static func fog(wu: CGFloat, y0: CGFloat, y1: CGFloat, color: RGBA, alpha: CGFloat) -> CALayer {
        let g = CAGradientLayer()
        g.actions = noActions
        g.anchorPoint = .zero
        g.bounds = CGRect(x: 0, y: 0, width: wu, height: y1 - y0)
        g.position = P(0, y0)
        g.colors = [color.with(alpha).cg, color.with(alpha * 0.45).cg, color.with(0).cg]
        g.locations = [0, 0.45, 1]
        g.startPoint = CGPoint(x: 0.5, y: 0)
        g.endPoint = CGPoint(x: 0.5, y: 1)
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
