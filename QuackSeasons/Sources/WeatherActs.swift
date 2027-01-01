import AppKit
import QuartzCore

/// Things Quack does because of the weather, whatever the season. They are added to the season's own.
extension QuackDirector {

    static var weatherActs: [Act] {
        let w = Env.weather
        var list: [Act] = []
        if Env.raining {
            if max(w.wind, w.gust) >= 0.4 { list.append(.anywhere("weatherUmbrella") { $0.weatherUmbrella($1) }) }
            if w.precip == .rain { list.append(.anywhere("weatherPuddles") { $0.weatherPuddles($1) }) }
        } else if w.wind >= 0.55 {
            list.append(.anywhere("weatherGale") { $0.weatherGale($1) })
        }
        if w.thunder {
            list.append(Act(name: "weatherThunder") { d, s, _ in
                let wait = 0.9 + WeatherArt.nextFlash(after: s.t + 0.9)
                guard wait < 9 else { return false }                    // too long to walk about waiting for it
                d.weatherThunder(s, flash: wait)
                return true
            })
        }
        if w.fog { list.append(.anywhere("weatherFog") { $0.weatherFog($1) }) }
        return list
    }

    // MARK: - Wind

    /// A gust gets under the umbrella, turns it inside out and takes him with it.
    func weatherUmbrella(_ s: Script) {
        let way = WeatherArt.way, g = QuackDirector.ground
        s.pose(.walk)
        s.face(-way)                                                    // head down, into the wind
        s.key(.tilt, [(0, 0), (0.4, 0.2 * way), (1.1, 0.26 * way), (1.25, -0.1 * way), (1.7, -0.42 * way), (2.9, -0.3 * way), (3.3, -0.36 * way), (3.55, 0)])
        s.shift(dx: -way * 9, toY: g, over: 1.1)
        s.cue { [unowned self] in
            self.carry(.weatherTurnedOut, for: 60)
            self.weatherWhoosh()
        }
        s.pose(.run)                                                    // his feet are still trying
        s.shift(dx: way * 20, toY: g + 13, over: 0.45)
        s.shift(dx: way * 38, toY: g + 25, over: 0.7)
        s.shift(dx: way * 34, toY: g + 17, over: 0.6)
        s.shift(dx: way * 22, toY: g, over: 0.5)
        s.key(.sy, [(0, 1), (0.08, 0.8), (0.22, 1.06), (0.34, 1)])
        s.pose(.front)
        s.key(.tilt, [(0.5, 0), (0.7, 0.14), (1.3, 0.14), (1.5, 0)])      // has a look at it
        s.stand(1.7)
        s.wobble(0.2, times: 7, each: 0.1)                              // gives it a good shake
        s.stand(0.85)
        s.cue { [unowned self] in self.carry(nil, for: 1) }             // and out it pops
        s.hop(6, 0.36, at: 0.1)
        s.stand(1.3)
        s.still = true
    }

    /// Leans on the wind, loses, goes head over heels, and tries again.
    func weatherGale(_ s: Script) {
        let way = WeatherArt.way, g = QuackDirector.ground
        s.pose(.walk)
        s.face(-way)
        s.key(.tilt, [(0, 0), (0.5, 0.36 * way), (1.5, 0.42 * way), (1.7, 0.3 * way), (2.1, 0.46 * way), (3.0, 0.5 * way)])
        s.shift(dx: -way * 15, toY: g, over: 1.5)
        s.shift(dx: way * 7, toY: g, over: 0.4)                         // two steps forward, one step back
        s.shift(dx: -way * 9, toY: g, over: 1.1)
        // over he goes: he rolls about his middle, which is some way above the feet that everything turns on
        let roll: CFTimeInterval = 1.7, turns: CGFloat = 2, n = 24
        var tilt: [(CFTimeInterval, CGFloat)] = [], lift: [(CFTimeInterval, CGFloat)] = []
        for k in 0...n {
            let f = CGFloat(k) / CGFloat(n), a = lerp(0.5, -turns * 2 * .pi, f) * way
            tilt.append((roll * CFTimeInterval(f), a))
            lift.append((roll * CFTimeInterval(f), 17 * (1 - cos(a)) + 7 * abs(sin(f * 3 * .pi))))
        }
        tilt.append((roll + 0.0001, 0))
        s.key(.tilt, tilt)
        s.key(.lift, lift)
        s.cue { [unowned self] in self.weatherWhoosh() }
        s.pose(.run)
        s.shift(dx: way * 74, toY: g, over: roll)
        s.key(.sy, [(0, 0.8), (0.16, 1.06), (0.28, 1)])
        s.pose(.front)
        s.cue { [unowned self] in self.stars(for: 1.5) }
        s.stand(1.9)
        s.wobble(0.13, times: 4)
        s.stand(0.7)
        s.pose(.walk)
        s.face(-way)
        s.key(.tilt, [(0, 0), (0.4, 0.5 * way), (2.0, 0.44 * way), (2.4, 0)])
        s.shift(dx: -way * 26, toY: g, over: 2.4)
        s.pose(.front)
        s.stand(0.6)
        s.still = true
    }

    /// The gust itself: a few curls of moving air, gone in a second.
    private func weatherWhoosh() {
        let way = WeatherArt.way, now = scene.now, p = pos(at: now)
        let curl = ArtCache.bitmap("weather-whoosh-\(Int(kit.scale * 100))") {
            makeBitmap(64, 14, scale: kit.scale) { ctx in
                let c = Env.isNight ? RGBA(0xD8E2FF) : RGBA(0xFFFFFF)
                ctx.setLineCap(.round)
                let line = CGMutablePath()
                line.move(to: P(2, 4))
                line.addCurve(to: P(54, 4.5), control1: P(20, 7), control2: P(38, 1.5))
                line.addCurve(to: P(53, 10.5), control1: P(63, 5.5), control2: P(61, 12.5))
                line.addCurve(to: P(52, 7.4), control1: P(49.5, 9.6), control2: P(49.8, 7.4))
                ctx.addPath(line)
                ctx.setStrokeColor(c.with(0.75).cg)
                ctx.setLineWidth(0.9)
                ctx.strokePath()
            }
        }
        let group = plainLayer()
        for i in 0..<5 {
            let l = centeredImageLayer(curl, center: p)
            let k = rng.range(0.55, 1.0)
            l.transform = CATransform3DMakeScale(way * k, k, 1)
            let y = p.y + 4 + CGFloat(i) * 9, from = p.x - way * rng.range(70, 130), t = now + Double(i % 3) * 0.16
            let fly = CABasicAnimation(keyPath: "position")
            fly.fromValue = NSValue(point: P(from, y))
            fly.toValue = NSValue(point: P(from + way * 250, y + rng.range(-5, 9)))
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 0.9, 0.7, 0]
            fade.keyTimes = [0, 0.25, 0.6, 1]
            for a in [fly, fade] as [CAAnimation] {
                a.duration = 1.0
                a.beginTime = t
                a.fillMode = .both
                a.isRemovedOnCompletion = false
            }
            l.add(fly, forKey: "fly")
            l.add(fade, forKey: "fade")
            group.addSublayer(l)
        }
        holder.addSublayer(group)
        after(1.5) { group.removeFromSuperlayer() }
    }

    // MARK: - Rain

    /// Three puddles in a row are more than he can resist. Each jump is bigger than the last.
    func weatherPuddles(_ s: Script) {
        let g = QuackDirector.ground, t0 = s.t, x0 = s.p.x
        let pools: [(dx: CGFloat, rx: CGFloat)] = [(32, 10), (61, 12), (97, 17)]
        s.cue { [unowned self] in
            for p in pools {
                let l = self.weatherPuddle(rx: p.rx)
                let come = CABasicAnimation(keyPath: "opacity")
                come.fromValue = 0
                come.toValue = 1
                come.duration = 0.9
                come.beginTime = t0
                come.fillMode = .backwards
                l.add(come, forKey: "come")
                self.leave(l, at: P(x0 + p.dx, g - 0.6), since: t0)
            }
        }
        s.face(1)
        s.pose(.front)
        s.hop(5, 0.32, at: 0.45)                                        // oh!
        s.stand(1.0)
        s.move(10, speed: 24, as: .walk)
        s.pose(.front)
        let jumps: [(arc: CGFloat, over: CFTimeInterval, rest: CFTimeInterval)] = [(11, 0.45, 0.45), (17, 0.52, 0.6), (34, 0.75, 1.0)]
        var at: CGFloat = 10
        for (i, j) in jumps.enumerated() {
            s.key(.sy, [(0, 1), (0.16, 0.8), (0.24, 1)])                  // gathers himself
            s.stand(0.24)
            s.leap(toY: g, arc: j.arc, over: j.over, dx: pools[i].dx - at)
            at = pools[i].dx
            let size = 0.6 + CGFloat(i) * 0.45, p = s.p
            s.cue { [unowned self] in self.weatherSplash(at: P(p.x, p.y + 0.5), size: size) }
            s.stand(j.rest)
        }
        s.wobble(0.16, times: 7, each: 0.09)                            // like a dog
        let p = s.p
        s.cue(0.1) { [unowned self] in self.weatherSplash(at: P(p.x - 1.6, p.y + 13), size: 0.55) }
        s.stand(1.7)
        s.still = true
    }

    private func weatherPuddle(rx: CGFloat) -> CALayer {
        let bmp = ArtCache.bitmap("weather-puddle-\(Int(rx))-\(Int(kit.scale * 100))") {
            makeBitmap(rx * 2 + 4, 9, scale: kit.scale) { ctx in
                let c = P(rx + 2, 4.5)
                let rim = QuackArt.smooth((0..<11).map { k in
                    let a = CGFloat(k) / 11 * 2 * .pi, j = 0.86 + 0.22 * hash01(k, UInt64(rx) &+ 5)
                    return P(c.x + cos(a) * rx * j, c.y + sin(a) * 3.1 * j)
                })
                ctx.saveGState()
                ctx.addPath(rim)
                ctx.clip()
                vGradient(ctx, R(0, 0, rx * 2 + 4, 9), [(0, SkyArt.color(at: 0.7).scaled(0.9).with(0.94)), (1, SkyArt.color(at: 0.3).with(0.94))])
                fillEllipse(ctx, R(c.x - rx * 0.6, c.y + 0.6, rx * 0.7, 1.1), RGBA(0xFFFFFF, Env.isNight ? 0.16 : 0.4))
                ctx.restoreGState()
                ctx.addPath(rim)
                ctx.setStrokeColor(RGBA(0xF0F6FF, Env.isNight ? 0.4 : 0.7).cg)
                ctx.setLineWidth(0.45)
                ctx.strokePath()
            }
        }
        return centeredImageLayer(bmp, center: .zero)
    }

    /// Water going everywhere. It starts now, at `p`.
    private func weatherSplash(at p: CGPoint, size: CGFloat) {
        let now = scene.now
        let drop = ArtCache.bitmap("weather-drop-\(Int(kit.scale * 100))") {
            makeBitmap(5, 5, scale: kit.scale) { ctx in
                fillCircle(ctx, P(2.5, 2.5), 1.7, Light.daylit(0x4E7296).with(0.9))
                fillCircle(ctx, P(2.5, 2.5), 1.25, Env.isNight ? RGBA(0xA8C0EC) : RGBA(0xDCEEFA))
                fillCircle(ctx, P(2.1, 2.9), 0.45, .white)
            }
        }
        let group = plainLayer()
        let n = Int(7 + size * 9)
        for i in 0..<n {
            let side = CGFloat(i) / CGFloat(n - 1) * 2 - 1
            let vx = side * rng.range(16, 30) * size, vy = rng.range(38, 62) * (1 - 0.45 * abs(side)) * size.squareRoot() * 1.2
            let gravity: CGFloat = 130, dur = CFTimeInterval(2 * vy / gravity)
            let l = centeredImageLayer(drop, center: p)
            let k = rng.range(0.5, 1.15)
            l.transform = CATransform3DMakeScale(k, k, 1)
            let fly = CAKeyframeAnimation(keyPath: "position")
            fly.values = (0...8).map { j in
                let t = CGFloat(dur) * CGFloat(j) / 8
                return NSValue(point: P(p.x + side * 4 * size + (vx - v0) * t, p.y + vy * t - gravity / 2 * t * t))
            }
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [1, 1, 0]
            fade.keyTimes = [0, 0.8, 1]
            for a in [fly, fade] as [CAAnimation] {
                a.duration = dur
                a.beginTime = now
                a.fillMode = .both
                a.isRemovedOnCompletion = false
            }
            l.add(fly, forKey: "fly")
            l.add(fade, forKey: "fade")
            group.addSublayer(l)
        }
        holder.addSublayer(group)
        after(1.6) { group.removeFromSuperlayer() }
    }

    // MARK: - Thunder

    /// `flash` seconds from now there will be lightning. He sees it, and waits; then comes the bang.
    func weatherThunder(_ s: Script, flash: CFTimeInterval) {
        s.cruise(to: s.p.x + 8, over: flash)
        s.pose(.front)
        s.key(.sy, [(0, 1), (0.1, 1.06), (1.0, 1.06), (1.1, 1)])          // stiff as a board
        s.stand(1.1)
        s.hop(17, 0.5)
        s.cue(0.28) { [unowned self] in self.carry(.weatherUnder, for: 60) }        // and is under it before he lands
        s.stand(0.6)
        s.key(.sy, [(0, 1), (0.15, 0.88), (2.9, 0.88), (3.1, 1)])
        s.wobble(0.045, times: 30, each: 0.055)                         // trembles
        s.stand(3.1)
        s.cue { [unowned self] in self.carry(nil, for: 1) }
        s.key(.tilt, [(0.2, 0), (0.4, -0.16), (0.9, -0.16), (1.1, 0.16), (1.6, 0.16), (1.8, 0)])      // has it gone?
        s.stand(2.0)
        s.move(46, speed: 36, as: .run)                                 // he is not waiting for another
    }

    // MARK: - Fog

    /// Feels his way with a lantern, and meets somebody very large, who turns out to be himself.
    func weatherFog(_ s: Script) {
        let g = QuackDirector.ground, k = QuackDirector.size
        let glow = centeredImageLayer(ArtCache.bitmap("weather-lamplight-\(Int(kit.scale * 100))") {
            makeBitmap(100, 100, scale: min(2, kit.scale)) { ctx in drawGlow(ctx, at: P(50, 50), radius: 50, color: RGBA(0xFFCE78), alpha: 0.6) }
        }, center: P(0, 14))
        s.cue { [unowned self] in
            self.carry(.weatherLantern, for: 60)
            self.fx.addSublayer(glow)
        }
        s.face(1)
        s.pose(.walk)
        for _ in 0..<2 {                                                // a few steps, and a look about
            s.key(.tilt, [(0, 0), (0.3, -0.12), (1.0, -0.12), (1.2, 0)])
            s.move(16, speed: 13, as: .walk)
            s.pose(.front)
            s.key(.tilt, [(0, 0), (0.25, 0.1), (0.6, 0.1), (0.8, -0.1), (1.0, 0)])
            s.stand(1.0)
        }
        s.pose(.back)
        let t0 = s.t, at = P(s.p.x + 20, g + 1)
        let hops: [(t: CFTimeInterval, h: CGFloat)] = [(1.5, 13), (3.1, 6), (4.0, 6), (4.4, 6)]
        s.cue { [unowned self] in
            guard let shade = self.weatherShade() else { return }
            let big = k * 3.1
            shade.transform = CATransform3DMakeScale(big, big, 1)
            let rise = CABasicAnimation(keyPath: "transform.scale")
            rise.fromValue = big * 0.55
            rise.toValue = big
            rise.duration = 1.4
            rise.beginTime = t0
            rise.timingFunction = CAMediaTimingFunction(name: .easeOut)
            rise.fillMode = .backwards
            shade.add(rise, forKey: "rise")
            let fade = CAKeyframeAnimation(keyPath: "opacity")
            fade.values = [0, 1, 1, 0]
            fade.keyTimes = [0, 0.2, 0.84, 1]
            fade.duration = 6.4
            fade.beginTime = t0
            fade.fillMode = .both
            fade.isRemovedOnCompletion = false
            // the fog behind him, lit up by the lantern: without it there would be nothing for a shadow to fall on
            let lit = centeredImageLayer(makeBitmap(120, 100, scale: 1) { ctx in
                let c = Light.hazeNear.mix(Env.isDay ? RGBA(0xFFFFFF) : RGBA(0xF2D8A8), 0.5)
                ctx.scaleBy(x: 1.2, y: 1)
                ctx.drawRadialGradient(makeGradient([(0, c.with(0.86)), (0.5, c.with(0.66)), (1, c.with(0))]),
                                       startCenter: P(50, 50), startRadius: 0, endCenter: P(50, 50), endRadius: 50, options: [])
            }, center: P(0, 40))
            lit.transform = CATransform3DMakeScale(1.5, 1.25, 1)
            lit.add(fade, forKey: "fade")
            shade.add(fade, forKey: "fade")
            for (i, h) in hops.enumerated() {                           // whatever he does, it does
                let up = CAKeyframeAnimation(keyPath: "position.y")
                up.values = [0, h.h * big * 0.64, h.h * big, h.h * big * 0.64, 0].map { NSNumber(value: Double($0)) }
                up.keyTimes = [0, 0.2, 0.5, 0.8, 1]
                up.duration = 0.42
                up.beginTime = t0 + h.t
                shade.add(up, forKey: "hop\(i)")
            }
            let post = plainLayer()
            post.addSublayer(lit)
            post.addSublayer(shade)
            self.leave(post, at: at, since: t0)
            self.after(6.6) { post.removeFromSuperlayer() }
        }
        for h in hops { s.hop(h.h, 0.42, at: h.t) }
        s.stand(5.2)
        s.pose(.front)
        s.hop(5, 0.36, at: 0.3)
        s.stand(1.5)
        s.cue { [unowned self] in
            glow.removeFromSuperlayer()
            self.carry(nil, for: 1)
        }
        s.still = true
    }

    /// His shape, dark and out of focus, with the ground between his feet at the origin. In profile, whichever way
    /// he is standing: from behind he might be anybody.
    private func weatherShade() -> CALayer? {
        let pose = QuackPose(.walk, kit: kit)
        let box = R(-28, -3, 56, 50)
        let bmp = makeBitmap(box.width, box.height, scale: 1.1) { ctx in
            ctx.translateBy(x: -box.minX, y: -box.minY)
            ctx.saveGState()
            ctx.scaleBy(x: -1, y: 1)                                    // looking down at him
            pose.layer.render(in: ctx)
            ctx.restoreGState()
            ctx.setBlendMode(.sourceAtop)
            fillRect(ctx, box, Light.haze.mix(RGBA(0x141828), 0.72))
            ctx.setBlendMode(.destinationIn)
            fillRect(ctx, box, RGBA(0x000000, 0.62))
        }
        guard bmp.image != nil else { return nil }
        let l = imageLayer(bmp, origin: .zero)
        l.anchorPoint = CGPoint(x: -box.minX / box.width, y: -box.minY / box.height)
        l.position = .zero
        return l
    }
}

// MARK: - What he holds

extension Carry {
    private static let red = RGBA(0xE0303A), cream = RGBA(0xF8F2E4)

    private static func pole(_ ctx: CGContext, _ foot: CGPoint, _ top: CGPoint) {
        ctx.setLineCap(.round)
        strokeLine(ctx, [foot, top], QuackArt.ink, 2.0)
        strokeLine(ctx, [foot, top], RGBA(0xD8C8A8), 0.9)
        let hook = [foot, P(foot.x + 1.2, foot.y - 1.8), P(foot.x + 3.0, foot.y - 0.6)]
        QuackArt.crease(ctx, hook, QuackArt.ink, 1.9)
        QuackArt.crease(ctx, hook, RGBA(0xB05A2A), 1.0)
        ctx.setLineCap(.butt)
    }

    /// His umbrella after the wind has been at it: a tulip, with the ribs sticking out.
    static let weatherTurnedOut = Carry("weatherTurnedOut") { v, s in
        let side = v == .side
        let top = side ? P(-15, 25) : P(7, 31)
        return QuackArt.part(side ? R(-46, -9, 62, 62) : R(-20, -9, 56, 64), scale: s) { ctx in
            let foot = P(-top.x * 0.12, -5)
            pole(ctx, foot, top)
            ctx.translateBy(x: top.x, y: top.y)
            ctx.rotate(by: atan2(top.y - foot.y, top.x - foot.x) - .pi / 2)
            let w: CGFloat = 15, h: CGFloat = 14
            let edge: [CGFloat] = [-1, -0.62, -0.2, 0.2, 0.62, 1]
            func lip(_ i: Int) -> CGPoint { P(edge[i] * w, h * (0.86 + 0.14 * abs(edge[i]))) }
            // the far side of the inside of it
            let inside = CGMutablePath()
            inside.move(to: lip(0))
            inside.addQuadCurve(to: lip(5), control: P(0, h * 1.42))
            inside.addQuadCurve(to: lip(0), control: P(0, h * 0.4))
            func panel(_ i: Int) -> CGPath {
                let a = lip(i), b = lip(i + 1), hub = P(0, -1)
                let p = CGMutablePath()
                p.move(to: hub)
                p.addQuadCurve(to: a, control: P(a.x * 0.95, h * 0.16))
                p.addQuadCurve(to: b, control: P((a.x + b.x) / 2, h * 0.68))
                p.addQuadCurve(to: hub, control: P(b.x * 0.95, h * 0.16))
                p.closeSubpath()
                return p
            }
            let panels = (0..<5).map(panel)
            QuackArt.outline(ctx, [inside] + panels, width: 0.55)
            ctx.addPath(inside)
            ctx.setFillColor(RGBA(0x8E1C2A).cg)
            ctx.fillPath()
            for (i, p) in panels.enumerated() {
                ctx.addPath(p)
                ctx.setFillColor((i % 2 == 0 ? red : cream).scaled(1 - 0.07 * CGFloat(i)).cg)
                ctx.fillPath()
            }
            ctx.setLineCap(.round)
            for i in 0...5 {                                            // the ends of the ribs, one of them bent
                let a = lip(i), out = P(a.x * 1.14 + (i == 4 ? 2.4 : 0), a.y + (i == 4 ? -0.6 : 2.6))
                strokeLine(ctx, [a, out], QuackArt.ink, 0.9)
                fillCircle(ctx, out, 0.75, QuackArt.ink)
            }
        }
    }

    /// The umbrella pulled down over his head. Only his feet are at home.
    static let weatherUnder = Carry("weatherUnder") { v, s in
        guard v == .front else { return umbrella.make(v, s) }
        return QuackArt.part(R(-12, -6, 56, 48), scale: s) { ctx in
            ctx.translateBy(x: 15.4, y: 5)
            let w: CGFloat = 23, h: CGFloat = 27
            let edge: [CGFloat] = [-1, -0.62, -0.2, 0.2, 0.62, 1]
            func panel(_ i: Int) -> CGPath {
                let a = P(edge[i] * w, 0), b = P(edge[i + 1] * w, 0), apex = P(0, h)
                let p = CGMutablePath()
                p.move(to: a)
                p.addQuadCurve(to: b, control: P((a.x + b.x) / 2, 4.2))
                p.addCurve(to: apex, control1: P(b.x * 1.0, h * 0.55), control2: P(b.x * 0.55, h * 0.98))
                p.addCurve(to: a, control1: P(a.x * 0.55, h * 0.98), control2: P(a.x * 1.0, h * 0.55))
                p.closeSubpath()
                return p
            }
            let panels = (0..<5).map(panel)
            QuackArt.outline(ctx, panels, width: 0.6)
            for (i, p) in panels.enumerated() {
                ctx.addPath(p)
                ctx.setFillColor((i % 2 == 0 ? red : cream).scaled(1 - 0.07 * CGFloat(i)).cg)
                ctx.fillPath()
            }
            QuackArt.crease(ctx, [P(-w * 0.72, h * 0.34), P(-w * 0.56, h * 0.62), P(-w * 0.34, h * 0.8)], RGBA(0xFFFFFF, 0.5), 1.0)
            ctx.setLineCap(.round)
            strokeLine(ctx, [P(0, h), P(0, h + 3.2)], QuackArt.ink, 1.5)
        }
    }

    /// A storm lantern on a wire handle.
    static let weatherLantern = Carry("weatherLantern") { _, s in
        QuackArt.part(R(-8, -17, 16, 21), scale: s) { ctx in
            let glass = QuackArt.smooth([P(-3.4, -12), P(-4.3, -8.6), P(-3, -5.4), P(3, -5.4), P(4.3, -8.6), P(3.4, -12)])
            let base = CGPath(rect: R(-4.2, -15, 8.4, 3), transform: nil), cap = CGPath(rect: R(-3, -5.6, 6, 2.2), transform: nil)
            QuackArt.crease(ctx, [P(-3.4, -5), P(-4.4, -1.6), P(0, 1.2), P(4.4, -1.6), P(3.4, -5)], QuackArt.ink, 1.0)
            QuackArt.outline(ctx, [glass, base, cap], width: 0.6)
            ctx.addPath(glass)
            ctx.setFillColor(RGBA(0xFFE39A).cg)
            ctx.fillPath()
            fillEllipse(ctx, R(-1.3, -11.6, 2.6, 4.8), RGBA(0xFFFBE8))
            for (p, c) in [(base, RGBA(0x3E7A5A)), (cap, RGBA(0x4C9068))] {
                ctx.addPath(p)
                ctx.setFillColor(c.cg)
                ctx.fillPath()
            }
        }
    }
}
