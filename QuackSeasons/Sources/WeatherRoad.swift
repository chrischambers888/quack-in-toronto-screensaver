import AppKit
import QuartzCore

/// What the weather does to the street: a sheen on the wet road, puddles with rings in them, and the shops and lamps upside down in it.
extension WeatherArt {

    /// True when there is water lying about: when it is raining on anything but snow.
    static var wet: Bool { Env.raining }
    private static var slush: Bool { Env.raining && Env.cover > 0.8 }

    /// Laid over the road, under the shops: the sky in it, and the puddles, which go by with the street.
    static func onRoad(wu: CGFloat, scale: CGFloat, rng: inout RNG) -> CALayer? {
        guard wet else { return nil }
        let holder = plainLayer()
        let sky = SkyArt.color(at: 0.5)
        // the far side of the road catches more of the sky, as water does when you look along it
        let sheen = CAGradientLayer()
        sheen.actions = noActions
        sheen.anchorPoint = .zero
        sheen.bounds = CGRect(x: 0, y: 0, width: wu, height: 56)
        sheen.position = P(0, 50)
        let most: CGFloat = slush ? 0.22 : (Env.isNight ? 0.34 : 0.42)
        sheen.colors = [sky.with(0.1).cg, sky.with(most * 0.55).cg, sky.with(most).cg]
        sheen.locations = [0, 0.5, 1]
        sheen.startPoint = CGPoint(x: 0.5, y: 0)
        sheen.endPoint = CGPoint(x: 0.5, y: 1)
        holder.addSublayer(sheen)

        let period: CGFloat = 1500, i = Env.weather.intensity
        var pools: [(c: CGPoint, rx: CGFloat, ry: CGFloat)] = []
        var x: CGFloat = 60
        while x < period - 90 {
            let rx = rng.range(20, 62)
            pools.append((P(x + rx, rng.range(68, 89)), rx, rng.range(1.9, 3.5) * (0.7 + rx / 120)))
            x += rx * 2 + rng.range(20, 120) * (1.5 - i * 0.7)
        }
        let tile = makeBitmap(period, 60, scale: min(scale, 2)) { ctx in
            ctx.translateBy(x: 0, y: -50)
            let top = SkyArt.color(at: 0.62), low = SkyArt.color(at: 0.35)
            for p in pools {
                let rim = QuackArt.smooth((0..<12).map { k in
                    let a = CGFloat(k) / 12 * 2 * .pi, j = rng.range(0.82, 1.12)
                    return P(p.c.x + cos(a) * p.rx * j, p.c.y + sin(a) * p.ry * j)
                })
                ctx.saveGState()
                ctx.addPath(rim)
                ctx.clip()
                let k: CGFloat = Env.isNight ? 1.15 : 1
                vGradient(ctx, R(p.c.x - p.rx * 1.3, p.c.y - p.ry * 1.3, p.rx * 2.6, p.ry * 2.6), [(0, top.scaled(k * 0.82).with(0.88)), (1, low.scaled(k).with(0.88))])
                ctx.restoreGState()
                ctx.addPath(rim)
                ctx.setStrokeColor(RGBA(0xF0F6FF, Env.isNight ? 0.16 : 0.42).cg)
                ctx.setLineWidth(0.45)
                ctx.strokePath()
            }
        }
        // rings where the drops fall in
        let ring = makeBitmap(24, 8, scale: min(4, scale * 1.4)) { ctx in
            ctx.setLineWidth(0.5)
            ctx.setStrokeColor(RGBA(0xF4F8FF, 0.9).cg)
            ctx.strokeEllipse(in: R(1, 0.8, 22, 6.2))
            ctx.setStrokeColor(RGBA(0xF4F8FF, 0.45).cg)
            ctx.strokeEllipse(in: R(6, 2.2, 12, 3.4))
        }
        let mover = plainLayer()
        let copies = Int((wu / period).rounded(.up)) + 1
        for c in 0..<copies {
            mover.addSublayer(imageLayer(tile, origin: P(CGFloat(c) * period, 50)))
            for (k, p) in pools.enumerated() where k % 2 == 0 || i > 0.5 {
                let l = centeredImageLayer(ring, center: P(CGFloat(c) * period + p.c.x + rng.range(-0.5, 0.5) * p.rx, p.c.y + rng.range(-0.2, 0.2) * p.ry))
                let dur = CFTimeInterval(lerp(1.9, 0.8, i) * rng.range(0.8, 1.3))
                let phase = rng.unit()
                QuackPose.loop(l, "transform.scale", [0.08, 0.7, 1], period: dur, phase: phase, ease: false)
                QuackPose.loop(l, "opacity", [0.9, 0.5, 0], period: dur, phase: phase, ease: false)
                mover.addSublayer(l)
            }
        }
        let pace: CGFloat = 20                                                  // the speed of the shops
        let go = CABasicAnimation(keyPath: "position.x")
        go.fromValue = NSNumber(value: 0.0)
        go.toValue = NSNumber(value: Double(-period))
        go.duration = CFTimeInterval(period / pace)
        go.repeatCount = .infinity
        go.timeOffset = go.duration * CFTimeInterval(rng.unit())
        mover.add(go, forKey: "street")
        holder.addSublayer(mover)
        return holder
    }

    /// Adds to a piece of the street its own reflection in the wet pavement: a small blurred copy of the foot of it, upside down and
    /// broken up by the ripples. It is part of the piece, so it goes along with it.
    static func reflected(_ item: StripItem, from x: CGFloat) -> StripItem {
        guard wet, !item.layers.isEmpty else { return item }
        let w = min(max(item.maxX, item.next) - x + 12, 700), deep: CGFloat = 27, tall: CGFloat = 58
        guard w > 14 else { return item }
        let px: CGFloat = 0.9
        let small = makeBitmap(w, tall, scale: px) { ctx in
            ctx.interpolationQuality = .high
            for l in item.layers where l.plane >= 1 {
                let f = l.layer.frame
                ctx.saveGState()
                ctx.translateBy(x: f.minX - x + 6, y: f.minY)
                l.layer.render(in: ctx)
                ctx.restoreGState()
            }
        }
        guard let img = small.image else { return item }
        let strong: CGFloat = slush ? 0.3 : (Env.isNight ? 0.72 : (Env.isDay ? 0.42 : 0.6))
        let seed = UInt64(bitPattern: Int64(x * 16))
        let bmp = makeBitmap(w, deep, scale: 1.6) { ctx in
            ctx.interpolationQuality = .medium
            let slice: CGFloat = 1.25
            var y: CGFloat = 0, k = 0
            while y < deep {                                                    // a strip at a time, each pushed a little to one side
                let far = y / deep
                let dx = (hash01(k, seed) - 0.5) * lerp(0.8, 4.2, far)
                ctx.saveGState()
                ctx.clip(to: R(0, deep - y - slice, w, slice))
                ctx.setAlpha(strong * (1 - far * 0.86) * (0.72 + 0.28 * hash01(k, seed &+ 3)))
                ctx.translateBy(x: dx, y: deep)
                ctx.scaleBy(x: 1, y: -deep / tall)
                ctx.draw(img, in: R(0, 0, small.size.width, small.size.height))
                ctx.restoreGState()
                y += slice
                k += 1
            }
        }
        var out = item
        out.layers.insert((plane: 0, layer: imageLayer(bmp, origin: P(x - 6, -deep))), at: 0)
        return out
    }

    /// The light of a street lamp drawn out across the wet road behind it. `g` is the foot of the lamp.
    static func shine(at g: CGPoint, scale: CGFloat) -> Placed {
        guard wet else { return [] }
        let h: CGFloat = 40
        let bmp = ArtCache.bitmap("weather-shine-\(Int(scale * 100))") {
            makeBitmap(34, h, scale: min(scale, 2)) { ctx in
                for k in 0..<18 {
                    let y = h - 1.4 - CGFloat(k) * 2.1, far = CGFloat(k) / 18
                    let w = lerp(5, 13, far) * (0.7 + 0.6 * hash01(k, 41)), dx = (hash01(k, 43) - 0.5) * lerp(2, 7, far)
                    drawPool(ctx, at: P(17 + dx, y), rx: w, ry: 1.7, color: RGBA(0xFFD08A), alpha: 0.85 * (1 - far * 0.7))
                }
            }
        }
        return [(0, imageLayer(bmp, origin: P(g.x - 17, 52)))]
    }
}
