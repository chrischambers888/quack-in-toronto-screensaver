import AppKit
import QuartzCore
import CoreText

/// The market when it is out of doors: a striped canvas awning on four poles, somebody in an apron, and the goods set
/// out in crates. The stall stands where the wooden chalet does in winter, and takes up the same room.
extension MarketArt {

    /// What there is to draw on a stall, worked out from the name on its board.
    private enum Goods {
        case fruit([UInt32], CGFloat, leaf: Bool)
        case corn, squash, greens, knits, cold, hot
        case flowers([UInt32])
        case jars([UInt32])
        case eggs([UInt32])
        case drinks([UInt32])
        case baked([UInt32])
    }

    private static func goods(_ name: String) -> Goods {
        func has(_ words: String...) -> Bool { words.contains { name.contains($0) } }
        // the made-up dishes first: a rhubarb tart is a tart before it is rhubarb
        if has("TART", "PIE", "BUN", "BREAD", "DOUGHNUT", "DONUT", "PANCAKE", "PASKA", "CAKE", "MOCHI", "PRETZEL", "ROLL") {
            if has("PUMPKIN") { return .baked([0xD0762A, 0xC86A24]) }
            if has("RHUBARB", "MOCHI", "CHERRY") { return .baked([0xE08A98, 0xD87888]) }
            if has("LEMON") { return .baked([0xF2D450, 0xF6DE70]) }
            if has("BREAD", "BUN", "PRETZEL", "PASKA") { return .baked([0xC8883C, 0xB87632]) }
            if has("SPIDER") { return .baked([0x6A4A9A, 0x3A2A44]) }
            return .baked([0xC8782A, 0xE0A040, 0x9A5A30])
        }
        if has("SYRUP", "HONEY", "JAM", "PICKLE", "TAFFY", "FUDGE", "CANDLE") {
            if has("JAM") { return .jars([0xB83048, 0x6A8A3A, 0x7A3A78, 0xD8882A]) }
            if has("PICKLE") { return .jars([0x7A9A3A, 0x8AA848]) }
            return .jars([0xD08A24, 0xE0A436, 0xB86E1C])
        }
        if has("CIDER", "LEMONADE", "JUICE", "BREW", "CHOCOLATE EGG") {
            if has("LEMON") { return .drinks([0xF4E070, 0xF2C8D0]) }
            if has("BREW", "JUICE") { return .drinks([0x7AC04A, 0x8A5AC0]) }
            if has("EGG") { return .eggs([0x6A3A22, 0xD8A83A, 0xC86A8A, 0x5A9AC0]) }
            return .drinks([0xC8842E, 0xB87426])
        }
        if has("ICE", "GELATO") { return .cold }
        if has("EGG", "CHICK") { return .eggs([0xF2A8BC, 0x8AC8E0, 0xF4DC70, 0xA8D88A, 0xC8A8E4]) }
        if has("CANDY APPLE") { return .fruit([0xD0182A, 0xE03040], 2.0, leaf: false) }
        if has("APPLE") { return .fruit([0xC82E2E, 0xD84A34, 0x9AB848, 0xC82E2E], 1.9, leaf: true) }
        if has("PEACH") { return .fruit([0xF2A050, 0xF0886A, 0xF6B860], 1.95, leaf: true) }
        if has("TOMATO PLANT", "SEED", "HERB", "FIDDLEHEAD", "ASPARAGUS") { return .greens }
        if has("TOMATO") { return .fruit([0xD83A2A, 0xE04E30, 0xE88A2E], 1.8, leaf: false) }
        if has("STRAWBERR") { return .fruit([0xD8283A, 0xE03A48], 1.25, leaf: true) }
        if has("CHERR", "CRANBERR") { return .fruit([0xA81C34, 0xC02840], 1.1, leaf: false) }
        if has("BLUEBERR") { return .fruit([0x3A4A8E, 0x4E62A8, 0x2E3A74], 1.0, leaf: false) }
        if has("GRAPE") { return .fruit([0x5A2E6E, 0x6E3E86, 0x46245A], 1.25, leaf: true) }
        if has("CORN") { return has("KETTLE") ? .hot : .corn }
        if has("SQUASH", "GOURD", "PUMPKIN") { return .squash }
        if has("TULIP") { return .flowers([0xE84A6A, 0xF4C040, 0xF07A3A, 0xF2B8CC]) }
        if has("DAFFODIL") { return .flowers([0xF6D83A, 0xF8E880]) }
        if has("SUNFLOWER") { return .flowers([0xF4B820, 0xF0A818]) }
        if has("LILAC", "SWEET PEA") { return .flowers([0xB08AD8, 0xC8A4E4, 0xE0B8E0]) }
        if has("WILLOW") { return .flowers([0xD8D4CC, 0xEAE6DE]) }
        if has("PEON", "ROSE", "PANS", "FLOWER") { return .flowers([0xE87A9A, 0xF4B4C4, 0xFBEFF0, 0xD04A78]) }
        if has("SOCK", "MITTEN", "BONNET", "KNIT", "WOOL") { return .knits }
        return .hot
    }

    /// The colour a thing has in the sun, or under the lamps of the stall when it is dark.
    private static func c(_ hex: UInt32, _ a: CGFloat = 1) -> RGBA { tint(RGBA(hex, a)) }
    private static func tint(_ col: RGBA) -> RGBA {
        switch Env.daypart {
        case .day: return Light.daylit(col)
        case .dawn, .dusk: return col.mix(RGBA(0x4A2A3A), 0.14).with(col.a)
        case .night: return col.mix(RGBA(0x2A1420), 0.24).with(col.a)
        }
    }

    static func canvasStall(at x: CGFloat, name: String, scale: CGFloat, rng: inout RNG) -> Placed {
        var r = rng.fork()
        let W: CGFloat = 86, pad: CGFloat = 14, apron: CGFloat = 26
        let accent = tint(r.pick(Env.dressing.market.accents)), cream = c(0xF6EEDC), wood = c(0x9A6C42), what = goods(name)
        let fx = FX()
        fx.offset = P(pad, apron)
        let bmp = makeBitmap(W + 2 * pad, apron + 106, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: pad, y: apron)
            drawPool(ctx, at: P(W / 2, -4), rx: 54, ry: 17, color: RGBA(0xFFD9A0), alpha: 0.6)
            if !Env.isNight { fillEllipse(ctx, R(-3, -4.5, W + 8, 8), RGBA(0x0A1020, 0.20 * Daylit.amount)) }      // its own shade

            // ---------------- the back cloth, and whoever is serving ----------------
            let back = accent.mix(cream, 0.62)
            vGradient(ctx, R(5, 0, W - 10, 64), [(0, back.scaled(0.9)), (0.55, back.scaled(0.8)), (1, back.scaled(0.52))])
            for i in 0..<9 { fillRect(ctx, R(8 + CGFloat(i) * 8.6, 0, 1.6, 64), RGBA(0x000008, 0.06)) }
            drawGlow(ctx, at: P(W / 2, 48), radius: 46, color: RGBA(0xFFCF8A), alpha: 0.5)
            seller(ctx, P(W * (r.chance(0.5) ? 0.27 : 0.73), 15), 37, shirt: r.pick([c(0xE8DCC4), c(0x5A86A8), c(0xC89040), c(0x8A5A78), c(0x5E8A62)]), apron: accent, rng: &r)
            for px: CGFloat in [3.6, W - 3.6] {
                fillRect(ctx, R(px - 1.2, 0, 2.4, 66), wood)
                fillRect(ctx, R(px + 0.3, 0, 0.9, 66), RGBA(0x000008, 0.22))
            }

            // ---------------- the table and what is on it ----------------
            for i in 0..<5 { standing(ctx, P(12.5 + CGFloat(i) * 15.2, 20), what, i, rng: &r) }
            fillRect(ctx, R(3, 17.6, W - 6, 2.6), wood.scaled(1.15))
            vGradient(ctx, R(4, 0, W - 8, 17.6), [(0, accent.scaled(0.66)), (1, accent.scaled(0.82))])
            for i in 0..<4 { crate(ctx, P(6.4 + CGFloat(i) * 18.6, 2.6), what, rng: &r) }
            for i in 0..<2 {                                                     // the prices, in chalk
                let tag = P(24.4 + CGFloat(i) * 37.2, 14.4)
                strokeLine(ctx, [P(tag.x, tag.y - 3), P(tag.x, tag.y + 1)], wood.scaled(0.6), 0.5)
                fillRect(ctx, R(tag.x - 3.2, tag.y, 6.4, 4.6), c(0x2A3438))
                drawLabel(ctx, r.pick(["$3", "$4", "$5", "2/$7"]), font: makeFont("ChalkboardSE-Bold", 3.1), center: P(tag.x, tag.y + 2.3), color: cream)
            }

            // ---------------- the awning ----------------
            vGradient(ctx, R(4.8, 42, W - 9.6, 18), [(0, RGBA(0x000008, 0)), (1, RGBA(0x000008, 0.34))])           // shade beneath it
            let eave: CGFloat = 60.5, ridge: CGFloat = 87, n = 11
            func stripe(_ i: Int) -> RGBA { i % 2 == 0 ? accent : cream }
            for i in 0..<n {
                func edge(_ k: Int, _ up: Bool) -> CGFloat { let t = CGFloat(k) / CGFloat(n); return up ? lerp(9, W - 9, t) : lerp(-5, W + 5, t) }
                fillPoly(ctx, [P(edge(i, false), eave), P(edge(i + 1, false) + 0.2, eave), P(edge(i + 1, true) + 0.2, ridge), P(edge(i, true), ridge)], stripe(i))
            }
            clipped(ctx, to: [P(-5, eave), P(W + 5, eave), P(W - 9, ridge), P(9, ridge)]) {
                vGradient(ctx, R(-5, eave, W + 10, ridge - eave), [(0, RGBA(0x000008, 0.16)), (0.5, RGBA(0x000008, 0.02)), (1, RGBA(0xFFFFFF, 0.12))])
                for i in 1..<5 {                                                 // the cloth sags between its ribs
                    let t = CGFloat(i) / 5
                    strokeLine(ctx, [P(lerp(-5, W + 5, t), eave), P(lerp(9, W - 9, t), ridge)], RGBA(0x000008, 0.13), 0.6)
                }
            }
            fillRound(ctx, R(8, ridge - 1, W - 16, 2.6), 1.3, accent.scaled(0.8))
            let wide = (W + 10) / CGFloat(n)
            for i in 0..<n {                                                     // the scalloped edge
                let sx = -5 + CGFloat(i) * wide
                fillRect(ctx, R(sx, eave - 2.4, wide + 0.1, 2.6), stripe(i).scaled(0.86))
                ctx.saveGState()
                ctx.clip(to: R(sx, eave - 6.4, wide + 0.1, 4.1))
                fillEllipse(ctx, R(sx, eave - 5.9, wide, 7), stripe(i).scaled(0.86))
                ctx.restoreGState()
            }
            drawSnow(ctx, along: [P(-5, eave + 1), P(8, ridge + 1.4), P(W - 8, ridge + 1.4), P(W + 5, eave + 1)], thick: 5, color: snow, seed: r.next(), highlight: true)

            // ---------------- the board ----------------
            let board = R(8, 64.6, W - 16, 12)
            fillRound(ctx, board.offsetBy(dx: 0.8, dy: -1), 2, RGBA(0x000008, 0.25))
            fillRound(ctx, board, 2, cream)
            fillRound(ctx, board.insetBy(dx: 0.9, dy: 0.9), 1.4, accent.scaled(0.7))
            drawLabel(ctx, name, font: fittedFont("Rockwell-Bold", name, maxWidth: board.width - 7, maxSize: 7.6), center: P(board.midX, board.midY), color: cream)
            fx.string(ctx, [P(-4, eave - 6.6), P(W + 4, eave - 6.6)], sag: 2.2, spacing: 5.2, span: 32, colors: FX.warmWhite, rad: 1.0)
        }
        return [(1, fx.finish(bmp, scale: scale, rng: &r).placed(at: P(x - pad, -apron)))]
    }

    /// Somebody with a stall to mind, seen from the apron up.
    private static func seller(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, shirt: RGBA, apron: RGBA, rng r: inout RNG) {
        let skin = r.pick([c(0xF0C8A4), c(0xD8A078), c(0xA8704A), c(0x7A4C32)]), hair = r.pick([c(0x3A2A22), c(0x6A4428), c(0xC8C0B8), c(0x1E1A1C)])
        let u = h / 37
        ctx.setLineCap(.round)
        for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * 7 * u, b.y + 20 * u), P(b.x + s * 9.4 * u, b.y + 11 * u), P(b.x + s * 5.6 * u, b.y + 6 * u)], shirt.scaled(0.84), 3.8 * u) }
        ctx.setLineCap(.butt)
        fillRound(ctx, R(b.x - 7.8 * u, b.y, 15.6 * u, 24 * u), 5 * u, shirt)
        fillRound(ctx, R(b.x - 5 * u, b.y, 10 * u, 17.5 * u), 1.4 * u, apron)
        fillRect(ctx, R(b.x - 3 * u, b.y + 5 * u, 6 * u, 0.6 * u), apron.scaled(0.7))
        for s: CGFloat in [-1, 1] { strokeLine(ctx, [P(b.x + s * 4.4 * u, b.y + 17 * u), P(b.x + s * 3 * u, b.y + 23.6 * u)], apron, 1.1 * u) }
        fillRect(ctx, R(b.x - 1.8 * u, b.y + 22.6 * u, 3.6 * u, 4 * u), skin.scaled(0.86))
        fillCircle(ctx, P(b.x, b.y + 30 * u), 5.2 * u, skin)
        let hat = r.chance(0.55), straw = c(0xE4C888)
        ctx.saveGState()
        ctx.clip(to: R(b.x - 7 * u, b.y + 31.2 * u, 14 * u, 8 * u))
        fillCircle(ctx, P(b.x, b.y + 30.4 * u), 5.6 * u, hat ? straw : hair)
        ctx.restoreGState()
        if hat {
            fillEllipse(ctx, R(b.x - 9.4 * u, b.y + 30.6 * u, 18.8 * u, 2.5 * u), straw)
            fillRect(ctx, R(b.x - 5.4 * u, b.y + 32.3 * u, 10.8 * u, 1.3 * u), apron)
        } else {
            for s: CGFloat in [-1, 1] { fillEllipse(ctx, R(b.x + (s * 4.9 - 1.1) * u, b.y + 27.6 * u, 2.2 * u, 5 * u), hair) }
        }
        for s: CGFloat in [-1, 1] { fillCircle(ctx, P(b.x + s * 1.9 * u, b.y + 29.6 * u), 0.55 * u, c(0x1A1416)) }
        ctx.setStrokeColor(c(0x8A3A34).cg)
        ctx.setLineWidth(0.55 * u)
        ctx.addArc(center: P(b.x, b.y + 28.4 * u), radius: 1.7 * u, startAngle: -.pi * 0.82, endAngle: -.pi * 0.18, clockwise: false)
        ctx.strokePath()
        for s: CGFloat in [-1, 1] { fillCircle(ctx, P(b.x + s * 3.3 * u, b.y + 28 * u), 0.9 * u, c(0xE88A80, 0.45)) }
    }

    /// A crate tipped forward so that you see what is in it. `o` is its bottom left corner.
    private static func crate(_ ctx: CGContext, _ o: CGPoint, _ what: Goods, rng r: inout RNG) {
        let rc = R(o.x, o.y, 16.6, 12.4), slat = c(0xBE9260), dark = c(0x4E3420)
        fillRect(ctx, rc, slat.scaled(0.74))
        let inside = R(rc.minX + 1, rc.minY + 3.4, rc.width - 2, rc.height - 4.2)
        fillRect(ctx, inside, dark)
        ctx.saveGState()
        ctx.clip(to: R(inside.minX, inside.minY, inside.width, inside.height + 2.4))
        switch what {
        case let .fruit(colors, s, leaf):
            heap(ctx, inside, s) { p, k in
                let col = c(colors[k % colors.count])
                fillCircle(ctx, p, s, col.scaled(0.72))
                fillCircle(ctx, P(p.x - s * 0.1, p.y + s * 0.12), s * 0.86, col)
                fillCircle(ctx, P(p.x - s * 0.32, p.y + s * 0.36), s * 0.24, RGBA(0xFFFFFF, 0.5))
                if leaf && k % 3 == 0 { fillEllipse(ctx, R(p.x, p.y + s * 0.5, s * 0.9, s * 0.42), c(0x5A9440)) }
            }
        case let .eggs(colors):
            heap(ctx, inside, 1.9) { p, k in
                let col = c(colors[k % colors.count])
                fillEllipse(ctx, R(p.x - 1.5, p.y - 1.9, 3, 3.9), col)
                fillRect(ctx, R(p.x - 1.35, p.y - 0.3, 2.7, 0.7), col.mix(.white, 0.6))
                fillCircle(ctx, P(p.x - 0.5, p.y + 1.1), 0.35, RGBA(0xFFFFFF, 0.6))
            }
        case let .flowers(colors):
            fillRect(ctx, inside, c(0x3E7A3E))
            heap(ctx, inside, 1.8) { p, k in bloom(ctx, P(p.x + 0.4, p.y), 1.7, c(colors[k % colors.count]), c(0xF2C84A)) }
        case .greens:
            fillRect(ctx, inside, c(0x5A3E2A))
            heap(ctx, inside, 1.9) { p, k in
                for a in 0..<5 {
                    let t = CGFloat(a) / 4 * .pi
                    strokeLine(ctx, [P(p.x, p.y - 1.4), P(p.x + cos(t) * 1.7, p.y - 0.2 + sin(t) * 2)], c(k % 2 == 0 ? 0x5EA648 : 0x86C058), 0.85)
                }
            }
        case .corn:
            for row in 0..<2 {
                for i in 0..<6 { cob(ctx, P(inside.minX + 1.6 + CGFloat(i) * 2.6, inside.minY + 0.4 + CGFloat(row) * 3.8), 5.4) }
            }
        case .squash:
            let all: [UInt32] = [0xE07A20, 0xD8A848, 0x4E7A3E, 0xE8C868, 0xD8601C]
            heap(ctx, inside, 2.7) { p, k in gourd(ctx, P(p.x, p.y - 2.1), 2.9, c(all[k % all.count])) }
        case let .jars(colors):
            heap(ctx, inside, 1.9) { p, k in jarTop(ctx, p, 1.7, c(colors[k % colors.count])) }
        case let .drinks(colors):
            for i in 0..<5 { bottle(ctx, P(inside.minX + 1.8 + CGFloat(i) * 2.8, inside.minY), 9, c(colors[i % colors.count])) }
        case let .baked(colors):
            fillRect(ctx, inside, cream())
            heap(ctx, inside, 2.0) { p, k in
                fillEllipse(ctx, R(p.x - 1.9, p.y - 1.5, 3.8, 3), c(0xB87834))
                fillEllipse(ctx, R(p.x - 1.4, p.y - 0.9, 2.8, 2.1), c(colors[k % colors.count]))
                fillEllipse(ctx, R(p.x - 0.9, p.y + 0.2, 1, 0.6), RGBA(0xFFFFFF, 0.35))
            }
        case .cold:
            fillRect(ctx, inside, c(0xDCEEF4))
            let tubs: [UInt32] = [0xF2A8BC, 0xFBF2DC, 0x9AD4B8, 0x7A4A32]
            for i in 0..<4 { fillEllipse(ctx, R(inside.minX + 0.3 + CGFloat(i) * 3.6, inside.minY + 1.2, 3.4, 5.4), c(tubs[i])); fillEllipse(ctx, R(inside.minX + 0.9 + CGFloat(i) * 3.6, inside.minY + 4, 1.6, 1.4), RGBA(0xFFFFFF, 0.4)) }
        case .hot:
            fillRect(ctx, inside, cream())
            for i in 0..<30 {                                                    // something golden, in strips
                let p = P(r.range(inside.minX, inside.maxX), r.range(inside.minY, inside.maxY)), a = r.range(0, .pi)
                strokeLine(ctx, [p, P(p.x + cos(a) * 3, p.y + sin(a) * 2.2)], c(i % 3 == 0 ? 0xE0A03A : 0xF0C050), 0.9)
            }
        case .knits:
            let wools: [UInt32] = [0xC8643A, 0x3A7A8C, 0xE0B04A, 0x7A4A78]
            for row in 0..<2 {
                for i in 0..<4 { fillRound(ctx, R(inside.minX + 0.2 + CGFloat(i) * 3.6, inside.minY + 0.3 + CGFloat(row) * 4, 3.3, 3.7), 0.8, c(wools[(i + row) % 4])); fillRect(ctx, R(inside.minX + 0.2 + CGFloat(i) * 3.6, inside.minY + 1.8 + CGFloat(row) * 4, 3.3, 0.7), cream()) }
            }
        }
        vGradient(ctx, inside, [(0, RGBA(0x000008, 0.16)), (0.5, RGBA(0x000008, 0))])
        ctx.restoreGState()
        for y in [rc.minY, rc.minY + 1.75] { fillRect(ctx, R(rc.minX, y, rc.width, 1.45), slat) }
        fillRect(ctx, R(rc.minX, rc.minY + 1.45, rc.width, 0.3), dark)
        for px in [rc.minX, rc.maxX - 1.1] { fillRect(ctx, R(px, rc.minY, 1.1, rc.height - 0.6), slat.scaled(1.08)) }
    }

    private static func cream() -> RGBA { c(0xF6EEDC) }

    /// Calls `put` for each place in a heap of round things filling `rc`, back row first.
    private static func heap(_ ctx: CGContext, _ rc: CGRect, _ s: CGFloat, _ put: (CGPoint, Int) -> Void) {
        let rows = max(2, Int((rc.height + s) / (s * 1.5)))
        var k = 0
        for row in (0..<rows).reversed() {
            var x = rc.minX + (row % 2 == 0 ? s * 0.8 : s * 1.75)
            while x < rc.maxX {
                put(P(x, rc.minY + s * 0.8 + CGFloat(row) * s * 1.5), k &* 7 &+ row)
                x += s * 1.9
                k += 1
            }
        }
    }

    /// Something standing up on the table behind the crates.
    private static func standing(_ ctx: CGContext, _ b: CGPoint, _ what: Goods, _ i: Int, rng r: inout RNG) {
        func basket(_ w: CGFloat, _ h: CGFloat) {
            fillPoly(ctx, [P(b.x - w * 0.42, b.y), P(b.x + w * 0.42, b.y), P(b.x + w * 0.5, b.y + h), P(b.x - w * 0.5, b.y + h)], c(0xB08048))
            for j in 1..<3 { fillRect(ctx, R(b.x - w * 0.46, b.y + h * CGFloat(j) / 3, w * 0.92, 0.5), c(0x7A5228)) }
            fillRect(ctx, R(b.x - w * 0.53, b.y + h - 0.6, w * 1.06, 1), c(0xCBA064))
        }
        switch what {
        case let .fruit(colors, s, _):
            for (j, p) in [P(-3, 5), P(0, 5), P(3, 5), P(-1.6, 7.4), P(1.6, 7.4), P(0, 9.4)].enumerated() {
                let q = P(b.x + p.x, b.y + p.y), rad = max(1.5, s * 1.05), col = c(colors[(j + i) % colors.count])
                fillCircle(ctx, q, rad, col.scaled(0.75))
                fillCircle(ctx, P(q.x - 0.15, q.y + 0.2), rad * 0.86, col)
                fillCircle(ctx, P(q.x - 0.5, q.y + 0.6), 0.4, RGBA(0xFFFFFF, 0.5))
            }
            basket(10, 5)
        case let .eggs(colors):
            for j in 0..<5 { fillEllipse(ctx, R(b.x - 4.6 + CGFloat(j) * 1.9, b.y + 3 + (j % 2 == 0 ? 0 : 1.2), 2.8, 3.8), c(colors[(j + i) % colors.count])) }
            basket(10, 4.4)
        case let .flowers(colors):
            for j in 0..<9 {
                let a = (CGFloat(j % 5) - 2) * 0.24 + r.range(-0.08, 0.08), len = r.range(9, 14), tip = P(b.x + sin(a) * len, b.y + 4 + cos(a) * len)
                strokeLine(ctx, [P(b.x, b.y + 5), tip], c(0x4E8E42), 0.7)
                bloom(ctx, tip, r.range(1.9, 2.5), c(colors[(j + i) % colors.count]), c(0xF2C84A))
            }
            for s: CGFloat in [-1, 1] { fillEllipse(ctx, R(b.x + s * 3 - 1.7, b.y + 6, 3.4, 5), c(0x5E9E4A)) }
            fillPoly(ctx, [P(b.x - 3.2, b.y), P(b.x + 3.2, b.y), P(b.x + 4.1, b.y + 7.4), P(b.x - 4.1, b.y + 7.4)], c(0xA9B8C0))
            fillRect(ctx, R(b.x - 4.2, b.y + 6.5, 8.4, 1), c(0xDCE6EA))
        case .greens:
            for j in 0..<9 {
                let a = (CGFloat(j) - 4) * 0.26, len = r.range(5.5, 9)
                strokeLine(ctx, [P(b.x, b.y + 4), P(b.x + sin(a) * len, b.y + 4 + cos(a) * len)], c(j % 2 == 0 ? 0x5EA648 : 0x86C058), 1.1)
                fillEllipse(ctx, R(b.x + sin(a) * len - 1.1, b.y + 3.2 + cos(a) * len, 2.2, 2), c(j % 2 == 0 ? 0x6EB654 : 0x94CC62))
            }
            fillPoly(ctx, [P(b.x - 2.4, b.y), P(b.x + 2.4, b.y), P(b.x + 3.2, b.y + 5), P(b.x - 3.2, b.y + 5)], c(0xC06A3E))
            fillRect(ctx, R(b.x - 3.5, b.y + 4.3, 7, 1.2), c(0xD07E50))
        case .corn:
            for j in 0..<5 { cob(ctx, P(b.x - 3.8 + CGFloat(j) * 1.9, b.y + 2 + (j % 2 == 0 ? 0 : 1.4)), 9) }
            basket(10.4, 5)
        case .squash:
            gourd(ctx, b, [5.4, 4.2, 5, 3.8, 5.2][i % 5], c([0xE07A20, 0xD8A848, 0xE88A28, 0x5E8A48, 0xE07A20][i % 5]))
        case let .jars(colors):
            for (dx, dy) in [(-2.5, 0), (2.5, 0), (0, 5.9)] as [(CGFloat, CGFloat)] {
                let col = c(colors[(i + Int(dx + 3)) % colors.count]), j = R(b.x + dx - 2.1, b.y + dy, 4.2, 4.8)
                fillRound(ctx, j, 0.8, col)
                fillRect(ctx, R(j.minX + 0.5, j.minY + 1.1, j.width - 1, 2.1), cream())
                fillRect(ctx, R(j.minX + 0.3, j.maxY, j.width - 0.6, 1), c(0xD8C8A0))
                fillRect(ctx, R(j.minX + 0.4, j.minY + 0.4, 0.5, 4), RGBA(0xFFFFFF, 0.5))
            }
        case let .drinks(colors):
            if i == 2 {                                                          // a glass barrel with a tap
                let col = c(colors[0])
                fillRound(ctx, R(b.x - 4.4, b.y + 2.4, 8.8, 11), 1.8, RGBA(0xF0F8FA, 0.55))
                fillRound(ctx, R(b.x - 3.9, b.y + 2.8, 7.8, 8.2), 1.4, col)
                fillRect(ctx, R(b.x - 3.4, b.y + 3.4, 1, 8.6), RGBA(0xFFFFFF, 0.5))
                fillRect(ctx, R(b.x - 4.6, b.y + 13, 9.2, 1.4), c(0x8A8E90))
                fillRect(ctx, R(b.x - 0.6, b.y + 2.2, 1.2, 2), c(0x8A8E90))
                fillRect(ctx, R(b.x - 3.6, b.y, 7.2, 2.6), c(0x9A6C42))
            } else {
                for dx: CGFloat in [-3, 0, 3] { bottle(ctx, P(b.x + dx, b.y), 10.5, c(colors[(i + Int(dx + 3)) % colors.count])) }
            }
        case let .baked(colors):
            fillRect(ctx, R(b.x - 0.6, b.y, 1.2, 4), cream())                    // a cake stand, and a cloth-lined basket
            fillEllipse(ctx, R(b.x - 2.6, b.y - 0.4, 5.2, 1.4), cream())
            fillEllipse(ctx, R(b.x - 6, b.y + 3.4, 12, 1.9), cream())
            if i % 2 == 0 {
                fillPoly(ctx, [P(b.x - 4.3, b.y + 4.6), P(b.x + 4.3, b.y + 4.6), P(b.x + 5.1, b.y + 6.8), P(b.x - 5.1, b.y + 6.8)], c(0xB87834))
                fillEllipse(ctx, R(b.x - 5.1, b.y + 5.9, 10.2, 2.6), c(0xD8A050))
                fillEllipse(ctx, R(b.x - 3.9, b.y + 6.5, 7.8, 1.7), c(colors[i % colors.count]))
            } else {
                for (dx, dy) in [(-3, 4.6), (0, 4.6), (3, 4.6), (-1.5, 6.8), (1.5, 6.8)] as [(CGFloat, CGFloat)] {
                    fillEllipse(ctx, R(b.x + dx - 1.7, b.y + dy, 3.4, 2.7), c(0xB87834))
                    fillEllipse(ctx, R(b.x + dx - 1.2, b.y + dy + 1, 2.4, 1.5), c(colors[(i + Int(dy)) % colors.count]))
                }
            }
        case .cold:
            let scoops: [UInt32] = [0xF2A8BC, 0xFBF2DC, 0x9AD4B8, 0x8A5A40, 0xF4D070]
            fillPoly(ctx, [P(b.x, b.y + 0.4), P(b.x + 2.5, b.y + 7.4), P(b.x - 2.5, b.y + 7.4)], c(0xD8A052))
            fillCircle(ctx, P(b.x, b.y + 8.8), 2.9, c(scoops[i % 5]))
            fillCircle(ctx, P(b.x + 0.2, b.y + 12.2), 2.4, c(scoops[(i + 2) % 5]))
            fillCircle(ctx, P(b.x - 0.8, b.y + 9.8), 0.8, RGBA(0xFFFFFF, 0.45))
        case .hot:
            fillPoly(ctx, [P(b.x - 2.6, b.y), P(b.x + 2.6, b.y), P(b.x + 3.9, b.y + 5.4), P(b.x - 3.9, b.y + 5.4)], cream())
            fillRect(ctx, R(b.x - 3.3, b.y + 2.3, 6.6, 1.2), c(0xC8643A))
            for j in 0..<6 { fillCircle(ctx, P(b.x - 2.8 + CGFloat(j) * 1.1, b.y + 5.8 + (j % 2 == 0 ? 0 : 0.9)), 1.05, c(j % 2 == 0 ? 0xE8B448 : 0xD8953A)) }
            strokeLine(ctx, [P(b.x, b.y + 8.4), P(b.x + 1.1, b.y + 10.6), P(b.x - 0.7, b.y + 12.8), P(b.x + 0.5, b.y + 14.8)], RGBA(0xFFFFFF, 0.35), 0.6)
        case .knits:
            let wools: [UInt32] = [0xC8643A, 0x3A7A8C, 0xE0B04A, 0x7A4A78, 0x5E8A62]
            for j in 0..<4 {
                fillRound(ctx, R(b.x - 4.6, b.y + CGFloat(j) * 2.4, 9.2, 2.3), 0.9, c(wools[(i + j) % 5]))
                for s in 0..<4 { fillRect(ctx, R(b.x - 3.8 + CGFloat(s) * 2.2, b.y + CGFloat(j) * 2.4 + 0.9, 1, 0.5), cream()) }
            }
        }
    }

    private static func bloom(_ ctx: CGContext, _ p: CGPoint, _ s: CGFloat, _ col: RGBA, _ eye: RGBA) {
        for a in 0..<5 {
            let t = CGFloat(a) / 5 * 2 * .pi + 0.3
            fillCircle(ctx, P(p.x + cos(t) * s * 0.55, p.y + sin(t) * s * 0.55), s * 0.52, a < 3 ? col : col.scaled(0.84))
        }
        fillCircle(ctx, p, s * 0.32, eye)
    }

    private static func cob(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        fillEllipse(ctx, R(b.x - h * 0.17, b.y + h * 0.12, h * 0.34, h * 0.9), c(0xF2C83A))
        for k in 0..<4 { fillRect(ctx, R(b.x - h * 0.12, b.y + h * (0.36 + 0.14 * CGFloat(k)), h * 0.24, h * 0.04), c(0xD8A428)) }
        fillPoly(ctx, [P(b.x, b.y), P(b.x - h * 0.25, b.y + h * 0.56), P(b.x - h * 0.02, b.y + h * 0.3)], c(0x6EA848))
        fillPoly(ctx, [P(b.x, b.y), P(b.x + h * 0.25, b.y + h * 0.56), P(b.x + h * 0.02, b.y + h * 0.3)], c(0x8ABE5A))
    }

    private static func gourd(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, _ col: RGBA) {
        for (dx, w, k) in [(-0.52, 0.9, 0.78), (0.52, 0.9, 0.7), (-0.24, 1.0, 0.94), (0.28, 1.0, 0.86), (0, 0.9, 1.04)] as [(CGFloat, CGFloat, CGFloat)] {
            fillEllipse(ctx, R(b.x + dx * s - w * s * 0.5, b.y, w * s, s * 1.5), col.scaled(k))
        }
        fillPoly(ctx, [P(b.x - s * 0.12, b.y + s * 1.4), P(b.x + s * 0.14, b.y + s * 1.4), P(b.x + s * 0.26, b.y + s * 1.86), P(b.x + s * 0.04, b.y + s * 1.84)], c(0x6A7A3A))
    }

    private static func jarTop(_ ctx: CGContext, _ p: CGPoint, _ s: CGFloat, _ col: RGBA) {
        fillRound(ctx, R(p.x - s, p.y - s, s * 2, s * 1.7), s * 0.3, col)
        fillRect(ctx, R(p.x - s * 0.7, p.y - s * 0.6, s * 1.4, s * 0.7), cream())
        fillRect(ctx, R(p.x - s * 0.86, p.y + s * 0.6, s * 1.72, s * 0.42), c(0xD8C8A0))
    }

    private static func bottle(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ col: RGBA) {
        fillRound(ctx, R(b.x - h * 0.13, b.y, h * 0.26, h * 0.68), h * 0.06, col)
        fillRect(ctx, R(b.x - h * 0.05, b.y + h * 0.62, h * 0.1, h * 0.28), col.scaled(0.9))
        fillRect(ctx, R(b.x - h * 0.07, b.y + h * 0.88, h * 0.14, h * 0.1), c(0xC8C0B0))
        fillRect(ctx, R(b.x - h * 0.13, b.y + h * 0.2, h * 0.26, h * 0.24), cream())
        fillRect(ctx, R(b.x - h * 0.1, b.y + h * 0.05, h * 0.03, h * 0.56), RGBA(0xFFFFFF, 0.5))
    }
}
