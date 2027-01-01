import AppKit
import QuartzCore

// What Quack wears and carries in the fall.

/// Tartan: broad bands both ways with a fine bright line beside them.
private func fallPlaid(_ ctx: CGContext, _ box: CGRect, ground: RGBA, band: RGBA, line: RGBA, every step: CGFloat = 5) {
    fillRect(ctx, box, ground)
    var x = box.minX
    while x < box.maxX {
        fillRect(ctx, R(x, box.minY, step * 0.44, box.height), band.with(0.5))
        fillRect(ctx, R(x + step * 0.7, box.minY, step * 0.1, box.height), line.with(0.9))
        x += step
    }
    var y = box.minY
    while y < box.maxY {
        fillRect(ctx, R(box.minX, y, box.width, step * 0.44), band.with(0.5))
        fillRect(ctx, R(box.minX, y + step * 0.7, box.width, step * 0.1), line.with(0.9))
        y += step
    }
}

private let fallRed = RGBA(0xC03A22), fallGreen = RGBA(0x2E4A32), fallGold = RGBA(0xF4CC58)

extension Wear {

    /// A wide tartan scarf with a fringe.
    static let fallScarf = Wear("fallScarf", .neck) { v, s in
        func wrapped(_ ctx: CGContext, _ shapes: [(CGPath, CGRect)]) {
            QuackArt.outline(ctx, shapes.map { $0.0 }, width: 0.45)
            for (shape, box) in shapes {
                ctx.saveGState()
                ctx.addPath(shape)
                ctx.clip()
                fallPlaid(ctx, box, ground: fallRed, band: fallGreen, line: fallGold, every: 4.6)
                fillRect(ctx, R(box.minX, box.minY, box.width, box.height * 0.34), RGBA(0x200814, 0.22))
                ctx.restoreGState()
            }
        }
        if v == .side {
            return QuackArt.part(R(-24, -7, 33.5, 12.5), scale: s) { ctx in
                let band = QuackArt.smooth([P(-9, -2), P(-9.4, 1.8), P(-2, 3.1), P(7, 2.5), P(7.6, -1.5), P(0, -3.1)])
                let tail = QuackArt.smooth([P(-7.4, 1.4), P(-13, 3), P(-19.5, 1), P(-19.8, -4), P(-13.4, -3.2), P(-7.8, -2.6)])
                for k in 0..<5 { strokeLine(ctx, [P(-19.4, -3.4 + CGFloat(k) * 1.1), P(-22.4, -4.1 + CGFloat(k) * 1.25)], fallRed.scaled(0.8), 0.6) }
                wrapped(ctx, [(tail, R(-21, -5, 15, 9)), (band, R(-10, -4, 18, 8))])
            }
        }
        return QuackArt.part(R(-13.8, -17, 27.6, 22), scale: s) { ctx in
            let band = QuackArt.smooth([P(-11.6, -2.4), P(-11.9, 2), P(0, 3.3), P(11.9, 2), P(11.6, -2.4), P(0, -1.5)])
            let tail = QuackArt.smooth([P(-10, 0.6), P(-4.6, 0.2), P(-4.2, -8), P(-5.2, -13), P(-11, -12.8), P(-11.2, -6)])
            if v != .back { for k in 0..<6 { strokeLine(ctx, [P(-10.5 + CGFloat(k) * 1.05, -12.4), P(-10.7 + CGFloat(k) * 1.1, -15.4)], fallRed.scaled(0.8), 0.6) } }
            wrapped(ctx, v == .back ? [(band, R(-12.5, -3.5, 25, 8))] : [(tail, R(-12, -14, 9, 15.5)), (band, R(-12.5, -3.5, 25, 8))])
        }
    }

    /// A tweed cap, pulled well down.
    static let fallCap = Wear("fallCap", .hat) { v, s in
        QuackArt.part(R(-13.5, -3.4, 29, 12), scale: s) { ctx in
            let front = v != .back
            let crown = v == .side ? QuackArt.smooth([P(-10.4, 0), P(-10.2, 3.6), P(-5, 6.8), P(2.4, 6.7), P(9, 3.6), P(11.4, 0.8), P(4, -0.9), P(-5, -1)])
                                   : QuackArt.smooth([P(-11, 0), P(-11.3, 3.2), P(-6, 6.6), P(1, 7), P(7.4, 6), P(11.4, 2.8), P(11, 0), P(4, -0.9), P(-4, -0.9)])
            let peak = v == .side ? QuackArt.smooth([P(4.6, 1.3), P(10.4, 1.8), P(14.4, -0.5), P(13.8, -1.8), P(9, -1.1), P(4.4, -0.9)])
                                  : QuackArt.smooth([P(-7.6, 0.8), P(0, 1.5), P(7.8, 0.6), P(7.6, -1.6), P(0.2, -2.6), P(-7.4, -1.5)])
            QuackArt.outline(ctx, front ? [crown, peak] : [crown], width: 0.5)
            ctx.saveGState()
            ctx.addPath(crown)
            ctx.clip()
            fillRect(ctx, R(-12, -2, 26, 10), RGBA(0x8A7452))
            var x: CGFloat = -12
            while x < 13 {                                          // herringbone, near enough
                strokeLine(ctx, [P(x, -2), P(x + 1.6, 3), P(x, 8)], RGBA(0xB49C74, 0.75), 0.42)
                strokeLine(ctx, [P(x + 1.1, -2), P(x + 2.7, 3), P(x + 1.1, 8)], RGBA(0x5C4A34, 0.6), 0.42)
                x += 2.3
            }
            fillEllipse(ctx, R(-9, 2.6, 11, 4), RGBA(0xFFF0D0, 0.16))
            fillRect(ctx, R(-12, -2, 26, 3), RGBA(0x1A1008, 0.2))
            ctx.restoreGState()
            fillCircle(ctx, P(v == .side ? -1.4 : 0.6, 6.7), 0.9, RGBA(0x6A563A))
            if front {
                QuackArt.cloth(ctx, [peak], box: R(-8, -2.6, 23, 4.6), top: RGBA(0x9A825C), bottom: RGBA(0x5E4C34), seed: 241)
            }
        }
    }

    /// Somebody's grandmother spent a month of evenings on this.
    static let fallToque = Wear("fallToque", .hat) { _, s in
        QuackArt.part(R(-12.6, -3, 25.2, 20), scale: s) { ctx in
            let dome = QuackArt.smooth([P(-9.9, 0), P(-9.6, 5), P(-6, 9.4), P(0, 10.8), P(6, 9.4), P(9.6, 5), P(9.9, 0)])
            let band = CGPath(roundedRect: R(-11, -2, 22, 5), cornerWidth: 2.2, cornerHeight: 2.2, transform: nil)
            let pom = QuackArt.ellipse(P(0.4, 12.8), 3.5, 3.3)
            QuackArt.outline(ctx, [dome, pom, band], width: 0.5)
            QuackArt.cloth(ctx, [dome], box: R(-10, 0, 20, 11), top: RGBA(0xE8A032), bottom: RGBA(0xB86A18), seed: 251) {
                for k in -2...2 {                                   // cables
                    for j in 0..<5 {
                        let c = P(CGFloat(k) * 3.9 * (1 - CGFloat(j) * 0.1), 3.6 + CGFloat(j) * 1.7)
                        ctx.addPath(QuackArt.ellipse(c, 1.25, 0.62, rot: j % 2 == 0 ? 0.6 : -0.6))
                        ctx.setFillColor(RGBA(0xFFCF78, 0.85).cg)
                        ctx.fillPath()
                        ctx.addPath(QuackArt.ellipse(P(c.x + 0.2, c.y - 0.5), 1.2, 0.3, rot: j % 2 == 0 ? 0.6 : -0.6))
                        ctx.setFillColor(RGBA(0x7A3C08, 0.4).cg)
                        ctx.fillPath()
                    }
                }
            }
            QuackArt.cloth(ctx, [band], box: R(-11, -2, 22, 5), top: RGBA(0xF4B44C), bottom: RGBA(0xC47820), seed: 252) {
                var x: CGFloat = -10.4
                while x < 11 { fillRect(ctx, R(x, -2, 0.55, 5), RGBA(0x7A3C08, 0.42)); x += 1.7 }
            }
            QuackArt.cloth(ctx, [pom], box: R(-3.2, 9.6, 7, 6.6), top: RGBA(0xFFF4DC), bottom: RGBA(0xD8BE94), seed: 253)
            for i in 0..<12 {
                let a = CGFloat(i) / 12 * 2 * .pi
                strokeLine(ctx, [P(0.4 + cos(a) * 1.8, 12.8 + sin(a) * 1.7), P(0.4 + cos(a) * 3.6, 12.8 + sin(a) * 3.4)], RGBA(0xC8A878, 0.7), 0.35)
            }
        }
    }

    /// He has not noticed.
    static let fallLeaf = Wear("fallLeaf", .hat) { _, s in
        QuackArt.part(R(-10, -4, 20, 15), scale: s) { ctx in
            func stuck(_ c: CGPoint, _ size: CGFloat, _ turn: CGFloat, _ color: RGBA) {
                ctx.saveGState()
                ctx.translateBy(x: c.x, y: c.y)
                ctx.rotate(by: turn)
                QuackArt.outline(ctx, [FallArt.outline(.maple, size)], width: 0.4)
                ctx.restoreGState()
                FallArt.leaf(ctx, .maple, at: c, size, turn: turn, color)
            }
            stuck(P(-4.6, 1.4), 7, 0.9, RGBA(0xF4B92E))
            stuck(P(1.6, 2.8), 11.5, -0.35, RGBA(0xE2521C))
        }
    }

    /// Worn on the left from the beginning of November to the 11th.
    static let fallPoppy = Wear("fallPoppy", .body) { v, s in
        guard v != .back else { return nil }
        return QuackArt.part(R(-14, 0, 28, 26), scale: s) { ctx in
            let c = v == .side ? P(6.2, 17.6) : P(6.6, 17)
            let petals = (0..<4).map { i -> CGPath in
                let a = CGFloat(i) / 4 * 2 * .pi + 0.5
                return QuackArt.ellipse(P(c.x + cos(a) * 1.35, c.y + sin(a) * 1.35), 1.65, 1.5, rot: a)
            }
            QuackArt.outline(ctx, petals, width: 0.35)
            for (i, p) in petals.enumerated() {
                ctx.addPath(p)
                ctx.setFillColor((i % 2 == 0 ? RGBA(0xE0202A) : RGBA(0xC81824)).cg)
                ctx.fillPath()
            }
            fillCircle(ctx, c, 0.85, RGBA(0x14141C))
        }
    }

    /// Won fair and square, out of the tub.
    static let fallBobbed = Wear("fallBobbed", .eyes) { v, s in
        guard v != .back else { return nil }
        let c = v == .side ? P(13.6, -1.6) : P(0.4, -2.2)
        return QuackArt.part(R(c.x - 6, c.y - 6, 12, 13), scale: s) { ctx in
            QuackArt.outline(ctx, [QuackArt.ellipse(c, 4, 3.8)], width: 0.45)
            FallArt.apple(ctx, c, 3.9, RGBA(0xD02A2C), lit: FallArt.plain)
            FallArt.leaf(ctx, .oval, at: P(c.x + 1.8, c.y + 4.8), 3.2, turn: -1.1, RGBA(0x4E8A3A), ribs: false)
        }
    }
}

extension Carry {

    static let fallPumpkin = Carry("fallPumpkin") { _, s in
        QuackArt.part(R(-8.5, -12, 17, 17), scale: s) { ctx in
            QuackArt.outline(ctx, [QuackArt.ellipse(P(0, -4.6), 7, 5.5)], width: 0.45)
            FallArt.pumpkin(ctx, P(0, -10), 14, FallArt.pumpkins[0], lit: FallArt.plain)
        }
    }

    static let fallApples = Carry("fallApples") { _, s in
        QuackArt.part(R(-7, -13, 14, 18), scale: s) { ctx in
            let bag = QuackArt.smooth([P(-5, -11.8), P(-5.5, -4), P(-5, 0.2), P(5, 0.2), P(5.5, -4), P(5, -11.8)])
            QuackArt.outline(ctx, [bag, QuackArt.ellipse(P(-2.4, 1), 2.4, 2.3), QuackArt.ellipse(P(2.4, 1), 2.4, 2.3), QuackArt.ellipse(P(0, 2), 2.3, 2.2)], width: 0.45)
            for (x, y, c) in [(CGFloat(0), CGFloat(2.1), RGBA(0xD83A2E)), (-2.5, 0.9, RGBA(0xC8242A)), (2.5, 0.9, RGBA(0xB41C28))] { FallArt.apple(ctx, P(x, y), 2.3, c, lit: FallArt.plain) }
            QuackArt.cloth(ctx, [bag], box: R(-5.5, -12, 11, 12.4), top: RGBA(0xE0C69A), bottom: RGBA(0xB08E5E), seed: 261)
            FallArt.apple(ctx, P(0, -6), 2.2, RGBA(0xC8242A), lit: FallArt.plain)
        }
    }

    /// The pie in three states: whole, after a few bites, and the empty tin.
    static let fallPie = pie("fallPie", eaten: 0)
    static let fallPieHalf = pie("fallPieHalf", eaten: 1)
    static let fallPieGone = pie("fallPieGone", eaten: 2)
    private static func pie(_ name: String, eaten: Int) -> Carry {
        Carry(name) { _, s in
            QuackArt.part(R(-9.5, -6.5, 19, 14), scale: s) { ctx in
                let tin = CGMutablePath()
                tin.addLines(between: [P(-6.4, -5.2), P(6.4, -5.2), P(8.2, -1), P(-8.2, -1)])
                tin.closeSubpath()
                let full = QuackArt.smooth([P(-8.4, -1.2), P(-7.4, 1.6), P(-3, 3), P(3, 3), P(7.4, 1.6), P(8.4, -1.2)])
                let half = QuackArt.smooth([P(-8.4, -1.2), P(-7.4, 1.6), P(-3.4, 2.8), P(-1.2, 1.4), P(0.4, 0.4), P(1.2, -1.2)])
                QuackArt.outline(ctx, eaten == 0 ? [tin, full] : (eaten == 1 ? [tin, half] : [tin]), width: 0.45)
                if eaten < 2 {
                    QuackArt.cloth(ctx, [eaten == 0 ? full : half], box: R(-8.4, -1.4, 16.8, 4.6), top: RGBA(0xECB660), bottom: RGBA(0xB8742E), seed: 271) {
                        for k in -3...3 { strokeLine(ctx, [P(CGFloat(k) * 2.5 - 1.2, -1), P(CGFloat(k) * 2.5 + 1.2, 3)], RGBA(0x8A4418, 0.8), 0.6) }
                    }
                }
                if eaten == 0 {                                     // straight out of the oven
                    QuackArt.crease(ctx, [P(-2, 3.6), P(-0.8, 5), P(-2, 6.6)], RGBA(0xFFFFFF, 0.6), 0.6)
                    QuackArt.crease(ctx, [P(2, 3.6), P(3.2, 4.8), P(2.2, 6.2)], RGBA(0xFFFFFF, 0.5), 0.55)
                }
                ctx.addPath(tin)
                ctx.setFillColor(RGBA(0xB4BCC8).cg)
                ctx.fillPath()
                fillRect(ctx, R(-8, -1.8, 16, 0.8), RGBA(0xE4E9F0))
                if eaten == 2 { for (x, y) in [(CGFloat(-3), CGFloat(-0.6)), (1, -0.5), (4, -0.7)] { fillCircle(ctx, P(x, y), 0.6, RGBA(0xD89A48)) } }
            }
        }
    }

    /// Hot apple cider, with a stick of cinnamon.
    static let fallCider = Carry("fallCider") { _, s in
        QuackArt.part(R(-5.5, -7, 13, 18), scale: s) { ctx in
            QuackArt.crease(ctx, [P(-1.6, 4), P(-0.2, 6), P(-1.4, 8), P(-0.4, 10)], RGBA(0xFFFFFF, 0.6), 0.6)
            strokeLine(ctx, [P(1, 1), P(3, 6.8)], QuackArt.ink, 1.7)
            strokeLine(ctx, [P(1, 1), P(3, 6.8)], RGBA(0xA05A2A), 1.0)
            let mug = CGPath(roundedRect: R(-3.6, -5.8, 7.2, 8.6), cornerWidth: 1.2, cornerHeight: 1.2, transform: nil)
            let ear = QuackArt.ellipse(P(4.2, -1.4), 2.1, 2.5)
            QuackArt.outline(ctx, [mug, ear], width: 0.45)
            ctx.addPath(ear)
            ctx.setStrokeColor(RGBA(0x8A3A22).cg)
            ctx.setLineWidth(1.1)
            ctx.strokePath()
            QuackArt.cloth(ctx, [mug], box: R(-3.6, -5.8, 7.2, 8.6), top: RGBA(0xC85A30), bottom: RGBA(0x8A3A22), seed: 281)
            fillEllipse(ctx, R(-3.1, 1.6, 6.2, 1.7), RGBA(0xE8A43C))
            FallArt.leaf(ctx, .maple, at: P(0, -1.8), 4.4, turn: 0, RGBA(0xF8E4B8), ribs: false)
        }
    }

    static let fallRake = Carry("fallRake") { v, s in
        QuackArt.part(R(-16, -14, 32, 50), scale: s) { ctx in
            let a = v == .side ? P(12, -11.5) : P(-7, -8), b = v == .side ? P(-6, 24) : P(3, 30)
            ctx.setLineCap(.round)
            strokeLine(ctx, [lerp(a, b, 0.14), b], QuackArt.ink, 2.2)
            ctx.setLineCap(.butt)
            FallProps.rake(ctx, from: a, to: b, lit: FallArt.plain)
        }
    }
}
