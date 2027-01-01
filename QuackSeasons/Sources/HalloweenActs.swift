import AppKit
import QuartzCore
import CoreText

/// What Quack gets up to at Halloween.
enum HalloweenActs {
    static let all: [Act] = [
        .at("halloweenTreat", { if case .door = $0 { return true } else { return false } }) { d, s, sp in d.halloweenTreat(s, sp) },
        .anywhere("halloweenBoo") { d, s in d.halloweenBoo(s) },
        .anywhere("halloweenCarve") { d, s in d.halloweenCarve(s) },
        .anywhere("halloweenStuck") { d, s in d.halloweenStuck(s) },
        .anywhere("halloweenCauldron") { d, s in d.halloweenCauldron(s) },
        .anywhere("halloweenMash") { d, s in d.halloweenMash(s) },
        .outing("halloweenBroom", ahead: false, [{ d, now in d.halloweenBroom(now) }]),
        .at("halloweenCastleVisit", place: HalloweenHouse.place) { d, s, sp in d.halloweenVisit(s, sp) },
    ]

    typealias Art = HalloweenArt
    typealias Street = HalloweenStreet

    /// One value after another, at the given seconds from `t`, holding the last.
    static func keys(_ l: CALayer, _ path: String, _ pts: [(CFTimeInterval, CGFloat)], at t: CFTimeInterval, ease: Bool = true) {
        guard let first = pts.first, let last = pts.last, last.0 > first.0 else { return }
        let a = CAKeyframeAnimation(keyPath: path), span = last.0 - first.0
        a.values = pts.map { NSNumber(value: Double($0.1)) }
        a.keyTimes = pts.map { NSNumber(value: ($0.0 - first.0) / span) }
        if ease { a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: pts.count - 1) }
        a.duration = span
        a.beginTime = t + first.0
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.add(a, forKey: path)
    }

    static func path(_ l: CALayer, _ pts: [(CFTimeInterval, CGPoint)], at t: CFTimeInterval, smooth: Bool = false) {
        guard let first = pts.first, let last = pts.last, last.0 > first.0 else { return }
        let a = CAKeyframeAnimation(keyPath: "position"), span = last.0 - first.0
        a.values = pts.map { NSValue(point: $0.1) }
        a.keyTimes = pts.map { NSNumber(value: ($0.0 - first.0) / span) }
        if smooth { a.calculationMode = .cubic }
        a.duration = span
        a.beginTime = t + first.0
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.position = last.1
        l.add(a, forKey: "position")
    }

    /// A word in big friendly letters.
    static func word(_ text: String, size: CGFloat, color: RGBA, scale: CGFloat) -> CALayer {
        let f = makeFont("Futura-CondensedExtraBold", size), w = textWidth(text, f, kern: 0) + size
        let bmp = makeBitmap(w, size * 1.7, scale: scale) { ctx in
            let c = P(w / 2, size * 0.85), o = size * 0.06
            for k in 0..<12 { let a = CGFloat(k) / 12 * 2 * .pi; drawLabel(ctx, text, font: f, center: P(c.x + cos(a) * o, c.y + sin(a) * o), color: QuackArt.ink) }
            drawLabel(ctx, text, font: f, center: c, color: color)
        }
        return centeredImageLayer(bmp, center: .zero)
    }

    /// A puff of coloured smoke at time `t`, gone again in a second. About `w` across.
    static func puff(_ c: RGBA, width w: CGFloat, at t: CFTimeInterval, scale: CGFloat) -> CALayer {
        let box = plainLayer()
        let bmp = ArtCache.bitmap("halloween-smoke-\(c.key)") {
            makeBitmap(40, 40, scale: 3, tone: Light.figure) { ctx in
                for (x, y, r) in [(CGFloat(13), CGFloat(16), CGFloat(9)), (25, 14, 10), (19, 25, 10), (28, 24, 7), (11, 25, 6)] { fillCircle(ctx, P(x, y), r + 0.8, c.scaled(0.45)) }
                for (x, y, r) in [(CGFloat(13), CGFloat(16), CGFloat(9)), (25, 14, 10), (19, 25, 10), (28, 24, 7), (11, 25, 6)] { fillCircle(ctx, P(x, y), r, c); fillCircle(ctx, P(x - r * 0.24, y + r * 0.26), r * 0.62, c.mix(.white, 0.45)) }
            }
        }
        for i in 0..<7 {
            let a = CGFloat(i) / 7 * 2 * .pi + 0.3, l = centeredImageLayer(bmp, center: .zero), s = w * (0.36 + 0.16 * hash01(i, 5))
            l.bounds = CGRect(x: 0, y: 0, width: s, height: s)
            l.opacity = 0
            path(l, [(0, P(0, 0)), (0.28, P(cos(a) * w * 0.34, sin(a) * w * 0.3)), (1.1, P(cos(a) * w * 0.48, sin(a) * w * 0.36 + w * 0.3))], at: t)
            keys(l, "opacity", [(0, 0), (0.04, 1), (0.45, 0.95), (1.1, 0)], at: t)
            keys(l, "transform.scale", [(0, 0.3), (0.28, 1.1), (1.1, 1.3)], at: t)
            box.addSublayer(l)
        }
        return box
    }
}

extension QuackDirector {

    private typealias Art = HalloweenArt
    private typealias Street = HalloweenStreet
    private typealias HA = HalloweenActs

    /// Puts a layer in the street at `p` from time `t` and takes it away again after so many seconds.
    private func halloweenStage(_ l: CALayer, at p: CGPoint, since t: CFTimeInterval, for seconds: CFTimeInterval, inFront: Bool = false) {
        leave(l, at: p, since: t, inFront: inFront)
        after(seconds) { l.removeFromSuperlayer() }
    }

    /// From side to side so many times, and upright at the end.
    private func halloweenRocking(_ n: Int, each: CFTimeInterval, by a: CGFloat) -> [(CFTimeInterval, CGFloat)] {
        var out: [(CFTimeInterval, CGFloat)] = [(0, 0)]
        for i in 1..<max(2, n) { out.append((CFTimeInterval(i) * each, i % 2 == 0 ? a : -a)) }
        out.append((CFTimeInterval(n) * each, 0))
        return out
    }

    private var halloweenScale: CGFloat { kit.scale * QuackDirector.size }          // pixels to one unit of the street

    // MARK: - Trick or treat

    /// Knocks, and is not in the least surprised by who opens the door.
    func halloweenTreat(_ s: Script, _ sp: Spot) {
        s.go(to: sp.abs - 13, speed: 22)
        s.face(1)
        s.pose(.back)
        s.hop(3, 0.2, at: 0.35)                                         // knock, knock, knock
        s.hop(3, 0.2, at: 0.6)
        s.hop(3, 0.2, at: 0.85)
        s.stand(1.6)
        let t = s.t, at = P(holderX(sp.abs, at: t), 0), dx = s.p.x - at.x
        s.cue { [unowned self] in
            let sc = self.halloweenScale, door = plainLayer()
            let inside = Street.kept("act-door", R(-9, -1, 18, 36), scale: sc, tone: Tone.none) { ctx in
                vGradient(ctx, R(-7, 0, 14, 32), [(0, RGBA(0xFFD27A)), (1, RGBA(0xFF9A3A))])
                ctx.saveGState()
                ctx.clip(to: R(-7, 0, 14, 32))
                // whoever lives here: large, purple, and expecting callers
                let fur = Art.curve([P(-6, -2), P(-6.4, 10), P(-5.4, 20), P(-3, 25), P(0, 26), P(3, 25), P(5.4, 20), P(6.4, 10), P(6, -2)])
                Art.stroke(ctx, fur, QuackArt.ink, 1)
                Art.shade(ctx, fur, RGBA(0x5A2A9A), RGBA(0xA45CF0))
                for k in 0..<18 { let x = -5 + CGFloat(k % 6) * 2, y = 2 + CGFloat(k / 6) * 3.4 + CGFloat(k % 2) * 1.4; strokeLine(ctx, [P(x - 0.7, y), P(x, y - 1), P(x + 0.7, y)], RGBA(0x3E1A74, 0.7), 0.35) }
                for q: CGFloat in [-1, 1] { let h = Art.curve([P(q * 2, 24.6), P(q * 4.6, 29.4), P(q * 4.6, 23)]); Art.stroke(ctx, h, QuackArt.ink, 0.9); Art.fill(ctx, h, RGBA(0xFFE0A0)) }
                for q: CGFloat in [-1, 1] { fillCircle(ctx, P(q * 2.1, 20.6), 2, .white); fillCircle(ctx, P(q * 2.1 - 0.5, 20), 0.9, QuackArt.ink) }
                Art.fill(ctx, Art.curve([P(-3.6, 16.6), P(0, 15.6), P(3.6, 16.6), P(0, 13.2)]), RGBA(0x2A1040))
                for q: CGFloat in [-1.6, 1.4] { fillPoly(ctx, [P(q - 0.6, 16), P(q + 0.6, 16), P(q, 14.6)], .white) }
                let bowl = Art.curve([P(-5, 9.6), P(-3.6, 5.4), P(3.6, 5.4), P(5, 9.6)])
                for (i, x) in [CGFloat(-3.2), -1, 1.2, 3.2].enumerated() { Art.sweet(ctx, P(x, 9.8 + CGFloat(i % 2)), 1.3, Art.sugar[i], rot: CGFloat(i)) }
                Art.stroke(ctx, bowl, QuackArt.ink, 0.9)
                Art.fill(ctx, bowl, RGBA(0xF57E1A))
                for q: CGFloat in [-1, 1] { fillCircle(ctx, P(q * 5, 7.6), 1.5, RGBA(0xA45CF0)) }
                ctx.restoreGState()
                ctx.setStrokeColor(QuackArt.ink.cg)
                ctx.setLineWidth(0.8)
                ctx.stroke(R(-7, 0, 14, 32))
            }.layer(at: .zero)
            let leaf = Street.kept("act-leaf", R(0, 0, 14, 32), scale: sc) { ctx in
                fillRect(ctx, R(0, 0, 14, 32), RGBA(0x5A3A48))
                fillRect(ctx, R(2.4, 11.5, 9.2, 17.5), RGBA(0xFFDFA0, 0.8))
                fillRect(ctx, R(2.4, 2.6, 9.2, 6.4), RGBA(0x7A5262))
                fillCircle(ctx, P(11.6, 14), 0.75, RGBA(0xE8C060))
            }.layer(at: P(-7, 0))
            if Light.lamp > 0.3 { door.addSublayer(Street.glow(P(0, 12), 30, RGBA(0xFFB45A), 0.55)) }
            door.addSublayer(inside)
            door.addSublayer(leaf)
            HA.keys(leaf, "transform.scale.x", [(0, 1), (0.45, 0.14), (4.2, 0.14), (4.6, 1)], at: t)
            HA.keys(door, "opacity", [(0, 0), (0.1, 1), (4.5, 1), (4.7, 0)], at: t)
            self.halloweenStage(door, at: at, since: t, for: 5)
            // the sweets, by way of the air
            let shower = plainLayer()
            for i in 0..<9 {
                let b = ArtCache.bitmap("halloween-sweet-\(i % 6)-\(Int(sc * 100))") { makeBitmap(7, 7, scale: sc, tone: Light.figure) { ctx in Art.sweet(ctx, P(3.5, 3.5), 2, Art.sugar[i % 6], rot: 0.4) } }
                let l = centeredImageLayer(b, center: .zero), d0 = 1.3 + CFTimeInterval(i) * 0.17
                HA.path(l, [(d0, P(-1, 9)), (d0 + 0.2, P(dx * 0.4, 25 + CGFloat(i % 3) * 3)), (d0 + 0.5, P(dx - 8, 2))], at: t, smooth: true)
                HA.keys(l, "opacity", [(d0 - 0.01, 0), (d0, 1), (d0 + 0.48, 1), (d0 + 0.5, 0)], at: t)
                l.opacity = 0
                shower.addSublayer(l)
            }
            self.halloweenStage(shower, at: at, since: t, for: 5, inFront: true)
        }
        s.key(.tilt, [(0.6, 0), (0.8, -0.14), (1.2, -0.14), (1.4, 0)])                 // a polite bow
        for i in 0..<4 { s.hop(3.4, 0.28, at: 1.6 + CFTimeInterval(i) * 0.36) }
        s.stand(3.3)
        s.cue { [unowned self] in self.carry(.halloweenHaul, for: 95) }
        s.pose(.front)
        s.hop(9, 0.45, at: 0.15)
        s.hop(6, 0.4, at: 0.8)
        s.stand(2.1)
        s.still = true
    }

    // MARK: - Boo

    /// Something comes up behind him, and has been looking forward to this.
    func halloweenBoo(_ s: Script) {
        s.pose(.front)
        s.face(1)
        let t = s.t, at = P(s.p.x - 21, QuackDirector.ground)
        s.cue { [unowned self] in
            let sc = self.halloweenScale, box = plainLayer()
            func ghost(_ loud: Bool) -> CALayer {
                Street.kept("act-ghost-\(loud)", R(-22, -4, 44, 48), scale: sc, tone: Light.figure) { ctx in
                    let w: CGFloat = loud ? 30 : 21, h: CGFloat = loud ? 39 : 33, top = P(0, h + 2), g = Art.ghost(top, w: w, h: h)
                    let arms = [-1, 1].map { (q: CGFloat) in loud ? Art.curve([P(q * 9, 24), P(q * 15, 36), P(q * 20, 36), P(q * 18, 25), P(q * 11, 16)]) : Art.curve([P(q * 7, 19), P(q * 12, 21), P(q * 13, 15), P(q * 8, 12)]) }
                    for p in arms + [g] { Art.stroke(ctx, p, QuackArt.ink, 1.3) }
                    for p in arms + [g] { Art.shade(ctx, p, RGBA(0xC2CAF0), .white) }
                    if loud {
                        for q: CGFloat in [-1, 1] { fillEllipse(ctx, R(q * 5.4 - 2.4, 26, 4.8, 7), QuackArt.ink); fillCircle(ctx, P(q * 5.4 - 0.5, 30.8), 1, .white) }
                        Art.fill(ctx, QuackArt.ellipse(P(0, 18.4), 5.4, 6), QuackArt.ink)
                        Art.fill(ctx, QuackArt.ellipse(P(0, 15.4), 3.2, 2.4), RGBA(0xF0608A))
                    } else {
                        Art.ghostFace(ctx, top, w: w, h: h, QuackArt.ink, happy: true)
                        for q: CGFloat in [-1, 1] { drawGlow(ctx, at: P(q * 6.6, 19.6), radius: 2.6, color: RGBA(0xFF8AA8), alpha: 0.7, additive: false) }
                    }
                }.layer(at: .zero)
            }
            if Light.lamp > 0.3 { box.addSublayer(Street.glow(P(0, 20), 34, RGBA(0xDCE4FF), 0.4)) }
            let quiet = ghost(false), loud = ghost(true)
            HA.keys(quiet, "opacity", [(0, 1), (2.99, 1), (3, 0), (4.39, 0), (4.4, 1)], at: t, ease: false)
            HA.keys(loud, "opacity", [(0, 0), (2.99, 0), (3, 1), (4.39, 1), (4.4, 0)], at: t, ease: false)
            HA.keys(loud, "transform.scale", [(3, 0.7), (3.14, 1.18), (3.3, 1)], at: t)
            box.addSublayer(quiet)
            box.addSublayer(loud)
            HA.keys(box, "opacity", [(0, 0), (1.3, 0.96), (6.4, 0.96), (7.4, 0)], at: t)
            HA.keys(box, "transform.translation.y", [(0, -7), (1.4, 5), (2, 3), (3, 5), (3.2, 9), (4.4, 5), (4.6, 8), (4.8, 5), (5, 8), (5.2, 5), (5.4, 8), (5.8, 5), (7.4, 42)], at: t)
            HA.keys(box, "transform.rotation.z", [(0, 0.1), (1, -0.1), (2, 0.1), (3, 0), (4.4, 0), (4.7, -0.14), (5, 0.14), (5.3, -0.14), (5.6, 0), (7.4, 0.2)], at: t)
            self.halloweenStage(box, at: at, since: t, for: 7.6)
            let w = HA.word("BOO!", size: 17, color: RGBA(0xFF9A2E), scale: sc)
            self.pop(w, at: t + 3.05)
            HA.keys(w, "opacity", [(3.04, 0), (3.05, 1), (4.2, 1), (4.5, 0)], at: t, ease: false)
            w.opacity = 0
            self.halloweenStage(w, at: P(at.x - 8, at.y + 62), since: t, for: 4.8, inFront: true)
        }
        s.key(.tilt, [(0.9, 0), (1.3, 0.08), (1.9, -0.06), (2.4, -0.12), (2.95, -0.12), (3.02, 0)])      // is there a draught?
        s.stand(3.05)
        // clean out of his skin
        s.key(.lift, [(0, 0), (0.12, 30), (0.34, 52), (0.56, 34), (0.74, 0)])
        s.key(.sy, [(0, 1), (0.1, 1.35), (0.5, 1.2), (0.74, 0.66), (0.92, 1.1), (1.04, 1)])
        s.key(.sx, [(0, 1), (0.1, 0.8), (0.5, 0.88), (0.74, 1.26), (0.92, 0.95), (1.04, 1)])
        s.wobble(0.2, times: 6, each: 0.09)
        s.shift(dx: 8, toY: QuackDirector.ground, over: 0.9)
        s.move(64, speed: 62, as: .run)
        s.pose(.front)
        s.key(.sy, [(0, 1), (0.25, 0.9), (0.5, 1), (0.75, 0.9), (1, 1)])                  // puffing; then he has to admit it was good
        s.wobble(0.09, times: 7, each: 0.13)
        s.stand(1.9)
        s.still = true
    }

    // MARK: - A pumpkin, from the inside

    /// Somebody's pumpkin comes down beside him. He goes in by the lid, and there is the sound of sawing.
    func halloweenCarve(_ s: Script) {
        let w: CGFloat = 44, h = w * 0.8
        s.pose(.front)
        s.face(1)
        let t = s.t, at = P(s.p.x + 36, QuackDirector.ground - 2)
        // seconds from `t` at which each thing happens
        let land = 0.55, inside = 2.6, cuts: [CFTimeInterval] = [3.5, 4.4, 5.5], lit = 6.6, out = 7.5
        s.cue { [unowned self] in
            let sc = self.halloweenScale, box = plainLayer(), whole = plainLayer()
            whole.addSublayer(Street.kept("act-pumpkin", R(-25, -3, 50, 44), scale: sc) { ctx in Art.pumpkin(ctx, .zero, w: w, Art.paint(0xF57E1A), stem: false) }.layer(at: .zero))
            let lid = Street.kept("act-lid", R(-12, -4, 24, 16), scale: sc) { ctx in
                let p = Art.curve([P(-9, -1), P(-5, 1.8), P(0, 2.6), P(5, 1.8), P(9, -1), P(5, -2), P(2.4, -0.8), P(0, -2.4), P(-2.6, -0.8), P(-5, -2)]), st = Art.curve([P(-1.8, 2), P(-1.2, 6), P(1.4, 9.4), P(4.4, 8.8), P(2.2, 5.6), P(1.8, 2)])
                QuackArt.outline(ctx, [st, p], width: 0.6)
                Art.fill(ctx, st, Art.paint(0x6E7A34))
                Art.shade(ctx, p, Art.paint(0xC85A10), Art.paint(0xFF9A36))
            }.layer(at: P(0, h * 0.95))
            box.addSublayer(lid)
            box.addSublayer(whole)
            let parts: [(CGRect, CGPoint)] = [(R(-22, h * 0.52, 22, 20), P(-9, 24)), (R(0, h * 0.52, 22, 20), P(9, 24)), (R(-22, 0, 44, h * 0.52), P(0, 10))]
            for (i, (clip, from)) in parts.enumerated() {               // an eye, the other eye, and the grin
                let hole = Street.kept("act-hole-\(i)", R(-25, -3, 50, 44), scale: sc, tone: Tone.none) { ctx in
                    ctx.clip(to: clip)
                    Art.carve(ctx, .zero, w: w, face: 0, lit: 0.08)
                }.layer(at: .zero)
                hole.opacity = 0
                HA.keys(hole, "opacity", [(0, 0), (cuts[i], 0), (cuts[i] + 0.01, 1)], at: t, ease: false)
                whole.addSublayer(hole)
                let bit = Street.kept("act-bit", R(-5, -5, 10, 10), scale: sc) { ctx in let p = Art.curve([P(-3.4, -2.4), P(0, 3.4), P(3.4, -2.4)]); QuackArt.outline(ctx, [p], width: 0.5); Art.fill(ctx, p, Art.paint(0xFFB45A)) }.layer(at: from)
                let side: CGFloat = i == 0 ? -1 : 1
                bit.opacity = 0
                HA.keys(bit, "opacity", [(cuts[i], 0), (cuts[i] + 0.01, 1), (cuts[i] + 0.8, 1), (cuts[i] + 1.2, 0)], at: t, ease: false)
                HA.path(bit, [(cuts[i], from), (cuts[i] + 0.25, P(from.x + side * 14, from.y + 16)), (cuts[i] + 0.6, P(from.x + side * 26, 1)), (cuts[i] + 1.2, P(from.x + side * 29, 1))], at: t)
                HA.keys(bit, "transform.rotation.z", [(cuts[i], 0), (cuts[i] + 0.6, -side * 5)], at: t)
                box.addSublayer(bit)
            }
            let glow = plainLayer()                                     // and then there was light
            glow.addSublayer(Street.kept("act-alight", R(-25, -3, 50, 44), scale: sc, tone: Tone.none) { ctx in Art.carve(ctx, .zero, w: w, face: 0, lit: 1) }.layer(at: .zero))
            if let f = Art.flame(0, .zero, w: w, scale: sc, rng: &self.rng) { glow.addSublayer(f) }
            glow.opacity = 1
            HA.keys(glow, "opacity", [(0, 0), (lit, 0), (lit + 0.12, 1), (lit + 0.2, 0.3), (lit + 0.45, 1)], at: t, ease: false)
            whole.addSublayer(glow)
            // it drops in from nowhere, rocks about while he is busy, and is left smiling
            var rock: [(CFTimeInterval, CGFloat)] = [(0, 0), (inside, 0)]
            for i in 0..<12 { rock.append((inside + 0.3 + CFTimeInterval(i) * 0.3, i % 2 == 0 ? 0.05 : -0.05)) }
            rock.append((lit, 0))
            HA.keys(whole, "transform.rotation.z", rock, at: t)
            HA.keys(box, "transform.scale.y", [(0, 1.1), (land, 1), (land + 0.08, 0.74), (land + 0.24, 1.08), (land + 0.38, 1)], at: t)
            HA.keys(box, "transform.translation.y", [(0, 330), (land, 0)], at: t, ease: false)
            HA.path(lid, [(0, P(0, h * 0.95)), (inside - 0.5, P(0, h * 0.95)), (inside - 0.3, P(-5, h * 1.7)), (inside, P(-3, h * 1.5)), (inside + 0.22, P(0, h * 0.95)), (out - 0.05, P(0, h * 0.95)),
                          (out + 0.15, P(-12, h * 2)), (out + 0.62, P(-31, 2))], at: t)
            HA.keys(lid, "transform.rotation.z", [(0, 0), (inside - 0.5, 0), (inside - 0.3, 0.5), (inside + 0.22, 0), (out - 0.05, 0), (out + 0.62, 2.9)], at: t)
            self.leave(box, at: at, since: t, inFront: true)
        }
        s.key(.lift, [(land, 0), (land + 0.15, 13), (land + 0.35, 0)])
        s.key(.tilt, [(land, 0), (land + 0.15, 0.3), (land + 0.5, 0)])
        s.stand(1.7)
        s.leap(toY: QuackDirector.ground + h * 1.02, arc: 20, over: 0.55, dx: 36)             // up on top…
        s.stand(0.1)
        s.shift(dx: 0, toY: QuackDirector.ground + 4, over: 0.25)                              // …and in
        s.pose(nil)
        s.stand(out - 2.6)
        s.pose(.front)
        s.key(.tilt, [(0, 0), (0.62, -6.283), (0.6201, 0)])
        s.leap(toY: QuackDirector.ground, arc: 46, over: 0.62, dx: 38)
        s.key(.sy, [(0, 0.78), (0.16, 1.07), (0.28, 1)])
        s.stand(0.5)
        s.hop(8, 0.45)
        s.hop(6, 0.4, at: 0.6)
        s.stand(1.8)
        s.still = true
    }

    // MARK: - Stuck

    /// His head, when there is a pumpkin on it. The bill has found its own way out.
    private static let halloweenStuckHead: [Wear] = [
        Wear("halloween-stuck", .eyes) { v, sc in
            QuackArt.part(R(-22, -16, 48, 44), scale: sc) { ctx in
                let foot = v == .side ? P(1, -10) : P(1, -11), w: CGFloat = 35
                Art.pumpkin(ctx, foot, w: w, RGBA(0xF57E1A))
                guard v != .back else { return }
                let f = v == .side ? P(foot.x + 5, foot.y) : foot
                let holes = Art.face(0, f, w: v == .side ? 27 : w)
                Art.stroke(ctx, holes, RGBA(0x6A2A08), 1)
                Art.fill(ctx, holes, RGBA(0x2A120A))
                for x: CGFloat in [-0.17, 0.17] { fillEllipse(ctx, R(f.x + x * w * (v == .side ? 0.77 : 1) - 1.3, foot.y + w * 0.455, 2.6, 3), .white); fillCircle(ctx, P(f.x + x * w * (v == .side ? 0.77 : 1), foot.y + w * 0.49), 0.95, QuackArt.ink) }
                let b = v == .side ? Art.curve([P(10, 1), P(17, 1.4), P(23.4, -1), P(23, -4), P(16, -5.4), P(10, -4)]) : Art.curve([P(-5, 1), P(1, 2), P(7, 1), P(8, -4.6), P(1, -7), P(-6, -4.6)])
                QuackArt.outline(ctx, [b], width: 0.55)
                Art.shade(ctx, b, QuackArt.yellowBottom, QuackArt.yellowTop)
                QuackArt.crease(ctx, v == .side ? [P(11, -2), P(17, -2), P(23, -2.6)] : [P(-5, -3.6), P(1, -5), P(7, -3.6)], QuackArt.yellowSeam, 0.5)
            }
        },
        Wear("halloween-bare", .hat) { _, _ in nil },
    ]

    /// A pumpkin comes off a window sill and fits him exactly.
    func halloweenStuck(_ s: Script) {
        s.pose(.front)
        s.face(1)
        let t = s.t, fall = 0.9
        s.cue { [unowned self] in
            let l = Street.kept("act-falling", R(-20, -2, 40, 36), scale: self.kit.scale) { ctx in Art.jack(ctx, .zero, w: 35, face: 0) }.layer(at: .zero)
            HA.path(l, [(0, P(8, 230)), (fall, P(0, 17))], at: t)
            HA.keys(l, "transform.rotation.z", [(0, 2.4), (fall, 0)], at: t)
            self.fx.addSublayer(l)
            self.after(fall) { l.removeFromSuperlayer() }
        }
        s.key(.tilt, [(0.3, 0), (0.5, -0.12), (0.88, -0.12), (0.92, 0)])
        s.stand(fall)
        var before: (list: [Wear], until: CFTimeInterval) = ([], 0)
        s.cue { [unowned self] in
            before = (self.outfit, self.gearUntil)
            self.outfit += QuackDirector.halloweenStuckHead
            self.gearUntil = self.scene.now + 60
            self.dress()
            self.stars(for: 1.1)
        }
        s.key(.sy, [(0, 0.7), (0.16, 1.1), (0.3, 1)])
        s.key(.sx, [(0, 1.18), (0.16, 0.95), (0.3, 1)])
        s.stand(1.3)
        // which way was he going?
        s.move(26, speed: 34, as: .run)
        s.key(.tilt, [(0, 0), (0.1, 0.34), (0.3, -0.1), (0.5, 0)])      // not that way
        s.stand(0.55)
        s.move(-34, speed: 40, as: .run)
        s.key(.tilt, [(0, 0), (0.1, -0.34), (0.3, 0.1), (0.5, 0)])      // nor that
        s.stand(0.55)
        for i in 0..<6 { s.face(i % 2 == 0 ? 1 : -1); s.stand(0.16) }
        s.face(1)
        s.pose(.front)
        for i in 0..<3 {                                                // heave
            let d = CFTimeInterval(i) * 0.5
            s.key(.sy, [(d, 1), (d + 0.24, 1.16 + CGFloat(i) * 0.06), (d + 0.4, 0.96), (d + 0.48, 1)])
        }
        s.wobble(0.1, times: 9, each: 0.15)
        s.stand(1.6)
        let t1 = s.t, here = s.p
        s.cue { [unowned self] in
            self.outfit = before.list
            self.gearUntil = before.until
            self.dress()
            let sc = self.halloweenScale, box = plainLayer()
            let l = Street.kept("act-loose", R(-12, -11, 24, 24), scale: sc) { ctx in Art.jack(ctx, P(0, -8.4), w: 21, face: 0) }.layer(at: .zero)
            // up it goes, and lands a little way off, facing whoever it was that laughed
            HA.path(l, [(0, P(0, 24)), (0.3, P(14, 72)), (0.5, P(22, 78)), (0.95, P(40, 9)), (1.15, P(46, 18)), (1.4, P(52, 9))], at: t1)
            HA.keys(l, "transform.rotation.z", [(0, 0), (0.95, -5), (1.4, -6.283)], at: t1)
            box.addSublayer(l)
            self.leave(box, at: P(here.x, QuackDirector.ground), since: t1)
        }
        s.key(.lift, [(0, 0), (0.14, 10), (0.36, 0)])
        s.wobble(0.2, times: 7)
        s.stand(1.9)
        s.still = true
    }

    // MARK: - The cauldron

    private func halloweenFrog() -> CALayer {
        let all = plainLayer(), sc = kit.scale
        let legs = Street.kept("frog-legs", R(-15, -2, 30, 12), scale: sc, tone: Light.figure) { ctx in
            for q: CGFloat in [-1, 1] {
                let th = QuackArt.ellipse(P(q * 9, 4.6), 5, 4.2, rot: q * 0.5), f = Art.curve([P(q * 5, 0), P(q * 9, 2), P(q * 14, 0.6), P(q * 11, -1)])
                QuackArt.outline(ctx, [th, f], width: 0.6)
                Art.shade(ctx, th, RGBA(0x3A8A3A), RGBA(0x62C04A))
                Art.fill(ctx, f, RGBA(0x8AD85A))
            }
        }.layer(at: .zero)
        let body = Street.kept("frog", R(-16, 0, 32, 32), scale: sc, tone: Light.figure) { ctx in
            let b = Art.curve([P(-8, 2), P(-10, 8), P(-9.6, 14), P(-6, 18), P(6, 18), P(9.6, 14), P(10, 8), P(8, 2), P(0, 1)])
            let eyes = [-1, 1].map { (q: CGFloat) in QuackArt.ellipse(P(q * 5.4, 18.6), 4, 4) }
            QuackArt.outline(ctx, [b] + eyes, width: 0.65)
            Art.shade(ctx, b, RGBA(0x3E9A3E), RGBA(0x8AE05A))
            fillEllipse(ctx, R(-5.6, 2, 11.2, 9), RGBA(0xE8F8B0))
            for e in eyes { Art.fill(ctx, e, RGBA(0x8AE05A)) }
            for q: CGFloat in [-1, 1] { fillCircle(ctx, P(q * 5.4, 19), 2.7, .white); fillCircle(ctx, P(q * 5.4, 19), 1.4, QuackArt.ink) }
            // it still has his bill
            let bill = Art.curve([P(-6, 14), P(0, 15.6), P(6, 14), P(6.6, 9.6), P(0, 7.8), P(-6.6, 9.6)])
            QuackArt.outline(ctx, [bill], width: 0.55)
            Art.shade(ctx, bill, QuackArt.yellowBottom, QuackArt.yellowTop)
            QuackArt.crease(ctx, [P(-6, 10.8), P(0, 9.6), P(6, 10.8)], QuackArt.yellowSeam, 0.5)
            for q: CGFloat in [-1, 1] { strokeLine(ctx, [P(q * 1.3, 13.6), P(q * 1.5, 12.4)], QuackArt.ink, 0.45) }
            let crown = CGMutablePath()                                 // well, it might have worked
            crown.addLines(between: [P(-3.6, 21), P(-4.4, 26), P(-2, 24), P(0, 27), P(2, 24), P(4.4, 26), P(3.6, 21)])
            crown.closeSubpath()
            QuackArt.outline(ctx, [crown], width: 0.5)
            Art.fill(ctx, crown, RGBA(0xF8D048))
        }.layer(at: .zero)
        all.addSublayer(legs)
        all.addSublayer(body)
        QuackPose.loop(body, "transform.scale.y", [1, 1.04, 1], period: 0.9)
        return all
    }

    /// Finds a cauldron, adds a pinch of something, and tries a spoonful.
    func halloweenCauldron(_ s: Script) {
        s.pose(.front)
        s.face(1)
        let t = s.t, at = P(s.p.x + 31, QuackDirector.ground + 1), ladle = Carry("halloween-ladle") { v, sc in
            QuackArt.part(R(-8, -14, 24, 34), scale: sc) { ctx in
                ctx.rotate(by: v == .side ? -0.9 : -0.3)
                strokeLine(ctx, [P(0, -3), P(0, 15)], QuackArt.ink, 2)
                strokeLine(ctx, [P(0, -3), P(0, 15)], RGBA(0xC89A60), 1.1)
                QuackArt.outline(ctx, [QuackArt.ellipse(P(0, 16), 3, 2.3)], width: 0.5)
                fillEllipse(ctx, R(-3, 13.7, 6, 4.6), RGBA(0xA87A44))
                fillEllipse(ctx, R(-2.2, 14.6, 4.4, 3), RGBA(0x86FF5E))
            }
        }
        let tasted = 5.0, back = 9.0
        s.cue { [unowned self] in
            let sc = self.halloweenScale, pot = plainLayer(), c = Street.cauldron(scale: sc, rng: &self.rng)
            let small = plainLayer()
            small.transform = CATransform3DMakeScale(0.82, 0.82, 1)
            c.position = P(-34, 0)
            small.addSublayer(c)
            pot.addSublayer(small)
            self.pop(pot, at: t + 0.5)
            HA.keys(pot, "opacity", [(0.49, 0), (0.5, 1)], at: t, ease: false)
            self.leave(pot, at: at, since: t)
            self.halloweenStage(HA.puff(RGBA(0xB264FF), width: 52, at: t + 0.42, scale: sc), at: P(at.x, at.y + 16), since: t, for: 2, inFront: true)
        }
        s.key(.lift, [(0.45, 0), (0.6, 10), (0.8, 0)])
        s.stand(1.5)
        var before: (thing: Carry?, until: CFTimeInterval) = (nil, 0)
        s.cue { [unowned self] in
            before = (self.held, self.heldUntil)
            self.carry(ladle, for: 30)
        }
        s.move(8, speed: 16, as: .walk)
        s.key(.tilt, halloweenRocking(10, each: 0.2, by: 0.11))         // round and round
        for i in 0..<4 { s.hop(3, 0.3, at: Double(i) * 0.6 + 0.1) }
        s.pose(.back)
        let stirred = s.t - t
        s.stand(max(0.4, 4.1 - stirred))
        s.pose(.front)
        s.key(.tilt, [(0.1, 0), (0.3, -0.2), (0.75, -0.2), (0.88, 0)])                          // a good mouthful
        s.stand(tasted - (s.t - t))
        s.cue { [unowned self] in
            let sc = self.kit.scale, now = t + tasted, hops = 3
            self.held = before.thing
            self.heldUntil = before.until
            self.dress()
            let frog = self.halloweenFrog(), mover = plainLayer()
            mover.addSublayer(frog)
            var up: [(CFTimeInterval, CGFloat)] = [(0, 0), (0.9, 0)]
            for i in 0..<hops { let d = 1.0 + Double(i) * 0.6; up += [(d, 0), (d + 0.2, 19), (d + 0.42, 0)] }
            HA.keys(frog, "transform.translation.y", up, at: now)
            HA.keys(mover, "opacity", [(0, 0), (0.12, 1), (back - tasted, 1), (back - tasted + 0.1, 0)], at: now)
            self.fx.addSublayer(mover)
            self.after(back - tasted + 0.2) { mover.removeFromSuperlayer() }
            for (d, c) in [(0.0, RGBA(0x86E84E)), (back - tasted, RGBA(0x86E84E))] {
                let p = HA.puff(c, width: 54, at: now + d, scale: sc)
                p.position = P(0, 16)
                self.fx.addSublayer(p)
                self.after(d + 1.3) { p.removeFromSuperlayer() }
            }
            let w = HA.word("RIBBIT?", size: 11, color: RGBA(0x9AF06A), scale: sc)
            w.position = P(2, 44)
            w.opacity = 0
            self.pop(w, at: now + 3.0)
            HA.keys(w, "opacity", [(2.99, 0), (3, 1), (3.8, 1), (3.95, 0)], at: now, ease: false)
            self.fx.addSublayer(w)
            self.after(4.2) { w.removeFromSuperlayer() }
        }
        s.stand(0.14)
        s.pose(nil)
        s.stand(0.86)
        for _ in 0..<3 { s.shift(dx: -7, toY: QuackDirector.ground, over: 0.42); s.stand(0.18) }
        s.stand(max(0.2, back + 0.12 - (s.t - t)))
        s.pose(.front)
        s.key(.sy, [(0, 0.8), (0.18, 1.08), (0.32, 1)])
        s.wobble(0.16, times: 7, each: 0.12)                                                     // shakes himself, and says no more about it
        s.stand(1.7)
        s.still = true
    }

    // MARK: - The mash

    /// Two gentlemen with nothing on, not even skin, come up to join him for the monster dance.
    func halloweenMash(_ s: Script) {
        s.pose(.front)
        s.face(1)
        let t = s.t, middle = P(s.p.x, QuackDirector.ground), beat: CFTimeInterval = 0.5, show = 0.9 + beat * 17
        s.cue { [unowned self] in
            let sc = self.halloweenScale, box = plainLayer()
            if Light.lamp > 0.3 {                                       // somebody has brought lights
                for (i, c) in [RGBA(0xFF8A1E), RGBA(0xA24DFF), RGBA(0x62F05A)].enumerated() {
                    let g = Street.glow(P(CGFloat(i - 1) * 34, -1), 36, c, 0.75, squash: 0.3)
                    QuackPose.loop(g, "opacity", [0.9, 0.15, 0.15, 0.9], period: beat * 3, phase: CGFloat(i) / 3, ease: false)
                    box.addSublayer(g)
                }
            }
            for q: CGFloat in [-1, 1] {
                let k = HalloweenFolk.skeleton(scale: sc, hat: q > 0, turn: -q * 0.4), rise = plainLayer()
                k.all.transform = CATransform3DMakeScale(0.94, 0.94, 1)
                rise.position = P(q * 31, 0)
                rise.addSublayer(k.all)
                // up out of the sidewalk; at the end, all at once, down again
                HA.keys(rise, "transform.scale.y", [(0, 0.01), (0.35, 1.12), (0.5, 0.95), (0.62, 1), (show - 0.1, 1), (show, 1.1), (show + 0.22, 0.05)], at: t)
                HA.keys(rise, "opacity", [(0, 0), (0.05, 1), (show + 0.18, 1), (show + 0.26, 0)], at: t, ease: false)
                QuackPose.loop(k.all, "transform.translation.y", [0, 4, 0], period: beat)
                QuackPose.loop(k.torso, "transform.rotation.z", [-0.1, 0.1, -0.1], period: beat * 2)
                QuackPose.loop(k.skull, "transform.rotation.z", [0.26, -0.26, 0.26], period: beat * 2)
                for (i, a) in k.arms.enumerated() {
                    let o: CGFloat = i == 0 ? -1 : 1                    // arms out in front, then up, then wherever they like
                    QuackPose.loop(a, "transform.rotation.z", [o * 0.5, o * 2.5, o * 2.1, o * 2.6, o * 0.5, o * 1.5, o * 0.9, o * 1.5, o * 0.5], period: beat * 8, phase: q > 0 ? 0 : 0.5)
                }
                for (i, l) in k.legs.enumerated() { QuackPose.loop(l, "transform.rotation.z", i == 0 ? [-0.34, 0.04, -0.34] : [0.04, 0.34, 0.04], period: beat * 2) }
                box.addSublayer(rise)
            }
            self.halloweenStage(box, at: middle, since: t, for: show + 0.5)
            self.after(0.9) { [weak self] in self?.notes(for: show - 1.4) }
        }
        s.hop(8, 0.35, at: 0.15)                                        // oh!
        s.stand(0.9)
        for i in 0..<17 {
            let way: CGFloat = i % 2 == 0 ? 1 : -1
            s.hop(i % 4 == 3 ? 10 : 5, beat * 0.84)
            s.key(.tilt, [(0, 0), (beat * 0.5, 0.2 * way), (beat * 0.96, 0)])
            if i == 7 || i == 15 {                                      // and turn
                s.pose(.back)
            } else if i == 8 {
                s.pose(.front)
            }
            s.shift(dx: way * (i < 8 ? 5 : 7), toY: QuackDirector.ground, over: beat)
        }
        s.pose(.front)
        s.stand(0.5)
        s.key(.tilt, [(0.2, 0), (0.4, 0.1), (1.0, 0.1), (1.2, 0)])      // where did they go?
        s.stand(1.5)
        s.still = true
    }

    // MARK: - A lift home

    /// Sitting up behind the witch, holding on.
    func halloweenBroom(_ now: CFTimeInterval) -> Bool {
        guard HalloweenSky.clear(at: now) else { return false }
        let rider = plainLayer(), pose = QuackPose(.front, kit: kit)
        pose.layer.transform = CATransform3DMakeScale(0.94, 0.94, 1)
        rider.addSublayer(pose.layer)
        QuackPose.loop(rider, "transform.rotation.z", [-0.16, 0.08, -0.1, 0.12, -0.16], period: 1.9)
        everyPose.append(pose)
        dress()
        let dur = HalloweenSky.flyWitch(scene, at: now, rider: rider)
        let s = Script(self, at: now, from: P(-400, QuackDirector.ground), pose: nil, facing: 1)
        s.name = "halloweenBroom"
        s.hold(dur - 1)
        s.endPlace = .behind
        s.cue { [unowned self] in self.everyPose.removeAll { $0 === pose } }
        install(s)
        return true
    }

    // MARK: - Casa Gloomy

    /// Up the path, in at the front door, and out of it again rather faster.
    func halloweenVisit(_ s: Script, _ sp: Spot) {
        let step = HalloweenHouse.crown + 1, small: CGFloat = 0.74
        s.go(to: sp.abs, speed: 23)
        s.pose(.back)
        s.face(1)
        s.key(.tilt, [(0.3, 0), (0.6, 0.12), (1.1, 0.12), (1.3, 0)])    // it does not look so bad
        s.stand(1.4)
        let t = s.t, x0 = holderX(sp.abs, at: t)
        let arrive = 1.7, shut = 2.9, fright = 4.1, out = 5.1
        s.key(.sx, [(0, 1), (arrive, small)])
        s.key(.sy, [(0, 1), (arrive, small)])
        s.key(.tilt, halloweenRocking(8, each: arrive / 8, by: 0.1))
        s.shift(dx: 0, toY: step, over: arrive)
        s.cue { [unowned self] in
            let sc = self.halloweenScale, stage = plainLayer()
            // the doorway, with somebody in it
            let arch = CGMutablePath()
            arch.move(to: P(-11.5, 0))
            arch.addLine(to: P(-11.5, 16))
            arch.addQuadCurve(to: P(0, 34), control: P(-11.5, 28))
            arch.addQuadCurve(to: P(11.5, 16), control: P(11.5, 28))
            arch.addLine(to: P(11.5, 0))
            arch.closeSubpath()
            let dark = Street.kept("act-hall", R(-14, -1, 28, 37), scale: sc, tone: Tone.none) { ctx in
                ctx.clip(to: R(-14, -1, 28, 19))                        // the rest of it is behind the name over the gate
                Art.shade(ctx, arch, RGBA(0x2E6A34), RGBA(0x0C0618))
                for (x, y, k) in [(CGFloat(-5), CGFloat(11), CGFloat(1)), (5, 13.4, 0.8), (1, 7, 0.7)] { for q: CGFloat in [-1, 1] { fillEllipse(ctx, R(x + q * 1.9 * k - 1.1 * k, y, 2.2 * k, 2.8 * k), RGBA(0xFFE14A)) } }
            }.layer(at: .zero)
            HA.keys(dark, "opacity", [(0, 0), (arrive - 0.25, 0), (arrive - 0.05, 1), (shut - 0.4, 1), (shut - 0.2, 0), (out - 0.2, 0), (out - 0.1, 1), (out + 2.6, 1), (out + 2.9, 0)], at: t, ease: false)
            dark.opacity = 0
            stage.addSublayer(dark)
            // every window in the place, lighting up at the sight of him
            let flash = Street.kept("act-flash", R(-196, 0, 392, 292), scale: 0.7, tone: Tone.none) { ctx in
                for x in stride(from: CGFloat(-74), through: 74, by: 29.6) { drawGlow(ctx, at: P(x, 68), radius: 32, color: RGBA(0xA8FF7A), alpha: 0.9, lamp: false) }
                for (x, y) in [(CGFloat(-118), CGFloat(118)), (-78, 24), (-52, 24), (50, 24), (74, 24), (107, 122), (0, 109), (-117, 174), (-160, 24), (154, 22)] { drawGlow(ctx, at: P(x, y), radius: 34, color: RGBA(0xA8FF7A), alpha: 0.9, lamp: false) }
            }.layer(at: .zero)
            flash.opacity = 0
            HA.keys(flash, "opacity", [(0, 0), (fright, 0), (fright + 0.06, 1), (fright + 0.2, 0.2), (fright + 0.3, 1), (fright + 0.5, 0.3), (fright + 0.62, 1), (out + 0.5, 0)], at: t, ease: false)
            stage.addSublayer(flash)
            self.halloweenStage(stage, at: P(x0, step), since: t, for: out + 4)
            // and out of the windows come the other guests, to see what the noise was
            let guests = plainLayer()
            for i in 0..<8 {
                let g = HalloweenSky.spook(CGFloat([26, 20, 30, 18, 24, 22, 28, 19][i]), scale: sc, rng: &self.rng), from = [P(-74, 62), P(-44, 62), P(74, 62), P(44, 62), P(-117, 168), P(107, 116), P(0, 104), P(-116, 112)][i], d = fright + 0.15 + Double(i) * 0.11
                let side: CGFloat = from.x < 0 ? -1 : 1
                let l = plainLayer()
                l.addSublayer(g)
                l.opacity = 0
                HA.path(l, [(d, from), (d + 0.7, P(from.x + side * 26, from.y + 50)), (d + 1.6, P(from.x - side * 6, from.y + 104)), (d + 2.8, P(from.x + side * 30, from.y + 170))], at: t, smooth: true)
                HA.keys(l, "opacity", [(d, 0), (d + 0.12, 1), (d + 1.7, 0.9), (d + 2.8, 0)], at: t)
                guests.addSublayer(l)
            }
            let w = HA.word("QUACK!", size: 21, color: RGBA(0xFFD84A), scale: sc)
            w.position = P(0, 78)
            w.opacity = 0
            self.pop(w, at: t + fright + 0.1)
            HA.keys(w, "opacity", [(fright + 0.09, 0), (fright + 0.1, 1), (out + 0.1, 1), (out + 0.4, 0)], at: t, ease: false)
            guests.addSublayer(w)
            self.halloweenStage(guests, at: P(x0, step), since: t, for: out + 4, inFront: true)
        }
        s.key(.alpha, [(0, 1), (0.5, 1), (0.8, 0)])
        s.key(.sx, [(0, small), (0.5, small), (0.8, small * 0.8)])
        s.key(.sy, [(0, small), (0.5, small), (0.8, small * 0.8)])
        s.stand(0.85)
        s.pose(nil)
        s.stand(out - (s.t - t))
        // down the path without touching most of it
        s.pose(.run)
        s.cue { [unowned self] in self.carry(.halloweenHaul, for: 95) }                         // one of them had filled his pail, all the same
        s.key(.alpha, [(0, 0), (0.08, 1)])
        s.key(.sx, [(0, small), (0.7, 1)])
        s.key(.sy, [(0, small), (0.7, 1)])
        s.key(.lift, [(0, 0), (0.3, 16), (0.7, 0)])
        s.shift(dx: 24, toY: QuackDirector.ground, over: 0.7)
        s.move(118, speed: 74, as: .run)
        s.pose(.front)
        s.key(.sy, [(0, 1), (0.25, 0.9), (0.5, 1), (0.75, 0.9), (1, 1)])
        s.stand(1.4)
        s.hop(7, 0.45, at: 0.1)                                          // and then he notices the pail
        s.hop(5, 0.4, at: 0.7)
        s.stand(1.4)
        s.still = true
    }
}
