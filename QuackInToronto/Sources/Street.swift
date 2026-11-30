import AppKit
import QuartzCore

/// The foreground: a snowy street with lamps, trees and the odd snowman.
/// Planes within the street strip: 0 props, 1 snow bank, 2 light pooled on the snow, 3 halos.
enum StreetArt {

    static let snowTop = RGBA(0xC3D0F5)
    static let ink = RGBA(0x06070F)

    static func groundY(_ ax: CGFloat, _ seed: UInt64) -> CGFloat {
        56 + 20 * noise1(ax / 330, seed) + 7 * noise1(ax / 90, seed &+ 11)
    }

    static func groundTile(absX: CGFloat, width: CGFloat, scale: CGFloat, seed: UInt64) -> Bitmap {
        makeBitmap(width + 2, 112, scale: scale) { ctx in
            var surface: [CGPoint] = []
            var x: CGFloat = 0
            while x < width + 2 {
                surface.append(P(x, groundY(absX - 1 + x, seed)))
                x += 2
            }
            surface.append(P(width + 2, groundY(absX + width + 1, seed)))

            ctx.saveGState()
            ctx.beginPath()
            ctx.addLines(between: [P(0, 0)] + surface + [P(width + 2, 0)])
            ctx.closePath()
            ctx.clip()
            let g = makeGradient([(0, RGBA(0x2B3572)), (0.5, RGBA(0x6D7DC0)), (0.86, RGBA(0xA9B8EA)), (1, snowTop)])
            ctx.drawLinearGradient(g, start: P(0, 0), end: P(0, 102), options: [.drawsAfterEndLocation])
            // a nearer drift, a shade deeper, for some shape
            var drift: [CGPoint] = [P(0, 0)]
            x = 0
            while x <= width + 2 {
                let ax = absX - 1 + x
                drift.append(P(x, groundY(ax, seed) - 16 - 20 * noise1(ax / 170, seed &+ 5)))
                x += 3
            }
            drift.append(P(width + 2, 0))
            fillPoly(ctx, drift, RGBA(0x4A5AA6, 0.34))
            strokeLine(ctx, Array(drift.dropFirst().dropLast()), RGBA(0xDCE6FF, 0.3), 1.0)
            ctx.restoreGState()

            ctx.setLineJoin(.round)
            strokeLine(ctx, surface, RGBA(0xF2F6FF, 0.92), 1.4)
            for i in 0..<Int(width / 9) {                               // glints
                let ax = absX + CGFloat(i) * 9 + 9 * hash01(i &+ Int(absX), seed &+ 3)
                let lx = ax - absX + 1
                let top = groundY(ax, seed)
                let y = top - 2 - (top - 6) * pow(hash01(i &+ Int(absX), seed &+ 4), 1.6)
                fillCircle(ctx, P(lx, y), 0.55, RGBA(0xFFFFFF, 0.25 + 0.6 * hash01(i &+ Int(absX), seed &+ 9)))
            }
        }
    }

    // MARK: Street lamp

    private static var lampCache: [String: Bitmap] = [:]
    private static func cached(_ key: String, _ make: () -> Bitmap) -> Bitmap {
        if let b = lampCache[key] { return b }
        let b = make()
        lampCache[key] = b
        return b
    }

    static func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) {
        let greens = [RGBA(0x1E5A36), RGBA(0x164A2C), RGBA(0x24693F), RGBA(0x10381F)]
        for i in 0..<22 {
            let a = CGFloat(i) / 22 * 2 * .pi
            fillCircle(ctx, P(c.x + cos(a) * radius + r.range(-0.5, 0.5), c.y + sin(a) * radius + r.range(-0.5, 0.5)), radius * 0.36, greens[i % greens.count])
        }
        for i in 0..<6 {
            let a = CGFloat(i) / 6 * 2 * .pi + 0.4
            fillCircle(ctx, P(c.x + cos(a) * radius, c.y + sin(a) * radius), radius * 0.13, RGBA(0xE0323C))
        }
        drawSnow(ctx, along: [P(c.x - radius * 0.8, c.y + radius * 0.9), P(c.x, c.y + radius * 1.25), P(c.x + radius * 0.8, c.y + radius * 0.9)],
                 thick: radius * 0.22, color: snowTop, seed: r.next())
        let b = P(c.x, c.y - radius)
        let red = RGBA(0xD8242F)
        fillPoly(ctx, [b, P(b.x - radius * 0.62, b.y + radius * 0.38), P(b.x - radius * 0.62, b.y - radius * 0.38)], red)
        fillPoly(ctx, [b, P(b.x + radius * 0.62, b.y + radius * 0.38), P(b.x + radius * 0.62, b.y - radius * 0.38)], red)
        fillPoly(ctx, [b, P(b.x - radius * 0.34, b.y - radius * 0.95), P(b.x - radius * 0.04, b.y - radius * 0.8)], red.scaled(0.85))
        fillPoly(ctx, [b, P(b.x + radius * 0.34, b.y - radius * 0.95), P(b.x + radius * 0.04, b.y - radius * 0.8)], red.scaled(0.85))
        fillCircle(ctx, b, radius * 0.17, red.scaled(1.2))
    }

    static func lamp(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let withWreath = r.chance(0.6)
        let key = "\(Int(scale * 100))"
        let body = cached("lamp\(withWreath)-" + key) {
            var wr = RNG(77)
            return makeBitmap(60, 186, scale: scale) { ctx in
                fillPoly(ctx, [P(24, 0), P(36, 0), P(34.5, 10), P(33, 13), P(27, 13), P(25.5, 10)], ink)
                ctx.setFillColor(ink.cg)
                ctx.fill(CGRect(x: 26, y: 13, width: 8, height: 2.5))
                fillPoly(ctx, [P(28.1, 15.5), P(31.9, 15.5), P(31.2, 132), P(28.8, 132)], ink)
                ctx.fill(CGRect(x: 27.4, y: 68, width: 5.2, height: 2.2))
                fillPoly(ctx, [P(28.8, 132), P(31.2, 132), P(34.5, 138), P(25.5, 138)], ink)
                ctx.fill(CGRect(x: 24.3, y: 138, width: 11.4, height: 1.7))
                // the lit lantern
                let glass = [P(25.6, 139.7), P(34.4, 139.7), P(38, 160), P(22, 160)]
                ctx.saveGState()
                ctx.beginPath()
                ctx.addLines(between: glass)
                ctx.closePath()
                ctx.clip()
                let gg = makeGradient([(0, RGBA(0xFFFBEA)), (0.5, RGBA(0xFFE7A8)), (1, RGBA(0xFFB95A))])
                ctx.drawRadialGradient(gg, startCenter: P(30, 149), startRadius: 0, endCenter: P(30, 149), endRadius: 13, options: [.drawsAfterEndLocation])
                ctx.restoreGState()
                strokeLine(ctx, [glass[0], glass[3]], ink, 0.9)
                strokeLine(ctx, [glass[1], glass[2]], ink, 0.9)
                strokeLine(ctx, [P(30, 139.7), P(30, 160)], ink.with(0.7), 0.7)
                fillPoly(ctx, [P(19.5, 160), P(40.5, 160), P(34, 167), P(26, 167)], ink)
                fillPoly(ctx, [P(27, 167), P(33, 167), P(30, 173.5)], ink)
                fillCircle(ctx, P(30, 175), 1.5, ink)
                drawSnow(ctx, along: [P(19.5, 160.3), P(26, 167), P(30, 173.5), P(34, 167), P(40.5, 160.3)], thick: 2.6, color: snowTop, seed: 5)
                // moonlit edge and lamp-lit top of the post
                ctx.setFillColor(RGBA(0x8FA0E8, 0.35).cg)
                ctx.fill(CGRect(x: 28.3, y: 16, width: 0.8, height: 114))
                ctx.setFillColor(RGBA(0xFFC878, 0.3).cg)
                ctx.fill(CGRect(x: 30.6, y: 104, width: 0.8, height: 28))
                if withWreath { wreath(ctx, at: P(30, 100), radius: 8.6, rng: &wr) }
            }
        }
        let halo = cached("halo-" + key) {
            makeBitmap(250, 250, scale: min(scale, 1.5)) { ctx in
                drawGlow(ctx, at: P(125, 125), radius: 125, color: RGBA(0xFFCF8A), alpha: 0.46)
                drawGlow(ctx, at: P(125, 125), radius: 34, color: RGBA(0xFFE9BF), alpha: 0.7)
            }
        }
        let pool = cached("pool-" + key) {
            makeBitmap(340, 60, scale: min(scale, 1.5)) { ctx in
                ctx.translateBy(x: 170, y: 30)
                ctx.scaleBy(x: 1, y: 0.17)
                drawGlow(ctx, at: .zero, radius: 170, color: RGBA(0xFFD9A0), alpha: 0.62)
            }
        }
        let sink: CGFloat = 5
        return [(0, imageLayer(body, origin: P(g.x - 30, g.y - sink))),
                (2, centeredImageLayer(pool, center: P(g.x, g.y - 13))),
                (3, centeredImageLayer(halo, center: P(g.x, g.y - sink + 150)))]
    }

    // MARK: Trees

    /// A bare street tree, snow on its limbs, sometimes wrapped in warm fairy lights.
    static func bareTree(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W: CGFloat = 280, H: CGFloat = 300
        let base = P(W / 2, 3)
        var segs: [(CGPoint, CGPoint, CGFloat, Int)] = []
        func grow(_ p: CGPoint, _ ang: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ depth: Int) {
            let q = P(p.x + cos(ang) * len, p.y + sin(ang) * len)
            segs.append((p, q, wid, depth))
            guard depth > 0 else { return }
            let n = (depth <= 3 && r.chance(0.25)) ? 3 : 2
            for k in 0..<n {
                let side: CGFloat = n == 2 ? (k == 0 ? -1 : 1) : CGFloat(k - 1)
                var na = ang + r.range(0.26, 0.6) * side + r.range(-0.12, 0.12)
                na += (.pi / 2 - na) * 0.13
                grow(q, na, len * r.range(0.66, 0.82), wid * 0.67, depth - 1)
            }
        }
        let size = r.range(0.8, 1.12)
        grow(base, .pi / 2 + r.range(-0.07, 0.07), 66 * size, r.range(5.6, 7.4) * size, 6)

        let lit = r.chance(0.55)
        var lights: [(CGPoint, Int)] = []
        if lit {
            for (p, q, wid, depth) in segs where depth >= 2 {
                let len = hypot(q.x - p.x, q.y - p.y)
                let n = max(1, Int(len / 4.2))
                for i in 0..<n {
                    let t = (CGFloat(i) + r.unit()) / CGFloat(n)
                    let c = lerp(p, q, t)
                    lights.append((P(c.x + r.range(-0.5, 0.5) * wid, c.y + r.range(-0.3, 0.3) * wid), r.int(0, 1)))
                }
            }
        }
        let bmp = makeBitmap(W, H, scale: scale) { ctx in
            ctx.setLineCap(.round)
            for (p, q, wid, _) in segs { strokeLine(ctx, [p, q], ink, max(0.55, wid)) }
            for (p, q, wid, depth) in segs where depth <= 4 {
                let dx = q.x - p.x, dy = q.y - p.y
                let len = max(0.01, hypot(dx, dy))
                guard abs(dx) / len > 0.34 else { continue }             // snow only settles on level limbs
                let off = max(0.5, wid * 0.42)
                strokeLine(ctx, [P(p.x, p.y + off), P(q.x, q.y + off)], snowTop.with(0.92), max(0.6, wid * 0.55))
            }
            ctx.setLineCap(.butt)
            for (p, _) in lights { fillCircle(ctx, p, 0.8, RGBA(0xFFDFA0, 0.5)) }
        }
        var out: Placed = [(0, imageLayer(bmp, origin: P(g.x - base.x, g.y - 6)))]
        if lit {
            for grp in 0..<2 {
                let lb = makeBitmap(W, H, scale: scale) { ctx in
                    for (p, gq) in lights where gq == grp {
                        drawGlow(ctx, at: p, radius: 4.6, color: RGBA(0xFFC870), alpha: 0.5)
                        fillCircle(ctx, p, 0.85, RGBA(0xFFF3D0))
                    }
                }
                let l = imageLayer(lb, origin: P(g.x - base.x, g.y - 6))
                Anim.pulse(l, lo: 0.3, hi: 1, period: CFTimeInterval(r.range(2.8, 4.6)), phase: grp == 0 ? 0 : 0.5)
                out.append((0, l))
            }
        }
        return out
    }

    /// An evergreen, boughs heavy with snow. `decorated` adds coloured lights and a star.
    static func fir(at g: CGPoint, height: CGFloat, decorated: Bool, grand: Bool, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let halfW = height * r.range(0.25, 0.31)
        let pad: CGFloat = grand ? 36 : 14
        let W = halfW * 2 + pad * 2, H = height + pad * 2
        let cx = W / 2
        let trunk = height * 0.07
        let n = max(4, Int(height / (grand ? 26 : 20)))
        let step = (height - trunk) / CGFloat(n)
        var tiersOut: [(CGFloat, CGFloat, CGFloat)] = []          // y0, tier height, half-width
        var lights: [(CGPoint, RGBA, Int)] = []
        let colors = BuildingArt.bulbColors

        let bmp = makeBitmap(W, H, scale: scale) { ctx in
            ctx.setFillColor(RGBA(0x0B0A10).cg)
            ctx.fill(CGRect(x: cx - height * 0.022, y: 0, width: height * 0.044, height: trunk + step * 0.5))
            for i in 0..<n {
                let y0 = trunk + CGFloat(i) * step
                let th = step * 1.85
                let hw = halfW * pow(1 - CGFloat(i) / CGFloat(n), 0.92) + height * 0.02
                tiersOut.append((y0, th, hw))
                let lean = r.range(-0.03, 0.03) * hw
                let apex = P(cx + lean, min(height, y0 + th))
                var pts: [CGPoint] = [apex, P(cx + hw, y0)]
                let teeth = max(3, Int(hw / (grand ? 9 : 6.5)))
                for j in 1..<(teeth * 2) {
                    let t = CGFloat(j) / CGFloat(teeth * 2)
                    pts.append(P(cx + hw - 2 * hw * t, y0 + (j % 2 == 1 ? th * r.range(0.13, 0.2) : r.range(-0.02, 0.03) * th)))
                }
                pts.append(P(cx - hw, y0))
                ctx.saveGState()
                ctx.beginPath()
                ctx.addLines(between: pts)
                ctx.closePath()
                ctx.clip()
                let gg = makeGradient([(0, RGBA(0x08201C)), (0.55, RGBA(0x0F332B)), (1, RGBA(0x154238))])
                ctx.drawLinearGradient(gg, start: P(cx - hw, 0), end: P(cx + hw, 0), options: [])
                // snow lying on the upper side of the bough
                if r.chance(0.92) {
                    let sh = hw * r.range(0.8, 0.92)
                    var snow: [CGPoint] = [P(apex.x, apex.y + 2), P(cx + sh, y0 + th * 0.2)]
                    let scallops = max(3, Int(sh / 5))
                    for j in 1..<(scallops * 2) {
                        let t = CGFloat(j) / CGFloat(scallops * 2)
                        snow.append(P(cx + sh - 2 * sh * t, y0 + th * (j % 2 == 1 ? r.range(0.3, 0.42) : r.range(0.2, 0.27))))
                    }
                    snow.append(P(cx - sh, y0 + th * 0.2))
                    fillPoly(ctx, snow, RGBA(0xC9D6F8, 0.93))
                    ctx.setFillColor(RGBA(0x5E6EB5, 0.35).cg)          // shaded side
                    ctx.fill(CGRect(x: cx + hw * 0.25, y: y0, width: hw, height: th))
                }
                ctx.restoreGState()
                if decorated {
                    for _ in 0..<max(2, Int(hw / (grand ? 5.5 : 7))) {
                        let p = P(cx + r.range(-0.86, 0.86) * hw, y0 + th * r.range(0.04, 0.2))
                        lights.append((p, grand && r.chance(0.3) ? RGBA(0xFFE2A0) : r.pick(colors), r.int(0, 1)))
                    }
                }
            }
            drawSnow(ctx, along: [P(cx - 3, height - 3), P(cx, height + 1), P(cx + 3, height - 3)], thick: 2, color: snowTop, seed: r.next())
            for (p, c, _) in lights { fillCircle(ctx, p, grand ? 1.5 : 1.15, c.with(0.55)) }
            if decorated {
                let s: CGFloat = grand ? 11 : 5.5
                let c = P(cx, height + s * 0.5)
                drawGlow(ctx, at: c, radius: s * 3.2, color: RGBA(0xFFD76A), alpha: 0.7)
                var star: [CGPoint] = []
                for i in 0..<10 {
                    let a = CGFloat(i) / 10 * 2 * .pi + .pi / 2
                    let rad = i % 2 == 0 ? s : s * 0.42
                    star.append(P(c.x + cos(a) * rad, c.y + sin(a) * rad))
                }
                fillPoly(ctx, star, RGBA(0xFFF0A8))
            }
        }
        let origin = P(g.x - cx, g.y - 5)
        var out: Placed = [(0, imageLayer(bmp, origin: origin))]
        if decorated {
            for grp in 0..<2 {
                let lb = makeBitmap(W, H, scale: scale) { ctx in
                    for (p, c, gq) in lights where gq == grp {
                        drawGlow(ctx, at: p, radius: grand ? 9 : 6.5, color: c, alpha: 0.6)
                        fillCircle(ctx, p, grand ? 1.6 : 1.2, c.mix(.white, 0.5))
                    }
                }
                let l = imageLayer(lb, origin: origin)
                Anim.pulse(l, lo: 0.18, hi: 1, period: CFTimeInterval(r.range(2.2, 3.6)), phase: grp == 0 ? 0 : 0.5)
                out.append((0, l))
            }
            if grand {
                let halo = makeBitmap(300, 300, scale: min(scale, 1.2)) { ctx in
                    drawGlow(ctx, at: P(150, 150), radius: 150, color: RGBA(0xFFD98A), alpha: 0.34)
                }
                let hl = centeredImageLayer(halo, center: P(g.x, g.y - 5 + height * 0.55))
                hl.bounds = CGRect(x: 0, y: 0, width: height * 1.1, height: height * 1.5)
                out.append((3, hl))
            }
        }
        return out
    }

    // MARK: Small company

    static func snowman(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let flip: CGFloat = r.chance(0.5) ? -1 : 1
        let bmp = makeBitmap(70, 74, scale: scale) { ctx in
            if flip < 0 {
                ctx.translateBy(x: 70, y: 0)
                ctx.scaleBy(x: -1, y: 1)
            }
            let balls: [(CGPoint, CGFloat)] = [(P(35, 13), 14), (P(35, 32), 10.2), (P(35, 46.5), 7)]
            let twig = RGBA(0x1B1210)
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(27, 34), P(13, 42)], twig, 1.1)
            strokeLine(ctx, [P(16, 40.3), P(12, 45.5)], twig, 0.8)
            strokeLine(ctx, [P(43, 34), P(58, 40)], twig, 1.1)
            strokeLine(ctx, [P(54, 38.5), P(59, 44)], twig, 0.8)
            for (c, rad) in balls {
                ctx.saveGState()
                ctx.addEllipse(in: CGRect(x: c.x - rad, y: c.y - rad, width: rad * 2, height: rad * 2))
                ctx.clip()
                let gg = makeGradient([(0, RGBA(0xF3F7FF)), (0.6, RGBA(0xC4D1F4)), (1, RGBA(0x6F80C4))])
                ctx.drawRadialGradient(gg, startCenter: P(c.x - rad * 0.35, c.y + rad * 0.4), startRadius: 0,
                                       endCenter: c, endRadius: rad * 1.25, options: [.drawsAfterEndLocation])
                ctx.restoreGState()
            }
            let red = RGBA(0xD12A34)
            ctx.setFillColor(red.cg)                                      // scarf
            ctx.fill(CGRect(x: 28.2, y: 39.6, width: 13.6, height: 3.2))
            fillPoly(ctx, [P(38, 40), P(41.5, 40), P(43, 30), P(39.5, 30.5)], red.scaled(0.86))
            let coal = RGBA(0x0A0A12)
            fillCircle(ctx, P(32.4, 48.6), 0.85, coal)
            fillCircle(ctx, P(37, 48.6), 0.85, coal)
            fillPoly(ctx, [P(34.2, 46.6), P(34.2, 45), P(26.5, 45.4)], RGBA(0xFF8A2A))
            for y: CGFloat in [35, 31, 27] { fillCircle(ctx, P(35, y), 0.8, coal) }
            ctx.setFillColor(coal.cg)                                     // hat
            ctx.fill(CGRect(x: 27.5, y: 52, width: 15, height: 1.6))
            ctx.fill(CGRect(x: 30.2, y: 53, width: 9.6, height: 9))
            ctx.setFillColor(red.cg)
            ctx.fill(CGRect(x: 30.2, y: 53.6, width: 9.6, height: 1.8))
            drawSnow(ctx, along: [P(30, 62), P(40, 62)], thick: 1.8, color: snowTop, seed: 3)
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 35, g.y - 5)))]
    }

    static func bench(at g: CGPoint, scale: CGFloat) -> Placed {
        let key = "bench-\(Int(scale * 100))"
        let bmp = cached(key) {
            makeBitmap(64, 42, scale: scale) { ctx in
                ctx.setFillColor(ink.cg)
                for x: CGFloat in [9, 52] {
                    ctx.fill(CGRect(x: x, y: 0, width: 2.4, height: 18))
                    ctx.fill(CGRect(x: x + 1, y: 16, width: 2, height: 19))
                }
                ctx.fill(CGRect(x: 5, y: 16, width: 54, height: 2.6))
                for y: CGFloat in [23, 28, 33] { ctx.fill(CGRect(x: 8, y: y, width: 48, height: 2.4)) }
                drawSnow(ctx, along: [P(5, 18.6), P(59, 18.6)], thick: 3.4, color: snowTop, seed: 21, highlight: true)
                drawSnow(ctx, along: [P(8, 35.4), P(56, 35.4)], thick: 2.6, color: snowTop, seed: 22)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 32, g.y - 5)))]
    }

    // MARK: Street furniture

    /// The roadway between the shops and the kerb: packed snow with the streetcar tracks showing through.
    static func road(wu: CGFloat, scale: CGFloat) -> CALayer {
        let h = Layout.nearBase + 6
        let bmp = makeBitmap(64, h, scale: scale) { ctx in
            vGradient(ctx, R(0, 0, 64, h), [(0, RGBA(0x36468A)), (0.5, RGBA(0x6272B4)), (0.86, RGBA(0x8E9FD8)), (1, RGBA(0xB4C2EE))])
            fillRect(ctx, R(0, h - 1.2, 64, 1.2), RGBA(0xE6EEFF, 0.8))
            fillRect(ctx, R(0, Layout.nearBase - 9, 64, 1.4), RGBA(0x283270, 0.4))        // the kerb
            for y in [Layout.railY, Layout.railY - 6.5] {
                fillRect(ctx, R(0, y, 64, 1.1), RGBA(0x1A2250, 0.6))
                fillRect(ctx, R(0, y + 1.1, 64, 0.5), RGBA(0xDCE6FF, 0.4))
            }
        }
        let l = imageLayer(bmp, origin: .zero)
        l.bounds = CGRect(x: 0, y: 0, width: wu, height: h)
        return l
    }

    /// A red street letter box.
    static func mailbox(at g: CGPoint, scale: CGFloat) -> Placed {
        let bmp = cached("mailbox-\(Int(scale * 100))") {
            makeBitmap(26, 40, scale: scale) { ctx in
                let red = RGBA(0xC8202C)
                fillRect(ctx, R(7, 0, 1.8, 8), ink)
                fillRect(ctx, R(17.2, 0, 1.8, 8), ink)
                fillRound(ctx, R(4.5, 7, 17, 24), 3.2, red)
                fillRect(ctx, R(4.5, 7, 17, 11), red.scaled(0.8))
                fillRect(ctx, R(4.5, 18, 17, 1.7), RGBA(0xF2F2F2))
                fillRect(ctx, R(7.5, 23.4, 11, 2.3), RGBA(0x0A0A12))
                fillRect(ctx, R(5, 8, 1.4, 21), RGBA(0xFFB0A8, 0.35))
                drawSnow(ctx, along: [P(4, 28.5), P(8.5, 31), P(17.5, 31), P(22, 28.5)], thick: 3.2, color: snowTop, seed: 9, highlight: true)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 13, g.y - 5)))]
    }

    static func hydrant(at g: CGPoint, scale: CGFloat) -> Placed {
        let bmp = cached("hydrant-\(Int(scale * 100))") {
            makeBitmap(18, 24, scale: scale) { ctx in
                let c = RGBA(0xD0A020)
                fillRect(ctx, R(5.4, 0, 7.2, 13.5), c)
                fillRect(ctx, R(4.2, 4, 9.6, 1.6), c.scaled(0.75))
                fillRect(ctx, R(2.8, 8.2, 12.4, 3), c.scaled(0.85))
                fillRound(ctx, R(4.6, 12.4, 8.8, 5), 2.5, RGBA(0xC8202C))
                fillRect(ctx, R(10.2, 0, 2.4, 13.5), RGBA(0x000008, 0.25))
                drawSnow(ctx, along: [P(4.6, 16.4), P(9, 18.2), P(13.4, 16.4)], thick: 2.8, color: snowTop, seed: 14, highlight: true)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 9, g.y - 5)))]
    }

    /// A streetcar stop: a white pole banded in red.
    static func stopPole(at g: CGPoint, scale: CGFloat) -> Placed {
        let bmp = cached("stop-\(Int(scale * 100))") {
            makeBitmap(22, 92, scale: scale) { ctx in
                fillRect(ctx, R(10, 0, 2, 84), RGBA(0x8A94BC))
                fillRect(ctx, R(10, 52, 2, 32), RGBA(0xE8ECF6))
                fillRect(ctx, R(10, 60, 2, 5), RGBA(0xD8202C))
                fillRect(ctx, R(10, 72, 2, 5), RGBA(0xD8202C))
                fillRound(ctx, R(4.5, 68, 13, 17), 1.6, RGBA(0xF2F2F2))
                fillRound(ctx, R(5.8, 76.5, 10.4, 7), 1.2, RGBA(0xD8202C))
                fillRect(ctx, R(6.8, 70.4, 8.4, 0.9), RGBA(0x1A1A22))
                fillRect(ctx, R(6.8, 72.4, 6, 0.9), RGBA(0x1A1A22))
                drawSnow(ctx, along: [P(4, 85), P(18, 85)], thick: 2.6, color: snowTop, seed: 17)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 11, g.y - 5)))]
    }
}
