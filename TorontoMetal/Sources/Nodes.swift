import AppKit
import QuartzCore
import Metal

// The art code describes every picture as a small tree of Core Animation layers: a bitmap,
// plus separate little layers for the lights that blink. Here those trees are never shown.
// They are read once, as a description, and flattened into plain sprites the GPU can draw in
// batches. That is what lets all of the existing drawing code be reused unchanged.

struct Affine {
    var a = 1.0, b = 0.0, c = 0.0, d = 1.0, tx = 0.0, ty = 0.0
    static let identity = Affine()

    /// The transform that applies `o` first and then `self`.
    func after(_ o: Affine) -> Affine {
        Affine(a: a * o.a + c * o.b, b: b * o.a + d * o.b,
               c: a * o.c + c * o.d, d: b * o.c + d * o.d,
               tx: a * o.tx + c * o.ty + tx, ty: b * o.tx + d * o.ty + ty)
    }
    static func translate(_ x: Double, _ y: Double) -> Affine { Affine(tx: x, ty: y) }
    static func scale(_ x: Double, _ y: Double) -> Affine { Affine(a: x, d: y) }
}

/// A looping change of opacity, lifted from the Core Animation animation the art attached.
struct OpacityAnim {
    var duration = 1.0
    var timeOffset = 0.0
    var autoreverses = false
    var discrete = false
    var from: Float = 0, to: Float = 1
    var ease: SIMD4<Float>? = nil               // cubic Bézier control points; nil is linear
    var values: [Float] = [], keyTimes: [Float] = []

    func value(at t: Double) -> Float {
        if values.isEmpty {
            let cycle = autoreverses ? duration * 2 : duration
            var p = Float((t + timeOffset).truncatingRemainder(dividingBy: cycle) / duration)
            if p > 1 { p = 2 - p }
            if let e = ease { p = OpacityAnim.bezier(p, e) }
            return from + (to - from) * p
        }
        let p = Float((t + timeOffset).truncatingRemainder(dividingBy: duration) / duration)
        let n = min(values.count, keyTimes.count)
        if n < 2 || p <= keyTimes[0] { return values[0] }
        for i in 1..<n where p <= keyTimes[i] {
            if discrete { return values[i - 1] }
            let span = keyTimes[i] - keyTimes[i - 1]
            let f = span > 0 ? (p - keyTimes[i - 1]) / span : 1
            return values[i - 1] + (values[i] - values[i - 1]) * f
        }
        return values[n - 1]
    }

    private static func bezier(_ x: Float, _ c: SIMD4<Float>) -> Float {
        let cx = 3 * c.x, bx = 3 * (c.z - c.x) - cx, ax = 1 - cx - bx
        let cy = 3 * c.y, by = 3 * (c.w - c.y) - cy, ay = 1 - cy - by
        var t = x
        for _ in 0..<5 {
            let err = ((ax * t + bx) * t + cx) * t - x
            let slope = (3 * ax * t + 2 * bx) * t + cx
            if abs(slope) < 1e-6 { break }
            t -= err / slope
        }
        return ((ay * t + by) * t + cy) * t
    }

    init?(_ animation: CAAnimation) {
        guard let p = animation as? CAPropertyAnimation, p.keyPath == "opacity", p.duration > 0 else { return nil }
        duration = p.duration
        timeOffset = p.timeOffset
        autoreverses = p.autoreverses
        if let k = p as? CAKeyframeAnimation {
            values = (k.values as? [NSNumber] ?? []).map { $0.floatValue }
            guard values.count >= 2 else { return nil }
            keyTimes = k.keyTimes?.map { $0.floatValue } ?? (0..<values.count).map { Float($0) / Float(values.count - 1) }
            discrete = k.calculationMode == .discrete
        } else if let b = p as? CABasicAnimation {
            from = (b.fromValue as? NSNumber)?.floatValue ?? 0
            to = (b.toValue as? NSNumber)?.floatValue ?? 1
            if let f = b.timingFunction {
                var p1: [Float] = [0, 0], p2: [Float] = [1, 1]
                f.getControlPoint(at: 1, values: &p1)
                f.getControlPoint(at: 2, values: &p2)
                if !(p1[0] == p1[1] && p2[0] == p2[1]) { ease = SIMD4(p1[0], p1[1], p2[0], p2[1]) }
            }
        } else {
            return nil
        }
    }
}

/// One textured quad. Positions are in the strip's units, measured from the item's own origin,
/// so the numbers stay small however far the street has scrolled.
struct Sprite {
    var m: SIMD4<Float>                 // a b c d
    var t: SIMD2<Float>                 // tx ty
    var color: SIMD4<Float>             // premultiplied tint, including any fixed opacity
    var texUID: Int32
    var texIndex: Int32
    var anim0: Int32 = -1, anim1: Int32 = -1
}

/// One piece of scenery: a building, a market stall, a tile of snowbank.
final class MItem {
    let x0: Double                      // where its origin sits along the strip
    let maxX: Double                    // right-most extent, for discarding it once it has gone by
    var planes: [[Sprite]]
    var anims: [OpacityAnim] = []
    var animValues: [Float] = []
    var textures: [Tex] = []
    var minRel: Float = .greatestFiniteMagnitude, maxRel: Float = -.greatestFiniteMagnitude
    var stamp = -1
    var spriteCount = 0

    init(x0: Double, maxX: Double, planeCount: Int) {
        self.x0 = x0
        self.maxX = maxX
        planes = Array(repeating: [], count: max(1, planeCount))
    }

    /// Works out this frame's value of every light on the item, once.
    @inline(__always) func prepare(_ t: Double, stamp s: Int) {
        guard stamp != s else { return }
        stamp = s
        for i in anims.indices { animValues[i] = anims[i].value(at: t) }
    }
}

final class LayerConverter {
    let store: TextureStore
    private(set) var ignoredAnimations = 0

    init(store: TextureStore) { self.store = store }

    func item(from layers: [(plane: Int, layer: CALayer)], planeCount: Int, x0: Double, maxX: Double) -> MItem {
        let item = MItem(x0: x0, maxX: maxX, planeCount: planeCount)
        var seen: [ObjectIdentifier: Int32] = [:]
        for (plane, layer) in layers {
            walk(layer, parent: .translate(-x0, 0), opacity: 1, chain: [], item: item, plane: min(max(0, plane), item.planes.count - 1), seen: &seen)
        }
        item.animValues = Array(repeating: 1, count: item.anims.count)
        item.spriteCount = item.planes.reduce(0) { $0 + $1.count }
        return item
    }

    private func index(of tex: Tex, in item: MItem, key: ObjectIdentifier, seen: inout [ObjectIdentifier: Int32]) -> Int32 {
        if let i = seen[key] { return i }
        let i = Int32(item.textures.count)
        item.textures.append(tex)
        seen[key] = i
        return i
    }

    private func walk(_ l: CALayer, parent: Affine, opacity: Float, chain: [Int32], item: MItem, plane: Int, seen: inout [ObjectIdentifier: Int32]) {
        if l.isHidden { return }
        let b = l.bounds, a = l.anchorPoint
        var local = Affine.translate(Double(l.position.x), Double(l.position.y))
        if !CATransform3DIsIdentity(l.transform) {
            let m = l.transform
            local = local.after(Affine(a: Double(m.m11), b: Double(m.m12), c: Double(m.m21), d: Double(m.m22), tx: Double(m.m41), ty: Double(m.m42)))
        }
        local = local.after(.translate(-Double(b.origin.x + a.x * b.width), -Double(b.origin.y + a.y * b.height)))
        let world = parent.after(local)

        var chain = chain
        var alpha = opacity
        var animated = false
        for key in l.animationKeys() ?? [] {
            guard let anim = l.animation(forKey: key) else { continue }
            if let o = OpacityAnim(anim) {
                chain.append(Int32(item.anims.count))
                item.anims.append(o)
                animated = true
            } else {
                ignoredAnimations += 1
            }
        }
        if !animated { alpha *= l.opacity }                 // an animation replaces the layer's own value
        if alpha <= 0.001 && !animated { return }

        func emit(_ tex: Tex, key: ObjectIdentifier, tint: SIMD4<Float>) {
            let q = world.after(.translate(Double(b.origin.x), Double(b.origin.y))).after(.scale(Double(b.width), Double(b.height)))
            var s = Sprite(m: SIMD4(Float(q.a), Float(q.b), Float(q.c), Float(q.d)), t: SIMD2(Float(q.tx), Float(q.ty)),
                           color: tint * alpha, texUID: tex.uid, texIndex: index(of: tex, in: item, key: key, seen: &seen))
            if chain.count > 0 { s.anim0 = chain[0] }
            if chain.count > 1 { s.anim1 = chain[1] }
            for (cx, cy) in [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)] {
                let x = Float(q.a * cx + q.c * cy + q.tx)
                item.minRel = min(item.minRel, x)
                item.maxRel = max(item.maxRel, x)
            }
            item.planes[plane].append(s)
        }

        if b.width > 0, b.height > 0 {
            if let g = l as? CAGradientLayer, let colors = g.colors as? [CGColor], colors.count > 1 {
                let locs = g.locations?.map { CGFloat($0.doubleValue) } ?? (0..<colors.count).map { CGFloat($0) / CGFloat(colors.count - 1) }
                if let tex = store.gradient(colors: colors, locations: locs) { emit(tex, key: ObjectIdentifier(tex), tint: SIMD4(1, 1, 1, 1)) }
            } else if let bg = l.backgroundColor, let c = bg.converted(to: sRGBSpace, intent: .defaultIntent, options: nil)?.components, c.count >= 4, c[3] > 0 {
                let round = l.cornerRadius >= min(b.width, b.height) * 0.45
                let tex = round ? store.disc : store.white
                emit(tex, key: ObjectIdentifier(tex), tint: SIMD4(Float(c[0] * c[3]), Float(c[1] * c[3]), Float(c[2] * c[3]), Float(c[3])))
            }
            if let contents = l.contents, CFGetTypeID(contents as CFTypeRef) == CGImage.typeID {
                let image = contents as! CGImage
                let key = ObjectIdentifier(image)
                if let i = seen[key] {
                    emit(item.textures[Int(i)], key: key, tint: SIMD4(1, 1, 1, 1))
                } else if let tex = store.texture(for: image) {
                    emit(tex, key: key, tint: SIMD4(1, 1, 1, 1))
                }
            }
        }
        for child in l.sublayers ?? [] {
            walk(child, parent: world, opacity: alpha, chain: chain, item: item, plane: plane, seen: &seen)
        }
    }
}
