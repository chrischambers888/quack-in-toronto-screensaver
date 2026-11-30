import AppKit
import QuartzCore

/// Falling snow. Each flake is its own tiny layer with a looping fall and a looping sideways
/// sway, both run by the render server, so the saver process does no per-frame work at all.
enum SnowArt {

    struct Depth {
        var density: CGFloat                    // flakes per 1,000,000 square units of screen
        var size: ClosedRange<CGFloat>
        var alpha: ClosedRange<CGFloat>
        var fall: ClosedRange<CGFloat>          // seconds to cross the screen
        var drift: ClosedRange<CGFloat>         // sideways travel over one fall (negative = leftward)
        var sway: ClosedRange<CGFloat>
        var soft: CGFloat                       // 0 crisp … 1 out-of-focus
    }

    static let far = Depth(density: 150, size: 2.2...3.8, alpha: 0.4...0.85, fall: 15...24,
                           drift: -170 ... -90, sway: 4...11, soft: 0.25)
    static let mid = Depth(density: 72, size: 3.6...6.2, alpha: 0.55...0.95, fall: 9...14,
                           drift: -260 ... -150, sway: 8...19, soft: 0.45)
    static let near = Depth(density: 15, size: 9...20, alpha: 0.26...0.55, fall: 4.6...7.4,
                            drift: -400 ... -230, sway: 14...32, soft: 1.0)

    static func flake(scale: CGFloat, size: CGFloat, soft: CGFloat) -> Bitmap {
        makeBitmap(size, size, scale: max(scale, 1)) { ctx in
            let c = P(size / 2, size / 2)
            let core = lerp(0.55, 0.12, soft)
            let g = makeGradient([(0, RGBA(0xFFFFFF, 1)), (core, RGBA(0xFFFFFF, lerp(0.95, 0.6, soft))),
                                  (lerp(0.8, 0.62, soft), RGBA(0xF2F6FF, lerp(0.35, 0.22, soft))), (1, RGBA(0xF2F6FF, 0))])
            ctx.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c, endRadius: size / 2, options: [])
        }
    }

    static func layer(wu: CGFloat, scale: CGFloat, depth d: Depth, cap: Int, rng: inout RNG) -> CALayer {
        let holder = plainLayer()
        let count = min(cap, Int(d.density * wu * 1000 / 1_000_000))
        let mean = (d.size.lowerBound + d.size.upperBound) / 2
        let img = flake(scale: scale, size: mean, soft: d.soft)
        let pad: CGFloat = 30
        for _ in 0..<count {
            let size = rng.range(d.size)
            let drift = rng.range(d.drift)
            let dur = CFTimeInterval(rng.range(d.fall)) * CFTimeInterval(0.8 + 0.4 * (1 - (size - d.size.lowerBound) / (d.size.upperBound - d.size.lowerBound)))
            let x0 = rng.range(-20, wu - drift + 20)
            let from = P(x0, 1000 + pad), to = P(x0 + drift, -pad)
            let phase = rng.unit()

            let l = plainLayer()
            l.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            l.contents = img.contents
            l.bounds = CGRect(x: 0, y: 0, width: size, height: size)
            l.opacity = Float(rng.range(d.alpha))
            l.position = lerp(from, to, phase)       // where it sits if the animation is ever absent

            let fall = CABasicAnimation(keyPath: "position")
            fall.fromValue = NSValue(point: from)
            fall.toValue = NSValue(point: to)
            fall.duration = dur
            fall.repeatCount = .infinity
            fall.timeOffset = dur * CFTimeInterval(phase)
            l.add(fall, forKey: "fall")

            let amp = rng.range(d.sway)
            let sway = CABasicAnimation(keyPath: "transform.translation.x")
            sway.fromValue = NSNumber(value: Double(-amp))
            sway.toValue = NSNumber(value: Double(amp))
            sway.duration = CFTimeInterval(rng.range(1.3, 2.9))
            sway.autoreverses = true
            sway.repeatCount = .infinity
            sway.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            sway.timeOffset = sway.duration * 2 * CFTimeInterval(rng.unit())
            l.add(sway, forKey: "sway")

            holder.addSublayer(l)
        }
        return holder
    }
}
