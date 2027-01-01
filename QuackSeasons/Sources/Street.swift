import AppKit
import QuartzCore

/// The foreground: the verge at the kerb with lamps, trees, and the odd snowman when there is snow.
/// Planes within the street strip: 0 props, 1 snow bank, 2 light pooled on the snow, 3 halos.
enum StreetArt {

    static let snowTop = RGBA(0xC3D0F5)
    /// Painted iron, and anything else seen only as a shape after dark.
    static var ink: RGBA { Daylit.near(RGBA(0x06070F), RGBA(0x262C32)) }

    static func groundY(_ ax: CGFloat, _ seed: UInt64) -> CGFloat {
        56 + 20 * noise1(ax / 330, seed) + 7 * noise1(ax / 90, seed &+ 11)
    }

    static func groundTile(absX: CGFloat, width: CGFloat, scale: CGFloat, seed: UInt64) -> Bitmap {
        let look = Env.dressing.verge, dusted = Env.snowy && !look.glints
        return makeBitmap(width + 2, 112, scale: scale, tone: Light.near) { ctx in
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
            let g = makeGradient([(0, look.bottom), (0.5, look.middle), (0.86, look.upper), (1, look.top)])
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
            fillPoly(ctx, drift, look.middle.scaled(0.7).with(0.34))
            strokeLine(ctx, Array(drift.dropFirst().dropLast()), look.rim.with(0.3), 1.0)
            ctx.restoreGState()

            ctx.setLineJoin(.round)
            strokeLine(ctx, surface, (dusted ? snowTop : look.rim).with(0.92), dusted ? 4 : 1.4)
            Env.dressing.litter(ctx, width: width + 2, absX: absX, seed: seed, park: false) { groundY(absX - 1 + $0, seed) }
            for i in 0..<(look.glints ? Int(width / 9) : 0) {                               // glints
                let ax = absX + CGFloat(i) * 9 + 9 * hash01(i &+ Int(absX), seed &+ 3)
                let lx = ax - absX + 1
                let top = groundY(ax, seed)
                let y = top - 2 - (top - 6) * pow(hash01(i &+ Int(absX), seed &+ 4), 1.6)
                fillCircle(ctx, P(lx, y), 0.55, RGBA(0xFFFFFF, 0.25 + 0.6 * hash01(i &+ Int(absX), seed &+ 9)))
            }
        }
    }

    // MARK: Street lamp

    private static func cached(_ key: String, _ make: () -> Bitmap) -> Bitmap { ArtCache.bitmap(key, make) }

    /// Whatever is hung on doors and lamp posts at this time of year.
    static func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) { Env.dressing.wreath(ctx, at: c, radius: radius, rng: &r) }

    static func evergreenWreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) {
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
            let lit = Light.lamp > 0.4
            return makeBitmap(60, 186, scale: scale, tone: Light.near) { ctx in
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
                let gg = lit ? makeGradient([(0, RGBA(0xFFFBEA)), (0.5, RGBA(0xFFE7A8)), (1, RGBA(0xFFB95A))])
                             : makeGradient([(0, Light.daylit(0xE9F0F2)), (1, Light.daylit(0xAFC3CE))])
                ctx.drawRadialGradient(gg, startCenter: P(30, 149), startRadius: 0, endCenter: P(30, 149), endRadius: 13, options: [.drawsAfterEndLocation])
                ctx.restoreGState()
                if !lit {                                                 // the mantle, and the sky in the glass
                    fillRect(ctx, R(28.8, 139.7, 2.4, 7), Light.daylit(0xF6F2E4))
                    fillPoly(ctx, [P(26.6, 141), P(28, 141), P(26.6, 159), P(23.6, 159)], RGBA(0xFFFFFF, 0.5))
                }
                strokeLine(ctx, [glass[0], glass[3]], ink, 0.9)
                strokeLine(ctx, [glass[1], glass[2]], ink, 0.9)
                strokeLine(ctx, [P(30, 139.7), P(30, 160)], ink.with(0.7), 0.7)
                fillPoly(ctx, [P(19.5, 160), P(40.5, 160), P(34, 167), P(26, 167)], ink)
                fillPoly(ctx, [P(27, 167), P(33, 167), P(30, 173.5)], ink)
                fillCircle(ctx, P(30, 175), 1.5, ink)
                drawSnow(ctx, along: [P(19.5, 160.3), P(26, 167), P(30, 173.5), P(34, 167), P(40.5, 160.3)], thick: 2.6, color: snowTop, seed: 5)
                // moonlit edge and lamp-lit top of the post
                ctx.setFillColor((Env.isDay ? RGBA(0xFFFFFF, 0.28) : RGBA(0x8FA0E8, 0.35)).cg)
                ctx.fill(CGRect(x: 28.3, y: 16, width: 0.8, height: 114))
                ctx.setFillColor(RGBA(0xFFC878, 0.3 * Light.lamp).cg)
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

        let lit = r.chance(Env.holiday == .christmas ? 0.55 : 0.2)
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
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            ctx.setLineCap(.round)
            let bark = Daylit.near(RGBA(0x06070F), RGBA(0x51453E)), dust: CGFloat = Env.cover > 0.8 ? 1 : 0.55
            for (p, q, wid, _) in segs { strokeLine(ctx, [p, q], bark, max(0.55, wid)) }
            if Env.isDay {
                for (p, q, wid, depth) in segs where depth >= 3 {            // the sunny side
                    strokeLine(ctx, [P(p.x - wid * 0.26, p.y), P(q.x - wid * 0.2, q.y)], bark.scaled(1.5).with(0.6), wid * 0.24)
                }
            }
            for (p, q, wid, depth) in segs where depth <= 4 && Env.snowy {
                let dx = q.x - p.x, dy = q.y - p.y
                let len = max(0.01, hypot(dx, dy))
                guard abs(dx) / len > 0.34 else { continue }             // snow only settles on level limbs
                let off = max(0.5, wid * 0.42)
                strokeLine(ctx, [P(p.x, p.y + off), P(q.x, q.y + off)], snowTop.with(0.92), max(0.6 * dust, wid * 0.55 * dust))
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
    static func fir(at g: CGPoint, height: CGFloat, decorated wanted: Bool, grand: Bool, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let decorated = wanted && Env.dressing.litEvergreens
        let halfW = height * r.range(0.25, 0.31)
        let pad: CGFloat = grand ? 36 : 14
        let W = halfW * 2 + pad * 2, H = height + pad * 2
        let cx = W / 2
        let trunk = height * 0.07
        let n = max(4, Int(height / (grand ? 26 : 20)))
        let step = (height - trunk) / CGFloat(n)
        var tiersOut: [(CGFloat, CGFloat, CGFloat)] = []          // y0, tier height, half-width
        var lights: [(CGPoint, RGBA, Int)] = []
        let colors = FX.festive
        func needle(_ night: UInt32, _ day: UInt32) -> RGBA { Daylit.near(RGBA(night), RGBA(day)) }
        let powder = Env.cover > 0.8

        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            ctx.setFillColor(Daylit.near(RGBA(0x1E1614), RGBA(0x5A4436)).cg)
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
                let gg = Env.snowy ? makeGradient([(0, needle(0x08201C, 0x2C5A48)), (0.55, needle(0x0F332B, 0x244E3E)), (1, needle(0x154238, 0x1C4033))])
                                   : makeGradient([(0, needle(0x0C2A22, 0x3E7C55)), (0.55, needle(0x174434, 0x2F6847)), (1, needle(0x215542, 0x22523A))])
                ctx.drawLinearGradient(gg, start: P(cx - hw, 0), end: P(cx + hw, 0), options: [])
                if !Env.snowy {                                                // boughs: shaded under the ones above, paler at the tips
                    let shadow = needle(0x04140F, 0x14362A), tip = needle(0x3A7A58, 0x7DB276)
                    vGradient(ctx, R(cx - hw, y0, hw * 2, th), [(0, tip.with(0.3)), (0.22, tip.with(0.06)), (0.36, shadow.with(0)), (0.56, shadow.with(i == n - 1 ? 0 : 0.5)), (1, shadow.with(0))])
                    let sprays = max(7, Int(hw / 2.6))
                    for j in 0..<sprays {
                        let u = (CGFloat(j) + 0.5 + 0.7 * (hash01(j + i * 50, 91) - 0.5)) / CGFloat(sprays) * 2 - 1
                        let foot = P(cx + u * hw * 0.97, y0 + th * (0.02 + 0.07 * hash01(j + i * 50, 92))), head = P(cx + u * hw * 0.42, y0 + th * (0.5 - 0.16 * abs(u)))
                        ctx.setLineCap(.round)
                        strokeLine(ctx, [foot, P(lerp(foot.x, head.x, 0.5), lerp(foot.y, head.y, 0.42)), head], j % 3 == 0 ? shadow.with(0.45) : tip.with(u < 0.2 ? 0.5 : 0.28), grand ? 1.5 : 0.95)
                        ctx.setLineCap(.butt)
                    }
                }
                // snow lying on the upper side of the bough
                if r.chance(0.92) && Env.snowy {
                    let sh = hw * r.range(0.8, 0.92)
                    var snow: [CGPoint] = [P(apex.x, apex.y + 2), P(cx + sh, y0 + th * 0.2)]
                    let scallops = max(3, Int(sh / 5))
                    for j in 1..<(scallops * 2) {
                        let t = CGFloat(j) / CGFloat(scallops * 2)
                        snow.append(P(cx + sh - 2 * sh * t, y0 + th * (j % 2 == 1 ? r.range(0.3, 0.42) : r.range(0.2, 0.27))))
                    }
                    snow.append(P(cx - sh, y0 + th * 0.2))
                    fillPoly(ctx, snow, RGBA(0xC9D6F8, powder ? 0.93 : 0.36))
                    ctx.setFillColor(RGBA(0x5E6EB5, powder ? 0.35 : 0.14).cg)          // shaded side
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
        let bmp = makeBitmap(70, 74, scale: scale, tone: Light.near) { ctx in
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
            makeBitmap(64, 42, scale: scale, tone: Light.near) { ctx in
                ctx.setFillColor(ink.cg)
                for x: CGFloat in [9, 52] {
                    ctx.fill(CGRect(x: x, y: 0, width: 2.4, height: 18))
                    ctx.fill(CGRect(x: x + 1, y: 16, width: 2, height: 19))
                }
                ctx.setFillColor(Daylit.near(RGBA(0x06070F), RGBA(0xA9713F)).cg)          // the slats are wood
                ctx.fill(CGRect(x: 5, y: 16, width: 54, height: 2.6))
                for y: CGFloat in [23, 28, 33] { ctx.fill(CGRect(x: 8, y: y, width: 48, height: 2.4)) }
                if !Env.isNight {
                    let edge = RGBA(0xFFF0D0, 0.35 * Daylit.amount), under = RGBA(0x000008, 0.3 * Daylit.amount)
                    for y: CGFloat in [23, 28, 33] {
                        fillRect(ctx, R(8, y + 1.8, 48, 0.6), edge)
                        fillRect(ctx, R(8, y, 48, 0.5), under)
                    }
                    fillRect(ctx, R(5, 18, 54, 0.6), edge)
                    fillRect(ctx, R(5, 16, 54, 0.7), under)
                    for x: CGFloat in [7, 53] {                                          // iron arms
                        fillRect(ctx, R(x, 24.6, 4.4, 1.3), ink)
                        fillRect(ctx, R(x == 7 ? 7 : 56.2, 18, 1.2, 7), ink)
                    }
                }
                drawSnow(ctx, along: [P(5, 18.6), P(59, 18.6)], thick: 3.4, color: snowTop, seed: 21, highlight: true)
                drawSnow(ctx, along: [P(8, 35.4), P(56, 35.4)], thick: 2.6, color: snowTop, seed: 22)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 32, g.y - 5)))]
    }

    // MARK: Street furniture

    /// The roadway between the shops and the kerb: packed snow with the streetcar tracks showing through, or asphalt with
    /// a concrete sidewalk. The plain bands stand still, since they look the same all along; whatever can be told apart
    /// (joints, patches, a crosswalk) slides by with the shops.
    static func road(wu: CGFloat, scale: CGFloat) -> CALayer {
        let h = Layout.nearBase + 6, edge = Layout.nearBase - 9
        let white = Env.cover > 0.8, dusted = Env.snowy && !white
        let k: CGFloat = Env.raining ? 0.72 : 1
        func sun(_ night: UInt32, _ day: UInt32) -> RGBA { Daylit.near(RGBA(night), RGBA(day)).scaled(k) }
        func powder(_ c: RGBA, _ a: CGFloat) -> RGBA { dusted ? c.mix(snowTop, a) : c }
        // drawn a little wider than the bitmap, so the last column of pixels is as solid as the rest
        let over: CGFloat = 68
        let bmp = makeBitmap(64, h, scale: scale, tone: Light.near) { ctx in
            if white {
                vGradient(ctx, R(0, 0, over, h), [(0, RGBA(0x36468A)), (0.5, RGBA(0x6272B4)), (0.86, RGBA(0x8E9FD8)), (1, RGBA(0xB4C2EE))])
                fillRect(ctx, R(0, h - 1.2, over, 1.2), RGBA(0xE6EEFF, 0.8))
                fillRect(ctx, R(0, edge, over, 1.4), RGBA(0x283270, 0.4))               // the kerb
                for y in [Layout.railY, Layout.railY - 6.5] {
                    fillRect(ctx, R(0, y, over, 1.1), RGBA(0x1A2250, 0.6))
                    fillRect(ctx, R(0, y + 1.1, over, 0.5), RGBA(0xDCE6FF, 0.4))
                }
                return
            }
            vGradient(ctx, R(0, 0, over, h), [(0, powder(sun(0x23283C, 0x56595F), 0.1)), (0.5, powder(sun(0x343A52, 0x666A70), 0.1)), (1, powder(sun(0x444B66, 0x7C8085), 0.16))])
            let bed = R(0, Layout.railY - 9, over, 13)                                   // the streetcars run on concrete
            vGradient(ctx, bed, [(0, powder(sun(0x3C425A, 0x82827F), 0.2)), (1, powder(sun(0x464C66, 0x918F8A), 0.2))])
            vGradient(ctx, R(0, edge, over, h - edge), [(0, powder(sun(0x6A7088, 0xADA79C), 0.5)), (1, powder(sun(0x858BA2, 0xC6C0B3), 0.62))])
            fillRect(ctx, R(0, edge - 1.6, over, 2.2), sun(0x2E3450, 0x77746E))           // the face of the kerb, and its worn top
            fillRect(ctx, R(0, edge + 0.6, over, 1.3), powder(sun(0x8A90A8, 0xCFC9BD), 0.6))
            fillRect(ctx, R(0, h - 1.2, over, 1.2), sun(0xA8AEC4, 0x9A9488).with(0.7))
            for y in [Layout.railY, Layout.railY - 6.5] {
                fillRect(ctx, R(0, y - 0.5, over, 1.6), sun(0x14182A, 0x45464A))          // the groove, then the polished steel
                fillRect(ctx, R(0, y + 0.5, over, 0.9), sun(0x9AA4C4, 0xCBD0D4))
            }
        }
        let base = imageLayer(bmp, origin: .zero)
        base.bounds = CGRect(x: 0, y: 0, width: wu, height: h)
        guard !white else { return base }

        let span: CGFloat = 1440
        let marks = cached("city-road-\(Int(scale * 100))") {
            makeBitmap(span, h, scale: scale, tone: Light.near) { ctx in
                let top = h - 1.2, joint = sun(0x10142A, 0x6E685E).with(0.5)
                for i in 0..<40 {                                                        // slabs of sidewalk
                    fillRect(ctx, R(CGFloat(i) * 36 + 5, edge + 1.9, 0.6, top - edge - 1.9), joint)
                    if hash01(i, 801) < 0.22 { fillRect(ctx, R(CGFloat(i) * 36 + 5.6, edge + 1.9, 35.4, top - edge - 1.9), RGBA(hash01(i, 802) < 0.5 ? 0x000008 : 0xFFFFFF, 0.05)) }
                }
                for i in 0..<20 { fillRect(ctx, R(CGFloat(i) * 72 + 30, Layout.railY - 9, 0.5, 13), joint.with(0.35)) }
                for i in 0..<7 {                                                         // where the road has been dug up and mended
                    let x = 205 * (CGFloat(i) + 0.8 * hash01(i, 811)), w = 30 + 70 * hash01(i, 812), low = hash01(i, 813) < 0.6
                    fillPoly(ctx, [P(x, low ? 57 : 84.6), P(x + w, low ? 57 : 84.6), P(x + w + 3, low ? 69 : 89), P(x + 3, low ? 69 : 89)], sun(0x1A1E30, 0x4C4F55).with(0.45))
                }
                var r = RNG(8)
                for _ in 0..<9 {                                                         // cracks
                    var p = P(r.range(20, span - 80), r.range(58, 68))
                    var pts = [p]
                    for _ in 0..<5 {
                        p = P(p.x + r.range(5, 12), p.y + r.range(-2, 2))
                        pts.append(p)
                    }
                    strokeLine(ctx, pts, sun(0x12162A, 0x3A3C40).with(0.5), 0.45)
                }
                for i in 0..<20 where !(4...6).contains(i) {                             // the line between the lanes
                    fillRect(ctx, R(CGFloat(i) * 72 + 8, 65.4, 30, 1.3), sun(0xA8B0CC, 0xEDEBE2).with(0.75))
                }
                let cx: CGFloat = 400                                                    // a crosswalk, wider towards us
                for (y, t) in [(57.0, 2.6), (62.4, 2.5), (67.6, 2.3), (85.6, 1.9)] as [(CGFloat, CGFloat)] {
                    func half(_ y: CGFloat) -> CGFloat { lerp(44, 36, (y - 57) / 32) }
                    fillPoly(ctx, [P(cx - half(y), y), P(cx + half(y), y), P(cx + half(y + t), y + t), P(cx - half(y + t), y + t)], sun(0xA8B0CC, 0xEFEDE4).with(0.85))
                }
                fillPoly(ctx, [P(cx - 35, edge - 1.6), P(cx + 35, edge - 1.6), P(cx + 27, edge + 4.4), P(cx - 27, edge + 4.4)], sun(0x767C94, 0xB9B3A7))   // the kerb dips to meet it
                fillPoly(ctx, [P(cx - 30, edge + 1), P(cx + 30, edge + 1), P(cx + 27.5, edge + 3.8), P(cx - 27.5, edge + 3.8)], sun(0x8A7A3A, 0xDDB03C))
                for i in 0..<11 { fillCircle(ctx, P(cx - 25 + CGFloat(i) * 5, edge + 2.4), 0.55, sun(0x6A5E30, 0xB88E2A)) }
                for mx: CGFloat in [760, 1235] {                                         // manhole covers
                    fillEllipse(ctx, R(mx - 9.5, 57.6, 19, 5.4), sun(0x10142A, 0x3E4146))
                    fillEllipse(ctx, R(mx - 8.3, 58.2, 16.6, 4.3), sun(0x2A3048, 0x6A6660))
                    for j in -2...2 { fillRect(ctx, R(mx + CGFloat(j) * 3 - 0.3, 58.8, 0.6, 3.1), sun(0x10142A, 0x45464A)) }
                }
                for gx: CGFloat in [590, 1090] {                                         // and a drain or two in the gutter
                    fillRect(ctx, R(gx, edge - 4.4, 20, 2.8), sun(0x10142A, 0x35373B))
                    for j in 0..<7 { fillRect(ctx, R(gx + 1.2 + CGFloat(j) * 2.7, edge - 4, 1.2, 2), sun(0x565C74, 0x8A8C8E)) }
                }
                if dusted {                                                              // what has not melted lies in the gutter
                    for i in 0..<48 {
                        let x = CGFloat(i) * 30 + 14 * hash01(i, 821), w = 16 + 30 * hash01(i, 822)
                        if x + w > span { continue }
                        fillEllipse(ctx, R(x, edge - 3.2 - 1.6 * hash01(i, 823), w, 2.2 + 1.6 * hash01(i, 824)), snowTop.with(0.85))
                        if i % 3 == 0 { fillEllipse(ctx, R(x, Layout.railY - 6 + 3 * hash01(i, 825), w * 0.9, 1.8), snowTop.with(0.5)) }
                        fillEllipse(ctx, R(x, 57 + 9 * hash01(i, 826), w * 0.7, 2), snowTop.with(0.4))
                    }
                }
            }
        }
        let slide = plainLayer()
        slide.bounds = CGRect(x: 0, y: 0, width: span, height: h)
        for i in 0...Int((wu / span).rounded(.up)) { slide.addSublayer(imageLayer(marks, origin: P(CGFloat(i) * span, 0))) }
        let a = CABasicAnimation(keyPath: "position.x")
        a.fromValue = NSNumber(value: 0)
        a.toValue = NSNumber(value: Double(-span))
        a.duration = CFTimeInterval(span / 20)                                           // as fast as the shops go
        a.repeatCount = .infinity
        slide.add(a, forKey: "scroll")
        let out = plainLayer()
        out.bounds = CGRect(x: 0, y: 0, width: wu, height: h)
        out.addSublayer(base)
        out.addSublayer(slide)
        return out
    }

    // MARK: Trees in leaf

    /// The colours and the thickness of a tree's leaves. Give the colours they have on a sunny day.
    struct Foliage {
        var shade: [RGBA], body: [RGBA], light: [RGBA]      // the dark underside, most of it, and where the light catches
        var density: CGFloat = 1                            // 0 bare … 1 full
        var trunk = RGBA(0x2A1E1C)
        var lights: [RGBA] = []                             // fairy lights among the leaves, if any

        static let summer = Foliage(shade: [RGBA(0x2A5E36), RGBA(0x316A3C)], body: [RGBA(0x3F8A4A), RGBA(0x4A984E), RGBA(0x55A354)],
                                    light: [RGBA(0x82C268), RGBA(0x98D274)])
    }

    /// A broad street tree in leaf: about 215 units tall at `size` 1, its crown about 170 across.
    static func leafyTree(at g: CGPoint, leaves f: Foliage, size wanted: CGFloat = 1, scale: CGFloat, rng: inout RNG) -> Placed {
        let shade = f.shade.map { Light.daylit($0) }, body = f.body.map { Light.daylit($0) }, light = f.light.map { Light.daylit($0) }
        let bark = Daylit.near(f.trunk, f.trunk.mix(RGBA(0x9A7A5E), 0.42))
        var r = rng.fork()
        let k = wanted * r.range(0.86, 1.06)
        let W: CGFloat = 250 * k, H: CGFloat = 240 * k
        let base = P(W / 2, 3)
        // The crown is a heap of lobes packed into an egg, and every one of them hangs on a limb of its own.
        typealias Lobe = (c: CGPoint, rad: CGFloat, back: Bool)
        let rx = r.range(68, 78) * k, ry = r.range(56, 64) * k
        let heart = P(base.x + r.range(-7, 7) * k, 141 * k), crown = R(heart.x - rx - 20 * k, heart.y - ry - 16 * k, (rx + 20 * k) * 2, (ry + 16 * k) * 2)
        var lobes: [Lobe] = []
        let count = 17, turn = r.range(0, 6)
        for i in 0..<count {
            let t = ((CGFloat(i) + 0.5) / CGFloat(count)).squareRoot(), a = CGFloat(i) * 2.39996 + turn
            let c = P(heart.x + cos(a) * t * rx * 0.87 + r.range(-6, 6) * k, heart.y + sin(a) * t * ry * 0.88 + r.range(-5, 5) * k)
            lobes.append((c, lerp(27, 21.5, t) * r.range(0.86, 1.18) * k, false))
        }
        for i in 0..<7 {
            let a = CGFloat(i) * 0.9 + turn
            lobes.append((P(heart.x + cos(a) * rx * (i == 0 ? 0 : 0.5), heart.y + sin(a) * ry * (i == 0 ? 0 : 0.5)), 27 * k, true))
        }
        var segs: [(CGPoint, CGPoint, CGFloat, Int)] = []                   // from, to, thickness there, and how many forks short of a twig
        let girth = r.range(7, 8.8) * k, fork = P(base.x + r.range(-3, 3) * k, 64 * k)
        func bough(_ p: CGPoint, _ q: CGPoint, _ w0: CGFloat, _ w1: CGFloat, _ depth: Int, bow: CGFloat) {
            let mid = P((p.x + q.x) / 2 - (q.y - p.y) * bow, (p.y + q.y) / 2 + (q.x - p.x) * bow)       // a gentle bend, in four pieces
            var last = p
            for n in 1...4 {
                let t = CGFloat(n) / 4, u = 1 - t
                let to = P(u * u * p.x + 2 * u * t * mid.x + t * t * q.x, u * u * p.y + 2 * u * t * mid.y + t * t * q.y)
                segs.append((last, to, lerp(w0, w1, t - 0.25), depth))
                last = to
            }
        }
        bough(base, fork, girth, girth * 0.78, 5, bow: r.range(-0.04, 0.04))
        let fans = lobes.filter { !$0.back }.sorted { atan2($0.c.y - fork.y, $0.c.x - fork.x) > atan2($1.c.y - fork.y, $1.c.x - fork.x) }
        let reach = lerp(1, 0.66, max(0, min(1, f.density)))                // the twigs of a tree in full leaf do not stick out of it
        let sizes = [4, 4, 5, 4]
        var next = 0
        for (i, n) in sizes.enumerated() {
            let fan = fans[next..<min(fans.count, next + n)]
            next += n
            guard !fan.isEmpty else { continue }
            let mean = fan.reduce(CGPoint.zero) { P($0.x + $1.c.x / CGFloat(fan.count), $0.y + $1.c.y / CGFloat(fan.count)) }
            let from = P(fork.x, fork.y - (i == 0 || i == 3 ? 5 : 0) * k), knee = lerp(from, mean, 0.52), side: CGFloat = i < 2 ? -1 : 1
            bough(from, knee, girth * 0.58, girth * 0.42, 4, bow: side * r.range(0.06, 0.13))
            for l in fan {
                bough(knee, l.c, girth * 0.34, girth * 0.14, 3, bow: side * r.range(0.02, 0.12))
                let away = atan2(l.c.y - knee.y, l.c.x - knee.x)
                for j in -2...2 {                                           // twigs, out to the edge of the lobe
                    let a = away + CGFloat(j) * 0.5 + r.range(-0.16, 0.16), q = P(l.c.x + cos(a) * l.rad * 0.62 * reach, l.c.y + sin(a) * l.rad * 0.62 * reach)
                    segs.append((l.c, q, girth * 0.11, 2))
                    for s: CGFloat in [-0.35, 0.32] { segs.append((q, P(q.x + cos(a + s) * l.rad * 0.5 * reach, q.y + sin(a + s) * l.rad * 0.5 * reach), 0.5 * k, 1)) }
                }
            }
        }
        /// How much light falls here: 1 at the top left of the crown, 0 low on the right.
        func sun(_ c: CGPoint) -> CGFloat {
            max(0, min(1, (c.y - crown.minY) / max(1, crown.height) * 0.7 + (crown.maxX - c.x) / max(1, crown.width) * 0.3))
        }
        let d = max(0, min(1, f.density)), shrink = lerp(0.42, 1, d)
        func scatter(_ l: Lobe, _ from: CGFloat, _ to: CGFloat, _ off: CGPoint) -> CGPoint {
            let a = r.range(0, 2 * .pi), t = lerp(from, to, r.unit().squareRoot()) * l.rad
            return P(l.c.x + cos(a) * t + off.x * l.rad, l.c.y + sin(a) * t * 0.88 + off.y * l.rad)
        }
        func blobs(_ ctx: CGContext, _ l: Lobe, _ colors: [RGBA], n: Int, reach: CGFloat, off: CGPoint, rad: ClosedRange<CGFloat>, keep: CGFloat) {
            guard !colors.isEmpty else { return }
            for _ in 0..<n where r.chance(keep) {
                let c = scatter(l, 0, reach, off), s = r.range(rad) * l.rad * shrink
                fillEllipse(ctx, R(c.x - s, c.y - s * 0.84, s * 2, s * 1.68), r.pick(colors).scaled(0.78 + 0.32 * sun(c)))
            }
        }
        /// One bough's worth of leaves: dark beneath, lit from the upper left, ragged round the edge.
        func lobe(_ ctx: CGContext, _ l: Lobe) {
            if d > 0.2 { blobs(ctx, l, shade, n: 18, reach: 0.64, off: P(0.08, -0.14), rad: 0.24...0.38, keep: pow(d, 1.6)) }
            if l.back { return }
            blobs(ctx, l, body, n: 24, reach: 0.6, off: P(-0.10, 0.17), rad: 0.14...0.26, keep: d)
            blobs(ctx, l, light, n: 17, reach: 0.44, off: P(-0.25, 0.44), rad: 0.07...0.15, keep: d * 0.95)
            for _ in 0..<52 where r.chance(lerp(0.07, 1, d)) {
                let c = scatter(l, 0.3, 1.08, P(-0.02, 0.02)), s = r.range(1.5, 2.9) * k, a = r.range(0, 2 * .pi)
                let up = ((c.y - l.c.y) - (c.x - l.c.x) * 0.6) / l.rad + r.range(-0.35, 0.35)      // towards the light or away from it
                let pool = up > 0.55 ? light : (up < -0.3 ? shade : body)
                guard !pool.isEmpty else { continue }
                let u = P(cos(a) * s, sin(a) * s)
                fillPoly(ctx, [P(c.x + u.x * 1.2, c.y + u.y * 1.2), P(c.x - u.y * 0.55, c.y + u.x * 0.55), P(c.x - u.x, c.y - u.y), P(c.x + u.y * 0.55, c.y - u.x * 0.55)],
                         r.pick(pool).scaled(0.82 + 0.3 * sun(c)))
            }
        }
        func limb(_ ctx: CGContext, _ s: (CGPoint, CGPoint, CGFloat, Int), _ c: RGBA) {
            let (p, q, wid, _) = s, len = max(0.01, hypot(q.x - p.x, q.y - p.y)), n = P(-(q.y - p.y) / len, (q.x - p.x) / len)
            let a = max(0.3, wid / 2), b = max(0.26, wid * 0.46)
            fillPoly(ctx, [P(p.x + n.x * a, p.y + n.y * a), P(q.x + n.x * b, q.y + n.y * b), P(q.x - n.x * b, q.y - n.y * b), P(p.x - n.x * a, p.y - n.y * a)], c)
            fillCircle(ctx, q, b, c)
        }
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            for l in lobes where l.back { lobe(ctx, l) }
            for s in segs.reversed() { limb(ctx, s, bark) }
            let w = girth                                                 // the foot of the trunk spreads into the ground
            let foot = CGMutablePath()
            foot.move(to: P(base.x - w * 1.0, 0))
            foot.addQuadCurve(to: P(base.x - w * 0.44, 15 * k), control: P(base.x - w * 0.5, 3 * k))
            foot.addLine(to: P(base.x + w * 0.44, 15 * k))
            foot.addQuadCurve(to: P(base.x + w * 1.05, 0), control: P(base.x + w * 0.5, 3 * k))
            foot.closeSubpath()
            ctx.addPath(foot)
            ctx.setFillColor(bark.cg)
            ctx.fillPath()
            for (p, q, wid, depth) in segs where depth >= 3 {             // the sunny side of the bark, and the shady one
                strokeLine(ctx, [P(p.x + wid * 0.3, p.y), P(q.x + wid * 0.22, q.y)], bark.scaled(0.62).with(0.6), max(0.4, wid * 0.28))
                strokeLine(ctx, [P(p.x - wid * 0.28, p.y), P(q.x - wid * 0.2, q.y)], bark.scaled(1.5).with(0.6), max(0.4, wid * 0.22))
            }
            for _ in 0..<7 {
                let y = r.range(7, 56) * k, x = lerp(base.x, fork.x, y / fork.y) + r.range(-0.26, 0.26) * w
                strokeLine(ctx, [P(x, y), P(x + r.range(-0.4, 0.4), y + r.range(3, 7) * k)], bark.scaled(0.6).with(0.7), 0.5)
            }
            if Env.snowy {                                                // caught out by an early fall of snow, or a late one
                for (p, q, wid, _) in segs where abs(q.x - p.x) > abs(q.y - p.y) * 0.7 {
                    strokeLine(ctx, [P(p.x, p.y + wid * 0.45), P(q.x, q.y + wid * 0.35)], snowTop.with(0.9), max(0.5, wid * 0.4))
                }
            }
            for l in lobes.filter({ !$0.back }).sorted(by: { $0.c.y > $1.c.y }) {      // the lower boughs hang in front
                lobe(ctx, l)
                if Env.snowy {                                            // a sprinkling, and most of it on the uppermost boughs
                    blobs(ctx, l, [snowTop.scaled(1.02)], n: 16, reach: 0.42, off: P(-0.08, 0.58), rad: 0.035...0.085, keep: d * (0.1 + 0.8 * pow(sun(l.c), 1.6)))
                }
            }
        }
        let origin = P(g.x - base.x, g.y - 6)
        var out: Placed = [(0, imageLayer(bmp, origin: origin))]
        if !f.lights.isEmpty {
            let spots = (0..<46).map { i -> CGPoint in
                let l = fans[i % fans.count]
                return P(l.c.x + r.gauss() * l.rad * 0.5, l.c.y + r.gauss() * l.rad * 0.45)
            }
            for grp in 0..<2 {
                let lb = makeBitmap(W, H, scale: scale) { ctx in
                    for (i, p) in spots.enumerated() where (i / 2) % 2 == grp {
                        let c = f.lights[i % f.lights.count]
                        drawGlow(ctx, at: p, radius: 6, color: c, alpha: 0.6)
                        fillCircle(ctx, p, 1.1, c.mix(.white, 0.5))
                    }
                }
                let l = imageLayer(lb, origin: origin)
                Anim.pulse(l, lo: 0.35 * Light.bulbs, hi: Light.bulbs, period: CFTimeInterval(r.range(2.8, 4.6)), phase: grp == 0 ? 0 : 0.5)
                out.append((0, l))
            }
        }
        sway(out.map { $0.layer }, foot: base, rng: &r)
        return out
    }

    /// Lets something rooted at `foot` (in the layers' own units) lean to and fro with the wind, all its layers together.
    static func sway(_ layers: [CALayer], foot: CGPoint, rng r: inout RNG) {
        let wind = Env.weather.wind, most = (0.22 + 0.75 * wind) * .pi / 180
        let period = CFTimeInterval(r.range(5.5, 8) * lerp(1, 0.5, wind)), phase = CFTimeInterval(r.unit())
        for l in layers where l.bounds.width > 0 && l.bounds.height > 0 {
            let p = l.position, a = l.anchorPoint, size = l.bounds.size
            l.anchorPoint = P(foot.x / size.width, foot.y / size.height)
            l.position = P(p.x - a.x * size.width + foot.x, p.y - a.y * size.height + foot.y)
            let s = CABasicAnimation(keyPath: "transform.rotation.z")
            s.fromValue = NSNumber(value: Double(-most))
            s.toValue = NSNumber(value: Double(most))
            s.duration = period / 2
            s.autoreverses = true
            s.repeatCount = .infinity
            s.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            s.timeOffset = period * phase
            l.add(s, forKey: "sway")
        }
    }

    /// A red street letter box.
    static func mailbox(at g: CGPoint, scale: CGFloat) -> Placed {
        let bmp = cached("mailbox-\(Int(scale * 100))") {
            makeBitmap(26, 40, scale: scale, tone: Light.near) { ctx in
                let red = Daylit.near(RGBA(0xC8202C), RGBA(0xCC2630))
                fillRect(ctx, R(7, 0, 1.8, 8), ink)
                fillRect(ctx, R(17.2, 0, 1.8, 8), ink)
                fillRound(ctx, R(4.5, 7, 17, 24), 3.2, red)
                fillRect(ctx, R(4.5, 7, 17, 11), red.scaled(0.8))
                fillRect(ctx, R(4.5, 18, 17, 1.7), RGBA(0xF2F2F2))
                fillRect(ctx, R(7.5, 23.4, 11, 2.3), RGBA(0x0A0A12))
                fillRect(ctx, R(5, 8, 1.4, 21), RGBA(0xFFB0A8, 0.35))
                if !Env.isNight {                                                         // the lid, and the card with the times on
                    fillRect(ctx, R(4.5, 27.2, 17, 0.6), red.scaled(0.7))
                    fillRect(ctx, R(10, 10, 6, 5), RGBA(0xF2F2F2, 0.9))
                    for y: CGFloat in [11.2, 12.6, 13.8] { fillRect(ctx, R(10.8, y, 4.2, 0.4), RGBA(0x3A4A6A, 0.8)) }
                    fillRect(ctx, R(19.4, 8, 2.1, 20), RGBA(0x000008, 0.16))
                }
                drawSnow(ctx, along: [P(4, 28.5), P(8.5, 31), P(17.5, 31), P(22, 28.5)], thick: 3.2, color: snowTop, seed: 9, highlight: true)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 13, g.y - 5)))]
    }

    static func hydrant(at g: CGPoint, scale: CGFloat) -> Placed {
        let bmp = cached("hydrant-\(Int(scale * 100))") {
            makeBitmap(18, 24, scale: scale, tone: Light.near) { ctx in
                let c = Daylit.near(RGBA(0xD0A020), RGBA(0xE0B02C)), cap = Daylit.near(RGBA(0xC8202C), RGBA(0xC6303A))
                fillRect(ctx, R(5.4, 0, 7.2, 13.5), c)
                fillRect(ctx, R(4.2, 4, 9.6, 1.6), c.scaled(0.75))
                fillRect(ctx, R(2.8, 8.2, 12.4, 3), c.scaled(0.85))
                fillRound(ctx, R(4.6, 12.4, 8.8, 5), 2.5, cap)
                if !Env.isNight {
                    fillCircle(ctx, P(9, 9.6), 2.3, c.scaled(0.72))                        // the front outlet, and nuts to turn
                    fillCircle(ctx, P(9, 9.6), 1.4, c.scaled(0.92))
                    fillRect(ctx, R(8, 17.2, 2, 1.5), cap.scaled(0.8))
                    fillRect(ctx, R(3.8, 0, 10.4, 1.4), c.scaled(0.7))
                    fillRect(ctx, R(6, 1.4, 1, 11), RGBA(0xFFFFFF, 0.3))
                }
                fillRect(ctx, R(10.2, 0, 2.4, 13.5), RGBA(0x000008, 0.25))
                drawSnow(ctx, along: [P(4.6, 16.4), P(9, 18.2), P(13.4, 16.4)], thick: 2.8, color: snowTop, seed: 14, highlight: true)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 9, g.y - 5)))]
    }

    /// A streetcar stop: a white pole banded in red.
    static func stopPole(at g: CGPoint, scale: CGFloat) -> Placed {
        let bmp = cached("stop-\(Int(scale * 100))") {
            makeBitmap(22, 92, scale: scale, tone: Light.near) { ctx in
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
