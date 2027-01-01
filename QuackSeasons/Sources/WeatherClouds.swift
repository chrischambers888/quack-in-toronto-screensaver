import AppKit
import QuartzCore

/// The cloud, in bands that drift across the sky. Every band is one picture that repeats sideways.
///
/// Three kinds of drawing do for all of it: the thin veils of the original night sky, heaps of soft
/// puffs for fair-weather cloud, and noise stretched toward the horizon for anything that covers the sky.
enum CloudArt {

    static let period: CGFloat = 2400

    enum Kind {
        case veil                   // thin cloud at night: the original
        case cirrus                 // high wisps, combed by the wind
        case cumulus                // fair-weather cloud, with flat bottoms
        case broken                 // a lid with the sky showing through it
        case lid                    // a lid from one end to the other
        case scud                   // ragged scraps hanging below the lid
    }

    struct Band {
        var kind: Kind
        var y: CGFloat, height: CGFloat             // where it is on the screen
        var speed: CGFloat                          // units a second
        var count = 0                               // how many clouds there are to one repeat of it
        var opacity: Float = 1
        var size: ClosedRange<CGFloat> = 1...1      // of the single clouds, against full size
    }

    /// The bands for this weather, from the furthest off to the nearest. Anything that flies goes behind all but the first.
    static func bands() -> [Band] {
        let w = Env.weather, v = 0.6 + w.wind * 2.4
        if Env.isNight && (w.sky == .clear || w.sky == .partly || w.sky == .cloudy && w.precip == .snow) {
            let c = w.cloud, n = c < 0.2 ? 0.45 : (c < 0.5 ? 1 : 1.9)
            return [Band(kind: .veil, y: 590, height: 400, speed: 2.2 * v, count: max(2, Int(9 * n)), opacity: 0.95),
                    Band(kind: .veil, y: 540, height: 360, speed: 4.6 * v, count: max(2, Int(6 * n)), opacity: 0.8)]
        }
        switch w.sky {
        case .clear:
            return [Band(kind: .cirrus, y: 600, height: 400, speed: 1.8 * v)]
        case .partly:
            return [Band(kind: .cirrus, y: 640, height: 360, speed: 1.6 * v),
                    Band(kind: .cumulus, y: 560, height: 240, speed: 3.4 * v, count: 11, size: 0.34...0.62),
                    Band(kind: .cumulus, y: 620, height: 340, speed: 6.4 * v, count: 5, size: 0.8...1.25)]
        case .cloudy:
            if w.precip == .snow {                                          // it does not snow out of a blue sky
                return [Band(kind: .lid, y: 480, height: 520, speed: 2.6 * v, opacity: 0.9),
                        Band(kind: .cumulus, y: 560, height: 240, speed: 4.2 * v, count: 7, size: 0.45...0.8)]
            }
            return [Band(kind: .broken, y: 520, height: 480, speed: 2.6 * v),
                    Band(kind: .cumulus, y: 560, height: 240, speed: 4.2 * v, count: 12, size: 0.45...0.8)]
        case .overcast:
            // at Christmas the moon has to be seen through it, for the sake of whoever flies past
            if w.fog { return [Band(kind: .lid, y: 480, height: 520, speed: 2 * v, opacity: 0.35)] }
            return [Band(kind: .lid, y: 480, height: 520, speed: 2.6 * v, opacity: Env.isNight && Env.holiday == .christmas ? 0.7 : 1),
                    Band(kind: .scud, y: 540, height: 460, speed: (w.thunder ? 9 : 6) * v)]
        }
    }

    /// One band, already drifting the way the wind blows.
    static func layer(_ b: Band, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> CALayer {
        let bmp: Bitmap
        switch b.kind {
        case .veil: bmp = veil(b, scale: scale, rng: &rng)
        case .cirrus: bmp = cirrus(b, scale: scale, rng: &rng)
        case .cumulus: bmp = heaps(b, scale: scale, rng: &rng)
        case .broken, .lid, .scud: bmp = cover(b, scale: scale, rng: &rng)
        }
        let holder = plainLayer()
        holder.position = P(0, b.y)
        holder.opacity = b.opacity
        holder.addSublayer(repeated(bmp, height: b.height, wu: wu))
        slide(holder, speed: b.speed, rng: &rng)
        return holder
    }

    /// As many repeats of a band as it takes to cover the screen while it slides, all in one picture: however well two
    /// layers of half transparent cloud are laid edge to edge, there is a hairline between them.
    private static func repeated(_ bmp: Bitmap, height: CGFloat, wu: CGFloat) -> CALayer {
        let n = Int((wu / period).rounded(.up)) + 1
        let whole = CGRect(x: 0, y: 0, width: period * CGFloat(n), height: height)
        guard let img = bmp.image, img.width * n <= 16384,
              let ctx = CGContext(data: nil, width: img.width * n, height: img.height, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo) else {
            return imageLayer(bmp, origin: .zero)
        }
        ctx.interpolationQuality = .none
        for i in 0..<n { ctx.draw(img, in: CGRect(x: i * img.width, y: 0, width: img.width, height: img.height)) }
        guard let joined = ctx.makeImage() else { return imageLayer(bmp, origin: .zero) }
        let l = imageLayer(Bitmap(image: joined, size: whole.size), origin: .zero)
        l.bounds = whole
        return l
    }

    /// Sets a repeating band sliding, for ever, the way the wind blows.
    private static func slide(_ holder: CALayer, speed: CGFloat, rng: inout RNG) {
        let left = Env.weather.leftward
        let a = CABasicAnimation(keyPath: "position.x")
        a.fromValue = NSNumber(value: left ? 0.0 : Double(-period))
        a.toValue = NSNumber(value: left ? Double(-period) : 0.0)
        a.duration = CFTimeInterval(period / max(0.1, speed))
        a.repeatCount = .infinity
        a.timeOffset = a.duration * CFTimeInterval(rng.unit())
        holder.add(a, forKey: "drift")
    }

    // MARK: - Thin cloud at night

    /// Many faint overlapping puffs, the city's light catching the underside of some of them.
    private static func veil(_ b: Band, scale: CGFloat, rng: inout RNG) -> Bitmap {
        let height = b.height, tint = Light.cloudTop, under = Light.cloudUnder
        return makeBitmap(period, height, scale: max(0.3, min(scale, 1.6) * 0.5)) { ctx in
            for _ in 0..<b.count {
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
                        if warm { drawGlow(ctx, at: P(0, -rad * 0.55), radius: rad * 0.8, color: under, alpha: a * 0.6, additive: false) }
                        ctx.restoreGState()
                    }
                }
            }
        }
    }

    // MARK: - Fair-weather cloud

    /// The colours of a heap of cloud: where the light strikes it, its body, and its underside.
    struct Paint {
        var light: RGBA, body: RGBA, shade: RGBA
        var from = P(-0.34, 0.4)                    // where the light comes from
        func faded(_ into: RGBA, _ k: CGFloat) -> Paint {
            Paint(light: light.mix(into, k), body: body.mix(into, k), shade: shade.mix(into, k), from: from)
        }
    }

    static var heapPaint: Paint {
        let g = Light.gloom
        switch Env.daypart {
        case .day:
            return Paint(light: RGBA(0xFFFFFF).mix(RGBA(0xE2E7EC), g), body: RGBA(0xEDF3F9).mix(RGBA(0xBCC5CF), g), shade: RGBA(0xB4C8DE).mix(RGBA(0x8894A2), g))
        case .dawn:                                                             // the sun low on the right
            return Paint(light: RGBA(0xFFE9D2).mix(RGBA(0xD8C0C0), g), body: RGBA(0xF3C2C4).mix(RGBA(0xA899A6), g), shade: RGBA(0x9A94C4).mix(RGBA(0x77748C), g), from: P(0.55, 0.05))
        case .dusk:                                                             // …and on the left
            return Paint(light: RGBA(0xFFBE92).mix(RGBA(0xC79A92), g), body: RGBA(0xD0808E).mix(RGBA(0x8C7C8E), g), shade: RGBA(0x7A5A92).mix(RGBA(0x585672), g), from: P(-0.55, 0.05))
        case .night:
            return Paint(light: RGBA(0x5A648E), body: RGBA(0x414A72), shade: RGBA(0x6E6488))
        }
    }

    private static func heaps(_ b: Band, scale: CGFloat, rng: inout RNG) -> Bitmap {
        let px = max(0.5, min(scale, 2.2) * 0.62)
        let air = SkyArt.color(at: (b.y + b.height * 0.35) / 1000)
        var clouds: [(x: CGFloat, y: CGFloat, art: Bitmap)] = []
        let gap = period / CGFloat(max(1, b.count))
        for i in 0..<b.count {
            let k = rng.range(b.size)
            let w = rng.range(230, 400) * k, h = w * rng.range(0.28, 0.42)
            // the further off, the lower down and the more air in front of it
            let paint = heapPaint.faded(air, lerp(0.42, 0.06, smooth(0.3, 1.0, k)))
            let art = heap(w, h, paint, px: px, rng: &rng)
            // none of them lies across the join between one repeat and the next, where it would show
            let x = max(1, min(period - art.size.width - 1, (CGFloat(i) + rng.range(0, 0.8)) * gap))
            clouds.append((x, lerp(4, max(4, b.height - art.size.height - 4), rng.range(0, 0.8)), art))
        }
        clouds.sort { $0.y > $1.y }
        return makeBitmap(period, b.height, scale: px) { ctx in
            for c in clouds {
                if let img = c.art.image { ctx.draw(img, in: CGRect(origin: P(c.x, c.y), size: c.art.size)) }
            }
        }
    }

    /// A single cloud: flat underneath, heaped up on top like a cauliflower. It is modelled as a relief, bumps upon
    /// bumps, and then lit from the side the sun is on.
    static func heap(_ w: CGFloat, _ h: CGFloat, _ paint: Paint, px: CGFloat, rng: inout RNG) -> Bitmap {
        let pad = h * 0.3
        let W = w + pad * 2, H = h * 1.35 + pad * 0.4, foot = pad * 0.4
        let pw = max(4, Int((W * px).rounded(.up))), ph = max(4, Int((H * px).rounded(.up)))
        guard let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return .empty }

        // one big heap, and lesser ones shouldering up to it on either side
        let main = rng.range(-0.14, 0.14) * w
        var humps: [(x: Float, w: Float, h: Float)] = [(Float(main), Float(w * rng.range(0.17, 0.25)), Float(h))]
        for side: CGFloat in [-1, 1] {
            let room = w * 0.5 - side * main                                        // as far as the end of the cloud on that side
            humps.append((Float(main + side * room * rng.range(0.28, 0.46)), Float(w * rng.range(0.15, 0.2)), Float(h * rng.range(0.5, 0.88))))
            humps.append((Float(main + side * room * rng.range(0.6, 0.74)), Float(w * rng.range(0.11, 0.15)), Float(h * rng.range(0.28, 0.56))))
        }
        humps.append((Float(main * 0.4), Float(w * 0.47), Float(h * 0.3)))          // the slab it all stands on
        let big = Float(h * rng.range(0.24, 0.32)), small = big * 0.46, tiny = big * 0.2
        let s0 = rng.next(), s1 = rng.next(), s2 = rng.next()

        /// Round bumps packed together, one to a cell: 1 on top of a bump, 0 in the crease between them.
        func bumps(_ x: Float, _ y: Float, _ cell: Float, _ seed: UInt64) -> Float {
            let gx = x / cell, gy = y / cell, ix = Int(gx.rounded(.down)), iy = Int(gy.rounded(.down))
            var near: Float = 4
            for j in (iy - 1)...(iy + 1) {
                for i in (ix - 1)...(ix + 1) {
                    let n = i &* 7919 &+ j &* 104729
                    let dx = Float(i) + Float(hash01(n, seed)) - gx, dy = Float(j) + Float(hash01(n &+ 1, seed &+ 77)) - gy
                    near = min(near, dx * dx + dy * dy)
                }
            }
            return max(0, 1 - near)
        }

        var z = [Float](repeating: 0, count: pw * ph), cover = z, nook = z
        let fh = Float(h)
        for j in 0..<ph {
            let y = Float(H * (1 - (CGFloat(j) + 0.5) / CGFloat(ph)) - foot)
            for i in 0..<pw {
                let x = Float(W * (CGFloat(i) + 0.5) / CGFloat(pw) - W / 2)
                var f: Float = -9
                for m in humps {
                    let dx = (x - m.x) / m.w, dy = max(0, y) / m.h
                    let v = 1 - dx * dx - dy * dy
                    f = max(f, v)
                }
                if f < -0.9 { continue }
                let b0 = bumps(x, y * 1.1, big, s0), b1 = bumps(x, y * 1.1, small, s1)
                let d = f + 0.36 * (b0 - 0.76) + 0.14 * (b1 - 0.7)
                let o = j * pw + i
                cover[o] = d
                guard d > 0 else { continue }
                let b2 = bumps(x, y, tiny, s2)
                z[o] = min(1, d * 1.6).squareRoot() * fh * 0.3 + b0 * big * 0.62 + b1 * small * 0.42 + b2 * tiny * 0.34
                nook[o] = 0.6 * b0 + 0.4 * b1
            }
        }
        // it is vapour, not plaster
        soften(&z, pw, ph, radius: max(1, Int((h * 0.022 * px).rounded())))
        soften(&nook, pw, ph, radius: max(1, Int((h * 0.03 * px).rounded())))
        soften(&cover, pw, ph, radius: max(1, Int((h * 0.012 * px).rounded())))

        let bpr = ctx.bytesPerRow, buf = raw.assumingMemoryBound(to: UInt8.self), fpx = Float(px)
        var lx = Float(paint.from.x), ly = Float(paint.from.y), lz: Float = 0.62
        let ll = (lx * lx + ly * ly + lz * lz).squareRoot()
        lx /= ll; ly /= ll; lz /= ll
        for j in 0..<ph {
            let y = Float(H * (1 - (CGFloat(j) + 0.5) / CGFloat(ph)) - foot)
            let row = buf + j * bpr
            for i in 0..<pw {
                let o = j * pw + i
                // a soft edge above, and a softer one underneath, where it is cut off flat
                let a = smooth(0, 0.2, CGFloat(cover[o])) * smooth(-0.02, 0.1, CGFloat(y / fh) + 0.03 * CGFloat(nook[o]))
                if a < 0.004 { continue }
                let i0 = max(0, i - 1), i1 = min(pw - 1, i + 1), j0 = max(0, j - 1), j1 = min(ph - 1, j + 1)
                let zx = (z[j * pw + i1] - z[j * pw + i0]) * fpx * 0.5, zy = (z[j0 * pw + i] - z[j1 * pw + i]) * fpx * 0.5
                let n = 1 / (zx * zx + zy * zy + 1).squareRoot()
                let lam = max(0, (-zx * lx - zy * ly + lz) * n)
                let up = max(0, min(1, y / fh))
                let tone = CGFloat(0.54 * lam + 0.20 * nook[o]) + 0.52 * smooth(-0.1, 0.62, CGFloat(up)) - 0.28
                let c = tone < 0.5 ? paint.shade.mix(paint.body, smooth(0.08, 0.5, tone)) : paint.body.mix(paint.light, smooth(0.5, 0.86, tone))
                let p = row + i * 4
                p[0] = UInt8(max(0, min(255, c.b * a * 255 + 0.5)))
                p[1] = UInt8(max(0, min(255, c.g * a * 255 + 0.5)))
                p[2] = UInt8(max(0, min(255, c.r * a * 255 + 0.5)))
                p[3] = UInt8(max(0, min(255, a * 255 + 0.5)))
            }
        }
        guard let img = ctx.makeImage() else { return .empty }
        return Bitmap(image: img, size: CGSize(width: W, height: H))
    }

    /// Blurs a field of numbers: a running mean along the rows and then the columns, twice over.
    private static func soften(_ v: inout [Float], _ w: Int, _ h: Int, radius r: Int) {
        guard r > 0, w > 2 * r + 2, h > 2 * r + 2 else { return }
        var line = [Float](repeating: 0, count: max(w, h))
        v.withUnsafeMutableBufferPointer { p in
            func pass(_ start: Int, _ step: Int, _ n: Int) {
                var sum: Float = 0
                for k in -r...r { sum += p[start + max(0, min(n - 1, k)) * step] }
                for k in 0..<n {
                    line[k] = sum / Float(2 * r + 1)
                    sum += p[start + min(n - 1, k + r + 1) * step] - p[start + max(0, k - r) * step]
                }
                for k in 0..<n { p[start + k * step] = line[k] }
            }
            for _ in 0..<2 {
                for j in 0..<h { pass(j * w, 1, w) }
                for i in 0..<w { pass(i, w, h) }
            }
        }
    }

    // MARK: - Cover

    /// Noise that repeats sideways: a lattice of random heights, `cells` to one repeat.
    private final class Lattice {
        let cells: Int, rows: Int
        let v: [Float]
        init(cells: Int, rows: Int, rng: inout RNG) {
            self.cells = cells
            self.rows = rows
            v = (0..<(cells * rows)).map { _ in Float(rng.unit()) }
        }
        /// `x` in repeats (any amount), `y` in rows.
        @inline(__always) func at(_ x: Float, _ y: Float) -> Float {
            let fx = x * Float(cells), x0 = fx.rounded(.down), y0 = y.rounded(.down)
            var tx = fx - x0, ty = y - y0
            tx = tx * tx * (3 - 2 * tx)
            ty = ty * ty * (3 - 2 * ty)
            var i = Int(x0) % cells
            if i < 0 { i += cells }
            let i1 = i + 1 == cells ? 0 : i + 1
            var j = Int(y0) % rows
            if j < 0 { j += rows }
            let j1 = j + 1 == rows ? 0 : j + 1
            return v.withUnsafeBufferPointer { p in
                let a = p[j * cells + i], b = p[j * cells + i1], c = p[j1 * cells + i], d = p[j1 * cells + i1]
                return (a + (b - a) * tx) * (1 - ty) + (c + (d - c) * tx) * ty
            }
        }
    }

    /// Paints a picture `period` wide point by point. `f` is given x in repeats and the height on the screen.
    private static func paint(height: CGFloat, y0: CGFloat, px: CGFloat, _ f: (Float, Float) -> (c: RGBA, a: CGFloat)) -> Bitmap {
        let pw = max(2, Int((period * px).rounded(.up))), ph = max(2, Int((height * px).rounded(.up)))
        guard let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: sRGBSpace, bitmapInfo: bitmapInfo),
              let raw = ctx.data else { return .empty }
        let bpr = ctx.bytesPerRow, buf = raw.assumingMemoryBound(to: UInt8.self)
        var seed: UInt32 = 0x9E3779B9
        for j in 0..<ph {
            let row = buf + j * bpr
            let y = Float(y0 + height * (1 - (CGFloat(j) + 0.5) / CGFloat(ph)))
            for i in 0..<pw {
                let (c, a) = f((Float(i) + 0.5) / Float(pw), y)
                let o = i * 4
                if a <= 0.002 { continue }
                seed ^= seed << 13; seed ^= seed >> 17; seed ^= seed << 5
                let n = (CGFloat(seed & 0xFFFF) / 65536 - 0.5) + (CGFloat((seed >> 16) & 0xFFFF) / 65536 - 0.5)
                let av = min(255, a * 255 + 0.5)
                row[o] = UInt8(max(0, min(av, c.b * a * 255 + n + 0.5)))
                row[o + 1] = UInt8(max(0, min(av, c.g * a * 255 + n + 0.5)))
                row[o + 2] = UInt8(max(0, min(av, c.r * a * 255 + n + 0.5)))
                row[o + 3] = UInt8(av)
            }
        }
        guard let img = ctx.makeImage() else { return .empty }
        return Bitmap(image: img, size: CGSize(width: period, height: height))
    }

    /// High wisps: noise drawn out into fibres.
    private static func cirrus(_ b: Band, scale: CGFloat, rng: inout RNG) -> Bitmap {
        let patch = Lattice(cells: 5, rows: 16, rng: &rng), warp = Lattice(cells: 7, rows: 16, rng: &rng)
        let coarse = Lattice(cells: 16, rows: 64, rng: &rng), fine = Lattice(cells: 30, rows: 128, rng: &rng), hair = Lattice(cells: 44, rows: 256, rng: &rng)
        let c: RGBA
        switch Env.daypart {
        case .day: c = RGBA(0xFFFFFF)
        case .dawn: c = RGBA(0xFFD9CC)
        case .dusk: c = RGBA(0xFFA488)
        case .night: c = Light.cloudTop
        }
        let most: CGFloat = Env.isDay ? 0.46 : 0.5
        let y0 = Float(b.y), h = Float(b.height)
        return paint(height: b.height, y0: b.y, px: max(0.3, min(scale, 2) * 0.42)) { x, y in
            let t = (y - y0) / h
            let v = t + (warp.at(x, t * 3) - 0.5) * 0.22
            let cover = smooth(0.5, 0.95, CGFloat(patch.at(x + 0.03 * t, v * 3.2)))
            if cover < 0.01 { return (c, 0) }
            let fibres = 0.45 * coarse.at(x + t * 0.05, v * 15) + 0.33 * fine.at(x + t * 0.08, v * 40) + 0.22 * hair.at(x + t * 0.1, v * 90)
            return (c, cover * smooth(0.36, 0.78, CGFloat(fibres)) * smooth(0, 0.18, CGFloat(t)) * smooth(1, 0.9, CGFloat(t)) * most)
        }
    }

    /// A lid of cloud seen from underneath, drawn out toward the horizon as it gets further away.
    private static func cover(_ b: Band, scale: CGFloat, rng: inout RNG) -> Bitmap {
        let storm = Env.weather.thunder, kind = b.kind
        let shape = Lattice(cells: 6, rows: 32, rng: &rng), warp = Lattice(cells: storm ? 9 : 5, rows: 32, rng: &rng)
        let o1 = Lattice(cells: storm ? 13 : 9, rows: 64, rng: &rng), o2 = Lattice(cells: storm ? 29 : 21, rows: 64, rng: &rng), o3 = Lattice(cells: storm ? 61 : 47, rows: 128, rng: &rng)
        let p = coverPaint, twist: Float = storm ? 0.9 : 0.5
        return paint(height: b.height, y0: b.y, px: max(0.3, min(scale, 2) * 0.36)) { x, y in
            let t = max(0, (y - 560) / 440)                                      // 0 at the rooftops, 1 overhead
            let far = 1 / (t + 0.16)                                            // how far off that bit of it is
            let bend = warp.at(x, far * 1.1) - 0.5
            let v = far * 1.5 + bend * twist, u = x + bend * 0.02
            func belly(_ n: Float) -> Float { abs(2 * n - 1) }                  // rounded below, with creases between
            let d: Float
            if storm {
                d = 0.42 * shape.at(u, v * 0.8) + 0.30 * belly(o1.at(u, v * 1.7)) + 0.18 * belly(o2.at(u, v * 3.3)) + 0.10 * belly(o3.at(u, v * 6.5))
            } else {
                d = 0.40 * shape.at(u, v * 1.1) + 0.32 * o1.at(u, v * 2.2) + 0.18 * o2.at(u, v * 4.2) + 0.10 * o3.at(u, v * 8)
            }
            let dark = storm ? smooth(0.16, 0.52, CGFloat(d)) : smooth(0.3, 0.68, CGFloat(d))
            let up = CGFloat(t)
            let c = p.lowLight.mix(p.lowDark, dark).mix(p.light.mix(p.dark, dark), smooth(0, 0.75, up))
            switch kind {
            case .lid:
                // it thins out into the haze behind the rooftops
                return (SkyArt.color(at: CGFloat(y) / 1000).mix(c, smooth(520, 610, CGFloat(y))), smooth(480, 540, CGFloat(y)))
            case .broken:
                let gap = smooth(0.40, 0.56, CGFloat(d))
                return (c.mix(p.light, 0.5 * (1 - gap)), gap * 0.94 * smooth(540, 700, CGFloat(y)))
            default:
                let e = CGFloat(d)
                let scrap = storm ? smooth(0.40, 0.66, e) : smooth(0.5, 0.72, e)
                return (c.mix(p.dark, 0.5), scrap * (storm ? 0.85 : 0.5) * smooth(0.02, 0.3, up))
            }
        }
    }

    /// A bank of fog, or of blown snow if it is `streaky`, drifting with the wind. `thick` is how solid the heart of it is.
    static func mist(y: CGFloat, height: CGFloat, thick: CGFloat, whole: Bool = false, tint: RGBA, speed: CGFloat, streaky: Bool = false, wu: CGFloat, scale: CGFloat, rng: inout RNG) -> CALayer {
        let a = Lattice(cells: streaky ? 9 : 6, rows: 16, rng: &rng), b = Lattice(cells: streaky ? 21 : 14, rows: 32, rng: &rng), c = Lattice(cells: streaky ? 46 : 33, rows: 64, rng: &rng)
        let hf = Float(height)
        let bmp = paint(height: height, y0: 0, px: streaky ? 0.5 : 0.22) { x, yy in
            let t = yy / hf
            let lean = streaky ? t * 0.02 : 0
            let d = CGFloat(0.5 * a.at(x + lean, t * (streaky ? 2 : 1.6)) + 0.32 * b.at(x + lean, t * (streaky ? 7 : 3)) + 0.18 * c.at(x + lean, t * (streaky ? 15 : 6)))
            // nothing at the top, and at the bottom only a soft edge
            let shape = smooth(1, 0.35, CGFloat(t) + 0.3 * (0.5 - d)) * smooth(0, 0.22, CGFloat(t))
            return (tint, shape * (whole ? 0.45 + 0.55 * smooth(0.25, 0.75, d) : smooth(streaky ? 0.44 : 0.3, streaky ? 0.8 : 0.72, d)) * thick)
        }
        let holder = plainLayer()
        holder.position = P(0, y)
        holder.addSublayer(repeated(bmp, height: height, wu: wu))
        slide(holder, speed: speed, rng: &rng)
        return holder
    }

    private typealias CoverPaint = (light: RGBA, dark: RGBA, lowLight: RGBA, lowDark: RGBA)
    /// Overhead and down by the horizon: where the lid is thin, and where it is thick.
    private static var coverPaint: CoverPaint {
        let w = Env.weather, wet = w.precip == .rain || w.precip == .sleet
        switch Env.daypart {
        case .day:
            if w.thunder { return (RGBA(0x75818F), RGBA(0x414A58), RGBA(0xA9B3B8), RGBA(0x66727E)) }
            if wet { return (RGBA(0x8E9AA6), RGBA(0x667280), RGBA(0xB6BFC6), RGBA(0x929EA9)) }
            if w.precip == .snow { return (RGBA(0xA6B0BA), RGBA(0x828E9B), RGBA(0xD2D8DE), RGBA(0xB2BBC4)) }
            if w.sky == .cloudy { return (RGBA(0xD2DAE2), RGBA(0x8594A6), RGBA(0xE6ECF2), RGBA(0xAEBBC8)) }
            return (RGBA(0x9EAAB6), RGBA(0x73808F), RGBA(0xC8D0D7), RGBA(0xA0ABB6))
        case .dawn:
            if w.thunder || wet { return (RGBA(0x77748A), RGBA(0x4C4C64), RGBA(0xC0A2A4), RGBA(0x8A7F92)) }
            if w.sky == .cloudy { return (RGBA(0xB6A6C4), RGBA(0x6E74A0), RGBA(0xFFDCC4), RGBA(0xC89CA8)) }
            return (RGBA(0x8E88A0), RGBA(0x5E5F7C), RGBA(0xE0B8AC), RGBA(0x9F8C9C))
        case .dusk:
            if w.thunder || wet { return (RGBA(0x5E5870), RGBA(0x38384E), RGBA(0xB4848A), RGBA(0x705E78)) }
            if w.sky == .cloudy { return (RGBA(0xA0709A), RGBA(0x4C4478), RGBA(0xFFB078), RGBA(0xB46A7C)) }
            return (RGBA(0x77668A), RGBA(0x443F60), RGBA(0xE0947C), RGBA(0x86667E))
        case .night:                                                            // lit from below by the city
            if w.thunder { return (RGBA(0x2A2F46), RGBA(0x12162A), RGBA(0x6E6280), RGBA(0x3A3A5A)) }
            return (RGBA(0x343B5C), RGBA(0x1B2140), RGBA(0x8A7896), RGBA(0x544F76))
        }
    }
}
