import AppKit
import QuartzCore
import CoreText

/// How one parallax layer of buildings looks and moves.
struct DepthStyle {
    var detail: Int                         // 0 distant, 1 middle distance, 2 nearest
    var baseY: CGFloat
    var speed: CGFloat                      // design units per second
    var wall: RGBA
    var haze: RGBA
    var lightMix: CGFloat                   // how far window light is pulled toward the haze colour
    var lightGain: CGFloat
    var tops: ClosedRange<CGFloat>          // rooftop height on screen (0…1000)
    var tallTops: ClosedRange<CGFloat>
    var tallChance: CGFloat
    var widths: ClosedRange<CGFloat>
    var gaps: ClosedRange<CGFloat>
    var plazaChance: CGFloat
    var plaza: ClosedRange<CGFloat>
    var winW: ClosedRange<CGFloat>
    var winH: ClosedRange<CGFloat>
    var gapX: ClosedRange<CGFloat>
    var gapY: ClosedRange<CGFloat>
    var lit: ClosedRange<CGFloat>
    var snow: RGBA
    var snowThick: CGFloat

    static let haze = RGBA(0x3C5796)

    /// The most distant towers: a hazy wall of condos behind the skyline.
    static let far = DepthStyle(
        detail: 0, baseY: Layout.skyBase, speed: 3.0, wall: RGBA(0x25376F), haze: haze, lightMix: 0.5, lightGain: 0.5,
        tops: 380...540, tallTops: 560...650, tallChance: 0.10, widths: 40...92, gaps: -26...6,
        plazaChance: 0, plaza: 0...0, winW: 1.6...2.2, winH: 2.0...2.8, gapX: 2.6...3.6, gapY: 3.0...4.2,
        lit: 0.04...0.13, snow: RGBA(0x6F86C2), snowThick: 1.7)

    /// Condo towers standing in among the skyline landmarks.
    static let skyTall = DepthStyle(
        detail: 0, baseY: Layout.skyBase, speed: 5, wall: RGBA(0x1C2C62), haze: haze, lightMix: 0.3, lightGain: 0.78,
        tops: 456...560, tallTops: 570...625, tallChance: 0.16, widths: 40...68, gaps: -6...16,
        plazaChance: 0, plaza: 0...0, winW: 2.2...3.0, winH: 2.8...3.8, gapX: 3.0...4.2, gapY: 3.6...5.0,
        lit: 0.08...0.22, snow: RGBA(0x8FA6DA), snowThick: 2.3)

    /// The row in front of the skyline, hiding where the landmarks meet the ground.
    static let skyFront = DepthStyle(
        detail: 0, baseY: Layout.skyBase, speed: 5, wall: RGBA(0x18275A), haze: haze, lightMix: 0.26, lightGain: 0.82,
        tops: 282...346, tallTops: 350...376, tallChance: 0.08, widths: 55...120, gaps: -22...6,
        plazaChance: 0, plaza: 0...0, winW: 2.2...3.0, winH: 2.8...3.8, gapX: 3.0...4.2, gapY: 3.6...5.0,
        lit: 0.08...0.22, snow: RGBA(0x8FA6DA), snowThick: 2.3)

    /// The middle distance: thirty-storey condos and offices.
    static let mid = DepthStyle(
        detail: 1, baseY: Layout.midBase, speed: 11, wall: RGBA(0x121D49), haze: haze, lightMix: 0.12, lightGain: 0.93,
        tops: 330...455, tallTops: 465...520, tallChance: 0.09, widths: 75...150, gaps: -16...26,
        plazaChance: 0.24, plaza: 110...290, winW: 3.8...5.0, winH: 5.4...7.2, gapX: 3.6...5.0, gapY: 5.0...6.6,
        lit: 0.18...0.42, snow: RGBA(0xAFC0EA), snowThick: 3.3)

    /// An apartment block standing among the shops.
    static let near = DepthStyle(
        detail: 2, baseY: Layout.nearBase, speed: 20, wall: RGBA(0x1A1830), haze: haze, lightMix: 0, lightGain: 1,
        tops: 268...320, tallTops: 322...345, tallChance: 0, widths: 105...150, gaps: 0...0,
        plazaChance: 0, plaza: 0...0, winW: 8.8...11, winH: 12.5...16, gapX: 6.5...9, gapY: 9...12,
        lit: 0.3...0.58, snow: RGBA(0xD6E0FB), snowThick: 5.2)
}

struct BuildingOut {
    let layer: CALayer          // position is the bottom-left of the canvas
    let padX: CGFloat           // transparent margin left and right of the wall
    let width: CGFloat          // wall width
}

enum BuildingArt {

    enum Kind { case slab, glass, setback, wing, slant, gable, roofed }

    static let warm = [RGBA(0xFFD98A), RGBA(0xFFC56B), RGBA(0xFFE7B3), RGBA(0xFFB347), RGBA(0xFFF0CF)]
    static let cool = [RGBA(0xE6EFFF), RGBA(0xCFE0FF), RGBA(0xFFF6E0), RGBA(0xBFD4FF)]
    static let bulbColors = [RGBA(0xFF4B4B), RGBA(0x3DFF8B), RGBA(0xFFCF3D), RGBA(0x4AA8FF), RGBA(0xFF6BD0)]
    /// Red, green, gold and ice all winter, and otherwise whatever the town is floodlit in. Always six of them.
    static var crownColors: [RGBA] {
        if Env.holiday == .christmas || Env.season == .winter { return [RGBA(0xFF3B3B), RGBA(0x2FE07A), RGBA(0xFFC44D), RGBA(0xCFE0FF), RGBA(0xFF3B3B), RGBA(0x2FE07A)] }
        let f = Env.dressing.flood
        return [f[0], f[1 % f.count], RGBA(0xFFC44D), RGBA(0xCFE0FF), RGBA(0xFFD9A0), f[2 % f.count]]
    }
    static let neonColors = [RGBA(0xFF3B6B), RGBA(0x3BD6FF), RGBA(0xFFB03B), RGBA(0x6BFF8A)]
    static var words: [String] { ["HOTEL", "DINER", "CAFE", "BAR", "JAZZ", "BOOKS", "CINEMA", "BAKERY"] + (Env.holiday == .christmas ? ["NOEL", "JOY"] : []) }

    /// The red light on top of a mast: a bright spark after dark, and a small red lamp by day.
    static func beacon(scale: CGFloat) -> Bitmap {
        ArtCache.bitmap("beacon-\(Int(scale * 100))") {
            makeBitmap(16, 16, scale: max(scale, 1)) { ctx in
                drawGlow(ctx, at: P(8, 8), radius: 8, color: RGBA(0xFF2A2A), alpha: 0.95)
                fillCircle(ctx, P(8, 8), 1.3, Env.isDay ? RGBA(0xE0423A) : RGBA(0xFFD8C8))
            }
        }
    }

    // What the same towers are built of, by daylight: glass, and concrete, stone and brick.
    private static let dayGlass = [RGBA(0x86ABC8), RGBA(0x7E9DB8), RGBA(0x97B8C6), RGBA(0x7295B4), RGBA(0x8FB3B8)]
    private static let dayStone = [RGBA(0xC6B9A2), RGBA(0xB2ADA6), RGBA(0xAC8674), RGBA(0xBCC0C0), RGBA(0xD0C8B8), RGBA(0x9AA4AE), RGBA(0xB59A80), RGBA(0x8E8F98)]
    private static let dayBrick = [RGBA(0xA65A46), RGBA(0x8A6258), RGBA(0xB08C70), RGBA(0x77828F), RGBA(0x9A5040)]

    private static func choose(_ roll: CGFloat, _ table: [(Kind, CGFloat)]) -> Kind {
        var acc: CGFloat = 0
        for (k, p) in table {
            acc += p
            if roll < acc { return k }
        }
        return table[table.count - 1].0
    }

    static func make(_ rng: inout RNG, _ st: DepthStyle, scale: CGFloat) -> BuildingOut {
        var r = rng.fork()
        let near = st.detail == 2, mid = st.detail == 1, far = st.detail == 0
        let tall = r.chance(st.tallChance)
        var h = (tall ? r.range(st.tallTops) : r.range(st.tops)) - st.baseY
        var w = r.range(st.widths)

        let roll = r.unit()
        let kind: Kind
        if tall {
            // Toronto's tall towers are mostly flat-topped glass; spires are the exception.
            kind = far ? choose(roll, [(.glass, 0.46), (.slab, 0.36), (.setback, 0.18)])
                       : choose(roll, [(.setback, 0.46), (.glass, 0.32), (.slab, 0.22)])
        } else if near {
            kind = choose(roll, [(.slab, 0.40), (.wing, 0.22), (.setback, 0.26), (.glass, 0.12)])
        } else if mid {
            kind = choose(roll, [(.slab, 0.30), (.glass, 0.30), (.setback, 0.18), (.wing, 0.14), (.slant, 0.08)])
        } else {
            kind = choose(roll, [(.slab, 0.40), (.glass, 0.20), (.setback, 0.22), (.wing, 0.10), (.slant, 0.08)])
        }
        if near && (kind == .gable || kind == .roofed) {
            w = kind == .gable ? r.range(95, 150) : r.range(120, 185)
            h = min(h, r.range(140, 235))
        }

        var ww = r.range(st.winW), wh = r.range(st.winH), gx = r.range(st.gapX), gy = r.range(st.gapY)
        if kind == .glass { ww *= 1.5; gx *= 0.28; wh *= 1.15; gy *= 0.7 }
        let litP = r.range(st.lit) * Light.lit
        let tone = near ? Light.near : (mid ? Light.mid : (st.speed < 4 ? Light.far : Light.skyline))
        let floorsMode = kind == .glass || r.chance(far ? 0.22 : 0.34)
        let palette = r.chance(kind == .glass ? 0.7 : 0.2) ? cool : warm
        let festive = near && r.chance(0.55)

        // ---------------- geometry (local units, origin at the wall's bottom-left) ----------------
        var tiers: [CGRect] = []
        var roofPoly: [CGPoint] = []
        var roofLine: [CGPoint] = []
        var ledges: [(CGFloat, CGFloat, CGFloat)] = []
        var extraTop: CGFloat = 0

        switch kind {
        case .slab, .glass:
            tiers = [CGRect(x: 0, y: 0, width: w, height: h)]
            roofLine = [P(0, h), P(w, h)]
        case .setback:
            let n = tall ? r.int(3, 4) : r.int(2, 3)
            let fr: [CGFloat] = n == 2 ? [0.72, 0.28] : (n == 3 ? [0.58, 0.26, 0.16] : [0.50, 0.24, 0.15, 0.11])
            var x0: CGFloat = 0, tw = w, y: CGFloat = 0
            for i in 0..<n {
                let th = h * fr[i]
                tiers.append(CGRect(x: x0, y: y, width: tw, height: th))
                y += th
                if i < n - 1 {
                    let inset = tw * r.range(0.10, 0.17)
                    ledges.append((x0, x0 + inset, y))
                    ledges.append((x0 + tw - inset, x0 + tw, y))
                    x0 += inset
                    tw -= 2 * inset
                }
            }
            roofLine = [P(x0, h), P(x0 + tw, h)]
        case .wing:
            let mainW = w * r.range(0.52, 0.64)
            let left = r.chance(0.5)
            let wingH = h * r.range(0.45, 0.76)
            let mainX: CGFloat = left ? 0 : w - mainW
            let wing = CGRect(x: left ? mainW : 0, y: 0, width: w - mainW, height: wingH)
            tiers = [wing, CGRect(x: mainX, y: 0, width: mainW, height: h)]
            ledges.append((wing.minX, wing.maxX, wingH))
            roofLine = [P(mainX, h), P(mainX + mainW, h)]
        case .slant:
            let d = min(h * 0.22, w * r.range(0.22, 0.5))
            let rising = r.chance(0.5)
            tiers = [CGRect(x: 0, y: 0, width: w, height: h - d)]
            roofPoly = rising ? [P(0, h - d - 1), P(w, h - d - 1), P(w, h), P(0, h - d + 3)]
                              : [P(0, h - d - 1), P(w, h - d - 1), P(w, h - d + 3), P(0, h)]
            roofLine = rising ? [P(0, h - d + 3), P(w, h)] : [P(0, h), P(w, h - d + 3)]
        case .gable:
            let rh = w * r.range(0.30, 0.44)
            tiers = [CGRect(x: 0, y: 0, width: w, height: h)]
            roofPoly = [P(-5, h - 1), P(w / 2, h + rh), P(w + 5, h - 1)]
            roofLine = roofPoly
            extraTop = rh
        case .roofed:
            let rh: CGFloat = near ? r.range(26, 40) : r.range(12, 20)
            tiers = [CGRect(x: 0, y: 0, width: w, height: h)]
            roofPoly = [P(-3, h - 1), P(w + 3, h - 1), P(w * 0.87, h + rh), P(w * 0.13, h + rh)]
            roofLine = [P(w * 0.13, h + rh), P(w * 0.87, h + rh)]
            extraTop = rh
        }

        let padX: CGFloat = near ? 18 : (mid ? 9 : 5)
        var roofAllow: CGFloat = near ? 80 : (mid ? 54 : 36)
        if tall { roofAllow += near ? 130 : (mid ? 200 : 180) }
        let cw = w + 2 * padX, ch = h + extraTop + roofAllow

        let tints = [RGBA(0x2A3A7A), RGBA(0x1C4A6A), RGBA(0x4A3048), RGBA(0x26305A), RGBA(0x1E3E58)]
        let bricks = [RGBA(0x3A2028), RGBA(0x2E2434), RGBA(0x3A2E2A), RGBA(0x22283E), RGBA(0x40262A)]
        let sun = Daylit.amount, misty = st.speed < 4
        let wall: RGBA, unlit: RGBA
        if near {
            let i = r.int(0, bricks.count - 1), k = r.range(0.92, 1.1), night = bricks[i].scaled(k)
            wall = Daylit.near(night, dayBrick[i].scaled(k))
            unlit = Daylit.near(night.mix(RGBA(0x6F7FC8), 0.13), Daylit.glass)
        } else {
            let night = st.wall.mix(r.pick(tints), r.range(0, 0.15)).scaled(r.range(0.9, 1.12))
            let dark = night.mix(RGBA(0x6F7FC8), 0.09)
            // by day every tower shows what it is made of, paler and bluer the further off it is
            let roll = hash01(Int(w * 53 + h * 17), 71), stuff = kind == .glass ? dayGlass : dayStone
            let day = stuff[min(stuff.count - 1, Int(roll * CGFloat(stuff.count)))]
            let air = RGBA(0xB4CFE6), glass = kind == .glass ? day.mix(RGBA(0x3E6488), 0.36) : RGBA(0x58748E)
            if mid {
                wall = Daylit.mid(night, day.mix(air, 0.10))
                unlit = Daylit.mid(dark, glass.mix(air, 0.10))
            } else if misty {
                wall = Daylit.far(night, day.mix(air, 0.66))
                unlit = Daylit.far(night, glass.mix(air, 0.72))
            } else {
                wall = Daylit.skyline(night, day.mix(air, 0.34))
                unlit = Daylit.skyline(night, glass.mix(air, 0.42))
            }
        }
        func lc(_ c: RGBA) -> RGBA { c.mix(st.haze, st.lightMix * (1 - sun)) }
        let crown: RGBA? = (tall && r.chance(0.75)) ? r.pick(crownColors) : nil

        // Things that animate are drawn as separate layers on top of the still image.
        var beacons: [CGPoint] = []
        var toggles: [(CGRect, RGBA)] = []
        var tvs: [CGRect] = []
        var bulbs: [(CGPoint, RGBA, Int)] = []
        var signLetters: [(String, CGPoint)] = []
        var signRect = CGRect.zero
        var signColor = RGBA.white

        let bmp = makeBitmap(cw, ch, scale: scale, tone: tone) { ctx in
            ctx.translateBy(x: padX, y: 0)
            var shapes: [CGPath] = tiers.map { CGPath(rect: $0, transform: nil) }
            if !roofPoly.isEmpty && kind != .roofed {
                let p = CGMutablePath()
                p.addLines(between: roofPoly)
                p.closeSubpath()
                shapes.append(p)
            }

            // --- walls: darker toward the top, a little warm street light at the base
            let wallGrad = makeGradient([(0, wall.mix(RGBA(0x6A5A8E), (near ? 0.10 : 0.20) * (1 - sun))), (0.5, wall), (1, wall.scaled(lerp(0.84, 1, sun)))])
            for s in shapes {
                ctx.saveGState()
                ctx.addPath(s)
                ctx.clip()
                ctx.drawLinearGradient(wallGrad, start: P(0, 0), end: P(0, h + extraTop), options: [.drawsAfterEndLocation])
                ctx.restoreGState()
            }
            for t in tiers {
                ctx.setFillColor(Env.isDay ? RGBA(0xFFFFFF, 0.16).cg : RGBA(0xAAB8FF, near ? 0.10 : 0.06).cg)
                ctx.fill(CGRect(x: t.minX, y: t.minY, width: near ? 2 : 1.2, height: t.height))
                ctx.setFillColor(RGBA(0x000008, 0.24).cg)
                ctx.fill(CGRect(x: t.maxX - (near ? 3 : 1.5), y: t.minY, width: near ? 3 : 1.5, height: t.height))
            }

            // --- festive floodlighting on landmark towers
            if let cc = crown {
                let lit: [CGRect] = tiers.count >= 3 ? Array(tiers.suffix(2))
                    : [CGRect(x: tiers[tiers.count - 1].minX, y: h * 0.86, width: tiers[tiers.count - 1].width, height: h * 0.14)]
                for t in lit {
                    ctx.saveGState()
                    ctx.clip(to: t)
                    let c = lc(cc)
                    let ca: CGFloat = (near ? 0.30 : 0.62) * st.lightGain * (Env.isDay ? 0 : Light.lamp)      // up close it is a wash, not paint
                    let g = makeGradient([(0, c.with(ca)), (1, c.with(ca * 0.2))])
                    ctx.drawLinearGradient(g, start: P(0, t.minY), end: P(0, t.maxY), options: [])
                    ctx.restoreGState()
                }
            }

            // --- windows
            var lits: [(CGRect, RGBA, CGFloat)] = []
            var unl: [CGRect] = []
            var balconies: [CGRect] = []
            let stairColor = RGBA(0xC8D6FF)
            for t in tiers {
                let mx: CGFloat = near ? max(6, gx * 0.9) : max(2.2, gx * 0.8)
                let cols = Int(((t.width - 2 * mx + gx) / (ww + gx)).rounded(.down))
                if cols < 1 { continue }
                let used = CGFloat(cols) * (ww + gx) - gx
                let x0 = t.minX + (t.width - used) / 2
                let yTop = t.maxY - (near ? 9 : (mid ? 5 : 3))
                let rows = Int(((yTop - t.minY + gy) / (wh + gy)).rounded(.down))
                if rows < 1 { continue }
                let stair = (!near && (kind == .slab || kind == .wing) && cols >= 5 && r.chance(0.3)) ? r.int(0, cols - 1) : -1
                for row in 0..<rows {
                    let y = yTop - wh - CGFloat(row) * (wh + gy)
                    if kind == .glass && !far { balconies.append(CGRect(x: t.minX + 1, y: y - gy * 0.42, width: t.width - 2, height: near ? 1.5 : 0.8)) }
                    let rowP: CGFloat = floorsMode ? (r.chance(litP * 1.15) ? r.range(0.6, 0.95) : 0.03) : litP
                    for col in 0..<cols {
                        let rect = CGRect(x: x0 + CGFloat(col) * (ww + gx), y: y, width: ww, height: wh)
                        if col == stair {
                            if r.chance(0.85) { lits.append((rect.insetBy(dx: ww * 0.22, dy: 0), stairColor, Env.isDay ? 0.16 : 0.5)) } else { unl.append(rect) }
                        } else if r.chance(rowP) {
                            lits.append((rect, r.pick(palette), r.range(0.55, 1.0)))
                        } else {
                            unl.append(rect)
                        }
                    }
                }
            }
            if !far || sun > 0 {
                ctx.setFillColor(unlit.with(far ? sun * (misty ? 0.3 : 0.6) : 1).cg)
                ctx.fill(unl)
                Daylit.sky(ctx, in: unl, of: CGRect(x: 0, y: 0, width: w, height: h), strength: (kind == .glass ? 1.3 : 0.7) * (misty ? 0.4 : 1), seed: w)
            }
            if !far {
                for (rc, c, a) in lits {
                    drawGlow(ctx, at: P(rc.midX, rc.midY), radius: max(rc.width, rc.height) * (near ? 1.7 : 1.9),
                             color: lc(c), alpha: a * (near ? 0.20 : 0.17) * st.lightGain)
                }
            }
            for (rc, c, a) in lits {
                ctx.setFillColor((Env.isDay ? RGBA(0xFFEFCC, a * (far ? 0.28 : 0.46)) : lc(c).with(a * st.lightGain)).cg)
                ctx.fill(rc)
            }

            // --- what you can see through the nearest windows
            if near {
                let paned = r.chance(0.5)
                for (rc, _, _) in lits {
                    let roll = r.unit()
                    if roll < 0.24 {                                   // blinds, part drawn
                        let bh = rc.height * r.range(0.3, 0.75)
                        ctx.setFillColor(RGBA(0x2A1C10, 0.28).cg)
                        ctx.fill(CGRect(x: rc.minX, y: rc.maxY - bh, width: rc.width, height: bh))
                        ctx.setFillColor(RGBA(0x000000, 0.2).cg)
                        var yy = rc.maxY - 1.6
                        while yy > rc.maxY - bh {
                            ctx.fill(CGRect(x: rc.minX, y: yy, width: rc.width, height: 0.5))
                            yy -= 2.0
                        }
                    } else if roll < 0.46 {                            // curtains
                        let cwid = rc.width * 0.24
                        ctx.setFillColor(RGBA(0x3A1410, 0.4).cg)
                        ctx.fill(CGRect(x: rc.minX, y: rc.minY, width: cwid, height: rc.height))
                        ctx.fill(CGRect(x: rc.maxX - cwid, y: rc.minY, width: cwid, height: rc.height))
                    } else if roll < (festive ? 0.60 : 0.50) {         // something in the window
                        Env.dressing.upstairs(ctx, rc, rng: &r)
                    } else if roll < (festive ? 0.64 : 0.54) {         // somebody home
                        let px = rc.minX + rc.width * r.range(0.3, 0.7)
                        fillCircle(ctx, P(px, rc.minY + rc.height * 0.42), rc.width * 0.13, RGBA(0x1A0F0A, 0.7))
                        fillPoly(ctx, [P(px - rc.width * 0.22, rc.minY), P(px + rc.width * 0.22, rc.minY),
                                       P(px + rc.width * 0.14, rc.minY + rc.height * 0.3), P(px - rc.width * 0.14, rc.minY + rc.height * 0.3)],
                                 RGBA(0x1A0F0A, 0.7))
                    }
                    ctx.setFillColor(wall.with(0.8).cg)
                    ctx.fill(CGRect(x: rc.minX, y: rc.midY - 0.4, width: rc.width, height: 0.8))
                    if paned { ctx.fill(CGRect(x: rc.midX - 0.4, y: rc.minY, width: 0.8, height: rc.height)) }
                }
                // snow settled on every sill, or just the stone of it
                ctx.setFillColor((Env.snowy ? wall.scaled(1.4).mix(st.snow, Env.cover).with(0.9) : wall.scaled(lerp(1.5, 1.2, sun))).cg)
                for rc in unl { ctx.fill(CGRect(x: rc.minX - 0.8, y: rc.minY - 1.7, width: rc.width + 1.6, height: 1.5)) }
                for (rc, _, _) in lits { ctx.fill(CGRect(x: rc.minX - 0.8, y: rc.minY - 1.7, width: rc.width + 1.6, height: 1.5)) }
            }

            // --- balcony slabs across a glass condo
            ctx.setFillColor((Env.isDay ? RGBA(0xFFFFFF, 0.30) : RGBA(0xB4C6F2, near ? 0.20 : 0.15)).cg)
            ctx.fill(balconies)

            // --- from the middle distance a tree in a window is a green wedge and a spark or two
            if mid && Env.holiday == .christmas {
                for (rc, _, _) in lits where r.chance(0.10) {
                    let bx = rc.midX
                    fillPoly(ctx, [P(bx - rc.width * 0.36, rc.minY), P(bx + rc.width * 0.36, rc.minY), P(bx, rc.minY + rc.height * 0.82)], RGBA(0x145A30, 0.92))
                    fillCircle(ctx, P(bx - rc.width * 0.1, rc.minY + rc.height * 0.22), 0.45, r.pick(bulbColors))
                    fillCircle(ctx, P(bx + rc.width * 0.08, rc.minY + rc.height * 0.48), 0.45, r.pick(bulbColors))
                }
            }

            // --- rooftops
            let k: CGFloat = near ? 1 : (mid ? 0.6 : 0.36)
            let dark = wall.scaled(0.8)

            func mast(_ x: CGFloat, _ y: CGFloat, _ len: CGFloat) {
                strokeLine(ctx, [P(x, y), P(x, y + len)], dark, max(0.6, 1.1 * k))
                for f: CGFloat in [0.42, 0.68] {
                    let hw = (1 - f) * 5 * k + 1
                    strokeLine(ctx, [P(x - hw, y + len * f), P(x + hw, y + len * f)], dark, max(0.5, 0.7 * k))
                }
                beacons.append(P(x + padX, y + len))
            }
            func waterTower(_ x: CGFloat, _ y: CGFloat) {
                for dx: CGFloat in [-7, 0, 7] { strokeLine(ctx, [P(x + dx * k, y), P(x + dx * k * 0.9, y + 13 * k)], dark, 1.2 * k) }
                ctx.setFillColor(dark.scaled(1.15).cg)
                ctx.fill(CGRect(x: x - 9.5 * k, y: y + 12 * k, width: 19 * k, height: 17 * k))
                ctx.setFillColor(RGBA(0x000008, 0.3).cg)
                ctx.fill(CGRect(x: x + 4 * k, y: y + 12 * k, width: 5.5 * k, height: 17 * k))
                fillPoly(ctx, [P(x - 11 * k, y + 29 * k), P(x, y + 38 * k), P(x + 11 * k, y + 29 * k)], dark)
                drawSnow(ctx, along: [P(x - 11 * k, y + 29 * k), P(x, y + 38 * k), P(x + 11 * k, y + 29 * k)],
                         thick: st.snowThick * 0.55, color: st.snow, seed: r.next())
            }
            func box(_ x: CGFloat, _ y: CGFloat, _ bw: CGFloat, _ bh: CGFloat) {
                ctx.setFillColor(dark.scaled(1.1).cg)
                ctx.fill(CGRect(x: x - bw / 2, y: y, width: bw, height: bh))
                drawSnow(ctx, along: [P(x - bw / 2 - 0.6, y + bh), P(x + bw / 2 + 0.6, y + bh)], thick: st.snowThick * 0.6, color: st.snow, seed: r.next())
            }

            let flat = kind == .slab || kind == .glass || kind == .setback || kind == .wing
            if flat {
                let x0 = roofLine[0].x, x1 = roofLine[1].x, ry = roofLine[0].y
                let span = x1 - x0
                if !far {
                    ctx.setFillColor(wall.scaled(1.25).cg)
                    ctx.fill(CGRect(x: x0 - (near ? 1.5 : 0.8), y: ry - (near ? 3 : 1.6), width: span + (near ? 3 : 1.6), height: near ? 3.4 : 1.8))
                }
                var used: [ClosedRange<CGFloat>] = []
                func place(_ width: CGFloat) -> CGFloat? {
                    guard span > width + 10 * k else { return nil }
                    for _ in 0..<6 {
                        let cx = r.range(x0 + width / 2 + 3 * k, x1 - width / 2 - 3 * k)
                        let rg = (cx - width / 2 - 2)...(cx + width / 2 + 2)
                        if !used.contains(where: { $0.overlaps(rg) }) {
                            used.append(rg)
                            return cx
                        }
                    }
                    return nil
                }
                if tall && kind == .setback {
                    let cx = (x0 + x1) / 2
                    let sw = max(4, span * 0.24), sh = h * r.range(0.13, 0.22)
                    used.append((cx - sw)...(cx + sw))
                    fillPoly(ctx, [P(cx - sw / 2, ry), P(cx, ry + sh), P(cx + sw / 2, ry)], crown.map { wall.mix(lc($0), Env.isDay ? 0 : 0.55) } ?? wall.scaled(1.1))
                    mast(cx, ry + sh - 2, sh * r.range(0.45, 0.8))
                } else if tall {
                    if let cx = place(6 * k) { mast(cx, ry, h * r.range(0.12, 0.2)) }
                }
                if !far && r.chance(near ? 0.4 : 0.2), let cx = place(22 * k) { waterTower(cx, ry) }
                if r.chance(near ? 0.5 : 0.38), let cx = place(26 * k) { box(cx, ry, r.range(16, 28) * k, r.range(9, 17) * k) }
                if near {
                    for _ in 0..<r.int(0, 2) { if let cx = place(14) { box(cx, ry, r.range(9, 15), r.range(5, 8)) } }
                }
                if !tall && r.chance(0.24), let cx = place(6 * k) { mast(cx, ry, r.range(26, 62) * k) }
                drawSnow(ctx, along: [P(x0 - (near ? 2 : 1), ry), P(x1 + (near ? 2 : 1), ry)], thick: st.snowThick, color: st.snow, seed: r.next(), highlight: near)
            } else if kind == .slant {
                if r.chance(0.5) {
                    strokeLine(ctx, roofLine, lc(r.pick(cool)).with((Env.isDay ? 0.4 : 0.75) * st.lightGain), max(0.7, 1.4 * k))
                } else {
                    drawSnow(ctx, along: roofLine, thick: st.snowThick, color: st.snow, seed: r.next())
                }
            } else if kind == .gable {
                let rh = extraTop
                if r.chance(0.6) {                                        // attic window
                    let c = P(w / 2, h + rh * 0.36)
                    let on = r.chance(0.6)
                    if on { drawGlow(ctx, at: c, radius: 16, color: palette[0], alpha: 0.25) }
                    fillCircle(ctx, c, 5.2, on ? palette[0].with(0.9) : unlit)
                    ctx.setFillColor(wall.with(0.8).cg)
                    ctx.fill(CGRect(x: c.x - 5.2, y: c.y - 0.4, width: 10.4, height: 0.8))
                    ctx.fill(CGRect(x: c.x - 0.4, y: c.y - 5.2, width: 0.8, height: 10.4))
                }
                let left = r.chance(0.5)
                let cxm = w * (left ? 0.24 : 0.76)
                let slopeY = h + rh * (left ? cxm / (w / 2) : (w - cxm) / (w / 2))
                ctx.setFillColor(dark.scaled(1.2).cg)
                ctx.fill(CGRect(x: cxm - 5, y: slopeY - 8, width: 10, height: 26))
                drawSnow(ctx, along: [P(cxm - 6, slopeY + 18), P(cxm + 6, slopeY + 18)], thick: 3.4, color: st.snow, seed: r.next())
                drawSnow(ctx, along: roofPoly, thick: st.snowThick * 1.25, color: st.snow, seed: r.next(), highlight: true)
            } else if kind == .roofed {
                // A broad pitched roof seen side-on, thick with snow.
                ctx.saveGState()
                ctx.beginPath()
                ctx.addLines(between: roofPoly)
                ctx.closePath()
                ctx.clip()
                let slates = wall.mix(RGBA(0x2B3464), 0.5)
                let g = Env.cover > 0.8 ? makeGradient([(0, st.snow.mix(wall, 0.42)), (0.55, st.snow.mix(wall, 0.14)), (1, st.snow)])
                                  : makeGradient([(0, slates.scaled(0.8)), (1, slates.scaled(1.15))])
                ctx.drawLinearGradient(g, start: P(0, h), end: P(0, h + extraTop), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                if near {
                    for _ in 0..<r.int(3, 7) {                           // slate showing through
                        let sx = r.range(0, w), sy = h + r.range(2, extraTop * 0.6)
                        ctx.setFillColor(wall.with(r.range(0.2, 0.45)).cg)
                        ctx.fill(CGRect(x: sx, y: sy, width: r.range(6, 22), height: r.range(0.8, 1.8)))
                    }
                }
                ctx.restoreGState()
                if near {
                    for i in 0..<r.int(1, 2) {                           // dormers
                        let dx = w * (i == 0 ? r.range(0.24, 0.38) : r.range(0.62, 0.76))
                        let dy = h + 4
                        ctx.setFillColor(wall.scaled(1.1).cg)
                        ctx.fill(CGRect(x: dx - 8, y: dy, width: 16, height: 15))
                        fillPoly(ctx, [P(dx - 10, dy + 15), P(dx, dy + 24), P(dx + 10, dy + 15)], dark)
                        let on = r.chance(0.55)
                        if on { drawGlow(ctx, at: P(dx, dy + 7), radius: 15, color: palette[0], alpha: 0.24) }
                        ctx.setFillColor((on ? palette[0].with(0.9) : unlit).cg)
                        ctx.fill(CGRect(x: dx - 4.5, y: dy + 2.5, width: 9, height: 10))
                        ctx.setFillColor(wall.with(0.8).cg)
                        ctx.fill(CGRect(x: dx - 0.4, y: dy + 2.5, width: 0.8, height: 10))
                        drawSnow(ctx, along: [P(dx - 10, dy + 15), P(dx, dy + 24), P(dx + 10, dy + 15)], thick: 3, color: st.snow, seed: r.next())
                    }
                    let cxm = w * r.range(0.2, 0.8)
                    ctx.setFillColor(dark.scaled(1.2).cg)
                    ctx.fill(CGRect(x: cxm - 5, y: h + extraTop - 4, width: 10, height: 20))
                    drawSnow(ctx, along: [P(cxm - 6, h + extraTop + 16), P(cxm + 6, h + extraTop + 16)], thick: 3.4, color: st.snow, seed: r.next())
                }
                drawSnow(ctx, along: roofLine, thick: st.snowThick * 0.8, color: st.snow.mix(.white, 0.3), seed: r.next())
                ctx.setFillColor(RGBA(0x000008, 0.35).cg)                // shadow under the eave
                ctx.fill(CGRect(x: 0, y: h - 3.5, width: w, height: 2.5))
            }
            for (a, b, y) in ledges where b - a > 2 {
                drawSnow(ctx, along: [P(a - 0.5, y), P(b + 0.5, y)], thick: st.snowThick * 0.8, color: st.snow, seed: r.next())
            }

            // --- strings of lights along the eaves
            if near && !tall && r.chance((kind == .gable ? 0.7 : (kind == .roofed ? 0.55 : 0.34)) * Env.dressing.lights.strings) {
                let warmOnly = r.chance(0.4)
                var line: [CGPoint]
                var sag: CGFloat = 3.2
                switch kind {
                case .gable: line = roofPoly.map { P($0.x, $0.y - 3.5) }; sag = 1.2
                case .roofed: line = [P(-2, h - 4), P(w + 2, h - 4)]
                default: line = [P(roofLine[0].x, h - 5), P(roofLine[roofLine.count - 1].x, h - 5)]
                }
                var wire: [CGPoint] = []
                var idx = 0
                for i in 0..<(line.count - 1) {
                    let a = line[i], b = line[i + 1]
                    let len = hypot(b.x - a.x, b.y - a.y)
                    let spans = max(1, Int(len / 44))
                    for sp in 0..<spans {
                        let p0 = lerp(a, b, CGFloat(sp) / CGFloat(spans)), p1 = lerp(a, b, CGFloat(sp + 1) / CGFloat(spans))
                        let n = max(2, Int(hypot(p1.x - p0.x, p1.y - p0.y) / 6.2))
                        for j in 0...n {
                            let t = CGFloat(j) / CGFloat(n)
                            var p = lerp(p0, p1, t)
                            p.y -= sag * 4 * t * (1 - t)
                            wire.append(p)
                            if j > 0 && j < n {
                                let c = warmOnly ? FX.warmWhite[idx % FX.warmWhite.count] : FX.festive[idx % FX.festive.count]
                                bulbs.append((P(p.x + padX, p.y - 1.3), c, idx % 3))
                                idx += 1
                            }
                        }
                    }
                }
                ctx.setLineJoin(.round)
                strokeLine(ctx, wire, RGBA(0x05050C, 0.8), 0.5)
                for (p, c, _) in bulbs { fillCircle(ctx, P(p.x - padX, p.y), 1.1, c.with(0.5)) }
            }

            // --- a neon blade sign on the corner
            if near && flat && h > 190 && r.chance(0.2) {
                let word = r.pick(words)
                signColor = (word == "NOEL" || word == "JOY") ? r.pick([RGBA(0xFF3B4B), RGBA(0x4DFF88)]) : r.pick(neonColors)
                let pitch: CGFloat = 12.5, bw: CGFloat = 15
                let bh = CGFloat(word.count) * pitch + 7
                let onLeft = r.chance(0.5)
                let bx: CGFloat = onLeft ? tiers[tiers.count - 1].minX - bw + 3 : tiers[tiers.count - 1].maxX - 3
                let by = min(h - 16, max(bh + 30, h - r.range(14, 46))) - bh
                signRect = CGRect(x: bx, y: by, width: bw, height: bh)
                ctx.setFillColor(RGBA(0x07070F).cg)
                ctx.fill(signRect)
                ctx.setFillColor(wall.scaled(1.5).cg)
                ctx.fill(CGRect(x: onLeft ? bx + bw - 3 : bx, y: by + bh * 0.2, width: 3, height: 1.4))
                ctx.fill(CGRect(x: onLeft ? bx + bw - 3 : bx, y: by + bh * 0.8, width: 3, height: 1.4))
                for (i, chr) in word.enumerated() {
                    signLetters.append((String(chr), P(bx + bw / 2, by + bh - 3.5 - pitch * (CGFloat(i) + 0.5))))
                }
                drawSnow(ctx, along: [P(bx - 0.5, by + bh), P(bx + bw + 0.5, by + bh)], thick: 2.4, color: st.snow, seed: r.next())
            }

            // --- windows that will switch on and off over time
            if !unl.isEmpty {
                let n = near ? r.int(2, 5) : (mid ? r.int(1, 3) : (r.chance(0.4) ? 1 : 0))
                for _ in 0..<n {
                    let rc = r.pick(unl)
                    toggles.append((rc.offsetBy(dx: padX, dy: 0), lc(r.pick(palette)).with(r.range(0.6, 1.0) * st.lightGain)))
                }
                if !far && r.chance(0.2) { tvs.append(r.pick(unl).offsetBy(dx: padX, dy: 0)) }
            }
        }

        // ---------------- assemble ----------------
        let container = plainLayer()
        container.bounds = CGRect(origin: .zero, size: bmp.size)
        container.addSublayer(imageLayer(bmp, origin: .zero))

        for (rc, c) in toggles where Light.lit >= 0.99 || r.chance(Light.lit) {
            let l = plainLayer()
            l.bounds = CGRect(origin: .zero, size: rc.size)
            l.position = rc.origin
            l.backgroundColor = FX.window(c).cg
            let onFirst = r.chance(0.5)
            let v: [CGFloat] = onFirst ? [1, 1, 0, 0, 1] : [0, 0, 1, 1, 0]
            let split = r.range(0.3, 0.7)
            Anim.keyframes(l, values: v, keyTimes: [0, split - 0.012, split, 0.988, 1], duration: CFTimeInterval(r.range(24, 80)), phase: r.unit())
            container.addSublayer(l)
        }
        for rc in tvs where !Env.isDay {
            let l = plainLayer()
            l.bounds = CGRect(origin: .zero, size: rc.size)
            l.position = rc.origin
            l.backgroundColor = RGBA(0x86B6FF).mix(st.haze, st.lightMix).cg
            var vals: [CGFloat] = [], times: [CGFloat] = []
            let n = 26
            for i in 0...n {
                vals.append(i == n ? 0.6 : r.range(0.35, 0.95))
                times.append(CGFloat(i) / CGFloat(n))
            }
            vals[0] = 0.6
            Anim.keyframes(l, values: vals, keyTimes: times, duration: CFTimeInterval(r.range(7, 11)), phase: r.unit())
            container.addSublayer(l)
        }
        if !beacons.isEmpty {
            let b = beacon(scale: scale)
            let size: CGFloat = near ? 16 : (mid ? 12 : 8)
            for p in beacons {
                let l = centeredImageLayer(b, center: p)
                l.bounds = CGRect(x: 0, y: 0, width: size, height: size)
                Anim.pulse(l, lo: 0.12, hi: Env.isDay ? 0.6 : 1, period: CFTimeInterval(r.range(1.9, 2.8)), phase: r.unit())
                container.addSublayer(l)
            }
        }
        if !bulbs.isEmpty {
            var box = CGRect(origin: bulbs[0].0, size: .zero)
            for (p, _, _) in bulbs { box = box.union(CGRect(origin: p, size: .zero)) }
            box = box.insetBy(dx: -9, dy: -9)
            let pattern = r.int(0, 2)
            for g in 0..<3 {
                let gb = makeBitmap(box.width, box.height, scale: scale) { ctx in
                    for (p, c, grp) in bulbs where grp == g {
                        let q = P(p.x - box.minX, p.y - box.minY)
                        drawGlow(ctx, at: q, radius: 7, color: c, alpha: 0.6)
                        fillCircle(ctx, q, 1.25, c.mix(.white, 0.45))
                    }
                }
                let l = imageLayer(gb, origin: box.origin)
                let dim = plainLayer()
                dim.opacity = Float(Light.bulbs)
                dim.addSublayer(l)
                if pattern == 0 {
                    Anim.keyframes(l, values: [1, 1, 0.1, 0.1, 1], keyTimes: [0, 0.30, 0.37, 0.93, 1], duration: 1.8, phase: CGFloat(g) / 3)
                } else if pattern == 1 {
                    Anim.pulse(l, lo: 0.2, hi: 1, period: CFTimeInterval(r.range(2.6, 4.2)), phase: CGFloat(g) / 3)
                }
                container.addSublayer(dim)
            }
        }
        if !signLetters.isEmpty {
            let pad: CGFloat = 14
            let font = CTFontCreateWithName("AvenirNextCondensed-Heavy" as CFString, 11, nil)
            let sb = makeBitmap(signRect.width + pad * 2, signRect.height + pad * 2, scale: scale) { ctx in
                ctx.translateBy(x: pad - signRect.minX, y: pad - signRect.minY)
                ctx.setShadow(offset: .zero, blur: 5 * scale, color: signColor.with(0.95 * Light.lamp).cg)
                for _ in 0..<2 {
                    for (s, p) in signLetters { drawText(ctx, s, font: font, center: p, color: signColor) }
                }
                ctx.setStrokeColor(signColor.with(0.8).cg)
                ctx.setLineWidth(0.7)
                ctx.stroke(signRect.insetBy(dx: 1.2, dy: 1.2))
                ctx.setShadow(offset: .zero, blur: 0, color: nil)
                for (s, p) in signLetters { drawText(ctx, s, font: font, center: p, color: signColor.mix(.white, Env.isDay ? 0.1 : 0.72)) }
            }
            let l = imageLayer(sb, origin: P(signRect.minX + padX - pad, signRect.minY - pad))
            if r.chance(0.55) {
                Anim.keyframes(l, values: [1, 1, 0.3, 1, 0.5, 1, 1], keyTimes: [0, 0.86, 0.875, 0.9, 0.925, 0.95, 1],
                               duration: CFTimeInterval(r.range(6, 14)), phase: r.unit())
            }
            container.addSublayer(l)
        }
        return BuildingOut(layer: container, padX: padX, width: w)
    }
}
