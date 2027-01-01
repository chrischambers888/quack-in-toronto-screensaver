import AppKit
import QuartzCore
import CoreText

/// What stands about the street at Easter: trees hung with eggs, eggs as tall as a doorway, rabbits made of whatever
/// the season provides, and a garden with an egg hunt in it. All of it in the street's units.
enum EasterStreet {

    static let out: EasterArt.Tint = EasterArt.outdoors
    static let snow = ShopArt.snow

    /// Wraps a layer that is drawn round its own origin, so that the street knows how far it reaches.
    static func framed(_ l: CALayer, half: CGFloat, height: CGFloat, at p: CGPoint) -> CALayer {
        let c = plainLayer()
        c.bounds = CGRect(x: -half, y: 0, width: half * 2, height: height)
        c.position = P(p.x - half, p.y)
        c.addSublayer(l)
        return c
    }

    private static func cached(_ key: String, _ scale: CGFloat, _ make: () -> Bitmap) -> Bitmap { ArtCache.bitmap("easter-\(key)-\(Int(scale * 100))", make) }

    // MARK: - Eggs in the grass, or in the snow

    /// Hides a few eggs along a stretch of ground: half buried in the snow, or down among the grass and the flowers.
    static func hide(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        let tile = Int(absX.rounded()) &* 7
        let wintry = Env.cover > 0.8
        func h(_ i: Int, _ k: UInt64) -> CGFloat { hash01(tile &+ i, seed &+ 900 &+ k) }
        if !wintry {                                                    // something coming up, here and there
            for i in 0..<(park ? 5 : 9) {
                let x = 10 + (width - 20) * h(i, 20), y = surface(x) - (park ? 2 + 7 * h(i, 21) : 3 + 34 * pow(h(i, 21), 1.3))
                let size = (park ? 5 : 7.5) + 3 * h(i, 22), kind = h(i, 23)
                if kind < 0.45 {
                    for k in 0..<3 { EasterArt.crocus(ctx, P(x + CGFloat(k - 1) * size * 0.62, y - CGFloat(k % 2) * 1.2), size * (0.8 + 0.2 * h(i * 3 + k, 24)), [EasterArt.lilac, EasterArt.butter, EasterArt.cream][Int(h(i, 25) * 2.99)], tint: out) }
                } else if kind < 0.72 {
                    EasterArt.daffodil(ctx, P(x, y), size * 1.5, tint: out)
                } else {
                    for k in 0..<4 { EasterArt.daisy(ctx, P(x + (h(i * 5 + k, 26) - 0.5) * 16, y + (h(i * 5 + k, 27) - 0.5) * 5), size * 0.17, EasterArt.cream, tint: out) }
                }
            }
        } else if !park, h(0, 30) < 0.5 {
            tracks(ctx, width: width, from: 20 + 40 * h(0, 31), surface: surface, depth: 9 + 10 * h(0, 32))
        }
        let n = park ? 2 + Int(h(0, 1) * 1.99) : 3 + Int(h(0, 1) * 2.6)
        for i in 0..<n {
            let slot = (width - 24) / CGFloat(n)
            let x = 12 + slot * (CGFloat(i) + 0.15 + 0.7 * h(i, 2)), down = pow(h(i, 3), 1.4)
            let y = surface(x) - (park ? 1.5 + 8 * down : 3 + 32 * down)
            let size = park ? 5.2 + 1.6 * h(i, 4) : 8 + 5.5 * down + 2 * h(i, 4)
            let c = EasterArt.coat(tile &+ i &* 13, seed &+ 5), lean = (h(i, 6) - 0.5) * 1.1
            nest(ctx, P(x, y), size, c, lean: lean, down: down, seed: UInt64(1 + abs(tile &+ i)))
        }
    }

    /// One egg sunk a little way into the ground at `p`.
    static func nest(_ ctx: CGContext, _ p: CGPoint, _ size: CGFloat, _ coat: EasterArt.Coat, lean: CGFloat, down: CGFloat = 0, seed: UInt64) {
        let wintry = Env.cover > 0.8
        fillEllipse(ctx, R(p.x - size * 0.62, p.y - size * 0.16, size * 1.3, size * 0.34), wintry ? RGBA(0x4A5AA0, 0.5) : RGBA(0x0A1E10, 0.5))
        EasterArt.egg(ctx, P(p.x, p.y + size * 0.34), size, coat, rot: lean, tint: out)
        if wintry {
            let lip = StreetArt.snowTop.mix(RGBA(0xAEBBF0), 0.15 + 0.5 * down)
            let top = (0...10).map { i -> CGPoint in
                let t = CGFloat(i) / 10
                return P(p.x + (t - 0.5) * size * 1.5, p.y + size * (-0.05 + (0.16 + 0.1 * hash01(i, seed)) * sin(.pi * t)))
            }
            EasterArt.fill(ctx, QuackArt.smooth(top + [P(p.x + size * 0.34, p.y - size * 0.17), P(p.x - size * 0.34, p.y - size * 0.17)]), lip)
        } else {
            for i in 0..<9 {
                let t = (CGFloat(i) + 0.5) / 9 - 0.5, tall = size * (0.26 + 0.34 * hash01(i, seed))
                strokeLine(ctx, [P(p.x + t * size * 1.3, p.y - size * 0.16), P(p.x + t * size * 1.3 + (hash01(i, seed &+ 2) - 0.5) * size * 0.4, p.y - size * 0.16 + tall)],
                           out((i % 2 == 0 ? EasterArt.leaf : EasterArt.leaf.scaled(0.74))), max(0.4, size * 0.07))
            }
        }
    }

    /// Where a rabbit has been across the snow: two long feet, two short, and a jump to the next.
    private static func tracks(_ ctx: CGContext, width: CGFloat, from x0: CGFloat, surface: (CGFloat) -> CGFloat, depth: CGFloat) {
        var x = x0
        let c = RGBA(0x5F70B8, 0.55)
        while x < width - 30 {
            let y = surface(x) - depth - 3 * sin(x / 30)
            fillEllipse(ctx, R(x, y + 1.4, 5, 1.5), c)
            fillEllipse(ctx, R(x + 0.8, y - 1.2, 5, 1.5), c)
            fillEllipse(ctx, R(x - 4.2, y + 0.8, 1.8, 1.1), c)
            fillEllipse(ctx, R(x - 7.2, y - 0.2, 1.8, 1.1), c)
            x += 21
        }
    }

    // MARK: - The egg tree

    /// A tree with painted eggs on ribbons hanging from its twigs. The grand ones are birches, with a heap of presents
    /// at the foot of the kind nobody has to wait for. There is snow on the limbs, or the first leaves, whichever is due.
    static func eggTree(at g: CGPoint, height: CGFloat, grand: Bool, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let k = height / 196
        let W = 300 * k, H = 262 * k
        let base = P(W / 2, 3)
        var segs: [(a: CGPoint, b: CGPoint, w: CGFloat, d: Int)] = []
        func grow(_ p: CGPoint, _ ang: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ depth: Int) {
            let q = P(p.x + cos(ang) * len, p.y + sin(ang) * len)
            segs.append((p, q, wid, depth))
            guard depth > 0 else { return }
            let n = (depth == 5 || (depth <= 3 && r.chance(0.2))) ? 3 : 2
            for i in 0..<n {
                let side: CGFloat = n == 2 ? (i == 0 ? -1 : 1) : CGFloat(i - 1)
                var na = ang + r.range(0.34, 0.64) * side + r.range(-0.1, 0.1)
                na += (.pi / 2 - na) * 0.12
                grow(q, na, len * r.range(0.66, 0.8), wid * 0.64, depth - 1)
            }
        }
        grow(base, .pi / 2 + r.range(-0.04, 0.04), 58 * k, (grand ? 8.4 : 6.4) * k, grand ? 6 : 5)

        // somewhere to hang each egg, no two too close together
        struct Hung { let p: CGPoint, cord: CGFloat, h: CGFloat, coat: EasterArt.Coat }
        var hung: [Hung] = []
        var twigs = segs.filter { $0.d <= (grand ? 4 : 3) && $0.b.y > height * 0.34 }
        for i in stride(from: twigs.count - 1, to: 0, by: -1) { twigs.swapAt(i, r.int(0, i)) }
        for t in twigs where hung.count < (grand ? 44 : 17) {
            let p = lerp(t.a, t.b, r.range(0.5, 1)), cord = r.range(3, 8) * k
            let h = (grand ? r.range(12, 17.5) : r.range(11, 14.5)) * k
            let c = P(p.x, p.y - cord - h / 2)
            guard c.y > height * 0.25, c.x > h, c.x < W - h, !hung.contains(where: { hypot(($0.p.x - c.x) * 1.15, $0.p.y - $0.cord - $0.h / 2 - c.y) < h * 1.12 }) else { continue }
            hung.append(Hung(p: p, cord: cord, h: h, coat: EasterArt.coat(&r)))
        }
        func hang(_ ctx: CGContext, _ e: Hung, at p: CGPoint) {
            strokeLine(ctx, [p, P(p.x, p.y - e.cord - 1)], out(e.coat.b), max(0.45, 0.6 * k))
            EasterArt.egg(ctx, P(p.x, p.y - e.cord - e.h / 2), e.h, e.coat, tint: out)
            EasterArt.bow(ctx, P(p.x, p.y - e.cord), e.h * 0.16, out(e.coat.a.key == EasterArt.cream.key ? e.coat.b : e.coat.a))
        }
        let every = grand ? 5 : 7
        let still = hung.enumerated().filter { $0.offset % every != 0 }.map { $0.element }, swinging = hung.enumerated().filter { $0.offset % every == 0 }.map { $0.element }

        var lights: [CGPoint] = []
        for s in segs where s.d >= 2 {
            let n = max(1, Int(hypot(s.b.x - s.a.x, s.b.y - s.a.y) / (grand ? 7.5 : 9)))
            for _ in 0..<n { lights.append(lerp(s.a, s.b, r.unit())) }
        }
        let bark = grand ? out(RGBA(0xE9E2DA)) : StreetArt.ink.mix(RGBA(0x5A3A30), 0.5)
        let spring = !Env.snowy
        var lr = r.fork()
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            ctx.setLineCap(.round)
            for s in segs { strokeLine(ctx, [s.a, s.b], grand && s.d < 3 ? bark.mix(out(RGBA(0x9A7A70)), 0.5) : bark, max(0.6, s.w)) }
            if grand {
                for s in segs where s.d >= 3 {                          // the shaded side, and the marks a birch has
                    strokeLine(ctx, [P(s.a.x + s.w * 0.28, s.a.y), P(s.b.x + s.w * 0.24, s.b.y)], out(RGBA(0x8E869A)).with(0.55), s.w * 0.36)
                    let n = Int(hypot(s.b.x - s.a.x, s.b.y - s.a.y) / 7)
                    for i in 0..<max(0, n) {
                        let p = lerp(s.a, s.b, (CGFloat(i) + lr.unit()) / CGFloat(max(1, n))), side: CGFloat = lr.chance(0.5) ? -1 : 1
                        strokeLine(ctx, [P(p.x + side * s.w * 0.48, p.y), P(p.x + side * s.w * lr.range(-0.1, 0.2), p.y + 0.5)], RGBA(0x2A2230, 0.75), max(0.5, s.w * 0.13))
                    }
                }
            }
            if Env.snowy {
                for s in segs where s.d <= 4 {
                    let dx = s.b.x - s.a.x, len = max(0.01, hypot(dx, s.b.y - s.a.y))
                    guard abs(dx) / len > 0.34 else { continue }
                    let off = max(0.5, s.w * 0.42)
                    strokeLine(ctx, [P(s.a.x, s.a.y + off), P(s.b.x, s.b.y + off)], StreetArt.snowTop.with(0.92), max(0.6, s.w * 0.5))
                }
            }
            ctx.setLineCap(.butt)
            if spring {                                                 // leaves no bigger than a mouse's ear, and blossom
                for s in segs where s.d <= 2 {
                    for _ in 0..<3 {
                        let p = lerp(s.a, s.b, lr.range(0.2, 1.1)), q = P(p.x + lr.gauss() * 2.4 * k, p.y + lr.gauss() * 2.4 * k)
                        ctx.saveGState()
                        ctx.translateBy(x: q.x, y: q.y)
                        ctx.rotate(by: lr.range(0, 6.28))
                        fillEllipse(ctx, R(-1.7 * k, -0.9 * k, 3.4 * k, 1.8 * k), out(lr.pick([RGBA(0x8CC65A), RGBA(0xA6D86E), RGBA(0x74B04C)])))
                        ctx.restoreGState()
                    }
                    if lr.chance(0.34) { EasterArt.daisy(ctx, P(s.b.x + lr.gauss() * 2 * k, s.b.y + lr.gauss() * 2 * k), 2.5 * k, lr.pick([RGBA(0xFBD3E0), RGBA(0xFDE9F0)]), tint: out) }
                }
            }
            for p in lights { fillCircle(ctx, p, 0.9 * k, RGBA(0xFFE9C0, 0.4)) }
            for e in still { hang(ctx, e, at: e.p) }
            if grand { heap(ctx, P(base.x, 4), k, rng: &lr) }
        }
        let origin = P(g.x - base.x, g.y - 6)
        var placed: Placed = [(0, imageLayer(bmp, origin: origin))]
        for e in swinging {                                             // some of them stir in the wind
            let w = e.h * 0.9, tall = e.h + e.cord + 2
            let b = makeBitmap(w, tall, scale: scale, tone: Light.near) { ctx in hang(ctx, e, at: P(w / 2, tall - 1)) }
            let l = imageLayer(b, origin: .zero)
            l.anchorPoint = P(0.5, 1 - 1 / tall)
            l.position = P(origin.x + e.p.x, origin.y + e.p.y)
            let a = r.range(0.06, 0.13)
            QuackPose.loop(l, "transform.rotation.z", [-a, a, -a], period: CFTimeInterval(r.range(2.2, 3.6)), phase: r.unit())
            placed.append((0, l))
        }
        let colors = FX.festive
        for grp in 0..<2 {
            let lb = makeBitmap(W, H, scale: min(scale, 2)) { ctx in
                for (i, p) in lights.enumerated() where i % 2 == grp {
                    let c = colors[(i / 2) % colors.count]
                    drawGlow(ctx, at: p, radius: (grand ? 7 : 5.5) * k, color: c, alpha: 0.6)
                    fillCircle(ctx, p, (grand ? 1.15 : 0.95) * k, c.mix(.white, 0.55))
                }
            }
            let l = imageLayer(lb, origin: origin)
            Anim.pulse(l, lo: 0.25 * Light.bulbs, hi: Light.bulbs, period: CFTimeInterval(r.range(2.6, 4)), phase: grp == 0 ? 0 : 0.5)
            placed.append((0, l))
        }
        if grand && Light.lamp > 0.3 {
            let halo = cached("halo", 1) { makeBitmap(300, 300, scale: 1) { ctx in drawGlow(ctx, at: P(150, 150), radius: 150, color: RGBA(0xFFB8D8), alpha: 0.3) } }
            let hl = centeredImageLayer(halo, center: P(g.x, g.y + height * 0.55))
            hl.bounds = CGRect(x: 0, y: 0, width: height * 1.15, height: height * 1.35)
            placed.append((3, hl))
        }
        return placed
    }

    /// What lies at the foot of the big tree: a basket, some eggs too big to hang, flowers, and somebody sitting very still.
    private static func heap(_ ctx: CGContext, _ b: CGPoint, _ k: CGFloat, rng r: inout RNG) {
        for (i, dx) in [CGFloat(-31), 27, 15].enumerated() {
            let h = [CGFloat(21), 25, 15][i] * k
            EasterArt.egg(ctx, P(b.x + dx * k, b.y + h * 0.46), h, EasterArt.coat(&r, golden: 0.12), rot: [0.24, -0.16, 0.5][i], tint: out)
        }
        EasterArt.basket(ctx, P(b.x - 12 * k, b.y - 1), width: 23 * k, eggs: (0..<6).map { _ in EasterArt.coat(&r) }, ribbon: EasterArt.lilac, tint: out)
        let rabbit = EasterArt.sittingRabbit(P(b.x + 44 * k, b.y - 1), 31 * k, flip: true)
        EasterArt.soft(ctx, rabbit, out(RGBA(0xFBF6F0)), out(RGBA(0xC6BAC8)))
        EasterArt.fill(ctx, QuackArt.ellipse(P(b.x + 42.4 * k, b.y + 24 * k), 0.8 * k, 4 * k, rot: -0.24), out(EasterFolk.blush))
        fillCircle(ctx, P(b.x + 38.6 * k, b.y + 16.4 * k), 0.85 * k, RGBA(0x181020))
        fillCircle(ctx, P(b.x + 35.1 * k, b.y + 15.4 * k), 0.8 * k, out(RGBA(0xE8708E)))
        EasterArt.bow(ctx, P(b.x + 41 * k, b.y + 12.6 * k), 2.6 * k, out(EasterArt.sky))
        if Env.cover > 0.8 {
            drawSnow(ctx, along: [P(b.x - 48 * k, b.y - 2), P(b.x + 56 * k, b.y - 2)], thick: 4.4 * k, color: snow, seed: r.next(), highlight: true)
        } else {
            for (i, dx) in [CGFloat(-46), -40, 2, 34, 57].enumerated() { EasterArt.anyFlower(ctx, P(b.x + dx * k, b.y - 2), (i % 2 == 0 ? 15 : 12) * k, tint: out, rng: &r) }
        }
    }

    // MARK: - Eggs as public art

    private static let statues = 6
    private static var unveiled = 0                                     // so that no two alike stand side by side

    /// A great painted egg on a plinth, done by a local artist. Now and then there is somebody hiding behind it.
    static func statue(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        if unveiled == 0 { unveiled = r.int(1, statues) }
        unveiled += r.int(1, 2)
        let design = unveiled % statues
        let H: CGFloat = 56, W: CGFloat = 62
        let bmp = cached("statue\(design)", scale) {
            makeBitmap(W, 80, scale: scale, tone: Light.near) { ctx in
                let c = P(W / 2, 11 + H / 2)
                fillPoly(ctx, [P(W / 2 - 17, 0), P(W / 2 + 17, 0), P(W / 2 + 14.5, 9), P(W / 2 - 14.5, 9)], out(RGBA(0xE9E4EE)))
                fillPoly(ctx, [P(W / 2 + 6, 0), P(W / 2 + 17, 0), P(W / 2 + 14.5, 9), P(W / 2 + 6, 9)], out(RGBA(0xB4ACC4)))
                fillRect(ctx, R(W / 2 - 16, 9, 32, 2), out(RGBA(0xFFFFFF)))
                fillRound(ctx, R(W / 2 - 5, 3, 9, 3.4), 0.6, out(EasterArt.gold))
                QuackArt.outline(ctx, [EasterArt.eggPath(c, H)], width: 0.35)
                ctx.saveGState()
                ctx.addPath(EasterArt.eggPath(c, H))
                ctx.clip()
                ctx.translateBy(x: c.x, y: c.y)
                paint(ctx, H, design)
                EasterArt.shade(ctx, H)
                drawPool(ctx, at: P(0, -H * 0.5), rx: H * 0.45, ry: H * 0.4, color: RGBA(0xFFE2B0), alpha: 0.35)
                ctx.restoreGState()
                drawSnow(ctx, along: [P(c.x - 12, c.y + H * 0.35), P(c.x - 6, c.y + H * 0.47), P(c.x, c.y + H * 0.5), P(c.x + 6, c.y + H * 0.47), P(c.x + 12, c.y + H * 0.35)], thick: 4.4, color: snow, seed: 31, highlight: true)
                drawSnow(ctx, along: [P(W / 2 - 16.5, 10.6), P(W / 2 - 8, 10.6)], thick: 2, color: snow, seed: 32)
                drawSnow(ctx, along: [P(W / 2 + 8, 10.6), P(W / 2 + 16.5, 10.6)], thick: 2, color: snow, seed: 33)
            }
        }
        var layers: Placed = []
        if r.chance(0.4) {
            let f = r.pick(EasterFolk.Fur.all)
            let bunny = EasterFolk.stillRabbit(f, front: true, scale: scale)
            let slide = plainLayer(), side: CGFloat = r.chance(0.5) ? 1 : -1
            slide.addSublayer(bunny)
            bunny.transform = CATransform3DMakeScale(0.62, 0.62, 1)
            QuackPose.loop(slide, "transform.translation.x", [0, 0, side * 15, side * 16, side * 15, 0, 0, 0], period: 8.5, phase: r.unit())
            QuackPose.loop(slide, "transform.rotation.z", [0, 0, side * -0.3, side * -0.36, side * -0.3, 0, 0, 0], period: 8.5, phase: 0)
            layers.append((0, framed(slide, half: 30, height: 60, at: P(g.x, g.y + 4))))
        }
        layers.append((0, imageLayer(bmp, origin: P(g.x - W / 2, g.y - 5))))
        return layers
    }

    /// The six designs. The origin is the middle of the egg.
    private static func paint(_ ctx: CGContext, _ h: CGFloat, _ design: Int) {
        func c(_ v: UInt32) -> RGBA { out(RGBA(v)) }
        let all = R(-h / 2, -h / 2, h, h)
        func belt(_ y: CGFloat, _ t: CGFloat, _ col: RGBA) { EasterArt.band(ctx, h, y, y + t, col) }
        switch design {
        case 0:                                                         // the view from the islands
            vGradient(ctx, all, [(0, c(0xFFD9A0)), (0.35, c(0xFFC2CF)), (0.7, c(0xB9A6EE)), (1, c(0x86B8F0))])
            fillCircle(ctx, P(9, 6), 6.5, c(0xFFF2B8))
            for (x, w, t) in [(-20, 6, 9), (-13, 5, 15), (1, 5, 12), (5, 4, 19), (9, 5, 14), (14, 6, 10)] { fillRect(ctx, R(CGFloat(x), -12, CGFloat(w), CGFloat(t)), c(0x7A68C0)) }
            for i in 0..<16 { fillRect(ctx, R(-19 + CGFloat(i * 7 % 37), -10 + CGFloat(i * 5 % 11), 1, 1), c(0xFFE9A8)) }
            fillPoly(ctx, [P(-6.6, -12), P(-3.0, -12), P(-4.3, 15), P(-5.3, 15)], c(0xFFFFFF))
            fillRound(ctx, R(-7.6, 7, 5.6, 2.6), 1.3, c(0xF0588A))
            strokeLine(ctx, [P(-4.8, 15), P(-4.8, 23)], c(0xFFFFFF), 0.6)
            fillEllipse(ctx, R(-19, -15, 13, 9), c(0xF6F2FA))
            fillRect(ctx, R(-h / 2, -h / 2, h, h / 2 - 12), c(0x5FB4D8))
            for k in 0..<4 { QuackArt.crease(ctx, (0...10).map { P(-22 + CGFloat($0) * 4.4, -15 - CGFloat(k) * 3.4 + ($0 % 2 == 0 ? 0.8 : -0.5)) }, c(0xE8FAFF), 0.7) }
        case 1:                                                         // after the Ukrainian ones in Bloor West Village
            fillRect(ctx, all, c(0xC4384E))
            belt(-0.21, 0.42, c(0x2A1E3A))
            belt(-0.21, 0.025, c(0xFFD45A)); belt(0.185, 0.025, c(0xFFD45A))
            for (x, k) in [(CGFloat(-16.5), CGFloat(0.55)), (0, 1), (16.5, 0.55)] {
                ctx.saveGState()
                ctx.translateBy(x: x, y: -2)
                ctx.scaleBy(x: k, y: 1)
                fillPoly(ctx, starPoints(.zero, 10.2, 4.4, points: 8), c(0xFFF6E4))
                fillPoly(ctx, starPoints(.zero, 6.4, 2.6, points: 8), c(0xF08A2E))
                fillCircle(ctx, .zero, 1.7, c(0xFFD45A))
                ctx.restoreGState()
            }
            for s: CGFloat in [-1, 1] {
                for i in -3...3 {
                    let x = CGFloat(i) * 5.4, y = s * (s > 0 ? 13.6 : 15.8) - 1.4
                    fillPoly(ctx, [P(x - 2.7, y), P(x + 2.7, y), P(x, y + s * 5)], c(i % 2 == 0 ? 0xFFF6E4 : 0xFFD45A))
                }
                belt(s > 0 ? 0.36 : -0.42, 0.022, c(0xFFF6E4))
            }
            fillPoly(ctx, starPoints(P(0, 24), 3, 1.3, points: 6), c(0xFFF6E4))
        case 2:                                                         // a self-portrait, several times over
            fillRect(ctx, all, c(0x9BE0C2))
            for (row, y) in [CGFloat(-19), -7.5, 4, 15].enumerated() {
                for i in -2...2 {
                    let x = (CGFloat(i) + (row % 2 == 0 ? 0 : 0.5)) * 11.4
                    fillEllipse(ctx, R(x - 4.3, y - 1.4, 8.6, 6.4), c(0xC3C8D0))
                    fill(ctx, [P(x - 2.3, y + 0.6), P(x + 2.3, y + 0.6), P(x + 2.1, y - 3.6), P(x, y - 4.6), P(x - 2.1, y - 3.6)], c(0xF7CE46))
                    for d: CGFloat in [-1, 1] { fillCircle(ctx, P(x + d * 2.4, y + 2.4), 0.62, c(0x181624)) }
                }
            }
        case 3:                                                         // leaves
            fillRect(ctx, all, c(0xFFF8EC))
            belt(-0.17, 0.34, c(0xF7A6C2))
            belt(-0.2, 0.02, c(0xE0457C)); belt(0.18, 0.02, c(0xE0457C))
            for i in -2...2 { fillPoly(ctx, mapleLeaf(P(CGFloat(i) * 11.6, -7.6), 12), c(i % 2 == 0 ? 0xE0353F : 0xFFFFFF)) }
            for i in -2...2 { fillPoly(ctx, mapleLeaf(P(CGFloat(i) * 9 + 4, 12), 6), c(0x86C8F0)); fillPoly(ctx, mapleLeaf(P(CGFloat(i) * 9 + 4, -21), 6), c(0xFFCB45)) }
        case 4:                                                         // the 501, on its way round
            vGradient(ctx, all, [(0, c(0xFFE58A)), (0.5, c(0xFFF4C8)), (1, c(0x9ED4F6))])
            belt(-0.2, 0.03, c(0x6A5A8A))
            fillRound(ctx, R(-16, -10, 32, 12.4), 2.4, c(0xD8303A))
            fillRect(ctx, R(-16, -6.2, 32, 1.2), c(0xFFFFFF))
            for i in 0..<5 { fillRound(ctx, R(-14 + CGFloat(i) * 5.9, -4.2, 4.5, 4.6), 0.6, c(0xD8F0FF)) }
            for x: CGFloat in [-10, 9] { fillCircle(ctx, P(x, -10.2), 1.8, c(0x2A2238)) }
            strokeLine(ctx, [P(2, 2.4), P(-4, 8), P(5, 9.2)], c(0x2A2238), 0.6)
            belt(0.16, 0.012, c(0x2A2238))
            for i in -3...3 { EasterArt.daisy(ctx, P(CGFloat(i) * 6.6, -18 + abs(CGFloat(i)) * 1.1), 2.3, i % 2 == 0 ? EasterArt.pink : EasterArt.cream, tint: out); EasterArt.daisy(ctx, P(CGFloat(i) * 6, 16), 2, i % 2 == 0 ? EasterArt.cream : EasterArt.lilac, tint: out) }
        default:                                                        // stripes, and plenty of gold
            fillRect(ctx, all, c(0xC6A6F2))
            for (i, y) in [CGFloat(-0.44), -0.28, -0.12, 0.04, 0.2, 0.36].enumerated() {
                belt(y, 0.085, out(EasterArt.pastels[(i + 1) % 5]))
                belt(y + 0.1, 0.014, c(0xF2C040))
                for j in -3...3 { let u = CGFloat(j) / 3.2; fillCircle(ctx, P(sin(u * .pi / 2) * h * 0.385, (y + 0.042) * h - h * 0.045 * (1 - u * u)), 1.0, c(0xFFFDF4)) }
            }
        }
    }
    private static func fill(_ ctx: CGContext, _ pts: [CGPoint], _ c: RGBA) { EasterArt.fill(ctx, QuackArt.smooth(pts), c) }

    // MARK: - Rabbits that will not run away

    /// A snowman with ideas, where there is snow; otherwise a clipped box bush in the same spirit.
    static func bigRabbit(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let v = r.int(0, 3), flip = r.chance(0.5), wintry = Env.cover > 0.8
        let bmp = cached("rabbit\(wintry)-\(v)-\(flip)", scale) {
            makeBitmap(64, 78, scale: scale, tone: Light.near) { ctx in
                if flip {
                    ctx.translateBy(x: 64, y: 0)
                    ctx.scaleBy(x: -1, y: 1)
                }
                if wintry { snowRabbit(ctx, v) } else { topiary(ctx, v) }
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 32, g.y - 5)))]
    }

    private static func snowRabbit(_ ctx: CGContext, _ v: Int) {
        let twig = RGBA(0x1B1210), color = out(EasterArt.pastels[v])
        func ball(_ path: CGPath, _ c: CGPoint, _ rad: CGFloat) {
            ctx.saveGState()
            ctx.addPath(path)
            ctx.clip()
            ctx.drawRadialGradient(makeGradient([(0, RGBA(0xF3F7FF)), (0.6, RGBA(0xC4D1F4)), (1, RGBA(0x6F80C4))]), startCenter: P(c.x - rad * 0.35, c.y + rad * 0.4), startRadius: 0,
                                   endCenter: c, endRadius: rad * 1.25, options: [.drawsAfterEndLocation])
            ctx.restoreGState()
        }
        for (c, rot, h) in [(P(26.6, 60), CGFloat(0.2), CGFloat(11)), (P(38.4, 59.4), CGFloat(-0.3), CGFloat(10.6))] {
            ball(QuackArt.ellipse(c, 3.5, h, rot: rot), c, h)
            EasterArt.fill(ctx, QuackArt.ellipse(P(c.x, c.y - 0.8), 1.6, h * 0.7, rot: rot), out(EasterFolk.blush).with(0.85))
        }
        ball(QuackArt.ellipse(P(48.4, 9.6), 4.6, 4.4), P(48.4, 9.6), 4.6)
        ctx.setLineCap(.round)
        strokeLine(ctx, [P(23, 32), P(11, 38)], twig, 1.1)
        strokeLine(ctx, [P(13.6, 36.7), P(9.6, 41)], twig, 0.8)
        strokeLine(ctx, [P(41, 31), P(51.4, 30)], twig, 1.1)
        for (c, rad) in [(P(32, 13), CGFloat(13.6)), (P(32, 31), CGFloat(10)), (P(32, 45), CGFloat(7.6))] { ball(QuackArt.ellipse(c, rad, rad), c, rad) }
        fillRect(ctx, R(25, 37.6, 14, 3.2), color)
        fillPoly(ctx, [P(35.6, 38), P(39, 38), P(40.6, 28.4), P(37, 28.8)], color.scaled(0.84))
        let coal = RGBA(0x0A0A12)
        for x: CGFloat in [29.2, 34.2] { fillCircle(ctx, P(x, 47), 0.9, coal) }
        EasterArt.fill(ctx, QuackArt.ellipse(P(31.5, 44.6), 1.5, 1.1), out(RGBA(0xF0668E)))
        for d: CGFloat in [-1, 1] { for k: CGFloat in [-1, 1] { strokeLine(ctx, [P(31.5 + d * 2, 44), P(31.5 + d * 7.4, 44 + k * 1.3)], twig.with(0.7), 0.35) } }
        fillRect(ctx, R(30.4, 40.6, 2.4, 2.4), RGBA(0xFFFFFF))
        fillRect(ctx, R(31.5, 40.6, 0.3, 2.4), twig.with(0.6))
        for y: CGFloat in [33.6, 29.4, 25.4] { fillCircle(ctx, P(32, y), 0.85, coal) }
        EasterArt.egg(ctx, P(54.4, 33), 11, EasterArt.coat(v, 61), rot: -0.1, tint: out)       // held out, for anybody who wants it
        strokeLine(ctx, [P(50.6, 30), P(54, 28.4), P(57, 29.6)], twig, 0.8)
    }

    private static func topiary(_ ctx: CGContext, _ v: Int) {
        var r = RNG(UInt64(v) &+ 81)
        EasterArt.flowerpot(ctx, P(32, 0), 24, 13, EasterArt.pastels[v], tint: out)
        let blobs: [(CGPoint, CGFloat, CGFloat, CGFloat)] = [(P(25.6, 64.5), 3.4, 10.6, 0.18), (P(37.4, 64), 3.3, 10.4, -0.26), (P(32, 24.6), 13.4, 13.4, 0), (P(32, 46), 9.6, 9, 0),
                                                            (P(21.6, 30), 3.6, 6.4, 0.7), (P(42.4, 30), 3.6, 6.4, -0.7), (P(23.6, 15.6), 5.4, 3.8, 0), (P(40.4, 15.6), 5.4, 3.8, 0)]
        for (c, rx, ry, rot) in blobs { EasterArt.fill(ctx, QuackArt.ellipse(c, rx, ry, rot: rot), out(RGBA(0x2F7040))) }
        for (c, rx, ry, rot) in blobs {                                 // little leaves, paler where the light falls
            for _ in 0..<Int(rx * ry * 1.5) {
                let t = r.range(0, 6.28), d = r.unit().squareRoot() * 0.95
                let lx = cos(t) * d * rx, ly = sin(t) * d * ry
                let p = P(c.x + lx * cos(rot) - ly * sin(rot), c.y + lx * sin(rot) + ly * cos(rot))
                let sun = 0.5 + 0.5 * (ly / ry * 0.6 - lx / rx * 0.5)
                fillEllipse(ctx, R(p.x - 1, p.y - 0.6, 2, 1.3), out(RGBA(0x2F7040).mix(RGBA(0x9CCB5E), max(0, min(1, sun + r.range(-0.2, 0.2)))).with(0.9)))
            }
        }
        EasterArt.bow(ctx, P(32, 36.6), 5, out(EasterArt.pastels[(v + 2) % 5]))
        for x: CGFloat in [28.6, 35.4] { fillCircle(ctx, P(x, 48), 1.25, RGBA(0x120E18)) }
        EasterArt.fill(ctx, QuackArt.ellipse(P(32, 44.8), 1.7, 1.2), out(RGBA(0xF0668E)))
        drawSnow(ctx, along: [P(22.5, 50), P(32, 55.6), P(41.5, 50)], thick: 5, color: snow, seed: 4)
    }

    // MARK: - Small things

    /// A yellow diamond to warn the traffic, or a finger post for the hunt.
    static func sign(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let kind = r.int(0, 2)
        let bmp = cached("sign\(kind)", scale) {
            makeBitmap(58, 74, scale: scale, tone: Light.near) { ctx in
                if kind == 0 {
                    fillRect(ctx, R(28, 0, 2, 48), out(RGBA(0x9AA0B4)))
                    fillRect(ctx, R(29.2, 0, 0.8, 48), out(RGBA(0x6A7088)))
                    let c = P(29, 50)
                    fill(ctx, [P(c.x, c.y + 20), P(c.x + 20, c.y), P(c.x, c.y - 20), P(c.x - 20, c.y)].map { P(c.x + ($0.x - c.x) * 0.98, c.y + ($0.y - c.y) * 0.98) }, out(RGBA(0x1A1820)))
                    fillPoly(ctx, [P(c.x, c.y + 18.4), P(c.x + 18.4, c.y), P(c.x, c.y - 18.4), P(c.x - 18.4, c.y)], out(RGBA(0x1A1820)))
                    fillPoly(ctx, [P(c.x, c.y + 17.4), P(c.x + 17.4, c.y), P(c.x, c.y - 17.4), P(c.x - 17.4, c.y)], out(RGBA(0xFFC928)))
                    let black = out(RGBA(0x1A1820))
                    for p in EasterArt.sittingRabbit(P(c.x + 2.6, c.y - 7), 17) { EasterArt.fill(ctx, p, black) }
                    for (x, h) in [(CGFloat(-5.4), CGFloat(6)), (-10.2, 5)] { EasterArt.fill(ctx, EasterArt.eggPath(P(c.x + x, c.y - 7 + h / 2), h), black) }
                    drawSnow(ctx, along: [P(c.x - 9, c.y + 9.6), P(c.x, c.y + 18.6), P(c.x + 9, c.y + 9.6)], thick: 2.6, color: snow, seed: 8)
                } else {
                    let wood = out(RGBA(0xC89A62)), dark = out(RGBA(0x8A5E36))
                    fillRect(ctx, R(27.4, 0, 3.4, 52), dark)
                    fillRect(ctx, R(27.4, 0, 1.2, 52), wood)
                    for d: CGFloat in [-1, 1] {                         // it has ears too
                        EasterArt.fill(ctx, QuackArt.ellipse(P(29.1 + d * 3.4, 60), 2.3, 8.4, rot: d * -0.22), out(RGBA(0xFBF6F0)))
                        EasterArt.fill(ctx, QuackArt.ellipse(P(29.1 + d * 3.4, 59.6), 1.0, 6, rot: d * -0.22), out(EasterFolk.blush))
                    }
                    for (i, t) in (kind == 1 ? ["EGG HUNT", "CARROTS"] : ["THIS WAY", "NO, THIS WAY"]).enumerated() {
                        let y: CGFloat = 40 - CGFloat(i) * 15, right = i == 0
                        let board = right ? [P(7, y), P(46, y), P(53, y + 5.6), P(46, y + 11.2), P(7, y + 11.2)] : [P(51, y), P(12, y), P(5, y + 5.6), P(12, y + 11.2), P(51, y + 11.2)]
                        fillPoly(ctx, board.map { P($0.x + 0.5, $0.y - 0.9) }, dark)
                        fillPoly(ctx, board, out(i == 0 ? EasterArt.butter : EasterArt.mint))
                        drawLabel(ctx, t, font: fittedFont("AmericanTypewriter-Bold", t, maxWidth: 35, maxSize: 7.6), center: P(right ? 27.4 : 30.6, y + 5.6), color: out(RGBA(0x6A2A5A)))
                        drawSnow(ctx, along: [P(board[3].x, y + 11.2), P(board[4].x, y + 11.2)], thick: 2.2, color: snow, seed: UInt64(20 + i))
                    }
                }
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 29, g.y - 5)))]
    }

    /// Two or three eggs on the verge with somebody inside.
    static func brood(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let box = plainLayer()
        let n = r.int(2, 3)
        for i in 0..<n {
            let h = [CGFloat(25), 19, 22][i]
            let e = EasterFolk.hatching(EasterArt.coat(i * 4 + r.int(0, 3), 3), h, phase: r.unit(), period: CFTimeInterval(r.range(5.5, 8)), scale: scale)
            e.position = P([CGFloat(-10), 11, 30][i] - (n == 3 ? 8 : 0), [CGFloat(0), -1, 0.6][i])
            box.addSublayer(e)
        }
        return [(0, framed(box, half: 42, height: 40, at: P(g.x, g.y - 3)))]
    }

    /// A basket that somebody has put down and forgotten.
    static func lostBasket(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let v = r.int(0, 3)
        let bmp = cached("basket\(v)", scale) {
            makeBitmap(48, 56, scale: scale, tone: Light.near) { ctx in
                EasterArt.basket(ctx, P(24, 1), width: 32, eggs: (0..<7).map { EasterArt.coat($0 + v * 9, 21) }, ribbon: EasterArt.pastels[v], tint: out)
                drawSnow(ctx, along: [P(3, 1.6), P(45, 1.6)], thick: 3, color: snow, seed: 12)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 24, g.y - 4)))]
    }

    /// Somebody small, looking for eggs in the wrong place.
    static func hunter(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        if Env.foul || Env.isNight { return [] }
        let l = EasterFolk.stroller(r.int(0, 5), tall: r.range(19, 23), child: true, walking: false, scale: scale, rng: &r)
        if r.chance(0.5) { l.transform = CATransform3DMakeScale(-1, 1, 1) }
        return [(0, framed(l, half: 20, height: 34, at: P(g.x, g.y - 1)))]
    }

    // MARK: - The garden

    /// A garden with an egg hunt in it: a way in, a cottage that is also an egg, a hutch, a pole with ribbons, and a basket to sit in.
    static func garden(_ plan: StreetPlan, rng r: inout RNG) {
        let s = plan.scale, seed = r.next()
        var middle = ["cottage", "hutch", "ribbons", "basket"]
        for i in stride(from: middle.count - 1, to: 0, by: -1) { middle.swapAt(i, r.int(0, i)) }
        let cells = ["gate"] + middle.flatMap { $0 == middle[1] || $0 == middle[3] ? [$0, "green"] : [$0] }
        let widths: [String: CGFloat] = ["gate": 138, "cottage": 168, "hutch": 120, "ribbons": 184, "basket": 142, "green": 96]
        var level: [(CGFloat, CGFloat)] = []                            // stretches that are flat, at the height of the sidewalk
        var total: CGFloat = 0
        for c in cells {
            let w = widths[c] ?? 100
            if c == "cottage" || c == "basket" || c == "gate" { level.append((total + w / 2, w * 0.3)) }
            total += w
        }
        func groundY(_ px: CGFloat) -> CGFloat {
            var y = ParkArt.groundY(px, total: total, seed: seed)
            for (c, half) in level { y *= smooth(half, half + 46, abs(px - c)) }
            return y
        }
        plan.addGap(10)
        var px: CGFloat = 0
        for (i, kind) in cells.enumerated() {
            let w = widths[kind] ?? 100, x0 = px, last = i == cells.count - 1
            px += w
            plan.add { [unowned plan] r, x in
                var layers: Placed = [(0, lawn(at: x, px: x0, width: w, total: total, scale: s, seed: seed, groundY))]
                func at(_ dx: CGFloat) -> CGPoint { P(x + dx, groundY(x0 + dx)) }
                switch kind {
                case "gate":
                    layers += gate(at: P(x + w / 2, 0), scale: s, rng: &r)
                case "cottage":
                    layers += StreetPlan.remap(Env.dressing.base?.tree(at: at(18), scale: s, rng: &r) ?? [])
                    layers += cottage(at: P(x + w * 0.56, 0), scale: s, rng: &r)
                    plan.mark(.door(.gifts), x: x + w * 0.56)
                case "hutch":
                    layers += hutch(at: at(w * 0.46), scale: s, rng: &r)
                    layers += StreetPlan.remap(hunter(at: at(w * 0.9), scale: s, rng: &r))
                case "ribbons":
                    layers += ribbons(at: at(w / 2), scale: s, rng: &r)
                case "basket":
                    layers += bigBasket(at: P(x + w * 0.46, 0), scale: s, rng: &r)
                    plan.mark(.place("easterBasket"), x: x + w * 0.46, y: 31)
                default:
                    layers += StreetPlan.remap(eggTree(at: at(w * 0.5), height: r.range(128, 152), grand: false, scale: s, rng: &r))
                    layers += StreetPlan.remap(bigRabbit(at: at(w * 0.16), scale: s, rng: &r))
                    layers += StreetPlan.remap(hunter(at: at(w * 0.8), scale: s, rng: &r))
                }
                if kind != "gate" && kind != "cottage" && kind != "basket" { layers.append((2, pickets(at: x, width: w, scale: s))) }
                return StreetPlan.item(layers, x: x, width: w + (last ? 12 : 0))
            }
        }
    }

    private static func lawn(at x: CGFloat, px: CGFloat, width: CGFloat, total: CGFloat, scale: CGFloat, seed: UInt64, _ groundY: @escaping (CGFloat) -> CGFloat) -> CALayer {
        let drop: CGFloat = 14, g = Env.dressing.lawn, dusted = Env.snowy && !g.glints
        let bmp = makeBitmap(width + 2, 46, scale: scale, tone: Light.near) { ctx in
            let surface = (0...Int(width / 2) + 1).map { P(CGFloat($0) * 2, drop + groundY(px - 1 + CGFloat($0) * 2)) }
            func foot(_ q: CGFloat) -> CGFloat {                       // it thins out to nothing at either end
                let u = min(1, max(0, min(q, total - q) / 34))
                return drop * (1 - sqrt(u * (2 - u)))
            }
            let under = surface.reversed().map { P($0.x, min($0.y, foot(px - 1 + $0.x))) }
            clipped(ctx, to: surface + under) {
                vGradient(ctx, R(0, 0, width + 2, 46), [(0, g.bottom), (0.3, g.middle), (0.75, g.upper), (1, g.top)])
            }
            ctx.setLineJoin(.round)
            strokeLine(ctx, surface, (dusted ? RGBA(0xE2EAFF) : g.rim).with(0.9), dusted ? 3 : 1.2)
            Env.dressing.litter(ctx, width: width + 2, absX: px, seed: seed, park: true) { drop + groundY(px - 1 + $0) }
            for i in 0..<(g.glints ? Int(width / 8) : 0) {
                let gx = CGFloat(i) * 8 + 8 * hash01(i &+ Int(px), seed &+ 3), top = drop + groundY(px - 1 + gx)
                fillCircle(ctx, P(gx, top - 1.5 - (top - 3) * hash01(i &+ Int(px), seed &+ 4)), 0.5, RGBA(0xFFFFFF, 0.3 + 0.5 * hash01(i &+ Int(px), seed &+ 9)))
            }
        }
        return imageLayer(bmp, origin: P(x - 1, -drop))
    }

    /// White pickets, with a painted egg on every post.
    private static func pickets(at x: CGFloat, width: CGFloat, scale: CGFloat) -> CALayer {
        let white = out(RGBA(0xFBFAF6)), shade = out(RGBA(0xC4C2D2))
        let bmp = makeBitmap(width, 30, scale: scale, tone: Light.near) { ctx in
            for y: CGFloat in [5, 12] { fillRect(ctx, R(0, y, width, 1.7), shade) }
            var px: CGFloat = 1.2
            while px < width - 2 {
                fillPoly(ctx, [P(px, 1), P(px + 3, 1), P(px + 3, 15), P(px + 1.5, 17.4), P(px, 15)], white)
                fillRect(ctx, R(px + 2.3, 1, 0.7, 14), shade)
                px += 5.2
            }
            var post: CGFloat = 0, i = Int(abs(x).truncatingRemainder(dividingBy: 97))
            while post < width - 6 {
                fillRect(ctx, R(post, 0, 4.6, 19), white)
                fillRect(ctx, R(post + 3.4, 0, 1.2, 19), shade)
                fillRect(ctx, R(post - 0.6, 18.4, 5.8, 1.4), white)
                EasterArt.egg(ctx, P(post + 2.3, 23.4), 7.6, EasterArt.coat(i, 15), tint: out)
                drawSnow(ctx, along: [P(post - 0.8, 19.6), P(post + 5.4, 19.6)], thick: 1.5, color: snow, seed: UInt64(3 + i))
                post += 46
                i += 1
            }
            drawSnow(ctx, along: [P(0, 13.7), P(width, 13.7)], thick: 1.6, color: snow, seed: 71)
        }
        return imageLayer(bmp, origin: P(x, -3))
    }

    /// The way in: a trellis arch with flowers up it, and ears.
    private static func gate(at b: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let W: CGFloat = 136, pad: CGFloat = 14, mid = W / 2
        let fx = FX()
        fx.offset = P(pad, 16)
        var fr = r.fork()
        let bmp = makeBitmap(W + 2 * pad, 16 + 142, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: 16)
            let white = out(RGBA(0xFBFAF6)), shade = out(RGBA(0xBDBBD0))
            drawPool(ctx, at: P(mid, -3), rx: 66, ry: 12, color: RGBA(0xFFE2C0), alpha: 0.4)
            for px: CGFloat in [12, W - 12] {                           // lattice posts
                for d: CGFloat in [-6, 4] { fillRect(ctx, R(px + d, 0, 2.2, 78), white); fillRect(ctx, R(px + d + 1.5, 0, 0.7, 78), shade) }
                var y: CGFloat = 2
                while y < 74 {
                    strokeLine(ctx, [P(px - 5, y), P(px + 5, y + 8)], white, 1.0)
                    strokeLine(ctx, [P(px + 5, y), P(px - 5, y + 8)], shade, 1.0)
                    y += 8
                }
            }
            func arc(_ rise: CGFloat, _ inset: CGFloat) -> [CGPoint] { (0...30).map { let t = CGFloat($0) / 30; return P(lerp(6 + inset, W - 6 - inset, t), 76 + rise * 4 * t * (1 - t)) } }
            ctx.setLineJoin(.round)
            strokeLine(ctx, arc(32, 0), shade, 3.4)
            strokeLine(ctx, arc(33, 0), white, 2.2)
            for d: CGFloat in [-1, 1] {                                 // ears, as on everything
                let e = QuackArt.ellipse(P(mid + d * 11, 122), 6, 18, rot: d * (d > 0 ? -0.34 : -0.16))
                EasterArt.soft(ctx, [e], out(RGBA(0xFFFFFF)), out(RGBA(0xD8D0DC)))
                EasterArt.fill(ctx, QuackArt.ellipse(P(mid + d * 11, 121), 2.8, 13, rot: d * (d > 0 ? -0.34 : -0.16)), out(EasterFolk.blush))
            }
            let board = QuackArt.smooth([P(mid - 47, 82), P(mid - 46, 99), P(mid, 108), P(mid + 46, 99), P(mid + 47, 82), P(mid, 88)])
            EasterArt.fill(ctx, QuackArt.smooth([P(mid - 49.4, 79.6), P(mid - 48.6, 101), P(mid, 110.6), P(mid + 48.6, 101), P(mid + 49.4, 79.6), P(mid, 85.6)]), out(RGBA(0xFFFDF6)))
            EasterArt.fill(ctx, board, out(RGBA(0x8A5AC0)))
            let words = "EASTER EGG HUNT"
            drawLitLabel(ctx, words, font: fittedFont("Rockwell-Bold", words, maxWidth: 70, maxSize: 11, kern: 0.6), center: P(mid, 95.6), color: EasterArt.indoors(RGBA(0xFFE992)), blur: 3 * scale, core: 0.4, kern: 0.6)
            for (k, p) in arc(33, 0).enumerated() where k % 2 == 0 && abs(p.x - mid) > 44 { bloomAt(ctx, P(p.x, p.y), rng: &fr) }
            for px: CGFloat in [12, W - 12] {
                var y: CGFloat = 4
                while y < 74 {                                          // something climbing
                    let q = P(px + sin(y / 7) * 5, y)
                    fillEllipse(ctx, R(q.x - 2.2, q.y - 1.4, 4.4, 2.8), out(EasterArt.leaf.scaled(Env.cover > 0.8 ? 0.6 : 0.95)))
                    if fr.chance(0.5) { bloomAt(ctx, P(q.x, q.y + 2), rng: &fr) }
                    y += 5
                }
                drawSnow(ctx, along: [P(px - 9, 0), P(px + 9, 0)], thick: 3, color: snow, seed: fr.next())
            }
            drawSnow(ctx, along: Array(arc(33, 0)[4...26]).map { P($0.x, $0.y + 2) }, thick: 2.8, color: snow, seed: fr.next(), highlight: true)
            EasterArt.egg(ctx, P(mid, 74), 15, EasterArt.Coat(look: .daisies, base: EasterArt.pink, a: EasterArt.cream, b: EasterArt.sky), tint: out)
            strokeLine(ctx, [P(mid, 82), P(mid, 88)], out(EasterArt.gold), 0.7)
            fx.string(ctx, [P(18, 76), P(mid, 83), P(W - 18, 76)], sag: 4, spacing: 5, span: 26, colors: FX.festive, rad: 1.05)
        }
        return [(1, fx.finish(bmp, scale: scale, rng: &r, pattern: 0).placed(at: P(b.x - mid - pad, b.y - 16)))]
    }

    private static func bloomAt(_ ctx: CGContext, _ p: CGPoint, rng r: inout RNG) {
        for d: CGFloat in [-1, 1] { fillEllipse(ctx, R(p.x + d * 2.4 - 1.6, p.y - 1.4, 3.2, 2), out(EasterArt.leaf.scaled(0.9))) }
        EasterArt.daisy(ctx, p, r.range(2.2, 3.1), r.pick([EasterArt.pink, EasterArt.cream, EasterArt.butter, EasterArt.lilac]), tint: out)
    }

    /// Number 1, Egg Street: a cottage in the shape of its owner's opinions. There is a door, and Quack knows it.
    private static func cottage(at b: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let H: CGFloat = 116, pad: CGFloat = 26, mid: CGFloat = 52 + pad
        let fx = FX()
        fx.offset = P(mid, 18)
        var fr = r.fork()
        let scheme = r.pick([(EasterArt.cream, EasterArt.pink, EasterArt.sky), (RGBA(0xFBC4D6), EasterArt.cream, EasterArt.lilac), (RGBA(0xCDEBFA), EasterArt.butter, EasterArt.pink)])
        let bmp = makeBitmap(mid * 2, 18 + H + 30, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: mid, y: 18)
            drawPool(ctx, at: P(0, -3), rx: 56, ry: 13, color: RGBA(0xFFD9A0), alpha: 0.55)
            let c = P(0, H * 0.455), shell = EasterArt.eggPath(c, H)
            fillRect(ctx, R(20, H * 0.76, 10, 24), out(RGBA(0xC8705A)))                     // chimney
            fillRect(ctx, R(26, H * 0.76, 4, 24), out(RGBA(0x9A4E42)))
            fillRect(ctx, R(18.6, H * 0.76 + 22, 12.8, 3), out(RGBA(0xF4E8DC)))
            drawSnow(ctx, along: [P(18, H * 0.76 + 25), P(32, H * 0.76 + 25)], thick: 3, color: snow, seed: 2)
            ctx.saveGState()
            ctx.clip(to: R(-80, 0, 160, 200))
            QuackArt.outline(ctx, [shell], width: 0.4)
            ctx.addPath(shell)
            ctx.clip()
            ctx.translateBy(x: c.x, y: c.y)
            fillRect(ctx, R(-H, -H, H * 2, H * 2), out(scheme.0))
            for (y, col) in [(CGFloat(0.16), scheme.1), (0.225, scheme.2), (0.37, scheme.1)] { EasterArt.band(ctx, H, y, y + 0.045, out(col)) }
            for i in -3...3 {
                let u = CGFloat(i) / 3.1
                fillCircle(ctx, P(sin(u * .pi / 2) * H * 0.33, H * 0.315 - H * 0.03 * (1 - u * u)), H * 0.021, out(i % 2 == 0 ? scheme.2 : EasterArt.butter))
            }
            EasterArt.band(ctx, H, -0.5, -0.36, out(scheme.2.scaled(0.9)))
            for i in -4...4 { EasterArt.daisy(ctx, P(CGFloat(i) * 9.4, -H * 0.395 + abs(CGFloat(i)) * 0.5), 2.7, i % 2 == 0 ? EasterArt.cream : EasterArt.butter, tint: out) }
            EasterArt.shade(ctx, H)
            ctx.restoreGState()
            // two round windows upstairs and one down, with boxes of flowers
            for (p, rad) in [(P(-15, 72), CGFloat(8)), (P(15, 72), CGFloat(8)), (P(28, 33), CGFloat(8.4)), (P(-28, 33), CGFloat(8.4))] {
                drawGlow(ctx, at: p, radius: rad * 2.2, color: RGBA(0xFFD98A), alpha: 0.35)
                fillCircle(ctx, p, rad, out(RGBA(0xFFFDF6)))
                fillCircle(ctx, p, rad - 1.5, Light.lamp > 0.4 ? RGBA(0xFFDB8C) : out(RGBA(0x9FC4DE)))
                if p.y > 50 && p.x < 0 { EasterArt.rabbitFace(ctx, P(p.x, p.y - 1.4), 5.4, RGBA(0x4A2A40, 0.85)) }
                fillRect(ctx, R(p.x - rad + 1, p.y - 0.5, rad * 2 - 2, 1), out(RGBA(0xFFFDF6)))
                fillRect(ctx, R(p.x - 0.5, p.y - rad + 1, 1, rad * 2 - 2), out(RGBA(0xFFFDF6)))
                fillRect(ctx, R(p.x - rad, p.y - rad - 2, rad * 2, 3.4), out(scheme.1.mix(RGBA(0x8A4A6A), 0.25)))
                for k in 0..<5 { EasterArt.daisy(ctx, P(p.x - rad + 1.8 + CGFloat(k) * (rad * 2 - 3.6) / 4, p.y - rad + 2.4), 1.7, [EasterArt.pink, EasterArt.butter, EasterArt.cream][k % 3], tint: out) }
            }
            // the door
            let dw: CGFloat = 17, dh: CGFloat = 32
            func door(_ grow: CGFloat) -> CGPath { CGPath(roundedRect: R(-dw / 2 - grow, -14, dw + grow * 2, dh + 14 + grow), cornerWidth: dw / 2 + grow - 0.01, cornerHeight: dw / 2 + grow - 0.01, transform: nil) }
            ctx.saveGState()
            ctx.clip(to: R(-20, 0, 40, 60))
            EasterArt.fill(ctx, door(2.4), out(RGBA(0xFFFDF6)))
            EasterArt.soft(ctx, [door(0)], out(RGBA(0x9C72D8)), out(RGBA(0x6E48B0)))
            ctx.restoreGState()
            for k: CGFloat in [-3.4, 0, 3.4] { fillRect(ctx, R(k - 0.2, 1, 0.5, 29), out(RGBA(0x4E2E88)).with(0.6)) }
            fillCircle(ctx, P(0, 23), 3.2, out(RGBA(0xFFFDF6)))
            fillCircle(ctx, P(0, 23), 2.3, Light.lamp > 0.4 ? RGBA(0xFFDB8C) : out(RGBA(0x9FC4DE)))
            fillCircle(ctx, P(5.6, 13.6), 0.9, out(EasterArt.gold))
            fillRect(ctx, R(-13, -1.6, 26, 2.2), out(RGBA(0xD8D2DE)))
            for lx: CGFloat in [-13.4, 13.4] {
                drawGlow(ctx, at: P(lx, 27), radius: 12, color: RGBA(0xFFD890), alpha: 0.6)
                fillRound(ctx, R(lx - 1.4, 25, 2.8, 4), 0.8, out(RGBA(0xFFF0C8)))
                fillRect(ctx, R(lx - 1.8, 29, 3.6, 1), RGBA(0x0A0A12))
            }
            for px: CGFloat in [-17, 17] { Env.dressing.pot(ctx, P(px, -0.4), height: 17, fx: fx, rng: &fr) }
            // a weathercock, in the circumstances a hen
            let top = H * 0.955
            strokeLine(ctx, [P(0, top), P(0, top + 15)], StreetArt.ink, 1)
            strokeLine(ctx, [P(-7, top + 7), P(7, top + 7)], StreetArt.ink, 0.8)
            EasterArt.fill(ctx, QuackArt.smooth([P(-7, top + 20), P(-5, top + 16), P(0, top + 14), P(4.4, top + 16), P(5.6, top + 20.4), P(8, top + 20.6), P(5.6, top + 22.8), P(3.6, top + 22), P(2, top + 18.6), P(-2.4, top + 18.8)]), out(EasterArt.gold))
            drawSnow(ctx, along: (0...8).map { let t = CGFloat($0) / 8 - 0.5; return P(t * 56, H * 0.955 - t * t * 76) }, thick: 7, color: snow, seed: 6, highlight: true)
            drawSnow(ctx, along: [P(-48, 0), P(-22, 0)], thick: 4, color: snow, seed: 14)
            drawSnow(ctx, along: [P(22, 0), P(48, 0)], thick: 4, color: snow, seed: 15)
            fx.string(ctx, [P(-37, 50), P(37, 50)], sag: 5.5, spacing: 4.6, span: 25, colors: FX.festive, rad: 1.0)
        }
        let l = fx.finish(bmp, scale: scale, rng: &r).placed(at: P(b.x - mid, b.y - 18))
        let puff = cached("puff", 2) { makeBitmap(20, 20, scale: 2, tone: Light.near) { drawGlow($0, at: P(10, 10), radius: 10, color: RGBA(0xE8E6F4), alpha: 0.7, additive: false) } }
        for i in 0..<3 {                                                // something in the oven
            let p = centeredImageLayer(puff, center: P(mid + 25, 18 + H * 0.76 + 30))
            let period: CFTimeInterval = 4.2, ph = CGFloat(i) / 3
            QuackPose.loop(p, "transform.translation.y", [0, 30], period: period, phase: ph, ease: false)
            QuackPose.loop(p, "transform.translation.x", [0, 5, 4, 12], period: period, phase: ph, ease: false)
            QuackPose.loop(p, "transform.scale", [0.4, 1.5], period: period, phase: ph, ease: false)
            QuackPose.loop(p, "opacity", [0, 0.8, 0.5, 0], period: period, phase: ph, ease: false)
            l.addSublayer(p)
        }
        return [(1, l)]
    }

    /// A hutch of two storeys, and the people who live in it.
    private static func hutch(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let W: CGFloat = 74
        func box(_ front: Bool) -> Bitmap {
            makeBitmap(W + 16, 76, scale: scale, tone: Light.near) { ctx in
                ctx.translateBy(x: 8, y: 0)
                let wood = out(RGBA(0xD8A468)), dark = out(RGBA(0x9A6A3C))
                if !front {
                    fillRect(ctx, R(3, 8, W - 6, 48), out(RGBA(0x5A3A2A)))
                    drawGlow(ctx, at: P(W / 2, 32), radius: 40, color: RGBA(0xFFC070), alpha: 0.5)
                    for y: CGFloat in [10, 33] { for i in 0..<16 { strokeLine(ctx, [P(4 + CGFloat(i) * 4.4, y), P(7 + CGFloat(i * 7 % 64), y + 4.6)], out(EasterArt.straw), 0.8) } }
                    return
                }
                for x: CGFloat in [3, W - 7] { fillRect(ctx, R(x, 0, 4, 58), dark); fillRect(ctx, R(x, 0, 1.4, 58), wood) }
                fillRect(ctx, R(W / 2 - 1.6, 8, 3.2, 48), wood)
                for y: CGFloat in [7, 30, 54] { fillRect(ctx, R(2, y, W - 4, 3.4), wood); fillRect(ctx, R(2, y, W - 4, 1), dark) }
                ctx.setStrokeColor(out(RGBA(0xE8E4EC)).with(0.4).cg)    // chicken wire, whatever they may think of the name
                ctx.setLineWidth(0.3)
                for i in 0..<16 {
                    ctx.move(to: P(6 + CGFloat(i) * 4.2, 10)); ctx.addLine(to: P(6 + CGFloat(i) * 4.2 + 2, 54))
                    if i < 11 { ctx.move(to: P(6, 11 + CGFloat(i) * 4)); ctx.addLine(to: P(W - 6, 11 + CGFloat(i) * 4)) }
                }
                ctx.strokePath()
                let roof = [P(-5, 57), P(W + 5, 57), P(W - 3, 69), P(3, 69)]
                fillPoly(ctx, roof, out(RGBA(0xE0688E)))
                for i in 0..<12 { strokeLine(ctx, [P(-1 + CGFloat(i) * 7, 57), P(5 + CGFloat(i) * 6, 69)], out(RGBA(0xB84A72)), 0.5) }
                fillRect(ctx, R(-5, 56, W + 10, 1.8), out(RGBA(0xFFFDF6)))
                let board = R(W / 2 - 20, 55.4, 40, 9.4)
                fillRound(ctx, board, 2, out(RGBA(0xFFFDF6)))
                drawLabel(ctx, "HARE B&B", font: makeFont("AmericanTypewriter-Bold", 6.6), center: P(board.midX, board.midY), color: out(RGBA(0x8A3A6A)))
                drawSnow(ctx, along: [P(2, 69), P(W - 2, 69)], thick: 5, color: snow, seed: 9, highlight: true)
                strokeLine(ctx, [P(W + 3, 57), P(W + 3, 40)], out(EasterArt.gold), 0.5)                       // tonight's dinner
                fillPoly(ctx, [P(W + 0.6, 40), P(W + 5.4, 40), P(W + 3, 28)], out(RGBA(0xF58A2C)))
                for d: CGFloat in [-2, 0, 2] { strokeLine(ctx, [P(W + 3, 40), P(W + 3 + d, 44.6)], out(EasterArt.leaf), 0.9) }
                drawSnow(ctx, along: [P(-2, 0.6), P(W + 2, 0.6)], thick: 3, color: snow, seed: 10)
            }
        }
        let origin = P(g.x - W / 2 - 8, g.y - 3)
        let l = plainLayer()
        let back = box(false)
        l.bounds = CGRect(origin: .zero, size: back.size)
        l.position = origin
        l.addSublayer(imageLayer(back, origin: .zero))
        var furs = EasterFolk.Fur.all
        furs.swapAt(0, r.int(0, 2))
        for (i, p) in [P(26, 10), P(64, 10), P(44, 33)].enumerated() {
            let b = EasterFolk.stillRabbit(furs[i], front: true, scale: scale)
            b.transform = CATransform3DMakeScale(0.46, 0.46, 1)
            let hop = plainLayer()
            hop.position = p
            hop.addSublayer(b)
            QuackPose.loop(hop, "transform.translation.y", [0, 0, 2.2, 0, 1.6, 0, 0, 0], period: CFTimeInterval(r.range(3, 5)), phase: r.unit())
            QuackPose.loop(hop, "transform.translation.x", [-4, 5, -4], period: CFTimeInterval(r.range(6, 9)), phase: r.unit())
            l.addSublayer(hop)
        }
        l.addSublayer(imageLayer(box(true), origin: .zero))
        return [(1, l)]
    }

    /// Rabbits round a ribbon pole. Each goes back and forth on the end of its own ribbon.
    private static func ribbons(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let H: CGFloat = 122, ring = plainLayer()
        let top = P(0, H)
        func dancer(_ i: Int, _ dx: CGFloat, _ y: CGFloat, _ k: CGFloat) -> CALayer {
            let swing = plainLayer()
            swing.position = top
            let paw = P(dx + (dx < 0 ? 1 : -1) * 9 * k, y + 13 * k - H)
            let c = EasterArt.pastels[i % 5]
            let box = R(min(0, paw.x) - 4, paw.y - 2, abs(paw.x) + 8, -paw.y + 4)
            let rb = makeBitmap(box.width, box.height, scale: scale, tone: Light.near) { ctx in
                ctx.translateBy(x: -box.minX, y: -box.minY)
                ctx.setLineCap(.round)
                let sag = P(paw.x * 0.36, paw.y * 0.62)
                for (col, w) in [(c.scaled(0.72), CGFloat(2.3)), (c, 1.4)] {
                    ctx.move(to: .zero)
                    ctx.addQuadCurve(to: paw, control: sag)
                    ctx.setStrokeColor(out(col).cg)
                    ctx.setLineWidth(w)
                    ctx.strokePath()
                }
            }
            swing.addSublayer(imageLayer(rb, origin: box.origin))
            let b = EasterFolk.stillRabbit(EasterFolk.Fur.all[(i + i / 3) % 3], front: false, scale: scale)
            let turn = plainLayer()
            turn.transform = CATransform3DMakeScale(dx < 0 ? k : -k, k, 1)
            turn.position = P(dx, y - H)
            turn.addSublayer(b)
            let beat = CGFloat(i) * 0.5
            QuackPose.loop(b, "transform.translation.y", EasterFolk.arc.map { $0 * 7 }, period: 0.84, phase: beat, ease: false)
            QuackPose.loop(b, "transform.rotation.z", [0.1, 0.14, 0.08, 0, -0.06, -0.12, -0.14, -0.1, 0, 0.04, 0, 0.1], period: 0.84, phase: beat, ease: false)
            QuackPose.loop(b, "transform.scale.y", [1, 1.05, 1.04, 1.02, 1, 1, 1.01, 1.03, 0.97, 0.88, 0.94, 1], period: 0.84, phase: beat, ease: false)
            swing.addSublayer(turn)
            QuackPose.loop(swing, "transform.rotation.z", [-0.045, 0.045, -0.045], period: 3.36, phase: CGFloat(i) * 0.17)
            return swing
        }
        for (i, d) in [CGFloat(-34), 36].enumerated() { ring.addSublayer(dancer(i, d, 8, 0.5)) }
        let pole = makeBitmap(44, H + 24, scale: scale, tone: Light.near) { ctx in
            let x: CGFloat = 22
            clipped(ctx, to: [P(x - 2.2, 0), P(x + 2.2, 0), P(x + 1.6, H), P(x - 1.6, H)]) {
                fillRect(ctx, R(0, 0, 44, H), out(RGBA(0xFFFDF6)))
                var y: CGFloat = -6
                while y < H { fillPoly(ctx, [P(x - 3, y), P(x + 3, y + 5), P(x + 3, y + 10), P(x - 3, y + 5)], out(EasterArt.pink)); y += 10 }
                fillRect(ctx, R(x + 0.8, 0, 3, H), RGBA(0x200830, 0.22))
            }
            fillEllipse(ctx, R(x - 9, H - 3.4, 18, 6.4), out(EasterArt.leaf))
            for i in 0..<7 { EasterArt.daisy(ctx, P(x - 8 + CGFloat(i) * 2.7, H - 1.4 + (i % 2 == 0 ? 0 : 1.6)), 2, EasterArt.pastels[i % 5], tint: out) }
            EasterArt.egg(ctx, P(x, H + 11), 17, .golden, tint: out)
            drawGlow(ctx, at: P(x, H + 11), radius: 20, color: RGBA(0xFFE08A), alpha: 0.5)
            drawSnow(ctx, along: [P(x - 8, 1), P(x + 8, 1)], thick: 3, color: snow, seed: 3)
        }
        ring.addSublayer(imageLayer(pole, origin: P(-22, -4)))
        for (i, d) in [CGFloat(-66), 68, -16, 20].enumerated() { ring.addSublayer(dancer(i + 2, d, i < 2 ? 1 : -4, 0.56)) }
        return [(1, framed(ring, half: 90, height: H + 24, at: P(g.x, g.y - 1)))]
    }

    /// A basket quite big enough to sit in, with eggs hatching all round it.
    private static func bigBasket(at b: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        let v = r.int(0, 2)
        let bmp = cached("bigbasket\(v)", scale) {
            makeBitmap(84, 100, scale: scale, tone: Light.near) { ctx in
                EasterArt.basket(ctx, P(42, 4), width: 62, eggs: (0..<9).map { EasterArt.coat($0 + v * 10, 51) }, ribbon: [EasterArt.pink, EasterArt.lilac, EasterArt.sky][v], tint: out)
                drawSnow(ctx, along: [P(4, 4), P(80, 4)], thick: 4, color: snow, seed: 41, highlight: true)
            }
        }
        var layers: Placed = [(1, imageLayer(bmp, origin: P(b.x - 42, b.y - 4)))]
        let box = plainLayer()
        for (i, dx) in [CGFloat(-50), 46, 64].enumerated() {
            let h = [CGFloat(23), 20, 25][i]
            let e = EasterFolk.hatching(EasterArt.coat(i * 4 + r.int(0, 3), 3), h, phase: r.unit(), period: CFTimeInterval(r.range(5, 8)), scale: scale)
            e.position = P(dx, i == 1 ? -4 : -1)
            box.addSublayer(e)
        }
        layers.append((1, framed(box, half: 84, height: 50, at: P(b.x, b.y))))
        return layers
    }
}
