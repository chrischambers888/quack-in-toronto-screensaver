import AppKit
import QuartzCore

/// What stands along the kerb and in the park in winter: trees in cold lights, a whole society of
/// snowmen, a feeder with chickadees at it. Placed in the kerbside strip's planes (0 props, 2 light
/// on the ground, 3 halos).
enum WinterStreet {

    static let snowTop = StreetArt.snowTop, ink = StreetArt.ink
    private static let twig = RGBA(0x1B1210), coal = RGBA(0x0A0A12), carrot = RGBA(0xFF8A2A)

    // MARK: Trees

    /// A bare tree with snow on its limbs, wound about half the time with white and ice-blue lights, trunk and all.
    static func tree(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W: CGFloat = 280, H: CGFloat = 300
        let base = P(W / 2, 3)
        var segs: [(CGPoint, CGPoint, CGFloat, Int)] = []
        func grow(_ p: CGPoint, _ ang: CGFloat, _ len: CGFloat, _ wid: CGFloat, _ depth: Int) {
            let q = P(p.x + cos(ang) * len, p.y + sin(ang) * len)
            segs.append((p, q, wid, depth))
            guard depth > 0 else { return }
            let n = (depth <= 3 && r.chance(0.25)) ? 3 : 2
            for k in 0..<n {
                let side: CGFloat = n == 2 ? (k == 0 ? -1 : 1) : CGFloat(k - 1)
                var na = ang + r.range(0.26, 0.6) * side + r.range(-0.12, 0.12)
                na += (.pi / 2 - na) * 0.13
                grow(q, na, len * r.range(0.66, 0.82), wid * 0.67, depth - 1)
            }
        }
        let size = r.range(0.8, 1.1)
        // a birch now and then, white against the shops
        let birch = r.chance(0.28)
        grow(base, .pi / 2 + r.range(-0.07, 0.07), 66 * size, (birch ? r.range(4.2, 5.2) : r.range(5.6, 7.4)) * size, 6)
        let bark = birch ? RGBA(0xC6CAD8) : ink

        let lit = r.chance(0.5)
        let violet = r.chance(0.3)
        let colors = [WinterArt.ice, WinterArt.ice, WinterArt.pale, violet ? WinterArt.violet : RGBA(0x6FB4FF)]
        var lights: [(CGPoint, RGBA, Int)] = []
        if lit {
            for (p, q, wid, depth) in segs where depth >= 2 {
                let len = hypot(q.x - p.x, q.y - p.y)
                let step: CGFloat = depth >= 5 ? 2.5 : 4.4                  // wound closely round the trunk
                let n = max(1, Int(len / step))
                for i in 0..<n {
                    let t = (CGFloat(i) + 0.5) / CGFloat(n), c = lerp(p, q, t)
                    let across: CGFloat = depth >= 5 ? sin(CGFloat(i) * 1.9) * 0.42 : r.range(-0.4, 0.4)
                    lights.append((P(c.x + across * wid, c.y + r.range(-0.3, 0.3)), r.pick(colors), r.int(0, 1)))
                }
            }
        }
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            ctx.setLineCap(.round)
            for (p, q, wid, depth) in segs { strokeLine(ctx, [p, q], birch && depth >= 3 ? bark : ink, max(0.55, wid)) }
            if birch {
                for (p, q, wid, depth) in segs where depth >= 4 {
                    strokeLine(ctx, [P(p.x + wid * 0.28, p.y), P(q.x + wid * 0.24, q.y)], RGBA(0x5A6084, 0.5), wid * 0.36)
                    for _ in 0..<5 {
                        let c = lerp(p, q, r.range(0.08, 0.95)), s: CGFloat = r.chance(0.5) ? 1 : -1
                        strokeLine(ctx, [P(c.x + s * wid * 0.1, c.y), P(c.x + s * wid * 0.44, c.y + 0.2)], RGBA(0x14141E), 0.8)
                    }
                }
            }
            for (p, q, wid, depth) in segs where depth <= 4 {
                let dx = q.x - p.x, len = max(0.01, hypot(dx, q.y - p.y))
                guard abs(dx) / len > 0.34 else { continue }                // snow only settles on level limbs
                let off = max(0.5, wid * 0.42)
                strokeLine(ctx, [P(p.x, p.y + off), P(q.x, q.y + off)], snowTop.with(0.92), max(0.6, wid * 0.55))
            }
            ctx.setLineCap(.butt)
            for (p, c, _) in lights { fillCircle(ctx, p, 0.75, c.with(0.5)) }
        }
        let origin = P(g.x - base.x, g.y - 6)
        var out: Placed = [(0, imageLayer(bmp, origin: origin))]
        if lit {
            for grp in 0..<2 {
                let lb = makeBitmap(W, H, scale: scale) { ctx in
                    for (p, c, gq) in lights where gq == grp {
                        drawGlow(ctx, at: p, radius: 5, color: c.mix(RGBA(0x6FB0FF), 0.35), alpha: 0.5)
                        fillCircle(ctx, p, 0.85, c.mix(.white, 0.45))
                    }
                }
                let l = imageLayer(lb, origin: origin)
                Anim.pulse(l, lo: 0.4 * Light.bulbs, hi: Light.bulbs, period: CFTimeInterval(r.range(3.6, 5.6)), phase: grp == 0 ? 0 : 0.5)
                out.append((0, l))
            }
            if Light.lamp > 0.1 {                                            // the snow under it catches the light
                let pool = ArtCache.bitmap("winter-treepool-\(Int(scale * 100))") {
                    makeBitmap(190, 44, scale: min(scale, 1.3)) { ctx in drawPool(ctx, at: P(95, 22), rx: 95, ry: 20, color: RGBA(0x9CCBFF), alpha: 0.5) }
                }
                out.append((2, centeredImageLayer(pool, center: P(g.x, g.y - 8))))
            }
        }
        return out
    }

    // MARK: Snow people

    static func ball(_ ctx: CGContext, _ c: CGPoint, _ rad: CGFloat, squash: CGFloat = 1) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.scaleBy(x: 1, y: squash)
        ctx.addEllipse(in: R(-rad, -rad, rad * 2, rad * 2))
        ctx.clip()
        let g = makeGradient([(0, RGBA(0xF3F7FF)), (0.6, RGBA(0xC4D1F4)), (1, RGBA(0x6F80C4))])
        ctx.drawRadialGradient(g, startCenter: P(-rad * 0.35, rad * 0.4), startRadius: 0, endCenter: .zero, endRadius: rad * 1.25, options: [.drawsAfterEndLocation])
        ctx.restoreGState()
    }

    private static func face(_ ctx: CGContext, _ c: CGPoint, _ rad: CGFloat, up: CGFloat = 1) {
        fillCircle(ctx, P(c.x - rad * 0.36, c.y + up * rad * 0.28), 0.85, coal)
        fillCircle(ctx, P(c.x + rad * 0.28, c.y + up * rad * 0.28), 0.85, coal)
        fillPoly(ctx, [P(c.x - rad * 0.1, c.y + up * rad * 0.1), P(c.x - rad * 0.1, c.y - up * rad * 0.14), P(c.x - rad * 1.3, c.y - up * rad * 0.1)], carrot)
        for k in 0..<4 {
            let a = CGFloat.pi * (1.2 + 0.2 * CGFloat(k))
            fillCircle(ctx, P(c.x - rad * 0.05 + cos(a) * rad * 0.52, c.y + up * (sin(a) * rad * 0.5 - rad * 0.08)), 0.4, coal)
        }
    }

    private static func arm(_ ctx: CGContext, _ a: CGPoint, _ b: CGPoint) {
        ctx.setLineCap(.round)
        strokeLine(ctx, [a, b], twig, 1.1)
        let dx = b.x - a.x, dy = b.y - a.y, q = lerp(a, b, 0.78)
        strokeLine(ctx, [q, P(q.x + dx * 0.1 - dy * 0.24, q.y + dy * 0.1 + dx * 0.24)], twig, 0.8)
        strokeLine(ctx, [q, P(q.x + dx * 0.14 + dy * 0.2, q.y + dy * 0.14 - dx * 0.2)], twig, 0.7)
        ctx.setLineCap(.butt)
    }

    private static func scarf(_ ctx: CGContext, _ c: CGPoint, _ w: CGFloat, _ color: RGBA, _ other: RGBA) {
        fillRound(ctx, R(c.x - w / 2, c.y - 1.7, w, 3.4), 1.4, color)
        fillPoly(ctx, [P(c.x + w * 0.16, c.y), P(c.x + w * 0.42, c.y), P(c.x + w * 0.52, c.y - 10), P(c.x + w * 0.24, c.y - 9.6)], color.scaled(0.86))
        for k in 0..<2 { fillRect(ctx, R(c.x + w * 0.25, c.y - 5 - CGFloat(k) * 3.2, w * 0.24, 1.2), other) }
    }

    enum Person: CaseIterable { case classic, goalie, headstand, unfinished, dog, family, duck, reader }

    /// Somebody made of snow, anything up to about 66 tall. `tired` ones have felt the March sun.
    static func snowPerson(_ kind: Person, at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        if kind == .classic && WinterArt.thaw < 0.5 { return StreetArt.snowman(at: g, scale: scale, rng: &r) }
        let flip = r.chance(0.5), W: CGFloat = 92, c: CGFloat = 46
        let knits = [RGBA(0x2E62A8), RGBA(0xD12A34), RGBA(0x2A8A8A), RGBA(0x7A56B0), RGBA(0xE0A840)]
        let wool = r.pick(knits), trim = RGBA(0xF4EEDC)
        let bmp = makeBitmap(W, 78, scale: scale, tone: Light.near) { ctx in
            if flip && kind != .goalie {
                ctx.translateBy(x: W, y: 0)
                ctx.scaleBy(x: -1, y: 1)
            }
            switch kind {
            case .classic:                                                       // by March: shrunken, leaning, hat over one eye
                ball(ctx, P(c, 9), 15, squash: 0.72)
                ball(ctx, P(c - 2, 23), 9, squash: 0.9)
                ball(ctx, P(c - 5, 34), 6)
                arm(ctx, P(c - 9, 24), P(c - 21, 19))
                arm(ctx, P(c + 5, 24), P(c + 19, 22))
                scarf(ctx, P(c - 4, 28.6), 13, wool, trim)
                face(ctx, P(c - 5, 33.4), 6)
                ctx.saveGState()
                ctx.translateBy(x: c - 6, y: 37)
                ctx.rotate(by: 0.34)
                fillRect(ctx, R(-7.5, 0, 15, 1.6), coal)
                fillRect(ctx, R(-4.8, 1, 9.6, 9), coal)
                fillRect(ctx, R(-4.8, 1.6, 9.6, 1.8), wool)
                ctx.restoreGState()
                fillEllipse(ctx, R(c + 12, 0, 20, 4.4), RGBA(0x7A92C8, 0.7))     // and standing in a puddle

            case .goalie:
                ball(ctx, P(c, 13), 14)
                ball(ctx, P(c, 32), 10.4)
                // the jersey: a wide band of blue over the middle ball
                ctx.saveGState()
                ctx.addEllipse(in: R(c - 10.8, 21.2, 21.6, 21.6))
                ctx.clip()
                fillRect(ctx, R(c - 12, 20, 24, 24), RGBA(0x1E4C9A))
                fillRect(ctx, R(c - 12, 25.5, 24, 3), .white)
                fillRect(ctx, R(c + 3, 20, 12, 24), RGBA(0x000018, 0.2))
                ctx.restoreGState()
                drawLabel(ctx, "1", font: makeFont("HelveticaNeue-CondensedBlack", 11), center: P(c, 34.4), color: .white)
                ball(ctx, P(c, 46.5), 7)
                // the mask
                ctx.addPath(QuackArt.ellipse(P(c, 46.6), 6.6, 7.2))
                ctx.setFillColor(RGBA(0xF4F6FA).cg)
                ctx.fillPath()
                fillPoly(ctx, [P(c - 6.2, 49), P(c, 54), P(c + 6.2, 49), P(c, 51.2)], RGBA(0x1E4C9A))
                fillRound(ctx, R(c - 4.4, 42.6, 8.8, 6.6), 2.4, RGBA(0x10121E))
                for k in 0..<4 { fillRect(ctx, R(c - 3.9 + CGFloat(k) * 2.4, 42.6, 0.6, 6.6), RGBA(0xC8D2E4)) }
                fillRect(ctx, R(c - 4.4, 45.6, 8.8, 0.6), RGBA(0xC8D2E4))
                fillPoly(ctx, [P(c - 1, 45.4), P(c + 1, 45.4), P(c, 40.6)], carrot)
                arm(ctx, P(c - 8, 35), P(c - 20, 30))
                arm(ctx, P(c + 8, 35), P(c + 20, 33))
                fillEllipse(ctx, R(c + 15, 27, 11, 11), RGBA(0x5A3420))           // the glove, and the big stick
                fillEllipse(ctx, R(c + 17, 29, 6.4, 6.4), RGBA(0x8A5A38))
                strokeLine(ctx, [P(c - 17, 48), P(c - 25, 12)], RGBA(0xC89A5C), 1.8)
                fillPoly(ctx, [P(c - 26.4, 22), P(c - 22.4, 21), P(c - 25, 5), P(c - 29, 6)], RGBA(0xE2B878))
                fillPoly(ctx, [P(c - 29, 6), P(c - 25, 5), P(c - 34, 0.6), P(c - 40, 1), P(c - 40, 4.2)], RGBA(0xE2B878))
                for dx: CGFloat in [-8.5, 1.5] {                                  // pads
                    fillRound(ctx, R(c + dx, 1, 7, 20), 2, RGBA(0xF2F2F2))
                    for k in 0..<3 { fillRect(ctx, R(c + dx, 5 + CGFloat(k) * 5, 7, 1.1), RGBA(0x1E4C9A)) }
                }
                fillEllipse(ctx, R(c - 36, 6, 6, 2.6), coal)

            case .headstand:                                                      // the wrong way up, and pleased about it
                ball(ctx, P(c, 44), 13.4)
                ball(ctx, P(c, 25.5), 10)
                ball(ctx, P(c, 12), 7)
                fillRect(ctx, R(c - 8, 3.2, 16, 1.7), coal)
                fillRect(ctx, R(c - 5, -2, 10, 6), coal)
                scarf(ctx, P(c, 17.4), 13, wool, trim)
                face(ctx, P(c, 11.6), 7, up: -1)
                arm(ctx, P(c - 8, 23), P(c - 20, 5))
                arm(ctx, P(c + 8, 23), P(c + 20, 5))
                ctx.setLineCap(.round)
                for sx: CGFloat in [-1, 1] {                                      // boots in the air
                    strokeLine(ctx, [P(c + sx * 5, 55), P(c + sx * 8, 64)], twig, 1.4)
                    ctx.saveGState()
                    ctx.translateBy(x: c + sx * 8, y: 64)
                    ctx.rotate(by: -sx * 0.3)
                    fillRound(ctx, R(-2.6, 0, 5.2, 6.4), 1.4, RGBA(0x8A5A2E))
                    fillRound(ctx, R(sx > 0 ? -2.6 : -5.2, 4.4, 7.8, 3.6), 1.6, RGBA(0x8A5A2E))
                    fillRect(ctx, R(-3, -0.4, 6, 1.8), RGBA(0xF4EEDC))
                    ctx.restoreGState()
                }
                ctx.setLineCap(.butt)
                for y: CGFloat in [21.5, 26, 30.5] { fillCircle(ctx, P(c, y), 0.8, coal) }

            case .unfinished:                                                     // called in for supper
                ball(ctx, P(c - 8, 13), 14)
                ball(ctx, P(c - 8, 32), 10.2)
                drawSnow(ctx, along: [P(c - 15, 40), P(c - 1, 40)], thick: 2, color: snowTop, seed: r.next())
                ball(ctx, P(c + 19, 7.4), 7.6)
                strokeLine(ctx, [P(c + 24, 2), P(c + 42, 3.4)], RGBA(0x8090C8, 0.5), 2)
                arm(ctx, P(c - 17, 33), P(c - 30, 41))
                fillPoly(ctx, [P(c + 32, 2.6), P(c + 32, 4.6), P(c + 41, 3)], carrot)
                WinterArt.mitten(ctx, P(c - 31, 47), 7, wool, trim, flip: -1)
                fillRound(ctx, R(c + 6, 0.5, 6, 2.2), 1, wool)

            case .dog:                                                            // a good dog
                ball(ctx, P(c + 8, 11), 12, squash: 0.96)
                ball(ctx, P(c - 2, 19), 9.6)
                for dx: CGFloat in [-9, -1] { ball(ctx, P(c + dx, 4), 3.8) }
                ball(ctx, P(c - 7, 33), 8.4)
                ball(ctx, P(c - 14.5, 30.4), 4.6, squash: 0.86)
                let ear = RGBA(0x8492CC)
                ctx.addPath(QuackArt.ellipse(P(c - 1, 33), 2.8, 6.4, rot: 0.24))
                ctx.setFillColor(ear.cg)
                ctx.fillPath()
                fillEllipse(ctx, R(c - 20.6, 30.6, 4, 3), coal)
                fillCircle(ctx, P(c - 9.8, 36), 0.95, coal)
                strokeLine(ctx, [P(c - 17, 27.8), P(c - 12, 27)], coal, 0.6)
                fillRound(ctx, R(c - 12.4, 24.4, 14, 2.8), 1.2, RGBA(0xD12A34))
                fillCircle(ctx, P(c - 8, 23.6), 1.6, RGBA(0xF2C84A))
                ctx.addPath(QuackArt.smooth([P(c + 18, 14), P(c + 25, 20), P(c + 24, 28)], closed: false))
                ctx.setStrokeColor(RGBA(0xC4D1F4).cg)
                ctx.setLineWidth(4)
                ctx.setLineCap(.round)
                ctx.strokePath()
                ctx.setLineCap(.butt)
                strokeLine(ctx, [P(c - 30, 2.4), P(c - 20, 3.4)], twig, 1.6)

            case .family:
                ball(ctx, P(c - 12, 13), 13.6)
                ball(ctx, P(c - 12, 31.6), 9.8)
                ball(ctx, P(c - 12, 45.4), 6.8)
                arm(ctx, P(c - 20, 33), P(c - 32, 40))
                arm(ctx, P(c - 4, 33), P(c + 9, 24))
                scarf(ctx, P(c - 12, 39.6), 13.4, RGBA(0xD12A34), trim)
                face(ctx, P(c - 12, 45), 6.8)
                fillRound(ctx, R(c - 19.5, 48.8, 15, 3), 1.2, trim)                // a knitted hat
                ctx.saveGState()
                ctx.clip(to: R(c - 20, 50.6, 16, 9))
                fillEllipse(ctx, R(c - 18.6, 43.6, 13.2, 14.6), wool)
                ctx.restoreGState()
                fillCircle(ctx, P(c - 12, 59.2), 1.9, trim)
                ball(ctx, P(c + 20, 7.6), 8)                                      // and the small one
                ball(ctx, P(c + 20, 18.6), 5.4)
                arm(ctx, P(c + 15.6, 18), P(c + 9, 24))
                arm(ctx, P(c + 24.4, 18), P(c + 32, 23))
                face(ctx, P(c + 20, 18.6), 5.4)
                fillPoly(ctx, [P(c + 15, 22), P(c + 25, 22), P(c + 23.6, 28.6), P(c + 16.4, 28.6)], RGBA(0xE0403A))   // a bucket for a hat
                fillRect(ctx, R(c + 14.4, 21.6, 11.2, 1.3), RGBA(0xFF8A7A))

            case .duck:                                                           // he gets about
                ball(ctx, P(c, 15), 16, squash: 0.94)
                ball(ctx, P(c - 2, 39), 12)
                ctx.addPath(QuackArt.smooth([P(c - 18, 37), P(c - 10, 40.6), P(c - 7, 38), P(c - 9, 33.4), P(c - 17, 33.6)]))
                ctx.setFillColor(carrot.cg)
                ctx.fillPath()
                strokeLine(ctx, [P(c - 17, 35.6), P(c - 9, 36.2)], RGBA(0xB0541A), 0.6)
                fillCircle(ctx, P(c - 6.4, 43), 1.1, coal)
                fillCircle(ctx, P(c + 1.4, 43), 1.1, coal)
                ctx.addPath(QuackArt.ellipse(P(c + 12, 17), 5.6, 9, rot: 0.4))
                ctx.setFillColor(RGBA(0xAEBEEC).cg)
                ctx.fillPath()
                scarf(ctx, P(c - 1, 28.6), 19, wool, trim)
                for dx: CGFloat in [-10, 2] { fillEllipse(ctx, R(c + dx, -0.6, 9, 3.6), carrot) }

            case .reader:                                                         // sunning himself on a toboggan with the paper
                ball(ctx, P(c + 4, 9), 10, squash: 0.9)
                ball(ctx, P(c + 11, 21), 8)
                ball(ctx, P(c + 15, 32), 6)
                arm(ctx, P(c + 5, 22), P(c - 9, 23))
                fillPoly(ctx, [P(c - 17, 14), P(c - 5, 17), P(c - 5, 31), P(c - 17, 28)], RGBA(0xE8E8E4))
                for k in 0..<5 { strokeLine(ctx, [P(c - 15.4, 17.4 + CGFloat(k) * 2.3), P(c - 6.6, 19.6 + CGFloat(k) * 2.3)], RGBA(0x4A4E60), 0.6) }
                for dx: CGFloat in [-16, -8] { ball(ctx, P(c + dx, 5), 4) }
                fillPoly(ctx, [P(c + 10, 31.6), P(c + 10, 30), P(c + 3, 30)], carrot)
                fillRound(ctx, R(c + 9, 32.4, 5.2, 2.8), 1, coal)                  // dark glasses
                fillRect(ctx, R(c + 13, 33.6, 6, 0.8), coal)
                fillEllipse(ctx, R(c + 6, 36, 18, 3), RGBA(0xD8B868))              // and a straw hat
                fillEllipse(ctx, R(c + 10, 36.4, 10, 5.6), RGBA(0xE2C67C))
                fillRect(ctx, R(c + 10, 37.2, 10, 1.3), wool)
                fillRound(ctx, R(c - 24, 0, 50, 2.6), 1.3, RGBA(0xB98A54))
                ctx.setLineCap(.round)
                ctx.addPath(QuackArt.smooth([P(c - 23, 1.3), P(c - 29, 3), P(c - 28, 8), P(c - 24.6, 7.4)], closed: false))
                ctx.setStrokeColor(RGBA(0xB98A54).cg)
                ctx.setLineWidth(2.2)
                ctx.strokePath()
                ctx.setLineCap(.butt)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - c, g.y - 5)))]
    }

    /// A wall of snow blocks with a flag on it, somebody's toque behind it and a pile of ammunition.
    static func fort(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W: CGFloat = 96, c = W / 2
        let pennant = r.pick([RGBA(0xD12A34), RGBA(0x2E62A8), RGBA(0x7A56B0)])
        let bmp = makeBitmap(W, 62, scale: scale, tone: Light.near) { ctx in
            // the defenders
            for (dx, h, coat) in [(CGFloat(-16), CGFloat(31), RGBA(0xE0A840)), (CGFloat(13), CGFloat(29), RGBA(0x2A8A8A))] {
                fillCircle(ctx, P(c + dx, h), 4, RGBA(0xEDC2A2))
                ctx.saveGState()
                ctx.clip(to: R(c + dx - 6, h + 0.8, 12, 8))
                fillCircle(ctx, P(c + dx, h + 0.6), 4.6, coat)
                ctx.restoreGState()
                fillRect(ctx, R(c + dx - 4.6, h + 0.4, 9.2, 1.7), RGBA(0xF4EEDC))
                fillCircle(ctx, P(c + dx, h + 5.8), 1.4, RGBA(0xF4EEDC))
                fillCircle(ctx, P(c + dx - 1.4, h - 0.7), 0.5, coal)
                fillCircle(ctx, P(c + dx + 1.4, h - 0.7), 0.5, coal)
            }
            strokeLine(ctx, [P(c + 27, 20), P(c + 27, 58)], twig, 1.2)
            fillPoly(ctx, [P(c + 27, 57.6), P(c + 27, 46.6), P(c + 44, 52)], pennant)
            fillPoly(ctx, mapleLeaf(P(c + 32, 49.4), 5), .white)
            // courses of blocks, then the merlons
            var y: CGFloat = 0
            for row in 0..<4 {
                var x: CGFloat = c - 34 + (row % 2 == 0 ? 0 : -3)
                let top = row == 3
                while x < c + 32 {
                    let w = r.range(10, 13)
                    if !top || Int((x - c + 40) / 12) % 2 == 0 {
                        let box = R(x, y, w - 0.5, 7.6)
                        ctx.saveGState()
                        ctx.addPath(CGPath(roundedRect: box, cornerWidth: 2, cornerHeight: 2, transform: nil))
                        ctx.clip()
                        vGradient(ctx, box, [(0, RGBA(0x8C9CD8)), (0.35, RGBA(0xC4D1F4)), (1, RGBA(0xEEF3FF))])
                        fillRect(ctx, R(box.maxX - 1.6, y, 1.6, 8), RGBA(0x6F80C4, 0.45))
                        ctx.restoreGState()
                    }
                    x += w
                }
                y += 7.8
            }
            for (dx, dy) in [(CGFloat(-43), CGFloat(2.6)), (-38, 2.6), (-33.4, 2.6), (-40.6, 6.6), (-35.8, 6.6), (-38.2, 10.4)] { ball(ctx, P(c + dx, dy), 2.7) }
            drawSnow(ctx, along: [P(c - 36, 0), P(c + 36, 0)], thick: 3, color: snowTop, seed: r.next())
        }
        return [(0, imageLayer(bmp, origin: P(g.x - c, g.y - 5)))]
    }

    // MARK: Things left about

    /// A toboggan and a shovel stuck in a drift.
    static func sledInDrift(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let both = r.chance(0.6)
        let bmp = makeBitmap(70, 64, scale: scale, tone: Light.near) { ctx in
            WinterArt.toboggan(ctx, P(26, 2), 52, lean: -0.24)
            if both { WinterArt.shovel(ctx, P(47, 1), 44, r.pick([RGBA(0xC8303A), RGBA(0x2E62A8)]), lean: 0.2) }
            let drift = QuackArt.smooth([P(2, 0), P(10, 7), P(24, 10), P(40, 8.4), P(54, 9), P(66, 0)], closed: false)
            ctx.addPath(drift)
            ctx.closePath()
            ctx.saveGState()
            ctx.clip()
            vGradient(ctx, R(0, 0, 70, 12), [(0, RGBA(0x93A3DC)), (1, RGBA(0xE8EEFF))])
            ctx.restoreGState()
            ctx.addPath(drift)
            ctx.setStrokeColor(RGBA(0xF8FAFF, 0.9).cg)
            ctx.setLineWidth(0.9)
            ctx.strokePath()
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 34, g.y - 5)))]
    }

    /// Small round birds. `cardinal` is the red one with a crest.
    static func bird(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, cardinal: Bool, flip: CGFloat = 1) {
        ctx.saveGState()
        ctx.translateBy(x: b.x, y: b.y)
        ctx.scaleBy(x: flip, y: 1)
        let body = cardinal ? RGBA(0xD8222E) : RGBA(0xCFC8C0)
        ctx.setLineCap(.round)
        strokeLine(ctx, [P(-s * 0.1, 0), P(-s * 0.1, s * 0.24)], RGBA(0x2A2018), s * 0.06)
        strokeLine(ctx, [P(s * 0.08, 0), P(s * 0.08, s * 0.24)], RGBA(0x2A2018), s * 0.06)
        ctx.setLineCap(.butt)
        fillPoly(ctx, [P(-s * 0.3, s * 0.5), P(-s * 0.94, s * 0.18), P(-s * 0.84, s * 0.06), P(-s * 0.2, s * 0.26)], cardinal ? RGBA(0xA01824) : RGBA(0x565E70))
        ctx.addPath(QuackArt.ellipse(P(0, s * 0.48), s * 0.42, s * 0.32, rot: 0.34))
        ctx.setFillColor(body.cg)
        ctx.fillPath()
        ctx.addPath(QuackArt.ellipse(P(-s * 0.14, s * 0.48), s * 0.3, s * 0.18, rot: 0.3))
        ctx.setFillColor((cardinal ? RGBA(0xB01C28) : RGBA(0x6E7688)).cg)
        ctx.fillPath()
        fillCircle(ctx, P(s * 0.28, s * 0.86), s * 0.26, cardinal ? body : RGBA(0xF4F2EE))
        if cardinal {
            fillPoly(ctx, [P(s * 0.1, s * 1), P(s * 0.06, s * 1.42), P(s * 0.46, s * 1.06)], body)
            fillCircle(ctx, P(s * 0.44, s * 0.82), s * 0.13, RGBA(0x14100F))
            fillPoly(ctx, [P(s * 0.48, s * 0.92), P(s * 0.48, s * 0.74), P(s * 0.74, s * 0.82)], RGBA(0xFF9A3A))
        } else {
            ctx.saveGState()
            ctx.clip(to: R(0, s * 0.9, s, s))
            fillCircle(ctx, P(s * 0.28, s * 0.86), s * 0.27, RGBA(0x12121A))
            ctx.restoreGState()
            fillEllipse(ctx, R(s * 0.3, s * 0.6, s * 0.2, s * 0.17), RGBA(0x12121A))
            fillPoly(ctx, [P(s * 0.5, s * 0.9), P(s * 0.5, s * 0.8), P(s * 0.68, s * 0.84)], RGBA(0x2A2A32))
        }
        fillCircle(ctx, P(s * 0.36, s * 0.94), s * 0.05, cardinal ? .black : .white)
        ctx.restoreGState()
    }

    /// A bird in its own small layer, which hops and turns about as birds will. `b` is where its feet are.
    static func liveBird(at b: CGPoint, size s: CGFloat, cardinal: Bool, scale: CGFloat, rng r: inout RNG) -> CALayer {
        let bmp = ArtCache.bitmap("winter-bird\(cardinal)-\(Int(s * 10))-\(Int(scale * 100))") {
            makeBitmap(s * 2.4, s * 1.7, scale: scale, tone: Light.near) { ctx in bird(ctx, P(s * 1.2, 0.3), s, cardinal: cardinal) }
        }
        let l = imageLayer(bmp, origin: b)
        l.anchorPoint = P(0.5, 0)
        l.position = b
        let f: CGFloat = r.chance(0.5) ? 1 : -1
        l.transform = CATransform3DMakeScale(f, 1, 1)
        let period = CFTimeInterval(r.range(5, 9)), phase = r.unit()
        let turn = CAKeyframeAnimation(keyPath: "transform.scale.x")
        turn.values = [f, -f, f]
        turn.keyTimes = [0, 0.46, 0.8, 1]
        turn.calculationMode = .discrete
        let hop = CAKeyframeAnimation(keyPath: "transform.translation.y")
        hop.values = [0, 0, s * 0.5, 0, 0, s * 0.35, 0, 0]
        hop.keyTimes = [0, 0.45, 0.465, 0.48, 0.79, 0.805, 0.82, 1]
        for a in [turn, hop] {
            a.duration = period
            a.repeatCount = .infinity
            a.timeOffset = period * CFTimeInterval(phase)
        }
        l.add(turn, forKey: "turn")
        l.add(hop, forKey: "hop")
        return l
    }

    /// A feeder on a pole, with chickadees at it.
    static func feeder(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let bmp = ArtCache.bitmap("winter-feeder-\(Int(scale * 100))") {
            makeBitmap(44, 76, scale: scale, tone: Light.near) { ctx in
                fillRect(ctx, R(21, 0, 2, 46), RGBA(0x3A2A20))
                fillRect(ctx, R(8, 45, 28, 2.2), RGBA(0x8A5A34))
                fillRect(ctx, R(8, 45, 28, 0.7), RGBA(0x4A2E1C))
                fillRect(ctx, R(14, 47.2, 16, 11), RGBA(0xB8D2EE, 0.75))
                fillPoly(ctx, [P(14, 47.2), P(30, 47.2), P(30, 53), P(22, 54.6), P(14, 52.4)], RGBA(0x2E2620))    // seed
                for x: CGFloat in [13, 30] { fillRect(ctx, R(x, 47.2, 1.4, 12), RGBA(0x6A4228)) }
                let roof = [P(7, 58), P(22, 69), P(37, 58)]
                fillPoly(ctx, roof, RGBA(0xA02E30))
                fillPoly(ctx, [P(22, 69), P(37, 58), P(31, 58)], RGBA(0x741E24))
                drawSnow(ctx, along: roof, thick: 4.4, color: snowTop, seed: 15, highlight: true)
                drawSnow(ctx, along: [P(15, 0), P(29, 0)], thick: 3, color: snowTop, seed: 16)
            }
        }
        var out: Placed = [(0, imageLayer(bmp, origin: P(g.x - 22, g.y - 5)))]
        out.append((0, liveBird(at: P(g.x - 10.4, g.y + 42), size: 7, cardinal: false, scale: scale, rng: &r)))
        if r.chance(0.75) { out.append((0, liveBird(at: P(g.x + 10.6, g.y + 42), size: 7, cardinal: false, scale: scale, rng: &r))) }
        if r.chance(0.5) { out.append((0, liveBird(at: P(g.x + r.range(16, 26), g.y - 3.4), size: 7, cardinal: false, scale: scale, rng: &r))) }
        return out
    }

    /// The end of an old rail fence, and a cardinal on it.
    static func fencePost(at g: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let bmp = ArtCache.bitmap("winter-post-\(Int(scale * 100))") {
            makeBitmap(96, 44, scale: scale, tone: Light.near) { ctx in
                let wood = RGBA(0x5A4636)
                for (x, h) in [(CGFloat(14), CGFloat(33)), (56, 36)] {
                    fillRect(ctx, R(x, 0, 5, h), wood)
                    fillRect(ctx, R(x, 0, 1.3, h), wood.scaled(1.5))
                    fillRect(ctx, R(x + 3.6, 0, 1.4, h), wood.scaled(0.6))
                }
                for (y0, y1) in [(CGFloat(13), CGFloat(14.6)), (24.6, 25)] {
                    let rail = [P(4, y0), P(64, y1), P(90, y1 - 7), P(90, y1 - 4), P(64, y1 + 3.2), P(4, y0 + 3.2)]
                    fillPoly(ctx, rail, wood.scaled(1.15))
                    drawSnow(ctx, along: [P(5, y0 + 3.1), P(64, y1 + 3.1), P(89, y1 - 4)], thick: 2.6, color: snowTop, seed: UInt64(y0))
                }
                drawSnow(ctx, along: [P(13.4, 33), P(19.6, 33)], thick: 3.4, color: snowTop, seed: 4, highlight: true)
                drawSnow(ctx, along: [P(55.4, 36), P(61.6, 36)], thick: 2, color: snowTop, seed: 5)
                drawSnow(ctx, along: [P(6, 0), P(30, 0)], thick: 4, color: snowTop, seed: 6)
                drawSnow(ctx, along: [P(46, 0), P(74, 0)], thick: 4, color: snowTop, seed: 7)
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 58, g.y - 5))),
                (0, liveBird(at: P(g.x + 0.6, g.y + 32.4), size: 9.6, cardinal: true, scale: scale, rng: &r))]
    }

    // MARK: On the ground

    /// Tracks across the snow; by March, patches of last year's grass, and snowdrops.
    static func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        let n = Int(absX / 240), thaw = WinterArt.thaw
        let s = seed &+ UInt64(bitPattern: Int64(n)) &+ (park ? 900 : 0)
        func h(_ i: Int, _ k: UInt64) -> CGFloat { hash01(i, s &+ k &* 31) }
        if h(1, 1) < (park ? 0.5 : 0.7) * (1 - thaw * 0.5) {                      // a rabbit, or a duck, has been by
            let duck = h(2, 1) < 0.4, x0 = lerp(14, width * 0.3, h(3, 1)), x1 = lerp(width * 0.6, width - 16, h(4, 1))
            let depth = lerp(8, park ? 9 : 24, h(5, 1)), shade = RGBA(0x6F80C4, 0.6)
            var x = x0, i = 0
            while x < x1 {
                let y = surface(x) - depth - 3 * sin(x * 0.05)
                if y > 3 {
                    if duck {
                        let dy: CGFloat = i % 2 == 0 ? 1.1 : -1.1
                        for a: CGFloat in [-0.5, 0, 0.5] { strokeLine(ctx, [P(x, y + dy), P(x + cos(a) * 2.6, y + dy + sin(a) * 1.7)], shade, 0.55) }
                    } else {
                        fillEllipse(ctx, R(x, y, 1.2, 0.8), shade)
                        fillEllipse(ctx, R(x + 1.8, y + 0.9, 1.2, 0.8), shade)
                        fillEllipse(ctx, R(x + 3.8, y - 0.5, 2.6, 0.9), shade)
                        fillEllipse(ctx, R(x + 3.8, y + 1.3, 2.6, 0.9), shade)
                    }
                }
                x += duck ? 5.4 : 12
                i += 1
            }
        }
        guard thaw > 0.05 else { return }
        for i in 0..<(park ? 3 : 4) where h(i, 7) < thaw * 0.9 {
            let x = lerp(24, width - 24, (CGFloat(i) + h(i, 8)) / (park ? 3 : 4)), w = lerp(8, 19, h(i, 9)) * (0.6 + 0.4 * thaw)
            guard x - w > 4, x + w < width - 4 else { continue }
            let y = surface(x) - lerp(3, 7, h(i, 10))
            fillEllipse(ctx, R(x - w, y - 2.4, w * 2, 5), RGBA(0x5C5A3C))
            for k in 0..<Int(w * 1.5) {                                           // straw-coloured blades round the edge
                let bx = x - w * 0.9 + CGFloat(k) * 1.2
                strokeLine(ctx, [P(bx, y), P(bx + lerp(-1.4, 1.4, h(k, 11 &+ UInt64(i))), y + lerp(2, 4.6, h(k, 12 &+ UInt64(i))))], k % 3 == 0 ? RGBA(0x7A8A4A) : RGBA(0x8C8254), 0.55)
            }
            if h(i, 13) < 0.25 + thaw * 0.5 {
                for k in 0..<(3 + Int(h(i, 14) * 4)) {
                    let fx = x + lerp(-w * 0.7, w * 0.7, h(k, 15 &+ UInt64(i))), top = y + lerp(6, 9, h(k, 16 &+ UInt64(i)))
                    strokeLine(ctx, [P(fx, y), P(fx + 0.3, top), P(fx + 1.5, top + 0.2)], RGBA(0x4E9A4E), 0.6)
                    strokeLine(ctx, [P(fx - 0.4, y), P(fx - 1.7, y + 4.4)], RGBA(0x4E9A4E), 0.8)
                    fillPoly(ctx, [P(fx + 1.5, top + 0.4), P(fx + 0.3, top - 2.5), P(fx + 1.5, top - 1.9), P(fx + 2.7, top - 2.5)], .white)
                }
            }
        }
    }
}
