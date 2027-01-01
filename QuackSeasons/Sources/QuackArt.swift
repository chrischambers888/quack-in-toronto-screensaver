import AppKit
import QuartzCore
import CoreText

/// Quack: a small grey terry-cloth beanbag duck who has been loved rather hard. His head has
/// lost its stuffing and flops about like an empty hood, his bill is far too big and droops
/// over his chest, his wings hang like flippers, and there is a little worn hole in his back.
///
/// He is drawn as separate parts (body, head, bill, wings, feet) so that he can be posed and
/// animated: every part is its own layer, hinged where the real one is sewn on.
/// All measurements are in "quack units"; he stands about 38 of them tall, with the origin
/// on the ground between his feet.
enum QuackArt {

    static let ink = RGBA(0x10142A)
    static let greyTop = RGBA(0xC9CED4), greyBottom = RGBA(0x8D94A8), greyFold = RGBA(0x5F6780)
    static let yellowTop = RGBA(0xF9D84E), yellowBottom = RGBA(0xD6A42E), yellowSeam = RGBA(0xA9781C)

    // MARK: Parts

    struct Part {
        let bmp: Bitmap
        let origin: CGPoint                       // where the part's hinge sits on its canvas
        func layer(at joint: CGPoint) -> CALayer {
            let l = imageLayer(bmp, origin: .zero)
            l.anchorPoint = CGPoint(x: origin.x / max(bmp.size.width, 0.01), y: origin.y / max(bmp.size.height, 0.01))
            l.position = joint
            return l
        }
    }

    /// Draws a part. `box` is its extent in coordinates whose origin is the hinge.
    static func part(_ box: CGRect, scale: CGFloat, _ draw: (CGContext) -> Void) -> Part {
        let bmp = makeBitmap(box.width, box.height, scale: scale, tone: Light.figure) { ctx in
            ctx.translateBy(x: -box.minX, y: -box.minY)
            draw(ctx)
        }
        return Part(bmp: bmp, origin: P(-box.minX, -box.minY))
    }

    /// A smooth curve through `pts` (Catmull-Rom).
    static func smooth(_ pts: [CGPoint], closed: Bool = true) -> CGPath {
        let path = CGMutablePath()
        let n = pts.count
        guard n > 2 else {
            path.addLines(between: pts)
            return path
        }
        func at(_ i: Int) -> CGPoint { closed ? pts[((i % n) + n) % n] : pts[max(0, min(n - 1, i))] }
        path.move(to: pts[0])
        for i in 0..<(closed ? n : n - 1) {
            let p0 = at(i - 1), p1 = at(i), p2 = at(i + 1), p3 = at(i + 2)
            path.addCurve(to: p2, control1: P(p1.x + (p2.x - p0.x) / 6, p1.y + (p2.y - p0.y) / 6),
                          control2: P(p2.x - (p3.x - p1.x) / 6, p2.y - (p3.y - p1.y) / 6))
        }
        if closed { path.closeSubpath() }
        return path
    }

    static func ellipse(_ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, rot: CGFloat = 0) -> CGPath {
        var t = CGAffineTransform(translationX: c.x, y: c.y).rotated(by: rot)
        return CGPath(ellipseIn: R(-rx, -ry, rx * 2, ry * 2), transform: &t)
    }

    /// A dark edge round a group of shapes, so he reads against bright windows and dark walls alike.
    static func outline(_ ctx: CGContext, _ paths: [CGPath], width: CGFloat = 0.62) {
        ctx.setStrokeColor(ink.cg)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        ctx.setLineWidth(width * 2)
        for p in paths {
            ctx.addPath(p)
            ctx.strokePath()
        }
    }

    /// Fills the union of `paths` with terry cloth: a soft gradient, light from the upper left,
    /// shadow underneath, and a scatter of tiny loops of pile.
    static func cloth(_ ctx: CGContext, _ paths: [CGPath], box: CGRect, top: RGBA, bottom: RGBA, seed: UInt64, extra: (() -> Void)? = nil) {
        ctx.saveGState()
        for p in paths { ctx.addPath(p) }
        ctx.clip()
        ctx.drawLinearGradient(makeGradient([(0, bottom), (0.55, top.mix(bottom, 0.25)), (1, top)]),
                               start: P(0, box.minY), end: P(0, box.maxY), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        drawGlow(ctx, at: P(box.minX + box.width * 0.3, box.maxY - box.height * 0.22), radius: box.width * 0.55,
                 color: .white, alpha: 0.22, additive: false)
        drawGlow(ctx, at: P(box.maxX - box.width * 0.12, box.minY + box.height * 0.1), radius: box.width * 0.6,
                 color: RGBA(0x39415E), alpha: 0.34, additive: false)
        var r = RNG(seed)
        let n = Int(box.width * box.height * 0.9)
        for _ in 0..<n {
            let p = P(r.range(box.minX, box.maxX), r.range(box.minY, box.maxY))
            fillCircle(ctx, p, r.range(0.16, 0.36), (r.chance(0.5) ? RGBA.white : RGBA(0x2A3050)).with(r.range(0.06, 0.16)))
        }
        extra?()
        ctx.restoreGState()
    }

    static func crease(_ ctx: CGContext, _ pts: [CGPoint], _ c: RGBA, _ w: CGFloat = 0.5) {
        ctx.addPath(smooth(pts, closed: false))
        ctx.setStrokeColor(c.cg)
        ctx.setLineWidth(w)
        ctx.setLineCap(.round)
        ctx.strokePath()
    }

    static func eye(_ ctx: CGContext, _ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, rot: CGFloat) {
        ctx.addPath(ellipse(c, rx + 0.25, ry + 0.25, rot: rot))
        ctx.setFillColor(greyFold.with(0.55).cg)                               // the dent the stitching pulls in the pile
        ctx.fillPath()
        ctx.addPath(ellipse(c, rx, ry, rot: rot))
        ctx.setFillColor(RGBA(0x0B0C14).cg)
        ctx.fillPath()
        fillCircle(ctx, P(c.x - rx * 0.3, c.y + ry * 0.36), rx * 0.26, RGBA(0x8E98B8, 0.7))
    }

    // ---- seen from the front (or the back) ----

    static let bodyShapes: [CGPath] = [ellipse(P(0, 13.5), 13.8, 11), ellipse(P(0.4, 21), 10.8, 8.2)]

    static func bodyFront(scale: CGFloat, back: Bool) -> Part {
        part(R(-16, 0, 32, 31), scale: scale) { ctx in
            outline(ctx, bodyShapes)
            cloth(ctx, bodyShapes, box: R(-14, 2.5, 28, 27), top: greyTop, bottom: greyBottom, seed: back ? 11 : 12) {
                if back {
                    crease(ctx, [P(0.4, 28), P(-0.3, 18), P(0.5, 8), P(0, 3)], greyFold.with(0.6), 0.45)   // seam down the back
                    ctx.addPath(smooth([P(4.6, 18.6), P(5.6, 19.2), P(6.6, 18.4), P(6.4, 17.2), P(5.2, 16.8), P(4.4, 17.6)]))
                    ctx.setFillColor(RGBA(0x1A1C2A).cg)                                                   // the worn hole
                    ctx.fillPath()
                    crease(ctx, [P(4.0, 19.4), P(5.6, 20.0), P(7.2, 19.0)], greyFold.with(0.5), 0.35)
                } else {
                    crease(ctx, [P(-9.5, 22), P(-11.5, 14), P(-9, 6)], greyFold.with(0.35), 0.4)           // side seams of the sack
                    crease(ctx, [P(10, 21.5), P(12, 14), P(9.5, 6)], greyFold.with(0.35), 0.4)
                }
            }
            if back {                                                                                     // a stub of a tail
                let tail = smooth([P(-3.2, 6.6), P(0, 8.4), P(3.2, 6.6), P(1.6, 3.4), P(0, 2.2), P(-1.6, 3.4)])
                outline(ctx, [tail], width: 0.45)
                cloth(ctx, [tail], box: R(-3.5, 2, 7, 6.6), top: greyTop, bottom: greyBottom.mix(greyTop, 0.3), seed: 13)
            }
        }
    }

    static func wing(scale: CGFloat, left: Bool) -> Part {
        // hinge at the shoulder; the flap hangs down and a little outward
        let sx: CGFloat = left ? -1 : 1
        let shape = ellipse(P(sx * 1.7, -7.2), left ? 4.1 : 3.6, left ? 8.9 : 8.0, rot: sx * -0.28)
        return part(R(-8, -18, 16, 20), scale: scale) { ctx in
            outline(ctx, [shape])
            cloth(ctx, [shape], box: R(-7, -17, 14, 18), top: greyTop, bottom: greyBottom, seed: left ? 21 : 22) {
                crease(ctx, [P(sx * 0.8, -2), P(sx * 2.2, -8), P(sx * 3.4, -14)], greyFold.with(0.4), 0.4)
            }
        }
    }

    static func footFront(scale: CGFloat) -> Part {
        // hinge at the ankle; toes pointing down the screen, toward us
        let shape = smooth([P(-3.2, 0.4), P(-5.4, -4.6), P(-5.6, -7.6), P(-3.8, -8.9), P(-1.9, -7.8), P(0, -9.1), P(1.9, -7.8),
                            P(3.8, -8.9), P(5.6, -7.6), P(5.4, -4.6), P(3.2, 0.4)])
        return part(R(-7, -10.5, 14, 12), scale: scale) { ctx in
            outline(ctx, [shape])
            cloth(ctx, [shape], box: R(-6, -9.5, 12, 10), top: yellowTop, bottom: yellowBottom, seed: 31) {
                crease(ctx, [P(-1.9, -7.4), P(-1.5, -5), P(-1.2, -2.6)], yellowSeam.with(0.75), 0.45)
                crease(ctx, [P(1.9, -7.4), P(1.5, -5), P(1.2, -2.6)], yellowSeam.with(0.75), 0.45)
            }
        }
    }

    static let headFrontShape = smooth([P(-10.5, -1.5), P(-13.4, 2.6), P(-12.6, 7.6), P(-8.6, 11.4), P(-3.2, 12.4), P(2.4, 11.4),
                                        P(8, 9.6), P(12.8, 6.6), P(15.2, 2.6), P(14.8, -1.8), P(12.2, -4.2),
                                        P(8.6, -2.8), P(3, -1.8), P(-4, -2.0)])

    /// The head: an empty, lopsided hood. Hinge at the neck.
    static func headFront(scale: CGFloat, back: Bool) -> Part {
        part(R(-16, -6.5, 33.5, 21.5), scale: scale) { ctx in
            outline(ctx, [headFrontShape])
            cloth(ctx, [headFrontShape], box: R(-14, -5, 30.5, 18), top: greyTop, bottom: greyBottom.mix(greyTop, 0.2), seed: back ? 41 : 42) {
                crease(ctx, [P(-2.6, 12.0), P(-1.8, 10.4), P(-0.6, 9.2)], greyFold.with(0.55), 0.5)           // the pinch on top
                crease(ctx, [P(8.6, 9.2), P(11.8, 5.6), P(12.6, 0.8), P(11.6, -3.0)], greyFold.with(0.5), 0.5) // where it folds over
                crease(ctx, [P(-12.0, 6.2), P(-10.6, 4.6), P(-10.0, 2.8)], greyFold.with(0.4), 0.4)
                if back {
                    crease(ctx, [P(-6, 8.6), P(-2, 4), P(2, 1), P(7, -1)], greyFold.with(0.45), 0.5)
                    crease(ctx, [P(2, 9.4), P(4, 5.4), P(3.4, 2)], greyFold.with(0.35), 0.4)
                }
            }
            if !back {
                eye(ctx, P(-7.2, 6.3), 1.55, 2.0, rot: 0.14)
                eye(ctx, P(6.9, 5.5), 1.4, 1.82, rot: -0.22)
            }
        }
    }

    /// The bill, seen from the front: a great yellow spade hanging down over his chest. Hinge at the top.
    static func billFront(scale: CGFloat) -> Part {
        // Drawn to these proportions, then taken in: it is a big bill, but not as big as all that.
        func b(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(x * 0.8, y * 0.72) }
        let shape = smooth([b(-7.0, 0.4), b(-8.4, -4.4), b(-7.6, -9.4), b(-3.6, -13.0), b(2.4, -13.8), b(7.2, -11.4),
                            b(9.2, -6.6), b(8.4, -1.4), b(6.6, 0.6), b(0, 1.4)])
        return part(R(-10.5, -16.5, 21.5, 19.5), scale: scale) { ctx in
            outline(ctx, [shape])
            cloth(ctx, [shape], box: R(-7.5, -11.5, 15.5, 13.5), top: yellowTop, bottom: yellowBottom, seed: 51) {
                crease(ctx, [b(-7.4, -8.4), b(-3.6, -11.0), b(1.6, -11.8), b(6.4, -10.0), b(8.7, -6.8)], yellowSeam.with(0.85), 0.5)   // the lower lip
                crease(ctx, [b(-6.7, -7.6), b(-3.4, -10.0), b(1.6, -10.8), b(6.0, -9.1)], RGBA(0xFFF0A8, 0.5), 0.38)
                crease(ctx, [b(1.1, -11.8), b(1.3, -12.8), b(1.5, -13.8)], yellowSeam.with(0.8), 0.42)
            }
            crease(ctx, [b(-2.7, -2.0), b(-2.5, -3.4), b(-2.2, -4.8)], ink.with(0.9), 0.48)              // stitched nostrils
            crease(ctx, [b(3.3, -1.6), b(3.7, -2.9), b(3.8, -4.2)], ink.with(0.9), 0.48)
        }
    }

    // ---- seen from the side, facing right ----

    static func bodySide(scale: CGFloat) -> Part {
        let shapes = [ellipse(P(-0.5, 13), 12.8, 11.2), ellipse(P(2.6, 20.6), 9.2, 8.0)]
        let tail = smooth([P(-10.6, 11.2), P(-14.6, 8.2), P(-17.4, 5.4), P(-14.2, 4.6), P(-10.2, 4.8)])
        return part(R(-19, 0, 34, 31), scale: scale) { ctx in
            outline(ctx, [tail] + shapes)
            cloth(ctx, [tail] + shapes, box: R(-18, 1.5, 32, 28), top: greyTop, bottom: greyBottom, seed: 61) {
                crease(ctx, [P(-4.5, 24.5), P(-7.5, 16), P(-5.5, 6), P(-3.5, 2.6)], greyFold.with(0.45), 0.45)      // seams of the sack
                crease(ctx, [P(7.5, 24), P(9.8, 15), P(8, 6)], greyFold.with(0.3), 0.4)
                ctx.addPath(smooth([P(-8.4, 17.4), P(-7.5, 18.1), P(-6.5, 17.5), P(-6.6, 16.3), P(-7.7, 15.9), P(-8.5, 16.6)]))
                ctx.setFillColor(RGBA(0x1A1C2A).cg)                                                             // the worn hole
                ctx.fillPath()
            }
        }
    }

    static func wingSide(scale: CGFloat) -> Part {
        let shape = smooth([P(-3.0, 0.6), P(-5.8, -4.6), P(-6.6, -10.4), P(-5.0, -14.8), P(-1.6, -15.6), P(1.8, -13.6),
                            P(3.0, -8.2), P(2.6, -2.8), P(1.2, 0.8)])
        return part(R(-9, -19.5, 14.5, 22), scale: scale) { ctx in
            outline(ctx, [shape])
            cloth(ctx, [shape], box: R(-8, -18.5, 12.5, 20), top: greyTop, bottom: greyBottom, seed: 71) {
                crease(ctx, [P(-1.4, -2), P(-2.8, -9), P(-3.4, -15.6)], greyFold.with(0.45), 0.45)
                crease(ctx, [P(1.0, -3), P(0.6, -9.4), P(-0.4, -15)], greyFold.with(0.3), 0.4)
            }
        }
    }

    static func footSide(scale: CGFloat) -> Part {
        let shape = smooth([P(-2.4, 0.8), P(-1.4, -3.3), P(4, -4.4), P(10.6, -4.3), P(12.8, -3.2), P(12.3, -1.5), P(8, -0.1), P(2.6, 1.6)])
        return part(R(-4, -5.8, 18.4, 8.8), scale: scale) { ctx in
            outline(ctx, [shape])
            cloth(ctx, [shape], box: R(-3, -5, 16.5, 7), top: yellowTop, bottom: yellowBottom, seed: 81) {
                crease(ctx, [P(7.4, -0.8), P(9.4, -2.2), P(11.4, -3.0)], yellowSeam.with(0.7), 0.4)
                crease(ctx, [P(5.6, -1.6), P(7.6, -3.0), P(9.6, -3.8)], yellowSeam.with(0.55), 0.4)
            }
        }
    }

    static let headSideShape = smooth([P(-6.4, -2.6), P(-10.8, -1.6), P(-10.6, 3.2), P(-6.6, 7.4), P(-0.6, 9.6), P(5.6, 9.4),
                                       P(9.8, 7), P(11.6, 3.4), P(10.4, 0), P(5.6, -2.2), P(0, -2.8)])

    static func headSide(scale: CGFloat) -> Part {
        part(R(-12, -5.5, 26, 18.5), scale: scale) { ctx in
            outline(ctx, [headSideShape])
            cloth(ctx, [headSideShape], box: R(-10.5, -4, 23, 16), top: greyTop, bottom: greyBottom.mix(greyTop, 0.2), seed: 91) {
                crease(ctx, [P(-4.6, 8.4), P(-1.4, 4.8), P(-2.4, 0.6), P(-4.2, -1.8)], greyFold.with(0.55), 0.5)     // the hood, collapsed
                crease(ctx, [P(2.6, 10.2), P(4.2, 7.4), P(4.0, 5.4)], greyFold.with(0.4), 0.4)
                crease(ctx, [P(-8.2, 3.6), P(-6.4, 2.2), P(-5.6, 0.4)], greyFold.with(0.4), 0.4)
            }
            eye(ctx, P(6.5, 5.2), 1.45, 1.9, rot: -0.15)
        }
    }

    static func billSide(scale: CGFloat) -> Part {
        func b(_ x: CGFloat, _ y: CGFloat) -> CGPoint { P(x * 0.74, y * 0.86) }
        let shape = smooth([b(-1.8, 2.8), b(4.4, 3.6), b(10.8, 2.3), b(14.6, -0.5), b(14.3, -3.1), b(10.6, -4.6), b(4, -4.6), b(-1.6, -3.4)])
        return part(R(-3.5, -6.2, 20, 11.4), scale: scale) { ctx in
            outline(ctx, [shape])
            cloth(ctx, [shape], box: R(-2, -4.6, 13.6, 8.4), top: yellowTop, bottom: yellowBottom, seed: 101) {
                crease(ctx, [b(-0.8, -0.9), b(6, -1.5), b(11.4, -1.9), b(14.2, -2.1)], yellowSeam.with(0.85), 0.48)   // the mouth
                crease(ctx, [b(0, -0.2), b(6, -0.8), b(11.2, -1.2)], RGBA(0xFFF0A8, 0.5), 0.34)
            }
            crease(ctx, [b(3.4, 1.9), b(4.3, 1.7), b(5.1, 1.4)], ink.with(0.9), 0.48)
        }
    }

    // ---- things he wears and carries ----

    static func toque(scale: CGFloat) -> Part {
        // sits on top of the head; hinge at the middle of the brim
        let dome = smooth([P(-9.6, 0), P(-9.2, 4.6), P(-5.6, 8.4), P(0, 9.6), P(5.6, 8.4), P(9.2, 4.6), P(9.6, 0)])
        return part(R(-12, -2.6, 24, 17), scale: scale) { ctx in
            let pom = ellipse(P(0.6, 11.4), 2.9, 2.9)
            let band = CGPath(roundedRect: R(-10.6, -1.6, 21.2, 4.2), cornerWidth: 1.8, cornerHeight: 1.8, transform: nil)
            outline(ctx, [dome, pom, band], width: 0.5)
            cloth(ctx, [dome], box: R(-10, 0, 20, 10), top: RGBA(0xE0303A), bottom: RGBA(0xA81C28), seed: 111) {
                ctx.setFillColor(RGBA(0x7A1018, 0.45).cg)
                var x: CGFloat = -9
                while x < 10 {
                    ctx.fill(R(x, 0, 0.5, 10))
                    x += 1.9
                }
            }
            cloth(ctx, [band], box: R(-10.6, -1.6, 21.2, 4.2), top: RGBA(0xFAFAFA), bottom: RGBA(0xC6CCDC), seed: 112)
            cloth(ctx, [pom], box: R(-2.4, 8.4, 6, 6), top: RGBA(0xFFFFFF), bottom: RGBA(0xC6CCDC), seed: 113)
        }
    }

    static func snowCap(scale: CGFloat) -> Part {
        let pile = smooth([P(-9.5, 0), P(-8.6, 2.8), P(-5, 4.6), P(-1.6, 3.8), P(1.2, 5.4), P(5.4, 4.4), P(8.6, 2.4), P(9.6, 0), P(4, -1), P(-4, -1)])
        return part(R(-11.5, -2.5, 23, 9.5), scale: scale) { ctx in
            outline(ctx, [pile], width: 0.4)
            cloth(ctx, [pile], box: R(-10, -1.2, 20, 7), top: RGBA(0xFFFFFF), bottom: RGBA(0xBCC8EA), seed: 121)
        }
    }

    /// A knitted scarf. `side` draws it for the side view, with the end streaming out behind.
    static func scarf(scale: CGFloat, side: Bool) -> Part {
        let red = RGBA(0xD8242F), cream = RGBA(0xF4EEDC)
        func stripes(_ ctx: CGContext, _ box: CGRect, vertical: Bool) {
            var k = 0
            var v: CGFloat = vertical ? box.minY : box.minX
            let end = vertical ? box.maxY : box.maxX
            while v < end {
                let rc = vertical ? R(box.minX, v, box.width, 1.6) : R(v, box.minY, 1.6, box.height)
                fillRect(ctx, rc, k % 2 == 0 ? red : cream)
                v += 1.6
                k += 1
            }
        }
        if side {
            let band = smooth([P(-9, -1.6), P(-9.4, 1.4), P(-2, 2.6), P(7, 2.2), P(7.6, -1.2), P(0, -2.6)])
            let tail = smooth([P(-7.4, 1.2), P(-13, 2.4), P(-19.5, 0.4), P(-19.8, -3.4), P(-13.4, -2.6), P(-7.8, -2.4)])
            return part(R(-22, -6, 31.5, 11), scale: scale) { ctx in
                outline(ctx, [tail, band], width: 0.45)
                for (shape, box) in [(tail, R(-21, -5, 15, 9)), (band, R(-10, -3, 18, 6))] {
                    ctx.saveGState()
                    ctx.addPath(shape)
                    ctx.clip()
                    stripes(ctx, box, vertical: false)
                    fillRect(ctx, R(box.minX, box.minY, box.width, box.height * 0.4), RGBA(0x200814, 0.2))
                    ctx.restoreGState()
                }
            }
        }
        let band = smooth([P(-11.4, -1.8), P(-11.6, 1.8), P(0, 2.9), P(11.6, 1.8), P(11.4, -1.8), P(0, -0.8)])
        let tail = smooth([P(-9.8, 0.6), P(-5.6, 0.2), P(-5.2, -8), P(-6.4, -12.4), P(-10.6, -12.2), P(-10.8, -6)])
        return part(R(-13.5, -14.5, 27, 19), scale: scale) { ctx in
            outline(ctx, [tail, band], width: 0.45)
            for (shape, box, vertical) in [(tail, R(-11.5, -13.5, 7, 15), true), (band, R(-12.5, -2.5, 25, 6), false)] {
                ctx.saveGState()
                ctx.addPath(shape)
                ctx.clip()
                stripes(ctx, box, vertical: vertical)
                fillRect(ctx, R(box.minX, box.minY, box.width, vertical ? 1.6 : box.height * 0.4), RGBA(0x200814, 0.2))
                ctx.restoreGState()
            }
        }
    }

    enum Item: CaseIterable { case bag, baguette, cup, books, present, stick, tree, flowers, pizza, teddy, record }

    /// Something to carry home. Hinge where he holds it.
    static func item(_ kind: Item, scale: CGFloat) -> Part {
        switch kind {
        case .bag:
            return part(R(-6.5, -13.5, 13, 16), scale: scale) { ctx in
                let bag = CGPath(rect: R(-5.2, -12.6, 10.4, 10.4), transform: nil)
                outline(ctx, [bag], width: 0.45)
                vGradient(ctx, R(-5.2, -12.6, 10.4, 10.4), [(0, RGBA(0xA81C28)), (1, RGBA(0xE0303A))])
                fillRect(ctx, R(2.6, -12.6, 2.6, 10.4), RGBA(0x200814, 0.22))
                Env.dressing.motif(ctx, P(-0.6, -7.4), 2.4, RGBA(0xFFFFFF, 0.95))
                crease(ctx, [P(-2.8, -2.2), P(-2.2, 0.8), P(0, 1.6), P(2.2, 0.8), P(2.8, -2.2)], RGBA(0xF4EEDC), 0.6)
            }
        case .baguette:
            return part(R(-6, -12.5, 13.5, 24.5), scale: scale) { ctx in
                for (dx, rot) in [(CGFloat(-1.4), CGFloat(0.16)), (CGFloat(1.6), CGFloat(-0.12))] {
                    let loaf = ellipse(P(dx + 1, 2.4), 1.7, 8.6, rot: rot)
                    outline(ctx, [loaf], width: 0.4)
                    cloth(ctx, [loaf], box: R(-4, -7, 10, 19), top: RGBA(0xE8B868), bottom: RGBA(0xB4762E), seed: 131)
                }
                let bag = smooth([P(-4.6, -11.6), P(-4.2, -1.6), P(0.6, -0.6), P(5.4, -1.6), P(5.0, -11.6)])
                outline(ctx, [bag], width: 0.45)
                cloth(ctx, [bag], box: R(-5, -12, 11, 12), top: RGBA(0xD8C098), bottom: RGBA(0xA88C60), seed: 132)
            }
        case .cup:
            return part(R(-4.5, -6.5, 9, 16.5), scale: scale) { ctx in
                crease(ctx, [P(-0.8, 3.2), P(0.6, 5.2), P(-0.6, 7.2), P(0.4, 9.2)], RGBA(0xFFFFFF, 0.6), 0.6)         // steam
                crease(ctx, [P(1.4, 3.0), P(2.4, 4.8), P(1.4, 6.4)], RGBA(0xFFFFFF, 0.45), 0.5)
                let cup = smooth([P(-3.0, 2.4), P(-2.3, -5.4), P(2.3, -5.4), P(3.0, 2.4)])
                outline(ctx, [cup], width: 0.45)
                cloth(ctx, [cup], box: R(-3.2, -5.6, 6.4, 8.2), top: RGBA(0xE0303A), bottom: RGBA(0xA81C28), seed: 141)
                fillRound(ctx, R(-3.5, 1.8, 7, 1.5), 0.7, RGBA(0xFAFAFA))
                fillRect(ctx, R(-2.6, -2.6, 5.2, 2.4), RGBA(0xF4EEDC))
            }
        case .books:
            return part(R(-7, -9.5, 14, 11.5), scale: scale) { ctx in
                let covers = [RGBA(0x2A6A3A), RGBA(0x8A2A2A), RGBA(0x1F4A6A)]
                for i in 0..<3 {
                    let rc = R(-5.6 + CGFloat(i) * 0.5, -8.6 + CGFloat(i) * 2.9, 11 - CGFloat(i) * 0.8, 2.9)
                    outline(ctx, [CGPath(rect: rc, transform: nil)], width: 0.4)
                    fillRect(ctx, rc, covers[i])
                    fillRect(ctx, R(rc.maxX - 1.4, rc.minY + 0.5, 1.4, rc.height - 1), RGBA(0xF4EEDC))
                }
                fillRect(ctx, R(-0.5, -8.6, 1.0, 8.7), RGBA(0xD8242F))
            }
        case .present:
            return part(R(-6.5, -10.5, 13, 14), scale: scale) { ctx in
                let box = CGPath(rect: R(-5.4, -9.6, 10.8, 9), transform: nil)
                outline(ctx, [box], width: 0.45)
                vGradient(ctx, R(-5.4, -9.6, 10.8, 9), [(0, RGBA(0x18703A)), (1, RGBA(0x2A9A54))])
                fillRect(ctx, R(-1.0, -9.6, 2.0, 9), RGBA(0xF2D060))
                fillRect(ctx, R(-5.4, -6.0, 10.8, 1.8), RGBA(0xF2D060))
                ShopArt.bow(ctx, P(0, 0.4), 2.4)
            }
        case .stick:
            return part(R(-5, -15, 14, 44), scale: scale) { ctx in
                ctx.setLineCap(.round)
                strokeLine(ctx, [P(0, 27.4), P(0.6, -12.2), P(7.4, -13.6)], ink, 2.3)
                strokeLine(ctx, [P(0, 27.4), P(0.6, -12.2)], RGBA(0xD8B078), 1.2)
                strokeLine(ctx, [P(0.6, -12.2), P(7.4, -13.6)], RGBA(0x1A1A22), 1.5)
                strokeLine(ctx, [P(0, 27.4), P(0.1, 23.4)], RGBA(0x1A1A22), 1.3)
                ctx.setLineCap(.butt)
            }
        case .tree:
            return part(R(-8, -3, 16, 27), scale: scale) { ctx in
                fillRect(ctx, R(-0.9, -2.2, 1.8, 5), RGBA(0x3A2414))
                for i in 0..<4 {
                    let y0 = 1.6 + CGFloat(i) * 4.6
                    let w = 6.8 - CGFloat(i) * 1.5
                    let tier = smooth([P(-w, y0), P(0, y0 + 8.6), P(w, y0)], closed: true)
                    outline(ctx, [tier], width: 0.4)
                    cloth(ctx, [tier], box: R(-7, y0, 14, 9), top: RGBA(0x1C7A44), bottom: RGBA(0x0F4A2C), seed: 151 + UInt64(i))
                }
                for (p, c) in [(P(-3, 4.6), RGBA(0xFF4B4B)), (P(2.4, 7.8), RGBA(0xFFCF3D)), (P(-1.2, 11.4), RGBA(0x4AA8FF)), (P(1.6, 15), RGBA(0xFF4B4B))] {
                    fillCircle(ctx, p, 0.9, c)
                }
                fillPoly(ctx, starPoints(P(0, 22.4), 2.2, 0.9), RGBA(0xFFE680))
            }
        case .flowers:
            return part(R(-6.5, -8.5, 13, 17), scale: scale) { ctx in
                if Env.holiday != .christmas {
                    var r = RNG(163)
                    outline(ctx, [ellipse(P(0, -1.8), 3.9, 3.7), CGPath(rect: R(-2, -7.5, 4, 3), transform: nil)], width: 0.45)
                    Env.dressing.bloom(ctx, P(0, -7.6), 4.6, rng: &r)
                    return
                }
                let pot = smooth([P(-3.6, -1.6), P(-2.8, -7.6), P(2.8, -7.6), P(3.6, -1.6)])
                outline(ctx, [pot], width: 0.45)
                cloth(ctx, [pot], box: R(-4, -8, 8, 7), top: RGBA(0xF2D060), bottom: RGBA(0xB88A28), seed: 161)
                var r = RNG(162)
                ShopArt.poinsettia(ctx, P(0, -3.4), 4.6, rng: &r)
            }
        case .pizza:
            return part(R(-10, -3.5, 20, 6.5), scale: scale) { ctx in
                let box = CGPath(rect: R(-9, -2.4, 18, 3.6), transform: nil)
                outline(ctx, [box], width: 0.45)
                fillRect(ctx, R(-9, -2.4, 18, 3.6), RGBA(0xE8DCC0))
                fillRect(ctx, R(-9, -2.4, 18, 1.1), RGBA(0xB8A888))
                fillRect(ctx, R(-3, -0.9, 6, 1.4), RGBA(0xD8242F))
            }
        case .teddy:
            return part(R(-6, -11.5, 12, 14), scale: scale) { ctx in
                let shapes = [ellipse(P(0, -6.6), 3.6, 3.9), ellipse(P(0, -1.4), 2.9, 2.8), ellipse(P(-2.4, 0.9), 1.1, 1.1), ellipse(P(2.4, 0.9), 1.1, 1.1),
                              ellipse(P(-3.6, -6), 1.3, 1.6), ellipse(P(3.6, -6), 1.3, 1.6)]
                outline(ctx, shapes, width: 0.4)
                cloth(ctx, shapes, box: R(-5.2, -10.6, 10.4, 13), top: RGBA(0xB8824A), bottom: RGBA(0x7A5028), seed: 171)
                fillCircle(ctx, P(0, -2.0), 1.3, RGBA(0xE0C090))
                fillCircle(ctx, P(-1.1, -0.8), 0.4, ink)
                fillCircle(ctx, P(1.1, -0.8), 0.4, ink)
                ShopArt.bow(ctx, P(0, -3.9), 1.3)
            }
        case .record:
            return part(R(-7, -11.5, 14, 13.5), scale: scale) { ctx in
                let sleeve = CGPath(rect: R(-5.8, -10.6, 11.6, 11.6), transform: nil)
                outline(ctx, [sleeve], width: 0.45)
                vGradient(ctx, R(-5.8, -10.6, 11.6, 11.6), [(0, RGBA(0x24407E)), (1, RGBA(0x3A66B8))])
                fillCircle(ctx, P(0, -4.8), 4.2, RGBA(0x0C0C12))
                fillCircle(ctx, P(0, -4.8), 1.5, RGBA(0xE0303A))
                fillCircle(ctx, P(0, -4.8), 0.4, RGBA(0xF4EEDC))
            }
        }
    }

    /// What Quack makes when he makes a snowman. Hinge at the bottom.
    static func snowDuck(scale: CGFloat) -> Part {
        part(R(-14, -1, 28, 30), scale: scale) { ctx in
            let body = ellipse(P(0, 8.4), 9.6, 8.6), head = ellipse(P(0.8, 19.6), 8.2, 4.8, rot: -0.14)
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(-8, 11), P(-12.6, 6)], RGBA(0x2A1C14), 0.8)                // twig wings
            strokeLine(ctx, [P(8, 11), P(12.6, 7)], RGBA(0x2A1C14), 0.8)
            outline(ctx, [body, head], width: 0.45)
            cloth(ctx, [body, head], box: R(-10, 0, 20, 25), top: RGBA(0xFFFFFF), bottom: RGBA(0xAEBBE4), seed: 181)
            let bill = smooth([P(-4.4, 18.6), P(-5, 14.6), P(-2.2, 11.6), P(1.8, 11.2), P(5, 13.6), P(5.2, 18.2), P(0.4, 19.2)])
            outline(ctx, [bill], width: 0.4)
            cloth(ctx, [bill], box: R(-5.5, 11, 11, 8.4), top: RGBA(0xF9B84E), bottom: RGBA(0xD6842E), seed: 182)
            fillCircle(ctx, P(-4.2, 21.4), 0.95, RGBA(0x0B0C14))
            fillCircle(ctx, P(4.6, 20.4), 0.9, RGBA(0x0B0C14))
            for dx: CGFloat in [-4.6, 4.6] { fillEllipse(ctx, R(dx - 2.6, -0.4, 5.2, 2.2), RGBA(0xF9B84E)) }
        }
    }

    static let snowTop = RGBA(0xFFFFFF), snowBottom = RGBA(0xAEBBE4)

    /// A snowman in four helpings, bottom to top, all hinged at the same spot on the ground:
    /// the base, the middle (with twig arms and coal buttons), the head, and his hat and scarf.
    static func snowmanParts(scale: CGFloat) -> [Part] {
        let box = R(-17, -1, 34, 44)
        let twig = RGBA(0x2A1C14), coal = RGBA(0x0B0C14)
        let base = part(box, scale: scale) { ctx in
            let b = ellipse(P(0, 8.2), 9.0, 8.4)
            outline(ctx, [b], width: 0.45)
            cloth(ctx, [b], box: R(-9, 0, 18, 17), top: snowTop, bottom: snowBottom, seed: 201)
        }
        let middle = part(box, scale: scale) { ctx in
            ctx.setLineCap(.round)
            for sx: CGFloat in [-1, 1] {
                strokeLine(ctx, [P(sx * 5, 20.4), P(sx * 13.4, 25.6)], twig, 0.9)
                strokeLine(ctx, [P(sx * 10.4, 23.8), P(sx * 12.6, 21.8)], twig, 0.6)
                strokeLine(ctx, [P(sx * 11.4, 24.4), P(sx * 13.6, 27.6)], twig, 0.6)
            }
            let b = ellipse(P(0, 19.6), 6.6, 6.2)
            outline(ctx, [b], width: 0.45)
            cloth(ctx, [b], box: R(-6.6, 13.4, 13.2, 12.4), top: snowTop, bottom: snowBottom, seed: 202)
            fillCircle(ctx, P(0.6, 21.6), 0.8, coal)
            fillCircle(ctx, P(0.6, 18.2), 0.8, coal)
        }
        let head = part(box, scale: scale) { ctx in
            let b = ellipse(P(0, 28.8), 4.9, 4.7)
            outline(ctx, [b], width: 0.45)
            cloth(ctx, [b], box: R(-4.9, 24.1, 9.8, 9.4), top: snowTop, bottom: snowBottom, seed: 203)
            fillCircle(ctx, P(-1.0, 30.2), 0.7, coal)
            fillCircle(ctx, P(2.4, 30.2), 0.7, coal)
            let carrot = smooth([P(0.8, 29.2), P(0.9, 27.6), P(8.4, 27.8)])
            outline(ctx, [carrot], width: 0.35)
            cloth(ctx, [carrot], box: R(0.8, 27.4, 7.8, 2), top: RGBA(0xFF9A3A), bottom: RGBA(0xE0701E), seed: 204)
            for (i, dx) in [CGFloat(-1.8), -0.4, 1.0, 2.4].enumerated() { fillCircle(ctx, P(dx, 26.4 - (i == 0 || i == 3 ? -0.4 : 0)), 0.38, coal) }
        }
        let dress = part(box, scale: scale) { ctx in
            let band = smooth([P(-5.2, 23.6), P(-5.4, 25.8), P(0, 26.6), P(5.4, 25.8), P(5.2, 23.6), P(0, 24.2)])
            let tail = smooth([P(-4.6, 24.4), P(-1.8, 24.2), P(-1.6, 19.4), P(-2.6, 17.2), P(-5.0, 17.4), P(-5.0, 20.6)])
            outline(ctx, [tail, band], width: 0.4)
            for shape in [tail, band] {
                ctx.saveGState()
                ctx.addPath(shape)
                ctx.clip()
                fillRect(ctx, R(-6, 16, 12, 12), RGBA(0x1F8A4A))
                var y: CGFloat = 16
                while y < 28 {
                    fillRect(ctx, R(-6, y, 12, 0.9), RGBA(0xF4EEDC))
                    y += 2.4
                }
                ctx.restoreGState()
            }
            let brim = CGPath(roundedRect: R(-5.2, 32.4, 10.4, 1.5), cornerWidth: 0.7, cornerHeight: 0.7, transform: nil)
            let crown = CGPath(rect: R(-3.4, 33.6, 6.8, 6.4), transform: nil)
            outline(ctx, [brim, crown], width: 0.4)
            ctx.setFillColor(RGBA(0x16161E).cg)
            ctx.addPath(brim)
            ctx.addPath(crown)
            ctx.fillPath()
            fillRect(ctx, R(-3.4, 34.2, 6.8, 1.5), RGBA(0xD8242F))
            drawSnow(ctx, along: [P(-3.6, 40), P(3.6, 40)], thick: 1.6, color: .white, seed: 205)
        }
        return [base, middle, head, dress]
    }

    /// The shape he leaves behind after lying in the snow and flapping. Hinge at its middle.
    /// Drawn as it would look on the ground from where we stand, so squashed flat.
    static func snowAngel(scale: CGFloat) -> Part {
        part(R(-17, -7, 34, 14), scale: scale) { ctx in
            ctx.scaleBy(x: 1, y: 0.44)
            func fan(_ c: CGPoint, _ r: CGFloat, _ a0: CGFloat, _ a1: CGFloat) -> CGPath {
                let p = CGMutablePath()
                p.move(to: c)
                p.addArc(center: c, radius: r, startAngle: a0, endAngle: a1, clockwise: false)
                p.closeSubpath()
                return p
            }
            let shapes: [CGPath] = [fan(P(-3.5, 0), 11, 0.7, 2.45), fan(P(-3.5, 0), 11, -2.45, -0.7),       // wings
                                    fan(P(4, 0), 11, -0.62, 0.62),                                         // feet
                                    ellipse(P(0.5, 0), 7.4, 4.2), ellipse(P(-10.6, 0), 3.6, 3.6)]           // body, head
            ctx.setStrokeColor(RGBA(0x7F93CE, 0.9).cg)
            ctx.setLineWidth(1.5)
            ctx.setLineJoin(.round)
            for p in shapes {
                ctx.addPath(p)
                ctx.strokePath()
            }
            ctx.setFillColor(RGBA(0xEEF3FF).cg)
            for p in shapes {
                ctx.addPath(p)
                ctx.fillPath()
            }
            ctx.setFillColor(RGBA(0x9FB2E4, 0.4).cg)
            ctx.addPath(ellipse(P(0.5, -0.6), 5.6, 2.6))
            ctx.fillPath()
        }
    }

    /// A snowball big enough to stand on. Hinge at its centre.
    static func bigSnowball(scale: CGFloat) -> Part {
        part(R(-16, -16, 32, 32), scale: scale) { ctx in
            let b = ellipse(.zero, 15, 15)
            outline(ctx, [b], width: 0.5)
            cloth(ctx, [b], box: R(-15, -15, 30, 30), top: snowTop, bottom: snowBottom, seed: 211) {
                // the lumps and seams that show it turning
                crease(ctx, [P(-11, 4), P(-4, 9), P(5, 8)], RGBA(0x7F93CE, 0.5), 0.6)
                crease(ctx, [P(2, -11), P(8, -5), P(9, 3)], RGBA(0x7F93CE, 0.45), 0.6)
                crease(ctx, [P(-9, -6), P(-3, -9)], RGBA(0x7F93CE, 0.4), 0.5)
                fillCircle(ctx, P(-5, -2), 1.1, RGBA(0x7F93CE, 0.3))
                fillCircle(ctx, P(6, 10), 0.9, RGBA(0x7F93CE, 0.3))
            }
        }
    }

    /// A drift deep enough to dive into. Hinge at the middle of its foot.
    static func snowHeap(scale: CGFloat) -> Part {
        let pile = smooth([P(-19, 0), P(-17, 4.4), P(-11.6, 9.0), P(-5, 12.6), P(1.6, 13.6), P(8, 11.6), P(14, 6.8), P(18, 3), P(19.5, 0), P(8, -1.6), P(-8, -1.6)])
        return part(R(-21, -3, 42, 18.5), scale: scale) { ctx in
            outline(ctx, [pile], width: 0.4)
            cloth(ctx, [pile], box: R(-19.5, -1.6, 39, 15.4), top: snowTop, bottom: RGBA(0x9FB2E4), seed: 221) {
                crease(ctx, [P(-12, 3), P(-5, 7), P(3, 7.6), P(10, 4.6)], RGBA(0x7F93CE, 0.4), 0.5)
            }
        }
    }

    // MARK: The kit: every part, drawn once per resolution

    final class Kit {
        let scale: CGFloat
        let bodyFront, bodyBack, wingL, wingR, footFront, headFront, headBack, billFront: Part
        let bodySide, wingSide, footSide, headSide, billSide: Part
        let shadow: Bitmap
        private var extras: [String: Part?] = [:]

        init(scale s: CGFloat) {
            scale = s
            bodyFront = QuackArt.bodyFront(scale: s, back: false)
            bodyBack = QuackArt.bodyFront(scale: s, back: true)
            wingL = QuackArt.wing(scale: s, left: true)
            wingR = QuackArt.wing(scale: s, left: false)
            footFront = QuackArt.footFront(scale: s)
            headFront = QuackArt.headFront(scale: s, back: false)
            headBack = QuackArt.headFront(scale: s, back: true)
            billFront = QuackArt.billFront(scale: s)
            bodySide = QuackArt.bodySide(scale: s)
            wingSide = QuackArt.wingSide(scale: s)
            footSide = QuackArt.footSide(scale: s)
            headSide = QuackArt.headSide(scale: s)
            billSide = QuackArt.billSide(scale: s)
            shadow = makeBitmap(44, 10, scale: min(s, 3)) { ctx in
                ctx.translateBy(x: 22, y: 5)
                ctx.scaleBy(x: 1, y: 0.22)
                drawGlow(ctx, at: .zero, radius: 21, color: RGBA(0x0A1030), alpha: 0.6, additive: false)
            }
        }

        func part(_ w: Wear, _ v: QuackView) -> Part? { part(w.name, v, w.make) }
        func part(_ c: Carry, _ v: QuackView) -> Part? { part(c.name, v, c.make) }
        private func part(_ name: String, _ v: QuackView, _ make: (QuackView, CGFloat) -> Part?) -> Part? {
            let key = "\(name)-\(v)"
            if let p = extras[key] { return p }
            let p = make(v, scale)
            extras[key] = .some(p)
            return p
        }
    }

    private static var kits: [Int: Kit] = [:]
    static func forgetKits() { kits.removeAll() }
    static func kit(scale: CGFloat) -> Kit {
        let key = Int(scale * 100)
        if let k = kits[key] { return k }
        let k = Kit(scale: scale)
        kits[key] = k
        return k
    }
}

// MARK: - Poses

/// One way of standing or moving, built from the kit and already animated: every pose loops
/// by itself in the render server, so showing a pose is just a matter of making it visible.
final class QuackPose {
    enum Kind: CaseIterable { case front, back, walk, run, skate, slide }

    let layer = plainLayer()
    private let kit: QuackArt.Kit
    private let view: QuackView
    private var slots: [Wear.Slot: CALayer] = [:]        // where each thing he may wear goes
    private var held: CALayer?

    /// Loops `values` on `keyPath` for ever.
    static func loop(_ l: CALayer, _ keyPath: String, _ values: [CGFloat], period: CFTimeInterval, phase: CGFloat = 0, ease: Bool = true) {
        let a = CAKeyframeAnimation(keyPath: keyPath)
        a.values = values.map { NSNumber(value: Double($0)) }
        a.duration = period
        a.repeatCount = .infinity
        a.timeOffset = period * CFTimeInterval(phase - phase.rounded(.down))
        if ease { a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: max(1, values.count - 1)) }
        l.add(a, forKey: keyPath)
    }

    private func spin(_ l: CALayer, _ base: CGFloat) -> CALayer {
        l.transform = CATransform3DMakeRotation(base, 0, 0, 1)
        return l
    }

    @discardableResult
    private func slot(_ s: Wear.Slot, at p: CGPoint, on parent: CALayer, rot: CGFloat = 0) -> CALayer {
        let l = plainLayer()
        l.position = p
        if rot != 0 { l.transform = CATransform3DMakeRotation(rot, 0, 0, 1) }
        parent.addSublayer(l)
        slots[s] = l
        return l
    }

    private func hand(at p: CGPoint, on parent: CALayer) {
        let h = plainLayer()
        h.position = p
        parent.addSublayer(h)
        held = h
    }

    init(_ kind: Kind, kit k: QuackArt.Kit) {
        kit = k
        view = kind == .front ? .front : (kind == .back ? .back : .side)
        let shadow = centeredImageLayer(k.shadow, center: P(0, 0.6))
        layer.addSublayer(shadow)
        switch kind {
        case .front, .back: buildFacing(k, back: kind == .back)
        case .walk: buildSide(k, period: 0.58, stride: 4.4, lift: 2.4, lean: 0, flap: 0.12, bob: 1.5)
        case .run: buildSide(k, period: 0.34, stride: 5.6, lift: 3.4, lean: -0.2, flap: 0.75, bob: 2.2)
        case .skate: buildSide(k, period: 1.3, stride: 6.2, lift: 0.9, lean: -0.1, flap: 0.5, bob: 0.7)
        case .slide: buildSlide(k)
        }
    }

    /// Facing us, or facing away. Sitting and standing look the same on a beanbag.
    private func buildFacing(_ k: QuackArt.Kit, back: Bool) {
        let all = plainLayer()                       // everything above the feet breathes together
        layer.addSublayer(all)
        if !back {
            for (x, rot) in [(CGFloat(-8.8), CGFloat(-0.2)), (CGFloat(8.8), CGFloat(0.2))] {
                let f = spin(k.footFront.layer(at: P(x, 7.0)), rot)
                layer.insertSublayer(f, below: all)
                QuackPose.loop(f, "transform.rotation.z", [rot - 0.05, rot + 0.07, rot - 0.05], period: 2.9, phase: x < 0 ? 0 : 0.4)
                _ = f
            }
        } else {
            for (x, rot) in [(CGFloat(-8.2), CGFloat(-0.28)), (CGFloat(8.2), CGFloat(0.28))] {
                layer.insertSublayer(spin(k.footFront.layer(at: P(x, 5.6)), rot), below: all)
            }
        }
        let wl = k.wingL.layer(at: P(-11.6, 21.4)), wr = k.wingR.layer(at: P(11.4, 21.0))
        all.addSublayer(wl)
        all.addSublayer(wr)
        QuackPose.loop(wl, "transform.rotation.z", [-0.2, -0.08, -0.2], period: 3.1)
        QuackPose.loop(wr, "transform.rotation.z", [0.16, 0.06, 0.16], period: 3.4, phase: 0.3)
        all.addSublayer((back ? k.bodyBack : k.bodyFront).layer(at: .zero))
        slot(.body, at: .zero, on: all)
        slot(.neck, at: P(0, 25.6), on: all)

        // The head lolls to one side and slowly rocks; the bill swings a beat behind it.
        let head = plainLayer()
        head.position = P(0, 27)
        all.addSublayer(head)
        head.addSublayer((back ? k.headBack : k.headFront).layer(at: .zero))
        slot(.hood, at: .zero, on: head)
        if !back {
            let bill = k.billFront.layer(at: P(0.9, 0.6))
            head.addSublayer(bill)
            QuackPose.loop(bill, "transform.rotation.z", [-0.05, 0.05, -0.05], period: 2.3, phase: 0.2)
        }
        slot(.eyes, at: .zero, on: head)
        slot(.hat, at: P(-1.6, 10.6), on: head, rot: 0.1)
        QuackPose.loop(head, "transform.rotation.z", [-0.1, -0.02, -0.1, -0.13, -0.1], period: 4.6)
        QuackPose.loop(all, "transform.translation.y", [0, 0.55, 0], period: 2.6)

        hand(at: P(-15.2, 9.5), on: all)
    }

    /// Side on, facing right, with a waddle. The parameters turn a walk into a run or a glide.
    private func buildSide(_ k: QuackArt.Kit, period: CFTimeInterval, stride: CGFloat, lift: CGFloat, lean: CGFloat, flap: CGFloat, bob: CGFloat) {
        let all = plainLayer()                       // rocks and bobs as a whole
        all.position = P(0, 0)
        layer.addSublayer(all)

        func foot(_ at: CGPoint, phase: CGFloat, behind: Bool) {
            let f = k.footSide.layer(at: at)
            if behind { f.opacity = 0.86 }
            layer.insertSublayer(f, at: behind ? 1 : UInt32(layer.sublayers?.count ?? 1))
            // back, plant, forward, lifted through the swing
            QuackPose.loop(f, "transform.translation.x", [-stride, stride, -stride], period: period, phase: phase, ease: false)
            QuackPose.loop(f, "transform.translation.y", [0, lift, 0, 0, 0], period: period, phase: phase)
            QuackPose.loop(f, "transform.rotation.z", [-0.34, 0.2, 0.26, -0.1, -0.34], period: period, phase: phase)
        }
        foot(P(-1.4, 5.0), phase: 0.5, behind: true)

        all.addSublayer(k.bodySide.layer(at: .zero))
        slot(.body, at: .zero, on: all)
        QuackPose.loop(slot(.neck, at: P(4.4, 25.4), on: all), "transform.rotation.z", [-0.1, 0.12, -0.1], period: period * 1.5)

        let wing = k.wingSide.layer(at: P(-0.6, 23))
        all.addSublayer(wing)
        QuackPose.loop(wing, "transform.rotation.z", [-flap * 0.5 - 0.06, flap, -flap * 0.5 - 0.06], period: flap > 0.4 ? period * 0.5 : period, phase: 0.2)

        // The head has nothing in it: it nods forward and flops with every step, and the bill flaps on the end of it.
        let head = plainLayer()
        head.position = P(6.2, 26.4)
        all.addSublayer(head)
        head.addSublayer(k.headSide.layer(at: .zero))
        slot(.hood, at: .zero, on: head)
        let bill = k.billSide.layer(at: P(9.6, 2.4))
        head.addSublayer(bill)
        QuackPose.loop(bill, "transform.rotation.z", [-0.5, -0.26, -0.5, -0.3, -0.5], period: period, phase: 0.86)
        slot(.eyes, at: .zero, on: head)
        slot(.hat, at: P(0.4, 8.4), on: head, rot: 0.1)
        let nod = 0.11 + bob * 0.03
        QuackPose.loop(head, "transform.rotation.z", [-0.2 - nod, -0.2 + nod, -0.2 - nod, -0.2 + nod * 0.8, -0.2 - nod], period: period, phase: 0.9)

        foot(P(3.4, 4.6), phase: 0, behind: false)

        QuackPose.loop(all, "transform.translation.y", [0, bob, 0, bob, 0], period: period)
        QuackPose.loop(all, "transform.rotation.z", [lean - 0.05, lean + 0.05, lean - 0.05], period: period)
        hand(at: P(14.5, 17), on: all)
    }

    /// Flat on his belly like a penguin, head up, feet paddling behind. Facing right.
    private func buildSlide(_ k: QuackArt.Kit) {
        let all = plainLayer()
        layer.addSublayer(all)

        // feet out behind, kicking
        for (i, at) in [P(-10.5, 10.5), P(-10.8, 6.8)].enumerated() {
            let f = k.footSide.layer(at: at)
            if i == 0 { f.opacity = 0.86 }
            all.addSublayer(f)
            QuackPose.loop(f, "transform.rotation.z", [2.5, 3.0, 2.5], period: 0.34, phase: i == 0 ? 0 : 0.5)
        }
        // the body, tipped right over onto its front
        let trunk = plainLayer()
        trunk.position = P(0, 11.6)
        trunk.transform = CATransform3DMakeRotation(-1.42, 0, 0, 1)
        trunk.addSublayer(k.bodySide.layer(at: P(0.5, -13)))
        slot(.body, at: P(0.5, -13), on: trunk)
        all.addSublayer(trunk)
        QuackPose.loop(slot(.neck, at: P(8.6, 16.4), on: all, rot: 0.2), "transform.rotation.z", [0.1, 0.34, 0.1], period: 0.4)

        let wing = k.wingSide.layer(at: P(6.5, 16.5))
        all.addSublayer(wing)
        QuackPose.loop(wing, "transform.rotation.z", [-1.2, -2.0, -1.2], period: 0.5)

        // head held up off the snow, bill flapping in the wind
        let head = plainLayer()
        head.position = P(11.4, 12.6)
        all.addSublayer(head)
        head.addSublayer(k.headSide.layer(at: .zero))
        slot(.hood, at: .zero, on: head)
        let bill = k.billSide.layer(at: P(9.6, 2.4))
        head.addSublayer(bill)
        QuackPose.loop(bill, "transform.rotation.z", [-0.3, 0.06, -0.3], period: 0.3)
        slot(.eyes, at: .zero, on: head)
        slot(.hat, at: P(0.4, 8.4), on: head, rot: 0.1)
        QuackPose.loop(head, "transform.rotation.z", [0.02, 0.2, 0.02], period: 0.6)

        QuackPose.loop(all, "transform.translation.y", [0, 1.4, 0, 0.6, 0], period: 0.5)
        QuackPose.loop(all, "transform.rotation.z", [-0.03, 0.05, -0.03], period: 0.5)
    }

    // MARK: Dressing him

    /// Puts these on him and takes everything else off. One thing to a slot: later ones win.
    func wear(_ list: [Wear]) {
        for l in slots.values { l.sublayers?.forEach { $0.removeFromSuperlayer() } }
        var chosen: [Wear.Slot: Wear] = [:]
        for w in list { chosen[w.slot] = w }
        for (s, w) in chosen {
            if let part = kit.part(w, view) { slots[s]?.addSublayer(part.layer(at: .zero)) }
        }
    }

    func hold(_ c: Carry?) {
        held?.sublayers?.forEach { $0.removeFromSuperlayer() }
        if let c, let part = kit.part(c, view) { held?.addSublayer(part.layer(at: .zero)) }
    }
}
