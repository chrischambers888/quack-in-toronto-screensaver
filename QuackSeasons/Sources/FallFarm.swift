import AppKit
import QuartzCore

/// A farm that has come to town for the season: a stand with a striped awning, a wagon, a pumpkin patch with a
/// scarecrow in it and the corn standing behind, apples to pick, and a ginkgo with plans of its own.
///
/// Places marked for Quack: "fallfarm-bale" (a bale to sit on, y its top), "fallfarm-tub" (apples to bob for) and
/// "fallfarm-tree-N", N being the number to ask `crown` for.
enum FallFarm {

    static let name = "fallfarm"

    private struct Weak { weak var layer: CALayer? }
    private static var crowns: [Int: (leaves: Weak, box: CGRect)] = [:]
    private static var count = 0
    /// The leaves of the ginkgo marked "fallfarm-tree-N", apart from its branches, and where they are in relation to its foot.
    static func crown(_ n: Int) -> (layer: CALayer, box: CGRect)? {
        guard let c = crowns[n], let l = c.leaves.layer else { return nil }
        return (l, c.box)
    }

    static func build(_ plan: StreetPlan, _ r: inout RNG) {
        let cells: [(String, CGFloat)] = [("gate", 136), ("stand", 184), ("patch", 150), ("scarecrow", 150), ("wagon", 126), ("orchard", 170)]
        let total = cells.reduce(0) { $0 + $1.1 }, seed = r.next(), s = plan.scale
        var px: CGFloat = 0
        for (kind, w) in cells {
            let p0 = px
            plan.add { [unowned plan] r, x in
                func ground(_ dx: CGFloat) -> CGPoint { P(x + dx, height(p0 + dx, total: total, seed: seed)) }
                var layers: Placed = []
                if kind == "patch" || kind == "scarecrow" || kind == "wagon" { layers += corn(at: x, px: p0, width: w, total: total, seed: seed, scale: s) }
                layers += ParkArt.mound(at: x, px: p0, width: w, total: total, scale: s, seed: seed)
                layers += rails(at: x, px: p0, width: w, total: total, seed: seed, scale: s, gate: kind == "gate")
                switch kind {
                case "gate":
                    count += 1
                    let n = count, g = ground(52)
                    layers += ginkgo(at: g, number: n, scale: s, rng: &r)
                    plan.mark(.place("fallfarm-tree-\(n)"), x: g.x)
                case "stand":
                    layers += stand(at: P(x + 6, 0), scale: s, rng: &r)
                    plan.mark(.stall, x: x + 62)
                    let b = bale(scale: s), at = P(x + 148, -3)
                    layers.append((1, imageLayer(b, origin: P(at.x - b.size.width / 2, at.y - 4))))
                    plan.mark(.place("fallfarm-bale"), x: at.x - 4, y: at.y + 14.4)
                case "wagon":
                    let b = wagon(scale: s), g = ground(60)
                    layers.append((1, imageLayer(b, origin: P(g.x - b.size.width / 2, g.y - 6))))
                case "orchard":
                    var tr = RNG(seed &+ 5)
                    let g = ground(78)
                    layers += StreetPlan.remap(FallTrees.leafy(.norwayMaple, appleLeaves, at: g, size: 0.74, apples: FallLook.progress < 0.95 ? 34 : 6, scale: s, rng: &tr).layers)
                    let b = ladder(scale: s)
                    layers.append((1, imageLayer(b, origin: P(g.x - 2, g.y - 5))))
                    let t = tub(scale: s, front: false), at = P(x + 142, -4)
                    layers.append((1, imageLayer(t, origin: P(at.x - t.size.width / 2, at.y - 4))))
                    plan.mark(.place("fallfarm-tub"), x: at.x, y: at.y)
                default:
                    let b = rows(px: p0, width: w, total: total, seed: seed, scale: s)
                    layers.append((1, imageLayer(b, origin: P(x, -14))))
                    if kind == "scarecrow" {
                        let b = scarecrow(scale: s), g = ground(74)
                        layers.append((1, imageLayer(b, origin: P(g.x - b.size.width / 2, g.y - 3))))
                    }
                }
                return StreetPlan.item(layers, x: x, width: w)
            }
            px += w
        }
    }

    /// Flatter than the park: somebody has to push a barrow over it.
    private static func height(_ px: CGFloat, total: CGFloat, seed: UInt64) -> CGFloat { ParkArt.groundY(px, total: total, seed: seed) }

    // MARK: - Trees

    private static var appleLeaves: StreetArt.Foliage {
        var f = FallLook.foliage(.norwayMaple, ahead: -0.2)
        f.density = max(0.3, f.density)
        return f
    }

    /// Ginkgos hold on to everything until one cold morning, and then let go of it all at once. So the leaves are kept apart from the branches.
    private static func ginkgo(at g: CGPoint, number: Int, scale: CGFloat, rng r: inout RNG) -> Placed {
        let f = FallLook.foliage(.ginkgo, ahead: 0.04)
        var bare = f
        bare.density = 0
        var r1 = RNG(r.next())
        var r2 = r1
        let under = FallTrees.leafy(.ginkgo, bare, at: g, size: 0.94, scale: scale, rng: &r1)
        let over = FallTrees.leafy(.ginkgo, f, at: g, size: 0.94, scale: scale, rng: &r2)
        if let l = over.layers.first?.layer { crowns[number] = (Weak(layer: l), over.crown) }
        crowns = crowns.filter { $0.value.leaves.layer != nil }
        return StreetPlan.remap(under.layers) + StreetPlan.remap(over.layers)
    }

    // MARK: - The field

    /// Tall corn, gone dry, standing in rows at the back.
    private static func corn(at x: CGFloat, px: CGFloat, width w: CGFloat, total: CGFloat, seed: UInt64, scale: CGFloat) -> Placed {
        let bmp = makeBitmap(w + 24, 92, scale: scale, tone: Light.near) { ctx in
            let lit = FallArt.out
            ctx.setLineCap(.round)
            for row in 0..<2 {
                var i = Int((px - 12) / 4.6) - 1
                while true {
                    let at = CGFloat(i) * 4.6 + 4 * hash01(i, seed &+ UInt64(row)), dx = at - px + 12
                    i += 1
                    if dx < 6 { continue }
                    if dx > w + 18 { break }
                    let h1 = hash01(i, seed &+ 11 &+ UInt64(row)), h2 = hash01(i, seed &+ 23 &+ UInt64(row))
                    let base = P(dx, 4 + height(at, total: total, seed: seed)), tall = (row == 0 ? 66 : 54) * (0.84 + 0.24 * h1)
                    let c = lit(RGBA(0xB8954C).mix(RGBA(0x7E8A3E), 0.7 * (1 - FallLook.turned) + 0.2 * h2)).scaled(row == 0 ? 0.62 : 0.9)
                    let lean = (h2 - 0.5) * 5, top = P(base.x + lean, base.y + tall)
                    strokeLine(ctx, [base, top], c.scaled(0.8), 1.1)
                    for k in 0..<5 {
                        let t = 0.22 + 0.16 * CGFloat(k), q = lerp(base, top, t), side: CGFloat = k % 2 == 0 ? 1 : -1, len = 9 + 5 * hash01(i &* 7 &+ k, seed)
                        let p = CGMutablePath()
                        p.move(to: q)
                        p.addQuadCurve(to: P(q.x + side * len, q.y - 3), control: P(q.x + side * len * 0.5, q.y + 10))
                        p.addQuadCurve(to: q, control: P(q.x + side * len * 0.45, q.y + 5))
                        ctx.addPath(p)
                        ctx.setFillColor(c.scaled(0.9 + 0.2 * hash01(k, seed)).cg)
                        ctx.fillPath()
                    }
                    for k in -1...1 { strokeLine(ctx, [top, P(top.x + CGFloat(k) * 2.4, top.y + 5.5)], lit(RGBA(0xD8B468)).scaled(row == 0 ? 0.7 : 1), 0.7) }
                }
            }
            ctx.setLineCap(.butt)
        }
        return [(0, imageLayer(bmp, origin: P(x - 12, -4)))]
    }

    /// A split-rail fence along the back, silver with age.
    private static func rails(at x: CGFloat, px: CGFloat, width w: CGFloat, total: CGFloat, seed: UInt64, scale: CGFloat, gate: Bool) -> Placed {
        let fx = FX()
        let bmp = makeBitmap(w + 4, 48, scale: scale, tone: Light.near) { ctx in
            let lit = FallArt.out, wood = RGBA(0x9A8A76)
            let n = max(1, Int((w / 38).rounded())), gap = w / CGFloat(n)
            func at(_ dx: CGFloat) -> CGFloat { 2 + height(px + dx, total: total, seed: seed) }
            ctx.setLineCap(.round)
            for i in 0..<n {
                let a = CGFloat(i) * gap, b = a + gap
                for (k, h) in [CGFloat(6), 12.4, 18.6].enumerated() {
                    let j = (hash01(i * 3 + k, seed) - 0.5) * 1.8
                    strokeLine(ctx, [P(a + 1, at(a) + h + j), P(b + 1, at(b) + h - j)], lit(wood).scaled(0.64), 2.7)
                    strokeLine(ctx, [P(a + 1, at(a) + h + j + 0.5), P(b + 1, at(b) + h - j + 0.5)], lit(wood), 1.4)
                }
            }
            ctx.setLineCap(.butt)
            for i in 0..<n {
                let a = CGFloat(i) * gap + 1
                fillRect(ctx, R(a, at(a) - 1, 3.4, 24), lit(wood).scaled(0.74))
                fillRect(ctx, R(a, at(a) - 1, 1.3, 24), lit(wood).scaled(1.12))
                drawSnow(ctx, along: [P(a - 0.4, at(a) + 23), P(a + 3.8, at(a) + 23)], thick: 2, color: StreetArt.snowTop, seed: UInt64(i) &+ 3)
            }
            if Env.snowy { drawSnow(ctx, along: [P(0, at(0) + 20), P(w / 2, at(w / 2) + 20), P(w, at(w) + 20)], thick: 1.6, color: StreetArt.snowTop, seed: 5) }
            // bulbs from post to post
            for i in 0..<n { fx.string(ctx, [P(CGFloat(i) * gap + 2.6, at(CGFloat(i) * gap) + 22), P(CGFloat(i + 1) * gap + 2.6, at(CGFloat(i + 1) * gap) + 22)], sag: 3.4, spacing: 6.4, span: gap, colors: FX.warmWhite, rad: 0.95) }
        }
        var br = RNG(seed &+ UInt64(px))
        var out: Placed = [(0, fx.finish(bmp, scale: scale, rng: &br).placed(at: P(x - 1, -2)))]
        if gate {
            // who they are, painted on a plank
            let sign = makeBitmap(76, 44, scale: scale, tone: Light.near) { ctx in
                let lit = FallArt.door
                for sx: CGFloat in [10, 64] { fillRect(ctx, R(sx, 0, 3, 24), lit(RGBA(0x6A4A2E))) }
                let plank = R(2, 17, 72, 22)
                fillRound(ctx, plank.insetBy(dx: -1, dy: -1), 2, lit(RGBA(0x3A2214)))
                vGradient(ctx, plank, [(0, lit(RGBA(0x2E5A3A))), (1, lit(RGBA(0x3E7448)))])
                let f = fittedFont("Rockwell-Bold", "DON VALLEY", maxWidth: 62, maxSize: 9)
                drawLabel(ctx, "DON VALLEY", font: f, center: P(38, 32), color: lit(RGBA(0xFFE9B0)))
                drawLabel(ctx, "PUMPKIN PATCH", font: fittedFont("Rockwell-Bold", "PUMPKIN PATCH", maxWidth: 62, maxSize: 8), center: P(38, 23.2), color: lit(RGBA(0xFFB84A)))
                drawSnow(ctx, along: [P(1, 40), P(75, 40)], thick: 2.6, color: StreetArt.snowTop, seed: 9)
            }
            out.append((1, imageLayer(sign, origin: P(x + 62, height(px + 98, total: total, seed: seed) - 3))))
        }
        return out
    }

    /// Pumpkins where they grew, in rows, small ones at the back.
    private static func rows(px: CGFloat, width w: CGFloat, total: CGFloat, seed: UInt64, scale: CGFloat) -> Bitmap {
        makeBitmap(w, 62, scale: scale, tone: Light.near) { ctx in
            let lit = FallArt.out
            let ripe = smooth(0.0, 0.26, FallLook.progress)
            for row in 0..<4 {
                let t = CGFloat(row) / 3, size = lerp(6.4, 13.5, t), step = size * 2.1
                func y(_ dx: CGFloat) -> CGFloat { 14 + lerp(height(px + dx, total: total, seed: seed) - 1, 1.5 - 9, t) }
                // the vine, with its leaves going brown
                var vine: [CGPoint] = []
                var vx: CGFloat = 1
                while vx < w { vine.append(P(vx, y(vx) + 1.4 * sin((px + vx) * 0.4 + t * 9))); vx += 3 }
                strokeLine(ctx, vine, lit(RGBA(0x5E6A30)).scaled(0.8), 0.9)
                var i = Int(px / step)
                while CGFloat(i) * step < px + w {
                    let at = (CGFloat(i) + 0.5 + 0.5 * (hash01(i, seed &+ UInt64(row)) - 0.5)) * step, dx = at - px, h = hash01(i, seed &+ 40 &+ UInt64(row))
                    i += 1
                    for k in 0..<3 {
                        let lx = dx + (hash01(i * 5 + k, seed) - 0.5) * step * 1.1
                        guard lx > 5, lx < w - 5 else { continue }
                        FallArt.leaf(ctx, .oval, at: P(lx, y(lx) + size * 0.16), size * 0.74, turn: 6.28 * hash01(i * 3 + k, seed), flat: 0.6,
                                     lit(RGBA(0x5A7A34).mix(RGBA(0x9A7A3A), FallLook.turned * (0.5 + 0.5 * h))).scaled(0.9), ribs: false)
                    }
                    guard dx > size * 0.8, dx < w - size * 0.8, h > 0.12 else { continue }
                    let w1 = size * (0.8 + 0.44 * hash01(i, seed &+ 90))
                    let c = h > 0.94 ? RGBA(0xF0E6CC) : FallArt.pumpkins[i & 3].mix(RGBA(0x6E8A3A), (1 - ripe) * 0.8)
                    FallArt.pumpkin(ctx, P(dx, y(dx) - 0.6), w1, c, lit: lit, squat: 0.7 + 0.2 * hash01(i, seed &+ 7), lean: (h - 0.5) * 0.3)
                }
            }
        }
    }

    private static func scarecrow(scale: CGFloat) -> Bitmap {
        FallArt.cached("scarecrow", scale) {
            makeBitmap(78, 80, scale: scale, tone: Light.near) { ctx in
                let lit = FallArt.out
                var r = RNG(17)
                ctx.translateBy(x: 39, y: 2)
                fillRect(ctx, R(-1.4, 0, 2.8, 46), lit(RGBA(0x6A4A2E)))
                fillRect(ctx, R(-29, 41, 58, 2.4), lit(RGBA(0x7A5636)))
                func straw(_ p: CGPoint, _ dir: CGFloat, _ n: Int, _ len: CGFloat) {
                    for _ in 0..<n {
                        let a = dir + r.range(-0.6, 0.6), l = len * r.range(0.6, 1)
                        strokeLine(ctx, [p, P(p.x + cos(a) * l, p.y + sin(a) * l)], lit(r.pick([RGBA(0xF0D080), RGBA(0xD8B050), RGBA(0xC09840)])), 0.7)
                    }
                }
                straw(P(-27, 42), .pi, 12, 7)
                straw(P(27, 42), 0, 12, 7)
                straw(P(-5, 15), -.pi / 2, 9, 7)
                straw(P(5, 15), -.pi / 2, 9, 7)
                // trousers, and a shirt somebody was glad to see the back of
                for sx: CGFloat in [-1, 1] { fillPoly(ctx, [P(sx * 0.4, 30), P(sx * 8.4, 30), P(sx * 8, 14), P(sx * 1.6, 14)], lit(RGBA(0x3A5078))) }
                fillRect(ctx, R(2.4, 18, 4.6, 4.6), lit(RGBA(0xD8A040)))
                let shirt = [P(-27, 46), P(-26, 38.4), P(-9, 37), P(-9.6, 27), P(9.6, 27), P(9, 37), P(26, 38.4), P(27, 46), P(7, 48.6), P(-7, 48.6)]
                clipped(ctx, to: shirt) {
                    fillRect(ctx, R(-28, 26, 56, 24), lit(RGBA(0xB83A2A)))
                    for k in 0..<10 { fillRect(ctx, R(-28 + CGFloat(k) * 5.8, 26, 2, 24), lit(RGBA(0x5A1A18)).with(0.55)) }
                    for k in 0..<4 { fillRect(ctx, R(-28, 27 + CGFloat(k) * 5.8, 56, 2), lit(RGBA(0x5A1A18)).with(0.55)) }
                    fillRect(ctx, R(4, 26, 24, 13), RGBA(0x0A0810, 0.16))
                }
                // a head of sacking, smiling
                fillEllipse(ctx, R(-7.4, 47, 14.8, 14.6), lit(RGBA(0xD8BC88)))
                fillEllipse(ctx, R(-6.4, 50.4, 9, 10), lit(RGBA(0xE8D0A0)))
                for sx: CGFloat in [-3, 3] { fillCircle(ctx, P(sx, 55.4), 1.1, lit(RGBA(0x2A1A14))) }
                fillPoly(ctx, [P(-1, 53.6), P(1, 53.6), P(0, 51.8)], lit(RGBA(0xE06A1C)))
                strokeLine(ctx, [P(-3.4, 51.4), P(-1.6, 49.9), P(1.6, 49.9), P(3.4, 51.4)], lit(RGBA(0x5A2A1C)), 0.7)
                straw(P(-6, 58), 3.5, 7, 6)
                straw(P(6, 58), -0.4, 7, 6)
                strokeLine(ctx, [P(-5, 47.4), P(5, 47.4)], lit(RGBA(0xF0C040)), 2.2)
                // the hat, and the crow that is not in the least put off
                fillEllipse(ctx, R(-12, 57.6, 24, 5), lit(RGBA(0xA87A3A)))
                fillPoly(ctx, [P(-7, 60), P(7, 60), P(5, 68.6), P(-4.4, 69.4)], lit(RGBA(0xC2944C)))
                fillPoly(ctx, [P(-7, 60), P(7, 60), P(6.6, 62.2), P(-6.5, 62.2)], lit(RGBA(0x8A2A22)))
                let crow = lit(RGBA(0x1E1C28))
                fillEllipse(ctx, R(12, 45, 11, 7), crow)
                fillPoly(ctx, [P(13.6, 48), P(6, 44.6), P(13.6, 46)], crow)
                fillCircle(ctx, P(22.2, 52.2), 3, crow)
                fillPoly(ctx, [P(24.6, 53.2), P(29, 51.6), P(24.6, 51)], lit(RGBA(0x4A4450)))
                fillCircle(ctx, P(23, 52.8), 0.6, lit(RGBA(0xF4EEDC)))
                for lx: CGFloat in [16.4, 18.6] { strokeLine(ctx, [P(lx, 45.4), P(lx, 43)], lit(RGBA(0x4A4450)), 0.6) }
                drawSnow(ctx, along: [P(-11, 61), P(11, 61)], thick: 2.4, color: StreetArt.snowTop, seed: 4)
                drawSnow(ctx, along: [P(-27, 46), P(-7, 48)], thick: 2, color: StreetArt.snowTop, seed: 6)
            }
        }
    }

    // MARK: - Things standing about

    private static func bale(scale: CGFloat) -> Bitmap {
        FallArt.cached("farm-bale", scale) {
            makeBitmap(62, 48, scale: scale, tone: Light.near) { ctx in
                var r = RNG(5)
                let lit = FallArt.door
                FallArt.bale(ctx, P(27, 4), w: 38, h: 16, lit: lit, rng: &r)
                FallArt.sheaf(ctx, P(53, 5), height: 36, lit: lit, rng: &r)
                FallArt.pumpkin(ctx, P(49, 3.4), 11, FallArt.pumpkins[1], lit: lit)
                FallArt.pumpkin(ctx, P(6.5, 3.4), 9, FallArt.pumpkins[2], lit: lit)
            }
        }
    }

    private static func wagon(scale: CGFloat) -> Bitmap {
        FallArt.cached("farm-wagon", scale) {
            makeBitmap(126, 66, scale: scale, tone: Light.near) { ctx in
                let lit = FallArt.out
                var r = RNG(23)
                ctx.translateBy(x: 62, y: 5)
                strokeLine(ctx, [P(-38, 14), P(-60, 3)], lit(RGBA(0x6A4A2E)), 2.2)
                let red = RGBA(0xB02E26), spoke = RGBA(0xE8C060)
                // heaped up
                for (row, n) in [7, 6, 5, 3].enumerated() {
                    for i in 0..<n {
                        let w = r.range(12, 15), x = (CGFloat(i) - CGFloat(n - 1) / 2) * 11.4 + r.range(-1, 1)
                        if r.chance(0.16) { FallArt.gourd(ctx, P(x, 20 + CGFloat(row) * 7.6), w * 0.9, sort: r.int(0, 3), lit: lit) } else { FallArt.pumpkin(ctx, P(x, 20 + CGFloat(row) * 7.6), w, r.pick(FallArt.pumpkins), lit: lit, lean: r.range(-0.1, 0.1)) }
                    }
                }
                let body = [P(-43, 29), P(43, 29), P(40, 13), P(-40, 13)]
                fillPoly(ctx, body, lit(red))
                for k in 0..<3 { fillRect(ctx, R(-42 + CGFloat(3 - k) * 0.6, 13 + CGFloat(k) * 5.4, 84 - CGFloat(3 - k) * 1.2, 0.6), lit(red).scaled(0.6)) }
                for x: CGFloat in [-30, 0, 30] { fillRect(ctx, R(x - 1.3, 12, 2.6, 18.6), lit(red).scaled(0.74)) }
                strokeLine(ctx, [P(-43, 29), P(43, 29)], lit(red.mix(.white, 0.35)), 1.4)
                drawLabel(ctx, "HAY RIDES", font: fittedFont("Rockwell-Bold", "HAY RIDES", maxWidth: 24, maxSize: 6), center: P(-15, 21), color: lit(RGBA(0xFFE9B0)))
                fillPoly(ctx, mapleLeaf(P(15, 16.4), 9), lit(RGBA(0xFFE9B0)))
                for x: CGFloat in [-26, 26] {
                    let c = P(x, 9)
                    fillCircle(ctx, c, 10, lit(RGBA(0x3A2418)))
                    ctx.saveGState()
                    ctx.addEllipse(in: R(c.x - 8.2, c.y - 8.2, 16.4, 16.4))
                    ctx.clip()
                    fillRect(ctx, R(c.x - 9, c.y - 9, 18, 18), lit(RGBA(0x2A3A22)).scaled(0.8))
                    for k in 0..<5 { let a = CGFloat(k) / 5 * .pi + 0.2; strokeLine(ctx, [P(c.x - cos(a) * 9, c.y - sin(a) * 9), P(c.x + cos(a) * 9, c.y + sin(a) * 9)], lit(spoke), 1.3) }
                    ctx.restoreGState()
                    ctx.setStrokeColor(lit(spoke).cg)
                    ctx.setLineWidth(1.2)
                    ctx.strokeEllipse(in: R(c.x - 8.4, c.y - 8.4, 16.8, 16.8))
                    fillCircle(ctx, c, 2.4, lit(spoke))
                }
                drawSnow(ctx, along: [P(-43, 30), P(43, 30)], thick: 2, color: StreetArt.snowTop, seed: 8)
            }
        }
    }

    /// Leaning up into the apple tree, a basket at its foot.
    private static func ladder(scale: CGFloat) -> Bitmap {
        FallArt.cached("farm-ladder", scale) {
            makeBitmap(62, 84, scale: scale, tone: Light.near) { ctx in
                let lit = FallArt.out, wood = RGBA(0xC0935A)
                var r = RNG(31)
                let a = P(42, 4), b = P(24, 78)
                FallArt.apples(ctx, 3, 21, 11, rad: 2.6, rows: 2, lit: lit, rng: &r)
                FallArt.basket(ctx, P(12, 3), w: 20, h: 11, lit: lit)
                ctx.setLineCap(.round)
                for i in 1..<9 {
                    let p = lerp(a, b, CGFloat(i) / 9.4), half = lerp(6.4, 3.4, CGFloat(i) / 9.4)
                    strokeLine(ctx, [P(p.x - half, p.y - 1), P(p.x + half, p.y + 1)], lit(wood).scaled(0.9), 1.5)
                }
                for s: CGFloat in [-1, 1] {
                    strokeLine(ctx, [P(a.x + s * 7, a.y + s * 0.6), P(b.x + s * 3, b.y)], lit(wood).scaled(0.62), 2.4)
                    strokeLine(ctx, [P(a.x + s * 7 - 0.4, a.y + s * 0.6), P(b.x + s * 3 - 0.4, b.y)], lit(wood), 1.2)
                }
                ctx.setLineCap(.butt)
            }
        }
    }

    static let tubSize = CGSize(width: 40, height: 30)
    /// A half barrel of water with apples in it, 32 across, standing on y = 4. `front` is only the near side of it, to go in front of anybody with their head in.
    static func tub(scale: CGFloat, front: Bool) -> Bitmap {
        FallArt.cached("farm-tub-\(front)", scale) {
            makeBitmap(tubSize.width, tubSize.height, scale: scale, tone: Light.near) { ctx in
                let lit = FallArt.door, c: CGFloat = 20, wood = RGBA(0x94683E)
                if !front {
                    fillEllipse(ctx, R(c - 16, 14.5, 32, 9), lit(RGBA(0x5A3A22)))
                    fillEllipse(ctx, R(c - 14.4, 14.8, 28.8, 7.4), lit(RGBA(0x4E93BC)))
                    fillEllipse(ctx, R(c - 11, 18, 14, 2.6), lit(RGBA(0xB4DCF0)).with(0.7))
                    for (x, y, k) in [(CGFloat(-9), CGFloat(18.6), 0), (-2, 20, 1), (5.6, 19.4, 0), (10, 17.8, 2), (1.6, 17.2, 0), (-5.4, 16.8, 2)] {
                        FallArt.apple(ctx, P(c + x, y + 1), 2.7, [RGBA(0xD02A2C), RGBA(0xBCD05A), RGBA(0xB41C28)][k], lit: lit)
                    }
                }
                // the staves, up to the near rim
                let side = CGMutablePath()
                side.move(to: P(c - 16, 19))
                side.addQuadCurve(to: P(c + 16, 19), control: P(c, 10))
                side.addLine(to: P(c + 13.4, 5.4))
                side.addQuadCurve(to: P(c - 13.4, 5.4), control: P(c, 1.4))
                side.closeSubpath()
                ctx.saveGState()
                ctx.addPath(side)
                ctx.clip()
                hGradient(ctx, R(c - 16, 2, 32, 18), [(0, lit(wood)), (0.4, lit(wood.mix(RGBA(0xE0B070), 0.3))), (1, lit(wood).scaled(0.6))])
                for k in -4...4 { strokeLine(ctx, [P(c + CGFloat(k) * 3.5, 20), P(c + CGFloat(k) * 2.9, 2)], lit(wood).scaled(0.5), 0.5) }
                for (y, w) in [(CGFloat(7.4), CGFloat(1.9)), (13, 1.9)] {
                    let hoop = CGMutablePath()
                    hoop.move(to: P(c - 17, y + 2.8))
                    hoop.addQuadCurve(to: P(c + 17, y + 2.8), control: P(c, y - 3.4))
                    ctx.addPath(hoop)
                    ctx.setStrokeColor(lit(RGBA(0x5E6672)).cg)
                    ctx.setLineWidth(w)
                    ctx.strokePath()
                }
                ctx.restoreGState()
                let rim = CGMutablePath()
                rim.move(to: P(c - 16, 19))
                rim.addQuadCurve(to: P(c + 16, 19), control: P(c, 10))
                ctx.addPath(rim)
                ctx.setStrokeColor(lit(RGBA(0xD8A868)).cg)
                ctx.setLineWidth(1.3)
                ctx.strokePath()
            }
        }
    }

    // MARK: - The stand

    /// A plank stand under a striped awning with everything out on show, and the farmer behind it.
    private static func stand(at p: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W: CGFloat = 116, pad: CGFloat = 12, apron: CGFloat = 26
        let fx = FX()
        fx.offset = P(pad, apron)
        let wood = RGBA(0x8A5A34)
        let bmp = makeBitmap(W + 2 * pad, apron + 96, scale: scale, tone: Light.near) { ctx in
            let lit = FallArt.door
            ctx.translateBy(x: pad, y: apron)
            drawPool(ctx, at: P(W / 2, -4), rx: 68, ry: 17, color: RGBA(0xFFD9A0), alpha: 0.6)
            // the back wall, barn red, and shelves of jars
            vGradient(ctx, R(5, 0, W - 10, 54), [(0, lit(RGBA(0x6A2018))), (1, lit(RGBA(0x8E2E22)))])
            var bx: CGFloat = 5
            while bx < W - 6 { fillRect(ctx, R(bx, 0, 0.6, 54), RGBA(0x000008, 0.25)); bx += 6 }
            drawGlow(ctx, at: P(W / 2, 44), radius: 52, color: RGBA(0xFFD08A), alpha: 0.4)
            for sy: CGFloat in [32, 42] {
                fillRect(ctx, R(9, sy - 1, 30, 1.2), lit(RGBA(0xC89A60)))
                fillRect(ctx, R(W - 39, sy - 1, 30, 1.2), lit(RGBA(0xC89A60)))
                for side in 0..<2 {
                    for k in 0..<6 {
                        let x = (side == 0 ? 11.5 : W - 36.5) + CGFloat(k) * 4.8, c = r.pick([RGBA(0xF0A828), RGBA(0x9A1E34), RGBA(0xB0601C), RGBA(0x5A7A34), RGBA(0xE06A1C)])
                        fillRound(ctx, R(x - 1.7, sy, 3.4, 4.8), 0.7, lit(c))
                        fillRect(ctx, R(x - 0.9, sy + 1, 0.7, 2.8), lit(c.mix(.white, 0.5)))
                        fillRect(ctx, R(x - 1.8, sy + 4.6, 3.6, 1.2), lit(RGBA(0xF4EAD4)))
                    }
                }
            }
            farmer(ctx, P(W / 2 + 1, 15), lit: lit)
            // the counter, stepped, with crates of everything
            fillRect(ctx, R(3, 0, W - 6, 17), lit(wood).scaled(0.7))
            for k in 0..<4 { fillRect(ctx, R(3, CGFloat(k) * 4.2, W - 6, 3.6), lit(wood).scaled(1 - 0.06 * CGFloat(k % 2))) }
            fillRect(ctx, R(1, 16, W - 2, 2), lit(RGBA(0xC89A60)))
            let n = 6
            for i in 0..<n {
                let cx = 12 + CGFloat(i) * (W - 24) / CGFloat(n - 1)
                if abs(cx - W / 2 - 1) < 8 { continue }
                switch i {
                case 0: FallArt.apples(ctx, cx - 8, cx + 8, 20.6, rad: 2.3, rows: 2, lit: lit, rng: &r)
                case 1: for k in 0..<5 { cob(ctx, P(cx - 7 + CGFloat(k) * 3.3, 20.4), 10, lit: lit) }
                case 2: for k in 0..<3 { FallArt.gourd(ctx, P(cx - 5 + CGFloat(k) * 5, 20.4), 8, sort: k, lit: lit) }
                case 3: for k in 0..<3 { FallArt.pumpkin(ctx, P(cx - 5 + CGFloat(k) * 5, 20.4), 7, FallArt.pumpkins[k], lit: lit) }
                case 4: FallArt.apples(ctx, cx - 8, cx + 8, 20.6, rad: 2.3, rows: 2, green: true, lit: lit, rng: &r)
                default: for k in 0..<2 { FallProps.pie(ctx, P(cx - 4.4 + CGFloat(k) * 8.6, 20.4), 8.4, lit: lit, pumpkin: k == 1) }
                }
                if i < 5 { FallArt.crate(ctx, P(cx, 17.6), w: 18, h: 5, lit: lit) }
            }
            // posts and the awning
            for x: CGFloat in [3, W - 6] {
                fillRect(ctx, R(x, 0, 3, 60), lit(wood))
                fillRect(ctx, R(x, 0, 1.1, 60), lit(wood).scaled(1.3))
            }
            let stripes = 13
            for i in 0..<stripes {
                let a = CGFloat(i) / CGFloat(stripes), b = CGFloat(i + 1) / CGFloat(stripes)
                let c = lit(i % 2 == 0 ? RGBA(0xE07A1E) : RGBA(0xFBF0DA))
                fillPoly(ctx, [P(4 + a * (W - 8), 68), P(4 + b * (W - 8), 68), P(-3 + b * (W + 6), 53), P(-3 + a * (W + 6), 53)], c)
                ctx.saveGState()
                ctx.clip(to: R(-4, 48, W + 8, 5.1))
                fillEllipse(ctx, R(-3 + a * (W + 6), 49, (W + 6) / CGFloat(stripes), 8), c.scaled(0.86))
                ctx.restoreGState()
            }
            let board = R(W / 2 - 36, 66, 72, 15)
            fillRound(ctx, board.insetBy(dx: -1.2, dy: -1.2), 2.4, lit(RGBA(0x3A2214)))
            fillRound(ctx, board, 1.6, lit(RGBA(0x6A2E12)))
            drawLabel(ctx, "FARM STAND", font: fittedFont("Rockwell-Bold", "FARM STAND", maxWidth: 62, maxSize: 11), center: P(board.midX, board.midY + 0.4), color: lit(RGBA(0xFFDC8A)))
            for s: CGFloat in [-1, 1] { FallArt.sprig(ctx, P(board.midX + s * 38, board.maxY - 1), 4) }
            drawSnow(ctx, along: [P(4, 68), P(board.minX - 1, 68)], thick: 3, color: StreetArt.snowTop, seed: 14, highlight: true)
            drawSnow(ctx, along: [P(board.maxX + 1, 68), P(W - 4, 68)], thick: 3, color: StreetArt.snowTop, seed: 15, highlight: true)
            drawSnow(ctx, along: [P(board.minX, board.maxY + 1), P(board.maxX, board.maxY + 1)], thick: 2.6, color: StreetArt.snowTop, seed: 16, highlight: true)
            fx.string(ctx, [P(1, 51), P(W - 1, 51)], sag: 3.4, spacing: 4.6, span: 28, colors: FX.warmWhite, rad: 1.0)
            // on the ground in front
            FallArt.basket(ctx, P(16, -3), w: 17, h: 9, lit: lit)
            FallArt.apples(ctx, 9, 23, 5, rad: 2.1, rows: 2, lit: lit, rng: &r)
            FallArt.pumpkin(ctx, P(W - 12, -3.6), 15, FallArt.pumpkins[0], lit: lit)
            FallArt.pumpkin(ctx, P(W - 25, -4), 10.5, FallArt.pumpkins[3], lit: lit)
            let slate = R(30, -3.6, 15, 17)
            fillPoly(ctx, [P(slate.minX - 1, slate.minY), P(slate.maxX + 1, slate.minY), P(slate.maxX, slate.maxY + 1), P(slate.minX, slate.maxY + 1)], lit(RGBA(0xB88448)))
            fillRect(ctx, slate.insetBy(dx: 1, dy: 1.2), lit(RGBA(0x2A3632)))
            for (k, t) in ["CORN", "PIES", "CIDER"].enumerated() { drawLabel(ctx, t, font: makeFont("Chalkduster", 3.4), center: P(slate.midX, slate.maxY - 4 - CGFloat(k) * 4.3), color: lit(k == 1 ? RGBA(0xF6D27A) : RGBA(0xF4EEDC))) }
        }
        return [(1, fx.finish(bmp, scale: scale, rng: &r).placed(at: P(p.x - pad, p.y - apron)))]
    }

    private static func cob(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, lit: FallArt.Lit) {
        fillEllipse(ctx, R(b.x - h * 0.15, b.y + h * 0.2, h * 0.3, h * 0.8), lit(RGBA(0xF6CE46)))
        fillEllipse(ctx, R(b.x - h * 0.1, b.y + h * 0.4, h * 0.1, h * 0.5), lit(RGBA(0xFFEFA0)))
        fillPoly(ctx, [P(b.x - h * 0.19, b.y + h * 0.56), P(b.x, b.y), P(b.x + h * 0.02, b.y + h * 0.4)], lit(RGBA(0x7A9A44)))
        fillPoly(ctx, [P(b.x + h * 0.19, b.y + h * 0.56), P(b.x, b.y), P(b.x - h * 0.02, b.y + h * 0.4)], lit(RGBA(0x94B058)))
    }

    private static func farmer(_ ctx: CGContext, _ b: CGPoint, lit: FallArt.Lit) {
        let skin = lit(RGBA(0xB87A50)), shirt = RGBA(0x3E6A58)
        fillRound(ctx, R(b.x - 6, b.y, 12, 15), 3.6, lit(shirt))
        for k in 0..<3 { fillRect(ctx, R(b.x - 6, b.y + 3 + CGFloat(k) * 4, 12, 1), lit(shirt).scaled(0.7)) }
        fillRect(ctx, R(b.x - 3.6, b.y, 7.2, 9), lit(RGBA(0x35507C)))
        for s: CGFloat in [-1, 1] { fillRect(ctx, R(b.x + s * 2.8 - 0.6, b.y + 8, 1.2, 6.6), lit(RGBA(0x35507C))) }
        ctx.setLineCap(.round)
        strokeLine(ctx, [P(b.x - 5.4, b.y + 11.6), P(b.x - 9, b.y + 6.6), P(b.x - 7.6, b.y + 3)], lit(shirt).scaled(0.84), 2.6)
        strokeLine(ctx, [P(b.x + 5.4, b.y + 11.6), P(b.x + 10.4, b.y + 15), P(b.x + 11.6, b.y + 20)], lit(shirt).scaled(0.84), 2.6)     // good morning
        ctx.setLineCap(.butt)
        fillCircle(ctx, P(b.x + 11.9, b.y + 21.4), 1.5, skin)
        fillCircle(ctx, P(b.x, b.y + 18.6), 4.4, skin)
        for s: CGFloat in [-1.5, 1.5] { fillCircle(ctx, P(b.x + s, b.y + 19), 0.5, lit(RGBA(0x1A1014))) }
        strokeLine(ctx, [P(b.x - 1.5, b.y + 17), P(b.x, b.y + 16.4), P(b.x + 1.5, b.y + 17)], lit(RGBA(0x5A2A1C)), 0.5)
        fillEllipse(ctx, R(b.x - 8, b.y + 20.2, 16, 3.2), lit(RGBA(0xD8B050)))
        fillPoly(ctx, [P(b.x - 4.4, b.y + 21.6), P(b.x + 4.4, b.y + 21.6), P(b.x + 3.4, b.y + 26), P(b.x - 3.4, b.y + 26)], lit(RGBA(0xE8C468)))
        fillRect(ctx, R(b.x - 4.3, b.y + 21.8, 8.6, 1.2), lit(RGBA(0xB02E26)))
    }
}
