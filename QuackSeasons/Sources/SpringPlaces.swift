import AppKit
import QuartzCore

/// Small things on the verge and in the park, and the blossom garden.
enum SpringPlaces {

    private static func lit(_ c: UInt32, _ k: CGFloat = 1) -> RGBA { SpringFlora.lit(c, k) }
    private static let C = SpringCritters.self

    /// A picture standing on `g`, drawn with its own foot at the origin. Things on the verge stand on the near side of the bank, so they go in front of it.
    private static func still(_ name: String?, at g: CGPoint, _ box: CGRect, _ scale: CGFloat, plane: Int = 2, _ draw: @escaping (CGContext) -> Void) -> Placed {
        func make() -> Bitmap {
            makeBitmap(box.width, box.height, scale: scale, tone: Light.near) { ctx in
                ctx.translateBy(x: -box.minX, y: -box.minY)
                draw(ctx)
            }
        }
        let bmp = name.map { ArtCache.bitmap("spring-still-\($0)-\(Int(scale * 100))", make) } ?? make()
        return [(plane, imageLayer(bmp, origin: P(g.x + box.minX, g.y + box.minY)))]
    }

    /// Something alive, which moves by itself. `reach` is how far it stretches to the right, so that it is not cleared away too soon.
    private static func live(_ l: CALayer, at p: CGPoint, flipped: Bool = false, reach: CGFloat = 40, plane: Int = 2) -> Placed {
        let h = plainLayer()
        h.bounds = R(0, 0, reach, 10)
        h.position = p
        if flipped { let m = plainLayer(); m.transform = CATransform3DMakeScale(-1, 1, 1); m.addSublayer(l); h.addSublayer(m) } else { h.addSublayer(l) }
        return [(plane, h)]
    }

    private static func shade(_ ctx: CGContext, _ c: CGPoint, _ rx: CGFloat) { fillEllipse(ctx, R(c.x - rx, c.y - rx * 0.13, rx * 2, rx * 0.26), RGBA(0x04081A, 0.26)) }

    /// The grass a thing stands in, over its foot.
    private static func nest(_ ctx: CGContext, from x0: CGFloat, to x1: CGFloat, y: CGFloat, h: CGFloat, rng r: inout RNG) {
        let g = SpringGround.look(lawn: false)
        for i in 0..<max(2, Int((x1 - x0) / 3.4)) { SpringFlora.tuft(ctx, P(x0 + CGFloat(i) * 3.4 + r.range(-1, 1), y + r.range(-1, 0.6)), h * r.range(0.6, 1.1), g.rim.mix(g.top, r.range(0.3, 0.9)), blades: 4, rng: &r) }
    }

    // MARK: On the verge

    enum Sort: CaseIterable { case robin, puddle, can, barrel, rabbit, bicycle, bed, shrub, squirrel, geese, library, pinwheels, raccoon }

    static func prop(at g: CGPoint, scale: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat) {
        var deck: [Sort] = [.barrel, .barrel, .bicycle, .bicycle, .bed, .shrub, .shrub, .library, .can, .pinwheels]
        if Env.isNight { deck += [.raccoon, .raccoon, .raccoon] } else {
            deck += [.robin, .robin, .rabbit, .squirrel, .squirrel]
            if !Env.snowy { deck.append(.puddle) }
            if SpringTime.day > 30 { deck += [.geese, .geese] }
        }
        deck.removeAll { lately.contains($0) }                              // never two alike in sight of each other
        let sort = r.pick(deck)
        lately = [lately[1], lately[2], sort]
        return prop(sort, at: g, scale: scale, rng: &r)
    }
    private static var lately: [Sort] = [.can, .can, .can]

    static func prop(_ sort: Sort, at g: CGPoint, scale s: CGFloat, rng r: inout RNG) -> (layers: Placed, advance: CGFloat) {
        let flip = r.chance(0.5), p = P(g.x, g.y - 6), phase = r.unit()
        switch sort {
        case .robin:
            let l = live(C.robin(r.chance(0.7) ? .tugging : .singing, size: 1.55, scale: s, phase: phase), at: p, flipped: flip)
            return (l, r.range(110, 170))
        case .rabbit: return (live(C.rabbit(size: 1.6, scale: s, phase: phase), at: p, flipped: flip), r.range(120, 180))
        case .squirrel:
            var out = live(C.squirrel(size: 1.6, scale: s, phase: phase), at: P(p.x, p.y), flipped: flip)
            var own = r.fork()                                              // beside the hole it has just dug
            out += still(nil, at: P(p.x + (flip ? 18 : -18), p.y), R(-10, -5, 20, 20), s) { ctx in
                fillEllipse(ctx, R(-7, -3, 14, 5), lit(0x5A3E28))
                fillEllipse(ctx, R(-5, -2, 10, 2.8), lit(0x2E1E14))
                for i in 0..<12 { fillCircle(ctx, P(-7 + 14 * hash01(i, 8), -3 + 4 * hash01(i, 9)), 0.9, lit(i % 2 == 0 ? 0x7A5638 : 0x4A321E)) }
                SpringFlora.flower(ctx, .tulip, P(7, 0), 13, rng: &own)
            }
            return (out, r.range(120, 180))
        case .geese:
            var out: Placed = []
            out += live(C.goose(size: 1.4, scale: s, phase: phase), at: p, flipped: flip, reach: 90)
            for i in 0..<3 { out += live(C.chick(.gosling, size: 1.5, scale: s, walking: false, phase: phase + CGFloat(i) * 0.3), at: P(p.x + (flip ? -1 : 1) * (44 + CGFloat(i) * 13), p.y - 2 - CGFloat(i % 2) * 3), flipped: i == 1) }
            return (out, r.range(150, 210))
        case .puddle:
            var out = still("puddle", at: p, R(-34, -8, 68, 16), s) { ctx in
                let pool = QuackArt.smooth([P(-31, 0), P(-20, 3.8), P(-4, 3.2), P(12, 4.6), P(29, 1.4), P(24, -3.4), P(6, -5), P(-16, -4.6)])
                ctx.addPath(pool)
                ctx.setStrokeColor(lit(0x6A5A3E).cg)
                ctx.setLineWidth(1.8)
                ctx.strokePath()
                ctx.saveGState()
                ctx.addPath(pool)
                ctx.clip()
                vGradient(ctx, R(-32, -5, 64, 10), [(0, lit(0x5A90B8)), (0.6, lit(0x8EBCDA)), (1, lit(0xC8E2F0))])
                for (x, y, w) in [(CGFloat(-20), CGFloat(1.6), CGFloat(9)), (14, -2, 11), (-4, -3, 7)] { fillRound(ctx, R(x, y, w, 0.5), 0.25, lit(0xF0F8FC).with(0.8)) }
                ctx.restoreGState()
            }
            out += live(C.robin(.bathing, size: 1.5, scale: s, phase: phase), at: P(p.x - 2, p.y - 1), flipped: flip)
            let drops = plainLayer()                                        // what it flings about
            for i in 0..<9 {
                let d = C.part("drop", R(-1, -1, 2, 2), s) { fillCircle($0, .zero, 0.75, RGBA(0xE6F4FC)) }.layer(at: P(0, 5))
                let a = .pi * (0.16 + 0.085 * CGFloat(i)), ph = phase + CGFloat(i % 3) * 0.03
                QuackPose.loop(d, "transform.translation.x", [0, cos(a) * 17, cos(a) * 25, cos(a) * 25, cos(a) * 25, cos(a) * 25, cos(a) * 25], period: 3.6, phase: ph, ease: false)
                QuackPose.loop(d, "transform.translation.y", [0, sin(a) * 21, -5, -5, -5, -5, -5], period: 3.6, phase: ph)
                QuackPose.loop(d, "opacity", [0, 1, 0, 0, 0, 0, 0], period: 3.6, phase: ph, ease: false)
                drops.addSublayer(d)
            }
            out += live(drops, at: P(p.x - 2, p.y))
            return (out, r.range(130, 190))
        case .can:
            var own = r.fork()
            let c = r.pick([RGBA(0x4E9A78), RGBA(0xD84A50), RGBA(0xB8C6CC), RGBA(0xF0C038)])
            var out = still(nil, at: p, R(-34, -6, 68, 38), s) { ctx in
                shade(ctx, P(0, 0), 26)
                SpringDecor.pot(ctx, P(-21, 0), height: 27, rng: &own)
                SpringDecor.pot(ctx, P(21, -1), height: 21, rng: &own)
            }
            out.append((2, C.part("can-\(Int(c.r * 255))-\(Int(c.g * 255))", R(-14, -2, 30, 28), s) { ctx in
                QuackArt.outline(ctx, [CGPath(rect: R(-10, 0, 18.6, 14), transform: nil)], width: 0.5)
                SpringDecor.can(ctx, .zero, 24, c)
            }.layer(at: P(p.x - 1, p.y - 2))))
            return (out, r.range(120, 180))
        case .barrel:
            var own = r.fork()
            let out = still(nil, at: p, R(-28, -5, 56, 62), s) { ctx in
                shade(ctx, P(0, 0.4), 22)
                let tall = SpringTime.stage != .buds
                SpringFlora.bank(ctx, P(-16, 17), width: 32, height: tall ? 19 : 14, kinds: SpringFlora.bedding.filter { $0 != .crocus && $0 != .pansy }, gap: 0.18, rng: &own)
                SpringFlora.bank(ctx, P(-17, 16), width: 34, height: 9, kinds: [.pansy], gap: 0.3, rng: &own)
                let tub = QuackArt.smooth([P(-18, 18), P(-19.4, 9), P(-16, 0), P(16, 0), P(19.4, 9), P(18, 18)])
                ctx.saveGState()
                ctx.addPath(tub)
                ctx.clip()
                hGradient(ctx, R(-20, 0, 40, 19), [(0, lit(0xA8764A)), (0.35, lit(0x9A683E)), (1, lit(0x5E3C22))])
                for i in 0..<8 { strokeLine(ctx, [P(-17 + CGFloat(i) * 4.9, 0), P(-18.4 + CGFloat(i) * 5.2, 19)], lit(0x4A2E1A).with(0.7), 0.5) }
                for y: CGFloat in [3.4, 12.6] { fillRect(ctx, R(-20, y, 40, 2), lit(0x5A5E68)); fillRect(ctx, R(-20, y + 1.4, 40, 0.5), lit(0x9AA0AC)) }
                ctx.restoreGState()
                for i in 0..<5 { SpringFlora.trail(ctx, P(-15 + CGFloat(i) * 7.4, 17.4), own.range(5, 12), lit(i % 2 == 0 ? 0x7AB456 : 0x5A9A48), rng: &own) }
                drawSnow(ctx, along: [P(-18, 19), P(18, 19)], thick: 2.6, color: StreetArt.snowTop, seed: 4)
                nest(ctx, from: -22, to: 22, y: -2, h: 6, rng: &own)
            }
            return (out, r.range(120, 180))
        case .bicycle:                                                      // locked to one of the city's rings
            var out = still("ring", at: P(p.x - 6, p.y), R(-8, -2, 16, 50), s) { ctx in
                strokeLine(ctx, [P(0, -1), P(0, 44)], lit(0x3A3E48), 2.4)
                strokeLine(ctx, [P(-0.5, -1), P(-0.5, 44)], lit(0x8A909C), 0.7)
                fillCircle(ctx, P(0, 44.6), 1.5, lit(0x5A5E68))
                ctx.setStrokeColor(lit(0x3A3E48).cg)
                ctx.setLineWidth(1.8)
                ctx.strokeEllipse(in: R(-6, 22, 12, 12))
            }
            let b = SpringPeople.bicycle(color: r.pick([0x5AA6BC, 0xD85062, 0xF0C242, 0x7AB46A, 0xEFA0B8]), going: nil, scale: s * 1.45)
            b.transform = CATransform3DRotate(CATransform3DMakeScale(1.45, 1.45, 1), 0.045, 0, 0, 1)
            out += live(b, at: P(p.x, p.y - 1.4), flipped: flip, reach: 44)
            return (out, r.range(140, 200))
        case .bed: return (gardenBed(at: p, scale: s, rng: &r), r.range(150, 200))
        case .shrub: return (SpringTrees.shrub(at: g, height: r.range(38, 50), scale: s, rng: &r), r.range(120, 180))
        case .library: return (library(at: p, scale: s, rng: &r), r.range(120, 180))
        case .pinwheels: return (pinwheels(at: p, scale: s, rng: &r), r.range(120, 180))
        case .raccoon: return (greenBin(at: p, scale: s, flipped: flip, phase: phase), r.range(140, 200))
        }
    }

    /// One of the plots people grow vegetables in, with a slate to say what ought to be coming up.
    private static func gardenBed(at p: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var own = r.fork()
        let t = smooth(8, 78, SpringTime.day), word = r.pick(["PEAS", "KALE", "BEANS", "CARROTS", "GARLIC"])
        return still(nil, at: p, R(-44, -6, 88, 66), scale) { ctx in
            shade(ctx, P(0, 0), 42)
            // canes for the beans, and what has got up them so far
            for i in 0..<3 {
                let x = -30 + CGFloat(i) * 13, top = P(-17, 54)
                strokeLine(ctx, [P(x, 9), P(top.x + (x + 17) * -0.1, top.y)], lit(0xC8A468), 1)
                let n = Int(lerp(2, 15, t))
                for j in 0..<n {
                    let v = CGFloat(j) / 15, q = P(lerp(x, top.x, v), lerp(11, top.y, v)), side: CGFloat = j % 2 == 0 ? 1 : -1
                    SpringFlora.blade(ctx, q, P(q.x + side * 4.4, q.y + 2.4), 2.8, lit(j % 3 == 0 ? 0x7ABC56 : 0x5AA248))
                    if t > 0.7 && j % 4 == 1 { fillCircle(ctx, P(q.x - side * 1.6, q.y + 1), 1, lit(0xE8483C)) }
                }
            }
            strokeLine(ctx, [P(-20, 52), P(-14, 52)], lit(0x8A6A42), 1.4)
            // lettuces along the front
            for i in 0..<5 {
                let c = P(3 + CGFloat(i) * 7.6, 9.6), q = lerp(1.6, 4.4, t) * own.range(0.9, 1.1), red = i % 2 == 1
                for j in 0..<7 {
                    let a = .pi * (0.06 + 0.88 * CGFloat(j) / 6)
                    SpringFlora.blade(ctx, c, P(c.x + cos(a) * q * 1.25, c.y + sin(a) * q * 1.5), q * 0.95, lit(red ? (j % 2 == 0 ? 0x8A3A58 : 0xA85070) : (j % 2 == 0 ? 0x6AB84E : 0x8ACC62)))
                }
            }
            let box = R(-40, 0, 80, 10)
            vGradient(ctx, box, [(0, lit(0x7A5230)), (1, lit(0xB0804E))])
            fillRect(ctx, R(-40, 4.8, 80, 0.5), lit(0x5A3A20))
            for x: CGFloat in [-40, -1, 37] { fillRect(ctx, R(x, -1, 3, 11.6), lit(0x8E6238)); fillRect(ctx, R(x + 2.2, -1, 0.8, 11.6), lit(0x5E3E22)) }
            fillRect(ctx, R(-40, 9.3, 80, 0.8), lit(0xD0A06A))
            // the slate
            strokeLine(ctx, [P(32, 6), P(32, 20)], lit(0xA88252), 1.3)
            fillRound(ctx, R(21.6, 18, 20.8, 9.6), 0.8, lit(0xB88A56))
            fillRect(ctx, R(22.8, 19.2, 18.4, 7.2), lit(0x2E3A38))
            drawLabel(ctx, word, font: fittedFont("ChalkboardSE-Bold", word, maxWidth: 16.4, maxSize: 5.6), center: P(32, 22.8), color: lit(0xF8F6EE))
            drawSnow(ctx, along: [P(-40, 10), P(40, 10)], thick: 2.4, color: StreetArt.snowTop, seed: 14)
            nest(ctx, from: -42, to: 42, y: -2.6, h: 6, rng: &own)
        }
    }

    /// Take a book, leave a book: a little house on a post.
    private static func library(at p: CGPoint, scale: CGFloat, rng r: inout RNG) -> Placed {
        var own = r.fork()
        let paint = lit(r.pick([0x3E8A9A, 0xD8604A, 0xF0C650, 0x6A9A5A])), roof = lit(0x6A4A34)
        return still(nil, at: p, R(-24, -5, 48, 76), scale) { ctx in
            shade(ctx, P(0, 0.4), 14)
            fillRect(ctx, R(-2, -1, 4, 31), lit(0xC8A070))
            fillRect(ctx, R(0.8, -1, 1.2, 31), lit(0x8A6844))
            let b = R(-16, 29, 32, 24)
            fillRect(ctx, b, paint)
            fillRect(ctx, R(b.maxX - 4, b.minY, 4, b.height), paint.scaled(0.78))
            fillRect(ctx, R(b.minX - 1.4, b.minY - 1.4, b.width + 2.8, 2), paint.scaled(0.7))
            let glass = R(-12, 32.4, 22, 17)
            fillRect(ctx, glass.insetBy(dx: -1.2, dy: -1.2), lit(0xF8F4EA))
            fillRect(ctx, glass, lit(0x5A4232))
            for shelf in [glass.minY, glass.minY + 8.8] {
                var x = glass.minX + 0.6
                while x < glass.maxX - 2 {
                    let w = own.range(1.3, 2.4)
                    fillRect(ctx, R(x, shelf + 0.5, w, own.range(5, 7)), lit(own.pick([0xE85A4A, 0xF2C840, 0x4A8AC8, 0x6AB06A, 0xF4EEDC, 0xA86AB8])))
                    x += w + 0.2
                }
                fillRect(ctx, R(glass.minX, shelf, glass.width, 0.6), lit(0xC8A070))
            }
            fillPoly(ctx, [P(glass.minX + 3, glass.minY), P(glass.minX + 8, glass.minY), P(glass.minX + 16, glass.maxY), P(glass.minX + 11, glass.maxY)], RGBA(0xFFFFFF, 0.14))
            fillPoly(ctx, [P(-20, 52), P(20, 52), P(0, 68)], roof)
            fillPoly(ctx, [P(-20, 52), P(-17, 52), P(0, 65.6), P(17, 52), P(20, 52), P(0, 68)], roof.scaled(1.3))
            SpringFlora.blossom(ctx, P(0, 57), 2.8, petal: lit(0xFBE4EC), heart: lit(0xF2C038), turn: 0.3)
            drawSnow(ctx, along: [P(-20, 52.6), P(0, 68), P(20, 52.6)], thick: 3, color: StreetArt.snowTop, seed: 44)
            for s: CGFloat in [-1, 1] { SpringFlora.flower(ctx, own.pick(SpringFlora.bedding), P(s * 7, -1), 13, rng: &own) }
            nest(ctx, from: -12, to: 12, y: -2, h: 7, rng: &own)
        }
    }

    /// Three toy windmills stuck in the grass, going round as fast as the wind will take them.
    private static func pinwheels(at p: CGPoint, scale s: CGFloat, rng r: inout RNG) -> Placed {
        var out: Placed = []
        let sets: [[UInt32]] = SpringTime.nearlyCanadaDay ? [[0xE02836, 0xFBF8F4]] : [[0xE8404E, 0xF8D040], [0x3A9AD8, 0xF8F4EC], [0xF48AB0, 0xA87AD0], [0x5AB468, 0xF8E060]]
        for i in 0..<3 {
            let h = [CGFloat(28), 38, 24][i], x = CGFloat(i - 1) * 15, k = i % sets.count, pair = sets[k].map { RGBA($0) }
            out += still("stick-\(Int(h))", at: P(p.x + x, p.y), R(-4, -3, 8, h + 4), s) { ctx in
                strokeLine(ctx, [P(0, -2), P(0, h)], lit(0xE8D8B4), 0.9)
                for side: CGFloat in [-1, 1] { SpringFlora.blade(ctx, P(0, -2), P(side * 2.4, 5), 1, lit(0x5A9E46)) }
            }
            let w = C.part("pinwheel-\(SpringTime.nearlyCanadaDay)-\(k)", R(-9, -9, 18, 18), s) { SpringDecor.pinwheel($0, .zero, 8, pair, turn: 0) }.layer(at: P(p.x + x, p.y + h))
            QuackPose.loop(w, "transform.rotation.z", [0, 2 * .pi], period: CFTimeInterval(r.range(1.5, 2.6) / (0.7 + 1.4 * Env.weather.wind)), phase: r.unit(), ease: false)
            out.append((2, w))
        }
        return out
    }

    /// Kerbside organics, as the city calls it. Somebody has worked out the latch.
    private static func greenBin(at p: CGPoint, scale s: CGFloat, flipped: Bool, phase: CGFloat) -> Placed {
        let all = plainLayer()
        let inside = C.part("binraccoon", R(-13, -4, 26, 24), s) { ctx in
            let fur = RGBA(0x9A98A0), dark = RGBA(0x62606A), black = RGBA(0x26242C)
            let head = QuackArt.smooth([P(-10.6, 7), P(-8, 13.6), P(0, 15.6), P(8, 13.6), P(10.6, 7), P(5, 1.6), P(0, 0.4), P(-5, 1.6)])
            let ears = [QuackArt.ellipse(P(-7.4, 14.4), 2.7, 3), QuackArt.ellipse(P(7.4, 14.4), 2.7, 3)]
            QuackArt.outline(ctx, [head] + ears, width: 0.55)
            for e in ears { C.fill(ctx, e, dark) }
            C.coat(ctx, [head], box: R(-10, 0, 20, 16), top: fur.scaled(1.1), bottom: dark, edge: 0) {
                C.fill(ctx, QuackArt.smooth([P(-10, 9), P(-4, 11.6), P(0, 9.6), P(4, 11.6), P(10, 9), P(7, 3.6), P(0, 1), P(-7, 3.6)]), RGBA(0xF4F2EE))
                for m: CGFloat in [-1, 1] { C.fill(ctx, QuackArt.smooth([P(m * 1.4, 7.6), P(m * 4.4, 10), P(m * 9.6, 7.4), P(m * 7.4, 4.2), P(m * 3, 5)]), black) }
                fillRect(ctx, R(-0.9, 9, 1.8, 7), dark)
            }
            for m: CGFloat in [-1, 1] {
                fillCircle(ctx, P(m * 4.7, 7.2), 1.25, RGBA(0xFFF2B0))
                fillCircle(ctx, P(m * 4.7 + 0.2, 7.1), 0.72, RGBA(0x0B0C14))
            }
            fillEllipse(ctx, R(-1.4, 2.6, 2.8, 2), black)
            for m: CGFloat in [-1, 1] { C.coat(ctx, [QuackArt.ellipse(P(m * 7.6, 0), 2.3, 1.7)], box: R(m * 7.6 - 2, -2, 5, 4), top: dark, bottom: black, edge: 0.4) }
        }.layer(at: P(0, 32))
        let peep: [CGFloat] = [-15, -15, 0, 0, 1, 0, 0, -9, 0, 0, -15, -15]
        QuackPose.loop(inside, "transform.translation.y", peep, period: 9, phase: phase)
        let lid = plainLayer()
        lid.position = P(-13, 33)
        lid.addSublayer(C.part("binlid", R(-2, -2, 32, 10), s) { ctx in
            let l = QuackArt.smooth([P(-0.6, 0), P(1, 3.6), P(13, 5.4), P(25, 3.6), P(27.4, 0)])
            C.coat(ctx, [l], box: R(0, 0, 27, 5), top: RGBA(0x4E9A5C), bottom: RGBA(0x2E6E40), edge: 0.5)
        }.layer(at: .zero))
        QuackPose.loop(lid, "transform.rotation.z", peep.map { 0.1 + ($0 + 15) / 16 * 1.5 }, period: 9, phase: phase)
        lid.transform = CATransform3DMakeRotation(0.1, 0, 0, 1)
        all.addSublayer(lid)
        all.addSublayer(inside)
        all.addSublayer(C.part("bin", R(-20, -2, 40, 38), s) { ctx in
            fillEllipse(ctx, R(-18, -1.6, 36, 4), RGBA(0x04081A, 0.4))
            let b = QuackArt.smooth([P(-13, 33), P(-10.6, 2), P(-9, 0.6), P(9, 0.6), P(10.6, 2), P(13, 33), P(0, 33.6)])
            C.coat(ctx, [b], box: R(-13, 0, 26, 34), top: RGBA(0x4A9458), bottom: RGBA(0x2A6A3C), edge: 0.55) {
                for x: CGFloat in [-5, 0, 5] { strokeLine(ctx, [P(x * 1.4, 32), P(x * 1.1, 4)], RGBA(0x245E34, 0.6), 0.6) }
                fillRect(ctx, R(-14, 29.6, 28, 1.4), RGBA(0x6AB478))
            }

            for (x, c) in [(CGFloat(-15.4), UInt32(0xF2D04A)), (16, 0xE8E4D8)] { fillEllipse(ctx, R(x - 2.6, -0.6, 5.2, 2), RGBA(c)) }
        }.layer(at: .zero))
        all.transform = CATransform3DMakeScale(1.15, 1.15, 1)
        return live(all, at: p, flipped: flipped)
    }

    // MARK: In the park

    static func parkPiece(at g: CGPoint, scale s: CGFloat, rng r: inout RNG) -> Placed {
        let p = P(g.x, g.y - 1), flip = r.chance(0.5), phase = r.unit()
        var own = r.fork()
        switch r.int(0, Env.isNight ? 3 : 7) {
        case 0: return SpringTrees.shrub(at: g, height: r.range(28, 40), scale: s, rng: &r)
        case 1, 2:                                                          // a round bed
            return still(nil, at: p, R(-32, -4, 64, 30), s, plane: 0) { ctx in
                fillEllipse(ctx, R(-29, -3, 58, 9), lit(0x5E4230))
                for i in 0..<26 { fillEllipse(ctx, R(-30 + CGFloat(i) * 2.3 - 1.4, 0.6 - 3.6 * (1 - pow((CGFloat(i) - 12.5) / 12.5, 2)).squareRoot() - 0.9, 2.8, 2), lit(i % 2 == 0 ? 0xC8C2B6 : 0xA8A298)) }
                let kind = own.pick(SpringFlora.bedding)
                SpringFlora.bank(ctx, P(-24, 2.6), width: 48, height: 17, kinds: [kind], gap: 0.17, rng: &own)
                SpringFlora.bank(ctx, P(-26, 0), width: 52, height: 7.5, kinds: [SpringTime.stage == .buds ? .crocus : .pansy], gap: 0.34, rng: &own)
            }
        case 3:                                                             // a wheelbarrow, full
            return still(nil, at: p, R(-24, -4, 50, 38), s, plane: 0) { ctx in
                if flip { ctx.scaleBy(x: -1, y: 1) }
                shade(ctx, P(0, 0), 19)
                SpringFlora.bank(ctx, P(-11, 13), width: 24, height: 17, kinds: SpringFlora.bedding.filter { $0 != .crocus }, gap: 0.18, rng: &own)
                for (a, b) in [(P(-20, 12), P(12, 5)), (P(-9, 9), P(-11, 0)), (P(-5, 8), P(-4, 0))] { strokeLine(ctx, [a, b], lit(0x8A5A34), 1.4) }
                fillPoly(ctx, [P(-14, 15), P(16, 16), P(10, 6.4), P(-9, 6.4)], lit(0x4E9A8A))
                fillPoly(ctx, [P(8, 15.8), P(16, 16), P(10, 6.4), P(6, 6.4)], lit(0x357266))
                fillRect(ctx, R(-14.6, 14.6, 31, 1.2), lit(0x7ABCAE))
                fillCircle(ctx, P(14, 4.4), 4.6, lit(0x22242C))
                fillCircle(ctx, P(14, 4.4), 2.6, lit(0xC8C4BC))
                fillCircle(ctx, P(14, 4.4), 0.8, lit(0x3A3C44))
                drawSnow(ctx, along: [P(-14, 16), P(16, 17)], thick: 2, color: StreetArt.snowTop, seed: 8)
            }
        case 4, 5:                                                          // a bird bath, occupied
            var out = still("birdbath", at: p, R(-18, -3, 36, 36), s, plane: 0) { ctx in
                shade(ctx, P(0, 0), 11)
                let stone = lit(0xC8C2B8), dark = lit(0x8E8880)
                fillPoly(ctx, [P(-7, 0), P(7, 0), P(5, 3.4), P(-5, 3.4)], stone)
                fillPoly(ctx, [P(-2.6, 3.4), P(2.6, 3.4), P(1.9, 20), P(-1.9, 20)], stone)
                fillRect(ctx, R(0.4, 3.4, 1.9, 17), dark)
                ctx.addPath(QuackArt.smooth([P(-15, 26), P(-9, 21), P(0, 19.4), P(9, 21), P(15, 26)]))
                ctx.setFillColor(stone.cg)
                ctx.fillPath()
                fillEllipse(ctx, R(-15, 24, 30, 4.4), stone.scaled(1.12))
                fillEllipse(ctx, R(-13, 24.6, 26, 3.1), lit(Env.snowy ? 0xEAF2FA : 0x86BEDC))
                SpringFlora.trail(ctx, P(-2, 18), 14, lit(0x5A9A48), rng: &own)
            }
            out += live(C.robin(Env.snowy ? .sitting : .bathing, size: 0.95, scale: s, phase: phase), at: P(p.x, p.y + 26), flipped: flip, plane: 1)
            return out
        default: return live(C.rabbit(size: 1, scale: s, phase: phase), at: p, flipped: flip, plane: 1)
        }
    }
}
