import AppKit
import QuartzCore
import CoreText

/// What Quack goes as. He has made most of it himself, out of a sheet, a curtain and a good deal of felt,
/// and his bill sticks out of every one of them.
enum HalloweenCostumes {

    typealias Art = HalloweenArt

    /// One is picked when the saver starts, and he keeps it on until it stops.
    static let all: [[Wear]] = [ghost, vampire, witch, pumpkin, raccoon]
    static let choice: Int = {
        if let n = ProcessInfo.processInfo.environment["QUACK_COSTUME"].flatMap({ Int($0) }) { return abs(n) % all.count }     // testing: ask for one
        return Int.random(in: 0..<all.count)
    }()
    static var todays: [Wear] { all[choice] }

    private static func felt(_ ctx: CGContext, _ paths: [CGPath], _ top: RGBA, _ bottom: RGBA, seed: UInt64, outline: CGFloat = 0.62, extra: (() -> Void)? = nil) {
        var box = CGRect.null
        for p in paths { box = box.union(p.boundingBox) }
        QuackArt.outline(ctx, paths, width: outline)
        QuackArt.cloth(ctx, paths, box: box, top: top, bottom: bottom, seed: seed, extra: extra)
    }

    /// His own head, a little larger, for hoods.
    private static func headShape(_ v: QuackView, _ k: CGFloat = 1.045) -> CGPath {
        let base = v == .side ? QuackArt.headSideShape : QuackArt.headFrontShape, b = base.boundingBox
        var t = CGAffineTransform(translationX: b.midX, y: b.midY).scaledBy(x: k, y: k).translatedBy(x: -b.midX, y: -b.midY)
        return base.copy(using: &t) ?? base
    }

    private static let bodyBox = R(-22, -1, 44, 42), headBox = R(-24, -12, 48, 36)

    // MARK: - A ghost

    /// His mother's second-best sheet.
    static let ghost = [
        Wear("halloween-ghost-body", .body) { v, s in
            QuackArt.part(bodyBox, scale: s) { ctx in
                let side = v == .side
                let hem: [CGPoint] = side ? [P(13.6, 6), P(10.6, 3.4), P(7, 5.6), P(3, 2.6), P(-1.6, 5), P(-6, 2.4), P(-10, 4.8), P(-15.6, 2.8)]
                                          : [P(17, 5), P(13, 2.6), P(8.6, 5.2), P(4, 2.4), P(-0.6, 4.8), P(-5.4, 2.2), P(-10, 5), P(-14, 2.6), P(-17.4, 5.4)]
                let up: [CGPoint] = side ? [P(-14.6, 14), P(-9, 25), P(-2, 30), P(6, 29), P(11.6, 20)] : [P(-15.4, 16), P(-9.6, 26), P(0, 30), P(9.6, 26), P(15.2, 16)]
                let sheet = Art.curve(hem + up)
                felt(ctx, [sheet], RGBA(0xFFFFFF), RGBA(0xC4CCE8), seed: 501) {
                    let fold = RGBA(0x7A86B4, 0.6)
                    for (a, b) in side ? [(P(-7, 24), P(-10.4, 4)), (P(-1, 20), P(-2, 4)), (P(7, 20), P(9, 4))] : [(P(-8, 24), P(-12.4, 4)), (P(-3, 17), P(-4.4, 3.4)), (P(5, 17), P(6.6, 4)), (P(9, 23), P(13.4, 4))] {
                        QuackArt.crease(ctx, [a, P((a.x + b.x) / 2 + 0.7, (a.y + b.y) / 2), b], fold, 0.6)
                    }
                    if v != .back {                                     // a patch, with good big stitches
                        let p = side ? P(5.6, 10) : P(8.4, 9.6)
                        ctx.saveGState()
                        ctx.translateBy(x: p.x, y: p.y)
                        ctx.rotate(by: 0.2)
                        fillRect(ctx, R(-2.3, -2.1, 4.6, 4.2), RGBA(0xF2A24A))
                        for k in 0..<4 { let y = -1.7 + CGFloat(k) * 1.1; for q: CGFloat in [-1, 1] { strokeLine(ctx, [P(q * 1.8, y), P(q * 2.9, y)], QuackArt.ink.with(0.8), 0.32) } }
                        ctx.restoreGState()
                    }
                }
            }
        },
        Wear("halloween-ghost-hood", .hood) { v, s in
            QuackArt.part(headBox, scale: s) { ctx in
                let head = headShape(v, 1.07)
                let point = v == .side ? Art.curve([P(-9, 4), P(-8, 9), P(-3.4, 13.4), P(0.4, 12), P(5, 9.4), P(2, 4)]) : Art.curve([P(-10, 8), P(-5.4, 13.6), P(-0.8, 16.6), P(3, 13.4), P(8, 9), P(0, 5)])
                felt(ctx, [point, head], RGBA(0xFFFFFF), RGBA(0xD2D8F0), seed: 502) {
                    let fold = RGBA(0x7A86B4, 0.6)
                    QuackArt.crease(ctx, v == .side ? [P(-2, 12), P(-4.6, 6), P(-5.4, 0)] : [P(-0.6, 15), P(-2.6, 10), P(-9.6, 4)], fold, 0.55)
                    QuackArt.crease(ctx, v == .side ? [P(0, 11), P(1.4, 7), P(1, 2)] : [P(0.4, 15), P(3.6, 10.4), P(11, 6)], fold, 0.5)
                }
                guard v != .back else { return }
                // he cut the holes himself, by guesswork
                for (c, rx, ry, rot) in v == .side ? [(P(6.5, 5.2), CGFloat(2.9), CGFloat(3.3), CGFloat(-0.15))] : [(P(-7.2, 6.2), 3.2, 3.5, 0.2), (P(6.9, 5.4), 2.9, 3.1, -0.3)] {
                    Art.fill(ctx, QuackArt.ellipse(c, rx + 0.5, ry + 0.5, rot: rot), RGBA(0x9AA4C8))
                    Art.fill(ctx, QuackArt.ellipse(c, rx, ry, rot: rot), RGBA(0x5B6178))
                    QuackArt.eye(ctx, P(c.x, c.y + 0.1), 1.5, 1.95, rot: 0)
                }
            }
        },
    ]

    // MARK: - A vampire

    static let vampire = [
        Wear("halloween-vampire-cape", .body) { v, s in
            QuackArt.part(bodyBox, scale: s) { ctx in
                let black = RGBA(0x2E2440), deep = RGBA(0x130E20), red = RGBA(0xD8263A), wine = RGBA(0x7A1024)
                switch v {
                case .front:
                    for k: CGFloat in [-1, 1] {
                        let collar = Art.curve([P(k * 5, 24), P(k * 10, 27), P(k * 17.6, 39.4), P(k * 17, 29), P(k * 13, 21)])
                        felt(ctx, [collar], red, wine, seed: 511)
                        let side = Art.curve([P(k * 7, 27), P(k * 13, 23), P(k * 17.6, 12), P(k * 19, 2.4), P(k * 15, 3.8), P(k * 12.6, 2), P(k * 11, 9), P(k * 8.4, 18)])
                        felt(ctx, [side], black, deep, seed: 512) { QuackArt.crease(ctx, [P(k * 11, 23), P(k * 14, 13), P(k * 15, 4)], RGBA(0x6A5A8C, 0.6), 0.5) }
                        let lining = Art.curve([P(k * 7, 26), P(k * 9.6, 18), P(k * 12, 9), P(k * 13, 2.8), P(k * 11, 4.6), P(k * 9, 10), P(k * 6.6, 19)])
                        felt(ctx, [lining], red, wine, seed: 513, outline: 0.4)
                    }
                    // a white front, and a medal from somewhere
                    let bib = Art.curve([P(-4.6, 24), P(-5, 16), P(0, 9.4), P(5, 16), P(4.6, 24)])
                    felt(ctx, [bib], RGBA(0xFFFFFF), RGBA(0xD4D8EC), seed: 514, outline: 0.4)
                    strokeLine(ctx, [P(-4, 15), P(0, 9), P(4, 15)], red, 0.9)
                    QuackArt.outline(ctx, [QuackArt.ellipse(P(0, 7.6), 2, 2)], width: 0.4)
                    fillCircle(ctx, P(0, 7.6), 2, RGBA(0xF2C84A))
                    fillCircle(ctx, P(0, 7.6), 1, red)
                case .back:
                    for k: CGFloat in [-1, 1] { felt(ctx, [Art.curve([P(k * 3, 25), P(k * 10, 28), P(k * 17.6, 39.4), P(k * 17, 29), P(k * 13, 21)])], black, deep, seed: 515) }
                    let cape = Art.curve([P(-8, 29), P(-14, 20), P(-18, 8), P(-19, 2), P(-14, 4), P(-9.4, 1.6), P(-4.6, 4), P(0, 1.4), P(4.8, 4), P(9.6, 1.6), P(14, 4), P(19, 2), P(18, 8), P(14, 20), P(8, 29)])
                    felt(ctx, [cape], black, deep, seed: 516) {
                        for x: CGFloat in [-9, -3.4, 3.4, 9] { QuackArt.crease(ctx, [P(x * 0.6, 26), P(x * 1.1, 14), P(x * 1.4, 4)], RGBA(0x6A5A8C, 0.6), 0.5) }
                        Art.fill(ctx, Art.bat(P(0, 15), 5.4), red)
                    }
                case .side:
                    felt(ctx, [Art.curve([P(-3, 24), P(-8, 31), P(-10, 39), P(-1, 33), P(4, 27)])], red, wine, seed: 517)
                    let cape = Art.curve([P(4, 28.6), P(-3, 30), P(-11, 24), P(-17, 14), P(-21, 4.4), P(-16.6, 5.6), P(-13, 2.4), P(-8.6, 4.6), P(-4, 2), P(-1, 10), P(0.6, 20)])
                    felt(ctx, [cape], black, deep, seed: 518) {
                        QuackArt.crease(ctx, [P(-5, 27), P(-11, 16), P(-14.6, 5)], RGBA(0x6A5A8C, 0.6), 0.5)
                        QuackArt.crease(ctx, [P(-1, 24), P(-5, 14), P(-7, 5)], RGBA(0x6A5A8C, 0.6), 0.5)
                    }
                    strokeLine(ctx, [P(0.9, 20), P(-0.6, 9), P(-3.8, 2.4)], red, 0.9)
                    fillCircle(ctx, P(5.4, 25), 1.4, RGBA(0xF2C84A))
                }
            }
        },
        Wear("halloween-vampire-hair", .hood) { v, s in
            QuackArt.part(headBox, scale: s) { ctx in
                let hair: CGPath
                switch v {                                              // a widow's peak, and plenty of butter
                case .front: hair = Art.curve([P(-13.6, 4.6), P(-13.2, 8), P(-9, 12.2), P(-3, 13.4), P(3, 12.4), P(9, 10.4), P(13.6, 7.2), P(15.2, 3.8), P(11.4, 7), P(6, 9.4), P(1.6, 9.2), P(-0.4, 6.2), P(-2.6, 9.6), P(-7, 10), P(-11, 7.6)])
                case .back: hair = Art.curve([P(-13.8, 2.6), P(-13, 8), P(-9, 12.2), P(-3, 13.4), P(3, 12.4), P(9, 10.4), P(13.6, 7.2), P(15.6, 2.6), P(12, 1), P(7, 2.4), P(1, 0), P(-5, 2), P(-10, 0.6)])
                case .side: hair = Art.curve([P(-11.4, -1), P(-11.2, 3.6), P(-7, 8.2), P(-0.8, 10.6), P(5.8, 10.2), P(9.2, 8.2), P(6.4, 8.2), P(3.6, 6), P(0.6, 7), P(-2.6, 4.4), P(-5.4, 0.6), P(-8, -1.8)])
                }
                felt(ctx, [hair], RGBA(0x352A4C), RGBA(0x110C1C), seed: 519, outline: 0.5) {
                    for k in 0..<4 {
                        let x = CGFloat(k) * 4.6 - 8
                        QuackArt.crease(ctx, v == .side ? [P(5 - CGFloat(k) * 2.4, 9), P(-1 - CGFloat(k) * 2, 7.6 - CGFloat(k)), P(-7 - CGFloat(k), 3 - CGFloat(k))] : [P(x, 9), P(x + 0.8, 11), P(x + 2.4, 13)], RGBA(0x9A8AC0, 0.6), 0.4)
                    }
                }
                guard v != .back else { return }
                for (a, b) in v == .side ? [(P(4.4, 8.4), P(8.8, 7.4))] : [(P(-9.8, 10), P(-5, 8.2)), (P(9.6, 8.6), P(5, 7.6))] { strokeLine(ctx, [a, b], RGBA(0x130E20), 1) }        // one does one's best to look severe
            }
        },
        Wear("halloween-vampire-fangs", .eyes) { v, s in
            guard v != .back else { return nil }
            return QuackArt.part(R(-12, -14, 34, 20), scale: s) { ctx in
                let at: [CGPoint] = v == .side ? [P(15.4, -4.2), P(12.4, -3)] : [P(-3.4, -6.8), P(5.2, -6.8)]
                for p in at {
                    let t = CGMutablePath()
                    t.addLines(between: [P(p.x - 0.95, p.y), P(p.x + 0.95, p.y), P(p.x + (v == .side ? -0.3 : 0), p.y - 3)])
                    t.closeSubpath()
                    QuackArt.outline(ctx, [t], width: 0.35)
                    Art.fill(ctx, t, .white)
                }
            }
        },
    ]

    // MARK: - A witch

    static let witch = [
        Wear("halloween-witch-robe", .body) { v, s in
            QuackArt.part(bodyBox, scale: s) { ctx in
                let side = v == .side, top = RGBA(0x8A4AD0), low = RGBA(0x4A2290)
                let hem: [CGPoint] = side ? [P(13, 4), P(10, 6), P(7, 3), P(3, 6), P(-1, 2.8), P(-5, 6), P(-9, 3), P(-12, 6), P(-15, 3)]
                                          : [P(16.4, 3.4), P(12.4, 6), P(8.4, 3), P(4.2, 6), P(0, 2.8), P(-4.2, 6), P(-8.4, 3), P(-12.4, 6), P(-16.4, 3.4)]
                let robe = CGMutablePath()
                robe.move(to: hem[0])
                for p in hem.dropFirst() { robe.addLine(to: p) }
                if side {
                    robe.addQuadCurve(to: P(-8.6, 26), control: P(-14.6, 18))
                    robe.addQuadCurve(to: P(8, 27), control: P(0, 31))
                    robe.addQuadCurve(to: hem[0], control: P(13.4, 17))
                } else {
                    robe.addQuadCurve(to: P(-8, 27), control: P(-16, 18))
                    robe.addQuadCurve(to: P(8, 27), control: P(0, 31))
                    robe.addQuadCurve(to: hem[0], control: P(16, 18))
                }
                robe.closeSubpath()
                felt(ctx, [robe], top, low, seed: 521) {
                    for (x, y, k) in [(CGFloat(-9), CGFloat(8.6), CGFloat(1.3)), (-3, 15.6, 0.9), (4, 9, 1.1), (9.6, 7.4, 1.2), (-8, 20, 0.9), (8, 19, 1), (-11.6, 14.4, 0.7)] { fillPoly(ctx, starPoints(P(x, y), k, k * 0.45), RGBA(0xFFE07A)) }
                    fillRect(ctx, R(-18, 11.6, 36, 2.6), RGBA(0x6ACB3E))
                    fillRect(ctx, R(-18, 11.6, 36, 0.5), RGBA(0x2E6A1E, 0.7))
                }
                if v != .back {
                    let c = side ? P(8, 12.9) : P(0, 12.9)
                    ctx.setStrokeColor(QuackArt.ink.cg)
                    ctx.setLineWidth(1.7)
                    ctx.stroke(R(c.x - 1.9, c.y - 1.7, 3.8, 3.4))
                    ctx.setStrokeColor(RGBA(0xF2C84A).cg)
                    ctx.setLineWidth(0.9)
                    ctx.stroke(R(c.x - 1.9, c.y - 1.7, 3.8, 3.4))
                }
            }
        },
        Wear("halloween-witch-hair", .hood) { v, s in
            QuackArt.part(headBox, scale: s) { ctx in
                let a = RGBA(0xFF9A3A), b = RGBA(0xD0581A)
                func lock(_ pts: [CGPoint], _ seed: UInt64) { felt(ctx, [Art.curve(pts)], a, b, seed: seed, outline: 0.5) }
                switch v {
                case .front:
                    lock([P(-11, 10), P(-15, 6), P(-15.6, 0), P(-17.6, -6), P(-13.6, -5), P(-11.6, -8), P(-11.4, -1), P(-10.4, 5), P(-7, 10)], 522)
                    lock([P(11, 9), P(16, 5), P(17.2, -1), P(19.6, -6.4), P(15.4, -5.6), P(13.4, -8.6), P(13, -1), P(11.6, 4), P(7, 9.6)], 523)
                    lock([P(-9, 11), P(-5, 8.8), P(-1.6, 10), P(2, 8.4), P(6, 9.6), P(9, 9.4), P(0, 13)], 524)
                case .back:
                    lock([P(-12, 9), P(-15.4, 2), P(-16.4, -7), P(-11, -5), P(-7, -9), P(-2, -5.6), P(3, -9.4), P(7.6, -5.8), P(13, -8.6), P(17.4, -5), P(17, 2), P(12, 9), P(0, 13)], 525)
                case .side:
                    lock([P(-1, 10), P(-8, 8), P(-12, 2), P(-14.4, -7), P(-10, -6), P(-7, -9), P(-4.4, -4.4), P(-1.8, -6.4), P(-1.4, 1), P(1.4, 6), P(5, 9)], 526)
                }
            }
        },
        Wear("halloween-witch-hat", .hat) { _, s in
            QuackArt.part(R(-19, -5, 40, 27), scale: s) { ctx in
                Art.hat(ctx, P(0.6, -0.6), w: 30, RGBA(0x4A3270), band: RGBA(0x6ACB3E), outline: 0.62, bend: -1)
                Art.spider(ctx, P(-9.4, 4.6), 1.3, RGBA(0x130E20), eyes: false)
                QuackArt.crease(ctx, [P(-5.4, 4), P(-5, 10), P(-5.8, 16)], RGBA(0xB09AE0, 0.5), 0.7)
            }
        },
    ]

    // MARK: - A pumpkin

    static let pumpkin = [
        Wear("halloween-pumpkin-suit", .body) { v, s in
            QuackArt.part(R(-22, -1, 44, 34), scale: s) { ctx in
                let side = v == .side, c = side ? P(-0.6, 14.6) : P(0, 14.4), w: CGFloat = side ? 31 : 37, h: CGFloat = 23.4
                let lobes: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [(-0.325, 0.175, 0.84, 0.94), (0.325, 0.175, 0.84, 0.74), (-0.165, 0.185, 0.95, 1.06), (0.165, 0.185, 0.95, 0.86), (0, 0.165, 1, 1)]
                let ps = lobes.map { CGPath(ellipseIn: R(c.x + ($0.0 - $0.1) * w, c.y - h / 2 * $0.2, $0.1 * 2 * w, h * $0.2), transform: nil) }
                QuackArt.outline(ctx, ps)
                for (i, p) in ps.enumerated() {
                    let k = lobes[i].3
                    QuackArt.cloth(ctx, [p], box: p.boundingBox, top: RGBA(0xFFA23A).scaled(k).with(1), bottom: RGBA(0xD85E10).scaled(k).with(1), seed: 531 + UInt64(i))
                    Art.stroke(ctx, p, RGBA(0x8A3A08, 0.5), 0.45)
                }
                guard v != .back else { return }
                let f = side ? P(3.4, 5) : P(0, 4.4), fw: CGFloat = side ? 20 : 25
                let holes = Art.face(7, f, w: fw)
                Art.stroke(ctx, holes, RGBA(0x6A2A08), 0.9)
                Art.fill(ctx, holes, RGBA(0x2E1408))
            }
        },
        Wear("halloween-pumpkin-collar", .neck) { v, s in
            QuackArt.part(R(-16, -9, 32, 15), scale: s) { ctx in
                let n = v == .side ? 4 : 6, half: CGFloat = v == .side ? 8.6 : 12
                for i in 0..<n {
                    let t = n > 1 ? CGFloat(i) / CGFloat(n - 1) * 2 - 1 : 0, x = t * half
                    felt(ctx, [Art.curve([P(x - 3, 1.4), P(x - 2.6, -2.4), P(x + t * 2, -6.6 + abs(t) * 1.6), P(x + 2.6, -2.4), P(x + 3, 1.4)])], RGBA(0x74B83E), RGBA(0x3E7A26), seed: 536 + UInt64(i), outline: 0.45)
                }
            }
        },
        Wear("halloween-pumpkin-stalk", .hat) { _, s in
            QuackArt.part(R(-14, -5, 28, 20), scale: s) { ctx in
                let cap = Art.curve([P(-9.4, -2.4), P(-8, 1.4), P(-3, 3.2), P(3, 3), P(8, 1), P(9.6, -2.6), P(6, -1.2), P(3.6, -3.6), P(0.4, -1.2), P(-3, -3.6), P(-5.8, -1.2)])
                let stalk = Art.curve([P(-2, 2), P(-1.6, 7), P(1.6, 11.6), P(5, 11.2), P(4.6, 9), P(2.2, 6.6), P(2, 2)])
                felt(ctx, [stalk, cap], RGBA(0x7CBE42), RGBA(0x3E7A26), seed: 545)
                let curl = Art.curve([P(-2, 3), P(-5.6, 5.6), P(-8.4, 4), P(-9.6, 7), P(-7.6, 8.4), P(-7, 6.6)], closed: false)
                Art.stroke(ctx, curl, QuackArt.ink, 1.5)
                Art.stroke(ctx, curl, RGBA(0x74B83E), 0.8)
            }
        },
    ]

    // MARK: - A raccoon

    /// In this city, practically a uniform.
    static let raccoon = [
        Wear("halloween-raccoon-suit", .body) { v, s in
            QuackArt.part(R(-32, -1, 64, 36), scale: s) { ctx in
                let fur = RGBA(0x8A8494), low = RGBA(0x4E4A5C), pale = RGBA(0xF0ECEC), dark = RGBA(0x2C2838)
                func tail(_ pts: [CGPoint], _ seed: UInt64) {
                    let n = pts.count
                    for i in 0..<n {                                    // overlapping tufts make the rings
                        let p = pts[i], k: CGFloat = [3.2, 4.2, 4.8, 5, 4.6, 3.4][min(i, 5)]
                        QuackArt.outline(ctx, [QuackArt.ellipse(p, k, k)])
                    }
                    for i in (0..<n).reversed() {
                        let p = pts[i], k: CGFloat = [3.2, 4.2, 4.8, 5, 4.6, 3.4][min(i, 5)], e = QuackArt.ellipse(p, k, k)
                        QuackArt.cloth(ctx, [e], box: e.boundingBox, top: i % 2 == 0 ? fur : dark.scaled(1.25), bottom: i % 2 == 0 ? low : dark, seed: seed + UInt64(i))
                    }
                }
                switch v {
                case .front:
                    tail([P(12, 7), P(16, 6.4), P(20, 7.6), P(23, 11), P(24, 15.4), P(23, 19.4)], 551)
                    felt(ctx, QuackArt.bodyShapes, fur, low, seed: 552) {
                        Art.fill(ctx, QuackArt.ellipse(P(0, 12), 8.4, 8.8), pale)
                        QuackArt.crease(ctx, [P(0, 21), P(0, 3)], RGBA(0x6A6478), 0.5)
                        for y: CGFloat in [7, 11, 15, 19] { fillCircle(ctx, P(0, y), 0.75, RGBA(0xF2C84A)) }
                    }
                case .back:
                    felt(ctx, QuackArt.bodyShapes, fur, low, seed: 553)
                    tail([P(0, 8), P(4, 7), P(9, 7.6), P(14, 9.6), P(18, 13), P(20, 17.4)], 554)
                case .side:
                    tail([P(-11, 8), P(-15, 7.4), P(-19.4, 8.4), P(-23.4, 11), P(-26, 15), P(-26.6, 19.4)], 555)
                    let b = Art.curve([P(-12.6, 8), P(-13.4, 14), P(-10, 22), P(-4, 28), P(4, 29), P(9.6, 24), P(12.6, 15), P(11, 6.4), P(4, 3), P(-6, 3)])
                    felt(ctx, [b], fur, low, seed: 556) { Art.fill(ctx, QuackArt.ellipse(P(10.4, 12), 5.6, 9), pale) }
                }
            }
        },
        Wear("halloween-raccoon-hood", .hood) { v, s in
            QuackArt.part(headBox, scale: s) { ctx in
                let fur = RGBA(0x9A94A4), low = RGBA(0x6A6476), pale = RGBA(0xF4F0F0), dark = RGBA(0x2A2636)
                let head = headShape(v)
                func ear(_ c: CGPoint, _ k: CGFloat, _ a: CGFloat) {
                    ctx.saveGState()
                    ctx.translateBy(x: c.x, y: c.y)
                    ctx.rotate(by: a)
                    felt(ctx, [Art.curve([P(-3.6, -2), P(-3.4, 2.4), P(0, 5.8), P(3.4, 2.4), P(3.6, -2)])], low, dark, seed: 561)
                    if v != .back { Art.fill(ctx, Art.curve([P(-1.9, -1), P(-1.7, 1.8), P(0, 3.6), P(1.7, 1.8), P(1.9, -1)]), pale) }
                    ctx.restoreGState()
                }
                if v == .side { ear(P(-2.4, 9.4), 1, 0.24) } else { ear(P(-8.6, 11), 1, 0.34); ear(P(8.8, 9.4), 1, -0.46) }
                felt(ctx, [head], fur, low, seed: 562) {
                    guard v != .back else { QuackArt.crease(ctx, [P(0, 13), P(0.6, 5), P(0, -2)], low, 0.5); return }
                    if v == .side {
                        Art.fill(ctx, Art.curve([P(12, 7.6), P(6, 9.4), P(1, 7), P(-2.6, 2), P(-4, -2), P(3, -4), P(12, -1)]), pale)
                        Art.fill(ctx, Art.curve([P(12.6, 6.6), P(6.6, 8.2), P(2.4, 6), P(-0.8, 1), P(3, 0.4), P(8, 2.6), P(12.6, 3.4)]), dark)
                    } else {
                        for k: CGFloat in [-1, 1] {
                            let c = k < 0 ? P(-7.4, 5.6) : P(7.2, 4.8)
                            Art.fill(ctx, QuackArt.ellipse(P(c.x + k * 0.6, c.y + 0.7), 6.4, 4.9, rot: -k * 0.44), pale)
                            Art.fill(ctx, QuackArt.ellipse(P(c.x + k * 0.5, c.y), 5.4, 3.7, rot: -k * 0.44), dark)
                        }
                        Art.fill(ctx, Art.curve([P(-1.6, 12), P(-0.2, 13), P(1.4, 12), P(1.2, 4), P(-1, 4)]), dark.mix(fur, 0.35))
                    }
                }
                guard v != .back else { return }
                for c in v == .side ? [P(6.5, 5.2)] : [P(-7.2, 6.1), P(6.9, 5.3)] {                                   // his own eyes, shining out of the mask
                    Art.fill(ctx, QuackArt.ellipse(c, 2.1, 2.5), .white)
                    QuackArt.eye(ctx, c, 1.35, 1.75, rot: 0)
                }
            }
        },
    ]

    // MARK: - From the costume shop

    /// A dinosaur: the good one, with a zip.
    /// It goes on over whatever he was, so it has to clear the hat, the collar and the fangs away first.
    static let dinosaur = [
        Wear("halloween-no-hat", .hat) { _, _ in nil }, Wear("halloween-no-collar", .neck) { _, _ in nil }, Wear("halloween-no-fangs", .eyes) { _, _ in nil },
        Wear("halloween-dino-suit", .body) { v, s in
            QuackArt.part(R(-32, -1, 64, 38), scale: s) { ctx in
                let g = RGBA(0x6ACB52), low = RGBA(0x2E8A3E), belly = RGBA(0xFFEE9A), spike = RGBA(0xFF9A3A)
                func fin(_ c: CGPoint, _ a: CGFloat, _ k: CGFloat = 1) {
                    ctx.saveGState()
                    ctx.translateBy(x: c.x, y: c.y)
                    ctx.rotate(by: a)
                    felt(ctx, [Art.curve([P(-2.4 * k, -1), P(-1.2 * k, 2 * k), P(0, 4.4 * k), P(1.4 * k, 2 * k), P(2.4 * k, -1)])], spike, RGBA(0xD86A1A), seed: 571, outline: 0.5)
                    ctx.restoreGState()
                }
                switch v {
                case .front:
                    felt(ctx, [Art.curve([P(10, 3.6), P(18, 3), P(25, 8), P(27.6, 14), P(21, 11.6), P(13, 12)])], g, low, seed: 572)
                    felt(ctx, QuackArt.bodyShapes, g, low, seed: 573) {
                        Art.fill(ctx, QuackArt.ellipse(P(0, 12), 8.6, 9.6), belly)
                        for k in 0..<5 { QuackArt.crease(ctx, [P(-8, 5.4 + CGFloat(k) * 3.2), P(0, 4.6 + CGFloat(k) * 3.2), P(8, 5.4 + CGFloat(k) * 3.2)], RGBA(0xD8A84A), 0.5) }
                    }
                case .back:
                    felt(ctx, QuackArt.bodyShapes, g, low, seed: 574)
                    felt(ctx, [Art.curve([P(-5, 9), P(-4.6, 3.4), P(4, 1.4), P(14, 2), P(23, 6.6), P(14, 7.6), P(6, 10)])], g, low, seed: 575)
                    for (p, k) in [(P(0.4, 22), CGFloat(1.1)), (P(0.2, 16), 1.2), (P(0.6, 10), 1.1), (P(7, 7.6), 0.9), (P(13, 7), 0.7)] { fin(p, 0, k) }
                case .side:
                    for (p, a) in [(P(-12.4, 18.6), CGFloat(1.0)), (P(-13.8, 12), 1.1), (P(-8, 24.6), 0.8), (P(-19, 9), 0.5), (P(-24.6, 9.4), 0.5)] { fin(p, a) }
                    felt(ctx, [Art.curve([P(-9, 15), P(-15, 9), P(-22, 8.6), P(-30, 12), P(-25, 4.6), P(-15, 1.8), P(-5, 3)])], g, low, seed: 576)
                    let b = Art.curve([P(-12.6, 8), P(-13.4, 14), P(-10, 22), P(-4, 28), P(4, 29), P(9.6, 24), P(12.6, 15), P(11, 6.4), P(4, 3), P(-6, 3)])
                    felt(ctx, [b], g, low, seed: 577) {
                        Art.fill(ctx, QuackArt.ellipse(P(10.6, 12), 5.8, 9.4), belly)
                        for (x, y, k) in [(CGFloat(-7), CGFloat(18), CGFloat(1.5)), (-9, 11, 1.2), (-3, 7.4, 1.4)] { fillCircle(ctx, P(x, y), k, low) }
                    }
                }
            }
        },
        Wear("halloween-dino-hood", .hood) { v, s in
            QuackArt.part(headBox, scale: s) { ctx in
                let g = RGBA(0x6ACB52), low = RGBA(0x3A9A46), spike = RGBA(0xFF9A3A)
                let fins: [(CGPoint, CGFloat)] = v == .side ? [(P(-9.6, 5), 1.0), (P(-5, 9), 0.5), (P(0.6, 10.8), 0.1)] : [(P(-6, 11.6), 0.3), (P(0, 12.6), 0), (P(6, 10.6), -0.3)]
                for (c, a) in fins {
                    ctx.saveGState()
                    ctx.translateBy(x: c.x, y: c.y)
                    ctx.rotate(by: a)
                    felt(ctx, [Art.curve([P(-2.6, -2), P(-1.3, 2.4), P(0, 5), P(1.5, 2.4), P(2.6, -2)])], spike, RGBA(0xD86A1A), seed: 581, outline: 0.5)
                    ctx.restoreGState()
                }
                felt(ctx, [headShape(v)], g, low, seed: 582) {
                    for (x, y, k) in v == .side ? [(CGFloat(-6), CGFloat(2), CGFloat(1.4)), (-3, 6.4, 1.1)] : [(-11, 3, 1.3), (11.6, 2, 1.4), (-2, 10, 1), (2.6, 8.6, 0.8)] { fillCircle(ctx, P(x, y), k, low.scaled(0.85).with(1)) }
                }
                guard v != .back else { return }
                for (c, k) in v == .side ? [(P(3.6, 10.4), CGFloat(1))] : [(P(-7.4, 11.4), 1), (P(7.6, 9.8), 1)] {     // the dinosaur's eyes, on top
                    QuackArt.outline(ctx, [QuackArt.ellipse(c, 2.9 * k, 3 * k)], width: 0.5)
                    fillCircle(ctx, c, 2.9 * k, .white)
                    fillCircle(ctx, P(c.x + 0.6, c.y - 0.2), 1.3 * k, QuackArt.ink)
                }
                for (c, rot) in v == .side ? [(P(6.5, 5), CGFloat(0))] : [(P(-7.2, 5.4), 0.1), (P(6.9, 4.7), -0.2)] {         // and his own, looking out
                    Art.fill(ctx, QuackArt.ellipse(c, 2.7, 2.8, rot: rot), RGBA(0xB6BED2))
                    QuackArt.eye(ctx, c, 1.4, 1.8, rot: rot)
                }
            }
        },
    ]
}

// MARK: - Things to carry

extension Carry {

    /// The pail every child in the city carries. `full` when somebody has been generous.
    private static func halloweenPail(_ full: Bool) -> Carry {
        Carry("halloween-pail-\(full)") { _, s in
            QuackArt.part(R(-9, -15, 18, 24), scale: s) { ctx in
                let grip = CGMutablePath()
                grip.addArc(center: P(0, -5), radius: 5.2, startAngle: 0.1, endAngle: .pi - 0.1, clockwise: false)
                HalloweenArt.stroke(ctx, grip, QuackArt.ink, 1.7)
                HalloweenArt.stroke(ctx, grip, RGBA(0x3A3048), 0.8)
                if full {
                    for (i, p) in [P(-3.8, -3.6), P(3.9, -3.4), P(0, -2.4), P(-2, -0.6), P(2.2, -0.2)].enumerated() {
                        QuackArt.outline(ctx, [QuackArt.ellipse(p, 1.7, 1.7)], width: 0.35)
                        HalloweenArt.sweet(ctx, p, 1.9, HalloweenArt.sugar[i], rot: CGFloat(i) * 0.9)
                    }
                    HalloweenArt.lollipop(ctx, P(0.6, -4), 9, HalloweenArt.sugar[3], lean: 2.4)
                }
                let pail = HalloweenArt.curve([P(-5.9, -4.6), P(-5.8, -9.6), P(-4, -13.6), P(0, -14.2), P(4, -13.6), P(5.8, -9.6), P(5.9, -4.6), P(0, -4)])
                QuackArt.outline(ctx, [pail], width: 0.5)
                HalloweenArt.shade(ctx, pail, RGBA(0xD45A0E), RGBA(0xFF9A30))
                HalloweenArt.fill(ctx, QuackArt.ellipse(P(0, -4.5), 5.6, 1.1), RGBA(0x8A3408))
                if full { HalloweenArt.sweet(ctx, P(-1.4, -4), 1.6, HalloweenArt.sugar[2], rot: 0.3) }
                HalloweenArt.fill(ctx, HalloweenArt.face(0, P(0, -14), w: 11), RGBA(0x24101C))
            }
        }
    }
    static let halloweenPail = halloweenPail(false)
    static let halloweenHaul = halloweenPail(true)

    static let halloweenApple = Carry("halloween-apple") { v, s in
        QuackArt.part(R(-6, -12, 12, 27), scale: s) { ctx in
            if v == .side { ctx.translateBy(x: 1, y: -7) }              // below his bill, or there would be no seeing either
            strokeLine(ctx, [P(0, -4), P(0, 6)], QuackArt.ink, 1.9)
            strokeLine(ctx, [P(0, -4), P(0, 6)], RGBA(0xF0DCB0), 1)
            let a = HalloweenArt.curve([P(0, 3.4), P(-3.8, 4.4), P(-4.9, 8.4), P(-2.6, 12), P(0, 11.2), P(2.6, 12), P(4.9, 8.4), P(3.8, 4.4)])
            QuackArt.outline(ctx, [a], width: 0.5)
            HalloweenArt.shade(ctx, a, RGBA(0x8E0E1E), RGBA(0xF03A44))
            QuackArt.crease(ctx, [P(-3.3, 7.4), P(-2.9, 9.4), P(-1.7, 10.5)], RGBA(0xFFFFFF, 0.85), 0.9)
        }
    }

    static let halloweenPotion = Carry("halloween-potion") { _, s in
        QuackArt.part(R(-7, -9, 14, 22), scale: s) { ctx in
            let b = HalloweenArt.curve([P(-1.5, 6), P(-1.7, 2.6), P(-5, -0.6), P(-5.2, -4.6), P(0, -7.2), P(5.2, -4.6), P(5, -0.6), P(1.7, 2.6), P(1.5, 6)])
            QuackArt.outline(ctx, [b], width: 0.5)
            HalloweenArt.fill(ctx, b, RGBA(0xDDF4FF))
            ctx.saveGState()
            ctx.addPath(b)
            ctx.clip()
            fillRect(ctx, R(-7, -9, 14, 8.6), RGBA(0x6AE04A))
            fillEllipse(ctx, R(-5.4, -1.4, 10.8, 1.9), RGBA(0xC0FF8A))
            for (x, y, k) in [(CGFloat(-2), CGFloat(-4), CGFloat(0.8)), (1.6, -2.8, 0.6), (2.6, -5, 0.5)] { fillCircle(ctx, P(x, y), k, RGBA(0xE0FFC0)) }
            ctx.restoreGState()
            QuackArt.outline(ctx, [CGPath(rect: R(-1.5, 6, 3, 2.4), transform: nil)], width: 0.45)
            fillRect(ctx, R(-1.5, 6, 3, 2.4), RGBA(0xB07A44))
            QuackArt.crease(ctx, [P(-3.6, -3.6), P(-3.5, -1.2), P(-2.2, 0.8)], RGBA(0xFFFFFF, 0.9), 0.8)
        }
    }

    /// New, one careful owner.
    static let halloweenBroom = Carry("halloween-broom") { v, s in
        QuackArt.part(R(-12, -16, 24, 52), scale: s) { ctx in
            ctx.rotate(by: v == .side ? -0.2 : 0.12)
            strokeLine(ctx, [P(0, -10), P(0, 20)], QuackArt.ink, 2.4)
            strokeLine(ctx, [P(0, -10), P(0, 20)], RGBA(0xA8743E), 1.3)
            let b = HalloweenArt.curve([P(-1.6, 17), P(-3.8, 21), P(-5, 29), P(-2, 31), P(1, 30), P(5, 31), P(4.4, 22), P(1.6, 17)])
            QuackArt.outline(ctx, [b], width: 0.5)
            HalloweenArt.shade(ctx, b, RGBA(0xE8BC58), RGBA(0xC08A30))
            for k in -2...2 { QuackArt.crease(ctx, [P(CGFloat(k) * 0.5, 19), P(CGFloat(k) * 1.2, 24), P(CGFloat(k) * 1.7, 29.6)], RGBA(0x8A5E22), 0.4) }
            fillRect(ctx, R(-2.7, 19, 5.4, 1.4), RGBA(0x8A3AD0))
        }
    }

    static let halloweenLantern = Carry("halloween-lantern") { _, s in
        QuackArt.part(R(-9, -15, 18, 20), scale: s) { ctx in
            QuackArt.crease(ctx, [P(-4, -5), P(0, 0.4), P(4, -5)], QuackArt.ink, 0.9)
            HalloweenArt.pumpkin(ctx, P(0, -14), w: 12.6, RGBA(0xF57E1A))
            HalloweenArt.carve(ctx, P(0, -14), w: 12.6, face: 2, lit: 1)
        }
    }
}
