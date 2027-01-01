import AppKit
import QuartzCore

// MARK: - What he wears and carries in winter

extension Wear {

    /// A quilted waistcoat: his wings stay out, or he could not wave them about.
    static let winterParka = Wear("winterParka", .body) { v, s in
        let side = v == .side
        let shapes = side ? [QuackArt.ellipse(P(-0.5, 13.4), 13.3, 10.9), QuackArt.ellipse(P(2.6, 20.8), 9.8, 8.0)]
                          : [QuackArt.ellipse(P(0, 14), 14.4, 10.8), QuackArt.ellipse(P(0.4, 21), 11.3, 8.3)]
        return QuackArt.part(R(-17, 0, 34, 31), scale: s) { ctx in
            QuackArt.outline(ctx, shapes, width: 0.5)
            QuackArt.cloth(ctx, shapes, box: R(-15, 3, 30, 27), top: RGBA(0x2E8AA8), bottom: RGBA(0x17506E), seed: 331) {
                for k in 0..<5 {                                                   // the quilting
                    let y = 6.4 + CGFloat(k) * 4.6
                    QuackArt.crease(ctx, [P(-16, y + 1.2), P(0, y - 1), P(16, y + 1.2)], RGBA(0x0C2E44, 0.55), 0.5)
                    QuackArt.crease(ctx, [P(-16, y + 1.9), P(0, y - 0.3), P(16, y + 1.9)], RGBA(0xBFE8F4, 0.35), 0.35)
                }
                if v == .front {
                    strokeLine(ctx, [P(0.4, 2), P(0.4, 30)], RGBA(0x0C2E44, 0.8), 0.8)
                    strokeLine(ctx, [P(0.4, 2), P(0.4, 30)], RGBA(0xF2D070), 0.35)
                }
            }
        }
    }

    /// The hood that goes with it, trimmed with something warm.
    static let winterHood = Wear("winterHood", .hood) { v, s in
        QuackArt.part(R(-20, -8, 40, 26), scale: s) { ctx in
            let fur = RGBA(0xE8D8C0), cloth = RGBA(0x2E8AA8), low = RGBA(0x17506E)
            func trim(_ pts: [CGPoint], _ rad: CGFloat) {
                let tufts = pts.enumerated().map { QuackArt.ellipse($1, rad * ($0 % 2 == 0 ? 1 : 0.86), rad * ($0 % 2 == 0 ? 0.9 : 1)) }
                QuackArt.outline(ctx, tufts, width: 0.45)
                QuackArt.cloth(ctx, tufts, box: R(-18, -6, 36, 24), top: RGBA(0xFFF8EA), bottom: fur.scaled(0.86), seed: 342)
            }
            switch v {
            case .back:
                let shell = QuackArt.smooth([P(-13, -4), P(-15.6, 3), P(-13.6, 9.6), P(-7, 14), P(1, 14.6), P(10, 12), P(16, 6), P(17, -1), P(12, -5), P(0, -5)])
                QuackArt.outline(ctx, [shell], width: 0.55)
                QuackArt.cloth(ctx, [shell], box: R(-16, -5, 33, 20), top: cloth, bottom: low, seed: 341) {
                    QuackArt.crease(ctx, [P(0.6, 14), P(0, 5), P(0.6, -4)], RGBA(0x0C2E44, 0.6), 0.5)
                }
            case .front:
                // a ring round his face, open in the middle
                let n = 19
                let shell = CGMutablePath()
                shell.addPath(QuackArt.smooth([P(-13, -4), P(-16, 3), P(-14, 10), P(-7, 15), P(1, 15.6), P(10, 13), P(16.6, 7), P(18, 0), P(13, -5), P(0, -3)]))
                shell.addPath(QuackArt.ellipse(P(0.6, 4), 12.2, 7.6, rot: -0.08))
                ctx.addPath(shell)
                ctx.setFillColor(low.cg)
                ctx.fillPath(using: .evenOdd)
                trim((0...n).map { let a = CGFloat.pi * (-0.1 + 1.2 * CGFloat($0) / CGFloat(n)); return P(0.8 + cos(a) * 14.2, 4.2 + sin(a) * 9.6) }, 2.5)
            case .side:
                let shell = QuackArt.smooth([P(2, -4), P(-9, -3.6), P(-13.4, 2), P(-9.6, 8.6), P(-2, 12.4), P(4.4, 12), P(3.4, 6), P(1.6, 1)])
                QuackArt.outline(ctx, [shell], width: 0.55)
                QuackArt.cloth(ctx, [shell], box: R(-13, -4, 18, 17), top: cloth, bottom: low, seed: 343)
                trim((0...6).map { let u = CGFloat($0) / 6; return P(2.4 + 3.2 * u * u, -3.4 + 15 * u) }, 2.1)
            }
        }
    }

    /// Pulled right down, with holes where his eyes ought to be. Only the bill will not go in.
    static let winterBalaclava = Wear("winterBalaclava", .hood) { v, s in
        QuackArt.part(R(-18, -7, 36, 26), scale: s) { ctx in
            let side = v == .side
            let shape = side ? QuackArt.headSideShape : QuackArt.headFrontShape
            let pom = side ? QuackArt.ellipse(P(0.6, 11.4), 2.8, 2.7) : QuackArt.ellipse(P(-2.2, 14.2), 3, 2.9)
            QuackArt.outline(ctx, [shape, pom], width: 1.0)
            let box = side ? R(-11, -3, 23, 13) : R(-14, -5, 30, 18)
            ctx.addPath(shape)
            ctx.setStrokeColor(RGBA(0xC8402E).cg)
            ctx.setLineWidth(0.9)
            ctx.strokePath()
            QuackArt.cloth(ctx, [shape], box: box, top: RGBA(0xEE6A3E), bottom: RGBA(0xA83226), seed: 351) {
                var x = box.minX
                while x < box.maxX {                                               // ribbing
                    fillRect(ctx, R(x, box.minY, 0.45, box.height), RGBA(0x6A1810, 0.35))
                    x += 1.7
                }
                let y = side ? 1.4 : 0.2
                strokeLine(ctx, [P(-18, y), P(18, y - 0.8)], RGBA(0xF8E8D0), 1.7)
            }
            QuackArt.cloth(ctx, [pom], box: R(-5, 10, 9, 8), top: RGBA(0xFFFFFF), bottom: RGBA(0xD0C8C0), seed: 352)
            guard v != .back else { return }
            for (c, rx, ry, rot) in side ? [(P(6.5, 5.2), CGFloat(1.45), CGFloat(1.9), CGFloat(-0.15))] : [(P(-7.2, 6.3), 1.55, 2.0, 0.14), (P(6.9, 5.5), 1.4, 1.82, -0.22)] {
                let hole = QuackArt.ellipse(c, rx + 1.7, ry + 1.3, rot: rot)
                QuackArt.outline(ctx, [hole], width: 0.4)
                ctx.addPath(hole)
                ctx.setFillColor(RGBA(0xC9C9CC).cg)
                ctx.fillPath()
                QuackArt.eye(ctx, c, rx, ry, rot: rot)
            }
        }
    }
}

extension Carry {

    /// A pair of skates by their laces.
    static let winterSkates = Carry("winterSkates") { v, s in
        QuackArt.part(R(-13, -19, 26, 24), scale: s) { ctx in
            for (x, y) in [(CGFloat(-4.6), CGFloat(-14)), (CGFloat(3.4), CGFloat(-16.4))] {
                strokeLine(ctx, [P(0, 1), P(x - 0.6, y + 8)], RGBA(0xF4EEDC), 0.6)
                let b = QuackArt.smooth([P(x - 3.4, y + 2), P(x - 3.2, y + 9), P(x + 1.2, y + 9), P(x + 1.4, y + 5.4), P(x + 4.6, y + 4), P(x + 4.8, y + 2)])
                QuackArt.outline(ctx, [b], width: 0.5)
                WinterArt.boot(ctx, P(x, y), 9, facing: 1, white: false)
            }
            fillCircle(ctx, P(0, 1), 0.9, RGBA(0xF4EEDC))
        }
    }

    /// A snow shovel, over his shoulder as near as he can manage.
    static let winterShovel = Carry("winterShovel") { v, s in
        QuackArt.part(R(-20, -14, 40, 50), scale: s) { ctx in
            let lean: CGFloat = v == .side ? -0.34 : 0.34
            ctx.rotate(by: lean)
            strokeLine(ctx, [P(0, -11), P(0, 20)], QuackArt.ink, 2.6)
            strokeLine(ctx, [P(0, -11), P(0, 20)], RGBA(0xC8965A), 1.5)
            let grip = CGPath(roundedRect: R(-3, -13, 6, 2.6), cornerWidth: 1.2, cornerHeight: 1.2, transform: nil)
            let blade = QuackArt.smooth([P(-5.6, 20), P(-6, 27), P(-5.4, 32.6), P(0, 33.4), P(5.4, 32.6), P(6, 27), P(5.6, 20), P(0, 18.6)])
            QuackArt.outline(ctx, [grip, blade], width: 0.5)
            ctx.addPath(grip)
            ctx.setFillColor(RGBA(0x2A2E3A).cg)
            ctx.fillPath()
            QuackArt.cloth(ctx, [blade], box: R(-6, 18, 12, 16), top: RGBA(0xE84A40), bottom: RGBA(0xB02A2C), seed: 361)
            for x: CGFloat in [-2, 2] { strokeLine(ctx, [P(x, 21), P(x, 31)], RGBA(0x7A1418, 0.6), 0.5) }
        }
    }

    /// Hot chocolate, with more marshmallows than is strictly sensible.
    static let winterChocolate = Carry("winterChocolate") { _, s in
        QuackArt.part(R(-7, -6, 16, 24), scale: s) { ctx in
            let mug = CGPath(roundedRect: R(-4.4, -4, 8.8, 9.4), cornerWidth: 1.4, cornerHeight: 1.4, transform: nil)
            let ear = QuackArt.ellipse(P(5, 0.8), 2.4, 2.9)
            QuackArt.outline(ctx, [mug], width: 0.5)
            ctx.addPath(ear)
            ctx.setStrokeColor(QuackArt.ink.cg)
            ctx.setLineWidth(2.1)
            ctx.strokePath()
            ctx.addPath(ear)
            ctx.setStrokeColor(RGBA(0x2A72B8).cg)
            ctx.setLineWidth(1.1)
            ctx.strokePath()
            QuackArt.cloth(ctx, [mug], box: R(-4.4, -4, 8.8, 9.4), top: RGBA(0x4A9AE0), bottom: RGBA(0x24589A), seed: 371)
            WinterArt.flake(ctx, P(-0.4, 0.4), 2.6, .white)
            for (x, y) in [(CGFloat(-2.9), CGFloat(5.2)), (0.1, 5.6), (2.8, 5.1), (-1.4, 7.4), (1.5, 7.5)] {
                let m = CGPath(roundedRect: R(x - 1.3, y - 0.4, 2.6, 2.3), cornerWidth: 0.7, cornerHeight: 0.7, transform: nil)
                QuackArt.outline(ctx, [m], width: 0.3)
                ctx.addPath(m)
                ctx.setFillColor(RGBA(0xFFF8F4).cg)
                ctx.fillPath()
            }
            WinterArt.steam(ctx, P(-1.6, 10.6), 6, 0.75)
            WinterArt.steam(ctx, P(2, 10.4), 5, 0.6)
        }
    }
}

// MARK: - What he gets up to

extension QuackDirector {

    /// On top of the ones that only need snow.
    private static func isWinterHill(_ k: Spot.Kind) -> Bool { if case .place("winterhill") = k { return true } else { return false } }

    static var winterActs: [Act] {
        [
            .anywhere("wintershovel") { $0.winterShovelling($1) },
            .anywhere("winterfishing") { $0.winterFishing($1) },
            .anywhere("wintergoalie") { $0.winterGoalie($1) },
            .anywhere("winterbrazier") { $0.winterBrazier($1) },
            .anywhere("winterbreath") { $0.winterBreath($1) },
            Act(name: "winterhill", place: isWinterHill) { d, s, now in
                // the far end of the run has to be in the picture as well by the time he gets there
                guard let sp = d.spot(s, now, isWinterHill) else { return false }
                let hx = d.holderX(sp.abs, at: now)
                guard hx - max(0, hx - s.p.x) * d.v0 / 38 < d.W - 364 else { return false }
                d.used.insert(sp.id)
                d.winterHill(s, sp)
                return true
            },
            .at("winterlick", place: "winterstatue") { $0.winterLick($1, $2) },
            .outing("winterplough", ahead: false, [{ d, now in d.winterRidePlough(now); return true }]),
        ]
    }

    /// A one-off animation that holds its first and last values.
    private func winterKey(_ l: CALayer, _ path: String, _ pts: [(CFTimeInterval, Any)], from t: CFTimeInterval, ease: Bool = false) {
        guard let last = pts.last, last.0 > 0 else { return }
        let a = CAKeyframeAnimation(keyPath: path)
        a.values = pts.map { $0.1 }
        a.keyTimes = pts.map { NSNumber(value: $0.0 / last.0) }
        if ease { a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: max(1, pts.count - 1)) }
        a.duration = last.0
        a.beginTime = t
        a.fillMode = .both
        a.isRemovedOnCompletion = false
        l.add(a, forKey: path)
    }

    private func winterPuff(_ c: RGBA = RGBA(0xF4F8FF), _ alpha: CGFloat = 0.9) -> Bitmap {
        makeBitmap(20, 20, scale: kit.scale * 0.6, tone: Light.figure) { ctx in WinterActsArt.softEllipse(ctx, P(10, 10), 10, 10, c, alpha) }
    }

    /// A burst of loose snow (or steam) at `p`, in the holder's units.
    private func winterSpray(at p: CGPoint, n: Int = 7, reach: CGFloat = 15, up: CGFloat = 12, _ c: RGBA = RGBA(0xF4F8FF)) {
        let bmp = winterPuff(c), now = scene.now, group = plainLayer()
        for i in 0..<n {
            let l = centeredImageLayer(bmp, center: p), a = CGFloat.pi * (0.12 + 0.76 * (CGFloat(i) + rng.unit()) / CGFloat(n))
            let d = rng.range(0.5, 1) * reach, k = rng.range(0.1, 0.34)
            l.transform = CATransform3DMakeScale(k, k, 1)
            l.opacity = 0
            winterKey(l, "position", [(0, NSValue(point: p)), (0.28, NSValue(point: P(p.x + cos(a) * d * 0.7 - v0 * 0.28, p.y + sin(a) * up * rng.range(0.45, 1.1)))), (0.8, NSValue(point: P(p.x + cos(a) * d - v0 * 0.8, p.y - 1)))], from: now)
            winterKey(l, "opacity", [(0, 1), (0.45, 0.8), (0.8, 0)], from: now)
            group.addSublayer(l)
        }
        holder.addSublayer(group)
        after(0.9) { group.removeFromSuperlayer() }
    }

    /// He clears the sidewalk beautifully. Then the plough comes by.
    func winterShovelling(_ s: Script) {
        let k = QuackDirector.size, g = QuackDirector.ground
        let sweep: CGFloat = 46, pace: CGFloat = 10.5, work = CFTimeInterval(sweep / pace)
        s.face(1)
        let t0 = s.t, x0 = s.p.x
        let spade = plainLayer()
        s.cue { [unowned self] in
            // the cleared strip, longer with every step
            let path = imageLayer(makeBitmap(sweep + 10, 11, scale: self.kit.scale * 0.6, tone: Light.near) { ctx in
                // flagstones, with a tidy little bank on either side
                ctx.addPath(QuackArt.smooth([P(0.4, 1), P(1, 9.6), P(sweep * 0.5, 10.6), P(sweep + 9, 9.6), P(sweep + 9.6, 1.4), P(sweep * 0.5, 0.3)]))
                ctx.setFillColor(RGBA(0xF4F8FF).cg)
                ctx.fillPath()
                fillRect(ctx, R(2, 2, sweep + 6, 6.4), RGBA(0x8089A8))
                for i in 0..<5 { fillRect(ctx, R(8 + CGFloat(i) * 10.4, 2, 0.6, 6.4), RGBA(0x4E5880)) }
                fillRect(ctx, R(2, 5, sweep + 6, 0.5), RGBA(0x4E5880))
                fillRect(ctx, R(2, 7.6, sweep + 6, 0.8), RGBA(0x4E5880, 0.6))
            }, origin: .zero)
            self.winterKey(path, "transform.scale.x", [(0, 0.06), (work, 1)], from: t0)
            self.leave(path, at: P(x0 + 2, g - 6), since: t0)
            // pushed along in front of him, with more and more in front of it
            let tool = QuackArt.part(R(-2, -2, 24, 24), scale: self.kit.scale) { ctx in
                strokeLine(ctx, [P(0, 18), P(13, 3)], QuackArt.ink, 2.6)
                strokeLine(ctx, [P(0, 18), P(13, 3)], RGBA(0xC8965A), 1.5)
                let blade = QuackArt.smooth([P(11, 5), P(13.6, 0.6), P(20, 0), P(18.4, 3), P(15, 8)])
                QuackArt.outline(ctx, [blade], width: 0.5)
                ctx.addPath(blade)
                ctx.setFillColor(RGBA(0xE84A40).cg)
                ctx.fillPath()
            }.layer(at: P(11, 0))
            let heap = QuackArt.snowHeap(scale: self.kit.scale).layer(at: P(34, 0))
            self.winterKey(heap, "transform.scale", [(0, 0.1), (work, 0.62)], from: t0)
            spade.addSublayer(tool)
            spade.addSublayer(heap)
            QuackPose.loop(spade, "transform.translation.x", [0, 2.4, 0], period: 0.58)
            self.fx.addSublayer(spade)
        }
        s.move(sweep, speed: pace, as: .walk)
        let left = s.t, parked = P(s.p.x + 34 * k, g)
        s.cue { [unowned self] in
            spade.removeFromSuperlayer()
            let heap = QuackArt.snowHeap(scale: self.kit.scale).layer(at: .zero)
            heap.transform = CATransform3DMakeScale(0.62 * k, 0.62 * k, 1)
            self.leave(heap, at: parked, since: left)
            self.carry(.winterShovel, for: 5)
        }
        s.pose(.front)
        s.hop(7, 0.45, at: 0.2)
        s.key(.tilt, [(0.9, 0), (1.2, 0.12), (1.9, 0.12), (2.2, 0)])
        // the plough has to come all the way from the far side of the picture
        let v: CGFloat = 74 + v0
        let gone = s.t - s.start, gap = W + 6 - s.p.x                            // he goes on drifting to the left while he waits for it
        let rest = max(2.2, CFTimeInterval((gap - v0 * CGFloat(gone)) / 74) - gone + 0.1)
        let reach = CFTimeInterval((gap + v0 * CGFloat(rest)) / v)
        let buried = s.t + rest
        let setOff = max(0, buried - reach - s.start)
        after(s.start - scene.now + setOff) { [unowned self] in
            _ = self.scene.cross(WinterLife.facing(WinterLife.ploughLayer(scale: self.kit.scale), width: 74, mirrored: true), width: 74, at: self.scene.now, pace: 74, leftward: true)
        }
        s.stand(buried - s.t - 0.5)
        s.hop(3, 0.3)
        s.stand(0.5)
        let under = P(s.p.x, g - 3), t1 = s.t
        s.cue { [unowned self] in
            self.winterSpray(at: P(under.x, under.y + 8), n: 10, reach: 26, up: 20)
            let heap = QuackArt.snowHeap(scale: self.kit.scale).layer(at: .zero)
            heap.transform = CATransform3DMakeScale(k * 1.35, k * 2.5, 1)
            self.winterKey(heap, "transform.scale.y", [(0, 0.1 * k), (0.16, 2.8 * k), (0.3, 2.5 * k)], from: t1)
            self.leave(heap, at: under, since: t1, inFront: true)
            self.carry(nil, for: 1)
            self.snow = true
            self.snowUntil = self.scene.now + 45
            self.dress()
        }
        s.key(.sy, [(0, 1), (0.1, 0.86), (0.3, 1)])
        s.stand(2.0)
        s.key(.tilt, [(0, 0), (0.25, 0.12), (0.6, -0.12), (0.9, 0)])
        s.stand(1.3)
        s.leap(toY: g, arc: 21, over: 0.6, dx: 27)
        s.cue { [unowned self] in self.winterSpray(at: P(under.x - self.v0 * 4.1, under.y + 12)) }
        s.wobble(0.14, times: 5)
        s.stand(1.2)
        s.still = true
    }

    /// Ice fishing. What takes the bait is a good deal larger than he had in mind.
    func winterFishing(_ s: Script) {
        let k = QuackDirector.size, g = QuackDirector.ground, out: CGFloat = 21
        s.pose(.back)
        s.face(1)
        let t0 = s.t, hole = P(s.p.x + out, g - 1.5)
        s.cue { [unowned self] in
            let l = QuackArt.part(R(-17, -5, 34, 10), scale: self.kit.scale) { ctx in
                fillEllipse(ctx, R(-16, -4.4, 32, 8.8), RGBA(0xF6FAFF))
                fillEllipse(ctx, R(-13.4, -3.4, 26.8, 6.6), RGBA(0x0C2044))
                fillEllipse(ctx, R(-12, -3.2, 24, 4.6), RGBA(0x1E4A80))
                fillEllipse(ctx, R(-7, -1.6, 9, 1.2), RGBA(0x9CC8F0, 0.6))
            }.layer(at: .zero)
            l.transform = CATransform3DMakeScale(k * 1.25, k * 1.15, 1)
            self.winterKey(l, "transform.scale", [(0, 0.05 * k), (0.5, 0.6 * k), (1.2, 1.25 * k)], from: t0)
            self.leave(l, at: hole, since: t0)
        }
        patting(s, for: 1.3, every: 0.3)
        s.stand(1.5)
        s.pose(.front)
        let t1 = s.t
        let rod = plainLayer()
        s.cue { [unowned self] in
            let pole = QuackArt.part(R(-3, -3, 27, 27), scale: self.kit.scale) { ctx in
                strokeLine(ctx, [P(0, 0), P(20, 20)], QuackArt.ink, 1.7)
                strokeLine(ctx, [P(0, 0), P(20, 20)], RGBA(0xD8A05A), 0.8)
                fillCircle(ctx, P(4, 4.6), 1.7, QuackArt.ink)
                fillCircle(ctx, P(4, 4.6), 1.1, RGBA(0xD8303A))
            }.layer(at: P(13, 13))
            self.winterKey(pole, "transform.rotation.z", [(0, 0), (1.9, 0), (2.0, -0.18), (2.2, 0), (2.9, 0), (3.0, -0.22), (3.2, 0), (3.7, -0.7), (4.3, -0.7)], from: t1)
            let line = imageLayer(makeBitmap(1.2, 34, scale: self.kit.scale) { ctx in
                fillRect(ctx, R(0.4, 0, 0.4, 34), RGBA(0xE8F0FF, 0.85))
            }, origin: P(32.6, -2))
            line.opacity = 1
            self.winterKey(line, "opacity", [(0, 1), (3.5, 1), (3.55, 0)], from: t1)
            rod.addSublayer(pole)
            rod.addSublayer(line)
            self.fx.addSublayer(rod)
        }
        s.key(.tilt, [(0.4, 0), (1.0, 0.07), (1.7, 0)])
        s.hop(4, 0.3, at: 2.05)
        s.stand(3.2)
        // hauled in, heels first, then not
        s.key(.tilt, [(0, 0), (0.25, 0.3), (0.55, -0.35)])
        s.stand(0.55)
        s.key(.tilt, [(0, -0.35), (0.45, -2.6)])
        s.key(.lift, [(0, 0), (0.2, 15), (0.45, 12)])
        s.key(.alpha, [(0, 1), (0.34, 1), (0.45, 0)])
        s.shift(dx: out - 3, toY: g, over: 0.45)
        let splash = P(s.p.x + 3, g + 1)
        s.cue { [unowned self] in
            rod.removeFromSuperlayer()
            self.winterSpray(at: splash, n: 14, reach: 20, up: 24, RGBA(0x9CCBF4))
        }
        s.pose(nil)
        s.key(.tilt, [(0.1, 0)])
        s.key(.lift, [(0.1, 0)])
        s.stand(1.3)
        // up comes a muskellunge with Quack on its nose
        let up = s.t, rise: CGFloat = 45, scale = k * 1.3
        let fishX = hole.x - v0 * CGFloat(up - t0)
        s.cue { [unowned self] in
            self.winterSpray(at: P(fishX, g + 1), n: 12, reach: 22, up: 18, RGBA(0x9CCBF4))
            let bmp = WinterActsArt.muskie(scale: self.kit.scale), H = bmp.size.height
            let l = imageLayer(bmp, origin: .zero)
            l.anchorPoint = P(0.5, 0)
            l.transform = CATransform3DMakeScale(scale, scale, 1)
            l.bounds = CGRect(x: 0, y: 0, width: bmp.size.width, height: 0.5)
            // it comes out of the hole by being uncovered from the top down
            var box: [(CFTimeInterval, Any)] = [], window: [(CFTimeInterval, Any)] = []
            for (t, h) in [(0, 0.01), (0.25, 0.7), (0.45, 1.04), (0.6, 1), (3.0, 1), (3.3, 0.9), (3.75, 0.01)] as [(CFTimeInterval, CGFloat)] {
                let hh = min(1, h)
                box.append((t, NSValue(rect: CGRect(x: 0, y: 0, width: bmp.size.width, height: H * hh))))
                window.append((t, NSValue(rect: CGRect(x: 0, y: 1 - hh, width: 1, height: hh))))
            }
            self.winterKey(l, "bounds", box, from: up)
            self.winterKey(l, "contentsRect", window, from: up)
            self.leave(l, at: P(fishX, g - 1), since: up)
        }
        s.pose(.front)
        s.key(.alpha, [(0, 1)])
        s.shift(dx: 0, toY: g + rise * scale * 0.7, over: 0.25)
        s.shift(dx: 0, toY: g + rise * scale, over: 0.2)
        s.hop(3, 0.3, at: 1.0)
        s.key(.tilt, [(0.3, 0), (0.6, 0.16), (0.9, -0.16), (1.2, 0.1), (1.6, 0)])
        s.stand(2.1)
        s.leap(toY: g, arc: 9, over: 0.6, dx: 32)
        s.pose(.front)
        s.wobble(0.14, times: 6)
        let dry = s.p.x
        s.cue { [unowned self] in self.winterSpray(at: P(dry, g + 8), n: 6, reach: 12, up: 8, RGBA(0xBFE0FA)) }
        s.stand(1.3)
        s.still = true
    }

    /// In goal against a snowman with a wicked wrist shot.
    func winterGoalie(_ s: Script) {
        let k = QuackDirector.size, g = QuackDirector.ground, away: CGFloat = 74
        s.pose(.front)
        s.face(1)
        let t0 = s.t, x0 = s.p.x
        let shots: [CFTimeInterval] = [1.9, 3.7, 5.7], flight: CFTimeInterval = 0.34
        s.cue { [unowned self] in
            let goal = plainLayer()
            goal.transform = CATransform3DMakeScale(k, k, 1)
            let net = WinterActsArt.net(scale: self.kit.scale).layer(at: .zero)
            self.pop(net, at: t0)
            goal.addSublayer(net)
            // the lamp behind the goal, for the one that gets past him
            let lamp = QuackArt.part(R(-16, -16, 32, 32), scale: self.kit.scale * 0.7) { ctx in
                drawGlow(ctx, at: .zero, radius: 15, color: RGBA(0xFF2A2A), alpha: 1, lamp: false)
                fillCircle(ctx, .zero, 2.6, RGBA(0xFFC0B0))
            }.layer(at: P(0, 44))
            lamp.opacity = 0
            let on = shots[2] + flight + 0.25
            self.winterKey(lamp, "opacity", [(0, 0), (on, 0), (on + 0.1, 1), (on + 0.3, 0.1), (on + 0.5, 1), (on + 0.7, 0.1), (on + 0.9, 1), (on + 1.1, 0.1), (on + 1.3, 1), (on + 1.7, 0)], from: t0)
            goal.addSublayer(lamp)
            self.leave(goal, at: P(x0, g + 2), since: t0)

            let shooter = plainLayer()
            shooter.transform = CATransform3DMakeScale(-0.74, 0.74, 1)
            let snowman = plainLayer()
            for part in QuackArt.snowmanParts(scale: self.kit.scale) { snowman.addSublayer(part.layer(at: .zero)) }
            self.pop(snowman, at: t0 + 0.2)
            shooter.addSublayer(snowman)
            let stick = WinterActsArt.stick(scale: self.kit.scale).layer(at: P(12.6, 24))
            var swing: [(CFTimeInterval, Any)] = [(0, 0.0)]
            for at in shots { swing += [(at - 0.55, 0.0), (at - 0.2, -1.1), (at, 0.5), (at + 0.3, 0.3), (at + 0.6, 0.0)] }
            self.winterKey(stick, "transform.rotation.z", swing, from: t0)
            self.pop(stick, at: t0 + 0.3)
            shooter.addSublayer(stick)
            self.leave(shooter, at: P(x0 + away, g + 0.5), since: t0)
            self.carry(.stick, for: 30)
        }
        /// One puck, through these points (distance along the street from the goal, and height), a little after `at`.
        func puck(_ at: CFTimeInterval, _ path: [(CFTimeInterval, CGFloat, CGFloat)]) {
            s.cue(at) { [unowned self] in
                let l = QuackArt.part(R(-4, -3, 8, 6), scale: self.kit.scale) { ctx in
                    let p = QuackArt.ellipse(.zero, 2.7, 1.5)
                    QuackArt.outline(ctx, [p], width: 0.5)
                    fillEllipse(ctx, R(-2.7, -1.5, 5.4, 3), RGBA(0x1A1C26))
                    fillEllipse(ctx, R(-2.4, -0.4, 4.8, 1.7), RGBA(0x4A4E62))
                }.layer(at: .zero)
                let t = t0 + at
                l.transform = CATransform3DMakeScale(k * 1.15, k * 1.15, 1)
                self.winterKey(l, "position", (path + path.suffix(1).map { ($0.0 + 150, $0.1, $0.2) }).map { ($0.0, NSValue(point: P(x0 + $0.1 - self.v0 * CGFloat(t + $0.0 - t0), g + $0.2))) }, from: t)
                self.holder.addSublayer(l)
                self.after((path.last?.0 ?? 1) + 150) { l.removeFromSuperlayer() }          // long after it has gone by
            }
        }
        let f = flight, hand = away - 16
        puck(shots[0], [(0, hand, 1), (f, 5, 8), (f + 0.25, 15, 14), (f + 0.5, 23, 1), (f + 0.9, 28, 1), (f + 4, 28, 1)])
        puck(shots[1], [(0, hand, 1), (f, -9, 17), (f + 0.28, -19, 24), (f + 0.62, -30, 1), (f + 1.1, -36, 1), (f + 3, -36, 1)])
        puck(shots[2], [(0, hand, 1), (f, 4, 12), (f + 0.2, -1, 2), (f + 3, -1, 2)])
        s.key(.tilt, [(0.6, 0), (0.9, 0.1), (1.2, -0.1), (1.5, 0.08), (1.8, 0)])       // ready for anything
        // off the belly
        let a = shots[0] + f
        s.key(.sx, [(a, 1), (a + 0.07, 1.14), (a + 0.22, 0.95), (a + 0.36, 1)])
        s.key(.sy, [(a, 1), (a + 0.07, 0.88), (a + 0.22, 1.05), (a + 0.36, 1)])
        s.hop(6, 0.4, at: a + 0.5)
        // a great leap to one side
        let b = shots[1] + f
        s.key(.lift, [(b - 0.3, 0), (b - 0.05, 13), (b + 0.2, 9), (b + 0.34, 0)])
        s.key(.tilt, [(b - 0.3, 0), (b - 0.05, 0.85), (b + 0.2, 0.7), (b + 0.42, 0)])
        s.hop(8, 0.42, at: b + 0.7)
        // and the third one takes him with it
        let c = shots[2] + f
        s.key(.tilt, [(c, 0), (c + 0.14, 0.3), (c + 0.3, -0.14), (c + 1.7, -0.14), (c + 2.1, 0)])
        s.key(.lift, [(c, 0), (c + 0.12, 7), (c + 0.28, 1.5), (c + 1.7, 1.5), (c + 2.0, 0)])
        s.key(.sy, [(c, 1), (c + 0.28, 0.8), (c + 0.5, 0.9), (c + 1.7, 0.9), (c + 2.0, 1)])
        s.cue(c + 0.3) { [unowned self] in
            self.stars(for: 1.5)
            self.carry(nil, for: 1)
        }
        s.stand(c + 3.0)
        s.still = true
    }

    /// A fire in an old drum. He warms his front, and then he warms his back.
    func winterBrazier(_ s: Script) {
        let k = QuackDirector.size, g = QuackDirector.ground, away: CGFloat = 25
        s.face(1)
        s.pose(.front)
        let t0 = s.t, at = P(s.p.x + away, g + 0.5)
        s.cue { [unowned self] in
            let fire = WinterActsArt.brazier(scale: self.kit.scale)
            fire.transform = CATransform3DMakeScale(k, k, 1)
            self.pop(fire.sublayers?.first ?? fire, at: t0)
            self.leave(fire, at: at, since: t0)
        }
        s.hop(5, 0.35, at: 0.3)
        s.stand(0.9)
        s.key(.tilt, [(0, 0), (0.4, -0.16), (1.0, -0.1), (1.5, -0.18), (2.1, 0)])      // leaning in
        s.stand(2.2)
        // round he goes, and back towards it a little too far
        s.pose(.skate)
        s.face(-1)
        s.shift(dx: 8, toY: g, over: 1.0)
        s.key(.tilt, [(0, 0), (0.5, 0.1), (1.6, 0.14), (2.2, 0.1)])
        let singe = s.t
        s.cue(0.5) { [unowned self] in
            let bmp = self.winterPuff(RGBA(0xB4B6C4), 1), group = plainLayer()
            for i in 0..<7 {
                let l = centeredImageLayer(bmp, center: P(13, 10)), d = CFTimeInterval(i) * 0.3
                l.opacity = 0
                self.winterKey(l, "position", [(0, NSValue(point: P(13, 9))), (1.5, NSValue(point: P(15 + CGFloat(i % 3) * 3, 48)))], from: singe + 0.5 + d)
                self.winterKey(l, "opacity", [(0, 0), (0.15, 0.95), (0.8, 0.7), (1.5, 0)], from: singe + 0.5 + d)
                self.winterKey(l, "transform.scale", [(0, 0.25), (1.5, 1.3)], from: singe + 0.5 + d)
                group.addSublayer(l)
            }
            self.fx.addSublayer(group)
            self.after(3.9) { group.removeFromSuperlayer() }
        }
        s.stand(1.9)
        // he notices
        s.pose(.front)
        s.hop(15, 0.5)
        s.key(.sy, [(0, 1.12), (0.3, 1.1)])
        s.stand(0.55)
        s.move(-44, speed: 42, as: .run)
        // and sits down in the snow, hard
        s.pose(.front)
        let cool = P(s.p.x, g)
        s.key(.lift, [(0, 0), (0.15, 9), (0.35, -1.5), (1.9, -1.5), (2.2, 0)])
        s.key(.sy, [(0.3, 1), (0.4, 0.8), (0.6, 0.92), (1.9, 0.92), (2.2, 1)])
        s.cue(0.36) { [unowned self] in
            self.winterSpray(at: P(cool.x - self.v0 * 0.36, cool.y + 3), n: 9, reach: 18, up: 24)
            self.winterSpray(at: P(cool.x - self.v0 * 0.36 + 3, cool.y + 6), n: 6, reach: 9, up: 36)
        }
        s.key(.tilt, [(0.9, 0), (1.3, 0.1), (1.8, -0.08), (2.2, 0)])
        s.stand(2.6)
        s.still = true
    }

    /// One enormous breath, and it hangs there looking like something.
    func winterBreath(_ s: Script) {
        s.pose(.front)
        s.face(1)
        let small: [CFTimeInterval] = [0.3, 1.3], big: CFTimeInterval = 3.0, shape = rng.int(0, 3)
        let t0 = s.t
        s.cue { [unowned self] in
            let group = plainLayer(), puff = self.winterPuff()
            for at in small {
                for i in 0..<3 {
                    let l = centeredImageLayer(puff, center: P(4, 22))
                    l.opacity = 0
                    self.winterKey(l, "position", [(0, NSValue(point: P(4, 21))), (1.1, NSValue(point: P(17 + CGFloat(i) * 4, 27 + CGFloat(i) * 5)))], from: t0 + at + Double(i) * 0.07)
                    self.winterKey(l, "opacity", [(0, 0), (0.15, 0.9), (1.1, 0)], from: t0 + at + Double(i) * 0.07)
                    self.winterKey(l, "transform.scale", [(0, 0.15), (1.1, 0.7)], from: t0 + at + Double(i) * 0.07)
                    group.addSublayer(l)
                }
            }
            let cloud = WinterActsArt.breath(shape, scale: self.kit.scale * 1.3).layer(at: P(4, 21))
            cloud.opacity = 0
            self.winterKey(cloud, "opacity", [(0, 0), (0.2, 1), (3.9, 1), (5.2, 0)], from: t0 + big)
            self.winterKey(cloud, "transform.scale", [(0, 0.05), (0.5, 0.8), (1.1, 1.35), (5.2, 1.5)], from: t0 + big)
            self.winterKey(cloud, "position", [(0, NSValue(point: P(4, 21))), (1.1, NSValue(point: P(27, 50))), (5.2, NSValue(point: P(33, 64)))], from: t0 + big)
            group.addSublayer(cloud)
            self.fx.addSublayer(group)
            self.after(big + 5.4) { group.removeFromSuperlayer() }
        }
        // in… and out
        s.key(.sx, [(1.9, 1), (2.8, 1.16), (3.0, 1.18), (3.3, 0.9), (4.0, 0.95), (4.4, 1)])
        s.key(.sy, [(1.9, 1), (2.8, 1.07), (3.0, 1.07), (3.3, 0.95), (4.4, 1)])
        s.key(.tilt, [(0.3, 0), (1.9, 0), (2.8, 0.16), (3.1, -0.14), (4.0, -0.14), (4.6, -0.2), (6.6, -0.2), (7.0, 0)])
        s.hop(6, 0.42, at: 5.0)
        s.stand(8.4)
        s.still = true
    }

    /// Up the toboggan hill with everybody else, and down it on his front, by way of the bump.
    func winterHill(_ s: Script, _ sp: Spot) {
        let g = QuackDirector.ground
        func y(_ px: CGFloat) -> CGFloat { lerp(g, WinterPlaces.hillY(px) - 4, smooth(4, 40, px) * (1 - smooth(440, 500, px))) }
        s.go(to: sp.abs + 6, speed: 38)
        s.face(1)
        s.pose(.walk)
        var px: CGFloat = 6
        while px < 172 {                                                         // a step at a time, leaning into it
            s.shift(dx: 8, toY: y(px + 8), over: 0.24)
            px += 8
        }
        s.pose(.front)
        s.hop(7, 0.42, at: 0.2)
        s.stand(0.9)
        s.pose(.run)
        // flat on his front
        s.key(.tilt, [(0, 0), (0.3, -1.3)])
        s.key(.lift, [(0, 0), (0.15, 12), (0.3, 10)])
        s.shift(dx: 10, toY: y(px + 10), over: 0.3)
        px += 10
        var tilts: [(CFTimeInterval, CGFloat)] = [(0, -1.3)], lifts: [(CFTimeInterval, CGFloat)] = [], at: CFTimeInterval = 0
        var steps: [(CGFloat, CFTimeInterval)] = []
        var v: CGFloat = 34
        while px < 462 {
            let slope = (WinterPlaces.hillY(px + 5) - WinterPlaces.hillY(px - 5)) / 10
            v = min(132, max(54, v + (-slope * 30 - 1.4)))
            let dx: CGFloat = 7, dt = CFTimeInterval(dx / v), air = px > 336 && px < 412 ? sin((px - 336) / 76 * .pi) : 0
            if at > 0 { tilts.append((at, air > 0 ? -1.4 - 6.283 * smooth(338, 410, px) : (px < 400 ? -1.4 : -1.4 - 6.283) + atan(slope))) }
            lifts.append((at, 10 + 34 * air))
            steps.append((dx, dt))
            at += dt
            px += dx
        }
        // once round in the air, so he comes down a whole turn on; nobody can tell
        s.key(.tilt, tilts.map { ($0.0, $0.1) })
        s.key(.lift, lifts)
        var q = px - steps.reduce(0) { $0 + $1.0 }
        for (dx, dt) in steps {
            q += dx
            s.shift(dx: dx, toY: y(q), over: dt)
        }
        let flat: CGFloat = -1.4 - 6.283
        let stop = P(s.p.x + 12, g - 2), t1 = s.t
        s.cue { [unowned self] in
            self.winterSpray(at: P(stop.x - 6, stop.y + 5), n: 10, reach: 24, up: 20)
            let heap = QuackArt.snowHeap(scale: self.kit.scale).layer(at: .zero)
            heap.transform = CATransform3DMakeScale(QuackDirector.size * 0.9, QuackDirector.size * 0.9, 1)
            self.leave(heap, at: stop, since: t1, inFront: true)
            self.snow = true
            self.snowUntil = self.scene.now + 45
            self.dress()
        }
        s.key(.tilt, [(0, flat), (1.0, flat), (1.35, -6.283), (1.3501, 0)])
        s.key(.lift, [(0, 10), (1.0, 10), (1.2, 12), (1.35, 0)])
        s.shift(dx: 0, toY: g, over: 1.35)
        s.pose(.front)
        s.wobble(0.14, times: 5)
        s.hop(8, 0.45, at: 0.8)
        s.stand(1.7)
        s.still = true
    }

    /// Finds a statue of himself in ice. It is a very good likeness. He gives it a kiss.
    func winterLick(_ s: Script, _ sp: Spot) {
        let g = QuackDirector.ground
        s.go(to: sp.abs - 34, speed: 23)
        s.pose(.back)
        s.face(1)
        s.key(.tilt, [(0.5, 0), (0.8, 0.14), (1.4, 0.14), (1.7, -0.1), (2.1, 0)])
        s.stand(2.2)
        s.pose(.front)
        s.hop(7, 0.42, at: 0.1)
        s.stand(0.9)
        s.pose(.skate)
        s.face(1)
        s.shift(dx: 5, toY: g + 3, over: 0.35)
        s.key(.tilt, [(0, 0), (0.3, -0.2), (0.9, -0.2)])
        s.stand(0.9)
        // stuck
        let t1 = s.t, pulls: CFTimeInterval = 3.3
        let taffy = plainLayer()
        s.cue { [unowned self] in
            let l = QuackArt.part(R(-27, -5, 29, 10), scale: self.kit.scale) { ctx in
                let p = QuackArt.smooth([P(0, 3), P(-4, 1.7), P(-14, 1.2), P(-25, 2.7), P(-25, -2.3), P(-14, -1.3), P(-4, -1.8), P(0, -3.2)])
                QuackArt.outline(ctx, [p], width: 0.5)
                QuackArt.cloth(ctx, [p], box: R(-26, -4, 27, 8), top: RGBA(0xF9C84E), bottom: RGBA(0xD6942E), seed: 381)
            }.layer(at: P(29, 27))
            self.winterKey(l, "transform.scale.x", [(0, 0.3), (0.5, 0.9), (0.8, 0.45), (1.4, 1.1), (1.7, 0.55), (2.5, 1.35), (pulls, 1.5)], from: t1, ease: true)
            taffy.addSublayer(l)
            self.fx.addSublayer(taffy)
        }
        s.pose(.run)
        s.face(1)
        s.key(.tilt, [(0, -0.2), (0.5, 0.35), (0.8, 0.05), (1.4, 0.45), (1.7, 0.1), (2.5, 0.55), (pulls, 0.62)])
        s.key(.sx, [(0, 1), (0.5, 0.96), (pulls, 0.92)])
        s.stand(pulls)
        s.cue { taffy.removeFromSuperlayer() }
        // and free, all at once
        s.key(.sx, [(0, 0.92), (0.1, 1)])
        s.key(.tilt, [(0, 0.62), (0.5, 1.57), (1.7, 1.57), (2.0, 0.3), (2.15, 0)])
        s.key(.lift, [(0, 0), (0.25, 17), (0.5, 3.2), (0.6, 5), (0.7, 3.2), (1.7, 3.2), (2.0, 4), (2.15, 0)])
        s.shift(dx: -34, toY: g, over: 0.5)
        let bump = s.p.x
        s.cue { [unowned self] in
            self.stars(for: 1.5)
            self.winterSpray(at: P(bump, g + 2), n: 7, reach: 16, up: 9)
        }
        s.stand(1.75)
        s.pose(.front)
        s.wobble(0.16, times: 5)
        s.stand(1.2)
        s.still = true
    }

    /// Comes by on top of the plough, which is the proper place for him.
    func winterRidePlough(_ now: CFTimeInterval) {
        let content = WinterLife.ploughLayer(scale: kit.scale)
        let pose = QuackPose(.front, kit: kit), seat = plainLayer()
        seat.position = P(21, 23.4)
        seat.transform = CATransform3DMakeScale(QuackDirector.size, QuackDirector.size, 1)
        seat.addSublayer(pose.layer)
        QuackPose.loop(seat, "transform.translation.y", [0, 1.1, 0, 0.5, 0], period: 0.62)
        QuackPose.loop(seat, "transform.rotation.z", [-0.05, 0.07, -0.05], period: 2.1)
        content.insertSublayer(seat, at: UInt32(content.sublayers?.count ?? 1))
        everyPose.append(pose)
        dress()
        let dur = scene.cross(content, width: 74, at: now, pace: 62, leftward: false)

        let s = Script(self, at: now, from: P(-400, QuackDirector.ground), pose: nil, facing: 1)
        s.name = "winterRidePlough"
        s.hold(dur + 0.3)
        s.endPlace = .ahead
        s.cue { [unowned self] in self.everyPose.removeAll { $0 === pose } }
        install(s)
    }
}

// MARK: - Things those need

enum WinterActsArt {

    /// A muskellunge standing on its tail in a hole, as far as anybody can see of it: about 30 wide and 48 tall, facing right.
    static func muskie(scale: CGFloat) -> Bitmap {
        ArtCache.bitmap("winter-muskie-\(Int(scale * 100))") {
            makeBitmap(44, 50, scale: scale, tone: Light.figure) { ctx in
                ctx.translateBy(x: 20, y: 0)
                let body = QuackArt.smooth([P(-12, -4), P(-13, 14), P(-11.6, 28), P(-8, 39), P(-2, 46), P(5, 47.4), P(10, 45), P(11.4, 41), P(9, 36.6), P(12, 30), P(12.6, 16), P(12, -4)])
                let fin = QuackArt.smooth([P(-10, 20), P(-18, 16), P(-19, 8), P(-15, 6), P(-10, 9)])
                let near = QuackArt.smooth([P(2, 18), P(10, 14), P(17, 6), P(14, 3.4), P(6, 7), P(1, 12)])
                let green = RGBA(0x6E8E54), dark = RGBA(0x3E5A3A)
                QuackArt.outline(ctx, [body, fin], width: 0.6)
                QuackArt.cloth(ctx, [fin], box: R(-19, 6, 10, 15), top: RGBA(0xC8704A), bottom: RGBA(0x8A4030), seed: 391)
                QuackArt.cloth(ctx, [body], box: R(-13, 0, 26, 48), top: green, bottom: dark, seed: 392) {
                    fillEllipse(ctx, R(2, -8, 18, 42), RGBA(0xEDE6C4, 0.9))             // its pale front
                    for i in 0..<6 { QuackArt.crease(ctx, [P(-13, 4 + CGFloat(i) * 5.4), P(-7, 6 + CGFloat(i) * 5.4), P(-2, 4.4 + CGFloat(i) * 5.4)], RGBA(0x2A4028, 0.65), 1.4) }
                }
                // a long mouth, and a look of some surprise
                QuackArt.crease(ctx, [P(10.4, 41.6), P(5, 39), P(1.6, 35), P(1.8, 31)], QuackArt.ink, 0.9)
                for i in 0..<5 { fillPoly(ctx, [P(8.8 - CGFloat(i) * 1.5, 40.8 - CGFloat(i) * 0.95), P(7.9 - CGFloat(i) * 1.5, 40.2 - CGFloat(i) * 0.95), P(8.9 - CGFloat(i) * 1.45, 38.8 - CGFloat(i) * 0.95)], .white) }
                fillCircle(ctx, P(-1.4, 39.6), 3.3, QuackArt.ink)
                fillCircle(ctx, P(-1.4, 39.6), 2.8, RGBA(0xF8F0D0))
                fillCircle(ctx, P(-0.9, 40.6), 1.4, RGBA(0x0B0C14))
                QuackArt.outline(ctx, [near], width: 0.5)
                QuackArt.cloth(ctx, [near], box: R(1, 3, 16, 16), top: RGBA(0xD8805A), bottom: RGBA(0x9A4A36), seed: 393)
                fillEllipse(ctx, R(-12.6, -1.6, 25, 4), RGBA(0x9CCBF4, 0.55))            // wet round the edges
            }
        }
    }

    /// A road-hockey net. Hinge at the middle of its foot; about 50 wide and 40 high.
    static func net(scale: CGFloat) -> QuackArt.Part {
        QuackArt.part(R(-32, -3, 64, 46), scale: scale) { ctx in
            let back = [P(-21, 2), P(-19, 31), P(19, 31), P(21, 2)]
            clipped(ctx, to: [P(-27, 0), P(-27, 38), P(27, 38), P(27, 0)]) {
                fillPoly(ctx, [P(-27, 0), P(-27, 38), P(27, 38), P(27, 0)], RGBA(0x0A1234, 0.3))
                for i in -14...14 {
                    strokeLine(ctx, [P(CGFloat(i) * 4 - 20, 0), P(CGFloat(i) * 4 + 20, 40)], RGBA(0xF4F8FF, 0.75), 0.5)
                    strokeLine(ctx, [P(CGFloat(i) * 4 + 20, 0), P(CGFloat(i) * 4 - 20, 40)], RGBA(0xF4F8FF, 0.75), 0.5)
                }
            }
            strokeLine(ctx, back, RGBA(0xC8D2E8), 0.8)
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            let frame = [P(-27, 0), P(-27, 38), P(27, 38), P(27, 0)]
            strokeLine(ctx, frame, QuackArt.ink, 4)
            strokeLine(ctx, frame, RGBA(0xE0303A), 2.8)
            strokeLine(ctx, [P(-27.7, 1), P(-27.7, 38.6), P(26, 38.6)], RGBA(0xFF9A94, 0.8), 0.7)
        }
    }

    /// The shooter's stick, hinged in its twiggy hand.
    static func stick(scale: CGFloat) -> QuackArt.Part {
        QuackArt.part(R(-9, -27, 30, 34), scale: scale) { ctx in
            let shaft = [P(-2, 5), P(5.4, -21)], blade = [P(5.4, -21.4), P(8, -22.8), P(16, -22.4)]
            ctx.setLineCap(.round)
            ctx.setLineJoin(.round)
            strokeLine(ctx, shaft, QuackArt.ink, 2.6)
            strokeLine(ctx, blade, QuackArt.ink, 4)
            strokeLine(ctx, shaft, RGBA(0xE2B878), 1.5)
            strokeLine(ctx, blade, RGBA(0x20242E), 2.8)
            strokeLine(ctx, [P(-2, 5), P(-0.9, 1.2)], RGBA(0xF4F4F4), 1.7)
        }
    }

    /// An oil drum with holes punched in it, well alight. Hinge at its foot.
    static func brazier(scale: CGFloat) -> CALayer {
        let all = plainLayer(), drum = plainLayer()
        all.addSublayer(drum)
        let glow = QuackArt.part(R(-60, -14, 120, 90), scale: min(scale, 1.4)) { ctx in
            drawGlow(ctx, at: P(0, 30), radius: 42, color: RGBA(0xFF8A30), alpha: 0.5)
            drawPool(ctx, at: P(0, -2), rx: 56, ry: 11, color: RGBA(0xFFA040), alpha: 0.7)
        }.layer(at: .zero)
        QuackPose.loop(glow, "opacity", [0.7, 1, 0.8, 0.95, 0.7], period: 0.8)
        drum.addSublayer(glow)
        // three tongues of flame, each at its own pace, rooted in the drum
        for (i, (x, h, c0, c1)) in [(CGFloat(-3.6), CGFloat(20), RGBA(0xE8481E), RGBA(0xFF8A2A)), (3.8, 18, RGBA(0xE8481E), RGBA(0xFF9A30)), (0, 15, RGBA(0xFFB030), RGBA(0xFFF0A0))].enumerated() {
            let l = QuackArt.part(R(-8, -1, 16, h + 3), scale: scale) { ctx in
                let p = QuackArt.smooth([P(-4.6, 0), P(-5.6, h * 0.34), P(-2.4, h * 0.6), P(-1, h), P(1.8, h * 0.66), P(5.4, h * 0.32), P(4.4, 0)])
                ctx.saveGState()
                ctx.addPath(p)
                ctx.clip()
                vGradient(ctx, R(-8, 0, 16, h), [(0, c1), (1, c0)])
                ctx.restoreGState()
            }.layer(at: P(x, 21))
            QuackPose.loop(l, "transform.scale.y", [0.8, 1.15, 0.9, 1.25, 0.8], period: 0.5 + CFTimeInterval(i) * 0.13, phase: CGFloat(i) * 0.37)
            QuackPose.loop(l, "transform.rotation.z", [-0.1, 0.12, -0.1], period: 0.7 + CFTimeInterval(i) * 0.17, phase: CGFloat(i) * 0.2)
            drum.addSublayer(l)
        }
        drum.addSublayer(QuackArt.part(R(-13, -2, 26, 28), scale: scale) { ctx in
            let can = QuackArt.smooth([P(-9.4, 0.4), P(-9.8, 12), P(-9.6, 23), P(0, 21.6), P(9.6, 23), P(9.8, 12), P(9.4, 0.4), P(0, -1)])
            QuackArt.outline(ctx, [can], width: 0.6)
            ctx.saveGState()
            ctx.addPath(can)
            ctx.clip()
            hGradient(ctx, R(-10, -2, 20, 28), [(0, RGBA(0x6A4A42)), (0.35, RGBA(0x8A5E50)), (1, RGBA(0x2E2226))])
            for y: CGFloat in [7.4, 15.4] { fillRect(ctx, R(-11, y, 22, 1), RGBA(0x201618, 0.7)) }
            for (x, y) in [(CGFloat(-5), CGFloat(4)), (0, 3.4), (5, 4), (-3, 11.4), (3.4, 11.2), (-5.6, 18), (0.4, 18.4), (5.8, 18)] {
                fillCircle(ctx, P(x, y), 1.2, RGBA(0xFFC050))
                drawGlow(ctx, at: P(x, y), radius: 3, color: RGBA(0xFF9030), alpha: 0.7)
            }
            ctx.restoreGState()
        }.layer(at: .zero))
        return all
    }

    /// A cloud of breath with something in it. Hinged at the end of the wisp that joins it to his bill.
    static func breath(_ kind: Int, scale: CGFloat) -> QuackArt.Part {
        QuackArt.part(R(-26, -22, 62, 52), scale: scale, { ctx in
            var r = RNG(UInt64(kind) &+ 70)
            let c = P(5, 4), white = RGBA(0xF6FAFF)
            for i in 0..<15 {
                let a = CGFloat(i) / 15 * 2 * .pi, rx: CGFloat = 20, ry: CGFloat = 14
                drawGlow(ctx, at: P(c.x + cos(a) * rx * 0.72, c.y + sin(a) * ry * 0.72), radius: r.range(9, 13), color: white, alpha: 0.5, additive: false)
            }
            for (dx, dy, rad) in [(CGFloat(-11), CGFloat(3), CGFloat(11)), (-3, 8, 12), (8, 6, 12.5), (13, -2, 10), (4, -5, 12.5), (-8, -5, 11)] { softEllipse(ctx, P(c.x + dx, c.y + dy), rad, rad * 0.92, white, 0.85) }
            for (p, s) in [(P(-15, -12), CGFloat(4.4)), (P(-20, -16.6), CGFloat(2.8))] { drawGlow(ctx, at: p, radius: s, color: white, alpha: 0.9, additive: false) }
            // what it looks like, in a blue a little deeper than the cloud
            let ink = RGBA(0x4A78C0, 0.85)
            ctx.setFillColor(ink.cg)
            switch kind {
            case 0:                                                              // the tower
                fillPoly(ctx, [P(c.x - 2.4, c.y - 12), P(c.x + 2.4, c.y - 12), P(c.x + 0.7, c.y + 3), P(c.x - 0.7, c.y + 3)], ink)
                fillEllipse(ctx, R(c.x - 4.4, c.y + 1.6, 8.8, 3.6), ink)
                fillRect(ctx, R(c.x - 0.6, c.y + 4, 1.2, 8.6), ink)
            case 1: fillPoly(ctx, WinterArt.heart(c, 10), RGBA(0xE0607E, 0.85))
            case 2:                                                              // a goose, going the other way
                fillPoly(ctx, [P(c.x - 4, c.y + 1), P(c.x + 9, c.y + 1.6), P(c.x + 14, c.y - 0.6), P(c.x + 9, c.y - 3.4), P(c.x - 1, c.y - 4)], ink)
                ctx.addPath(QuackArt.smooth([P(c.x - 15.4, c.y + 2), P(c.x - 12, c.y + 4), P(c.x - 8, c.y + 2.2), P(c.x - 2, c.y + 2), P(c.x - 1, c.y - 3.6), P(c.x - 7, c.y - 0.4), P(c.x - 11, c.y + 0.8)]))
                ctx.fillPath()
                fillPoly(ctx, [P(c.x - 3, c.y), P(c.x + 1, c.y + 11.4), P(c.x + 4, c.y + 10), P(c.x + 7.6, c.y + 10.4), P(c.x + 7, c.y)], ink)
                fillPoly(ctx, [P(c.x - 1, c.y - 2), P(c.x + 3, c.y - 10), P(c.x + 8, c.y - 9), P(c.x + 7, c.y - 2)], ink.with(0.6))
            default: fillPoly(ctx, mapleLeaf(P(c.x, c.y - 11), 22), RGBA(0xD8404E, 0.85))
            }
        })
    }

    /// A flat soft ellipse of paint rather than light.
    static func softEllipse(_ ctx: CGContext, _ p: CGPoint, _ rx: CGFloat, _ ry: CGFloat, _ c: RGBA, _ alpha: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: p.x, y: p.y)
        ctx.scaleBy(x: 1, y: ry / rx)
        ctx.setAlpha(alpha)
        ctx.drawRadialGradient(makeGradient([(0, c), (0.6, c.with(0.9)), (1, c.with(0))]), startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: rx, options: [])
        ctx.restoreGState()
    }
}
