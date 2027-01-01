import AppKit
import QuartzCore

// Everything that grows in a Toronto spring, and when.

/// How far on the season is. Crocuses and bare branches at the beginning of April, the cherries of High Park from
/// late April to the middle of May, and full fresh green with peonies and roses by June.
enum SpringTime {

    private static var known: (date: Date, day: CGFloat, month: Int, dom: Int)?

    private static func look() -> (date: Date, day: CGFloat, month: Int, dom: Int) {
        let date = Env.now.date
        if let k = known, k.date == date { return k }
        let c = Almanack.calendar.dateComponents([.year, .month, .day], from: date)
        var m = c.month ?? 5, d = c.day ?? 4
        // Somebody looking at spring in the middle of December sees it at its best.
        if Almanack.season(month: m, day: d) != .spring { (m, d) = (5, 4) }
        let start = Almanack.calendar.date(from: DateComponents(year: 2027, month: 4, day: 1)) ?? date
        let then = Almanack.calendar.date(from: DateComponents(year: 2027, month: m, day: d)) ?? date
        let n = Almanack.calendar.dateComponents([.day], from: start, to: then).day ?? 33
        let k = (date, CGFloat(n), m, d)
        known = k
        return k
    }

    /// Days since 1 April: 30 is the first of May, 61 the first of June and 91 Canada Day.
    static var day: CGFloat { look().day }

    enum Stage { case buds, blossom, green }
    static var stage: Stage { day < 20 ? .buds : (day < 51 ? .blossom : .green) }

    /// Rises from 0 to 1 between days `a` and `b`, and falls again between `c` and `d`.
    static func span(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat { min(smooth(a, b, day), 1 - smooth(c, d, day)) }

    /// How far the cherries are out: a blush of buds to begin with, everything by the last week of April, gone by the end of May.
    static var blossom: CGFloat { max(0.13 * (1 - smooth(20, 24, day)), span(17, 25, 41, 54)) }
    /// Petals coming down: a week behind the blossom.
    static var petals: CGFloat { span(25, 32, 46, 56) }
    /// Leaves on the trees.
    static var leaf: CGFloat { lerp(0.10, 1, smooth(14, 54, day)) }
    /// The grass: straw after the snow, then greener by the week.
    static var grass: CGFloat { smooth(-6, 32, day) }

    /// The last week of June, when the red and white comes out, and the day itself.
    static var nearlyCanadaDay: Bool { day >= 84 }
    static var canadaDay: Bool { day >= 91 }

    /// Dry enough for butterflies, kites and picnics.
    static var fine: Bool { Env.weather.precip == .none && !Env.weather.fog && !Env.snowy }
}

/// Flowers, one at a time. Colours are those they have on a sunny day; `k` dims one that is down in the shade.
enum SpringFlora {

    enum Kind { case crocus, daffodil, tulip, hyacinth, muscari, daisy, dandelion, clock, trillium, peony, rose, allium, pansy, geranium, lupin, poppies }

    /// Set while drawing flowers that are not out of doors: behind a shop window, or in Quack's hand.
    static var plain = false

    static func lit(_ c: UInt32, _ k: CGFloat = 1) -> RGBA { day(RGBA(c).scaled(k)) }
    static func day(_ c: RGBA) -> RGBA { plain ? c : Light.daylit(c) }

    static let tulips: [UInt32] = [0xE8304A, 0xF2C230, 0xF48AB4, 0xF7F1E6, 0x8C3C9C, 0xF08A3A, 0xD83A7A]
    static let pansies: [UInt32] = [0x7A4AB8, 0xF4D24A, 0xF6F0F4, 0xC84A8A, 0x4A62C8]
    static let peonies: [UInt32] = [0xF090B4, 0xF8C8D8, 0xD8447C, 0xFBF0F0]
    static let roses: [UInt32] = [0xD82A44, 0xF08098, 0xFBE8C8, 0xF4A25A]

    /// What is in flower in a garden today.
    static var bedding: [Kind] {
        let d = SpringTime.day
        var out: [Kind] = []
        if d < 24 { out += [.crocus, .crocus] }
        if d > 2 && d < 42 { out += [.daffodil, .daffodil, .hyacinth] }
        if d > 20 && d < 60 { out += [.tulip, .tulip, .tulip, .muscari] }
        if d > 44 { out += [.allium, .peony] }
        if d > 58 { out += [.peony, .rose, .lupin, .geranium] }
        return out
    }

    // MARK: Parts

    /// A pointed leaf from `a` to `b`, `w` across in the middle and bowed sideways by `bend`.
    static func blade(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, _ w: CGFloat, _ c: RGBA, bend: CGFloat = 0) {
        let dx = b.x - a.x, dy = b.y - a.y, l = max(0.01, hypot(dx, dy)), nx = -dy / l, ny = dx / l
        let m = P((a.x + b.x) / 2 + nx * bend * 2, (a.y + b.y) / 2 + ny * bend * 2)
        ctx.beginPath()
        ctx.move(to: a)
        ctx.addQuadCurve(to: b, control: P(m.x + nx * w, m.y + ny * w))
        ctx.addQuadCurve(to: a, control: P(m.x - nx * w, m.y - ny * w))
        ctx.closePath()
        ctx.setFillColor(c.cg)
        ctx.fillPath()
    }

    static func stem(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint, _ w: CGFloat, _ c: RGBA, bend: CGFloat = 0) {
        ctx.beginPath()
        ctx.move(to: a)
        ctx.addQuadCurve(to: b, control: P(a.x + bend, lerp(a.y, b.y, 0.6)))
        ctx.setStrokeColor(c.cg)
        ctx.setLineWidth(w)
        ctx.strokePath()
    }

    static func spot(_ ctx: CGContext, _ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, _ a: CGFloat, _ color: RGBA) {
        ctx.addPath(QuackArt.ellipse(c, rx, ry, rot: a))
        ctx.setFillColor(color.cg)
        ctx.fillPath()
    }

    /// An open flower seen from the front: cherry blossom with five petals, a daisy with more. Large ones have notched petals and stamens.
    static func blossom(_ ctx: CGContext, _ c: CGPoint, _ r: CGFloat, petal: RGBA, heart: RGBA, petals n: Int = 5, turn: CGFloat = 0) {
        for i in 0..<n {
            let a = turn + CGFloat(i) / CGFloat(n) * 2 * .pi
            let wide = n > 6 ? 0.2 : 0.36
            let tint = petal.scaled(0.93 + 0.09 * sin(a + 0.8))
            if r > 2.6 && n == 5 {                                          // the nick at the end of a cherry petal
                func q(_ along: CGFloat, _ off: CGFloat) -> CGPoint { P(c.x + (cos(a) * along - sin(a) * off) * r, c.y + (sin(a) * along + cos(a) * off) * r) }
                ctx.beginPath()
                ctx.move(to: q(0.05, 0))
                ctx.addCurve(to: q(1.0, 0.16), control1: q(0.25, 0.42), control2: q(0.78, 0.52))
                ctx.addLine(to: q(0.88, 0))
                ctx.addLine(to: q(1.0, -0.16))
                ctx.addCurve(to: q(0.05, 0), control1: q(0.78, -0.52), control2: q(0.25, -0.42))
                ctx.setFillColor(tint.cg)
                ctx.fillPath()
            } else {
                spot(ctx, P(c.x + cos(a) * r * 0.56, c.y + sin(a) * r * 0.56), r * 0.46, r * wide, a, tint)
            }
        }
        fillCircle(ctx, c, r * (n > 6 ? 0.3 : 0.2), heart)
        if r > 2.6 && n == 5 {
            for i in 0..<5 {
                let a = turn + (CGFloat(i) + 0.5) / 5 * 2 * .pi, p = P(c.x + cos(a) * r * 0.42, c.y + sin(a) * r * 0.42)
                strokeLine(ctx, [c, p], heart, r * 0.05)
                fillCircle(ctx, p, r * 0.06, heart)
            }
        }
    }

    // MARK: Whole flowers, standing on `b` and about `h` tall

    static func flower(_ ctx: CGContext, _ kind: Kind, _ b: CGPoint, _ h: CGFloat, k: CGFloat = 1, leafy: Bool = true, lean tip: CGFloat? = nil, rng r: inout RNG) {
        let green = lit(0x5A9E46, k), deep = lit(0x3C7A3A, k), lean = (tip ?? r.range(-0.12, 0.12)) * h
        let w = max(0.35, h * 0.055)
        switch kind {
        case .tulip:
            let c = RGBA(r.pick(tulips)).scaled(k), top = P(b.x + lean, b.y + h * 0.66)
            stem(ctx, b, top, w, green, bend: lean * 0.3)
            if leafy {
                let s: CGFloat = r.chance(0.5) ? 1 : -1
                blade(ctx, b, P(b.x + s * h * 0.24, b.y + h * 0.5), h * 0.11, deep, bend: -s * h * 0.06)
                blade(ctx, b, P(b.x - s * h * 0.17, b.y + h * 0.4), h * 0.1, green, bend: s * h * 0.05)
            }
            let cw = h * 0.125, ch = h * 0.34
            func petal(_ dx: CGFloat, _ wide: CGFloat, _ tall: CGFloat, _ col: RGBA) {
                ctx.beginPath()
                ctx.move(to: P(top.x, top.y - ch * 0.06))
                ctx.addCurve(to: P(top.x + dx * cw, top.y + ch * tall), control1: P(top.x + dx * cw - cw * wide * 1.5, top.y + ch * 0.04), control2: P(top.x + dx * cw - cw * wide, top.y + ch * 0.66))
                ctx.addCurve(to: P(top.x, top.y - ch * 0.06), control1: P(top.x + dx * cw + cw * wide, top.y + ch * 0.66), control2: P(top.x + dx * cw + cw * wide * 1.5, top.y + ch * 0.04))
                ctx.setFillColor(day(col).cg)
                ctx.fillPath()
            }
            petal(0.72, 0.62, 0.94, c.scaled(0.74))
            petal(-0.72, 0.62, 0.96, c.scaled(0.9))
            petal(0, 0.9, 0.88, c)
            if h > 9 { petal(-0.22, 0.3, 0.72, c.mix(RGBA(0xFFFFFF, 1), 0.28)) }

        case .daffodil:
            let top = P(b.x + lean, b.y + h * 0.82)
            stem(ctx, b, top, w, green, bend: 0)
            if leafy {
                blade(ctx, b, P(b.x - h * 0.16, b.y + h * 0.66), h * 0.05, deep, bend: 0.03 * h)
                blade(ctx, b, P(b.x + h * 0.2, b.y + h * 0.58), h * 0.05, green, bend: -0.03 * h)
            }
            let white = r.chance(0.25), a0 = r.range(0, 1)
            blossom(ctx, top, h * 0.2, petal: lit(white ? 0xFBF6E2 : 0xF9DE4E, k), heart: lit(0xF2A028, k), petals: 6, turn: a0)
            fillCircle(ctx, top, h * 0.085, lit(0xF6A62A, k))
            fillCircle(ctx, P(top.x + h * 0.012, top.y - h * 0.01), h * 0.045, lit(0xC8701A, k))

        case .crocus:
            let c = RGBA(r.pick([0x8A5AD0, 0xA884E4, 0xF2C63A, 0xF4F0FA])).scaled(k)
            for i in 0..<3 { blade(ctx, b, P(b.x + (CGFloat(i) - 1) * h * 0.34, b.y + h * 0.5), h * 0.05, green) }
            let m = P(b.x + lean * 0.5, b.y + h * 0.34), ch = h * 0.62
            stem(ctx, b, m, w * 1.4, lit(0xE8E4D8, k))
            blade(ctx, m, P(m.x + ch * 0.26, m.y + ch * 0.92), ch * 0.36, day(c.scaled(0.78)))
            blade(ctx, m, P(m.x - ch * 0.26, m.y + ch * 0.94), ch * 0.36, day(c.scaled(0.92)))
            blade(ctx, m, P(m.x, m.y + ch), ch * 0.44, day(c))
            fillEllipse(ctx, R(m.x - ch * 0.07, m.y + ch * 0.8, ch * 0.14, ch * 0.2), lit(0xF49A22, k))

        case .hyacinth, .lupin:
            let c = RGBA(r.pick(kind == .lupin ? [0x6A50C8, 0xE07AA8, 0x4A6AD8] : [0x6A7AE0, 0xE88AB8, 0xF4F0F8, 0x9A6AD0])).scaled(k)
            stem(ctx, b, P(b.x + lean * 0.4, b.y + h * 0.5), w * 1.3, green)
            if leafy { for s: CGFloat in [-1, 1] { blade(ctx, b, P(b.x + s * h * 0.26, b.y + h * 0.5), h * 0.08, s < 0 ? deep : green, bend: -s * h * 0.05) } }
            let rows = 7
            for i in 0..<rows {
                let t = CGFloat(i) / CGFloat(rows - 1), wide = h * (kind == .lupin ? 0.12 : 0.13) * (1 - 0.62 * t), y = b.y + h * lerp(0.36, 0.98, t)
                for j in 0..<3 {
                    fillCircle(ctx, P(b.x + lean * 0.4 * (1 + t) + (CGFloat(j) - 1) * wide * 0.8, y + (j == 1 ? 0 : h * 0.02)), wide * 0.56,
                               day(c.scaled(j == 0 ? 1.08 : (j == 1 ? 1 : 0.8))))
                }
            }

        case .muscari:
            stem(ctx, b, P(b.x + lean * 0.4, b.y + h * 0.5), w, green)
            if leafy { blade(ctx, b, P(b.x - h * 0.3, b.y + h * 0.4), h * 0.05, green, bend: h * 0.05) }
            for i in 0..<5 {
                let t = CGFloat(i) / 4
                spot(ctx, P(b.x + lean * 0.5, b.y + h * lerp(0.44, 0.94, t)), h * 0.13 * (1 - 0.6 * t), h * 0.085, 0, lit(i % 2 == 0 ? 0x4A58C0 : 0x6472D8, k))
            }

        case .daisy:
            let top = P(b.x + lean, b.y + h * 0.84)
            stem(ctx, b, top, w * 0.8, green)
            blossom(ctx, top, h * 0.22, petal: lit(0xFBFAF4, k), heart: lit(0xF2C02E, k), petals: 10, turn: r.unit())

        case .dandelion:
            let top = P(b.x + lean, b.y + h * 0.84)
            stem(ctx, b, top, w * 0.8, lit(0x9AB870, k))
            blossom(ctx, top, h * 0.2, petal: lit(0xF6C81E, k), heart: lit(0xF9DA50, k), petals: 11, turn: r.unit())

        case .clock:
            let top = P(b.x + lean, b.y + h * 0.84), c = lit(0xF4F4F0, k)
            stem(ctx, b, top, w * 0.8, lit(0x9AB870, k))
            fillCircle(ctx, top, h * 0.19, c.with(0.36))
            for i in 0..<12 {
                let a = CGFloat(i) / 12 * 2 * .pi, q = P(top.x + cos(a) * h * 0.19, top.y + sin(a) * h * 0.19)
                strokeLine(ctx, [top, q], c.with(0.7), max(0.12, h * 0.012))
                fillCircle(ctx, q, h * 0.026, c.with(0.9))
            }
            fillCircle(ctx, top, h * 0.035, lit(0x8A7A5A, k))

        case .trillium:                                                     // Ontario's own
            let top = P(b.x + lean * 0.5, b.y + h * 0.66)
            stem(ctx, b, top, w, green)
            for i in 0..<3 {
                let a = CGFloat(i) / 3 * 2 * .pi + .pi / 2 + .pi / 3
                blade(ctx, top, P(top.x + cos(a) * h * 0.5, top.y + sin(a) * h * 0.3 - h * 0.05), h * 0.3, i == 1 ? deep : green)
            }
            for i in 0..<3 {
                let a = CGFloat(i) / 3 * 2 * .pi + .pi / 2
                blade(ctx, top, P(top.x + cos(a) * h * 0.34, top.y + sin(a) * h * 0.3), h * 0.28, lit(i == 1 ? 0xE6E8EA : 0xFBFBF8, k))
            }
            fillCircle(ctx, top, h * 0.05, lit(0xF0C840, k))

        case .peony, .rose:
            let c = RGBA(r.pick(kind == .peony ? peonies : roses)).scaled(k), top = P(b.x + lean, b.y + h * 0.78), q = h * (kind == .peony ? 0.24 : 0.17)
            stem(ctx, b, top, w * 1.2, deep)
            if leafy {
                for (dx, dy) in [(CGFloat(-0.3), CGFloat(0.46)), (0.28, 0.4), (-0.2, 0.24), (0.22, 0.62)] {
                    blade(ctx, P(b.x + lean * dy, b.y + h * (dy - 0.08)), P(b.x + dx * h, b.y + h * dy), h * 0.13, dx < 0 ? green : deep)
                }
            }
            ball(ctx, top, q, c)

        case .poppies:
            let top = P(b.x + lean, b.y + h * 0.82), q = h * 0.2
            stem(ctx, b, top, w * 0.8, green, bend: lean * 0.6)
            if leafy { for s: CGFloat in [-1, 1] { blade(ctx, b, P(b.x + s * h * 0.24, b.y + h * 0.3), h * 0.08, deep) } }
            for (dx, m) in [(CGFloat(0.45), CGFloat(0.78)), (-0.45, 0.92), (0, 1)] { spot(ctx, P(top.x + dx * q, top.y + (m == 1 ? -0.12 : 0.16) * q), q * 0.8, q * 0.7, 0, lit(0xF0522E, k * m)) }
            fillCircle(ctx, P(top.x, top.y + q * 0.1), q * 0.26, lit(0x2A1420, k))

        case .allium:
            let top = P(b.x + lean, b.y + h * 0.84), c = RGBA(0x9A62CC).scaled(k)
            stem(ctx, b, top, w * 0.8, green)
            fillCircle(ctx, top, h * 0.15, day(c.scaled(0.8)))
            for _ in 0..<26 {
                let a = r.range(0, 2 * .pi), d = h * 0.17 * r.unit().squareRoot()
                fillCircle(ctx, P(top.x + cos(a) * d, top.y + sin(a) * d), h * 0.022, day(c.scaled(1 + 0.35 * sin(a - 0.6)).mix(.white, r.range(0, 0.3))))
            }

        case .pansy:
            let c = RGBA(r.pick(pansies)).scaled(k), top = P(b.x + lean, b.y + h * 0.66), q = h * 0.26
            if leafy { for s: CGFloat in [-1, 1] { blade(ctx, b, P(b.x + s * h * 0.4, b.y + h * 0.34), h * 0.2, s < 0 ? green : deep) } }
            stem(ctx, b, top, w, green)
            for (dx, dy, m) in [(CGFloat(-0.5), CGFloat(0.5), CGFloat(0.82)), (0.5, 0.5, 0.74), (-0.66, -0.16, 1), (0.66, -0.16, 0.92), (0, -0.55, 1.1)] {
                fillCircle(ctx, P(top.x + dx * q, top.y + dy * q), q * 0.62, day(c.scaled(m)))
            }
            fillCircle(ctx, P(top.x, top.y - q * 0.12), q * 0.34, lit(0x2A1438, k))
            fillCircle(ctx, P(top.x, top.y - q * 0.02), q * 0.14, lit(0xF6CE3A, k))

        case .geranium:
            let c = RGBA(r.pick([0xE03040, 0xF06A8A, 0xF4F0EC])).scaled(k), top = P(b.x + lean, b.y + h * 0.84)
            stem(ctx, b, top, w * 0.9, green)
            if leafy { for (dx, dy) in [(CGFloat(-0.24), CGFloat(0.3)), (0.24, 0.24), (0.05, 0.42)] { fillCircle(ctx, P(b.x + dx * h, b.y + dy * h), h * 0.15, dx > 0.1 ? deep : green) } }
            for i in 0..<8 {
                let a = CGFloat(i) * 2.4, d = h * 0.13 * (CGFloat(i) / 8).squareRoot()
                blossom(ctx, P(top.x + cos(a) * d, top.y + sin(a) * d * 0.8), h * 0.075, petal: day(c.scaled(0.86 + 0.16 * sin(a))), heart: day(c.scaled(0.7)))
            }
        }
    }

    /// A full, many-petalled flower.
    static func ball(_ ctx: CGContext, _ c: CGPoint, _ q: CGFloat, _ color: RGBA) {
        for i in 0..<9 {
            let a = CGFloat(i) / 9 * 2 * .pi
            fillCircle(ctx, P(c.x + cos(a) * q * 0.62, c.y + sin(a) * q * 0.54), q * 0.44, day(color.scaled(0.84 + 0.14 * sin(a + 0.9))))
        }
        fillCircle(ctx, c, q * 0.66, day(color))
        for (i, t) in [CGFloat(0.5), 0.34, 0.2].enumerated() {
            ctx.addArc(center: P(c.x + (i == 1 ? 0.06 : -0.03) * q, c.y + 0.04 * q), radius: q * t, startAngle: CGFloat(i) * 2.1, endAngle: CGFloat(i) * 2.1 + 3.9, clockwise: false)
            ctx.setStrokeColor(day(color.scaled(0.72)).with(0.75).cg)
            ctx.setLineWidth(q * 0.09)
            ctx.strokePath()
        }
    }

    /// A tuft of grass, its blades fanning out from `b`.
    static func tuft(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA, blades n: Int = 4, rng r: inout RNG) {
        for i in 0..<n {
            let a = .pi / 2 + (CGFloat(i) + 0.5 - CGFloat(n) / 2) * 0.34 + r.range(-0.1, 0.1), l = h * r.range(0.6, 1)
            blade(ctx, P(b.x + (CGFloat(i) - CGFloat(n) / 2) * h * 0.07, b.y), P(b.x + cos(a) * l, b.y + sin(a) * l), h * 0.09, c.scaled(r.range(0.84, 1.14)), bend: (a < .pi / 2 ? 1 : -1) * h * 0.05)
        }
    }

    /// A bank of flowers of several kinds, the tall ones behind, filling `width` from `b` rightwards.
    static func bank(_ ctx: CGContext, _ b: CGPoint, width: CGFloat, height h: CGFloat, kinds: [Kind], gap: CGFloat = 0.26, rng r: inout RNG) {
        guard !kinds.isEmpty else { return }
        for row in 0..<3 {
            let tall = h * (1 - 0.2 * CGFloat(row)), step = max(1, h * gap)
            var x = b.x + r.range(0, step)
            while x < b.x + width {
                flower(ctx, r.pick(kinds), P(x, b.y - CGFloat(row) * h * 0.03), tall * r.range(0.84, 1.08), k: 0.84 + 0.08 * CGFloat(row), rng: &r)
                x += step * r.range(0.8, 1.25)
            }
        }
    }

    /// Ivy or creeping jenny, hanging down from `p`.
    static func trail(_ ctx: CGContext, _ p: CGPoint, _ length: CGFloat, _ c: RGBA, rng r: inout RNG) {
        let dx = r.range(-0.2, 0.2) * length, end = P(p.x + dx, p.y - length)
        stem(ctx, p, end, max(0.2, length * 0.03), c.scaled(0.8), bend: -dx * 0.6)
        let n = max(3, Int(length / 1.3))
        for i in 1...n {
            let t = CGFloat(i) / CGFloat(n), q = P(p.x + dx * t * t, p.y - length * t)
            fillCircle(ctx, P(q.x + (i % 2 == 0 ? 0.5 : -0.5), q.y), lerp(0.8, 0.45, t), c.scaled(r.range(0.85, 1.15)))
        }
    }
}

// MARK: - Trees

enum SpringTrees {

    /// A tree by what it does in spring. They all come into leaf in the end.
    enum Kind { case kanzan, yoshino, maple, chestnut }

    static func anyKind(_ r: inout RNG) -> Kind {
        let roll = r.unit()
        return roll < 0.4 ? .kanzan : (roll < 0.66 ? .yoshino : (roll < 0.88 ? .maple : .chestnut))
    }

    private struct Frame {
        var limbs: [(a: CGPoint, b: CGPoint, w: CGFloat, depth: Int)] = []
        var tips: [CGPoint] = []
        var twigs: [(CGPoint, CGPoint)] = []
        var crown = CGRect.null
    }

    /// Low and wide for a cherry, upright for a maple.
    private static func frame(base: CGPoint, k: CGFloat, spreading: Bool, rng r: inout RNG) -> Frame {
        var f = Frame()
        func grow(_ p: CGPoint, _ ang: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ depth: Int) {
            let q = P(p.x + cos(ang) * len, p.y + sin(ang) * len)
            f.limbs.append((p, q, wid, depth))
            if depth <= 3 { f.tips.append(q) }
            guard depth > 0 else { return }
            let fork = spreading && depth == 5
            for side in fork ? [-1, 0, 1] : [-1, 1] as [CGFloat] {
                var na = ang + (fork ? r.range(0.56, 0.84) : r.range(0.26, 0.56)) * side + r.range(-0.12, 0.12)
                na += (.pi / 2 - na) * (spreading ? 0.16 : 0.12)
                grow(q, na, len * (fork ? r.range(0.84, 1.02) : r.range(0.7, 0.84)), wid * (fork ? 0.6 : 0.68), depth - 1)
            }
        }
        grow(base, .pi / 2 + r.range(-0.07, 0.07), (spreading ? 47 : 62) * k, r.range(8, 10) * k, 5)
        for l in f.limbs where l.depth <= 1 {
            let along = atan2(l.b.y - l.a.y, l.b.x - l.a.x)
            for i in 0..<4 {
                let p = lerp(l.a, l.b, r.range(0.35, 1)), a = along + (i % 2 == 0 ? 1 : -1) * r.range(0.3, 0.8), len = r.range(6, 13) * k
                f.twigs.append((p, P(p.x + cos(a) * len, p.y + sin(a) * len)))
            }
        }
        for t in f.tips { f.crown = f.crown.union(CGRect(origin: t, size: .zero)) }
        return f
    }

    /// Petals lying on the grass round the foot of a tree, seen at a slant. `p` is the middle of the patch.
    static func carpet(at p: CGPoint, rx: CGFloat, ry: CGFloat, colors: [UInt32], amount: CGFloat, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let tints = colors.map { Light.daylit($0) }
        let bmp = makeBitmap(rx * 2, ry * 2, scale: scale, tone: Light.near) { ctx in
            for _ in 0..<Int(amount * rx * 2.4) {
                let a = r.range(0, 2 * .pi), d = r.unit().squareRoot()
                let c = P(rx + cos(a) * d * (rx - 2), ry + sin(a) * d * (ry - 1.4))
                SpringFlora.spot(ctx, c, r.range(0.6, 1.25), r.range(0.3, 0.6), r.range(-0.5, 0.5), r.pick(tints).with(r.range(0.6, 1)))
            }
        }
        return imageLayer(bmp, origin: P(p.x - rx, p.y - ry))
    }

    /// A street tree about 200 tall at `size` 1, as far on as the season is.
    static func tree(_ kind: Kind, at g: CGPoint, size: CGFloat = 1, carpeted: Bool = true, lanterns: Bool = false, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let cherry = kind == .kanzan || kind == .yoshino
        let k = size * r.range(0.9, 1.08)
        let W: CGFloat = 330 * k, H: CGFloat = 290 * k, base = P(W / 2, 3)
        let f = frame(base: base, k: k, spreading: cherry, rng: &r)
        let bloom: CGFloat = cherry ? SpringTime.blossom : 0, leaf = SpringTime.leaf
        let bud = 1 - smooth(18, 25, SpringTime.day)                        // buds are a deeper pink than the open flower

        // what colours the crown is made of: dark underneath, the body of it, and where the sun catches
        let pink: (shade: [UInt32], body: [UInt32], light: [UInt32]) = kind == .kanzan
            ? ([0xC8648E, 0xD478A0], [0xEE9CBE, 0xF4AECB, 0xE88CB2], [0xFCD2E2, 0xFFE2EC])
            : ([0xD09AB8, 0xDCAEC6], [0xF6D2E0, 0xFADDE8, 0xF2C6D8], [0xFFF2F6, 0xFFFAFB])
        let budded: [UInt32] = [0xC2406E, 0xD65C88, 0xB04A5E]
        let green: (shade: [UInt32], body: [UInt32], light: [UInt32])
        switch kind {
        case .kanzan, .yoshino: green = bloom > 0.05 ? ([0x7E9A58, 0x88A45C], [0x8EB45A, 0x9CBE62, 0xA88A5E], [0xB8D878, 0xC8E088])       // young leaves are paler, among the last of the blossom
                                                     : ([0x35683A, 0x3E7440], [0x5C9A4C, 0x6AA852, 0x548E48], [0x98CC68, 0xACD878])
        case .maple: green = SpringTime.day < 26 ? ([0x8A4A3A, 0x94563E], [0xC06A4A, 0xCC8450, 0xB85A48], [0xE0A85E, 0xD8B460])      // in flower: a haze of red and gold
                                                 : ([0x4A7E38, 0x54883C], [0x80B648, 0x8EC250, 0x74AA44], [0xBCE06C, 0xCCEA80])
        case .chestnut: green = ([0x2E6636, 0x36703A], [0x4E944A, 0x5AA24E, 0x468844], [0x88C460, 0x9AD06A])
        }
        func tint(_ set: KeyPath<(shade: [UInt32], body: [UInt32], light: [UInt32]), [UInt32]>) -> RGBA {
            if bloom > 0 && (bud > 0.5 || r.unit() < bloom / max(0.01, bloom + leaf * 0.9 * (1 - bloom))) {
                return bud > 0.5 ? RGBA(r.pick(budded)) : RGBA(r.pick(pink[keyPath: set]))
            }
            return RGBA(r.pick(green[keyPath: set]))
        }
        let full = min(1, max(bloom, kind == .maple ? max(0.3, leaf) : leaf * 0.97))
        let trunk = Light.daylit(cherry ? 0x5A4440 : 0x5C4C40), rough = Light.daylit(cherry ? 0x8C7068 : 0x8E7A66)
        let white = Light.daylit(0xF4F8FF)

        func clump(_ ctx: CGContext, _ set: KeyPath<(shade: [UInt32], body: [UInt32], light: [UInt32]), [UInt32]>, n: Int, spread: CGFloat, rad: ClosedRange<CGFloat>, shift: CGPoint, keep: CGFloat) {
            for t in f.tips {
                for _ in 0..<n where r.chance(keep) {
                    let c = P(t.x + (r.gauss() * spread + shift.x) * k, t.y + (r.gauss() * spread * 0.86 + shift.y) * k), rr = r.range(rad) * k
                    let sun = (c.y - f.crown.minY) / max(1, f.crown.height) * 0.7 + (f.crown.maxX - c.x) / max(1, f.crown.width) * 0.3
                    fillEllipse(ctx, R(c.x - rr, c.y - rr * 0.84, rr * 2, rr * 1.68), Light.daylit(tint(set).scaled(0.84 + 0.22 * sun)))
                }
            }
        }
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            if full > 0.5 { clump(ctx, \.shade, n: 6, spread: 8, rad: 5...9.5, shift: P(2.5, -3), keep: full)
                clump(ctx, \.shade, n: 7, spread: 11, rad: 1...2.6, shift: P(1.5, -3), keep: full) }
            ctx.setLineCap(.round)
            // it flares at the foot, so that it does not stand on the grass like a post
            if let first = f.limbs.first {
                let w = first.w, x = base.x
                ctx.beginPath()
                ctx.move(to: P(x - w * 1.15, 0))
                ctx.addQuadCurve(to: P(x - w * 0.48, 17 * k), control: P(x - w * 0.5, 3.5 * k))
                ctx.addLine(to: P(x + w * 0.5, 17 * k))
                ctx.addQuadCurve(to: P(x + w * 1.2, 0), control: P(x + w * 0.52, 3.5 * k))
                ctx.closePath()
                ctx.setFillColor(trunk.cg)
                ctx.fillPath()
            }
            if full < 0.95 { for l in f.twigs { strokeLine(ctx, [l.0, l.1], trunk, 0.6 * k) } }
            for l in f.limbs { strokeLine(ctx, [l.a, l.b], trunk, max(0.7, l.w)) }
            for l in f.limbs where l.depth >= 2 {
                strokeLine(ctx, [P(l.a.x - l.w * 0.26, l.a.y), P(l.b.x - l.w * 0.2, l.b.y)], rough.with(0.7), max(0.4, l.w * 0.24))
            }
            if let first = f.limbs.first, cherry {                          // the bands round a cherry's bark
                for i in 0..<7 {
                    let c = lerp(first.a, first.b, 0.16 + 0.11 * CGFloat(i)), o = (hash01(i, 5) - 0.5) * first.w * 0.5
                    strokeLine(ctx, [P(c.x + o - first.w * 0.18, c.y), P(c.x + o + first.w * 0.18, c.y + 0.3)], rough.with(0.8), 0.6 * k)
                }
            }
            if Env.snowy && full < 0.7 {
                for l in f.limbs where l.depth <= 4 && abs(l.b.x - l.a.x) > abs(l.b.y - l.a.y) * 0.5 {
                    let up = max(0.5, l.w * 0.42)
                    strokeLine(ctx, [P(l.a.x, l.a.y + up), P(l.b.x, l.b.y + up)], white.with(0.92), max(0.6, l.w * 0.5))
                }
            }
            ctx.setLineCap(.butt)
            if full > 0.5 {
                clump(ctx, \.body, n: 5, spread: 8.5, rad: 4...8.2, shift: P(-1, 1), keep: full)
                clump(ctx, \.light, n: 4, spread: 8.5, rad: 2...4.6, shift: P(-3, 4.5), keep: full * 0.85)
                clump(ctx, \.body, n: 7, spread: 12, rad: 0.9...2, shift: P(-1, 2), keep: full)
            } else {
                let n = Int(6 + 34 * full)
                clump(ctx, \.shade, n: n / 2, spread: 8, rad: 0.9...2.4, shift: P(1, -1), keep: min(1, full * 2))
                clump(ctx, \.body, n: n, spread: 8, rad: 0.8...2.2, shift: .zero, keep: min(1, full * 2.2))
                clump(ctx, \.light, n: n / 2, spread: 7, rad: 0.6...1.5, shift: P(-1, 1), keep: min(1, full * 2.2))
            }
            if bloom > 0.3 && bud < 0.5 {                                   // single flowers, where you can make them out
                let petal = kind == .kanzan ? [RGBA(0xFFDDE9), RGBA(0xFBC4D8), RGBA(0xF7B2CC)] : [RGBA(0xFFFFFF), RGBA(0xFFF0F5), RGBA(0xFCE0EA)]
                for t in f.tips {
                    for _ in 0..<5 where r.chance(bloom) {
                        let c = P(t.x + (r.gauss() * 11 - 1) * k, t.y + (r.gauss() * 9.5 + 2) * k)
                        SpringFlora.blossom(ctx, c, r.range(1.5, 2.5) * k, petal: Light.daylit(r.pick(petal)), heart: lit(0xD8487E), turn: r.range(0, 1.2))
                    }
                }
            }
            if kind == .chestnut && SpringTime.day > 40 && SpringTime.day < 74 {             // a horse chestnut lights its candles
                for (i, t) in f.tips.enumerated() where i % 3 != 2 && t.y > f.crown.midY - 20 * k {
                    for j in 0..<6 {
                        let u = CGFloat(j) / 5
                        fillCircle(ctx, P(t.x + (j % 2 == 0 ? 1 : -1) * 0.7 * (1 - u) * k, t.y + (4 + u * 9) * k), (1.9 - 1.2 * u) * k, lit(j % 2 == 0 ? 0xFBF4E6 : 0xF2DAD4))
                    }
                }
            }
            if Env.snowy && full >= 0.7 {                                   // an April dusting on top of everything
                for t in f.tips where t.y > f.crown.minY + f.crown.height * 0.3 {
                    for _ in 0..<2 {
                        let c = P(t.x + r.gauss() * 8 * k, t.y + (8 + r.gauss() * 3) * k), rr = r.range(2, 4.6) * k
                        fillEllipse(ctx, R(c.x - rr, c.y - rr * 0.4, rr * 2, rr * 0.9), white.with(0.9))
                    }
                }
            }
        }
        func lit(_ c: UInt32) -> RGBA { Light.daylit(c) }
        let origin = P(g.x - base.x, g.y - 6)
        var out: Placed = []
        if carpeted && cherry && SpringTime.petals > 0.1 {
            out.append((2, carpet(at: P(g.x - 6, g.y - 11), rx: 78 * k, ry: 7.5, colors: kind == .kanzan ? [0xF6B2CC, 0xFBD0E0, 0xEE9CBE] : [0xFBE4EC, 0xFFF4F8, 0xF4CCDC],
                                  amount: SpringTime.petals, scale: scale, rng: &r)))
        }
        out.append((0, imageLayer(bmp, origin: origin)))
        if lanterns { out += hung(in: f, origin: origin, k: k, scale: scale, rng: &r) }
        return out
    }

    /// Paper lanterns among the branches, for the big trees.
    private static func hung(in f: Frame, origin: CGPoint, k: CGFloat, scale: CGFloat, rng r: inout RNG) -> Placed {
        let colors: [UInt32] = SpringTime.nearlyCanadaDay ? [0xE8404E, 0xFBF4EA] : [0xF9A8C4, 0xFBF0D8, 0xBDE4B0, 0xF8D678]
        var out: Placed = [], xs: [CGFloat] = []
        let spots = f.limbs.filter { $0.depth == 2 || $0.depth == 1 }.map { $0.b }.sorted { $0.y + 34 * hash01(Int($0.x), 3) < $1.y + 34 * hash01(Int($1.x), 3) }
        for p in spots where xs.count < 7 && !xs.contains(where: { abs($0 - p.x) < 20 * k }) {
            xs.append(p.x)
            let c = RGBA(colors[xs.count % colors.count]), s = r.range(0.9, 1.15) * k
            let key = "spring-lantern-\(c.key)-\(Int(scale * 100))-\(Int(k * 20))"
            let paper = ArtCache.bitmap(key) {
                makeBitmap(20 * k, 34 * k, scale: scale, tone: Light.near) { ctx in
                    ctx.scaleBy(x: k, y: k)
                    strokeLine(ctx, [P(10, 34), P(10, 20)], RGBA(0x10101A), 0.5)
                    let body = R(3, 6, 14, 14), day = Light.daylit(c)
                    ctx.saveGState()
                    ctx.addEllipse(in: body)
                    ctx.clip()
                    let glow: [(CGFloat, RGBA)] = Light.lamp > 0.4 ? [(CGFloat(0), c.mix(.white, 0.55)), (1, c.scaled(0.86))] : [(CGFloat(0), day.scaled(1.16)), (1, day.scaled(0.8))]
                    ctx.drawRadialGradient(makeGradient(glow), startCenter: P(9, 14), startRadius: 0, endCenter: P(10, 13), endRadius: 8.4, options: [.drawsAfterEndLocation])
                    for i in 1..<5 { strokeLine(ctx, [P(3, 6 + CGFloat(i) * 2.8), P(17, 6 + CGFloat(i) * 2.8)], RGBA(0x40202A, 0.2), 0.3) }
                    ctx.restoreGState()
                    fillRect(ctx, R(7.4, 19.2, 5.2, 1.2), RGBA(0x30202A))
                    fillRect(ctx, R(7.4, 5.4, 5.2, 1.2), RGBA(0x30202A))
                    strokeLine(ctx, [P(10, 5.4), P(10, 1.4)], Light.daylit(0xD84A6A), 0.8)
                }
            }
            let l = imageLayer(paper, origin: .zero)
            l.anchorPoint = P(0.5, 1)
            l.position = P(origin.x + p.x, origin.y + p.y + 3 * k)
            QuackPose.loop(l, "transform.rotation.z", [-0.06 * s, 0.06 * s, -0.06 * s], period: CFTimeInterval(r.range(3, 4.6)), phase: r.unit())
            out.append((1, l))
            if Light.lamp > 0.4 {
                let halo = ArtCache.bitmap("spring-lanternglow-\(c.key)") {
                    makeBitmap(70, 70, scale: min(scale, 1.2)) { ctx in drawGlow(ctx, at: P(35, 35), radius: 35, color: c.mix(RGBA(0xFFD090), 0.5), alpha: 0.42) }
                }
                out.append((1, centeredImageLayer(halo, center: P(l.position.x, l.position.y - 21 * k))))
            }
        }
        return out
    }

    /// A weeping willow: the first green of the year, its fronds stirring.
    static func willow(at g: CGPoint, height: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let k = height / 200, W: CGFloat = 250 * k, H: CGFloat = 214 * k, base = P(W / 2, 3)
        let d = SpringTime.day
        let fronds: [UInt32] = d < 30 ? [0xC6C858, 0xB4BC4C, 0xD8D66C] : [0x8EBE50, 0x7CB04A, 0xA8D05E]
        let trunk = Light.daylit(0x6A5844), rough = Light.daylit(0x9C8664)
        // the limbs arch up and over, and everything hangs from them
        var arches: [[CGPoint]] = []
        for i in 0..<7 {
            let t = (CGFloat(i) - 3) / 3, reach = t * 96 * k + r.range(-6, 6) * k, peak = (176 - 46 * t * t + r.range(-8, 8)) * k
            let from = P(base.x + t * 5 * k, base.y + 70 * k)
            arches.append((0...10).map { j in
                let u = CGFloat(j) / 10
                return P(from.x + reach * u, from.y + (peak - from.y) * sin(u * .pi * 0.62) / sin(.pi * 0.5))
            })
        }
        func curtain(_ share: [Int], dim: CGFloat, n: Int) -> Bitmap {
            makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
                for i in share {
                    for _ in 0..<n {
                        let u = r.range(0.34, 1), at = arches[i][min(10, Int(u * 10))]
                        let p = P(at.x + r.range(-9, 9) * k, at.y + r.range(-3, 7) * k)
                        let drop = (p.y - base.y) * r.range(0.5, 0.86), side = (p.x - base.x) / (W / 2)
                        let c = Light.daylit(RGBA(r.pick(fronds)).scaled(dim * r.range(0.86, 1.1)))
                        let end = P(p.x + side * 10 * k + r.range(-3, 3) * k, p.y - drop)
                        SpringFlora.stem(ctx, p, end, 0.7 * k, c.scaled(0.8), bend: side * 9 * k)
                        let m = Int(drop / (3.4 * k))
                        for j in 0..<m {
                            let v = CGFloat(j) / CGFloat(max(1, m)), q = P(lerp(p.x, end.x, v) + side * 7 * k * sin(v * .pi) , p.y - drop * v)
                            let s: CGFloat = j % 2 == 0 ? 1 : -1
                            SpringFlora.blade(ctx, q, P(q.x + s * 2.3 * k, q.y - 4.4 * k), 1.5 * k, c)
                        }
                    }
                }
            }
        }
        let back = curtain([0, 1, 2, 3, 4, 5, 6], dim: 0.7, n: 9)
        let wood = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            ctx.setLineCap(.round)
            fillPoly(ctx, [P(base.x - 10 * k, 0), P(base.x + 11 * k, 0), P(base.x + 6.4 * k, 20 * k), P(base.x + 6 * k, 74 * k), P(base.x - 6 * k, 74 * k), P(base.x - 6.4 * k, 20 * k)], trunk)
            for i in 0..<6 {
                let x = base.x + (CGFloat(i) - 2.6) * 2 * k
                strokeLine(ctx, [P(x, 4 * k), P(x + r.range(-1, 1) * k, 70 * k)], rough.with(i < 3 ? 0.6 : 0.3), 0.8 * k)
            }
            for a in arches {
                for j in 0..<10 { strokeLine(ctx, [a[j], a[j + 1]], trunk, max(0.8, (5.2 - 0.46 * CGFloat(j)) * k)) }
            }
            ctx.setLineCap(.butt)
        }
        let origin = P(g.x - base.x, g.y - 5)
        var out: Placed = [(0, imageLayer(back, origin: origin)), (0, imageLayer(wood, origin: origin))]
        for (i, share) in [[0, 1, 2], [4, 5, 6], [2, 3, 4]].enumerated() {
            let l = imageLayer(curtain(share, dim: 0.94 + 0.06 * CGFloat(i), n: 10), origin: .zero)
            l.anchorPoint = P(0.5, 0.86)
            l.position = P(origin.x + W / 2, origin.y + H * 0.86)
            let sway = 0.012 + 0.03 * Env.weather.wind
            QuackPose.loop(l, "transform.rotation.z", [-sway, sway, -sway], period: CFTimeInterval(r.range(4.6, 6.4)), phase: CGFloat(i) * 0.3)
            out.append((0, l))
        }
        return out
    }

    /// A flowering shrub, up to about 60 tall: yellow forsythia, then lilac, then a bush of peonies or roses.
    static func shrub(at g: CGPoint, height h: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let d = SpringTime.day, W = h * 1.7, base = P(W / 2, 4)
        enum Sort { case forsythia, lilac, flowering }
        let sort: Sort = d < 34 ? .forsythia : (d < 68 ? .lilac : .flowering)
        let bmp = makeBitmap(W, h + 12, scale: scale, tone: Light.near) { ctx in
            func lit(_ c: UInt32, _ k: CGFloat = 1) -> RGBA { SpringFlora.lit(c, k) }
            SpringFlora.spot(ctx, P(base.x, 4), W * 0.36, 2.6, 0, RGBA(0x04081A, 0.28))
            switch sort {
            case .forsythia:                                                // wands of yellow, before there is a leaf on it
                for i in 0..<30 {
                    let t = (CGFloat(i % 15) + r.range(-0.4, 0.4) - 7) / 7, back = i < 15, len = h * r.range(0.72, 1) * (1 - 0.16 * t * t)
                    let end = P(base.x + t * h * 0.62, base.y + len * (1 - 0.18 * abs(t))), a = P(base.x + t * h * 0.1, base.y)
                    SpringFlora.stem(ctx, a, end, 0.7, lit(0x8A6A3A, back ? 0.7 : 1), bend: t * h * 0.16)
                    let n = Int(len / 1.9)
                    for j in 3..<max(4, n) {
                        let u = CGFloat(j) / CGFloat(n), q = P(lerp(a.x, end.x, u) + t * h * 0.1 * sin(u * .pi), lerp(a.y, end.y, u))
                        fillEllipse(ctx, R(q.x + r.range(-1.8, 1), q.y + r.range(-1.2, 0.6), r.range(1.5, 2.5), r.range(1.3, 2.1)), lit(r.pick([0xF4CC20, 0xFADC40, 0xE8B816]), back ? 0.78 : r.range(0.92, 1.05)))
                    }
                }
            case .lilac, .flowering:
                let greens: [UInt32] = [0x3E7C40, 0x4C8E48, 0x5A9E4E]
                for pass in 0..<3 {
                    for _ in 0..<Int(h * 0.9) {
                        let a = r.range(0.02, .pi - 0.02), q = r.unit().squareRoot(), c = P(base.x + cos(a) * q * h * 0.58, base.y + 3 + sin(a) * q * (h * 0.84))
                        let rr = h * (pass == 0 ? 0.13 : 0.06)
                        SpringFlora.spot(ctx, c, rr, rr * 0.7, r.range(-0.8, 0.8), lit(r.pick(greens), [0.66, 0.9, 1.08][pass] * (0.8 + 0.3 * sin(a))))
                    }
                }
                let heads = sort == .lilac ? 15 : 13
                for i in 0..<heads {
                    let a = .pi * (0.08 + 0.84 * (CGFloat(i) + 0.5) / CGFloat(heads)), q = i % 2 == 0 ? r.range(0.8, 0.96) : r.range(0.3, 0.66)
                    let c = P(base.x + cos(a) * q * h * 0.56, base.y + 3 + sin(a) * q * h * 0.82)
                    if sort == .lilac {                                     // each head a cone of little flowers, leaning outwards
                        let color = RGBA(r.pick([0xB08AD8, 0xC4A0E4, 0x9A72C8])), up = P(cos(a) * 0.5, 0.9)
                        for j in 0..<24 {
                            let u = r.unit(), wide = h * 0.075 * (1 - u * 0.8)
                            fillCircle(ctx, P(c.x + up.x * u * h * 0.2 + r.range(-1, 1) * wide, c.y + up.y * u * h * 0.2 + r.range(-0.5, 0.5) * wide), h * 0.017,
                                       Light.daylit(color.mix(.white, j % 4 == 0 ? 0.4 : r.range(0, 0.15))))
                        }
                    } else {
                        SpringFlora.ball(ctx, c, h * r.range(0.085, 0.11), RGBA(r.pick(SpringFlora.peonies + [0xD82A44])))
                    }
                }
            }
            if Env.snowy { drawSnow(ctx, along: (0...12).map { let a = .pi * (0.86 - 0.72 * CGFloat($0) / 12); return P(base.x + cos(a) * h * 0.52, base.y + 2 + sin(a) * h * 0.86) }, thick: 3.4, color: StreetArt.snowTop, seed: 31) }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - W / 2, g.y - 8)))]
    }
}
