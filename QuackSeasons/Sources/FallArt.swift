import AppKit
import QuartzCore

/// The fall's still life: leaves, pumpkins, sheaves, chrysanthemums. Everything here is drawn into the caller's
/// picture, in colours from a sunny day that are passed through `lit` first, since the same pumpkin may be out on
/// the grass (`Light.daylit`), by a shop door (`FallLook.lamplit`), in a window (`FallLook.inside`) or in Quack's arms (as it is).
enum FallArt {

    typealias Lit = (RGBA) -> RGBA
    static let out: Lit = { Light.daylit($0) }
    static let door: Lit = { FallLook.lamplit($0) }
    static let window: Lit = { FallLook.inside($0) }
    static let plain: Lit = { $0 }

    static func cached(_ name: String, _ scale: CGFloat, _ make: () -> Bitmap) -> Bitmap {
        ArtCache.bitmap("fall-\(name)-\(Int(scale * 100))", make)
    }

    // MARK: - Leaves

    enum Leaf: CaseIterable { case maple, oak, ginkgo, oval }

    private static func mirrored(_ half: [(CGFloat, CGFloat)], _ s: CGFloat) -> [CGPoint] {
        let right = half.map { P($0.0 * s, ($0.1 - 0.5) * s) }
        let left = half.reversed().filter { $0.0 > 0.001 }.map { P(-$0.0 * s, ($0.1 - 0.5) * s) }
        return right + left
    }

    /// The outline of a leaf `s` long, its middle at the origin, its tip up.
    static func outline(_ kind: Leaf, _ s: CGFloat) -> CGPath {
        switch kind {
        case .maple:
            let p = CGMutablePath()
            p.addLines(between: mapleLeaf(P(0, -s * 0.5), s))
            p.closeSubpath()
            return p
        case .oak:
            return QuackArt.smooth(mirrored([(0, 1), (0.11, 0.93), (0.15, 0.84), (0.09, 0.75), (0.24, 0.70), (0.27, 0.60), (0.11, 0.52),
                                             (0.28, 0.44), (0.27, 0.33), (0.10, 0.29), (0.15, 0.18), (0.03, 0.10), (0.025, 0)], s))
        case .ginkgo:
            let p = CGMutablePath()
            p.move(to: P(-0.03 * s, -0.5 * s))
            p.addLine(to: P(-0.02 * s, -0.1 * s))
            p.addQuadCurve(to: P(-0.5 * s, 0.16 * s), control: P(-0.22 * s, 0.0))
            p.addQuadCurve(to: P(-0.05 * s, 0.42 * s), control: P(-0.42 * s, 0.46 * s))
            p.addLine(to: P(0, 0.2 * s))
            p.addLine(to: P(0.05 * s, 0.42 * s))
            p.addQuadCurve(to: P(0.5 * s, 0.16 * s), control: P(0.42 * s, 0.46 * s))
            p.addQuadCurve(to: P(0.02 * s, -0.1 * s), control: P(0.22 * s, 0.0))
            p.addLine(to: P(0.03 * s, -0.5 * s))
            p.closeSubpath()
            return p
        case .oval:
            let p = CGMutablePath()
            p.move(to: P(0, 0.5 * s))
            p.addQuadCurve(to: P(0, -0.36 * s), control: P(0.46 * s, 0.02 * s))
            p.addLine(to: P(0, -0.5 * s))
            p.addLine(to: P(0, -0.36 * s))
            p.addQuadCurve(to: P(0, 0.5 * s), control: P(-0.46 * s, 0.02 * s))
            return p
        }
    }

    /// One leaf, `s` long, with its middle at `c`, turned by `turn`. `flat` squashes it, as if it were lying on the ground.
    static func leaf(_ ctx: CGContext, _ kind: Leaf, at c: CGPoint, _ s: CGFloat, turn: CGFloat, flat: CGFloat = 1, _ color: RGBA, ribs: Bool = true) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.scaleBy(x: 1, y: flat)
        ctx.rotate(by: turn)
        ctx.addPath(outline(kind, s))
        ctx.setFillColor(color.cg)
        ctx.fillPath()
        if ribs {
            let rib = color.scaled(0.68).with(0.75 * color.a)
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(0, -s * 0.58), P(0, s * (kind == .ginkgo ? 0.05 : 0.34))], rib, s * 0.045)
            if kind == .maple {
                for k: CGFloat in [-1, 1] {
                    strokeLine(ctx, [P(0, -s * 0.26), P(k * s * 0.34, s * 0.04)], rib, s * 0.03)
                }
            }
            ctx.setLineCap(.butt)
        }
        ctx.restoreGState()
    }

    /// Leaves strewn over a stretch of ground, the same ones wherever the stretch is cut. Everything goes by position along
    /// the street, so a leaf on the join of two pieces is drawn half on each.
    static func strew(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, amount: CGFloat, size: ClosedRange<CGFloat>,
                      surface: (CGFloat) -> CGFloat) {
        guard amount > 0.01 else { return }
        let step = lerp(13, 0.34, pow(amount, 0.5))
        var all: [(y: CGFloat, x: CGFloat, k: Int, t: CGFloat)] = []
        var k = Int(((absX - 10) / step).rounded(.down))
        let last = Int(((absX + width + 10) / step).rounded(.up))
        while k <= last {
            defer { k += 1 }
            let ax = (CGFloat(k) + hash01(k, seed &+ 201)) * step
            if hash01(k, seed &+ 202) > 0.25 + 1.1 * noise1(ax / 64, seed &+ 31) { continue }      // they drift together
            let lx = ax - absX + 1, top = surface(lx)
            let t = pow(hash01(k, seed &+ 203), 1.4)
            all.append((top - 0.4 - t * (top - 1), lx, k, t))
        }
        all.sort { $0.y > $1.y }                                    // the near ones on top
        for l in all {
            let c = Light.daylit(FallLook.loose(hash01(l.k, seed &+ 204), hash01(l.k, seed &+ 205)))
            let s = lerp(size.lowerBound, size.upperBound, l.t) * (0.8 + 0.5 * hash01(l.k, seed &+ 206))
            leaf(ctx, FallLook.looseLeaf(hash01(l.k, seed &+ 207)), at: P(l.x, l.y), s, turn: hash01(l.k, seed &+ 208) * 6.283,
                 flat: 0.62, c.scaled(0.8 + 0.28 * hash01(l.k, seed &+ 209)), ribs: s > 4.4)
        }
    }

    /// Short grass standing up along the edge of the ground, which is otherwise as smooth as paint.
    static func blades(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, height: CGFloat, every step: CGFloat, color: RGBA,
                       surface: (CGFloat) -> CGFloat) {
        var k = Int(((absX - 4) / step).rounded(.down))
        let last = Int(((absX + width + 4) / step).rounded(.up))
        ctx.setLineCap(.round)
        while k <= last {
            let ax = (CGFloat(k) + hash01(k, seed &+ 221)) * step
            let lx = ax - absX + 1, h = height * (0.35 + 0.9 * hash01(k, seed &+ 222) * (0.4 + noise1(ax / 26, seed &+ 41)))
            let y = surface(lx) - 1
            strokeLine(ctx, [P(lx, y), P(lx + (hash01(k, seed &+ 223) - 0.5) * h * 0.9, y + h)], color.scaled(0.72 + 0.5 * hash01(k, seed &+ 224)), 0.7)
            k += 1
        }
        ctx.setLineCap(.butt)
    }

    /// Goldenrod and asters, which have the first half of September to themselves.
    static func wildflowers(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, surface: (CGFloat) -> CGFloat) {
        let bloom = 1 - smooth(0.3, 0.62, FallLook.progress)
        guard bloom > 0.02 else { return }
        let step: CGFloat = 34
        var k = Int(((absX - 30) / step).rounded(.down))
        let last = Int(((absX + width + 30) / step).rounded(.up))
        while k <= last {
            defer { k += 1 }
            guard hash01(k, seed &+ 241) < 0.55 * bloom else { continue }
            let ax = (CGFloat(k) + hash01(k, seed &+ 242)) * step, lx = ax - absX + 1
            var r = RNG(seed &+ UInt64(bitPattern: Int64(k)) &* 977)
            let gold = hash01(k, seed &+ 243) < 0.5
            let green = out(RGBA(0x5C7A34))
            for _ in 0..<r.int(4, 7) {
                let x = lx + r.range(-9, 9), y = surface(x) - 1.5, h = r.range(8, 15), lean = r.range(-3, 3)
                let tip = P(x + lean, y + h)
                strokeLine(ctx, [P(x, y), P(x + lean * 0.4, y + h * 0.6), tip], green.scaled(r.range(0.8, 1.15)), 0.7)
                if gold {
                    for i in 0..<9 {
                        let t = CGFloat(i) / 8
                        let c = P(tip.x + (lean >= 0 ? 1 : -1) * t * 4.4, tip.y + 0.8 - t * t * 3.4 + r.range(-0.6, 0.6))
                        fillCircle(ctx, c, r.range(0.6, 1.1), out(r.pick([RGBA(0xF4C62A), RGBA(0xE8B020), RGBA(0xFBDC5A)])))
                    }
                } else {
                    for _ in 0..<3 { aster(ctx, P(tip.x + r.range(-2.4, 2.4), tip.y + r.range(-3, 1.4)), r.range(1.5, 2.2), out(r.pick([RGBA(0x8A5CC0), RGBA(0xA678D4), RGBA(0x7048B0)]))) }
                }
            }
        }
    }

    static func aster(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        ctx.setLineCap(.round)
        for i in 0..<9 {
            let a = CGFloat(i) / 9 * 2 * .pi + s
            strokeLine(ctx, [c, P(c.x + cos(a) * s, c.y + sin(a) * s)], color, s * 0.34)
        }
        ctx.setLineCap(.butt)
        fillCircle(ctx, c, s * 0.34, out(RGBA(0xF4C02C)))
    }

    /// A heap of leaves standing on the origin, `w` wide and `h` high.
    static func pile(_ ctx: CGContext, w: CGFloat, h: CGFloat, leafSize: CGFloat, only: (leaf: Leaf, colors: [RGBA])? = nil, lit: Lit, rng r: inout RNG) {
        func top(_ x: CGFloat) -> CGFloat {
            let u = min(1, abs(x) / (w / 2))
            return h * pow(1 - pow(u, 1.9), 0.9)
        }
        // what you would see down between them
        var edge: [CGPoint] = []
        for i in 0...30 {
            let x = lerp(-w / 2, w / 2, CGFloat(i) / 30)
            edge.append(P(x, max(0, top(x) * 0.93)))
        }
        fillPoly(ctx, edge, lit(only?.colors.first ?? RGBA(0x8E4A1C)).scaled(only == nil ? 0.84 : 0.66))
        let n = Int(w * h / (leafSize * leafSize) * 6)
        var spots: [(CGPoint, CGFloat)] = []
        for _ in 0..<n {
            let x = r.range(-0.53, 0.53) * w
            let t = r.unit()
            spots.append((P(x, max(-0.5, top(x) * t + r.range(-0.3, 0.6))), t))
        }
        spots.sort { $0.0.y > $1.0.y }
        for (p, t) in spots {
            let sun = 0.66 + 0.34 * t - 0.16 * (p.x / (w / 2))      // light from the upper left
            let kind = FallLook.looseLeaf(r.unit()), color = FallLook.loose(r.unit(), r.unit())
            leaf(ctx, only?.leaf ?? kind, at: p, leafSize * r.range(0.8, 1.25), turn: r.range(0, 6.283), flat: 0.8,
                 lit(only.map { $0.colors[Int(r.unit() * 0.999 * CGFloat($0.colors.count))] } ?? color).scaled(max(0.5, min(1.12, sun))), ribs: leafSize > 4)
        }
        if Env.snowy {
            // lying on the heap rather than over it, with a ragged hem and a few leaves come through
            let deep = lerp(0.14, 0.5, Env.cover), a: CGFloat = 0.43
            let xs = (0...28).map { lerp(-w * a, w * a, CGFloat($0) / 28) }
            let over = xs.map { P($0, top($0) + h * 0.03) }
            let hem = xs.enumerated().map { i, x -> CGPoint in
                let out = 1 - pow(abs(x) / (w * a), 2)
                return P(x, top(x) + h * 0.03 - h * deep * out * (i % 2 == 0 ? r.range(0.7, 1.1) : r.range(0.3, 0.7)))
            }
            fillPoly(ctx, over + hem.reversed(), StreetArt.snowTop)
            for _ in 0..<max(4, Int(w / leafSize * 1.6)) {
                let x = r.range(-0.4, 0.4) * w, y = top(x) - h * r.range(0.02, 0.4)
                leaf(ctx, only?.leaf ?? FallLook.looseLeaf(r.unit()), at: P(x, max(0, y)), leafSize * r.range(0.8, 1.1), turn: r.range(0, 6.283), flat: 0.8,
                     lit(only.map { $0.colors[Int(r.unit() * 0.999 * CGFloat($0.colors.count))] } ?? FallLook.loose(r.unit(), r.unit())), ribs: leafSize > 4)
            }
        }
    }

    // MARK: - From the field

    static let pumpkins = [RGBA(0xF0801E), RGBA(0xE86C16), RGBA(0xF4942C), RGBA(0xDE6418)]

    /// A pumpkin `w` across standing on `b`. Not carved: that is for the end of the month.
    static func pumpkin(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, _ color: RGBA, lit: Lit, squat: CGFloat = 0.78, lean: CGFloat = 0) {
        let h = w * squat, c = P(b.x, b.y + h / 2)
        let ribs: [(CGFloat, CGFloat)] = [(-0.34, 0.3), (0.34, 0.3), (-0.2, 0.34), (0.2, 0.34), (0, 0.36)]
        for (dx, rw) in ribs {
            let box = R(c.x + (dx - rw / 2) * w, c.y - h * (0.5 - abs(dx) * 0.16), w * rw, h * (1 - abs(dx) * 0.32))
            let sun = 0.94 - dx * 0.5
            fillEllipse(ctx, box.insetBy(dx: -w * 0.016, dy: -w * 0.01), lit(color).scaled(0.56))
            fillEllipse(ctx, box, lit(color).scaled(sun * 0.94))
            fillEllipse(ctx, R(box.minX + box.width * 0.16, box.minY + box.height * 0.34, box.width * 0.5, box.height * 0.58), lit(color.mix(RGBA(0xFFD080), 0.34)).scaled(sun).with(0.55))
        }
        let s = P(c.x, c.y + h * 0.44)
        ctx.setLineCap(.round)
        strokeLine(ctx, [s, P(s.x + w * (0.02 + lean), s.y + h * 0.16), P(s.x + w * (0.09 + lean), s.y + h * 0.26)], lit(RGBA(0x5C5A24)), w * 0.1)
        strokeLine(ctx, [P(s.x - w * 0.02, s.y), P(s.x + w * lean, s.y + h * 0.16)], lit(RGBA(0x96904A)), w * 0.035)
        ctx.setLineCap(.butt)
        if Env.snowy { drawSnow(ctx, along: [P(c.x - w * 0.34, c.y + h * 0.36), P(c.x, c.y + h * 0.5), P(c.x + w * 0.34, c.y + h * 0.36)], thick: w * 0.13, color: StreetArt.snowTop, seed: 5) }
    }

    /// A squash or a gourd, one of several sorts, about `s` tall.
    static func gourd(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, sort: Int, lit: Lit) {
        switch sort % 4 {
        case 0:                                                     // a pear-shaped one, yellow over green
            fillEllipse(ctx, R(b.x - s * 0.36, b.y, s * 0.72, s * 0.62), lit(RGBA(0x3E6A2E)))
            fillEllipse(ctx, R(b.x - s * 0.2, b.y + s * 0.4, s * 0.4, s * 0.52), lit(RGBA(0xF0C038)))
            fillEllipse(ctx, R(b.x - s * 0.28, b.y + s * 0.3, s * 0.5, s * 0.3), lit(RGBA(0xF0C038)))
            fillEllipse(ctx, R(b.x - s * 0.24, b.y + s * 0.2, s * 0.14, s * 0.26), lit(RGBA(0x8AA04A)))
            strokeLine(ctx, [P(b.x, b.y + s * 0.9), P(b.x + s * 0.1, b.y + s * 1.08)], lit(RGBA(0x6A6A30)), s * 0.1)
        case 1:                                                     // butternut
            fillEllipse(ctx, R(b.x - s * 0.34, b.y, s * 0.68, s * 0.6), lit(RGBA(0xDDA866)))
            fillRound(ctx, R(b.x - s * 0.2, b.y + s * 0.3, s * 0.4, s * 0.64), s * 0.18, lit(RGBA(0xE4B478)))
            fillEllipse(ctx, R(b.x - s * 0.22, b.y + s * 0.14, s * 0.18, s * 0.3), lit(RGBA(0xF4D2A0)))
            strokeLine(ctx, [P(b.x, b.y + s * 0.92), P(b.x, b.y + s * 1.04)], lit(RGBA(0x7A6A3A)), s * 0.12)
        case 2:                                                     // acorn squash
            pumpkin(ctx, b, s * 0.92, RGBA(0x2E5A34), lit: lit, squat: 0.86)
        default:                                                    // a little white one
            pumpkin(ctx, b, s, RGBA(0xF0E6CC), lit: lit, squat: 0.66)
        }
    }

    /// A handful of apples heaped between `x0` and `x1`, `rows` deep.
    static func apples(_ ctx: CGContext, _ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, rad: CGFloat, rows: Int, green: Bool = false, lit: Lit, rng r: inout RNG) {
        for row in 0..<rows {
            var x = x0 + rad * (1 + CGFloat(row) * 0.9)
            while x <= x1 - rad * (1 + CGFloat(row) * 0.9) {
                let c = P(x + r.range(-0.15, 0.15) * rad, y + rad + CGFloat(row) * rad * 1.5)
                let skin = green ? r.pick([RGBA(0xA8C440), RGBA(0xBCD05A)]) : r.pick([RGBA(0xC8242A), RGBA(0xD83A2E), RGBA(0xB41C28)])
                apple(ctx, c, rad, skin, lit: lit)
                x += rad * 1.9
            }
        }
    }

    static func apple(_ ctx: CGContext, _ c: CGPoint, _ rad: CGFloat, _ skin: RGBA, lit: Lit) {
        fillCircle(ctx, c, rad, lit(skin).scaled(0.8))
        fillCircle(ctx, P(c.x - rad * 0.1, c.y + rad * 0.1), rad * 0.86, lit(skin))
        fillCircle(ctx, P(c.x - rad * 0.36, c.y + rad * 0.36), rad * 0.26, lit(skin.mix(.white, 0.6)))
        strokeLine(ctx, [P(c.x, c.y + rad * 0.72), P(c.x + rad * 0.2, c.y + rad * 1.3)], lit(RGBA(0x5A3A1C)), rad * 0.2)
    }

    /// A sheaf of corn stalks tied round the middle, `h` tall, standing on `b`.
    static func sheaf(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, lit: Lit, rng r: inout RNG) {
        let straw = [RGBA(0xD8B468), RGBA(0xC49A4C), RGBA(0xE8CC88), RGBA(0xB08840), RGBA(0xA89A50)]
        let waist = P(b.x, b.y + h * 0.42)
        ctx.setLineCap(.round)
        for _ in 0..<22 {
            let u = r.range(-1, 1)
            let foot = P(b.x + u * h * 0.17, b.y + r.range(0, 0.02) * h), top = P(b.x + u * h * 0.25 + r.range(-0.03, 0.03) * h, b.y + h * r.range(0.82, 1) - abs(u) * h * 0.08)
            let c = lit(r.pick(straw)).scaled(0.95 - u * 0.16)
            let mid = P(waist.x + u * h * 0.075, waist.y)
            strokeLine(ctx, [foot, mid], c, h * 0.022)
            strokeLine(ctx, [mid, top], c, h * 0.02)
            if r.chance(0.7) {                                      // a long dry leaf, bending over
                let t = r.range(0.25, 0.8), at = lerp(mid, top, t), side: CGFloat = u + r.range(-0.4, 0.4) >= 0 ? 1 : -1
                let p = CGMutablePath()
                p.move(to: at)
                p.addQuadCurve(to: P(at.x + side * h * 0.2, at.y - h * 0.04), control: P(at.x + side * h * 0.09, at.y + h * 0.13))
                p.addQuadCurve(to: at, control: P(at.x + side * h * 0.08, at.y + h * 0.07))
                ctx.addPath(p)
                ctx.setFillColor(c.scaled(r.range(0.84, 1.1)).cg)
                ctx.fillPath()
            }
            if r.chance(0.3) {                                      // tassels
                for k in 0..<3 { strokeLine(ctx, [top, P(top.x + CGFloat(k - 1) * h * 0.035, top.y + h * 0.07)], lit(RGBA(0xC89A58)), h * 0.01) }
            }
        }
        ctx.setLineCap(.butt)
        fillRound(ctx, R(waist.x - h * 0.095, waist.y - h * 0.025, h * 0.19, h * 0.05), h * 0.02, lit(RGBA(0xA02A24)))
        if Env.snowy { drawSnow(ctx, along: [P(b.x - h * 0.2, b.y + h * 0.92), P(b.x + h * 0.2, b.y + h * 0.92)], thick: h * 0.05, color: StreetArt.snowTop, seed: 8) }
    }

    /// A bale of straw seen from a little above, `w` long and `h` high.
    static func bale(_ ctx: CGContext, _ b: CGPoint, w: CGFloat, h: CGFloat, lit: Lit, rng r: inout RNG) {
        let face = R(b.x - w / 2, b.y, w, h * 0.8), lid = h * 0.2
        vGradient(ctx, face, [(0, lit(RGBA(0xA87E32))), (0.6, lit(RGBA(0xD2A648))), (1, lit(RGBA(0xE2BC62)))])
        let top = [P(face.minX, face.maxY), P(face.maxX, face.maxY), P(face.maxX - w * 0.05, face.maxY + lid), P(face.minX + w * 0.05, face.maxY + lid)]
        fillPoly(ctx, top, lit(RGBA(0xF0D488)))
        for _ in 0..<Int(w * h * 0.22) {
            let p = P(r.range(face.minX, face.maxX), r.range(face.minY, face.maxY + lid * 0.9)), len = r.range(1.2, 4), a = r.range(-0.35, 0.35)
            strokeLine(ctx, [p, P(p.x + cos(a) * len, p.y + sin(a) * len)], lit(r.pick([RGBA(0xF6E0A0), RGBA(0x94702C), RGBA(0xFAE8B4)])).with(0.7), 0.4)
        }
        for t: CGFloat in [0.28, 0.72] {                            // twine
            let x = face.minX + w * t
            strokeLine(ctx, [P(x, face.minY), P(x, face.maxY), P(x + w * (0.5 - t) * 0.1, face.maxY + lid)], lit(RGBA(0x8A3A22)), 0.7)
        }
        ctx.setLineCap(.round)
        for _ in 0..<Int(w * 0.5) {                                 // wisps sticking out
            let x = r.range(face.minX, face.maxX), up = r.chance(0.5)
            let p = P(x, up ? face.maxY + lid * 0.9 : face.minY + 0.4)
            strokeLine(ctx, [p, P(p.x + r.range(-2, 2), p.y + (up ? r.range(0.5, 1.8) : r.range(-0.6, 0.4)))], lit(RGBA(0xEACB7A)), 0.45)
        }
        ctx.setLineCap(.butt)
        fillRect(ctx, R(face.maxX - w * 0.07, face.minY, w * 0.07, face.height), RGBA(0x1A1008, 0.16))
        drawSnow(ctx, along: [P(face.minX + w * 0.04, face.maxY + lid), P(face.maxX - w * 0.04, face.maxY + lid)], thick: h * 0.2, color: StreetArt.snowTop, seed: 12, highlight: true)
    }

    /// A slatted basket or a crate of something, `w` wide at the top.
    static func basket(_ ctx: CGContext, _ b: CGPoint, w: CGFloat, h: CGFloat, lit: Lit) {
        let wood = RGBA(0xC08E50)
        fillPoly(ctx, [P(b.x - w * 0.42, b.y), P(b.x + w * 0.42, b.y), P(b.x + w * 0.5, b.y + h), P(b.x - w * 0.5, b.y + h)], lit(wood))
        for i in 0..<6 {
            let t = CGFloat(i) / 5 - 0.5
            strokeLine(ctx, [P(b.x + t * w * 0.84, b.y), P(b.x + t * w, b.y + h)], lit(wood).scaled(0.66), 0.4)
        }
        for t: CGFloat in [0.12, 0.84] { fillRect(ctx, R(b.x - w * (0.43 + 0.08 * t), b.y + h * t, w * (0.86 + 0.16 * t), h * 0.13), lit(RGBA(0xE0B676))) }
        fillPoly(ctx, [P(b.x + w * 0.24, b.y), P(b.x + w * 0.42, b.y), P(b.x + w * 0.5, b.y + h), P(b.x + w * 0.3, b.y + h)], RGBA(0x1A1008, 0.16))
    }

    static func crate(_ ctx: CGContext, _ b: CGPoint, w: CGFloat, h: CGFloat, lit: Lit) {
        let wood = RGBA(0xB88448)
        fillRect(ctx, R(b.x - w / 2, b.y, w, h), lit(wood).scaled(0.5))
        for i in 0..<3 {
            let y = b.y + h * (0.02 + CGFloat(i) * 0.335)
            fillRect(ctx, R(b.x - w / 2, y, w, h * 0.27), lit(wood).scaled(1 - CGFloat(i % 2) * 0.1))
            fillRect(ctx, R(b.x - w / 2, y + h * 0.24, w, h * 0.03), lit(RGBA(0xE0B880)))
        }
        for sx: CGFloat in [-1, 1] { fillRect(ctx, R(b.x + sx * (w / 2 - h * 0.08) - h * 0.08, b.y, h * 0.16, h), lit(wood).scaled(0.8)) }
    }

    // MARK: - Flowers of the season

    static let mums = [RGBA(0xB8242E), RGBA(0xF2A81E), RGBA(0xE06A1C), RGBA(0xF6EEDC), RGBA(0x8E3A9A), RGBA(0xF2CC3A), RGBA(0xC04A6A)]

    /// A dome of chrysanthemums with its middle at `c`.
    static func mumDome(_ ctx: CGContext, _ c: CGPoint, rx: CGFloat, ry: CGFloat, _ color: RGBA, lit: Lit, rng r: inout RNG) {
        fillEllipse(ctx, R(c.x - rx, c.y - ry * 0.86, rx * 2, ry * 1.72), lit(RGBA(0x2A5A2E)))
        let size = max(0.6, rx * 0.15)
        let n = Int(rx * ry / (size * size) * 2.6)
        for _ in 0..<n {
            let a = r.range(0, 6.283), d = sqrt(r.unit())
            let p = P(c.x + cos(a) * d * rx * 1.02, c.y + sin(a) * d * ry)
            let sun = 0.84 + 0.24 * (p.y - c.y) / ry - 0.14 * (p.x - c.x) / rx
            fillCircle(ctx, p, size, lit(color).scaled(0.66 * sun))
            fillCircle(ctx, P(p.x - size * 0.1, p.y + size * 0.16), size * 0.82, lit(color).scaled(sun))
            fillCircle(ctx, P(p.x - size * 0.1, p.y + size * 0.16), size * 0.34, lit(color.mix(RGBA(0xFFE890), 0.5)).scaled(sun))
        }
    }

    static func planter(_ ctx: CGContext, _ b: CGPoint, w: CGFloat, h: CGFloat, _ color: RGBA, lit: Lit) {
        fillPoly(ctx, [P(b.x - w * 0.38, b.y), P(b.x + w * 0.38, b.y), P(b.x + w * 0.5, b.y + h), P(b.x - w * 0.5, b.y + h)], lit(color))
        fillPoly(ctx, [P(b.x + w * 0.14, b.y), P(b.x + w * 0.38, b.y), P(b.x + w * 0.5, b.y + h), P(b.x + w * 0.2, b.y + h)], RGBA(0x0A0810, 0.22))
        fillRect(ctx, R(b.x - w * 0.54, b.y + h * 0.84, w * 1.08, h * 0.2), lit(color).scaled(1.2))
    }

    static func potOfMums(_ ctx: CGContext, _ b: CGPoint, height h: CGFloat, color: RGBA, lit: Lit, rng r: inout RNG) {
        planter(ctx, b, w: h * 0.5, h: h * 0.34, r.pick([RGBA(0xB05A34), RGBA(0x5A6470), RGBA(0x8A6A48)]), lit: lit)
        mumDome(ctx, P(b.x, b.y + h * 0.62), rx: h * 0.4, ry: h * 0.36, color, lit: lit, rng: &r)
    }

    /// An ornamental cabbage: frilly green outside, pink or cream at the heart.
    static func cabbage(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, lit: Lit, rng r: inout RNG) {
        let heart = r.pick([RGBA(0xC03A8A), RGBA(0xE86AA8), RGBA(0xF6E8D0)])
        let rings: [(CGFloat, Int, RGBA)] = [(1.0, 11, RGBA(0x4E7E5A)), (0.78, 10, RGBA(0x7AA07E)), (0.56, 8, heart.mix(RGBA(0x8AA888), 0.45)), (0.36, 6, heart), (0.18, 4, heart.mix(.white, 0.35))]
        for (d, n, col) in rings {
            for i in 0..<n {
                let a = CGFloat(i) / CGFloat(n) * 6.283 + d * 3
                let p = P(c.x + cos(a) * s * d * 0.72, c.y + sin(a) * s * d * 0.5)
                fillCircle(ctx, p, s * 0.3, lit(col).scaled(0.7))
                fillCircle(ctx, P(p.x - s * 0.03, p.y + s * 0.05), s * 0.25, lit(col).scaled(0.96 + 0.1 * sin(a)))
            }
        }
    }

    // MARK: - On doors and lamp posts

    /// A ring of leaves and berries.
    static func wreath(_ ctx: CGContext, at c: CGPoint, radius: CGFloat, rng r: inout RNG) {
        let lit = door
        ctx.setLineWidth(radius * 0.3)
        ctx.setStrokeColor(lit(RGBA(0x5A3A20)).cg)
        ctx.strokeEllipse(in: R(c.x - radius, c.y - radius, radius * 2, radius * 2))
        for pass in 0..<2 {
            let n = pass == 0 ? 15 : 13
            for i in 0..<n {
                let a = (CGFloat(i) + r.range(-0.25, 0.25)) / CGFloat(n) * 6.283 + CGFloat(pass) * 0.2
                let d = radius * (pass == 0 ? r.range(0.92, 1.2) : r.range(0.82, 1.08))
                leaf(ctx, i % 4 == 3 ? .oak : .maple, at: P(c.x + cos(a) * d, c.y + sin(a) * d), radius * r.range(0.72, 0.95), turn: a - .pi / 2 + r.range(-0.7, 0.7),
                     lit(FallLook.loose(r.unit(), r.unit())).scaled((pass == 0 ? 0.76 : 1) * (1 + 0.1 * sin(a) - 0.08 * cos(a))), ribs: radius > 7)
            }
        }
        for i in 0..<5 {                                            // bittersweet
            let a = CGFloat(i) / 5 * 6.283 + 0.5
            for k in 0..<3 {
                let q = P(c.x + cos(a + CGFloat(k) * 0.13) * radius * (0.94 + 0.1 * CGFloat(k % 2)), c.y + sin(a + CGFloat(k) * 0.13) * radius * (0.94 + 0.1 * CGFloat(k % 2)))
                fillCircle(ctx, q, radius * 0.1, lit(RGBA(0xE03A20)))
                fillCircle(ctx, P(q.x - radius * 0.03, q.y + radius * 0.03), radius * 0.04, lit(RGBA(0xFFC0A0)))
            }
        }
        drawSnow(ctx, along: [P(c.x - radius * 0.8, c.y + radius * 0.95), P(c.x, c.y + radius * 1.3), P(c.x + radius * 0.8, c.y + radius * 0.95)],
                 thick: radius * 0.24, color: StreetArt.snowTop, seed: r.next())
    }

    /// Where a garland is caught up: a couple of leaves and an acorn.
    static func sprig(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat) {
        let lit = door, k = hash01(Int(c.x * 7), 91)
        leaf(ctx, .maple, at: P(c.x - s * 0.7, c.y), s * 1.9, turn: 2.3, lit(FallLook.loose(k, 0.5)), ribs: false)
        leaf(ctx, .maple, at: P(c.x + s * 0.7, c.y), s * 1.9, turn: -2.2, lit(FallLook.loose(1 - k, 0.6)), ribs: false)
        leaf(ctx, .oak, at: P(c.x, c.y - s * 0.5), s * 1.8, turn: 3.1, lit(RGBA(0xB46A2C)), ribs: false)
        fillCircle(ctx, P(c.x, c.y + s * 0.2), s * 0.36, lit(RGBA(0xE03A20)))
    }
}
