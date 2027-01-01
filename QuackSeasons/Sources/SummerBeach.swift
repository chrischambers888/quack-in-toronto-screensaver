import AppKit
import QuartzCore
import CoreText

/// The beach: a boardwalk, a strip of pale sand with the pink umbrellas of Sugar Beach on it, the lake, the island ferry going to and
/// fro, and the old lifeguard station from further east. Laid out in the storefront strip's units, where y = 0 is the sidewalk.
enum SummerBeach {

    static let width: CGFloat = 640
    private static let left: CGFloat = 84, right: CGFloat = 34              // how far the lake goes on behind the buildings at either end
    private static let horizon: CGFloat = 62

    private static func c(_ hex: UInt32, _ a: CGFloat = 1) -> RGBA { SummerArt.c(hex, a) }
    private static var busy: Bool { Env.weather.precip == .none && !Env.isNight }       // whether there is anybody on the sand

    /// The water's edge, `x` units along the beach.
    private static func shore(_ x: CGFloat) -> CGFloat { 22 + 5 * noise1(x / 90 + 40, 77) + 1.6 * noise1(x / 24 + 40, 78) }

    static func build(_ plan: StreetPlan) {
        let s = plan.scale
        plan.add { r, x in
            var layers = ground(at: x, scale: s)
            layers += lake(at: x, scale: s, rng: &r)
            layers += StreetPlan.remap(StreetArt.leafyTree(at: P(x + 22, 4), leaves: .summer, size: 0.74, scale: s, rng: &r))
            layers.append((1, cell(at: x, width: 210, scale: s, rng: &r) { ctx, fx, r in west(ctx, fx, &r) }))
            layers += gulls([P(x + 70, 2), P(x + 186, 6)], scale: s, rng: &r)
            if busy { layers += catchers(at: P(x + 128, 3), scale: s) }
            return StreetPlan.item(layers, x: x, width: 210)
        }
        plan.add { [unowned plan] r, x in
            var layers: Placed = [(1, cell(at: x, width: 220, scale: s, rng: &r) { ctx, fx, r in middle(ctx, fx, &r) })]
            plan.mark(.place("summer-chair"), x: x + 73, y: 4)
            plan.mark(.place("summer-sand"), x: x + 126, y: 1)
            if busy { layers += kite(at: P(x + 196, 4), scale: s, rng: &r) }
            if Env.isNight && Env.weather.precip == .none { layers += campfire(at: P(x + 172, 5), scale: s) }
            layers += gulls([P(x + 30, 1)], scale: s, rng: &r)
            return StreetPlan.item(layers, x: x, width: 220)
        }
        plan.add { [unowned plan] r, x in
            plan.mark(.place("summer-sand"), x: x + 44, y: 1)
            let layers: Placed = [(1, cell(at: x, width: 210, scale: s, rng: &r) { ctx, fx, r in east(ctx, fx, &r) })]
            return StreetPlan.item(layers, x: x, width: 210)
        }
    }

    /// Everything standing still on one stretch of sand goes into one picture.
    private static func cell(at x: CGFloat, width: CGFloat, scale: CGFloat, rng: inout RNG, _ draw: (CGContext, FX, inout RNG) -> Void) -> CALayer {
        var r = rng.fork()
        let pad: CGFloat = 26, drop: CGFloat = 8
        let fx = FX()
        fx.offset = P(pad, drop)
        let bmp = makeBitmap(width + 2 * pad, drop + 124, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: drop)
            draw(ctx, fx, &r)
        }
        return fx.finish(bmp, scale: scale, rng: &r, pattern: 1).placed(at: P(x - pad, -drop))
    }

    // MARK: - Sand and water

    private static func ground(at x: CGFloat, scale: CGFloat) -> Placed {
        let drop: CGFloat = 14, top: CGFloat = 34, W = width + left + right
        let bmp = makeBitmap(W, drop + top, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: left, y: drop)
            var edge: [CGPoint] = []
            var px = -left
            while px <= width + right { edge.append(P(px, shore(px) + 3)); px += 4 }
            clipped(ctx, to: [P(-left, -4)] + edge + [P(width + right, -4)]) {
                vGradient(ctx, R(-left, -4, W, top), [(0, c(0xE2C48E)), (0.35, c(0xF0DAA8)), (0.72, c(0xF8E8C4)), (1, c(0xE8CF9C))])
                ctx.setLineJoin(.round)
                strokeLine(ctx, edge, c(0xC09A62, 0.75), 11)                 // wet, near the water
                strokeLine(ctx, edge, c(0xA8804C, 0.5), 7)
                var r = RNG(811)
                for _ in 0..<700 {                                           // grains, shells and footprints
                    let q = P(r.range(-10, width), r.range(-3, 24))
                    fillCircle(ctx, q, r.range(0.2, 0.4), r.chance(0.5) ? c(0xB8925A, 0.5) : c(0xFFFFFF, 0.6))
                }
                for _ in 0..<26 {
                    let q = P(r.range(10, width - 10), r.range(0, 18)), n = r.int(3, 7), dy = r.range(-0.5, 0.5)
                    for k in 0..<n { fillEllipse(ctx, R(q.x + CGFloat(k) * 4, q.y + CGFloat(k) * dy + (k % 2 == 0 ? 0.9 : 0), 2, 0.9), c(0xBE9A62, 0.55)) }
                }
                for _ in 0..<18 { fillEllipse(ctx, R(r.range(0, width), r.range(-2, 20), 1.5, 1), c(r.pick([0xFFFFFF, 0xFFB8A8, 0xF4D0E0]))) }
            }
            // the boardwalk
            let walk = R(0, -drop, width, drop - 3)
            vGradient(ctx, walk, [(0, c(0x9A7448)), (1, c(0xC29A68))])
            var r = RNG(812)
            var bx: CGFloat = 0
            while bx < width {
                let w = min(5.2, width - bx)
                fillRect(ctx, R(bx, walk.minY, w - 0.5, walk.height), c(r.chance(0.5) ? 0xFFE8C0 : 0x6A4A2A, r.range(0.02, 0.16)))
                fillRect(ctx, R(bx + w - 0.5, walk.minY, 0.5, walk.height), c(0x4A3018, 0.7))
                fillCircle(ctx, P(bx + 1.2, walk.maxY - 1.6), 0.3, c(0x4A3018, 0.7))
                bx += 5.2
            }
            fillRect(ctx, R(0, walk.minY, width, 1.4), c(0x5A3E22, 0.8))
            fillRect(ctx, R(0, walk.maxY - 0.8, width, 0.8), c(0xE0BC88))
            for _ in 0..<34 {                                                // sand blown across it
                fillEllipse(ctx, R(r.range(0, width - 26), walk.maxY - r.range(1, 2), r.range(8, 30), r.range(1.4, 2.8)), c(0xF0DAA8, 0.85))
            }
        }
        return [(0, imageLayer(bmp, origin: P(x - left, -drop)))]
    }

    private static func lake(at x: CGFloat, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W = width + left + right, y0: CGFloat = 18, H: CGFloat = 60
        var out: Placed = []
        func edge(_ dy: CGFloat) -> [CGPoint] {
            var pts: [CGPoint] = []
            var px = -left
            while px <= width + right { pts.append(P(px, shore(px) + dy)); px += 4 }
            return pts
        }
        let near = c(0x6CCFC6), mid = c(0x3AA4C4), deep = c(0x2A78AE), night = Env.isNight
        let bmp = makeBitmap(W, H, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: left, y: -y0)
            clipped(ctx, to: edge(1.5) + [P(width + right, horizon), P(-left, horizon)]) {
                vGradient(ctx, R(-left, y0, W, horizon - y0), [(0, near), (0.3, mid), (0.75, deep), (1, deep.mix(Light.haze, 0.3))])
                for _ in 0..<520 {                                           // ripples, closer together the further off they are
                    let t = pow(r.unit(), 1.5), y = lerp(horizon - 0.8, 26, t), len = lerp(5, 17, t) * r.range(0.5, 1.2), px = r.range(-left, width + right)
                    fillEllipse(ctx, R(px, y, len, lerp(0.35, 1.1, t)), r.chance(0.6) ? c(0xD8F4F4, r.range(0.14, 0.42)) : c(0x1A5A8C, r.range(0.14, 0.32)))
                }
                for _ in 0..<64 {                                            // the city's lights, upside down
                    drawPool(ctx, at: P(r.range(-left, width + right), horizon - r.range(3, 15)), rx: r.range(1.6, 3.4), ry: r.range(7, 17),
                             color: r.pick([RGBA(0xFFD890), RGBA(0xFFE8C0), RGBA(0xFF8A7A), RGBA(0x7AC8FF)]), alpha: r.range(0.3, 0.7))
                }
            }
            // the far side: a sea wall, and bushes along it
            fillRect(ctx, R(-left, horizon - 0.6, W, 2.2), c(0xB8B4AC).mix(Light.haze, 0.3))
            fillRect(ctx, R(-left, horizon - 0.6, W, 0.7), c(0x5A6068).mix(Light.haze, 0.2))
            var px = -left
            while px < width + right {
                let rr = r.range(1.6, 4.4)
                fillEllipse(ctx, R(px, horizon + 0.8, rr * 2.2, rr * 1.9), c(SummerArt.greens[r.int(0, 2)]).mix(Light.haze, 0.3))
                if r.chance(0.12) { drawGlow(ctx, at: P(px, horizon + 3.4), radius: 5, color: RGBA(0xFFE2A0), alpha: 0.9) }
                px += rr * r.range(1, 2.6)
            }
        }
        out.append((0, imageLayer(bmp, origin: P(x - left, y0))))

        // the light on the water
        for g in 0..<2 {
            let glints = makeBitmap(W, horizon - 24, scale: min(scale, 3)) { ctx in
                for _ in 0..<(night ? 90 : 190) {
                    let t = pow(r.unit(), 1.2), len = lerp(1.2, 5, t)
                    let q = P(r.range(4, W - 8), lerp(horizon - 25.5, 7, t))
                    fillEllipse(ctx, R(q.x, q.y, len, lerp(0.4, 0.9, t)), (night ? RGBA(0xBFD0FF) : RGBA(0xFFFFFF)).with(r.range(0.4, 0.95)))
                }
            }
            let l = imageLayer(glints, origin: P(x - left, 24))
            Anim.pulse(l, lo: 0.05, hi: night ? 0.5 : 0.95, period: 3.4, phase: g == 0 ? 0 : 0.5)
            QuackPose.loop(l, "transform.translation.x", [-3, 3, -3], period: 7.4, phase: CGFloat(g) * 0.37)
            out.append((0, l))
        }

        // the ferry, which is the same at both ends and never turns round
        let f = ferry(scale: scale)
        let boat = imageLayer(f, origin: P(x - left, horizon - 14))
        let trip = CABasicAnimation(keyPath: "transform.translation.x")
        trip.fromValue = NSNumber(value: 0.0)
        trip.toValue = NSNumber(value: Double(width + left - 70))
        trip.duration = 110
        trip.autoreverses = true
        trip.repeatCount = .infinity
        trip.timeOffset = 220 * CFTimeInterval(r.range(0.05, 0.3))
        trip.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        boat.add(trip, forKey: "trip")
        out.append((0, boat))
        for (i, p) in [P(x + 236, 45), P(x + 430, 37), P(x + 88, 40)].enumerated() {
            let b = sailboat(scale: scale, look: i)
            let k: CGFloat = [0.7, 1, 0.86][i]
            let l = imageLayer(b, origin: p)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.08)
            l.transform = CATransform3DMakeScale(i == 1 ? -k : k, k, 1)
            let holder = plainLayer()
            holder.addSublayer(l)
            QuackPose.loop(holder, "transform.translation.x", [-17, 17, -17], period: CFTimeInterval(r.range(34, 50)), phase: r.unit())
            QuackPose.loop(l, "transform.rotation.z", [-0.05, 0.06, -0.05], period: CFTimeInterval(r.range(3.4, 4.6)), phase: r.unit())
            out.append((0, holder))
        }

        // the last of each wave, sliding up the sand and back
        let wash = makeBitmap(W, 18, scale: min(scale, 3), tone: Light.near) { ctx in
            ctx.translateBy(x: left, y: -y0)
            let low = edge(-0.6), high = edge(4)
            clipped(ctx, to: low + high.reversed()) { vGradient(ctx, R(-left, y0, W, 16), [(0, near.with(0.75)), (0.9, near.with(0.35)), (1, near.with(0))]) }
            ctx.setLineJoin(.round)
            strokeLine(ctx, low, c(0xFFFFFF, 0.95), 1.1)
            strokeLine(ctx, edge(1.9), c(0xFFFFFF, 0.5), 0.6)
        }
        let w = imageLayer(wash, origin: P(x - left, y0))
        QuackPose.loop(w, "transform.translation.y", [0.9, -2.2, 0.9], period: 5.6)
        QuackPose.loop(w, "opacity", [0.75, 1, 0.75], period: 5.6)
        out.append((0, w))
        return out
    }

    private static func ferry(scale: CGFloat) -> Bitmap {
        SummerArt.cached("ferry", scale) {
            makeBitmap(84, 34, scale: scale, tone: Light.near) { ctx in
                let white = c(0xF8F8F4), lit = Light.lamp > 0.4
                fillPoly(ctx, [P(2, 9), P(82, 9), P(76, 1.6), P(8, 1.6)], c(0x1E2430))
                fillRect(ctx, R(5, 7, 74, 2.2), c(0xD8303A))
                fillRect(ctx, R(6, 9, 72, 7), white)
                fillRect(ctx, R(12, 16, 60, 6.4), white)
                fillRect(ctx, R(10, 15.4, 64, 1), c(0xB8BEC4))
                fillRect(ctx, R(14, 22.2, 56, 1.4), c(0xD8303A))
                for i in 0..<15 { fillRect(ctx, R(9 + CGFloat(i) * 4.5, 10.8, 3, 3.2), lit ? RGBA(0xFFE0A0) : c(0x3E5A70)) }
                for i in 0..<12 { fillRect(ctx, R(15 + CGFloat(i) * 4.6, 17.6, 3.1, 3), lit ? RGBA(0xFFE0A0) : c(0x3E5A70)) }
                for px: CGFloat in [17, 60] {                                // a wheelhouse at each end
                    fillRect(ctx, R(px, 23.6, 7, 4.6), white)
                    fillRect(ctx, R(px + 0.8, 25, 5.4, 2), lit ? RGBA(0xFFF0C8) : c(0x3E5A70))
                }
                fillRect(ctx, R(38, 23.6, 5.4, 7), c(0xD8303A))
                fillRect(ctx, R(38, 28.4, 5.4, 2.2), c(0x1E2430))
                strokeLine(ctx, [P(50, 23.6), P(50, 33)], c(0x5A6068), 0.5)
                fillRect(ctx, R(50.3, 29, 6, 3.6), c(0xFFFFFF))
                fillRect(ctx, R(50.3, 29, 1.6, 3.6), c(0xE0303A))
                fillRect(ctx, R(54.7, 29, 1.6, 3.6), c(0xE0303A))
                drawPool(ctx, at: P(42, 3), rx: 42, ry: 4, color: RGBA(0xFFE2A0), alpha: 0.4)
                fillEllipse(ctx, R(0, 0.4, 84, 2.4), c(0xFFFFFF, 0.55))
            }
        }
    }

    private static func sailboat(scale: CGFloat, look: Int) -> Bitmap {
        SummerArt.cached("sailboat\(look)", scale) {
            makeBitmap(36, 44, scale: scale, tone: Light.near) { ctx in
                let jib: [UInt32] = [0xFF6A5A, 0xFFC93C, 0x2AA8B0]
                strokeLine(ctx, [P(17, 6), P(17, 42)], c(0x8A6A48), 0.8)
                ctx.beginPath()
                ctx.move(to: P(16, 41))
                ctx.addQuadCurve(to: P(3, 9.4), control: P(5.6, 23))
                ctx.addLine(to: P(16, 8.6))
                ctx.closePath()
                ctx.setFillColor(c(0xFFFDF4).cg)
                ctx.fillPath()
                for y: CGFloat in [15, 22, 29] { strokeLine(ctx, [P(4 + (y - 9) * 0.3, y), P(16, y - 0.6)], c(0xB8C0C8, 0.7), 0.3) }
                ctx.beginPath()
                ctx.move(to: P(18, 39))
                ctx.addQuadCurve(to: P(32, 9.4), control: P(27, 20))
                ctx.addLine(to: P(18, 9))
                ctx.closePath()
                ctx.setFillColor(c(jib[look]).cg)
                ctx.fillPath()
                fillPoly(ctx, [P(2, 7.4), P(35, 7.4), P(29.6, 1.6), P(6.4, 1.6)], c(0xFFFFFF))
                fillPoly(ctx, [P(2.8, 6.2), P(34, 6.2), P(33, 5), P(3.8, 5)], c(jib[look]))
                fillEllipse(ctx, R(2, 0.2, 33, 2.4), c(0xE8FAFA, 0.5))
                if Env.isNight { drawGlow(ctx, at: P(17, 41.6), radius: 4, color: RGBA(0xFFF0C8), alpha: 1) }
            }
        }
    }

    // MARK: - What is on the sand

    static let skins: [UInt32] = [0xF2CDAE, 0xD9A074, 0x9A6644, 0x6E452C, 0xEDC2A2]

    private static func umbrella(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, fx: FX, lean: CGFloat = 0) {
        if !Env.isNight { fillEllipse(ctx, R(b.x + 2, b.y - 2.6, 34, 5), c(0x8A6434, 0.34)) }
        drawPool(ctx, at: P(b.x, b.y + 1), rx: 26, ry: 8, color: RGBA(0xFFC8D8), alpha: 0.5)
        ctx.saveGState()
        ctx.translateBy(x: b.x, y: b.y)
        ctx.rotate(by: lean)
        fillRect(ctx, R(-0.9, 0, 1.8, h), c(0xF8F4F0))
        fillRect(ctx, R(0.2, 0, 0.7, h), c(0xA8A0A8))
        drawGlow(ctx, at: P(0, h - 8), radius: 24, color: RGBA(0xFFB0C8), alpha: 0.5)
        SummerArt.canopy(ctx, top: P(0, h + 2.5), half: 22.5, height: 12, colors: [c(0xFF7FB0), c(0xFF96C0)])
        fillCircle(ctx, P(0, h + 3), 0.9, c(0xFFFFFF))
        ctx.restoreGState()
        if Env.isNight { for i in 0..<9 { fx.bulb(P(b.x + (CGFloat(i) / 8 - 0.5) * 42, b.y + h - 9.4), RGBA(0xFFE2A0), rad: 0.8) } }
    }

    private static func towel(_ ctx: CGContext, _ b: CGPoint, _ hex: UInt32) {
        let t = [P(b.x - 14, b.y - 2), P(b.x + 12, b.y - 2), P(b.x + 15, b.y + 3.4), P(b.x - 11, b.y + 3.4)]
        fillPoly(ctx, t, c(hex))
        clipped(ctx, to: t) { for i in 0..<6 { fillPoly(ctx, [P(b.x - 14 + CGFloat(i) * 5, b.y - 2), P(b.x - 12 + CGFloat(i) * 5, b.y - 2), P(b.x - 9 + CGFloat(i) * 5, b.y + 3.4), P(b.x - 11 + CGFloat(i) * 5, b.y + 3.4)], c(0xFFFFFF, 0.8)) } }
    }

    /// Flat out on a towel, a hat over the face.
    private static func sunbather(_ ctx: CGContext, _ b: CGPoint, skin: UInt32, suit: UInt32, hat: UInt32) {
        ctx.setLineCap(.round)
        strokeLine(ctx, [P(b.x - 1, b.y + 1.9), P(b.x + 7, b.y + 1.6), P(b.x + 12.4, b.y + 1.6)], c(skin), 2)
        strokeLine(ctx, [P(b.x, b.y + 2.4), P(b.x + 5.4, b.y + 5.6), P(b.x + 8.6, b.y + 1.7)], c(skin).scaled(0.9), 1.9)
        strokeLine(ctx, [P(b.x - 6, b.y + 2.2), P(b.x - 0.4, b.y + 2.1)], c(suit), 3.4)
        strokeLine(ctx, [P(b.x - 6.4, b.y + 2.6), P(b.x - 10.4, b.y + 4.4), P(b.x - 11.8, b.y + 2)], c(skin), 1.3)
        ctx.setLineCap(.butt)
        fillCircle(ctx, P(b.x - 9.4, b.y + 2.5), 2, c(skin))
        fillEllipse(ctx, R(b.x - 12.8, b.y + 3.1, 6.8, 1.6), c(hat))
        fillEllipse(ctx, R(b.x - 11, b.y + 3.5, 3.2, 2.1), c(hat))
    }

    /// Somebody in a chair, seen from the front, behind a book.
    private static func reader(_ ctx: CGContext, _ b: CGPoint, skin: UInt32, top: UInt32) {
        ctx.setLineCap(.round)
        for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * 1.9, b.y + 7), P(b.x + s * 2.4, b.y + 0.4)], c(skin), 1.8) }
        fillRound(ctx, R(b.x - 3.1, b.y + 6, 6.2, 6.8), 1.8, c(top))
        fillCircle(ctx, P(b.x, b.y + 15), 2.4, c(skin))
        fillEllipse(ctx, R(b.x - 4.4, b.y + 15.7, 8.8, 2), c(0xF0D08A))
        fillEllipse(ctx, R(b.x - 2.3, b.y + 16, 4.6, 3), c(0xF0D08A))
        for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * 3, b.y + 11.4), P(b.x + s * 4.2, b.y + 8.6), P(b.x + s * 2.2, b.y + 9.6)], c(skin), 1.3) }
        fillRect(ctx, R(b.x - 2.9, b.y + 8.8, 2.8, 3.8), c(0x2A8CC8))
        fillRect(ctx, R(b.x + 0.1, b.y + 8.8, 2.8, 3.8), c(0x2A8CC8).scaled(0.85))
        ctx.setLineCap(.butt)
    }

    static func child(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, skin: UInt32, suit: UInt32, hair: UInt32, arms: [CGPoint]) {
        ctx.setLineCap(.round)
        for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * h * 0.07, b.y + h * 0.34), P(b.x + s * h * 0.12, b.y + h * 0.03)], c(skin).scaled(s > 0 ? 0.88 : 1), h * 0.11) }
        for a in arms { strokeLine(ctx, [P(b.x + (a.x < 0 ? -1 : 1) * h * 0.11, b.y + h * 0.62), P(b.x + a.x * h, b.y + a.y * h)], c(skin), h * 0.085) }
        ctx.setLineCap(.butt)
        fillRound(ctx, R(b.x - h * 0.16, b.y + h * 0.28, h * 0.32, h * 0.4), h * 0.1, c(suit))
        fillRect(ctx, R(b.x - h * 0.16, b.y + h * 0.42, h * 0.32, h * 0.06), c(0xFFFFFF, 0.85))
        fillCircle(ctx, P(b.x, b.y + h * 0.83), h * 0.155, c(skin))
        ctx.saveGState()
        ctx.clip(to: R(b.x - h * 0.3, b.y + h * 0.84, h * 0.6, h * 0.3))
        fillCircle(ctx, P(b.x, b.y + h * 0.84), h * 0.175, c(hair))
        ctx.restoreGState()
    }

    /// Dune grass.
    private static func marram(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        for _ in 0..<15 {
            let x = b.x + r.range(-5, 5), a = .pi / 2 + (x - b.x) * -0.07 + r.range(-0.2, 0.2), len = h * r.range(0.6, 1)
            ctx.beginPath()
            ctx.move(to: P(x, b.y))
            ctx.addQuadCurve(to: P(x + cos(a) * len + r.range(-2, 2), b.y + sin(a) * len), control: P(x, b.y + len * 0.6))
            ctx.setStrokeColor(c(r.pick([0x7AA04A, 0x9ABA5E, 0x5E8A42, 0xC8C078])).cg)
            ctx.setLineWidth(0.55)
            ctx.strokePath()
        }
    }

    /// The boulders at Sugar Beach are painted like humbugs.
    private static func humbug(_ ctx: CGContext, _ b: CGPoint, _ w: CGFloat, _ h: CGFloat) {
        let rock = QuackArt.smooth([P(b.x - w * 0.5, b.y), P(b.x - w * 0.46, b.y + h * 0.55), P(b.x - w * 0.2, b.y + h * 0.96), P(b.x + w * 0.2, b.y + h), P(b.x + w * 0.46, b.y + h * 0.6), P(b.x + w * 0.5, b.y + h * 0.05), P(b.x, b.y - h * 0.08)])
        ctx.saveGState()
        ctx.addPath(rock)
        ctx.clip()
        vGradient(ctx, R(b.x - w / 2, b.y - 1, w, h + 2), [(0, c(0x8A8890)), (1, c(0xC8C4C4))])
        for i in 0..<7 {
            let x = b.x - w * 0.62 + CGFloat(i) * w * 0.2
            fillPoly(ctx, [P(x, b.y - 2), P(x + w * 0.09, b.y - 2), P(x + w * 0.17, b.y + h * 1.1), P(x + w * 0.09, b.y + h * 1.1)], c(i % 2 == 0 ? 0xE8404E : 0xFFFFFF))
        }
        fillRect(ctx, R(b.x + w * 0.16, b.y - 2, w, h * 1.2), RGBA(0x10142A, 0.18))
        fillEllipse(ctx, R(b.x - w * 0.36, b.y + h * 0.62, w * 0.36, h * 0.24), c(0xFFFFFF, 0.3))
        ctx.restoreGState()
    }

    private static func west(_ ctx: CGContext, _ fx: FX, _ r: inout RNG) {
        marram(ctx, P(6, 6), 13, rng: &r)
        humbug(ctx, P(42, 7), 25, 15)
        humbug(ctx, P(61, 4), 16, 9)
        marram(ctx, P(30, 3), 11, rng: &r)
        marram(ctx, P(72, 4), 9, rng: &r)
        umbrella(ctx, P(168, 12), 41, fx: fx, lean: 0.03)
        umbrella(ctx, P(98, 8), 44, fx: fx, lean: -0.02)
        SummerArt.muskoka(ctx, P(88, 5), height: 17, 0xFFFFFF)
        SummerArt.muskoka(ctx, P(109, 6), height: 17, 0xFFFFFF)
        if busy { reader(ctx, P(109, 6), skin: r.pick(skins), top: 0xFF8A3C) }
        SummerArt.muskoka(ctx, P(176, 8), height: 17, 0xFFFFFF)
        if busy {
            towel(ctx, P(197, 2), 0x2AA8C0)
            sunbather(ctx, P(197, 2), skin: r.pick(skins), suit: 0xF0444E, hat: 0xF0D08A)
        }
    }

    /// Two children keeping a ball up between them.
    private static func catchers(at p: CGPoint, scale: CGFloat) -> Placed {
        var out: Placed = []
        for i in 0..<2 {
            let bmp = SummerArt.cached("catcher\(i)", scale) {
                makeBitmap(24, 24, scale: scale, tone: Light.near) { ctx in
                    child(ctx, P(12, 1), i == 0 ? 18.5 : 17, skin: skins[i == 0 ? 2 : 0], suit: i == 0 ? 0xFFC928 : 0x3A78D8, hair: i == 0 ? 0x1E1410 : 0xC87A34,
                          arms: [P(-0.3, 0.98), P(0.32, 1)])
                }
            }
            let l = imageLayer(bmp, origin: P(p.x + CGFloat(i) * 33 - 12, p.y - 1))
            QuackPose.loop(l, "transform.translation.y", i == 0 ? [2, 0, 0, 0, 2] : [0, 0, 2, 0, 0], period: 2.6, ease: false)
            out.append((1, l))
        }
        let ball = SummerArt.cached("smallball", scale) { makeBitmap(8, 8, scale: scale, tone: Light.near) { ctx in SummerArt.beachBall(ctx, P(4, 4), 3.6) } }
        let l = centeredImageLayer(ball, center: P(0, 22)), hand = plainLayer().placed(at: p)
        let fly = CAKeyframeAnimation(keyPath: "position")
        var pts: [NSValue] = []
        for i in 0...32 {
            let t = CGFloat(i) / 16, u = t <= 1 ? t : 2 - t, v = t <= 1 ? t : t - 1
            pts.append(NSValue(point: P(33 * u, 22 + 30 * 4 * v * (1 - v))))
        }
        fly.values = pts
        fly.duration = 2.6
        fly.repeatCount = .infinity
        l.add(fly, forKey: "fly")
        QuackPose.loop(l, "transform.rotation.z", [0, -6.283], period: 1.7, ease: false)
        hand.addSublayer(l)
        out.append((1, hand))
        return out
    }

    /// The pride of the beach: the whole skyline, done in sand.
    private static func sculpture(_ ctx: CGContext, _ b: CGPoint) {
        let lit = c(0xF0D49A), sand = c(0xDCB878), dark = c(0xB48E54)
        func block(_ x: CGFloat, _ w: CGFloat, _ h: CGFloat) {
            fillRect(ctx, R(b.x + x, b.y, w, h), sand)
            fillRect(ctx, R(b.x + x, b.y, w * 0.3, h), lit)
            fillRect(ctx, R(b.x + x + w * 0.72, b.y, w * 0.28, h), dark)
            var k: CGFloat = 0
            while k < w - 0.6 { fillRect(ctx, R(b.x + x + k, b.y + h, 1, 1), sand); k += 2 }
            for i in 0..<Int(h / 3.2) { fillRect(ctx, R(b.x + x + w * 0.42, b.y + 1.4 + CGFloat(i) * 3.2, w * 0.14, 1.2), dark) }
        }
        fillEllipse(ctx, R(b.x - 24, b.y - 2.6, 52, 6), dark.with(0.7))
        fillEllipse(ctx, R(b.x - 25, b.y - 1.8, 50, 6), lit)
        ctx.saveGState()                                                      // the dome
        ctx.clip(to: R(b.x - 22, b.y, 16, 12))
        fillEllipse(ctx, R(b.x - 21, b.y - 8, 14, 16), sand)
        fillEllipse(ctx, R(b.x - 20, b.y - 7, 7, 14), lit)
        ctx.restoreGState()
        fillPoly(ctx, [P(b.x - 5, b.y), P(b.x + 2.4, b.y), P(b.x - 0.4, b.y + 20), P(b.x - 2, b.y + 20)], sand)         // the tower
        fillPoly(ctx, [P(b.x - 5, b.y), P(b.x - 2.4, b.y), P(b.x - 1.4, b.y + 20), P(b.x - 2, b.y + 20)], lit)
        fillRound(ctx, R(b.x - 3.8, b.y + 19.4, 5.2, 3.2), 1.2, sand)
        fillRect(ctx, R(b.x - 3.4, b.y + 21.4, 4.4, 0.8), lit)
        fillRect(ctx, R(b.x - 1.7, b.y + 22.4, 1, 4.6), sand)
        strokeLine(ctx, [P(b.x - 1.2, b.y + 27), P(b.x - 1.2, b.y + 32.5)], c(0x9A7448), 0.5)
        fillPoly(ctx, [P(b.x - 1.2, b.y + 32.5), P(b.x - 1.2, b.y + 28.9), P(b.x + 4.4, b.y + 30.7)], c(0xE8303E))
        block(4, 6, 13)
        block(11, 4.6, 17)
        block(16.4, 6, 10)
    }

    private static func middle(_ ctx: CGContext, _ fx: FX, _ r: inout RNG) {
        sculpture(ctx, P(20, 8))
        umbrella(ctx, P(84, 11), 43, fx: fx, lean: -0.03)
        umbrella(ctx, P(150, 15), 39, fx: fx, lean: 0.03)
        SummerArt.muskoka(ctx, P(73, 2), height: 25, 0xFFFFFF)                // this one is free, and big enough for a duck
        SummerArt.muskoka(ctx, P(97, 6), height: 17, 0xFFFFFF)
        if busy {
            child(ctx, P(47, 4), 15, skin: r.pick(skins), suit: 0xFF6AA0, hair: 0x3A2214, arms: [P(-0.34, 0.3), P(0.3, 0.3)])
            reader(ctx, P(97, 6), skin: r.pick(skins), top: 0x2AA8A8)
            towel(ctx, P(168, 4), 0xFFB03C)
            sunbather(ctx, P(168, 4), skin: r.pick(skins), suit: 0x2A8CE0, hat: 0xFF6AA0)
        }
        ctx.saveGState()                                                      // a pail left behind
        ctx.translateBy(x: 54, y: 3)
        fillPoly(ctx, [P(-2.4, 4.6), P(2.4, 4.6), P(1.7, 0), P(-1.7, 0)], c(0x2A9AE0))
        fillRect(ctx, R(-2.6, 4, 5.2, 0.9), c(0x6AC0F0))
        ctx.restoreGState()
    }

    private static func east(_ ctx: CGContext, _ fx: FX, _ r: inout RNG) {
        station(ctx, P(148, 11), fx: fx)
        lookout(ctx, P(22, 8))
        umbrella(ctx, P(76, 9), 42, fx: fx, lean: 0.02)
        SummerArt.muskoka(ctx, P(66, 5), height: 17, 0xFFFFFF)
        marram(ctx, P(204, 5), 13, rng: &r)
        marram(ctx, P(192, 2), 9, rng: &r)
        // a rowing boat, pulled up
        let boat = [P(90, 8.6), P(122, 8.6), P(117.6, 2.4), P(94.6, 2.4)]
        fillEllipse(ctx, R(92, 0.8, 34, 4), c(0x8A6434, 0.4))
        fillPoly(ctx, boat, c(0xFFFFFF))
        fillPoly(ctx, [P(90.6, 7.4), P(121.4, 7.4), P(120.4, 5.8), P(91.8, 5.8)], c(0xE0303A))
        fillRect(ctx, R(89.6, 8.2, 32.8, 1.1), c(0xA87848))
        strokeLine(ctx, [P(99, 8.6), P(125, 13.6)], c(0xC89A60), 0.8)
        drawLabel(ctx, "MALLARD", font: makeFont("GillSans-Bold", 2.5), center: P(106, 4.2), color: c(0x24407E))
    }

    /// The lifeguard's high chair, with the lifeguard in it if there is anybody to guard.
    private static func lookout(_ ctx: CGContext, _ b: CGPoint) {
        let wood = c(0xFFFFFF), shade = c(0xB8C0CC)
        for s: CGFloat in [-1, 1] {
            fillPoly(ctx, [P(b.x + s * 11, b.y), P(b.x + s * 8.6, b.y), P(b.x + s * 5, b.y + 27), P(b.x + s * 7, b.y + 27)], s < 0 ? wood : shade)
        }
        for k in 0..<5 { fillRect(ctx, R(b.x - 9.4 + CGFloat(k) * 0.8, b.y + 4 + CGFloat(k) * 4.8, 18.8 - CGFloat(k) * 1.6, 1.4), k % 2 == 0 ? wood : shade) }
        fillRect(ctx, R(b.x - 8, b.y + 26, 16, 2.2), wood)
        fillRect(ctx, R(b.x - 6.6, b.y + 28, 13.2, 11), c(0xE0303A))
        drawLabel(ctx, "LIFEGUARD", font: makeFont("AvenirNextCondensed-Heavy", 2.9), center: P(b.x, b.y + 36.8), color: c(0xFFFFFF))
        if busy {
            ctx.setLineCap(.round)
            for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * 1.4, b.y + 29.4), P(b.x + s * 1.9, b.y + 21.6)], c(0xD9A074), 1.8) }
            ctx.setLineCap(.butt)
            fillRect(ctx, R(b.x - 3, b.y + 28, 6, 2.6), c(0xB81E2C))
            fillRound(ctx, R(b.x - 2.9, b.y + 30, 5.8, 6.2), 1.6, c(0xFFD23C))
            fillCircle(ctx, P(b.x, b.y + 38.4), 2.3, c(0xD9A074))
            fillRect(ctx, R(b.x - 2.2, b.y + 38.3, 4.4, 1), c(0x16161E))
            fillEllipse(ctx, R(b.x - 2.5, b.y + 39.2, 5, 2), c(0xE0303A))
            fillRect(ctx, R(b.x, b.y + 39.2, 4, 0.8), c(0xE0303A))
        }
        ctx.setStrokeColor(c(0xE0303A).cg)                                    // the ring on its hook
        ctx.setLineWidth(1.7)
        ctx.strokeEllipse(in: R(b.x + 4.6, b.y + 12, 7, 7))
        ctx.setStrokeColor(c(0xFFFFFF).cg)
        ctx.setLineDash(phase: 0, lengths: [1.8, 3.7])
        ctx.strokeEllipse(in: R(b.x + 4.6, b.y + 12, 7, 7))
        ctx.setLineDash(phase: 0, lengths: [])
        strokeLine(ctx, [P(b.x - 8, b.y + 26), P(b.x - 8, b.y + 52)], shade, 0.8)
        fillRect(ctx, R(b.x - 7.6, b.y + 45.6, 11, 3), c(0xE0303A))
        fillRect(ctx, R(b.x - 7.6, b.y + 48.6, 11, 3), c(0xFFD23C))
    }

    /// The station at the foot of Leuty Avenue, which has stood on the beach since 1920: white boards, a lookout on the roof.
    private static func station(_ ctx: CGContext, _ b: CGPoint, fx: FX) {
        let wall = c(0xFAFAF4), shade = c(0xC4CCD4), roof = c(0x4E6A62), trim = c(0xC8303A)
        func boards(_ rc: CGRect) {
            fillRect(ctx, rc, wall)
            var y = rc.minY + 2
            while y < rc.maxY { fillRect(ctx, R(rc.minX, y, rc.width, 0.35), shade); y += 2.1 }
            fillRect(ctx, R(rc.maxX - rc.width * 0.1, rc.minY, rc.width * 0.1, rc.height), c(0x6A7A94, 0.26))
        }
        func window(_ rc: CGRect) {
            fillRect(ctx, rc.insetBy(dx: -0.8, dy: -0.8), trim)
            fillRect(ctx, rc, Light.lamp > 0.4 ? RGBA(0xFFE0A0) : c(0x4A6E88))
            fillRect(ctx, R(rc.midX - 0.25, rc.minY, 0.5, rc.height), wall)
            fillRect(ctx, R(rc.minX, rc.midY - 0.25, rc.width, 0.5), wall)
        }
        fillEllipse(ctx, R(b.x - 44, b.y - 7, 96, 9), c(0x8A6434, 0.34))
        for i in 0..<8 { fillRect(ctx, R(b.x - 39 + CGFloat(i) * 11, b.y - 5, 1.8, 7), c(0x7A5A38)) }
        fillRect(ctx, R(b.x - 43, b.y + 1.4, 86, 2), c(0xB8905C))
        boards(R(b.x - 37, b.y + 3, 74, 26))
        for s: CGFloat in [-1, 1] {                                           // the boat doors, and a window beyond each
            fillRect(ctx, R(b.x + s * 12 - 7.5, b.y + 3, 15, 19), trim)
            fillRect(ctx, R(b.x + s * 12 - 6.5, b.y + 3, 13, 18), wall)
            strokeLine(ctx, [P(b.x + s * 12 - 6.5, b.y + 3.4), P(b.x + s * 12 + 6.5, b.y + 20.6)], trim, 0.7)
            strokeLine(ctx, [P(b.x + s * 12 + 6.5, b.y + 3.4), P(b.x + s * 12 - 6.5, b.y + 20.6)], trim, 0.7)
            fillRect(ctx, R(b.x + s * 12 - 0.3, b.y + 3, 0.6, 18), trim)
            window(R(b.x + s * 28 - 3.6, b.y + 11, 7.2, 9))
        }
        fillPoly(ctx, [P(b.x - 42, b.y + 28.6), P(b.x + 42, b.y + 28.6), P(b.x + 22, b.y + 45), P(b.x - 22, b.y + 45)], roof)
        fillPoly(ctx, [P(b.x + 24, b.y + 28.6), P(b.x + 42, b.y + 28.6), P(b.x + 22, b.y + 45), P(b.x + 14, b.y + 45)], RGBA(0x0A1238, 0.2))
        for k in 0..<5 { fillRect(ctx, R(b.x - 39 + CGFloat(k) * 4, b.y + 31.6 + CGFloat(k) * 3, 78 - CGFloat(k) * 8, 0.4), c(0x2E443E, 0.7)) }
        fillRect(ctx, R(b.x - 43, b.y + 27.4, 86, 1.7), wall)
        // the lookout
        boards(R(b.x - 12, b.y + 40, 24, 19))
        for i in 0..<3 { window(R(b.x - 9.6 + CGFloat(i) * 7, b.y + 48, 5, 6.6)) }
        fillRect(ctx, R(b.x - 14.6, b.y + 44.6, 29.2, 1.2), wall)
        for i in 0..<12 { fillRect(ctx, R(b.x - 14.2 + CGFloat(i) * 2.56, b.y + 41, 0.5, 4), wall) }
        fillPoly(ctx, [P(b.x - 16, b.y + 58.6), P(b.x + 16, b.y + 58.6), P(b.x + 2, b.y + 69), P(b.x - 2, b.y + 69)], roof.scaled(1.1))
        fillPoly(ctx, [P(b.x + 5, b.y + 58.6), P(b.x + 16, b.y + 58.6), P(b.x + 2, b.y + 69)], RGBA(0x0A1238, 0.2))
        fillRect(ctx, R(b.x - 16.6, b.y + 57.6, 33.2, 1.4), wall)
        strokeLine(ctx, [P(b.x, b.y + 69), P(b.x, b.y + 90)], c(0xE8ECF0), 0.9)
        fillRect(ctx, R(b.x + 0.5, b.y + 80, 15, 8.4), c(0xFFFFFF))
        fillRect(ctx, R(b.x + 0.5, b.y + 80, 3.9, 8.4), c(0xE0303A))
        fillRect(ctx, R(b.x + 11.6, b.y + 80, 3.9, 8.4), c(0xE0303A))
        fillPoly(ctx, mapleLeaf(P(b.x + 8, b.y + 81.2), 6), c(0xE0303A))
        fillRound(ctx, R(b.x - 22, b.y + 22.6, 44, 4.6), 0.8, trim)
        drawLabel(ctx, "LIFEGUARD STATION", font: fittedFont("GillSans-Bold", "LIFEGUARD STATION", maxWidth: 40, maxSize: 4), center: P(b.x, b.y + 24.9), color: c(0xFFFFFF))
        drawGlow(ctx, at: P(b.x, b.y + 22), radius: 40, color: RGBA(0xFFE2A0), alpha: 0.24)
        fx.string(ctx, [P(b.x - 42, b.y + 27), P(b.x + 42, b.y + 27)], sag: 2.6, spacing: 4.4, span: 21, colors: FX.warmWhite, rad: 0.9)
    }

    // MARK: - What moves

    /// A child running with a kite; the string and the kite are one picture, which swings from the child's hand.
    private static func kite(at p: CGPoint, scale: CGFloat, rng: inout RNG) -> Placed {
        let kid = SummerArt.cached("kitekid", scale) {
            makeBitmap(24, 24, scale: scale, tone: Light.near) { ctx in child(ctx, P(12, 1), 18, skin: skins[3], suit: 0x3AC08A, hair: 0x1A1210, arms: [P(-0.34, 0.5), P(0.34, 1.02)]) }
        }
        let k = imageLayer(kid, origin: P(p.x - 12, p.y - 1))
        QuackPose.loop(k, "transform.translation.y", [0, 1.4, 0], period: 1.5)
        let bmp = SummerArt.cached("kite", scale) {
            makeBitmap(76, 118, scale: scale, tone: Light.near) { ctx in
                ctx.beginPath()
                ctx.move(to: P(6, 1))
                ctx.addQuadCurve(to: P(53, 97), control: P(38, 32))
                ctx.setStrokeColor(c(0xFFFFFF, 0.8).cg)
                ctx.setLineWidth(0.35)
                ctx.strokePath()
                SummerShops.kite(ctx, P(53, 97), 15, 0, tilt: -0.42)
            }
        }
        let l = imageLayer(bmp, origin: .zero)
        l.anchorPoint = CGPoint(x: 6 / 76, y: 1 / 118)
        l.position = P(p.x + 6, p.y + 18)
        QuackPose.loop(l, "transform.rotation.z", [-0.07, 0.05, -0.02, 0.08, -0.07], period: CFTimeInterval(rng.range(8, 11)))
        QuackPose.loop(l, "transform.scale.x", [1, 0.94, 1], period: 3.7)
        return [(1, k), (1, l)]
    }

    /// A herring gull, standing about. Facing right; the hinge is between its feet.
    static func gull(scale: CGFloat) -> QuackArt.Part {
        QuackArt.part(R(-9, -1, 20, 16), scale: scale) { ctx in
            for x: CGFloat in [-0.6, 1.4] { strokeLine(ctx, [P(x, 5), P(x + 0.2, 0.4), P(x + 2, 0.3)], RGBA(0xF09AA0), 0.8) }
            let body = QuackArt.smooth([P(-7.6, 6.4), P(-2, 9), P(2.6, 10.2), P(3.4, 12.8), P(5.6, 14), P(7.6, 13), P(7.4, 10.8), P(6.2, 8), P(3.4, 5), P(-2, 4.2)])
            let wing = QuackArt.smooth([P(-8.4, 6.6), P(-2, 9), P(3, 8.4), P(2.6, 6.4), P(-2, 5.4)])
            let bill = QuackArt.smooth([P(7.4, 12.8), P(10.4, 11.8), P(10, 11), P(7.4, 11.5)])
            QuackArt.outline(ctx, [body, bill], width: 0.45)
            for (p, col) in [(body, RGBA(0xFCFCFA)), (wing, RGBA(0xA4AEBC)), (bill, RGBA(0xF8C02E))] {
                ctx.addPath(p)
                ctx.setFillColor(col.cg)
                ctx.fillPath()
            }
            fillPoly(ctx, [P(-8.4, 6.7), P(-4.6, 7.8), P(-5, 5.9)], RGBA(0x1E2028))
            fillCircle(ctx, P(6, 12.6), 0.42, RGBA(0x101018))
        }
    }

    private static func gulls(_ spots: [CGPoint], scale: CGFloat, rng: inout RNG) -> Placed {
        let bmp = ArtCache.bitmap("summer-gull-\(Int(scale * 100))") { gull(scale: scale).bmp }
        return spots.map { p in
            let l = imageLayer(bmp, origin: .zero)
            l.anchorPoint = CGPoint(x: 9 / 20, y: 1 / 16)
            l.position = p
            let k: CGFloat = rng.chance(0.5) ? -1 : 1
            l.transform = CATransform3DMakeScale(k * 0.85, 0.85, 1)
            QuackPose.loop(l, "transform.rotation.z", [0, 0, -0.75 * k, 0, -0.75 * k, 0, 0, 0], period: CFTimeInterval(rng.range(5, 9)), phase: rng.unit())
            return (1, l)
        }
    }

    /// After dark: a fire, and two people toasting marshmallows.
    private static func campfire(at p: CGPoint, scale: CGFloat) -> Placed {
        let bmp = SummerArt.cached("campers", scale) {
            makeBitmap(74, 30, scale: scale) { ctx in
                for s: CGFloat in [-1, 1] {
                    let x = 37 + s * 22
                    fillRound(ctx, R(x - 9, 1, 18, 4), 1.8, RGBA(0x4A3222))  // a log to sit on
                    fillEllipse(ctx, R(x + (s < 0 ? -9.6 : 6.6), 1, 3.2, 4), RGBA(0x8A6444))
                    let skin = RGBA(s < 0 ? 0xC98E62 : 0xE8BC98), top = RGBA(s < 0 ? 0x7A3A52 : 0x2E5A7A)
                    ctx.setLineCap(.round)
                    strokeLine(ctx, [P(x, 6), P(x - s * 6.4, 6.6), P(x - s * 7.4, 1)], RGBA(0x2A3048), 2.5)
                    fillRound(ctx, R(x - 3.2, 4.6, 6.4, 9), 2.4, top)
                    strokeLine(ctx, [P(x, 11.4), P(x - s * 6.4, 9.6)], top.scaled(1.2), 1.7)
                    strokeLine(ctx, [P(x - s * 6.4, 9.6), P(x - s * 16.6, 11.4)], RGBA(0x8A6A48), 0.5)
                    fillRound(ctx, R(x - s * 16.6 - 1.2, 10.3, 2.4, 2.2), 0.7, RGBA(0xFFF4E4))
                    ctx.setLineCap(.butt)
                    fillCircle(ctx, P(x - s * 0.4, 16.4), 2.7, skin)
                    ctx.saveGState()
                    ctx.clip(to: R(x - 5, 16.6, 10, 6))
                    fillCircle(ctx, P(x, 16.8), 3, RGBA(s < 0 ? 0x1A1210 : 0x6A3A1E))
                    ctx.restoreGState()
                    fillRect(ctx, R(x - s * 2.6 - 0.5, 5, 1, 12), RGBA(0xFFB060, 0.45))   // firelight on the near side of them
                }
                for a: CGFloat in [-0.5, 0.5, 0.1] { strokeLine(ctx, [P(37 - cos(a) * 6, 2 - sin(a) * 2), P(37 + cos(a) * 6, 2 + sin(a) * 2)], RGBA(0x3A2416), 1.9) }
            }
        }
        let flame = ArtCache.bitmap("summer-flame-\(Int(scale * 100))") {
            makeBitmap(12, 18, scale: scale) { ctx in
                for (k, h) in [(CGFloat(1), UInt32(0xFF7A1E)), (0.68, 0xFFB42E), (0.38, 0xFFF0A0)] {
                    ctx.addPath(QuackArt.smooth([P(6 - 4.6 * k, 3), P(6 - 3.4 * k, 7 * k + 2), P(6 - 1 * k, 10 * k + 1), P(6 + 0.4 * k, 16 * k), P(6 + 2.4 * k, 8 * k + 2), P(6 + 4.6 * k, 4), P(6, 1)]))
                    ctx.setFillColor(RGBA(h).cg)
                    ctx.fillPath()
                }
            }
        }
        let glow = ArtCache.bitmap("summer-fireglow") {
            makeBitmap(120, 70, scale: 1.5) { ctx in
                ctx.translateBy(x: 60, y: 24)
                ctx.scaleBy(x: 1, y: 0.62)
                drawGlow(ctx, at: .zero, radius: 58, color: RGBA(0xFF9A3C), alpha: 0.75)
            }
        }
        let g = imageLayer(glow, origin: P(p.x - 60, p.y - 18))
        QuackPose.loop(g, "opacity", [0.7, 1, 0.8, 0.95, 0.66, 0.7], period: 1.3)
        var out: Placed = [(1, g), (1, imageLayer(bmp, origin: P(p.x - 37, p.y - 1)))]
        for i in 0..<2 {
            let l = imageLayer(flame, origin: .zero)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.1)
            l.position = P(p.x + CGFloat(i) * 3 - 1.5, p.y + 1)
            QuackPose.loop(l, "transform.scale.y", i == 0 ? [0.8, 1.1, 0.7, 1, 0.8] : [0.6, 0.5, 0.85, 0.55, 0.6], period: 0.9 + 0.2 * CFTimeInterval(i))
            QuackPose.loop(l, "transform.scale.x", [1, 0.85, 1.05, 1], period: 0.7)
            out.append((1, l))
        }
        return out
    }
}
