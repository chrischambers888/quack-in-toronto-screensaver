import AppKit
import QuartzCore

/// What Quack wears and carries in summer. Drawn in quack units, in true colours, with a dark edge like the rest of him.
enum SummerGear {

    private static func fill(_ ctx: CGContext, _ p: CGPath, _ hex: UInt32, _ k: CGFloat = 1) {
        ctx.addPath(p)
        ctx.setFillColor(RGBA(hex).scaled(k).cg)
        ctx.fillPath()
    }

    /// Fills `paths` by `draw`, kept inside them.
    private static func inside(_ ctx: CGContext, _ paths: [CGPath], _ draw: () -> Void) {
        ctx.saveGState()
        for p in paths { ctx.addPath(p) }
        ctx.clip()
        draw()
        ctx.restoreGState()
    }

    // MARK: - To wear

    /// Straw, with a red ribbon and a daisy.
    static let sunHat = Wear("summerStraw", .hat) { v, s in
        QuackArt.part(R(-22, -7, 44, 22), scale: s) { ctx in
            let tip: CGFloat = v == .side ? 2 : 0
            let brim = QuackArt.ellipse(P(tip, 0.4), 18.5, 4.6, rot: v == .side ? -0.06 : 0)
            let crown = QuackArt.smooth([P(-9.4, 1), P(-8.6, 7), P(-5.6, 11.6), P(0, 12.6), P(5.6, 11.6), P(8.6, 7), P(9.4, 1), P(0, -1)])
            QuackArt.outline(ctx, [brim, crown])
            QuackArt.cloth(ctx, [brim], box: R(-17, -4, 38, 9), top: RGBA(0xF8DC98), bottom: RGBA(0xD8A850), seed: 21)
            inside(ctx, [brim]) { for k in 1..<4 { ctx.addPath(QuackArt.ellipse(P(tip, 0.4), 18.5 * CGFloat(k) / 4, 4.6 * CGFloat(k) / 4)); ctx.setStrokeColor(RGBA(0xB88434, 0.5).cg); ctx.setLineWidth(0.5); ctx.strokePath() } }
            QuackArt.cloth(ctx, [crown], box: R(-9.4, 0, 19, 12.6), top: RGBA(0xFFE8AC), bottom: RGBA(0xDCAE58), seed: 22)
            inside(ctx, [crown]) {
                for y: CGFloat in [6, 8.4, 10.6] { QuackArt.crease(ctx, [P(-9, y), P(0, y - 1), P(9, y)], RGBA(0xB88434, 0.45), 0.5) }
                QuackArt.crease(ctx, [P(-10, 3.4), P(0, 1.8), P(10, 3.4)], RGBA(0xE0363E), 3)
            }
            if v != .back { SummerArt.plainly { SummerArt.daisy(ctx, P(v == .side ? 4 : 6, 3.4), 3, turn: 0.2, squash: 1) } }
        }
    }

    /// White in front and blue behind, with a leaf on it.
    static let cap = Wear("summerCap", .hat) { v, s in
        QuackArt.part(R(-14, -6, 34, 20), scale: s) { ctx in
            let dome = QuackArt.smooth([P(-10, 0), P(-9.6, 5.4), P(-6, 9.8), P(0, 11.2), P(6, 9.8), P(9.6, 5.4), P(10, 0), P(0, -1.4)])
            let peak: CGPath
            switch v {
            case .front: peak = QuackArt.smooth([P(-9.6, 1.4), P(-5, 2.4), P(0, 2.7), P(5, 2.4), P(9.6, 1.4), P(7, -2.6), P(0, -4.4), P(-7, -2.6)])
            case .side: peak = QuackArt.smooth([P(6, 2), P(13, 1.6), P(18, -0.8), P(17.4, -2.2), P(12, -1.4), P(6, -1)])
            case .back: peak = QuackArt.ellipse(P(0, 1.8), 3.4, 2.2)
            }
            let button = QuackArt.ellipse(P(0, 11.2), 1.4, 0.9)
            QuackArt.outline(ctx, [dome, peak, button])
            QuackArt.cloth(ctx, [dome], box: R(-10, -1, 20, 12), top: RGBA(0x3A7AE0), bottom: RGBA(0x1C4696), seed: 23)
            if v != .back {
                let face = v == .front ? [P(-6.4, -2), P(-5.6, 6), P(-2.6, 11), P(2.6, 11), P(5.6, 6), P(6.4, -2)] : [P(2, -2), P(2.6, 6), P(1.6, 11.6), P(6, 11), P(11, 5), P(11, -2)]
                inside(ctx, [dome]) { fillPoly(ctx, face, RGBA(0xFAFAF6)); QuackArt.crease(ctx, [face[0], face[1], face[2]], RGBA(0x8A94A8, 0.8), 0.5) }
                fillPoly(ctx, mapleLeaf(P(v == .front ? 0 : 6.4, 2), 6), RGBA(0xE0303A))
            }
            fill(ctx, button, 0x3A7AE0)
            if v == .back { fill(ctx, peak, 0x8A9096) } else {
                QuackArt.cloth(ctx, [peak], box: R(-10, -4.4, 28, 7), top: RGBA(0x3A7AE0), bottom: RGBA(0x1C4696), seed: 24)
                if v == .front { QuackArt.crease(ctx, [P(-7, -0.6), P(0, -2.4), P(7, -0.6)], RGBA(0xFFFFFF, 0.5), 0.5) }
            }
        }
    }

    /// A garland of flowers.
    static let garland = Wear("summerGarland", .neck) { v, s in
        QuackArt.part(R(-17, -16, 34, 22), scale: s) { ctx in
            let side = v == .side, hues: [UInt32] = [0xFF6AA0, 0xFFD23C, 0xFFFFFF, 0xFF8A3C, 0xC87AF0]
            let n = side ? 7 : 11
            let line = (0..<n).map { i -> CGPoint in
                let t = CGFloat(i) / CGFloat(n - 1)
                if side { return P(lerp(-7.5, 7, t), -1 - 6.4 * sin(t * .pi * 0.86)) }
                return P(lerp(-11.6, 11.6, t), v == .back ? -0.4 - 2.2 * sin(t * .pi) : 0.6 - 9.4 * sin(t * .pi))
            }
            func bloom(_ q: CGPoint, _ k: CGFloat, turn: CGFloat) -> CGPath {
                let p = CGMutablePath()
                for j in 0..<5 { let a = CGFloat(j) / 5 * 2 * .pi + turn; p.addEllipse(in: R(q.x + cos(a) * k * 0.62 - k * 0.56, q.y + sin(a) * k * 0.62 - k * 0.56, k * 1.12, k * 1.12)) }
                return p
            }
            let heads = line.enumerated().map { bloom($0.element, 2.5, turn: CGFloat($0.offset)) }
            QuackArt.outline(ctx, heads, width: 0.5)
            for q in line { SummerArt.plainly { SummerArt.leaf(ctx, q, -1.2, 4, 1.8, RGBA(0x3A9A4A)) } }
            for (i, h) in heads.enumerated() { fill(ctx, h, hues[i % hues.count]); fillCircle(ctx, line[i], 0.95, RGBA(i % hues.count == 1 ? 0xE0601E : 0xFFE680)) }
        }
    }

    /// A rubber ring with a duck's head, for swimming: what shows of it in front of him.
    static let ring = Wear("summerRing", .body) { v, s in
        QuackArt.part(R(-31, -1, 62, 34), scale: s) { ctx in
            let tube = QuackArt.smooth([P(-20.4, 13), P(-18, 6.6), P(-9, 2.8), P(0, 2), P(9, 2.8), P(18, 6.6), P(20.4, 13), P(17.4, 16.4), P(12.6, 14.4), P(6, 11.4), P(0, 10.8), P(-6, 11.4), P(-12.6, 14.4), P(-17.4, 16.4)])
            let dx: CGFloat = v == .side ? 1 : -1                            // it looks the way he is going, or to our left
            func x(_ k: CGFloat) -> CGFloat { k * dx }
            let neck = QuackArt.smooth([P(x(14), 12), P(x(15.6), 20), P(x(16), 26), P(x(21), 29), P(x(26), 26), P(x(25.4), 20.6), P(x(22.6), 17), P(x(21.6), 11), P(x(18), 7)])
            let bill = QuackArt.smooth([P(x(25), 25.4), P(x(30), 23.6), P(x(29.4), 21.6), P(x(24.6), 21.4)])
            QuackArt.outline(ctx, v == .back ? [tube] : [bill, neck, tube])
            if v != .back {
                fill(ctx, bill, 0xFF8A2A)
                QuackArt.cloth(ctx, [neck], box: R(min(x(14), x(26)), 7, 12, 22), top: RGBA(0xFFE25A), bottom: RGBA(0xF4B41E), seed: 25)
                fillCircle(ctx, P(x(22.4), 25), 1.25, QuackArt.ink)
                fillCircle(ctx, P(x(22), 25.5), 0.45, .white)
            }
            QuackArt.cloth(ctx, [tube], box: R(-20, 2, 40, 14), top: RGBA(0xFFE25A), bottom: RGBA(0xF0AC1E), seed: 26)
            inside(ctx, [tube]) { for a: CGFloat in [-0.62, 0, 0.62] { fillPoly(ctx, [P(a * 26 - 2.4, 0), P(a * 26 + 2.4, 0), P(a * 22 + 2, 17), P(a * 22 - 2, 17)], RGBA(0xFFFFFF, 0.9)) } }
            QuackArt.crease(ctx, [P(-15.6, 12.4), P(-9, 9.2), P(-2, 8.2)], RGBA(0xFFFFFF, 0.7), 1.1)
        }
    }

    /// What is left of a strawberry cone, on top of him.
    static let scoop = Wear("summerScoop", .hat) { v, s in
        QuackArt.part(R(-13, -9, 26, 24), scale: s) { ctx in
            let ball = QuackArt.smooth([P(-9, 1), P(-8.4, 6.6), P(-4, 10.8), P(1.6, 11.4), P(6.6, 8.6), P(9, 3.6), P(9.2, -0.6), P(8, -3.6), P(6.6, -0.8), P(4.4, -1.2), P(3, -6), P(1.2, -1.6), P(-2, -1.4), P(-4, -4.4), P(-5.6, -1), P(-7.6, -2)])
            let cherry = QuackArt.ellipse(P(0.6, 12), 2, 2)
            QuackArt.outline(ctx, [ball, cherry])
            QuackArt.cloth(ctx, [ball], box: R(-9, -6, 18, 17), top: RGBA(0xFFB4CC), bottom: RGBA(0xF07CA4), seed: 27)
            for (i, q) in [P(-4.6, 6), P(-0.6, 8.4), P(3.6, 6.6), P(-1.8, 3.4), P(5.4, 2.4), P(1.6, 4.4), P(-6, 2)].enumerated() {
                strokeLine(ctx, [P(q.x - 0.7, q.y - 0.4), P(q.x + 0.7, q.y + 0.4)], RGBA([0xFFF0A0, 0x6AE0D0, 0xFFFFFF, 0xE0405A][i % 4]), 0.7)
            }
            fill(ctx, cherry, 0xE0243A)
            fillCircle(ctx, P(0, 12.6), 0.6, RGBA(0xFFFFFF, 0.8))
        }
    }

    // MARK: - To carry

    /// From the side he holds it lower and further out, so as not to hide his eye.
    private static func low(_ v: QuackView, _ p: QuackArt.Part) -> QuackArt.Part {
        v == .side ? QuackArt.Part(bmp: p.bmp, origin: P(p.origin.x - 2.4, p.origin.y + 5)) : p
    }

    /// A wafer cone with so many scoops left. The hinge is where he holds it, near the bottom.
    static func cone(_ scoops: [UInt32]) -> Carry {
        Carry("summerCone\(scoops.map { String($0, radix: 16) }.joined())") { v, s in
            low(v, QuackArt.part(R(-9, -7, 18, 34), scale: s) { ctx in
                ctx.rotate(by: v == .side ? -0.12 : 0.12)
                let wafer = QuackArt.smooth([P(0, -5), P(-3.2, 1), P(-5.2, 6.6), P(0, 7.6), P(5.2, 6.6), P(3.2, 1)])
                let balls = scoops.indices.map { QuackArt.ellipse(P(0, 10 + CGFloat($0) * 6.4), 5.6 - CGFloat($0) * 0.5, 4.8) }
                QuackArt.outline(ctx, [wafer] + balls, width: 0.55)
                fill(ctx, wafer, 0xE8AC5C)
                inside(ctx, [wafer]) {
                    for i in -3..<4 {
                        strokeLine(ctx, [P(CGFloat(i) * 2.6 - 4, 8), P(CGFloat(i) * 2.6 + 2, -6)], RGBA(0xB0742C), 0.5)
                        strokeLine(ctx, [P(CGFloat(i) * 2.6 + 4, 8), P(CGFloat(i) * 2.6 - 2, -6)], RGBA(0xB0742C), 0.5)
                    }
                }
                for (i, b) in balls.enumerated() {
                    fill(ctx, b, scoops[i])
                    fillEllipse(ctx, R(-3.6, 11 + CGFloat(i) * 6.4, 3.4, 2.2), RGBA(0xFFFFFF, 0.5))
                    fillEllipse(ctx, R(-2, 5.8 + CGFloat(i) * 6.4, 7, 2), RGBA(0x4A1A2A, 0.14))
                }
            })
        }
    }
    static let strawberry: UInt32 = 0xFF9CBC, mint: UInt32 = 0x9AE4C4
    static let twoScoops = cone([mint, strawberry]), oneScoop = cone([mint])

    static let lemonade = Carry("summerLemonade") { v, s in
        low(v, QuackArt.part(R(-9, -5, 20, 27), scale: s) { ctx in
            let cup = QuackArt.smooth([P(-3.8, -3.4), P(-5, 11), P(0, 11.6), P(5, 11), P(3.8, -3.4), P(0, -4)])
            strokeLine(ctx, [P(1, 8), P(5.4, 19.4), P(8.4, 20.2)], QuackArt.ink, 2.5)
            strokeLine(ctx, [P(1, 8), P(5.4, 19.4), P(8.4, 20.2)], RGBA(0xF0444E), 1.4)
            QuackArt.outline(ctx, [cup, QuackArt.ellipse(P(-4.4, 11.4), 3.6, 3.6)])
            fillCircle(ctx, P(-4.4, 11.4), 3.6, RGBA(0xFFD62E))
            fillCircle(ctx, P(-4.4, 11.4), 2.9, RGBA(0xFFF4B0))
            for i in 0..<3 { let a = CGFloat(i) / 3 * .pi; strokeLine(ctx, [P(-4.4 + cos(a) * 2.9, 11.4 + sin(a) * 2.9), P(-4.4 - cos(a) * 2.9, 11.4 - sin(a) * 2.9)], RGBA(0xFFD62E), 0.6) }
            fill(ctx, cup, 0xF4FAFF)
            inside(ctx, [cup]) {
                fillRect(ctx, R(-6, -5, 12, 13.6), RGBA(0xFFE45A))
                for q in [P(-1.8, 6.4), P(2, 5)] { fillRound(ctx, R(q.x - 1.3, q.y - 1.3, 2.6, 2.6), 0.5, RGBA(0xFFFFFF, 0.7)) }
                fillRect(ctx, R(-3.6, -5, 1.4, 17), RGBA(0xFFFFFF, 0.55))
            }
        })
    }

    static let pail = Carry("summerPail") { v, s in
        QuackArt.part(R(-10, -17, 22, 24), scale: s) { ctx in
            let body = QuackArt.smooth([P(-6.4, -4), P(-5, -14), P(0, -15), P(5, -14), P(6.4, -4), P(0, -3.4)])
            strokeLine(ctx, [P(2, -6), P(6.4, 4.4)], QuackArt.ink, 2.7)
            strokeLine(ctx, [P(2, -6), P(6.4, 4.4)], RGBA(0xFFC928), 1.6)
            let grip = QuackArt.ellipse(P(6.8, 5), 2.5, 1.2, rot: -0.4)
            QuackArt.crease(ctx, [P(-5.8, -4.4), P(-3.4, 0), P(0, 1), P(3.4, 0), P(5.8, -4.4)], QuackArt.ink, 1.9)
            QuackArt.crease(ctx, [P(-5.8, -4.4), P(-3.4, 0), P(0, 1), P(3.4, 0), P(5.8, -4.4)], RGBA(0xF4F4F4), 0.8)
            QuackArt.outline(ctx, [body, grip])
            fill(ctx, grip, 0xFFC928)
            QuackArt.cloth(ctx, [body], box: R(-6.4, -15, 12.8, 11.6), top: RGBA(0xFF5A5E), bottom: RGBA(0xC8222E), seed: 28)
            fillPoly(ctx, starPoints(P(0, -9.4), 3.3, 1.4), RGBA(0xFFFFFF))
            QuackArt.crease(ctx, [P(-6, -4.6), P(0, -4.2), P(6, -4.6)], RGBA(0xFFFFFF, 0.6), 0.9)
        }
    }

    /// The ball alone, with its edge, about its middle.
    static func ball(_ r: CGFloat, scale s: CGFloat) -> QuackArt.Part {
        QuackArt.part(R(-r - 1, -r - 1, 2 * r + 2, 2 * r + 2), scale: s) { ctx in
            QuackArt.outline(ctx, [QuackArt.ellipse(.zero, r, r)])
            SummerArt.beachBall(ctx, .zero, r, daylit: false)
        }
    }
    static let beachBall = Carry("summerBall") { v, s in
        let p = ball(8.4, scale: s)
        return QuackArt.Part(bmp: p.bmp, origin: v == .side ? P(p.origin.x - 2, p.origin.y + 1) : P(p.origin.x + 3.6, p.origin.y - 4))
    }

    static let watermelon = Carry("summerMelon") { v, s in
        QuackArt.part(R(-12, -5, 24, 18), scale: s) { ctx in
            ctx.rotate(by: v == .side ? 0.2 : -0.1)
            let rind = CGMutablePath()
            rind.move(to: P(-10, 8))
            rind.addQuadCurve(to: P(10, 8), control: P(0, -11.6))
            rind.addLine(to: P(5.4, 8.4))
            rind.addQuadCurve(to: P(1, 8.2), control: P(3.4, 4))              // one bite gone already
            rind.closeSubpath()
            QuackArt.outline(ctx, [rind])
            fill(ctx, rind, 0x2E9A4A)
            inside(ctx, [rind]) {
                let pale = CGMutablePath(), red = CGMutablePath()
                pale.move(to: P(-9, 10)); pale.addQuadCurve(to: P(9, 10), control: P(0, -9)); pale.closeSubpath()
                red.move(to: P(-8, 10)); red.addQuadCurve(to: P(8, 10), control: P(0, -7)); red.closeSubpath()
                fill(ctx, pale, 0xE8F8C8)
                fill(ctx, red, 0xFF4E5E)
                for q in [P(-4, 5.8), P(-1, 3.4), P(1.6, 2.6), P(-1.6, 6.6), P(5, 5.2)] { fillEllipse(ctx, R(q.x - 0.5, q.y - 0.8, 1, 1.6), RGBA(0x1A1014)) }
            }
        }
    }

    static let pinwheel = Carry("summerPinwheel") { v, s in
        QuackArt.part(R(-11, -7, 22, 36), scale: s) { ctx in
            strokeLine(ctx, [P(0, -5), P(0, 18)], QuackArt.ink, 2)
            strokeLine(ctx, [P(0, -5), P(0, 18)], RGBA(0xFFF6E0), 1.1)
            ctx.translateBy(x: 0, y: 18)
            ctx.rotate(by: 0.3)
            for i in 0..<4 {
                let a = CGFloat(i) * .pi / 2
                ctx.saveGState()
                ctx.rotate(by: a)
                let blade = CGMutablePath()
                blade.addLines(between: [.zero, P(8, 0), P(5, 5), P(1, 4)])
                blade.closeSubpath()
                QuackArt.outline(ctx, [blade], width: 0.45)
                fillPoly(ctx, [.zero, P(8, 0), P(5, 5)], RGBA([0xF0444E, 0xFFD23C, 0x2A9AE0, 0x3AC08A][i]))
                fillPoly(ctx, [.zero, P(5, 5), P(1, 4)], RGBA([0xF0444E, 0xFFD23C, 0x2A9AE0, 0x3AC08A][i]).scaled(0.72))
                ctx.restoreGState()
            }
            fillCircle(ctx, .zero, 1.3, .white)
        }
    }

    /// An ice pop, in the colours of a rocket.
    static let icePop = Carry("summerPop") { v, s in
        low(v, QuackArt.part(R(-6, -7, 12, 27), scale: s) { ctx in
            ctx.rotate(by: v == .side ? -0.1 : 0.1)
            fillRound(ctx, R(-1.7, -5.6, 3.4, 9), 1.2, QuackArt.ink)
            fillRound(ctx, R(-1.1, -5, 2.2, 9), 0.8, RGBA(0xE8C890))
            let bar = QuackArt.smooth([P(-3.8, 2.6), P(-4, 11), P(-2.6, 16), P(0, 17.6), P(2.6, 16), P(4, 11), P(3.8, 2.6), P(0, 2)])
            QuackArt.outline(ctx, [bar])
            inside(ctx, [bar]) {
                fillRect(ctx, R(-5, 1, 10, 6), RGBA(0x3A8AF0))
                fillRect(ctx, R(-5, 7, 10, 5), RGBA(0xFFFFFF))
                fillRect(ctx, R(-5, 12, 10, 7), RGBA(0xF0444E))
                fillRect(ctx, R(-2.8, 3, 1.2, 13), RGBA(0xFFFFFF, 0.45))
                fillRect(ctx, R(1, 3, 0.9, 12), RGBA(0x10142A, 0.14))
            }
        })
    }
}
