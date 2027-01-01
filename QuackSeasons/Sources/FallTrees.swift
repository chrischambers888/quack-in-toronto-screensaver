import AppKit
import QuartzCore

/// The trees, which are what the season is for. They are drawn more finely than the summer ones, because they spend
/// half of it with their twigs showing, and they turn from the top down.
enum FallTrees {

    /// A tree of its kind as it is on the day, with what it has dropped lying round its foot.
    static func tree(_ s: FallLook.Species, at g: CGPoint, size: CGFloat = 1, lamps: Bool = false, scale: CGFloat, rng r: inout RNG) -> Placed {
        var f = FallLook.foliage(s, ahead: r.range(-0.06, 0.06))
        if lamps || r.chance(0.14) { f.lights = [RGBA(0xFFB850), RGBA(0xFFD890)] }
        var out = leafy(s, f, at: g, size: size, scale: scale, rng: &r).layers
        if let c = carpet(s, size: size, variant: r.int(0, 1), scale: scale) { out.append((2, imageLayer(c, origin: P(g.x - c.size.width / 2, g.y - 17)))) }
        return out
    }

    /// The tree alone. `crown` is where its leaves are, relative to its foot.
    static func leafy(_ s: FallLook.Species, _ f: StreetArt.Foliage, at g: CGPoint, size wanted: CGFloat = 1, apples: Int = 0, scale: CGFloat,
                      rng: inout RNG) -> (layers: Placed, crown: CGRect) {
        var r = rng.fork()
        let k = wanted * r.range(0.88, 1.06)
        let W: CGFloat = 300 * k, H: CGFloat = 290 * k
        let base = P(W / 2, 3)
        let way = FallLook.growth(s)
        var segs: [(CGPoint, CGPoint, CGFloat, Int)] = []
        var tips: [CGPoint] = []
        func grow(_ p: CGPoint, _ ang: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ depth: Int) {
            let bend = ang + r.range(-0.07, 0.07)
            let m = P(p.x + cos(bend) * len * 0.5, p.y + sin(bend) * len * 0.5)
            let q = P(p.x + cos(ang) * len, p.y + sin(ang) * len)
            segs.append((p, m, wid, depth))
            segs.append((m, q, wid * 0.84, depth))
            if depth <= 4 { tips.append(q) }
            if depth <= 2 || (depth == 3 && r.chance(0.5)) { tips.append(m) }
            guard depth > 0 else { return }
            for side: CGFloat in [-1, 1] {
                if depth <= 2 && r.chance(0.1) { continue }
                var na = ang + r.range(way.spread) * side + r.range(-0.1, 0.1)
                na += (.pi / 2 - na) * way.upright
                na = max(0.3, min(.pi - 0.3, na))                    // no branch hangs down over the shop windows
                grow(q, na, len * r.range(way.reach), wid * 0.66, depth - 1)
            }
        }
        grow(base, .pi / 2 + r.range(-0.05, 0.05), 60 * k, r.range(6.4, 8.0) * k, 6)
        var crown = CGRect(origin: tips[0], size: .zero)
        for t in tips { crown = crown.union(CGRect(origin: t, size: .zero)) }

        let d = f.density
        // whatever is low or to the right is in shadow, and the last to turn
        func sun(_ c: CGPoint) -> CGFloat {
            max(0, min(1, (c.y - crown.minY) / max(1, crown.height) * 0.72 + (crown.maxX - c.x) / max(1, crown.width) * 0.28))
        }
        func tint(_ colors: [RGBA], _ c: CGPoint) -> RGBA {
            let u = sun(c), n = colors.count
            let i = Int(max(0, min(0.999, (1 - u) * 0.8 + r.range(-0.14, 0.3))) * CGFloat(n))
            return colors[i].scaled(0.74 + 0.36 * u)
        }
        let shrink = lerp(0.42, 1, smooth(0.1, 0.9, d))             // the last ones on hang in ones and twos
        func tuft(_ ctx: CGContext, _ colors: [RGBA], n: Int, spread: CGFloat, rad: ClosedRange<CGFloat>, shift: CGPoint, keep: CGFloat, pointed: Bool) {
            guard !colors.isEmpty else { return }
            for t in tips {
                for _ in 0..<n where r.chance(keep) {
                    let c = P(t.x + (r.gauss() * spread + shift.x) * k, t.y + (r.gauss() * spread * 0.9 + shift.y) * k)
                    let rr = r.range(rad) * k * shrink
                    if pointed {
                        let a = r.range(0, 6.283), ca = cos(a) * rr, sa = sin(a) * rr
                        fillPoly(ctx, [P(c.x + ca * 1.25, c.y + sa * 1.25), P(c.x - sa * 0.62 + ca * 0.1, c.y + ca * 0.62 + sa * 0.1), P(c.x - ca * 0.95, c.y - sa * 0.95),
                                       P(c.x + sa * 0.62 + ca * 0.1, c.y - ca * 0.62 + sa * 0.1)], tint(colors, c))
                    } else {
                        // a clump of leaves, ragged round the edge
                        let a0 = r.range(0, 6.283), m = 7
                        fillPoly(ctx, (0..<(m * 2)).map { i in
                            let a = a0 + CGFloat(i) * .pi / CGFloat(m), reach = rr * (i % 2 == 0 ? r.range(0.98, 1.3) : r.range(0.66, 0.82))
                            return P(c.x + cos(a) * reach, c.y + sin(a) * reach * 0.86)
                        }, tint(colors, c))
                    }
                }
            }
        }
        let shade = f.shade.map { Light.daylit($0) }, body = f.body.map { Light.daylit($0) }, light = f.light.map { Light.daylit($0) }
        let bark = Light.daylit(f.trunk.scaled(1.5))
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            tuft(ctx, shade, n: 4, spread: 8, rad: 3...5.6, shift: P(2, -3), keep: pow(d, 1.5), pointed: false)
            tuft(ctx, shade, n: 3, spread: 10, rad: 2.2...4, shift: P(2, -4), keep: pow(d, 1.2), pointed: true)
            ctx.setLineCap(.round)
            for (p, q, wid, _) in segs { strokeLine(ctx, [p, q], bark.scaled(0.7), max(0.45, wid)) }
            for (p, q, wid, depth) in segs where depth >= 3 {
                strokeLine(ctx, [P(p.x - wid * 0.22, p.y), P(q.x - wid * 0.2, q.y)], bark.scaled(1.25).with(0.7), max(0.4, wid * 0.3))
            }
            ctx.setLineCap(.butt)
            tuft(ctx, body, n: 3, spread: 8, rad: 2.6...4.8, shift: P(-1, 1), keep: d, pointed: false)
            tuft(ctx, body, n: 6, spread: 10, rad: 1.6...3.2, shift: P(-1, 1), keep: d, pointed: true)
            tuft(ctx, light, n: 4, spread: 7, rad: 1.3...2.6, shift: P(-3, 4), keep: d * 0.8, pointed: true)
            tuft(ctx, body + light, n: 3, spread: 10, rad: 1.0...1.9, shift: P(-1, 2), keep: lerp(0.06, 1, d), pointed: true)
            for _ in 0..<apples {
                let t = r.pick(tips), rad = r.range(2.3, 3.0)
                FallArt.apple(ctx, P(t.x + r.gauss() * 7 * k, t.y + r.gauss() * 6 * k - 3), rad, r.pick([RGBA(0xD02A2C), RGBA(0xDC4030), RGBA(0xC0202A)]), lit: FallArt.out)
            }
            if Env.snowy {                                          // a dusting along the tops of the limbs and on the leaves
                for (p, q, wid, depth) in segs where depth <= 5 && depth >= 2 && abs(q.x - p.x) > abs(q.y - p.y) * 0.7 {
                    strokeLine(ctx, [P(p.x, p.y + wid * 0.45), P(q.x, q.y + wid * 0.45)], StreetArt.snowTop.with(0.9), max(0.6, wid * 0.4))
                }
                for t in tips where d > 0.45 && r.chance(0.5 * d) {
                    let w = r.range(2.5, 6) * k
                    fillEllipse(ctx, R(t.x - w - 2 * k, t.y + 5 * k, w * 2, w * 0.7), StreetArt.snowTop.with(0.85))
                }
            }
        }
        let origin = P(g.x - base.x, g.y - 6)
        var out: Placed = [(0, imageLayer(bmp, origin: origin))]
        if !f.lights.isEmpty {
            let spots = tips.filter { _ in r.chance(0.55) }.map { P($0.x + r.gauss() * 5 * k, $0.y + r.gauss() * 5 * k) }
            for grp in 0..<2 {
                let lb = makeBitmap(W, H, scale: scale) { ctx in
                    for (i, p) in spots.enumerated() where i % 2 == grp {
                        let c = f.lights[i % f.lights.count]
                        drawGlow(ctx, at: p, radius: 6, color: c, alpha: 0.55)
                        fillCircle(ctx, p, 1.0, c.mix(.white, 0.5))
                    }
                }
                let l = imageLayer(lb, origin: origin)
                Anim.pulse(l, lo: 0.35 * Light.bulbs, hi: Light.bulbs, period: CFTimeInterval(r.range(2.8, 4.6)), phase: grp == 0 ? 0 : 0.5)
                out.append((0, l))
            }
        }
        return (out, crown.offsetBy(dx: -base.x, dy: -base.y - 3))
    }

    private static func carpet(_ s: FallLook.Species, size: CGFloat, variant: Int, scale: CGFloat) -> Bitmap? {
        let amount = smooth(0.2, 0.75, FallLook.progress + (s == .ash || s == .redMaple ? 0.1 : 0) - (s == .oak || s == .ginkgo ? 0.16 : 0))
        guard amount > 0.04 else { return nil }
        let k = size > 1 ? 1 : 0
        return FallArt.cached("carpet-\(s)-\(k)-\(variant)", scale) {
            let w: CGFloat = k == 1 ? 170 : 140
            let (colors, kind) = FallLook.carpet(s)
            return makeBitmap(w, 20, scale: scale, tone: Light.near) { ctx in
                var r = RNG(UInt64(variant) * 71 + 9)
                var spots: [CGPoint] = []
                for _ in 0..<Int(amount * w * 1.5) { spots.append(P(w / 2 + r.gauss() * w * 0.2, 9 + r.gauss() * 2.6)) }
                spots = spots.filter { $0.x > 4 && $0.x < w - 4 && $0.y > 3 && $0.y < 16 }.sorted { $0.y > $1.y }
                for p in spots {
                    FallArt.leaf(ctx, kind, at: p, r.range(3, 4.8), turn: r.range(0, 6.283), flat: 0.6, Light.daylit(r.pick(colors)).scaled(r.range(0.74, 1.05)), ribs: false)
                }
            }
        }
    }
}
