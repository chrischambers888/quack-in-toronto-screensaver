import AppKit
import QuartzCore

/// The blossom garden: a stretch of the route all of spring's own, after the cherry trees on the hillside in High Park.
/// Grass, a pond with a red bridge, a willow, and a rug under the biggest tree with somebody's lunch on it.
enum SpringGarden {

    private static func lit(_ c: UInt32, _ k: CGFloat = 1) -> RGBA { SpringFlora.lit(c, k) }
    private static let C = SpringCritters.self
    static let pond: (from: CGFloat, to: CGFloat) = (212, 432)
    static let total: CGFloat = 790
    static let rug: CGFloat = 556                                           // where the picnic is, from the left-hand end

    /// Height of the grass, `px` from the left-hand end. It is level round the pond.
    static func surface(_ px: CGFloat, _ seed: UInt64) -> CGFloat {
        let edge = smooth(0, 70, min(px, total - px)), hill = 7 + 15 * noise1(px / 120, seed) + 3 * noise1(px / 34, seed &+ 7)
        let level = smooth(pond.from - 50, pond.from, px) * (1 - smooth(pond.to, pond.to + 50, px))
        return lerp(hill, 15, level) * edge
    }

    static func build(_ plan: StreetPlan, rng r: inout RNG) {
        let s = plan.scale, seed = r.next()
        let cells: [(String, CGFloat)] = [("gate", 78), ("trees", 122), ("pond", 246), ("rug", 210), ("end", 134)]
        var at: CGFloat = 0
        for (kind, w) in cells {
            let px = at
            at += w
            plan.add { [unowned plan] r, x in
                func ground(_ dx: CGFloat) -> CGPoint { P(x + dx, surface(px + dx, seed)) }
                var layers = mound(at: x, px: px, width: w, seed: seed, scale: s)
                func add(_ p: Placed) { layers += StreetPlan.remap(p) }
                switch kind {
                case "gate":
                    layers += arch(at: ground(50), scale: s, rng: &r)
                case "trees":
                    add(SpringTrees.tree(.yoshino, at: ground(44), size: 0.84, scale: s, rng: &r))
                    add(SpringTrees.shrub(at: ground(98), height: 30, scale: s, rng: &r))
                    layers += admirers(at: P(x + 74, ground(74).y - 2), scale: s, rng: &r)
                    layers += lantern(at: P(x + 112, ground(112).y - 1), scale: s)
                case "pond":
                    add(SpringTrees.willow(at: ground(36), height: 150, scale: s, rng: &r))
                    layers += water(at: x + (pond.from - px), scale: s, rng: &r)
                case "rug":
                    add(Env.dressing.centrepiece(at: P(ground(112).x, ground(112).y + 2), height: r.range(198, 216), scale: s, rng: &r))
                    let rx = x + SpringGarden.rug - px
                    layers += picnic(at: P(rx, 3), scale: s)
                    plan.mark(.place("springpicnic"), x: rx, y: 5)
                default:
                    add(SpringTrees.tree(.kanzan, at: ground(54), size: 0.72, scale: s, rng: &r))
                    layers += StreetPlan.remap(StreetArt.bench(at: ground(28), scale: s))
                    plan.mark(.bench, x: x + 28, y: ground(28).y + 15)
                    add(Env.dressing.parkPiece(at: ground(92), scale: s, rng: &r))
                }
                return StreetPlan.item(layers, x: x, width: w)
            }
        }
    }

    private static func mound(at x: CGFloat, px: CGFloat, width: CGFloat, seed: UInt64, scale: CGFloat) -> Placed {
        let drop: CGFloat = 14, g = Env.dressing.lawn, H: CGFloat = 56
        let bmp = makeBitmap(width + 2, H, scale: scale, tone: Light.near) { ctx in
            func top(_ lx: CGFloat) -> CGFloat { drop + surface(px - 1 + lx, seed) }
            let line = (0...Int((width + 2) / 2)).map { P(CGFloat($0) * 2, top(CGFloat($0) * 2)) } + [P(width + 2, top(width + 2))]
            // at either end of the garden the near edge curves away into the sidewalk
            func foot(_ lx: CGFloat) -> CGFloat {
                let t = min(1, max(0, min(px - 1 + lx, total - px + 1 - lx)) / 44)
                return drop * (1 - sqrt(1 - (1 - t) * (1 - t)))
            }
            let near = line.reversed().map { P($0.x, min($0.y, foot($0.x))) }
            clipped(ctx, to: line + near) { vGradient(ctx, R(0, 0, width + 2, H), [(0, g.bottom), (0.3, g.middle), (0.75, g.upper), (1, g.top)]) }
            ctx.setLineJoin(.round)
            strokeLine(ctx, line, Env.snowy ? StreetArt.snowTop : g.rim.with(0.9), Env.snowy ? 3 : 1.2)
            Env.dressing.litter(ctx, width: width + 2, absX: px, seed: seed, park: true, surface: top)
        }
        return [(0, imageLayer(bmp, origin: P(x - 1, -drop)))]
    }

    private static func picture(_ at: CGPoint, _ box: CGRect, _ scale: CGFloat, plane: Int = 1, _ draw: (CGContext) -> Void) -> Placed {
        let bmp = makeBitmap(box.width, box.height, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: -box.minX, y: -box.minY)
            draw(ctx)
        }
        return [(plane, imageLayer(bmp, origin: P(at.x + box.minX, at.y + box.minY)))]
    }

    // MARK: The way in

    /// A wooden arch with climbing roses, or as much of them as there is yet.
    private static func arch(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var own = r.fork()
        return picture(g, R(-42, -6, 84, 100), scale) { ctx in
            let wood = lit(0xF4EFE4), dark = lit(0xB8B2A6)
            func curve(_ q: CGFloat) -> [CGPoint] { [P(-q, -3), P(-q, 46)] + (0...16).map { let a = .pi - .pi * CGFloat($0) / 16; return P(cos(a) * q, 46 + sin(a) * q * 0.92) } + [P(q, 46), P(q, -3)] }
            ctx.setLineJoin(.round)
            for q: CGFloat in [28, 21] { strokeLine(ctx, curve(q), dark, 2); strokeLine(ctx, curve(q).map { P($0.x - 0.4, $0.y + 0.2) }, wood, 1.2) }
            for y in stride(from: CGFloat(4), to: 46, by: 7) { for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(s * 21, y), P(s * 28, y + 3)], wood, 0.9) } }
            for i in 1..<12 { let a = .pi * CGFloat(i) / 12; strokeLine(ctx, [P(cos(a) * 21, 46 + sin(a) * 19.4), P(cos(a) * 28, 46 + sin(a) * 25.8)], wood, 0.9) }
            let line = curve(24.5), amount = smooth(-10, 60, SpringTime.day)
            for i in 0..<Int(240 * amount) {
                let t = own.unit() * CGFloat(line.count - 1), k = min(line.count - 2, Int(t)), p = lerp(line[k], line[k + 1], t - CGFloat(k))
                let q = P(p.x + own.gauss() * 4, p.y + own.gauss() * 3), a = own.range(0, 2 * .pi)
                SpringFlora.blade(ctx, q, P(q.x + cos(a) * 4.4, q.y + sin(a) * 4.4), 2.8, lit([0x3E7C3C, 0x569A48, 0x76B658][i % 3]))
            }
            let wisteria = SpringTime.stage != .green
            for i in 0..<Int((wisteria ? 20 : 34) * amount) {
                let t = own.unit() * CGFloat(line.count - 1), k = min(line.count - 2, Int(t)), p = lerp(line[k], line[k + 1], t - CGFloat(k)), q = P(p.x + own.gauss() * 4, p.y + own.gauss() * 3)
                if wisteria {
                    guard p.y > 30 else { continue }
                    for j in 0..<16 { let v = CGFloat(j) / 16, w = 2 * (1 - v * 0.8); fillCircle(ctx, P(q.x + own.range(-w, w), q.y - v * 11), 0.9 * (1 - v * 0.4), lit([0xB294E0, 0xCCB4F0, 0x9A7AD0][(i + j) % 3])) }
                } else { SpringFlora.ball(ctx, q, own.range(1.7, 2.6), RGBA(own.pick([0xF090B0, 0xF8C4D4, 0xE8607E]))) }
            }
            drawSnow(ctx, along: Array(line[5...14]), thick: 3, color: StreetArt.snowTop, seed: 61)
            for s: CGFloat in [-1, 1] { SpringFlora.tuft(ctx, P(s * 24, -3), 8, SpringGround.look(lawn: true).rim, blades: 7, rng: &own) }
        }
    }

    /// A stone lantern, lit at dusk.
    private static func lantern(at g: CGPoint, scale: CGFloat) -> Placed {
        var out = picture(g, R(-14, -2, 28, 48), scale) { ctx in
            let stone = lit(0xB4B0A6), dark = lit(0x7E7A74), light = lit(0xD4D0C6)
            func block(_ w0: CGFloat, _ w1: CGFloat, _ y0: CGFloat, _ y1: CGFloat) {
                fillPoly(ctx, [P(-w0, y0), P(w0, y0), P(w1, y1), P(-w1, y1)], stone)
                fillPoly(ctx, [P(w0 * 0.34, y0), P(w0, y0), P(w1, y1), P(w1 * 0.34, y1)], dark)
                strokeLine(ctx, [P(-w1, y1 - 0.2), P(w1, y1 - 0.2)], light, 0.5)
            }
            block(8, 7, 0, 3)
            block(2.7, 2.3, 3, 17)
            block(5, 7.4, 17, 20.4)
            block(5.2, 5.2, 20.4, 29)
            fillRound(ctx, R(-3, 21.8, 6, 6), 0.8, lit(0x3A3630))
            let cap = [P(-12, 29.6), P(-10, 29), P(10, 29), P(12, 29.6), P(4, 35.4), P(-4, 35.4)]
            fillPoly(ctx, cap, stone)
            fillPoly(ctx, [P(3, 29), P(10, 29), P(12, 29.6), P(4, 35.4), P(1.4, 35.4)], dark)
            fillCircle(ctx, P(0, 37), 2, stone)
            fillEllipse(ctx, R(-9, 30.2, 7, 2.4), lit(0x7A9A58).with(0.8))
            drawSnow(ctx, along: [P(-12, 30), P(-4, 35.6), P(4, 35.6), P(12, 30)], thick: 3, color: StreetArt.snowTop, seed: 21)
        }
        if Light.lamp > 0.3 {
            let glow = makeBitmap(60, 60, scale: scale) { ctx in
                drawGlow(ctx, at: P(30, 30), radius: 28, color: RGBA(0xFFC870), alpha: 0.6)
                fillRound(ctx, R(27, 27, 6, 6), 0.8, RGBA(0xFFE6A8))
            }
            let l = imageLayer(glow, origin: P(g.x - 30, g.y - 5.2))
            Anim.pulse(l, lo: 0.78, hi: 1, period: 3.4, phase: 0.3)
            out.append((1, l))
        }
        return out
    }

    /// Two people looking up at the blossom; one of them is taking its picture, like everybody.
    private static func admirers(at g: CGPoint, scale s: CGFloat, rng r: inout RNG) -> Placed {
        let all = plainLayer()
        all.bounds = R(0, 0, 30, 40)
        all.position = g
        let a = SpringPeople.walker(.any(&r), hands: .pointing, scale: s, walking: false), b = SpringPeople.walker(.any(&r), hands: r.chance(0.5) ? .flowers : .swinging, scale: s, walking: false)
        a.sublayerTransform = CATransform3DMakeScale(-1, 1, 1)               // facing the tree
        b.position = P(18, -1)
        b.sublayerTransform = CATransform3DMakeScale(-1, 1, 1)
        let phone = C.part("phone", R(-2, -2, 4, 6), s) { ctx in fillRound(ctx, R(-1.1, -1, 2.2, 4), 0.5, RGBA(0x1A1C24)); fillRect(ctx, R(-0.8, -0.5, 1.6, 3), RGBA(0xF4B8CC)) }.layer(at: P(-7.2, 28))
        all.addSublayer(b)
        all.addSublayer(a)
        all.addSublayer(phone)
        if Light.lamp > 0.3 || !SpringTime.fine {                           // nobody stands about in the dark, or in the wet
            return []
        }
        return [(1, all)]
    }

    // MARK: The pond

    /// The water, what floats on it, and the bridge. `x` is its left-hand end.
    private static func water(at x: CGFloat, scale s: CGFloat, rng r: inout RNG) -> Placed {
        let W = pond.to - pond.from, low: CGFloat = -3, high: CGFloat = 13
        var own = r.fork(), out: Placed = []
        let shore = QuackArt.smooth([P(3, 5), P(16, high - 1.4), P(60, high), P(120, high - 0.5), P(180, high), P(W - 14, high - 1.8), P(W - 3, 5), P(W - 18, -0.4), P(150, low), P(90, low + 0.5), P(30, low + 0.9)])
        // the sky, upside down; the bridge and the trees are in it too
        let sky = Light.sky, deep = sky.first?.1 ?? RGBA(0x24508A), pale = sky.count > 1 ? sky[sky.count / 2].1 : deep
        let bmp = makeBitmap(W, high - low + 8, scale: s) { ctx in
            ctx.translateBy(x: 0, y: 4 - low)
            ctx.addPath(shore)
            ctx.clip()
            vGradient(ctx, R(0, low, W, high - low), [(0, pale.mix(RGBA(0x0E3A4E), 0.5)), (0.55, pale.mix(RGBA(0x1E5A66), 0.28)), (1, deep.mix(RGBA(0x3A7A78), 0.24))])
            let dim: CGFloat = Env.isNight ? 0.36 : (Env.isDay ? 1 : 0.62)
            let pinks = SpringTime.blossom > 0.3 ? [RGBA(0xF6A8C6), RGBA(0xFBD0E0)] : [RGBA(0x8AC468), RGBA(0x6AAE58)]
            for i in 0..<46 {                                               // the blossom overhead
                let px = own.range(0, W), edge = abs(px - W / 2) / (W / 2)
                fillRound(ctx, R(px, lerp(low + 3, high - 1, own.unit()), own.range(6, 20), 0.9), 0.45, pinks[i % 2].scaled(dim).with(0.16 + 0.3 * edge))
            }
            var k: CGFloat = 0                                              // the bridge: a red smile, broken up by the ripples
            while k < 1 {
                let bx = lerp(38, W - 38, k), sag = 13 * 4 * k * (1 - k), y = high - 3 - sag * 0.72
                if y > low + 1 { fillRound(ctx, R(bx - 4 + own.range(-1, 1), y, 9, 1.1), 0.5, RGBA(0xD8402E).scaled(dim).with(0.5)) }
                k += 0.03
            }
            for _ in 0..<26 { fillRound(ctx, R(own.range(4, W - 20), own.range(low + 1, high - 1), own.range(5, 18), 0.4), 0.2, RGBA(0xFFFFFF).scaled(max(0.5, dim)).with(own.range(0.16, 0.44))) }
            if Light.lamp > 0.3 { drawPool(ctx, at: P(W * 0.1, 6), rx: 16, ry: 9, color: RGBA(0xFFC870), alpha: 0.5) }
        }
        out.append((0, imageLayer(bmp, origin: P(x, low - 4))))
        // glints, coming and going
        for i in 0..<5 {
            let g = imageLayer(ArtCache.bitmap("spring-glint-\(Int(s * 100))") {
                makeBitmap(30, 3, scale: s) { ctx in fillRound(ctx, R(2, 1.2, 20, 0.5), 0.25, RGBA(0xFFFFFF, 0.9)); fillRound(ctx, R(13, 0.3, 14, 0.4), 0.2, RGBA(0xFFFFFF, 0.7)) }
            }, origin: P(x + 14 + CGFloat(i) * 41, 0.5 + 2.2 * CGFloat(i * 2 % 5)))
            Anim.pulse(g, lo: 0, hi: Env.isNight ? 0.3 : 0.75, period: CFTimeInterval(r.range(2.6, 4.6)), phase: r.unit())
            out.append((0, g))
        }
        // stones along the edge, lily pads and reeds, all in one picture
        out += picture(P(x, 0), R(-8, low - 7, W + 16, 52), s, plane: 0) { ctx in
            for i in 0..<30 {
                let t = CGFloat(i) / 29, px = lerp(4, W - 4, t), y = low + 2 - 2.4 * sin(t * .pi) + 3 * pow(abs(t - 0.5) * 2, 6), w = own.range(6, 9.5), h = own.range(3, 4.6), g = own.range(0.82, 1.06)
                fillEllipse(ctx, R(px - w / 2, y - h * 0.9, w, h), lit(0x86827C, g))
                fillEllipse(ctx, R(px - w / 2 + 0.5, y - h * 0.5, w * 0.8, h * 0.52), lit(0xC2BDB2, g))
                if i % 4 == 1 { SpringFlora.tuft(ctx, P(px + 4, y - 2), 7, SpringGround.look(lawn: true).rim, blades: 5, rng: &own) }
            }
            let pads = smooth(16, 60, SpringTime.day)
            for (px, y, q) in [(CGFloat(26), CGFloat(3.6), CGFloat(6)), (37, 1.6, 5), (W - 40, 5.4, 5.4), (W - 28, 3, 6.4), (W - 52, 2.2, 4.4)] where pads > 0.05 {
                let k = q * lerp(0.5, 1, pads)
                fillEllipse(ctx, R(px - k, y - k * 0.24, k * 2, k * 0.5), lit(0x2E6A3C))
                fillEllipse(ctx, R(px - k, y - k * 0.16, k * 2, k * 0.48), lit(0x6AB058))
                fillPoly(ctx, [P(px, y + k * 0.06), P(px + k * 1.02, y + k * 0.2), P(px + k * 0.94, y - 0.1)], lit(0x3E7E8A))
                if pads > 0.7 && q > 5.2 { for j in 0..<7 { let a = .pi * (0.08 + 0.84 * CGFloat(j) / 6); SpringFlora.blade(ctx, P(px - 1, y + 0.6), P(px - 1 + cos(a) * 3.6, y + 0.6 + sin(a) * 3.8), 1.7, lit(j % 2 == 0 ? 0xFBE0EA : 0xF4A8C4)) } }
            }
            for (x0, n) in [(CGFloat(6), 9), (W - 18, 10)] {                 // bulrushes
                for i in 0..<n {
                    let bx = x0 + CGFloat(i) * 1.9, h = own.range(20, 36), lean = own.range(-3, 3)
                    SpringFlora.blade(ctx, P(bx, 4), P(bx + lean * 1.6, 4 + h), 1.5, lit(i % 2 == 0 ? 0x6A9A4A : 0x86B45C), bend: lean)
                    if i % 3 == 1 { strokeLine(ctx, [P(bx, 4), P(bx + lean * 0.5, 4 + h * 0.9)], lit(0x7A9A52), 0.5); fillRound(ctx, R(bx + lean * 0.5 - 0.9, h * 0.8, 1.9, 6.4), 0.9, lit(0x6A4226)) }
                }
            }
            if SpringTime.petals > 0.1 {                                    // petals gather along the shore
                for _ in 0..<Int(190 * SpringTime.petals) {
                    let px = own.range(8, W - 8), t = own.unit(), near = pow(t, 2) * (high - low - 4)
                    SpringFlora.spot(ctx, P(px, high - 1.6 - near), own.range(0.6, 1.1), 0.4, 0, lit(own.pick([0xF8BCD2, 0xFFE8F0, 0xF29CBE])).with(0.9))
                }
            }
            if Env.snowy { drawSnow(ctx, along: [P(4, low + 1.4), P(W / 2, low), P(W - 4, low + 1.4)], thick: 1.8, color: StreetArt.snowTop, seed: 90) }
        }
        // somebody lives here
        if !Env.isNight {
            let family = plainLayer(), y = CGFloat(5.5)
            family.addSublayer(C.mallard(size: 0.92, scale: s, drake: SpringTime.day <= 24, afloat: true))
            if SpringTime.day > 24 { for i in 0..<4 { let c = C.chick(size: 0.86, scale: s, afloat: true, phase: CGFloat(i) * 0.3); c.position = P(-20 - CGFloat(i) * 9, CGFloat(i % 2) * -0.8); family.addSublayer(c) } }
            let holder = plainLayer(), a = x + 74, b = x + W - 46
            holder.bounds = R(0, 0, 10, 10)
            holder.position = P(0, y)
            holder.addSublayer(family)
            // up the pond, round, and back again
            QuackPose.loop(family, "transform.translation.x", [a, b - 20, b, b, b - 24, a - 20, a - 44, a - 40, a], period: 46, phase: r.unit())
            QuackPose.loop(family, "transform.scale.x", [1, 1, 1, -1, -1, -1, -1, 1, 1], period: 46)
            sync(family)
            out.append((0, holder))
            // turtles on a log, in order of size
            out += picture(P(x + W * 0.5 - 12, 1.5), R(-24, -3, 48, 16), s, plane: 0) { ctx in
                fillRound(ctx, R(-20, -1.6, 38, 4.4), 2.2, lit(0x6E5238))
                fillRound(ctx, R(-20, 0.9, 38, 1.7), 0.8, lit(0xA0805A))
                fillEllipse(ctx, R(15.4, -1.5, 3.6, 4.2), lit(0xC8A67A))
                for (tx, k) in [(CGFloat(-11), CGFloat(1)), (0, 0.78), (8.6, 0.56)] {
                    fillEllipse(ctx, R(tx + 4.6 * k, 4.2 * k + 1, 4 * k, 2.6 * k), lit(0x6A8A4A))
                    fillRect(ctx, R(tx + 2.6 * k, 2.6 * k + 1, 3.4 * k, 2 * k), lit(0x6A8A4A))
                    for dx: CGFloat in [-3, 3] { fillEllipse(ctx, R(tx + dx * k - 1.3 * k, 1.6, 2.6 * k, 1.7 * k), lit(0x5A7A40)) }
                    ctx.saveGState()
                    ctx.clip(to: R(tx - 8 * k, 2.4 * k + 1, 16 * k, 10 * k))
                    fillEllipse(ctx, R(tx - 5.6 * k, -2.4 * k + 1, 11.2 * k, 10 * k), lit(0x4E6E48))
                    fillEllipse(ctx, R(tx - 4.8 * k, -0.6 * k + 1, 7.6 * k, 7.4 * k), lit(0x7A9E60))
                    ctx.restoreGState()
                    fillRect(ctx, R(tx - 5.6 * k, 2.3 * k + 1, 11.2 * k, 0.9 * k), lit(0xE0A83E))
                    fillCircle(ctx, P(tx + 7.3 * k, 5.9 * k + 1), 0.4 * k, lit(0x14140E))
                }
            }
        }
        out += bridge(at: P(x + W / 2, 9), span: W - 62, scale: s)
        return out
    }

    /// Two loops that have to keep step are given the same phase.
    private static func sync(_ l: CALayer) {
        guard let keys = l.animationKeys(), let first = keys.first, let t = l.animation(forKey: first)?.timeOffset else { return }
        for k in keys.dropFirst() {
            guard let a = l.animation(forKey: k)?.mutableCopy() as? CAAnimation else { continue }
            a.timeOffset = t
            l.add(a, forKey: k)
        }
    }

    private static func bridge(at c: CGPoint, span: CGFloat, scale: CGFloat) -> Placed {
        let h = span / 2, rise: CGFloat = 25
        func deck(_ x: CGFloat) -> CGFloat { let t = x / h; return rise * (1 - t * t) + 2 }
        func line(_ up: CGFloat, _ from: CGFloat = -1, _ to: CGFloat = 1) -> [CGPoint] { (0...40).map { let x = lerp(from, to, CGFloat($0) / 40) * h; return P(x, deck(x) + up) } }
        return picture(c, R(-h - 12, -8, span + 24, 60), scale) { ctx in
            let red = lit(0xD8452E), dark = lit(0x8E2820), light = lit(0xF07A58), cap = lit(0x2A2A30)
            for x in [-0.56, 0.56] as [CGFloat] { fillRect(ctx, R(x * h - 1.6, -5, 3.2, deck(x * h) + 4), dark) }
            // the far rail, then the deck, then the near one
            strokeLine(ctx, line(13.4), dark, 1.3)
            strokeLine(ctx, line(8), dark, 0.9)
            ctx.setLineJoin(.round)
            fillPoly(ctx, line(0) + line(-5.4).reversed(), dark)
            strokeLine(ctx, line(-1.2), red, 2.6)
            strokeLine(ctx, line(0.4), lit(0xC8A078), 1.3)
            for i in 0..<9 {
                let x = lerp(-0.98, 0.98, CGFloat(i) / 8) * h, y = deck(x)
                fillRect(ctx, R(x - 1.2, y - 2, 2.4, 20.6), red)
                fillRect(ctx, R(x + 0.3, y - 2, 0.9, 20.6), dark)
                fillRect(ctx, R(x - 1.9, y + 18.4, 3.8, 1.5), cap)
                fillCircle(ctx, P(x, y + 21), 1.5, cap)
            }
            for (up, w) in [(CGFloat(15.4), CGFloat(2)), (9, 1.3)] { strokeLine(ctx, line(up), red, w); strokeLine(ctx, line(up + w * 0.32), light, 0.5) }
            drawSnow(ctx, along: line(16.4), thick: 2, color: StreetArt.snowTop, seed: 12)
        }
    }

    // MARK: Lunch

    /// A checked rug with a basket, a pie, lemonade and strawberries. `c` is the middle of its near edge.
    private static func picnic(at c: CGPoint, scale: CGFloat) -> Placed {
        picture(c, R(-44, -6, 88, 34), scale) { ctx in
            let w: CGFloat = 38, near: CGFloat = -3.4, far: CGFloat = 8, tuck: CGFloat = 7
            func at(_ u: CGFloat, _ v: CGFloat) -> CGPoint { P(lerp(-w, w, u) * (1 - v * tuck / w), lerp(near, far, v)) }
            fillPoly(ctx, [P(-w - 1, near - 1.2), P(w + 1, near - 1.2), P(w - tuck + 1, far), P(-w + tuck - 1, far)], RGBA(0x04081A, 0.25))
            fillPoly(ctx, [at(0, 0), at(1, 0), at(1, 1), at(0, 1)], lit(0xFBF6EE))
            let n = 14
            for i in stride(from: 0, to: n, by: 2) { fillPoly(ctx, [at(CGFloat(i) / CGFloat(n), 0), at(CGFloat(i + 1) / CGFloat(n), 0), at(CGFloat(i + 1) / CGFloat(n), 1), at(CGFloat(i) / CGFloat(n), 1)], lit(0xE04A50).with(0.55)) }
            for j in stride(from: 0, to: 5, by: 2) { fillPoly(ctx, [at(0, CGFloat(j) / 5), at(1, CGFloat(j) / 5), at(1, CGFloat(j + 1) / 5), at(0, CGFloat(j + 1) / 5)], lit(0xE04A50).with(0.55)) }
            if Env.snowy { SpringFlora.spot(ctx, P(0, 4), 30, 3, 0, StreetArt.snowTop.with(0.85)) }
            // the basket
            let b = P(-22, 2)
            ctx.addArc(center: P(b.x, b.y + 10), radius: 8, startAngle: 0, endAngle: .pi, clockwise: false)
            ctx.setStrokeColor(lit(0x8A5A2C).cg)
            ctx.setLineWidth(1.3)
            ctx.strokePath()
            fillPoly(ctx, [P(b.x - 10, b.y + 10), P(b.x + 10, b.y + 10), P(b.x + 8.6, b.y), P(b.x - 8.6, b.y)], lit(0xC89254))
            for i in 0..<4 { strokeLine(ctx, [P(b.x - 9.4, b.y + 1.6 + CGFloat(i) * 2.2), P(b.x + 9.4, b.y + 1.6 + CGFloat(i) * 2.2)], lit(0x8E6030), 0.5) }
            for i in 0..<9 { strokeLine(ctx, [P(b.x - 8 + CGFloat(i) * 2, b.y), P(b.x - 8.8 + CGFloat(i) * 2.2, b.y + 10)], lit(0xE2B878), 0.5) }
            fillPoly(ctx, [P(b.x - 10, b.y + 10), P(b.x + 2, b.y + 10), P(b.x - 1, b.y + 5), P(b.x - 7, b.y + 6)], lit(0x6AA8C8))
            fillRect(ctx, R(b.x - 10.4, b.y + 9.2, 20.8, 1.5), lit(0xB07C40))
            // lemonade, two glasses, a pie, and the strawberries
            func glass(_ p: CGPoint, _ gw: CGFloat, _ gh: CGFloat) {
                fillPoly(ctx, [P(p.x - gw * 0.5, p.y + gh), P(p.x + gw * 0.5, p.y + gh), P(p.x + gw * 0.42, p.y), P(p.x - gw * 0.42, p.y)], lit(0xEAF4F6).with(0.75))
                fillPoly(ctx, [P(p.x - gw * 0.46, p.y + gh * 0.74), P(p.x + gw * 0.46, p.y + gh * 0.74), P(p.x + gw * 0.4, p.y + 0.3), P(p.x - gw * 0.4, p.y + 0.3)], lit(0xF6DC58).with(0.9))
            }
            glass(P(22, 4), 6.6, 11)
            ctx.addArc(center: P(25.6, 10), radius: 2.6, startAngle: -1.3, endAngle: 1.3, clockwise: false)
            ctx.setStrokeColor(lit(0xEAF4F6).cg)
            ctx.setLineWidth(0.9)
            ctx.strokePath()
            glass(P(14.6, 2.4), 3.4, 5.4)
            glass(P(30, 1), 3.4, 5.4)
            SpringFlora.plain = true
            fillEllipse(ctx, R(17, -3, 11, 3.2), lit(0xF4F4F4))
            for (x, y) in [(CGFloat(19.6), CGFloat(-1.6)), (22.4, -1.9), (25.2, -1.5), (21, 0), (24, 0)] { SpringDecor.berry(ctx, P(x, y), 1.1) }
            SpringFlora.plain = false
        }
    }
}
