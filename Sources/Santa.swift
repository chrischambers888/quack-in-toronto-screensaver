import AppKit
import QuartzCore

/// Every few minutes a sleigh crosses the sky, passing in front of the moon.
enum SantaArt {

    static let size = CGSize(width: 236, height: 64)

    /// Drawn flying to the left: a dark outline pass first, then the coloured shapes on top,
    /// so it reads against both the night sky and the bright face of the moon.
    static func sleigh(scale: CGFloat) -> Bitmap {
        makeBitmap(size.width, size.height, scale: max(scale, 1.5)) { ctx in
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)

            let tan = RGBA(0xB79A74), tanDark = RGBA(0x9F8361), antler = RGBA(0xE2D2AE)
            let red = RGBA(0xD5383E), sleighRed = RGBA(0xB32D38), gold = RGBA(0xE3BD62)
            let snowWhite = RGBA(0xF6F6F6), skin = RGBA(0xEDC2A2), sackGreen = RGBA(0x3B7F52)

            func pass(_ grow: CGFloat, _ mono: RGBA?) {
                func use(_ c: RGBA) {
                    let k = (mono ?? c).cg
                    ctx.setFillColor(k)
                    ctx.setStrokeColor(k)
                }
                func blob(_ rect: CGRect) {
                    ctx.fillEllipse(in: rect.insetBy(dx: -grow / 2, dy: -grow / 2))
                }
                func poly(_ pts: [CGPoint]) {
                    ctx.beginPath()
                    ctx.addLines(between: pts)
                    ctx.closePath()
                    if grow > 0 {
                        ctx.setLineWidth(grow)
                        ctx.drawPath(using: .fillStroke)
                    } else {
                        ctx.fillPath()
                    }
                }
                func line(_ pts: [CGPoint], _ w: CGFloat) {
                    ctx.beginPath()
                    ctx.addLines(between: pts)
                    ctx.setLineWidth(w + grow)
                    ctx.strokePath()
                }

                func deer(_ cx: CGFloat, _ cy: CGFloat, gathered: Bool, lead: Bool) {
                    func q(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(cx + x, cy + y) }
                    use(tanDark)
                    if gathered {
                        line([q(-7, -2.5), q(-8, -9), q(-4.5, -12.5)], 1.5)
                        line([q(-5.5, -3), q(-9.5, -8.5), q(-7, -12.5)], 1.5)
                        line([q(7, -2.5), q(5, -9), q(8.5, -12.5)], 1.5)
                        line([q(5.5, -3), q(2.5, -8.5), q(5, -12)], 1.5)
                    } else {
                        line([q(-7, -2.5), q(-12.5, -7.5), q(-18, -6.5)], 1.5)
                        line([q(-5.5, -3), q(-10, -9.5), q(-15, -10)], 1.5)
                        line([q(7, -2.5), q(12.5, -7), q(18.5, -6.5)], 1.5)
                        line([q(5.5, -3), q(10.5, -9), q(15.5, -10)], 1.5)
                    }
                    use(antler)
                    line([q(-15.5, 12.2), q(-14, 17), q(-11, 20)], 0.9)
                    line([q(-14.6, 15), q(-17.6, 18.6)], 0.8)
                    line([q(-13.2, 18), q(-14.6, 21.6)], 0.8)
                    use(tan)
                    line([q(10, 2), q(13.2, 4.6)], 1.6)                                       // tail
                    blob(CGRect(x: cx - 10.5, y: cy - 4.4, width: 21, height: 8.8))
                    poly([q(-7, 2.6), q(-9.6, -1.2), q(-15.6, 8.4), q(-13, 10.6)])            // neck
                    poly([q(-14.6, 11.8), q(-12.4, 14.8), q(-13.2, 11.4)])                    // ear
                    ctx.saveGState()                                                          // head
                    ctx.translateBy(x: cx - 17.2, y: cy + 10.2)
                    ctx.rotate(by: -0.38)
                    blob(CGRect(x: -4.3, y: -2.3, width: 8.6, height: 4.6))
                    ctx.restoreGState()
                    if lead, mono == nil {
                        drawGlow(ctx, at: q(-21, 8.8), radius: 6, color: RGBA(0xFF3020), alpha: 0.9)
                        fillCircle(ctx, q(-21, 8.8), 1.1, RGBA(0xFF6A50))
                    }
                }
                use(antler)
                line([P(30, 40), P(187, 34)], 0.6)                                            // reins
                for i in 0..<4 { deer(28 + CGFloat(i) * 36, 38 - CGFloat(i) * 2.2, gathered: i % 2 == 1, lead: i == 0) }

                // the sleigh
                let sx: CGFloat = 198, sy: CGFloat = 25
                func s(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(sx + x, sy + y) }
                use(gold)
                ctx.beginPath()
                ctx.move(to: s(-25, 5))
                ctx.addCurve(to: s(-16, -10), control1: s(-29, -2), control2: s(-24, -10))
                ctx.addLine(to: s(20, -10))
                ctx.addQuadCurve(to: s(25, -6), control: s(25, -10))
                ctx.setLineWidth(1.5 + grow)
                ctx.strokePath()
                line([s(-10, -10), s(-10, -4)], 1.2)
                line([s(12, -10), s(12, -4)], 1.2)

                use(sackGreen)
                blob(CGRect(x: sx + 15 - 6.8, y: sy + 10 - 6.8, width: 13.6, height: 13.6))  // sack
                blob(CGRect(x: sx + 15.5, y: sy + 15.5, width: 4, height: 4))
                use(red)
                blob(CGRect(x: sx + 3 - 6.2, y: sy + 9.5 - 6.8, width: 12.4, height: 13.6))  // Santa
                line([s(0, 11), s(-11, 9)], 2.4)
                use(skin)
                blob(CGRect(x: sx + 0.5 - 3.1, y: sy + 18 - 3.1, width: 6.2, height: 6.2))
                use(snowWhite)
                blob(CGRect(x: sx - 1 - 2.2, y: sy + 15.5 - 2.2, width: 4.4, height: 4.4))   // beard
                use(red)
                poly([s(-2.2, 19.5), s(3.4, 20), s(8.5, 23.8), s(2, 22.6)])                   // hat
                use(snowWhite)
                blob(CGRect(x: sx + 9 - 1.3, y: sy + 23.6 - 1.3, width: 2.6, height: 2.6))

                use(sleighRed)
                ctx.beginPath()
                ctx.move(to: s(-17, -4))
                ctx.addLine(to: s(21, -4))
                ctx.addCurve(to: s(25, 13), control1: s(25, -2), control2: s(23, 8))
                ctx.addLine(to: s(19, 9))
                ctx.addLine(to: s(12, 3))
                ctx.addLine(to: s(-8, 3))
                ctx.addQuadCurve(to: s(-22, 12), control: s(-17, 4))
                ctx.addQuadCurve(to: s(-17, -4), control: s(-23, 2))
                ctx.closePath()
                if grow > 0 {
                    ctx.setLineWidth(grow)
                    ctx.drawPath(using: .fillStroke)
                } else {
                    ctx.fillPath()
                }
                if mono == nil {
                    use(gold)
                    line([s(-15, -1.5), s(20, -1.5)], 0.9)                                    // trim
                }
            }
            pass(1.6, RGBA(0x04050D, 0.95))
            pass(0, nil)
        }
    }

    static func sparkle(scale: CGFloat) -> Bitmap {
        makeBitmap(14, 14, scale: max(scale, 1.5)) { ctx in
            let c = P(7, 7)
            drawGlow(ctx, at: c, radius: 7, color: RGBA(0xFFD98A), alpha: 0.8)
            fillPoly(ctx, [P(7, 12.5), P(7.9, 7.9), P(12.5, 7), P(7.9, 6.1), P(7, 1.5), P(6.1, 6.1), P(1.5, 7), P(6.1, 7.9)], RGBA(0xFFF6D8))
        }
    }
}
