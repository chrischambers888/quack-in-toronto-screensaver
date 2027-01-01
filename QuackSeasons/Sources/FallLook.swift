import AppKit
import QuartzCore

/// How far the fall has got, and what colour that makes everything.
///
/// It is not one look but a slow change: green with the first yellow at the beginning of September,
/// every colour at once through October, half bare by Remembrance Day. Whatever needs a leaf asks here.
enum FallLook {

    private static var known: (date: Date, holiday: Holiday?, value: CGFloat)?

    /// 0 on 2 September, 1 on 11 November, and on to about 1.7 at the end of December.
    static var progress: CGFloat {
        let now = Env.now.date
        if let k = known, k.date == now, k.holiday == Env.holiday { return k.value }
        let v = work(now)
        known = (now, Env.holiday, v)
        return v
    }

    private static func work(_ date: Date) -> CGFloat {
        let d = Almanack.calendar.dateComponents([.month, .day], from: date)
        let m = d.month ?? 10, day = d.day ?? 12
        // Somebody looking in on the fall from another time of year gets it at its best.
        if Env.holiday == .halloween && m != 10 { return 0.72 }
        if m < 9 || (m == 9 && day == 1) { return 0.58 }
        if Settings.prefs.season != nil && (m == 12 || (m == 11 && day > 11)) { return 0.58 }
        let before = [9: -2, 10: 28, 11: 59, 12: 89]
        return CGFloat(day + (before[m] ?? 28)) / 70
    }

    /// The month and the day, for things that belong to a date rather than to the season as a whole.
    static var day: (m: Int, d: Int) {
        let d = Almanack.calendar.dateComponents([.month, .day], from: Env.now.date)
        return (d.month ?? 10, d.day ?? 12)
    }

    /// How thickly the leaves lie: 0 none … 1 to the ankles.
    static var fallen: CGFloat { 0.05 + 0.95 * smooth(0.14, 1.0, progress) }
    /// How many are in the air: hardly any at first, most of them in the second half of October.
    static var falling: CGFloat { smooth(0.06, 0.6, progress) * (1 - 0.6 * smooth(1.0, 1.4, progress)) }
    /// How far the leaves in general have turned.
    static var turned: CGFloat { smooth(0.08, 0.55, progress) }
    /// Harvest things (pumpkins, sheaves of corn, garlands of leaves) come out a little way into September.
    static var harvest: Bool { progress > 0.17 }

    // MARK: Light

    /// For things outdoors that stand near a lit window or under a string of lamps: not as dark at night as what is out on the grass.
    static func lamplit(_ c: RGBA) -> RGBA {
        Env.isNight ? c.mix(RGBA(0x0A1434), 0.24).with(c.a) : Light.daylit(c)
    }
    static func lamplit(_ h: UInt32, _ a: CGFloat = 1) -> RGBA { lamplit(RGBA(h, a)) }

    /// For things inside a lit shop window.
    static func inside(_ c: RGBA) -> RGBA { Env.isDay ? Light.daylit(c) : c }
    static func inside(_ h: UInt32, _ a: CGFloat = 1) -> RGBA { inside(RGBA(h, a)) }

    // MARK: Trees

    enum Species: CaseIterable { case sugarMaple, redMaple, norwayMaple, ginkgo, oak, ash }

    private struct Habit {
        var turn: ClosedRange<CGFloat>, drop: ClosedRange<CGFloat>      // when it colours, and when it lets go
        var shade: [RGBA], body: [RGBA], light: [RGBA]
        var leaf: FallArt.Leaf
    }

    private static func habit(_ s: Species) -> Habit {
        switch s {
        case .sugarMaple:
            return Habit(turn: 0.20...0.58, drop: 0.62...1.02, shade: [RGBA(0xA23C12), RGBA(0xB84E14)],
                         body: [RGBA(0xEC6A1C), RGBA(0xF48420), RGBA(0xE24E18), RGBA(0xF69C2C)], light: [RGBA(0xFFC24C), RGBA(0xFFAA38)], leaf: .maple)
        case .redMaple:
            return Habit(turn: 0.06...0.44, drop: 0.58...0.95, shade: [RGBA(0x7C1420), RGBA(0x921C22)],
                         body: [RGBA(0xC82A28), RGBA(0xDA3C2A), RGBA(0xB41E2A)], light: [RGBA(0xF4704A), RGBA(0xEA5238)], leaf: .maple)
        case .norwayMaple:
            return Habit(turn: 0.34...0.62, drop: 0.66...1.0, shade: [RGBA(0xB07E12), RGBA(0xBE8C18)],
                         body: [RGBA(0xF4C22A), RGBA(0xEAB020), RGBA(0xF6CE46)], light: [RGBA(0xFFE886), RGBA(0xFBDC62)], leaf: .maple)
        case .ginkgo:
            return Habit(turn: 0.40...0.64, drop: 0.82...0.98, shade: [RGBA(0xC29A0E), RGBA(0xCEA614)],
                         body: [RGBA(0xFAD61E), RGBA(0xFCE040), RGBA(0xF4CA14)], light: [RGBA(0xFFF488), RGBA(0xFFEC60)], leaf: .ginkgo)
        case .oak:
            return Habit(turn: 0.44...0.80, drop: 1.0...1.6, shade: [RGBA(0x603416), RGBA(0x70401C)],
                         body: [RGBA(0x9C5A28), RGBA(0xB46C2E), RGBA(0x8C4A24), RGBA(0xAC5426)], light: [RGBA(0xD69A50), RGBA(0xC88440)], leaf: .oak)
        case .ash:
            return Habit(turn: 0.02...0.34, drop: 0.50...0.86, shade: [RGBA(0x5E2A3C), RGBA(0x74363C)],
                         body: [RGBA(0x94404A), RGBA(0xB05E3C), RGBA(0xC88E38)], light: [RGBA(0xE8B860), RGBA(0xD89A4C)], leaf: .oval)
        }
    }

    /// Green to yellow to its own colour, so that a tree half way there is not mud.
    private static func turning(_ green: RGBA, _ to: RGBA, _ k: CGFloat) -> RGBA {
        let gold = RGBA(0xDCC83A)
        return k < 0.5 ? green.mix(gold.mix(to, 0.15), k * 2) : gold.mix(to, 0.15).mix(to, k * 2 - 1)
    }

    /// Leaf by leaf: while a tree is turning some of it has gone and some of it has not.
    private static func blend(_ green: [RGBA], _ to: [RGBA], _ t: CGFloat) -> [RGBA] {
        (0..<8).map { i in
            let at = (CGFloat(i) + 0.5) / 8
            return turning(green[i % green.count], to[(i * 3 + 1) % to.count], smooth(at - 0.2, at + 0.2, t * 1.4 - 0.2))
        }
    }

    /// The leaves of one tree. `ahead` is how much sooner (or later) than its neighbours it is about it.
    static func foliage(_ s: Species, ahead: CGFloat = 0) -> StreetArt.Foliage {
        let h = habit(s), p = progress + ahead, g = StreetArt.Foliage.summer
        let t = max(0.13, smooth(h.turn.lowerBound, h.turn.upperBound, p))
        var f = StreetArt.Foliage(shade: blend(g.shade, h.shade, t), body: blend(g.body, h.body, t), light: blend(g.light, h.light, t))
        f.density = 1 - 0.94 * smooth(h.drop.lowerBound, h.drop.upperBound + 0.12, p)
        f.trunk = s == .oak ? RGBA(0x2C211C) : RGBA(0x33261F)
        return f
    }

    /// How a tree of its kind grows: how wide its branches spread, and how long they get from one fork to the next.
    static func growth(_ s: Species) -> (spread: ClosedRange<CGFloat>, reach: ClosedRange<CGFloat>, upright: CGFloat) {
        switch s {
        case .ginkgo: return (0.18...0.50, 0.72...0.86, 0.16)
        case .oak: return (0.34...0.72, 0.70...0.82, 0.05)
        case .ash: return (0.24...0.56, 0.72...0.84, 0.13)
        default: return (0.28...0.62, 0.70...0.83, 0.10)
        }
    }

    /// What is lying under it.
    static func carpet(_ s: Species) -> (colors: [RGBA], leaf: FallArt.Leaf) {
        let h = habit(s)
        return (h.body + h.light, h.leaf)
    }

    private static var lastSpecies = Species.oak
    /// Never the same as the tree before, so that there are always different colours side by side.
    static func species(_ r: inout RNG) -> Species {
        let bag: [Species] = [.sugarMaple, .sugarMaple, .sugarMaple, .redMaple, .redMaple, .norwayMaple, .norwayMaple, .ginkgo, .ginkgo, .oak, .ash]
        var s = r.pick(bag)
        if s == lastSpecies { s = s == .sugarMaple ? .ginkgo : .sugarMaple }
        lastSpecies = s
        return s
    }

    // MARK: Loose leaves

    /// A colour for a loose leaf. `h` and `k` are two numbers from 0 to 1 to choose it by. Daylight colours, not yet re-lit.
    static func loose(_ h: CGFloat, _ k: CGFloat) -> RGBA {
        let p = progress
        let bright: [RGBA] = [RGBA(0xF08422), RGBA(0xE25A1C), RGBA(0xF4B92E), RGBA(0xC92E28), RGBA(0xFAD43A), RGBA(0xB8202A), RGBA(0xF6A02C), RGBA(0xD8882C)]
        let brown: [RGBA] = [RGBA(0xA8682E), RGBA(0x8E4E24), RGBA(0xC08A44), RGBA(0x9A5A2C)]
        let early: [RGBA] = [RGBA(0xC8BE3A), RGBA(0xE0C43C), RGBA(0x98A83C), RGBA(0xD8942E)]
        let i = { (n: Int) in min(n - 1, Int(h * CGFloat(n))) }
        if k > smooth(0.05, 0.42, p) { return early[i(early.count)] }
        if k < 0.12 + 0.34 * smooth(0.6, 1.1, p) { return brown[i(brown.count)] }
        return bright[i(bright.count)]
    }

    static func looseLeaf(_ h: CGFloat) -> FallArt.Leaf { h < 0.52 ? .maple : (h < 0.72 ? .oak : (h < 0.84 ? .ginkgo : .oval)) }

    /// Grass: green in September, straw-coloured by November.
    static func grass(_ green: RGBA, _ straw: RGBA) -> RGBA { green.mix(straw, 0.10 + 0.62 * smooth(0.16, 1.05, progress)) }
}
