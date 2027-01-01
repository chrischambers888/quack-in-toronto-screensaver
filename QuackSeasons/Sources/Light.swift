import AppKit
import QuartzCore

/// How a finished bitmap is re-lit for the time of day. All the art is drawn in its night
/// colours; by day every layer of depth is lifted toward daylight by its own amount, more the
/// further off it is, as real air does.
struct Tone {
    var gain: (CGFloat, CGFloat, CGFloat) = (1, 1, 1)
    var lift: (CGFloat, CGFloat, CGFloat) = (0, 0, 0)     // added, in proportion to alpha
    var saturation: CGFloat = 1
    var identity = false

    static let none = Tone(identity: true)

    /// A single colour, treated the same way as a bitmap would be.
    func apply(_ c: RGBA) -> RGBA {
        if identity { return c }
        let l = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
        func f(_ v: CGFloat, _ g: CGFloat, _ o: CGFloat) -> CGFloat { max(0, min(1, (l + (v - l) * saturation) * g + o)) }
        return RGBA(r: f(c.r, gain.0, lift.0), g: f(c.g, gain.1, lift.1), b: f(c.b, gain.2, lift.2), a: c.a)
    }

    func apply(to ctx: CGContext, width: Int, height: Int) {
        guard !identity, let raw = ctx.data else { return }
        let bpr = ctx.bytesPerRow
        let s = Float(saturation)
        let gr = Float(gain.0), gg = Float(gain.1), gb = Float(gain.2)
        let or = Float(lift.0), og = Float(lift.1), ob = Float(lift.2)
        for j in 0..<height {
            let row = raw.advanced(by: j * bpr).assumingMemoryBound(to: UInt8.self)
            for i in 0..<width {
                let p = row + i * 4                         // premultiplied B G R A
                let ab = p[3]
                if ab == 0 { continue }
                let a = Float(ab), b = Float(p[0]), g = Float(p[1]), r = Float(p[2])
                let l = 0.2126 * r + 0.7152 * g + 0.0722 * b
                let nr = (l + (r - l) * s) * gr + or * a
                let ng = (l + (g - l) * s) * gg + og * a
                let nb = (l + (b - l) * s) * gb + ob * a
                p[0] = UInt8(max(0, min(a, nb)))
                p[1] = UInt8(max(0, min(a, ng)))
                p[2] = UInt8(max(0, min(a, nr)))
            }
        }
    }
}

/// The light at this moment: set from the conditions, read by everything that draws.
enum Light {
    /// Strength of every glow that comes from a lamp, a window or a sign: 1 at night, almost nothing at noon.
    private(set) static var lamp: CGFloat = 1
    /// Strength of strings of bulbs, which still show a little by day.
    private(set) static var bulbs: CGFloat = 1
    /// Proportion of the usual number of windows that are lit.
    private(set) static var lit: CGFloat = 1

    /// One tone for each depth. Near things are the street and the shops.
    private(set) static var near = Tone.none
    private(set) static var mid = Tone.none
    private(set) static var skyline = Tone.none
    private(set) static var far = Tone.none

    /// For Quack and anybody else on the street: they are drawn in their true colours already, and only dimmed or warmed a little.
    private(set) static var figure = Tone.none

    /// Turns the colour a thing has on a sunny day into the one to draw it with, in a bitmap that is going to be
    /// given the `near` tone: it comes out as given on a sunny day, and properly dim after dark. Use it for leaves, petals, paint…
    static func daylit(_ c: RGBA) -> RGBA {
        switch Env.daypart {
        case .night: return c.mix(RGBA(0x0A1434), 0.5).with(c.a)
        case .dawn, .dusk: return c.mix(RGBA(0x2A2444), 0.3).with(c.a)
        case .day:
            func f(_ v: CGFloat, _ g: CGFloat, _ o: CGFloat) -> CGFloat { max(0, min(1, (v - o) / g)) }
            return RGBA(r: f(c.r, 1.34, 0.055), g: f(c.g, 1.30, 0.06), b: f(c.b, 1.20, 0.06), a: c.a)
        }
    }
    static func daylit(_ c: UInt32, _ a: CGFloat = 1) -> RGBA { daylit(RGBA(c, a)) }

    /// The sky by height (0 the bottom of the screen, 1 the top), and the air between the layers.
    private(set) static var sky: [(CGFloat, RGBA)] = SkyArt.nightStops
    private(set) static var haze = RGBA(0x3C5796)
    private(set) static var hazeNear = RGBA(0x33497F)
    private(set) static var hazeAmount: CGFloat = 1
    private(set) static var cloudTop = RGBA(0x3F4E88)
    private(set) static var cloudUnder = RGBA(0x8E7CA8)
    /// What the city does to the horizon: how much warm glow is added there.
    private(set) static var horizonGlow: CGFloat = 1

    /// For lettering laid over the sky.
    private(set) static var caption = RGBA(0xFFFFFF)
    private(set) static var captionShade = RGBA(0x030614)
    /// How much of the city the shade behind the words hides.
    static var captionBacking: CGFloat { Env.isNight ? 0.64 : (Env.isDay ? 0.54 : 0.6) }

    /// 0 under a bright sky … 1 under a leaden one.
    private(set) static var gloom: CGFloat = 0

    // What a clear day does to each depth. (`Daylit` works backwards from these to paint things the colour they should end up.)
    static let sunNear = Tone(gain: (1.34, 1.30, 1.20), lift: (0.055, 0.06, 0.06), saturation: 1.02)
    static let sunMid = Tone(gain: (1.5, 1.5, 1.3), lift: (0.27, 0.30, 0.31), saturation: 0.72)
    static let sunSkyline = Tone(gain: (1.36, 1.36, 1.18), lift: (0.31, 0.36, 0.39), saturation: 0.82)
    static let sunFar = Tone(gain: (1.0, 1.05, 1.0), lift: (0.44, 0.52, 0.56), saturation: 0.6)

    static func update(_ c: Conditions) {
        let w = c.weather
        let gloom = w.fog ? 0.75 : max(0, (w.cloud - 0.4) / 0.6) * (w.precip == .none ? 0.75 : 1)
        self.gloom = gloom
        switch c.daypart {
        case .night:
            lamp = 1; bulbs = 1; lit = 1
            near = .none; mid = .none; skyline = .none; far = .none; figure = .none
            let grey = RGBA(0x2B3350)
            sky = SkyArt.nightStops.map { ($0.0, $0.1.mix(grey.mix($0.1, 0.35).scaled(1.25 - 0.5 * $0.0), 0.62 * gloom)) }
            haze = RGBA(0x3C5796).mix(RGBA(0x4A5878), 0.6 * gloom)
            hazeNear = RGBA(0x33497F).mix(RGBA(0x424E6E), 0.6 * gloom)
            cloudTop = RGBA(0x3F4E88).mix(RGBA(0x4C5676), gloom)
            cloudUnder = RGBA(0x8E7CA8)
            if w.sky == .overcast {                                     // the lid throws the city's own light back down at it
                let k: CGFloat = w.thunder ? 0.5 : 0.8
                sky = sky.map { ($0.0, $0.1.mix(RGBA(0x6C6288).mix(RGBA(0x262C4A), smooth(0.45, 1, $0.0)), 0.6 * k)) }
                haze = haze.mix(RGBA(0x5E5880), 0.55 * k)
                hazeNear = hazeNear.mix(RGBA(0x524E74), 0.45 * k)
            }
            if w.fog {
                haze = RGBA(0x5A5C7C); hazeNear = RGBA(0x565A7A)
                sky = [(0, RGBA(0x6E688C)), (0.4, RGBA(0x5C5C80)), (0.7, RGBA(0x444A6C)), (1, RGBA(0x2A304E))]
            }
            horizonGlow = 1
            caption = RGBA(0xF6F2E6); captionShade = RGBA(0x030614)
        case .day:
            lamp = 0.10 + 0.16 * gloom; bulbs = 0.5; lit = 0.10 + 0.34 * gloom
            let k = 1 - 0.3 * gloom
            func dulled(_ t: Tone, _ grey: CGFloat) -> Tone {
                Tone(gain: (t.gain.0 * k, t.gain.1 * k, t.gain.2 * k), lift: t.lift, saturation: t.saturation - grey * gloom)
            }
            near = dulled(sunNear, 0.2); mid = dulled(sunMid, 0.25); skyline = dulled(sunSkyline, 0.3); far = dulled(sunFar, 0.2)
            figure = Tone(gain: (1.06 * k, 1.05 * k, 1.0 * k), lift: (0.012, 0.012, 0.01), saturation: 1.02 - 0.15 * gloom)
            let clear: [(CGFloat, RGBA)] = [(0, RGBA(0xDCEBF4)), (0.3, RGBA(0xC2DEF2)), (0.5, RGBA(0x9CCAEE)), (0.72, RGBA(0x68AAE4)), (1, RGBA(0x2F78C8))]
            let dull: [(CGFloat, RGBA)] = [(0, RGBA(0xC4CCD3)), (0.3, RGBA(0xB6C0C9)), (0.5, RGBA(0xA6B1BC)), (0.72, RGBA(0x929EAB)), (1, RGBA(0x7A8796))]
            sky = zip(clear, dull).map { ($0.0, $0.1.mix($1.1, gloom)) }
            if w.thunder { sky = sky.map { ($0.0, $0.1.mix(RGBA(0x59636F), 0.4 * smooth(0.3, 0.9, $0.0))) } }
            if w.fog { sky = [(0, RGBA(0xBCC5CC)), (0.5, RGBA(0xABB6C0)), (0.72, RGBA(0x93A0AD)), (1, RGBA(0x7A8897))] }
            haze = RGBA(0xBFD9EE).mix(RGBA(0xB4BEC8), gloom)
            hazeNear = RGBA(0xCFE0EE).mix(RGBA(0xB8C0C8), gloom)
            cloudTop = RGBA(0xFFFFFF).mix(RGBA(0xB9C2CB), gloom)
            cloudUnder = RGBA(0xC9D6E6).mix(RGBA(0x8E98A4), gloom)
            horizonGlow = 0
            caption = RGBA(0xFFFFFF); captionShade = RGBA(0x0A2A58).mix(RGBA(0x2C3846), gloom)
        case .dawn, .dusk:
            let dawn = c.daypart == .dawn
            lamp = dawn ? 0.55 : 0.75; bulbs = 0.95; lit = dawn ? 0.55 : 0.85
            let k = 1 - 0.22 * gloom
            near = Tone(gain: (1.20 * k, 1.10 * k, 1.05 * k), lift: (0.03, 0.02, 0.03), saturation: 1 - 0.15 * gloom)
            figure = Tone(gain: (1.06 * k, 0.98 * k, 0.96 * k), lift: (0.01, 0, 0), saturation: 1)
            mid = Tone(gain: (1.35 * k, 1.2 * k, 1.1 * k), lift: (0.14, 0.10, 0.12), saturation: 0.85 - 0.25 * gloom)
            skyline = Tone(gain: (1.3 * k, 1.15 * k, 1.0 * k), lift: (0.20, 0.14, 0.16), saturation: 0.88 - 0.25 * gloom)
            far = Tone(gain: (1.05 * k, 1.0 * k, 0.95 * k), lift: (0.34, 0.24, 0.26), saturation: 0.72 - 0.2 * gloom)
            let clear: [(CGFloat, RGBA)] = dawn
                ? [(0, RGBA(0xFFD9B8)), (0.3, RGBA(0xFBC3B4)), (0.5, RGBA(0xE0AEC6)), (0.72, RGBA(0x93A0D2)), (1, RGBA(0x4A6CB0))]
                : [(0, RGBA(0xFFC27A)), (0.3, RGBA(0xFF9E6C)), (0.5, RGBA(0xE0788A)), (0.72, RGBA(0x845A9C)), (1, RGBA(0x2E346E))]
            let dull: [(CGFloat, RGBA)] = [(0, RGBA(0xB49C9E)), (0.3, RGBA(0x9C8C98)), (0.5, RGBA(0x80788C)), (0.72, RGBA(0x605F78)), (1, RGBA(0x42455E))]
            sky = zip(clear, dull).map { ($0.0, $0.1.mix($1.1, gloom)) }
            if w.fog {
                sky = dawn ? [(0, RGBA(0xD8BCBA)), (0.5, RGBA(0xBCA8B4)), (0.72, RGBA(0x948CA6)), (1, RGBA(0x6A6E8E))]
                           : [(0, RGBA(0xC09490)), (0.5, RGBA(0x9C7E8E)), (0.72, RGBA(0x706484)), (1, RGBA(0x484868))]
            }
            haze = (dawn ? RGBA(0xE8B8B8) : RGBA(0xE0907E)).mix(RGBA(0x948A98), gloom)
            hazeNear = (dawn ? RGBA(0xD8B4BC) : RGBA(0xB8788A)).mix(RGBA(0x88808E), gloom)
            cloudTop = (dawn ? RGBA(0xF4C8CC) : RGBA(0xB87A94)).mix(RGBA(0x726E80), gloom)
            cloudUnder = (dawn ? RGBA(0xFFE0B8) : RGBA(0xFFB070)).mix(RGBA(0x8C8490), gloom)
            horizonGlow = 0.35
            caption = RGBA(0xFFFAF0); captionShade = RGBA(0x24183E)
        }
        hazeAmount = w.fog ? 2.0 : 1 + 0.35 * gloom + (w.precip == .none ? 0 : 0.25 + (w.precip == .snow ? 1.9 : 0.8) * max(0, w.intensity - 0.55))
    }
}
