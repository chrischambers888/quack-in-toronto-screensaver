import AppKit
import QuartzCore

/// The grass, and everything growing in it.
enum SpringGround {

    /// From the straw of early April to the green of June. These are night colours, like the rest of the ground.
    static func look(lawn: Bool) -> Dressing.Ground {
        let t = SpringTime.grass
        func m(_ a: UInt32, _ b: UInt32) -> RGBA { RGBA(a).mix(RGBA(b), t) }
        return lawn ? Dressing.Ground(rim: m(0x9A9458, 0x8CC468), top: m(0x6E7046, 0x5E9A4A), upper: m(0x5E6440, 0x4C8640), middle: m(0x4E5838, 0x3C7038), bottom: m(0x3E4A30, 0x2E5A32))
                    : Dressing.Ground(rim: m(0x8A8450, 0x72A854), top: m(0x646A42, 0x528E44), upper: m(0x4C5636, 0x3A7034), middle: m(0x34402C, 0x28502C), bottom: m(0x1E2A22, 0x16321F))
    }

    /// What comes up in a drift of its own accord.
    private static var wild: [SpringFlora.Kind] {
        let d = SpringTime.day
        var k: [SpringFlora.Kind] = []
        if d < 26 { k += [.crocus, .crocus] }
        if d > 3 && d < 46 { k += [.daffodil, .daffodil] }
        if d > 21 && d < 62 { k += [.tulip, .tulip, .tulip] }
        if d > 18 && d < 50 { k += [.muscari] }
        if d > 52 { k += [.daisy, .lupin, .allium] }
        if d > 66 { k += [.daisy, .poppies] }
        return k
    }

    /// How tall each grows on the bank in front.
    private static func height(_ k: SpringFlora.Kind) -> CGFloat {
        switch k {
        case .crocus: return 7
        case .muscari: return 7.5
        case .daisy: return 9
        case .dandelion, .clock: return 7
        case .trillium: return 8
        case .lupin: return 17
        case .allium: return 19
        case .daffodil: return 13
        default: return 14
        }
    }

    static func litter(_ ctx: CGContext, width: CGFloat, absX: CGFloat, seed: UInt64, park: Bool, surface: (CGFloat) -> CGFloat) {
        let tile = Int((absX / 10).rounded())
        var r = RNG(seed &+ UInt64(bitPattern: Int64(tile)) &* 2_654_435_761 &+ (park ? 77 : 0))
        let look = look(lawn: park), d = SpringTime.day
        let depth: CGFloat = park ? 16 : 46, k: CGFloat = park ? 0.6 : 1       // how far down the bank there is anything to see
        let edge: CGFloat = 5

        // longer grass along the top of the bank, and here and there on the face of it
        for i in 0..<Int(width / (park ? 5 : 4.4)) {
            let x = edge + (width - 2 * edge) * hash01(tile &* 131 &+ i, seed &+ 21)
            SpringFlora.tuft(ctx, P(x, surface(x) - 1), (park ? 3 : 4.6) * r.range(0.7, 1.25), look.rim.mix(look.top, r.range(0.2, 0.9)), blades: 4, rng: &r)
        }
        for i in 0..<Int(width / (park ? 12 : 6)) {
            let x = edge + (width - 2 * edge) * hash01(tile &* 177 &+ i, seed &+ 22), down = pow(r.unit(), 0.8)
            SpringFlora.tuft(ctx, P(x, surface(x) - 4 - depth * down), (park ? 2.6 : 5) * lerp(0.8, 1.3, down), look.rim.mix(look.middle, lerp(0.35, 0.8, down)), blades: 3, rng: &r)
        }

        if Env.snowy {                                                      // an April snowfall lies in patches and the flowers come up through it
            let snow = StreetArt.snowTop, hollow = snow.mix(look.middle, 0.35)
            for i in 0..<Int(width / 62) {
                let reach = 24 * k, c = reach + 6 + (width - 2 * reach - 12) * hash01(tile &* 211 &+ i, seed &+ 23), down = r.unit()
                let y = surface(c) - 4 - depth * down
                var lumps: [(CGPoint, CGFloat)] = []
                for _ in 0..<8 { let a = r.range(-1, 1); lumps.append((P(c + a * reach * 0.66, y + r.range(-2.4, 2.4) * k), (1 - abs(a) * 0.6) * reach * r.range(0.26, 0.5))) }
                for (p, q) in lumps { SpringFlora.spot(ctx, P(p.x, p.y - 0.8), q, q * 0.2, 0, hollow.with(0.75)) }
                for (p, q) in lumps { SpringFlora.spot(ctx, p, q * 0.94, q * 0.17, 0, snow.with(0.95)) }
            }
            for i in 0..<Int(width / 3) {                                   // and a dusting over the rest of it
                let x = 4 + (width - 8) * hash01(tile &* 223 &+ i, seed &+ 24), q = r.range(0.5, 1.8) * k
                SpringFlora.spot(ctx, P(x, surface(x) - 2 - depth * r.unit()), q, q * 0.4, 0, snow.with(0.7))
            }
        }

        // where each thing grows: (x, how far down the bank, what). Far ones are drawn first.
        var plants: [(x: CGFloat, down: CGFloat, kind: SpringFlora.Kind, h: CGFloat, pick: UInt64)] = []
        func put(_ x: CGFloat, _ down: CGFloat, _ kind: SpringFlora.Kind, _ h: CGFloat, _ pick: UInt64) {
            guard x > edge + h * 0.3 && x < width - edge - h * 0.3 else { return }
            plants.append((x, down, kind, h, pick))
        }
        let kinds = wild
        if !kinds.isEmpty {
            for i in 0..<(park ? 2 : 3) where hash01(tile &* 7 &+ i, seed &+ 31) < 0.8 {
                let kind = r.pick(kinds), c = P(width * r.range(0.14, 0.86), r.range(0.1, 0.75)), spread = r.range(16, 40) * (park ? 0.6 : 1)
                let pick = r.next(), many = Int(r.range(18, 40) * (kind == .lupin || kind == .allium ? 0.5 : (kind == .crocus || kind == .muscari ? 1.3 : 1)) * (park ? 0.7 : 1))
                for _ in 0..<many { put(c.x + r.gauss() * spread, max(0, min(1, c.y + r.gauss() * 0.2)), kind, height(kind) * k * r.range(0.8, 1.15), pick) }
            }
        }
        if d > 26 {                                                         // nobody in Toronto has ever got rid of the dandelions
            for i in 0..<Int(width / (park ? 22 : 17)) {
                let clock = d > 46 && hash01(tile &* 19 &+ i, seed &+ 41) < smooth(46, 72, d) * 0.6
                put(width * r.unit(), r.unit(), d > 74 ? .daisy : (clock ? .clock : .dandelion), height(.dandelion) * k * r.range(0.6, 1), 0)
            }
        }
        if park && d > 22 && d < 56 {                                       // trilliums, under the trees
            for _ in 0..<7 { put(width * r.unit(), r.unit() * 0.6, .trillium, height(.trillium) * 0.72 * r.range(0.8, 1.2), 0) }
        }
        plants.sort { $0.down < $1.down }
        for p in plants {
            var own = RNG(p.pick == 0 ? r.next() : p.pick)
            if p.pick != 0 && r.chance(0.16) { own = r }                     // a drift is mostly all one colour, with a few strays
            let size = p.h * lerp(0.84, park ? 1.1 : 1.4, p.down)
            SpringFlora.flower(ctx, p.kind, P(p.x, surface(p.x) - 2 - depth * p.down), size, k: lerp(1, 0.86, p.down), lean: r.range(-0.12, 0.12), rng: &own)
            _ = r.next()
        }

        let fallen = SpringTime.petals
        if fallen > 0.05 {
            let tints = [0xF6B2CC, 0xFBD4E2, 0xFFF0F5, 0xEE9CBE].map { Light.daylit(UInt32($0)) }
            for _ in 0..<Int(width * (park ? 0.5 : 0.55) * fallen) {
                let x = edge + (width - 2 * edge) * r.unit(), down = pow(r.unit(), 1.5)
                SpringFlora.spot(ctx, P(x, surface(x) - 1 - depth * down), r.range(0.7, 1.3) * lerp(0.7, 1.15, down) * lerp(k, 1, 0.5), r.range(0.35, 0.6) * lerp(0.7, 1.15, down) * lerp(k, 1, 0.5), r.range(-0.6, 0.6),
                                 r.pick(tints).with(r.range(0.55, 0.95)))
            }
        }
    }
}
