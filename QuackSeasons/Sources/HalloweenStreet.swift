import AppKit
import QuartzCore
import CoreText

/// What stands about the street at Halloween: trees with faces, heaps of pumpkins, gravestones with
/// jokes on them, and a number of characters who have been waiting for the streetcar rather a long time.
/// Everything is given the point on the ground where it stands, and comes back in the kerbside strip's planes.
enum HalloweenStreet {

    typealias Art = HalloweenArt

    /// A holder whose own origin is at `g`, and which knows how wide it is, so that it is not tidied away while some of it still shows.
    static func group(at g: CGPoint, half: CGFloat, height: CGFloat) -> CALayer {
        let l = plainLayer()
        l.bounds = R(-half, 0, half * 2, height)
        l.position = P(g.x - half, g.y)
        return l
    }

    /// Like `QuackArt.part`, lit as part of the street.
    static func part(_ box: CGRect, scale: CGFloat, tone: Tone? = nil, _ draw: (CGContext) -> Void) -> QuackArt.Part {
        let bmp = makeBitmap(box.width, box.height, scale: scale, tone: tone ?? Light.near) { ctx in
            ctx.translateBy(x: -box.minX, y: -box.minY)
            draw(ctx)
        }
        return QuackArt.Part(bmp: bmp, origin: P(-box.minX, -box.minY))
    }

    /// The same, kept for next time.
    static func kept(_ name: String, _ box: CGRect, scale: CGFloat, tone: Tone? = nil, _ draw: (CGContext) -> Void) -> QuackArt.Part {
        let bmp = ArtCache.bitmap("halloween-\(name)-\(Int(scale * 100))") { part(box, scale: scale, tone: tone, draw).bmp }
        return QuackArt.Part(bmp: bmp, origin: P(-box.minX, -box.minY))
    }

    /// A soft round light, `rad` across its radius.
    static func glow(_ c: CGPoint, _ rad: CGFloat, _ col: RGBA, _ alpha: CGFloat, squash: CGFloat = 1) -> CALayer {
        let bmp = ArtCache.bitmap("halloween-glow-\(col.key)") { makeBitmap(64, 64, scale: 1.5) { ctx in drawGlow(ctx, at: P(32, 32), radius: 32, color: col, alpha: 1, lamp: false) } }
        let l = centeredImageLayer(bmp, center: c)
        l.bounds = CGRect(x: 0, y: 0, width: rad * 2, height: rad * 2 * squash)
        l.opacity = Float(alpha * Light.lamp)
        return l
    }

    // MARK: - Jack-o'-lanterns in company

    struct Jack { var x: CGFloat, y: CGFloat, w: CGFloat, face: Int, skin: UInt32 = 0xF57E1A, lean: CGFloat = 1 }

    /// Some pumpkins on the ground with their candles lit. The first is furthest back.
    static func jacks(_ list: [Jack], at g: CGPoint, scale: CGFloat, straw: Bool = false, rng r: inout RNG) -> Placed {
        let half = (list.map { abs($0.x) + $0.w * 0.6 }.max() ?? 10) + (straw ? 16 : 3), top = (list.map { $0.y + $0.w }.max() ?? 10) + (straw ? 34 : 4)
        let seed = r.next()
        let p = part(R(-half, -4, half * 2, top + 4), scale: scale) { ctx in
            var s = RNG(seed)
            if straw { cornStalks(ctx, P(0, -2), top - 4, rng: &s) }
            for j in list { Art.jack(ctx, P(j.x, j.y), w: j.w, face: j.face, skin: j.skin, lean: j.lean) }
            for j in list where j.y < 1 { drawSnow(ctx, along: [P(j.x - j.w * 0.32, j.y + j.w * 0.68), P(j.x, j.y + j.w * 0.78), P(j.x + j.w * 0.32, j.y + j.w * 0.68)], thick: j.w * 0.16, color: StreetArt.snowTop, seed: 5) }
        }
        let l = p.layer(at: g)
        var out: Placed = [(0, l)]
        for j in list { if let f = Art.flame(j.face, P(g.x + j.x, g.y + j.y), w: j.w, scale: scale, rng: &r) { out.append((0, f)) } }
        return out
    }

    /// A sheaf of dried corn.
    static func cornStalks(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        let straw: [UInt32] = [0xD8B060, 0xC89C4A, 0xB88A3C, 0xE2C070]
        for i in 0..<11 {
            let t = CGFloat(i) / 10 - 0.5
            let top = P(b.x + t * h * 0.85 + r.range(-2, 2), b.y + h * r.range(0.78, 1) * (1 - abs(t) * 0.3)), foot = P(b.x - t * h * 0.34, b.y)
            let c = Art.paint(r.pick(straw))
            strokeLine(ctx, [foot, top], c.scaled(0.85), 1.1)
            for _ in 0..<2 {
                let p = lerp(foot, top, r.range(0.45, 0.95)), s: CGFloat = r.chance(0.5) ? 1 : -1
                Art.fill(ctx, Art.curve([p, P(p.x + s * h * 0.1, p.y + h * 0.1), P(p.x + s * h * 0.22, p.y - h * 0.02), P(p.x + s * h * 0.1, p.y + h * 0.05)]), c)
            }
        }
        fillRound(ctx, R(b.x - h * 0.1, b.y + h * 0.36, h * 0.2, h * 0.07), 1, Art.paint(0x7A2AA0))
    }

    static func jackPile(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var f = (0..<Art.faces).map { $0 }
        for i in stride(from: f.count - 1, to: 0, by: -1) { f.swapAt(i, r.int(0, i)) }
        let s = { (r: inout RNG) -> UInt32 in r.pick(Art.skins) }
        let list: [Jack]
        switch r.int(0, 2) {
        case 0: list = [Jack(x: 1, y: 13, w: 17, face: f[0], skin: s(&r)), Jack(x: -12, y: -1, w: 23, face: f[1], skin: s(&r)), Jack(x: 12, y: -2, w: 20, face: f[2], skin: s(&r), lean: -1)]
        case 1: list = [Jack(x: 9, y: 0, w: 27, face: f[0], skin: s(&r)), Jack(x: -13, y: -2, w: 17, face: f[1], skin: 0xF2E4CC, lean: -1)]
        default: list = [Jack(x: -15, y: 0, w: 16, face: f[0], skin: s(&r)), Jack(x: 16, y: 0, w: 18, face: f[1], skin: 0xF2E4CC), Jack(x: 0, y: -2, w: 24, face: f[2], skin: s(&r), lean: -1)]
        }
        return jacks(list, at: P(g.x, g.y - 2), scale: scale, straw: r.chance(0.6), rng: &r)
    }

    // MARK: - Trees

    /// A bare black tree, all elbows and claws. `height` is about how tall it stands. A grand one has a face in
    /// its trunk, and lanterns and small ghosts hanging from its boughs.
    static func gnarled(at g: CGPoint, height H: CGFloat, grand: Bool, lit: Bool, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W = H * 1.5, tall = H * 1.14, base = P(W / 2, 4)
        var segs: [(CGPoint, CGPoint, CGFloat, Int)] = []
        var hooks: [CGPoint] = []                                       // where a thing might hang
        func grow(_ p0: CGPoint, _ a0: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ depth: Int) {
            var p = p0, a = a0
            let n = depth >= 4 ? 5 : 4, curl = r.range(-0.16, 0.16)
            for i in 0..<n {
                let q = P(p.x + cos(a) * len / CGFloat(n), p.y + sin(a) * len / CGFloat(n))
                segs.append((p, q, wid * (1 - 0.34 * CGFloat(i) / CGFloat(n)), depth))
                if depth <= 3 && depth >= 1 && i == 2 && abs(cos(a)) > 0.3 { hooks.append(q) }
                p = q
                a += curl + r.range(-0.2, 0.2) * (depth >= 5 ? 0.5 : 1)
                if depth <= 3 && depth > 0 && r.chance(0.3) { grow(p, a + (r.chance(0.5) ? 1 : -1) * r.range(0.6, 1.1), len * 0.42, wid * 0.4, 0) }
            }
            guard depth > 0 else { return }
            for k in 0..<(depth >= 4 && r.chance(0.5) ? 3 : 2) {
                let side: CGFloat = k == 0 ? -1 : (k == 1 ? 1 : 0.1)
                var na = a + r.range(0.3, depth == 5 ? 0.55 : 0.8) * side
                na = depth == 5 ? .pi / 2 + (a - .pi / 2) * 0.4 + r.range(0.34, 0.56) * side : na + (.pi / 2 - na) * (depth >= 4 ? 0.26 : 0.12)     // the first fork is an even one
                if sin(na) < -0.1 { na = .pi / 2 + (na > .pi / 2 || na < -.pi / 2 ? 1.5 : -1.5) }
                grow(p, na, len * r.range(0.66, 0.84), wid * 0.62, depth - 1)
            }
        }
        let wid = H * (grand ? 0.115 : 0.062)
        grow(base, .pi / 2 + r.range(-0.1, 0.1), H * 0.3, wid, 5)
        let bark = Art.paint(grand ? 0x4E3C48 : 0x40323E)
        hooks = hooks.filter { $0.y > H * 0.36 && $0.x > 16 && $0.x < W - 16 }
        for i in stride(from: hooks.count - 1, to: 0, by: -1) { hooks.swapAt(i, r.int(0, i)) }

        struct Hung { var p: CGPoint, drop: CGFloat, w: CGFloat, face: Int, paper: RGBA? }
        var hung: [Hung] = []
        if grand {
            for h in hooks where hung.count < 17 {
                let w = r.range(10, 15), drop = r.range(6, 20), p = P(h.x, h.y - drop - w * 0.9)
                guard p.y > H * 0.24, !hung.contains(where: { hypot($0.p.x - p.x, ($0.p.y - p.y) * 0.9) < 17 }) else { continue }
                hung.append(Hung(p: p, drop: drop, w: w, face: r.int(0, 7), paper: r.chance(0.36) ? r.pick([RGBA(0xA65CFF), RGBA(0x7CFF6A), RGBA(0xB87AFF)]) : nil))
            }
        }
        var bulbs: [(CGPoint, RGBA, Int)] = []
        if lit {
            let cols = FX.festive
            for (p, q, _, depth) in segs where depth >= 1 && depth <= 4 {
                for _ in 0..<2 where r.chance(0.55) { bulbs.append((P(lerp(p, q, r.unit()).x, lerp(p, q, r.unit()).y), r.pick(cols), r.int(0, 1))) }
            }
        }
        let owl = hooks.first { hk in hk.y < H * 0.8 && !hung.contains { hypot($0.p.x - hk.x, $0.p.y - hk.y) < 16 } }
        // the face, if it has one
        let fc = P(base.x + (segs.count > 3 ? segs[2].1.x - base.x : 0), H * 0.19)
        func facePath(_ k: CGFloat) -> CGPath {
            let p = CGMutablePath(), u = wid
            for s: CGFloat in [-1, 1] {
                p.addPath(Art.curve([P(fc.x + s * u * 0.11, fc.y + u * 0.12), P(fc.x + s * u * 0.2, fc.y + u * (s > 0 ? 0.5 : 0.42)), P(fc.x + s * u * 0.36, fc.y + u * 0.36), P(fc.x + s * u * 0.32, fc.y + u * 0.14)]))
            }
            p.addPath(Art.curve([P(fc.x - u * 0.34, fc.y - u * 0.2), P(fc.x - u * 0.12, fc.y - u * 0.28), P(fc.x + u * 0.12, fc.y - u * 0.26), P(fc.x + u * 0.34, fc.y - u * 0.12), P(fc.x + u * 0.16, fc.y - u * 0.62), P(fc.x - u * 0.14, fc.y - u * 0.66)]))
            return p
        }
        let bmp = makeBitmap(W, tall, scale: scale, tone: Light.near) { ctx in
            // roots
            for (x, d) in [(CGFloat(-1), CGFloat(1.5)), (-0.55, 0.8), (0.5, 0.9), (1, 1.4)] {
                Art.fill(ctx, Art.curve([P(base.x + x * wid * 0.24, base.y + wid * 1.1), P(base.x + x * wid * 0.6, base.y + wid * 0.24), P(base.x + x * wid * d, base.y - 3), P(base.x + x * wid * 0.3, base.y - 3)]), bark)
            }
            ctx.setLineCap(.round)
            for (p, q, w, _) in segs { strokeLine(ctx, [p, q], bark, max(0.7, w)) }
            for (p, q, w, depth) in segs where depth >= 3 {             // moonlight down one side, and the grain of the bark
                strokeLine(ctx, [P(p.x - w * 0.3, p.y), P(q.x - w * 0.28, q.y)], bark.mix(RGBA(0xB8A8D8), 0.42).with(0.55), max(0.4, w * 0.12))
                strokeLine(ctx, [P(p.x + w * 0.22, p.y), P(q.x + w * 0.2, q.y)], RGBA(0x08040E, 0.4), max(0.4, w * 0.2))
            }
            ctx.setLineCap(.butt)
            for (p, q, w, depth) in segs where depth <= 4 && Env.snowy && abs(q.x - p.x) > abs(q.y - p.y) * 0.5 { strokeLine(ctx, [P(p.x, p.y + w * 0.4), P(q.x, q.y + w * 0.4)], StreetArt.snowTop, min(1.8, max(0.5, w * 0.3))) }
            if grand {
                Art.stroke(ctx, facePath(1), RGBA(0x140A18), wid * 0.07)
                Art.fill(ctx, facePath(1), RGBA(0x2A1020).mix(RGBA(0xFFB43A), Art.ember * 0.9))
                for s: CGFloat in [-1, 1] { Art.stroke(ctx, Art.curve([P(fc.x + s * wid * 0.06, fc.y + wid * 0.5), P(fc.x + s * wid * 0.24, fc.y + wid * 0.66), P(fc.x + s * wid * 0.44, fc.y + wid * 0.56)], closed: false), RGBA(0x140A18, 0.7), wid * 0.06) }
            }
            for h in hung {
                strokeLine(ctx, [P(h.p.x, h.p.y + h.w * 0.7), P(h.p.x, h.p.y + h.w * 0.9 + h.drop)], RGBA(0x0C0814, 0.9), 0.5)
                if let c = h.paper {                                    // a paper lantern
                    let e = CGPath(ellipseIn: R(h.p.x - h.w * 0.42, h.p.y, h.w * 0.84, h.w * 0.8), transform: nil)
                    Art.shade(ctx, e, c.scaled(0.5 + 0.3 * Art.ember), c.mix(.white, 0.35 * Art.ember).scaled(0.7 + 0.3 * Art.ember))
                    for k in 1..<4 { fillRect(ctx, R(h.p.x - h.w * 0.38, h.p.y + h.w * 0.2 * CGFloat(k), h.w * 0.76, 0.3), RGBA(0x20102A, 0.4)) }
                    Art.fill(ctx, Art.bat(P(h.p.x, h.p.y + h.w * 0.4), h.w * 0.32), RGBA(0x1A0E26, 0.9))
                    fillRect(ctx, R(h.p.x - h.w * 0.16, h.p.y + h.w * 0.76, h.w * 0.32, 1), RGBA(0x1A0E26))
                } else {
                    Art.jack(ctx, h.p, w: h.w, face: h.face)
                }
            }
            for (p, c, _) in bulbs { fillCircle(ctx, p, 0.9, c.with(0.6)) }
            if let o = owl { owlArt(ctx, P(o.x, o.y + 1), grand ? 17 : 13) }
        }
        let origin = P(g.x - base.x, g.y - 7)
        var out: Placed = [(0, imageLayer(bmp, origin: origin))]
        if !bulbs.isEmpty || !hung.isEmpty {
            for grp in 0..<2 where Light.lamp > 0.3 || !bulbs.isEmpty {
                let b = makeBitmap(W, tall, scale: min(scale, 2.5)) { ctx in
                    for (i, h) in hung.enumerated() where i % 2 == grp && Light.lamp > 0.3 {
                        drawGlow(ctx, at: P(h.p.x, h.p.y + h.w * 0.4), radius: h.w * 1.6, color: h.paper ?? Art.candle, alpha: 0.6)
                        if h.paper == nil { Art.fill(ctx, Art.face(h.face, h.p, w: h.w), RGBA(0xFFF6C0, 0.8)) }
                    }
                    if grp == 0 && grand && Light.lamp > 0.3 {
                        drawGlow(ctx, at: P(fc.x, fc.y), radius: wid * 1.3, color: Art.candle, alpha: 0.55)
                        Art.fill(ctx, facePath(1), RGBA(0xFFE07A, 0.85))
                    }
                    for (p, c, q) in bulbs where q == grp {
                        drawGlow(ctx, at: p, radius: 5, color: c, alpha: 0.65)
                        fillCircle(ctx, p, 1, c.mix(.white, 0.45).with(Light.bulbs))
                    }
                }
                let l = imageLayer(b, origin: origin)
                if grand { Art.flicker(l, period: CFTimeInterval(r.range(2.6, 3.8)), phase: r.unit(), low: 0.55) } else { Anim.pulse(l, lo: 0.3, hi: 1, period: CFTimeInterval(r.range(2.6, 4.2)), phase: grp == 0 ? 0 : 0.5) }
                out.append((0, l))
            }
        }
        if grand {                                                      // small ghosts, on strings, turning in the wind
            for h in hooks.reversed() where out.count < 8 && h.y > H * 0.5 && !hung.contains(where: { abs($0.p.x - h.x) < 14 && abs($0.p.y - h.y + 14) < 24 }) {
                let l = tinyGhost(scale: scale).layer(at: P(origin.x + h.x, origin.y + h.y))
                QuackPose.loop(l, "transform.rotation.z", [-0.16, 0.16, -0.16], period: CFTimeInterval(r.range(2.6, 4)), phase: r.unit())
                out.append((0, l))
            }
            if Light.lamp > 0.3 {
                let halo = glow(P(g.x, g.y + H * 0.55), H * 0.62, RGBA(0xFF9440), 0.26, squash: 1.1)
                out.append((3, halo))
            }
        }
        return out
    }

    /// A ghost made out of a handkerchief, on a thread. Hinge at the top of the thread.
    static func tinyGhost(scale: CGFloat) -> QuackArt.Part {
        kept("tinyghost", R(-7, -24, 14, 25), scale: scale) { ctx in
            strokeLine(ctx, [P(0, 0), P(0, -8)], RGBA(0x0C0814, 0.9), 0.4)
            let c = P(0, -7), g = Art.ghost(c, w: 11, h: 15)
            Art.stroke(ctx, g, QuackArt.ink.with(0.7), 0.7)
            Art.shade(ctx, g, Art.paint(0xC8CCE8), Art.paint(0xFFFFFF))
            Art.ghostFace(ctx, c, w: 11, h: 15, Art.black, happy: true)
        }
    }

    static func owlArt(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let brown = Art.paint(0x8A6A4A), pale = Art.paint(0xD8C09A)
        let body = QuackArt.ellipse(P(b.x, b.y + h * 0.42), h * 0.3, h * 0.43)
        Art.stroke(ctx, body, QuackArt.ink, 0.8)
        for s: CGFloat in [-1, 1] { fillPoly(ctx, [P(b.x + s * h * 0.06, b.y + h * 0.78), P(b.x + s * h * 0.3, b.y + h), P(b.x + s * h * 0.28, b.y + h * 0.6)], brown) }
        Art.shade(ctx, body, brown.scaled(0.7), brown)
        fillEllipse(ctx, R(b.x - h * 0.17, b.y + h * 0.06, h * 0.34, h * 0.42), pale)
        for s: CGFloat in [-1, 1] {
            fillCircle(ctx, P(b.x + s * h * 0.13, b.y + h * 0.64), h * 0.14, pale)
            fillCircle(ctx, P(b.x + s * h * 0.13, b.y + h * 0.64), h * 0.105, RGBA(0xFFD23A))
            fillCircle(ctx, P(b.x + s * h * 0.12, b.y + h * 0.64), h * 0.05, Art.black)
        }
        fillPoly(ctx, [P(b.x - h * 0.05, b.y + h * 0.58), P(b.x + h * 0.05, b.y + h * 0.58), P(b.x, b.y + h * 0.46)], RGBA(0xE88A20))
    }

    /// Where a Christmas tree would be: a hill of jack-o'-lanterns as tall as one, with a witch's hat on top.
    static func pumpkinHill(at g: CGPoint, height H: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let hatH = H * 0.16, body = H - hatH * 0.8
        let counts = [5, 5, 4, 4, 3, 2, 2, 1]
        let w0 = body * 0.2
        var rows: [(y: CGFloat, w: CGFloat)] = []
        var y: CGFloat = 0
        for i in 0..<counts.count {
            let w = w0 * (1 - 0.035 * CGFloat(i))
            rows.append((y, w))
            y += w * 0.71
        }
        let k = (body - w0 * 0.2) / y                                    // stretched or squeezed to the height wanted
        struct One { var p: CGPoint, w: CGFloat, face: Int, skin: UInt32, grp: Int, lean: CGFloat, stem: Bool }
        var list: [One] = []
        var last = -1
        for (i, row) in rows.enumerated() {
            let n = counts[i], pitch = row.w * 0.9
            for j in 0..<n {
                var f = r.int(0, Art.faces - 1)
                if f == last { f = (f + 1) % Art.faces }
                last = f
                let x = (CGFloat(j) - CGFloat(n - 1) / 2) * pitch + r.range(-0.05, 0.05) * row.w
                list.append(One(p: P(x, row.y * k + r.range(-0.03, 0.03) * row.w), w: row.w * r.range(0.96, 1.08), face: f, skin: r.chance(0.12) ? 0xF2E4CC : r.pick(Art.skins), grp: r.int(0, 2), lean: j == 0 ? -1 : 1, stem: i < counts.count - 1 && counts[i + 1] < n && (j == 0 || j == n - 1)))
            }
        }
        let half = w0 * 3.1, W = half * 2
        let seed = r.next()
        let base = part(R(-half, -6, W, H + 24), scale: scale) { ctx in
            var s = RNG(seed)
            // straw bales to stand on, and the dark inside of the heap
            fillPoly(ctx, [P(-w0 * 2.1, 2), P(w0 * 2.1, 2), P(w0 * 0.3, body * 0.94), P(-w0 * 0.3, body * 0.94)], RGBA(0x2A120C))
            for x: CGFloat in [-2, -1, 0, 1] {
                let b = R(x * w0 * 1.3, -5, w0 * 1.27, 9)
                fillRound(ctx, b.insetBy(dx: -0.5, dy: -0.5), 2, QuackArt.ink.with(0.7))
                fillRound(ctx, b, 2, Art.paint(0xC89C4A))
                for _ in 0..<16 { let p = P(s.range(b.minX + 1, b.maxX - 5), s.range(b.minY + 1, b.maxY - 1)); strokeLine(ctx, [p, P(p.x + s.range(2, 5), p.y + s.range(-0.6, 0.6))], Art.paint(s.chance(0.5) ? 0xE2C070 : 0x9A7430), 0.4) }
                for kx: CGFloat in [0.25, 0.75] { fillRect(ctx, R(b.minX + b.width * kx, b.minY, 0.8, b.height), Art.paint(0x7A2AA0)) }
            }
            for o in list.reversed() { Art.jack(ctx, P(o.p.x, o.p.y + 3), w: o.w, face: o.face, skin: o.skin, lean: o.lean, stem: o.stem) }
            if let t = list.last { Art.hat(ctx, P(t.p.x, t.p.y + 3 + t.w * 0.74), w: t.w * 1.15, Art.paint(0x3A2A52), band: Art.paint(0x8A3AD0), outline: 0.5) }
            for o in list where s.chance(0.5) { drawSnow(ctx, along: [P(o.p.x - o.w * 0.3, o.p.y + 3 + o.w * 0.72), P(o.p.x + o.w * 0.3, o.p.y + 3 + o.w * 0.72)], thick: 4, color: StreetArt.snowTop, seed: s.next()) }
        }
        var out: Placed = [(0, base.layer(at: P(g.x, g.y - 2)))]
        guard Light.lamp > 0.3 else { return out }
        for grp in 0..<3 {
            let b = makeBitmap(W, H + 24, scale: min(scale, 2.5)) { ctx in
                ctx.translateBy(x: half, y: 6)
                for o in list where o.grp == grp {
                    drawGlow(ctx, at: P(o.p.x, o.p.y + 3 + o.w * 0.36), radius: o.w * 1.05, color: Art.candle, alpha: 0.5)
                    Art.fill(ctx, Art.face(o.face, P(o.p.x, o.p.y + 3), w: o.w), RGBA(0xFFF8C8, 0.85))
                }
            }
            let l = imageLayer(b, origin: P(g.x - half, g.y - 8))
            Art.flicker(l, period: CFTimeInterval(r.range(2, 3.6)), phase: r.unit(), top: Light.lamp, low: 0.5)
            out.append((0, l))
        }
        out.append((2, glow(P(g.x, g.y - 6), w0 * 4.4, RGBA(0xFFA040), 0.5, squash: 0.17)))
        out.append((3, glow(P(g.x, g.y + H * 0.42), H * 0.7, RGBA(0xFF9440), 0.3)))
        return out
    }

    // MARK: - The departed

    /// What is written on the stones. Nobody in particular is buried here.
    static let epitaphs: [[String]] = [
        ["HERE LIES", "SUMMER", "JUNE – SEPT"], ["ROADWORK", "REST IN", "PROGRESS"], ["R.I.P.", "MY LAST", "TRANSFER"], ["BARRY", "D. ALIVE"],
        ["HERE LIES", "MY PARKING", "SPOT"], ["CHEAP RENT", "GONE BUT NOT", "FORGOTTEN"], ["I TOLD YOU", "I WAS", "QUACKERS"], ["A RACCOON", "ATE", "EVERYTHING"],
        ["M. T. TOMB", "TO LET"], ["GARDINER", "EXPRESSWAY", "STILL HERE"], ["BOO", "R.I.P."], ["NEXT YEAR", "FOR SURE", "1967 –"], ["GONE TO", "THE ISLAND", "BACK AT 5"],
    ]

    static func stone(_ ctx: CGContext, _ b: CGPoint, w: CGFloat, h: CGFloat, style: Int, tilt: CGFloat, lines: [String], rng r: inout RNG) {
        let c = Art.paint(r.pick([0xA6A2B2, 0x9A9CAA, 0xB2ABB0]))
        ctx.saveGState()
        ctx.translateBy(x: b.x, y: b.y)
        ctx.rotate(by: tilt)
        let p = CGMutablePath()
        switch style {
        case 0:                                                         // round-shouldered
            p.move(to: P(-w / 2, -4))
            p.addLine(to: P(-w / 2, h * 0.62))
            p.addCurve(to: P(w / 2, h * 0.62), control1: P(-w / 2, h * 1.13), control2: P(w / 2, h * 1.13))
            p.addLine(to: P(w / 2, -4))
        case 1:                                                         // with little shoulders
            p.addLines(between: [P(-w / 2, -4), P(-w / 2, h * 0.7), P(-w * 0.36, h * 0.7)])
            p.addCurve(to: P(w * 0.36, h * 0.7), control1: P(-w * 0.32, h * 1.1), control2: P(w * 0.32, h * 1.1))
            p.addLines(between: [P(w * 0.36, h * 0.7), P(w / 2, h * 0.7), P(w / 2, -4)])
        default: p.addLines(between: [P(-w / 2, -4), P(-w / 2, h * 0.8), P(0, h), P(w / 2, h * 0.8), P(w / 2, -4)])
        }
        p.closeSubpath()
        ctx.saveGState()                                                // its thickness
        ctx.translateBy(x: w * 0.07, y: -w * 0.01)
        Art.stroke(ctx, p, QuackArt.ink.with(0.8), 1)
        Art.fill(ctx, p, c.scaled(0.52))
        ctx.restoreGState()
        Art.stroke(ctx, p, QuackArt.ink.with(0.8), 1)
        Art.shade(ctx, p, c.scaled(0.72), c.scaled(1.08))
        ctx.addPath(p)
        ctx.clip()
        for _ in 0..<14 { fillCircle(ctx, P(r.range(-0.5, 0.5) * w, r.range(0, 1) * h), r.range(0.4, 1.3), (r.chance(0.5) ? RGBA.white : RGBA(0x201830)).with(0.1)) }
        for _ in 0..<7 { fillEllipse(ctx, R(r.range(-0.6, 0.4) * w, r.range(-0.12, 0.05) * h, w * 0.26, h * 0.13), Art.paint(0x6A8A4A, 0.75)) }      // moss
        let n = CGFloat(lines.count), size = min(h * 0.17, w * 0.24)
        for (i, l) in lines.enumerated() {
            let y = h * (style == 2 ? 0.52 : 0.56) + (n / 2 - CGFloat(i) - 0.5) * size * 1.16
            let f = fittedFont("Copperplate-Bold", l, maxWidth: w * 0.84, maxSize: size)
            drawLabel(ctx, l, font: f, center: P(0.25, y - 0.25), color: RGBA(0xFFFFFF, 0.4))
            drawLabel(ctx, l, font: f, center: P(0, y), color: c.scaled(0.3).with(1))
        }
        strokeLine(ctx, [P(w * 0.5, h * 0.44), P(w * 0.34, h * 0.36), P(w * 0.38, h * 0.26), P(w * 0.24, h * 0.16)], RGBA(0x201830, 0.5), 0.5)         // a crack
        ctx.restoreGState()
        if Env.snowy { drawSnow(ctx, along: [P(b.x - w * 0.34, b.y + h * 0.88), P(b.x, b.y + h * 0.97), P(b.x + w * 0.34, b.y + h * 0.88)], thick: 4, color: StreetArt.snowTop, seed: 8) }
    }

    /// One or two stones, leaning as such stones do. `k` scales them.
    static func graves(at g: CGPoint, count: Int, k: CGFloat = 1, scale: CGFloat, rng r: inout RNG) -> Placed {
        let first = r.int(0, epitaphs.count - 1), seed = r.next()
        let half = (count > 1 ? 44 : 22) * k
        let p = part(R(-half, -6, half * 2, 56 * k + 8), scale: scale) { ctx in
            var s = RNG(seed)
            for i in 0..<count {
                let x = count > 1 ? (i == 0 ? -20 : 20) * k : 0
                let e = epitaphs[(first + i * 5) % epitaphs.count]
                stone(ctx, P(x, 0), w: s.range(27, 31) * k, h: s.range(36, 46) * k, style: (first + i) % 3, tilt: s.range(-0.1, 0.1) + (i == 0 ? 0.03 : -0.03), lines: e, rng: &s)
                for _ in 0..<8 {                                        // long grass at the foot
                    let gx = x + s.range(-16, 16) * k
                    strokeLine(ctx, [P(gx, -4), P(gx + s.range(-2, 2), s.range(2, 6))], Art.paint(s.chance(0.5) ? 0x6A8A4A : 0x8A8A4A), 0.7)
                }
            }
        }
        var out: Placed = [(0, p.layer(at: P(g.x, g.y - 2)))]
        if count > 1 && r.chance(0.7) {                                 // a visitor between them
            out += jacks([Jack(x: 0, y: -1, w: 14 * k, face: r.int(0, 7))], at: P(g.x + 1, g.y - 3), scale: scale, rng: &r)
        }
        return out
    }

    /// A hand coming up out of the ground. It may want help, or only a coffee.
    static func hand(at g: CGPoint, coffee: Bool, scale: CGFloat, rng r: inout RNG) -> Placed {
        let box = group(at: g, half: 24, height: 44)
        let arm = kept("hand-\(coffee)", R(-12, -6, 24, 46), scale: scale) { ctx in
            let green = Art.paint(0x8EBB6A), dark = green.scaled(0.6)
            let sleeve = Art.curve([P(-5, -6), P(-5.6, 6), P(-6, 10), P(-3, 8.6), P(0, 11), P(3, 8.8), P(6, 10.4), P(5.6, 5), P(5, -6)])
            var parts: [CGPath] = [Art.curve([P(-3, 0), P(-3.2, 14), P(-4.8, 18), P(-4.4, 23), P(0, 25), P(4.4, 23), P(4.8, 18), P(3.2, 14), P(3, 0)])]
            let tips: [(CGFloat, CGFloat, CGFloat, CGFloat)] = coffee ? [(-4, 20, -6.6, 25), (4.2, 20, 6.8, 25)] : [(-3.6, 21, -6.6, 31), (-1.4, 23, -2, 35), (1.4, 23, 2.6, 34.6), (3.6, 21, 7, 30)]
            for t in tips { parts.append(CGPath(rect: .zero, transform: nil)); parts.append(finger(P(t.0, t.1), P(t.2, t.3), 1.5)) }
            if !coffee { parts.append(finger(P(4, 17), P(9.4, 21), 1.5)) }
            QuackArt.outline(ctx, parts + [sleeve], width: 0.5)
            for p in parts { Art.shade(ctx, p, dark, green) }
            if !coffee { for t in tips { Art.stroke(ctx, Art.curve([P(t.2 - 0.7, t.3 - 0.4), P(t.2, t.3 + 0.4), P(t.2 + 0.7, t.3 - 0.4)], closed: false), Art.paint(0xE6E6C0), 0.9) } }
            for y: CGFloat in [14.5, 16] { strokeLine(ctx, [P(-2.4, y), P(1.6, y + 0.3)], dark, 0.4) }
            Art.fill(ctx, sleeve, Art.paint(0x6A4A7A))
            strokeLine(ctx, [P(-3, 7), P(-3, 0)], Art.paint(0x4A3058), 0.6)
            if coffee {                                                 // he only popped up for this
                let cup = Art.curve([P(-4.2, 35), P(-3, 23.4), P(3, 23.4), P(4.2, 35)])
                QuackArt.outline(ctx, [cup], width: 0.5)
                Art.shade(ctx, cup, Art.paint(0xA81C28), Art.paint(0xD8303C))
                fillRect(ctx, R(-3.4, 27, 6.8, 3.6), Art.paint(0xF4EEDC))
                fillRound(ctx, R(-4.9, 34.2, 9.8, 2.2), 1, Art.paint(0xF4EEDC))
                for s: CGFloat in [-1, 1] { let f = finger(P(s * 4.6, 24), P(s * 1.4, 26.4), 1.3); QuackArt.outline(ctx, [f], width: 0.4); Art.fill(ctx, f, green) }
            }
        }
        let l = arm.layer(at: P(0, -3))
        QuackPose.loop(l, "transform.rotation.z", coffee ? [-0.06, 0.06, -0.06] : [-0.26, 0.2, -0.26, 0.2, -0.05, -0.05, -0.26], period: coffee ? 3.4 : 3.8, phase: r.unit())
        box.addSublayer(l)
        let earth = kept("earth", R(-16, -8, 32, 15), scale: scale) { ctx in
            Art.fill(ctx, Art.curve([P(-14, -5), P(-10, 0.6), P(-5, 3.2), P(0, 1.8), P(5, 3.6), P(10, 0.8), P(14, -5)]), Art.paint(0x5A4230))
            for (x, y, k) in [(CGFloat(-8), CGFloat(1), CGFloat(1.5)), (-3, 2.6, 1.1), (4, 3, 1.4), (9, 0.6, 1.2), (1, 0.4, 1)] { fillCircle(ctx, P(x, y), k, Art.paint(0x7A5A40)) }
        }
        box.addSublayer(earth.layer(at: .zero))
        return [(0, box)]
    }

    static func finger(_ a: CGPoint, _ b: CGPoint, _ w: CGFloat) -> CGPath {
        let d = hypot(b.x - a.x, b.y - a.y), n = P(-(b.y - a.y) / max(0.01, d) * w, (b.x - a.x) / max(0.01, d) * w), e = P((b.x - a.x) / max(0.01, d) * w, (b.y - a.y) / max(0.01, d) * w)
        return Art.curve([P(a.x + n.x, a.y + n.y), P(b.x + n.x * 0.8, b.y + n.y * 0.8), P(b.x + e.x, b.y + e.y), P(b.x - n.x * 0.8, b.y - n.y * 0.8), P(a.x - n.x, a.y - n.y)])
    }

    // MARK: - The cauldron

    /// A cauldron on a fire, 40 wide and 34 tall, with something green in it that will not keep still. Its origin is the middle of its foot.
    static func cauldron(scale: CGFloat, half: CGFloat = 34, rng r: inout RNG) -> CALayer {
        let box = plainLayer()
        box.bounds = R(-half, 0, half * 2, 74)
        func add(_ l: CALayer) { box.addSublayer(l) }
        if Light.lamp > 0.3 { add(glow(P(0, 30), 44, Art.slime, 0.5)) }
        let fire = kept("fire", R(-18, -2, 36, 14), scale: scale, tone: Tone.none) { ctx in
            for (x, h, c) in [(CGFloat(-15), CGFloat(9), RGBA(0xFF7A1E)), (15, 8, RGBA(0xFF7A1E)), (-9, 10, RGBA(0xFF7A1E)), (-3, 11, RGBA(0xFF8E28)), (4, 10, RGBA(0xFF7A1E)), (10, 7, RGBA(0xFF8E28)), (-5, 6, RGBA(0xFFD24A)), (2, 7, RGBA(0xFFE27A)), (7, 5, RGBA(0xFFD24A))] {
                Art.fill(ctx, Art.curve([P(x - 3, 0), P(x - 2.6, h * 0.4), P(x + 0.6, h), P(x + 2.8, h * 0.36), P(x + 2.6, 0)]), c)
            }
        }
        let f = fire.layer(at: P(0, 0))
        QuackPose.loop(f, "transform.scale.y", [1, 0.74, 1.08, 0.8, 1], period: 0.7)
        add(f)
        let pot = kept("cauldron", R(-26, -4, 52, 42), scale: scale) { ctx in
            let iron = Art.paint(0x3A3644), log = Art.paint(0x6A4428)
            for (a, b) in [(P(-16, 0), P(10, 3)), (P(-9, 3.4), P(17, 0))] { strokeLine(ctx, [a, b], QuackArt.ink, 5); strokeLine(ctx, [a, b], log, 3.8); fillCircle(ctx, b, 1.9, log.scaled(1.5)) }
            for x: CGFloat in [-12, 12] { strokeLine(ctx, [P(x, 9), P(x * 1.16, 1)], QuackArt.ink, 3.4); strokeLine(ctx, [P(x, 9), P(x * 1.16, 1)], iron, 2.4) }
            let belly = Art.curve([P(-16, 29), P(-20, 20), P(-16, 9), P(-6, 4.6), P(6, 4.6), P(16, 9), P(20, 20), P(16, 29)])
            QuackArt.outline(ctx, [belly], width: 0.7)
            Art.shade(ctx, belly, iron.scaled(0.6).mix(RGBA(0xFF8A30), 0.3 * Art.ember), iron.scaled(1.15))
            drawGlow(ctx, at: P(-9, 21), radius: 7, color: RGBA(0xD8D0F0), alpha: 0.4, additive: false)
            for s: CGFloat in [-1, 1] { ctx.setStrokeColor(iron.scaled(0.8).cg); ctx.setLineWidth(1.3); ctx.strokeEllipse(in: R(s * 20 - 3, 15, 6, 8)) }
            let rim = QuackArt.ellipse(P(0, 30), 18.4, 4.6)
            QuackArt.outline(ctx, [rim], width: 0.7)
            Art.fill(ctx, rim, iron.scaled(1.4))
            Art.fill(ctx, QuackArt.ellipse(P(0, 30.3), 16, 3.5), Art.slime.scaled(0.72 + 0.28 * Art.ember))
            Art.fill(ctx, QuackArt.ellipse(P(-3, 30.8), 9, 1.5), RGBA(0xE2FFB8, 0.8))
            for (x, l) in [(CGFloat(-11), CGFloat(7)), (-4, 4.4), (8, 9), (13, 4)] { Art.fill(ctx, Art.curve([P(x - 1.6, 27.4), P(x - 1.3, 27 - l), P(x, 25.8 - l), P(x + 1.3, 27 - l), P(x + 1.6, 27.2)]), Art.slime.scaled(0.72 + 0.28 * Art.ember)) }
        }
        add(pot.layer(at: .zero))
        // bubbles, rising and bursting; and steam
        let bubble = ArtCache.bitmap("halloween-bubble-\(Int(scale * 100))") {
            makeBitmap(8, 8, scale: scale) { ctx in
                fillCircle(ctx, P(4, 4), 3.4, Art.slime.with(0.75))
                ctx.setStrokeColor(RGBA(0x2E7A2A).cg)
                ctx.setLineWidth(0.5)
                ctx.strokeEllipse(in: R(0.7, 0.7, 6.6, 6.6))
                fillCircle(ctx, P(2.9, 5.2), 0.9, RGBA(0xFFFFFF, 0.9))
            }
        }
        for i in 0..<7 {
            let x = r.range(-12, 12), up = r.range(14, 34), period = CFTimeInterval(r.range(1.8, 3.4)), ph = CGFloat(i) / 7
            let l = centeredImageLayer(bubble, center: P(x, 32)), s = r.range(0.45, 1.05)
            l.bounds = CGRect(x: 0, y: 0, width: 8 * s, height: 8 * s)
            QuackPose.loop(l, "transform.translation.y", [0, up * 0.5, up], period: period, phase: ph, ease: false)
            QuackPose.loop(l, "transform.translation.x", [0, r.range(-4, 4), r.range(-6, 6)], period: period, phase: ph)
            QuackPose.loop(l, "opacity", [0, 1, 1, 0.9, 0], period: period, phase: ph, ease: false)
            add(l)
        }
        return box
    }

    // MARK: - Characters

    /// A scarecrow with a pumpkin for a head, and a crow who is not scared of it. About 74 tall.
    static func scarecrow(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let p = kept("scarecrow", R(-32, -11, 64, 92), scale: scale) { ctx in
            ctx.translateBy(x: 0, y: -6)
            let straw = Art.paint(0xE0B858), wood = Art.paint(0x7A5638), shirt = Art.paint(0x8A3A9A), check = Art.paint(0xF08A2A), jeans = Art.paint(0x3E5688)
            strokeLine(ctx, [P(0, -4), P(0, 52)], QuackArt.ink, 4); strokeLine(ctx, [P(0, -4), P(0, 52)], wood, 2.8)
            strokeLine(ctx, [P(-25, 45), P(25, 47)], QuackArt.ink, 3.6); strokeLine(ctx, [P(-25, 45), P(25, 47)], wood, 2.4)
            func tuft(_ b: CGPoint, _ a: CGFloat, _ n: Int, _ len: CGFloat) {
                for i in 0..<n { let t = a + (CGFloat(i) / CGFloat(n - 1) - 0.5) * 1.3; strokeLine(ctx, [b, P(b.x + cos(t) * len, b.y + sin(t) * len)], i % 2 == 0 ? straw : straw.scaled(0.8), 0.9) }
            }
            tuft(P(-5, 12), -.pi / 2, 7, 7)
            tuft(P(6, 11), -.pi / 2, 7, 7)
            let legs = [Art.curve([P(-8, 28), P(-8.6, 12), P(-2, 11.4), P(-0.4, 27)]), Art.curve([P(0.4, 27), P(2.4, 11), P(9, 10.6), P(8, 28)])]
            QuackArt.outline(ctx, legs, width: 0.5)
            for l in legs { Art.shade(ctx, l, jeans.scaled(0.7), jeans) }
            fillRect(ctx, R(-7, 16, 4, 4), Art.paint(0xD8C070))                                     // a patch
            tuft(P(-23, 44), .pi, 7, 7)
            tuft(P(23, 46), 0, 7, 7)
            let body = Art.curve([P(-23, 49), P(-9, 52), P(9, 53), P(23, 51), P(23.6, 43), P(10, 41.6), P(9.4, 25), P(-9.4, 25), P(-10, 41), P(-23.6, 41)])
            QuackArt.outline(ctx, [body], width: 0.5)
            Art.shade(ctx, body, shirt.scaled(0.72), shirt)
            ctx.saveGState()
            ctx.addPath(body)
            ctx.clip()
            var x: CGFloat = -24
            while x < 26 { fillRect(ctx, R(x, 24, 0.8, 30), check.with(0.75)); x += 4.6 }
            var y: CGFloat = 26
            while y < 54 { fillRect(ctx, R(-25, y, 50, 0.8), check.with(0.75)); y += 4.6 }
            ctx.restoreGState()
            strokeLine(ctx, [P(-9, 27), P(9, 27)], Art.paint(0xE8D8B0), 1.5)                        // string for a belt
            tuft(P(0, 52), .pi / 2, 9, 6)
            Art.jack(ctx, P(0, 51), w: 21, face: 7)
            Art.hat(ctx, P(0.6, 67.4), w: 23, Art.paint(0x7A5A3A), band: Art.paint(0x8A3A9A), outline: 0.5)
            let crow = Art.curve([P(13, 51), P(14, 55), P(17, 57.6), P(20, 57), P(22.6, 54), P(28, 50.6), P(22, 50.4), P(17, 49.6)])
            QuackArt.outline(ctx, [crow], width: 0.35)
            Art.fill(ctx, crow, Art.paint(0x2A2838))
            fillPoly(ctx, [P(15, 56.8), P(11.6, 55.4), P(15, 54.8)], Art.paint(0xE0A030))
            fillCircle(ctx, P(16.4, 55.9), 0.6, .white)
            strokeLine(ctx, [P(18, 50), P(18, 47.4)], Art.black, 0.5)
        }
        var out: Placed = [(0, p.layer(at: P(g.x, g.y - 2)))]
        if let f = Art.flame(7, P(g.x, g.y + 43), w: 21, scale: scale, rng: &r) { out.append((0, f)) }
        return out
    }

    /// He sat down to wait for the streetcar. That was some time ago.
    static func patientSkeleton(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var out = StreetArt.stopPole(at: P(g.x + 42, g.y), scale: scale)
        out += StreetArt.bench(at: g, scale: scale)
        let p = kept("patient", R(-22, -3, 74, 66), scale: scale) { ctx in
            let hip = P(-3, 17), neck = P(-4, 34), b = Art.paint(Art.bone)
            Art.web(ctx, P(42, 58), 40, from: 0.5, to: 0.64, spokes: 5, rings: 5, RGBA(0xF4F2FF, 0.75), 0.35)
            Art.limb(ctx, [P(-1, 16.6), P(8, 18), P(9, 2)], 1.9, b.scaled(0.84))
            Art.limb(ctx, [P(8, 2), P(13, 1.4)], 1.7, b.scaled(0.84))
            Art.limb(ctx, [P(-5, 16.6), P(6, 20), P(14, 10)], 1.9, b)                               // one knee over the other
            Art.limb(ctx, [P(14, 10), P(18, 12)], 1.7, b)
            Art.ribs(ctx, hip: hip, neck: neck, half: 5.6, b)
            Art.skull(ctx, P(-4, 41.6), 6.2, turn: 0.7, outline: 0.5, b)
            let paper = [P(3, 24), P(15, 22.6), P(27, 24.4), P(27, 39), P(15, 37.4), P(3, 38.6)]       // the news
            QuackArt.outline(ctx, [Art.curve(paper)], width: 0.1)
            fillPoly(ctx, paper.map { P($0.x + ($0.x - 15) * 0.05, $0.y + ($0.y - 31) * 0.06) }, QuackArt.ink)
            fillPoly(ctx, paper, Art.paint(0xF0EAD8))
            fillPoly(ctx, [paper[1], paper[2], paper[3], paper[4]], Art.paint(0xDAD2C0))
            drawLabel(ctx, "LATE", font: makeFont("Didot-Bold", 4), center: P(9.1, 34.4), color: Art.paint(0x2A2430))
            drawLabel(ctx, "AGAIN", font: makeFont("Didot-Bold", 3.2), center: P(21, 34.6), color: Art.paint(0x2A2430))
            for i in 0..<4 { for x: CGFloat in [4.6, 16.4] { fillRect(ctx, R(x, 30 - CGFloat(i) * 1.7, 9, 0.5), Art.paint(0x8A8494)) } }
            Art.limb(ctx, [P(-9, 32.6), P(-10, 24), P(2, 28)], 1.7, b)
            Art.limb(ctx, [P(1, 32.6), P(4, 25)], 1.7, b)
            fillCircle(ctx, P(27, 29), 1.5, b)
            let pigeon = Art.curve([P(-12, 47), P(-8, 51), P(-3, 51.6), P(-0.4, 55), P(2, 54), P(1.4, 50), P(-2, 47.4), P(-7, 46.6)])                     // a pigeon has moved in
            QuackArt.outline(ctx, [pigeon], width: 0.35)
            Art.shade(ctx, pigeon, Art.paint(0x6A7088), Art.paint(0x9AA2B8))
            fillPoly(ctx, [P(1.8, 53.8), P(4.2, 52.8), P(1.8, 52.6)], Art.paint(0xE0A030))
            fillCircle(ctx, P(0.5, 53.4), 0.45, RGBA(0xE0501E))
        }
        out.append((0, p.layer(at: P(g.x, g.y - 5))))
        return out
    }

    /// One of those ghosts that are kept up by a fan, lit from inside, bowing in the breeze. 72 tall.
    static func inflatable(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let box = group(at: P(g.x, g.y - 4), half: 40, height: 84)
        let night = Light.lamp
        let body = kept("inflatable", R(-32, -6, 64, 84), scale: scale) { ctx in
            let g = Art.curve([P(-16, 1), P(-19, 10), P(-17, 32), P(-27, 30), P(-29, 37), P(-16, 46), P(-14, 62), P(0, 73), P(14, 62), P(16, 47), P(28, 42), P(28, 34), P(17, 33), P(19, 10), P(16, 1)])
            QuackArt.outline(ctx, [g], width: 0.7)
            ctx.saveGState()
            ctx.addPath(g)
            ctx.clip()
            let lit = RGBA(0xFFFDF0), dim = Art.paint(0xC2C8E4)
            ctx.drawRadialGradient(makeGradient([(0, lit), (0.55, lit.mix(dim, 0.3)), (1, dim)]), startCenter: P(-3, 40), startRadius: 0, endCenter: P(0, 34), endRadius: 48, options: [.drawsAfterEndLocation])
            for x: CGFloat in [-9, 1, 11] { Art.stroke(ctx, Art.curve([P(x, 0), P(x * 1.3, 22), P(x * 0.9, 44), P(x * 0.3, 74)], closed: false), RGBA(0x7A84B8, 0.3), 0.7) }
            ctx.restoreGState()
            for s: CGFloat in [-1, 1] { fillEllipse(ctx, R(s * 6.4 - 2.9, 50, 5.8, 8.4), Art.black); fillCircle(ctx, P(s * 6.4 - 0.9, 55.8), 1.1, .white) }
            Art.fill(ctx, Art.curve([P(-8, 46), P(0, 44.4), P(8, 46), P(4, 38), P(-4, 38)]), Art.black)
            Art.fill(ctx, Art.curve([P(-3.6, 40), P(0, 41.6), P(3.6, 40), P(0, 38.2)]), Art.paint(0xF0608A))
            for s: CGFloat in [-1, 1] { drawGlow(ctx, at: P(s * 11, 46.6), radius: 3.6, color: RGBA(0xFF8AA8), alpha: 0.7, additive: false) }
            Art.pumpkin(ctx, P(0, 9), w: 11, Art.paint(0xF57E1A))                                       // a pumpkin on his front
            drawLabel(ctx, "BOO", font: makeFont("Futura-Bold", 9), center: P(0, 26), color: Art.paint(0x8A3AD0))
        }
        if night > 0.3 { box.addSublayer(glow(P(0, 36), 58, RGBA(0xE8E4FF), 0.5)) }
        for s: CGFloat in [-1, 1] {
            let rope = kept("guy\(s)", s < 0 ? R(-38, -2, 30, 46) : R(8, -2, 30, 46), scale: scale) { ctx in strokeLine(ctx, [P(s * 17, 38), P(s * 35, 0)], RGBA(0x20182C, 0.8), 0.5); fillRect(ctx, R(s * 35 - 0.8, -1.5, 1.6, 4), Art.paint(0xF0C030)) }
            box.addSublayer(rope.layer(at: .zero))
        }
        let l = body.layer(at: .zero)
        QuackPose.loop(l, "transform.rotation.z", [-0.045, 0.05, -0.02, 0.035, -0.045], period: 5.4, phase: r.unit())
        QuackPose.loop(l, "transform.scale.y", [1, 0.97, 1.015, 1], period: 3.7, phase: r.unit())
        box.addSublayer(l)
        return [(0, box)]
    }

    /// She was looking at her phone. A witch, round a streetcar stop.
    static func crashedWitch(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var out: Placed = []
        let back = kept("crash-back", R(-30, 0, 60, 90), scale: scale) { ctx in                     // the far side of the broom
            strokeLine(ctx, [P(-3, 50), P(25, 62)], QuackArt.ink, 2.6); strokeLine(ctx, [P(-3, 50), P(25, 62)], Art.paint(0xB07A44), 1.6)
        }
        out.append((0, back.layer(at: P(g.x, g.y - 15))))
        out += StreetArt.stopPole(at: g, scale: scale)
        let box = group(at: P(g.x, g.y - 15), half: 34, height: 92)
        let legs = [(CGFloat(-5), CGFloat(-0.16), CGFloat(0)), (5, 0.2, 0.4)].map { (x, a, ph) -> CALayer in
            let leg = kept("crash-leg", R(-4, -22, 12, 24), scale: scale) { ctx in
                let p = Art.curve([P(-1.9, 1), P(-1.7, -15), P(1.7, -15), P(1.9, 1)])
                QuackArt.outline(ctx, [p], width: 0.5)
                ctx.saveGState()
                ctx.addPath(p)
                ctx.clip()
                for i in 0..<9 { fillRect(ctx, R(-3, -17 + CGFloat(i) * 2.2, 6, 2.2), i % 2 == 0 ? Art.paint(0xF4EEDC) : Art.paint(0x7ACB3E)) }
                ctx.restoreGState()
                let boot = Art.curve([P(-2.2, -14), P(-2.4, -19), P(2, -20), P(6.4, -19.4), P(7, -16.6), P(3, -16.6), P(2.2, -14)])
                QuackArt.outline(ctx, [boot], width: 0.5)
                Art.fill(ctx, boot, Art.paint(0x2A2236))
            }
            let l = leg.layer(at: P(x, 33))
            QuackPose.loop(l, "transform.rotation.z", [a - 0.07, a + 0.07, a - 0.07], period: 2.3, phase: ph)
            return l
        }
        for l in legs { box.addSublayer(l) }
        let body = kept("crash", R(-32, 26, 64, 62), scale: scale) { ctx in
            let robe = Art.paint(0x4A3468), skin = Art.paint(0x9AC46A)
            // the brush end, sticking out behind her
            let brush = Art.curve([P(-5, 48), P(-14, 48.6), P(-27, 43), P(-29, 37), P(-25, 33), P(-12, 42)])
            QuackArt.outline(ctx, [brush], width: 0.5)
            Art.shade(ctx, brush, Art.paint(0xB88430), Art.paint(0xE2B858))
            for i in 0..<5 { strokeLine(ctx, [P(-9, 46.4 - CGFloat(i)), P(-26, 42 - CGFloat(i) * 1.9)], Art.paint(0x8A5E22), 0.45) }
            let cloak = Art.curve([P(-7, 60), P(-12, 46), P(-15, 31), P(-10, 33), P(-6, 29.4), P(-1, 32.6), P(4, 29), P(8, 32.6), P(14, 30), P(12, 46), P(7, 60), P(0, 63)])
            for s: CGFloat in [-1, 1] { Art.limb(ctx, [P(s * 6.5, 56), P(s * 13, 62), P(s * 3, 68)], 4, robe.scaled(0.84), outline: 0.5) }
            QuackArt.outline(ctx, [cloak], width: 0.5)
            Art.shade(ctx, cloak, robe.scaled(0.7), robe.scaled(1.1))
            for (x, k) in [(CGFloat(-5), CGFloat(-7)), (0, 0), (5, 7)] { Art.stroke(ctx, Art.curve([P(x * 0.6, 58), P(x, 46), P(k * 1.2, 34)], closed: false), robe.scaled(0.5).with(0.7), 0.6) }
            for s: CGFloat in [-1, 1] { let f = finger(P(s * 4, 67.4), P(-s * 0.6, 69.4), 1.5); QuackArt.outline(ctx, [f], width: 0.45); Art.fill(ctx, f, skin) }
            // the back of her head, flat against the pole, her hat knocked sideways
            let hair = Art.curve([P(-6, 72), P(-9, 63), P(-10, 56), P(-5, 58), P(0, 55), P(5, 58), P(10, 55.6), P(9, 64), P(6, 72)])
            QuackArt.outline(ctx, [hair], width: 0.5)
            Art.shade(ctx, hair, Art.paint(0xC85A1E), Art.paint(0xF08A3A))
            ctx.saveGState()
            ctx.translateBy(x: 1, y: 71)
            ctx.rotate(by: 0.24)
            Art.hat(ctx, .zero, w: 25, Art.paint(0x3A2A52), band: Art.paint(0x7ACB3E), outline: 0.5, bend: -1)
            ctx.restoreGState()
        }
        box.addSublayer(body.layer(at: .zero))
        let ring = plainLayer()                                         // she is seeing stars
        let star = ArtCache.bitmap("halloween-star-\(Int(scale * 100))") { makeBitmap(8, 8, scale: scale) { ctx in let p = starPoints(P(4, 4), 3.2, 1.3); QuackArt.outline(ctx, [Art.curve(p)], width: 0.3); fillPoly(ctx, p, RGBA(0xFFE680)) } }
        for i in 0..<3 {
            let l = centeredImageLayer(star, center: .zero), a = CAKeyframeAnimation(keyPath: "position")
            a.path = CGPath(ellipseIn: R(-15, 76, 30, 8), transform: nil)
            a.calculationMode = .paced
            a.duration = 2.4
            a.repeatCount = .infinity
            a.timeOffset = 0.8 * CFTimeInterval(i)
            l.add(a, forKey: "orbit")
            ring.addSublayer(l)
        }
        box.addSublayer(ring)
        out.append((0, box))
        return out
    }

    /// A green bin, and the one who has the lock worked out, wearing a mask as always.
    static func raccoonBin(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let box = group(at: P(g.x, g.y - 4), half: 26, height: 56)
        let peek = plainLayer()
        let who = kept("raccoon", R(-15, -4, 30, 34), scale: scale) { ctx in
            raccoonHead(ctx, P(0, 8), 9.4)
            Art.hat(ctx, P(0.4, 16.4), w: 19, Art.paint(0x3A2A52), band: Art.paint(0xF57E1A), outline: 0.5)
        }
        peek.addSublayer(who.layer(at: P(0, 27)))
        if Light.lamp > 0.3 {                                           // two eyes shining
            for s: CGFloat in [-1, 1] { let e = glow(P(s * 3.9, 36), 4, RGBA(0xE8FF9A), 0.8); Art.blink(e, period: 4.1, phase: 0.3); peek.addSublayer(e) }
        }
        let lid = kept("bin-lid", R(-17, -4, 34, 10), scale: scale) { ctx in
            let p = Art.curve([P(-15, 0), P(-14, 3.4), P(0, 5), P(14, 3.4), P(15, 0), P(0, -1)])
            QuackArt.outline(ctx, [p], width: 0.5)
            Art.shade(ctx, p, Art.paint(0x1E6A3A), Art.paint(0x3A9A5A))
        }.layer(at: P(-14, 32))
        lid.transform = CATransform3DMakeRotation(1.9, 0, 0, 1)
        box.addSublayer(lid)
        QuackPose.loop(peek, "transform.translation.y", [-17, 0, 0, -3, 0, 0, -17, -17, -17], period: 7.5, phase: r.unit())
        box.addSublayer(peek)
        let bin = kept("bin", R(-24, -5, 48, 38), scale: scale) { ctx in
            let p = Art.curve([P(-12, 0), P(-13.4, 14), P(-14.4, 28.6), P(0, 29.4), P(14.4, 28.6), P(13.4, 14), P(12, 0), P(0, -0.6)])
            QuackArt.outline(ctx, [p], width: 0.6)
            Art.shade(ctx, p, Art.paint(0x1E6A3A), Art.paint(0x3A9A5A))
            fillRound(ctx, R(-15.4, 26.4, 30.8, 4), 1.6, Art.paint(0x2E8A4C))
            for x: CGFloat in [-7.5, 7.5] { fillRect(ctx, R(x - 0.5, 3, 1, 21), Art.paint(0x186032, 0.7)) }
            drawLabel(ctx, "TREATS", font: makeFont("AvenirNextCondensed-Heavy", 6), center: P(0, 17), color: Art.paint(0xF4F8EE))
            fillPoly(ctx, mapleLeaf(P(0, 5.4), 7), Art.paint(0xF4F8EE, 0.9))
            for (x, c, a) in [(CGFloat(-18), 0, CGFloat(0.4)), (-21, 3, -0.5), (18, 1, 0.2), (21.6, 4, 1.0)] { Art.sweet(ctx, P(x, -1 + abs(a) * 1.4), 2, Art.paint(Art.sugar[c]), rot: a) }
        }
        box.addSublayer(bin.layer(at: .zero))
        return [(0, box)]
    }

    /// A raccoon's face, `k` from the middle to the cheek.
    static func raccoonHead(_ ctx: CGContext, _ c: CGPoint, _ k: CGFloat) {
        func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(c.x + x * k, c.y + y * k) }
        let grey = Art.paint(0x8E8E9C), dark = Art.paint(0x2C2A38), pale = Art.paint(0xF0EEF0)
        let head = Art.curve([q(-1.06, -0.1), q(-0.86, 0.5), q(-0.4, 0.82), q(0.4, 0.82), q(0.86, 0.5), q(1.06, -0.1), q(0.5, -0.62), q(0, -0.8), q(-0.5, -0.62)])
        let ears = [-1, 1].map { (s: CGFloat) in Art.curve([q(s * 0.44, 0.7), q(s * 0.74, 1.14), q(s * 0.98, 0.94), q(s * 0.88, 0.4)]) }
        QuackArt.outline(ctx, ears + [head], width: 0.5)
        for e in ears { Art.fill(ctx, e, grey.scaled(0.8)) }
        for s: CGFloat in [-1, 1] { fillCircle(ctx, q(s * 0.76, 0.8), k * 0.14, pale) }
        Art.shade(ctx, head, grey.scaled(0.84), grey.scaled(1.08))
        ctx.saveGState()
        ctx.addPath(head)
        ctx.clip()
        for s: CGFloat in [-1, 1] {
            Art.fill(ctx, Art.curve([q(s * 0.12, 0.4), q(s * 0.5, 0.56), q(s * 1.0, 0.2), q(s * 0.9, 0.44), q(s * 0.46, 0.72), q(s * 0.1, 0.56)]), pale)
            Art.fill(ctx, Art.curve([q(s * 0.1, 0.24), q(s * 0.44, 0.46), q(s * 0.86, 0.14), q(s * 1.1, -0.3), q(s * 0.6, -0.28), q(s * 0.24, -0.08)]), dark)
        }
        Art.fill(ctx, Art.curve([q(-0.36, -0.2), q(0, 0.02), q(0.36, -0.2), q(0.44, -0.6), q(0, -0.9), q(-0.44, -0.6)]), pale)
        ctx.restoreGState()
        fillEllipse(ctx, R(c.x - k * 0.15, c.y - k * 0.42, k * 0.3, k * 0.22), dark)
        for s: CGFloat in [-1, 1] { fillCircle(ctx, q(s * 0.42, 0.1), k * 0.13, .white); fillCircle(ctx, q(s * 0.4, 0.1), k * 0.08, Art.black) }
    }

    /// A black cat on a pumpkin, with her tail going.
    static func catOnPumpkin(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let face = r.pick([0, 2, 4, 7]), w: CGFloat = 32
        var out = jacks([Jack(x: 0, y: 0, w: w, face: face)], at: P(g.x, g.y - 4), scale: scale, rng: &r)
        let box = group(at: P(g.x, g.y - 4 + w * 0.74), half: 26, height: 40)
        let flip: CGFloat = r.chance(0.5) ? 1 : -1, turn = plainLayer()
        turn.transform = CATransform3DMakeScale(flip, 1, 1)
        let fur = Art.paint(0x2A2434)
        let tail = kept("cat-tail", R(-4, -3, 16, 26), scale: scale) { ctx in
            let p = Art.curve([P(0, 0), P(6, 1), P(8.6, 7), P(6, 13), P(8, 19)], closed: false)
            Art.stroke(ctx, p, QuackArt.ink, 3.6)
            Art.stroke(ctx, p, fur, 2.6)
        }.layer(at: P(4, 3))
        QuackPose.loop(tail, "transform.rotation.z", [-0.2, 0.16, -0.06, 0.2, -0.2], period: 2.7, phase: r.unit())
        turn.addSublayer(tail)
        turn.addSublayer(kept("cat", R(-14, -2, 28, 32), scale: scale) { ctx in
            let body = Art.curve([P(-6.6, 0), P(-7, 5), P(-5, 12), P(-2.8, 16), P(2.8, 16), P(5, 12), P(7, 5), P(6.6, 0)]), head = QuackArt.ellipse(P(0, 19), 6.2, 5.3)
            let ears = [-1, 1].map { (s: CGFloat) -> CGPath in let p = CGMutablePath(); p.addLines(between: [P(s * 5.8, 20), P(s * 5.6, 28), P(s * 0.9, 23.6)]); p.closeSubpath(); return p }
            QuackArt.outline(ctx, [body, head] + ears, width: 0.5)
            for e in ears { Art.fill(ctx, e, fur) }
            Art.shade(ctx, body, fur.scaled(0.8), fur.scaled(1.25))
            Art.shade(ctx, head, fur, fur.scaled(1.35))
            for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(s * 2.2, 17), P(s * 9, 18)], RGBA(0xD8D4E4, 0.6), 0.3); strokeLine(ctx, [P(s * 2.2, 16.4), P(s * 8.6, 15.6)], RGBA(0xD8D4E4, 0.6), 0.3) }
            fillPoly(ctx, [P(-0.8, 17.4), P(0.8, 17.4), P(0, 16.5)], Art.paint(0xF08AA0))
            fillRound(ctx, R(-4, 13.6, 8, 1.6), 0.7, Art.paint(0xF57E1A))
            fillCircle(ctx, P(0, 13.2), 1.1, RGBA(0xFFD84A))
        }.layer(at: .zero))
        let eyes = kept("cat-eyes", R(-6, -3, 12, 6), scale: scale, tone: Tone.none) { ctx in
            for s: CGFloat in [-1, 1] { fillEllipse(ctx, R(s * 2.6 - 1.5, -1.6, 3, 3.2), RGBA(0xC8FF5A)); fillEllipse(ctx, R(s * 2.6 - 0.4, -1.4, 0.8, 2.8), Art.black) }
        }.layer(at: P(0, 19.8))
        Art.blink(eyes, period: 3.7, phase: r.unit())
        turn.addSublayer(eyes)
        box.addSublayer(turn)
        out.append((0, box))
        return out
    }

    /// One of the above, by name or by chance, and how much room it wants.
    static let all = ["graves", "hand", "cauldron", "scarecrow", "patient", "inflatable", "crash", "raccoon", "cat", "jacks"]
    static func prop(_ name: String, at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat) {
        switch name {
        case "graves": return (graves(at: g, count: 2, scale: scale, rng: &r), r.range(130, 190))
        case "hand": return (hand(at: g, coffee: r.chance(0.45), scale: scale, rng: &r), r.range(90, 150))
        case "cauldron":
            let c = cauldron(scale: scale, rng: &r)
            c.position = P(g.x - 34, g.y - 3)
            return ([(0, c)], r.range(120, 190))
        case "scarecrow": return (scarecrow(at: g, scale: scale, rng: &r), r.range(130, 200))
        case "patient": return (patientSkeleton(at: g, scale: scale, rng: &r), r.range(150, 210))
        case "inflatable": return (inflatable(at: g, scale: scale, rng: &r), r.range(130, 200))
        case "crash": return (crashedWitch(at: g, scale: scale, rng: &r), r.range(130, 200))
        case "raccoon": return (raccoonBin(at: g, scale: scale, rng: &r), r.range(110, 180))
        case "cat": return (catOnPumpkin(at: g, scale: scale, rng: &r), r.range(110, 170))
        default: return (jackPile(at: g, scale: scale, rng: &r), r.range(110, 180))
        }
    }
}
