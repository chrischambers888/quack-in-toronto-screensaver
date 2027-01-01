import AppKit
import QuartzCore
import CoreText

/// The storefronts: two- to four-storey brick shop buildings of the kind that line Queen,
/// King and Yonge, every window dressed for the time of year.
enum ShopArt {

    static let apron: CGFloat = 30                  // lit sidewalk below the building line
    static let snow = RGBA(0xDCE6FB)
    /// The inside of a lit window: lamplight after dark, and a cool, pale room with the sun outside.
    static var glassStops: [(CGFloat, RGBA)] {
        func c(_ night: UInt32, _ day: UInt32) -> RGBA { Env.isDay ? Daylit.near(RGBA(night), RGBA(day)) : RGBA(night) }
        return [(0, c(0xFFC56B, 0xDCCFB8)), (0.45, c(0xFFE3A6, 0xF0E7D6)), (1, c(0xFFD488, 0xC6CAC8))]
    }

    enum Display { case tree, toys, bakery, books, fashion, cafe, flowers, hockey, gifts, pub }

    struct Shop {
        let name: String
        let kind: Display
        let font: String
        /// What it really sells, if that is not what its kind usually does. Only looked at out of the Christmas season.
        var goods = Goods.usual
    }
    enum Goods { case usual, records, cheese, sports, hardware, souvenirs }

    /// Every shop in town. A couple of them change their signs when the snow has gone.
    static var shops: [Shop] { Env.season == .winter ? all : all.map { mild[$0.name] ?? $0 } }

    private static let mild: [String: Shop] = [
        "THE BEACHES KNITS": Shop(name: "THE BEACHES CLOTHIERS", kind: .fashion, font: "Futura-Medium"),
        "SKATES SHARPENED": Shop(name: "RIVERDALE SPORTS", kind: .hockey, font: "Rockwell-Bold", goods: .sports),
    ]
    private static let all: [Shop] = [
        Shop(name: "QUEEN ST. BAKERY", kind: .bakery, font: "Didot-Bold"),
        Shop(name: "QUACK'S SNACKS", kind: .bakery, font: "Rockwell-Bold"),
        Shop(name: "KENSINGTON CAFÉ", kind: .cafe, font: "Futura-Medium"),
        Shop(name: "ANNEX BOOKS", kind: .books, font: "Baskerville-Bold"),
        Shop(name: "YONGE ST. TOYS", kind: .toys, font: "AmericanTypewriter-Bold"),
        Shop(name: "HOGTOWN PUB", kind: .pub, font: "Rockwell-Bold"),
        Shop(name: "Rosedale Chocolates", kind: .gifts, font: "SnellRoundhand-Black"),
        Shop(name: "LESLIEVILLE FLOWERS", kind: .flowers, font: "GillSans-Bold"),
        Shop(name: "THE HOCKEY SHOP", kind: .hockey, font: "AvenirNextCondensed-Heavy"),
        Shop(name: "MAPLE & PINE", kind: .tree, font: "Didot-Bold"),
        Shop(name: "BUTTER TART CO.", kind: .bakery, font: "Rockwell-Bold"),
        Shop(name: "DOUBLE DOUBLE COFFEE", kind: .cafe, font: "AvenirNextCondensed-Heavy"),
        Shop(name: "JUNCTION TOY CO.", kind: .toys, font: "GillSans-Bold"),
        Shop(name: "PARKDALE RECORDS", kind: .gifts, font: "Futura-Medium", goods: .records),
        Shop(name: "BLOOR ST. BOOKS", kind: .books, font: "Didot-Bold"),
        Shop(name: "THE 6IX GIFTS", kind: .tree, font: "GillSans-Bold", goods: .souvenirs),
        Shop(name: "RONCY PIEROGI", kind: .pub, font: "AmericanTypewriter-Bold"),
        Shop(name: "THE BEACHES KNITS", kind: .fashion, font: "Futura-Medium"),
        Shop(name: "OSSINGTON ROASTERS", kind: .cafe, font: "Copperplate-Bold"),
        Shop(name: "Danforth Sweets", kind: .bakery, font: "SnellRoundhand-Black"),
        Shop(name: "SKATES SHARPENED", kind: .hockey, font: "Rockwell-Bold"),
        Shop(name: "ST. CLAIR HARDWARE", kind: .tree, font: "AmericanTypewriter-Bold", goods: .hardware),
        Shop(name: "LITTLE ITALY PIZZA", kind: .pub, font: "AvenirNextCondensed-Heavy"),
        Shop(name: "CABBAGETOWN CHEESE", kind: .bakery, font: "Baskerville-Bold", goods: .cheese),
        Shop(name: "PEAMEAL & EGGS", kind: .cafe, font: "GillSans-Bold"),
    ]

    // MARK: - A whole building

    static func building(_ rng: inout RNG, shop: Shop, scale: CGFloat) -> ArtOut {
        var r = rng.fork()
        let floors = r.pick([1, 2, 2, 2, 3, 3])
        let bays = r.int(2, 4)
        let bayW = r.range(31, 40)
        let W = (CGFloat(bays) * bayW + 14).rounded()
        let shopH: CGFloat = 54
        let floorH = r.range(28, 32)
        let bodyH = shopH + CGFloat(floors) * floorH + 7
        enum Roof { case cornice, mansard, pediment }
        let roofKind: Roof = (floors <= 2 && r.chance(0.36)) ? .mansard : (r.chance(0.32) ? .pediment : .cornice)
        let roofH: CGFloat = roofKind == .mansard ? 31 : (roofKind == .pediment ? 17 : 8)
        let padX: CGFloat = 16

        let bricks = [RGBA(0x5C2A2C), RGBA(0x4C2428), RGBA(0x6A3A2E), RGBA(0x6B5842), RGBA(0x4A4E66),
                      RGBA(0x353B58), RGBA(0x5A4A52), RGBA(0x3E3440), RGBA(0x70604E), RGBA(0x5E2E36)]
        // the same bricks in the sun, in the same order
        let sunny = [RGBA(0xA9543F), RGBA(0x8E4A3A), RGBA(0xBA6C4C), RGBA(0xC4A47C), RGBA(0x8D99A6),
                     RGBA(0x62788F), RGBA(0x9E8A86), RGBA(0x74646E), RGBA(0xCBB694), RGBA(0xA04E48)]
        let brick = r.int(0, bricks.count - 1), shade = r.range(0.92, 1.1), sun = Daylit.amount
        let wall = Daylit.near(bricks[brick].scaled(shade), sunny[brick].scaled(shade))
        let trims = [RGBA(0x1E4A36), RGBA(0x6A1E28), RGBA(0x1F2E5C), RGBA(0x16161C), RGBA(0x1D5560), RGBA(0x6E501A), RGBA(0x4A2A1A)]
        let trim = r.pick(trims)
        let trimDark = trim.scaled(0.62)
        let stoneC = Daylit.near(bricks[brick].scaled(shade).mix(RGBA(0xC8C0B4), 0.45), sunny[brick].mix(RGBA(0xE0D8C8), 0.72))
        let ink = Env.isDay ? Daylit.near(wall, RGBA(0xF0EBE0)) : wall.scaled(0.45)       // the window frames: painted white, it turns out
        let theme = r.pick(Env.dressing.uppers)       // what the upstairs windows are dressed with
        let arched = r.chance(0.5)
        let shutters = !arched && r.chance(0.3)
        let lightScheme = r.pick([FX.festive, FX.festive, FX.warmWhite, FX.pair, FX.pair])

        scaleHint = scale
        var doorMark: CGFloat = 0
        var paneMarks: [CGFloat] = []
        let fx = FX()
        fx.offset = P(padX, apron)
        let bmp = makeBitmap(W + 2 * padX, apron + bodyH + roofH + 44, scale: scale, tone: Light.near) { ctx in
            ctx.translateBy(x: padX, y: apron)

            // ---------------- walls ----------------
            vGradient(ctx, R(0, 0, W, bodyH), [(0, wall.mix(RGBA(0xFFB870), 0.26 * (1 - sun))), (0.3, wall), (1, wall.mix(RGBA(0x1A2450), 0.36 * (1 - sun)).scaled(lerp(0.9, 1, sun)))])
            ctx.setFillColor(RGBA(0x000008, 0.075).cg)                          // brick courses
            var by: CGFloat = shopH + 2
            while by < bodyH {
                ctx.fill(R(0, by, W, 0.45))
                by += 3.1
            }
            fillRect(ctx, R(0, 0, 2, bodyH), Env.isDay ? RGBA(0xFFFFFF, 0.14) : RGBA(0xAAB8FF, 0.10))
            fillRect(ctx, R(W - 3, 0, 3, bodyH), RGBA(0x000008, 0.28))

            // ---------------- upper floors ----------------
            let winW = min(15, bayW * 0.42), winH = floorH * 0.6
            var darkWins: [CGRect] = []
            var wr = RNG(r.next())
            for f in 0..<floors {
                let fy = shopH + 7 + CGFloat(f) * floorH
                fillRect(ctx, R(0, fy - 1.3, W, 1.6), stoneC.with(0.45))
                for b in 0..<bays {
                    let cxb = 7 + bayW * (CGFloat(b) + 0.5)
                    let rc = R(cxb - winW / 2, fy + floorH * 0.17, winW, winH)
                    let on = r.chance(0.64 * max(0.2, Light.lit))
                    let c = r.pick(BuildingArt.warm)
                    fillRect(ctx, rc.insetBy(dx: -1.4, dy: -1.2), stoneC.with(0.6))
                    let head = R(rc.minX, rc.maxY - winW * 0.34, winW, winW * 0.68)
                    if arched { fillEllipse(ctx, head.insetBy(dx: -1.4, dy: -1.3), stoneC.with(0.6)) }
                    if on { drawGlow(ctx, at: P(rc.midX, rc.midY), radius: winH * 1.5, color: c, alpha: 0.2) }
                    if on || Env.isNight {
                        let glass = on ? (Env.isDay ? Daylit.near(c, RGBA(0xE9DCC0)) : c).with(0.94) : RGBA(0x141C3A)
                        fillRect(ctx, rc, glass)
                        if arched { fillEllipse(ctx, head, glass) }
                    } else {
                        ctx.saveGState()
                        ctx.addRect(rc)
                        ctx.clip()
                        Daylit.pane(ctx, R(rc.minX, rc.minY, rc.width, arched ? head.maxY - rc.minY : rc.height), night: RGBA(0x141C3A), seed: cxb + fy)
                        ctx.restoreGState()
                        if arched {
                            ctx.saveGState()
                            ctx.addEllipse(in: head)
                            ctx.clip()
                            ctx.clip(to: R(head.minX, rc.maxY, head.width, head.height))
                            Daylit.pane(ctx, R(rc.minX, rc.minY, rc.width, head.maxY - rc.minY), night: RGBA(0x141C3A), seed: cxb + fy)
                            ctx.restoreGState()
                        }
                    }
                    if on {
                        let roll = r.unit()
                        if theme == .pieces || roll < 0.2 {                     // a tree in the window, or whatever is in season
                            Env.dressing.upstairs(ctx, rc, rng: &r)
                        } else if roll < 0.48 {                                 // curtains
                            let cwid = rc.width * 0.24
                            ctx.setFillColor(RGBA(0x3A1410, 0.4).cg)
                            ctx.fill(R(rc.minX, rc.minY, cwid, rc.height))
                            ctx.fill(R(rc.maxX - cwid, rc.minY, cwid, rc.height))
                        } else if roll < 0.66 {                                 // blinds, part drawn
                            let bh = rc.height * r.range(0.3, 0.7)
                            fillRect(ctx, R(rc.minX, rc.maxY - bh, rc.width, bh), RGBA(0x2A1C10, 0.28))
                        } else if roll < 0.74 {                                 // somebody home
                            let px = rc.minX + rc.width * r.range(0.3, 0.7)
                            fillCircle(ctx, P(px, rc.minY + rc.height * 0.42), rc.width * 0.13, RGBA(0x1A0F0A, 0.7))
                            fillPoly(ctx, [P(px - rc.width * 0.22, rc.minY), P(px + rc.width * 0.22, rc.minY),
                                           P(px + rc.width * 0.14, rc.minY + rc.height * 0.3), P(px - rc.width * 0.14, rc.minY + rc.height * 0.3)],
                                     RGBA(0x1A0F0A, 0.7))
                        }
                    } else {
                        if Env.isNight { fillRect(ctx, R(rc.minX, rc.maxY - rc.height * 0.3, rc.width, rc.height * 0.3), RGBA(0x8FA0E8, 0.07)) }
                        darkWins.append(rc)
                    }
                    fillRect(ctx, R(rc.minX, rc.midY - 0.4, rc.width, 0.8), ink.with(0.85))
                    fillRect(ctx, R(rc.midX - 0.4, rc.minY, 0.8, rc.height), ink.with(0.85))
                    if shutters {
                        fillRect(ctx, R(rc.minX - 5.2, rc.minY, 3.4, rc.height), trim)
                        fillRect(ctx, R(rc.maxX + 1.8, rc.minY, 3.4, rc.height), trim)
                    }
                    fillRect(ctx, R(rc.minX - 2.4, rc.minY - 2.6, rc.width + 4.8, 1.9), stoneC)
                    drawSnow(ctx, along: [P(rc.minX - 2.6, rc.minY - 0.8), P(rc.maxX + 2.6, rc.minY - 0.8)], thick: 2.1, color: snow, seed: r.next())
                    if theme == .sills { Env.dressing.sill(ctx, P(rc.midX, rc.minY), width: rc.width, rng: &wr) }
                    if theme == .wreaths { StreetArt.wreath(ctx, at: P(rc.midX, rc.midY + 0.6), radius: 3.9, rng: &wr) }
                }
            }
            if !darkWins.isEmpty {
                for _ in 0..<r.int(1, 3) { fx.toggle(r.pick(darkWins), r.pick(BuildingArt.warm).with(0.9)) }
                if r.chance(0.25) { fx.screen(r.pick(darkWins)) }
            }

            // ---------------- the shopfront ----------------
            let fasciaY: CGFloat = 40, fasciaH: CGFloat = 11.5
            fillRect(ctx, R(0, 0, W, fasciaY + fasciaH + 2.4), trim.scaled(0.5))
            fillRect(ctx, R(0, 0, 5, fasciaY), trimDark)
            fillRect(ctx, R(W - 5, 0, 5, fasciaY), trimDark)
            fillRect(ctx, R(0.8, 3, 1, fasciaY - 6), trim.scaled(1.4).with(0.5))
            fillRect(ctx, R(W - 4.2, 3, 1, fasciaY - 6), trim.scaled(1.4).with(0.5))

            let doorW: CGFloat = 14
            let doorSide = bays == 2 ? r.pick([0, 2]) : r.int(0, 2)             // left, centre, right
            let in0: CGFloat = 6, in1 = W - 6
            let doorX: CGFloat = doorSide == 0 ? in0 + 0.5 : (doorSide == 1 ? (W - doorW) / 2 : in1 - doorW - 0.5)
            let glassY: CGFloat = 8.5, glassH: CGFloat = 25.5
            var panes: [CGRect] = []
            if doorSide != 0 { panes.append(R(in0 + 1, glassY, doorX - in0 - 3.2, glassH)) }
            if doorSide != 2 { panes.append(R(doorX + doorW + 2.2, glassY, in1 - doorX - doorW - 3.2, glassH)) }
            doorMark = doorX + doorW / 2
            paneMarks = panes.map { $0.midX }

            // small panes with a light behind them, or the sky in them
            let lamplit = Env.isDay ? Daylit.near(RGBA(0xFFDFA0), RGBA(0xBCD3E0)) : RGBA(0xFFDFA0)
            for pane in panes {
                drawPool(ctx, at: P(pane.midX, -3), rx: pane.width * 0.8, ry: 17, color: RGBA(0xFFD9A0), alpha: 0.6)
                drawGlow(ctx, at: P(pane.midX, pane.midY), radius: pane.width * 0.85, color: RGBA(0xFFD08A), alpha: 0.22)
                fillRect(ctx, R(pane.minX - 1, 0, pane.width + 2, glassY - 1.2), trim.scaled(0.86))           // stall riser
                var px = pane.minX + 0.6
                while px < pane.maxX - 4 {
                    fillRect(ctx, R(px, 1.4, min(9, pane.maxX - px - 0.6), glassY - 4), trim.scaled(1.18))
                    px += 10.4
                }
                vGradient(ctx, pane, glassStops)
                display(ctx, pane, shop.kind, goods: shop.goods, fx: fx, rng: &r)
                if Env.isDay { fillRect(ctx, pane, RGBA(0x2A2014, 0.20)) }              // indoors is always darker than the street
                Daylit.shine(ctx, pane, seed: pane.minX + W)
                let tr = R(pane.minX, pane.maxY + 1.1, pane.width, 3.8)                                        // transom lights
                fillRect(ctx, tr, lamplit.with(0.8))
                ctx.setFillColor(trimDark.cg)
                var tx = tr.minX + 5.2
                while tx < tr.maxX - 1 {
                    ctx.fill(R(tx, tr.minY, 0.7, tr.height))
                    tx += 5.2
                }
                if pane.width > 52 { fillRect(ctx, R(pane.midX - 0.5, pane.minY, 1.0, pane.height), trimDark) }
                ctx.setStrokeColor(trimDark.cg)
                ctx.setLineWidth(0.9)
                ctx.stroke(pane)
                drawSnow(ctx, along: [P(pane.minX - 1.2, glassY - 0.9), P(pane.maxX + 1.2, glassY - 0.9)], thick: 1.9, color: snow, seed: r.next())
            }

            // door
            drawPool(ctx, at: P(doorX + doorW / 2, -2), rx: 15, ry: 13, color: RGBA(0xFFD9A0), alpha: 0.5)
            fillRect(ctx, R(doorX, 0, doorW, 32), trim.scaled(0.95))
            let dg = R(doorX + 2.3, 11.5, doorW - 4.6, 17.5)
            vGradient(ctx, dg, glassStops)
            Daylit.shine(ctx, dg, seed: W, strength: 1.3)
            fillRect(ctx, R(doorX + 2.3, 2.6, doorW - 4.6, 6.4), trim.scaled(1.3))
            fillRect(ctx, R(doorX, 33, doorW, 5.9), lamplit.with(0.78))
            fillCircle(ctx, P(doorX + doorW - 2.4, 14), 0.75, RGBA(0xE8C060))
            StreetArt.wreath(ctx, at: P(doorX + doorW / 2, 21.6), radius: 3.8, rng: &wr)
            fillRect(ctx, R(doorX - 1.5, -1.2, doorW + 3, 1.6), stoneC.scaled(0.8))
            drawSnow(ctx, along: [P(doorX - 2, 0.4), P(doorX + 3, 0.4)], thick: 1.6, color: snow, seed: r.next())
            drawSnow(ctx, along: [P(doorX + doorW - 3, 0.4), P(doorX + doorW + 2, 0.4)], thick: 1.6, color: snow, seed: r.next())

            // lanterns either side
            for lx: CGFloat in [2.5, W - 2.5] {
                drawGlow(ctx, at: P(lx, 30), radius: 13, color: RGBA(0xFFD890), alpha: 0.55)
                fillRect(ctx, R(lx - 1.1, 28.4, 2.2, 3.4), Env.isDay ? Daylit.near(.white, RGBA(0xC9D6DE)) : RGBA(0xFFF0C8))
                fillRect(ctx, R(lx - 1.5, 31.8, 3, 0.9), RGBA(0x0A0A12))
            }

            // sign board
            let fascia = R(1.5, fasciaY, W - 3, fasciaH)
            fillRect(ctx, fascia, trim)
            fillRect(ctx, R(fascia.minX, fascia.maxY - 0.9, fascia.width, 0.9), trim.scaled(1.5))
            fillRect(ctx, R(fascia.minX, fascia.minY, fascia.width, 0.9), trim.scaled(0.6))
            let lamps = max(2, Int(W / 44))
            for i in 0..<lamps {
                let lx = W * (CGFloat(i) + 0.5) / CGFloat(lamps)
                drawPool(ctx, at: P(lx, fascia.maxY - 1), rx: 17, ry: 11, color: RGBA(0xFFE2B0), alpha: 0.4)
            }
            let script = shop.font.hasPrefix("Snell")
            let font = fittedFont(shop.font, shop.name, maxWidth: W - 15, maxSize: script ? 11 : 8.6)
            drawLabel(ctx, shop.name, font: font, center: P(W / 2 + 0.3, fascia.midY - 0.35), color: RGBA(0x120A04, 0.6))
            drawLabel(ctx, shop.name, font: font, center: P(W / 2, fascia.midY), color: Env.isDay ? Daylit.near(.white, RGBA(0xFBEFCF)) : RGBA(0xF8DE96))
            fillRect(ctx, R(-1.5, fascia.maxY, W + 3, 2.6), stoneC.scaled(0.9))
            for i in 0..<lamps {
                let lx = W * (CGFloat(i) + 0.5) / CGFloat(lamps)
                fillRect(ctx, R(lx - 1.6, fascia.maxY + 1.4, 3.2, 1.5), RGBA(0x0A0A12))
            }
            drawSnow(ctx, along: [P(-2, fascia.maxY + 2.6), P(W + 2, fascia.maxY + 2.6)], thick: 2.6, color: snow, seed: r.next())

            if r.chance(0.46) {
                // a striped awning, sagging a little under the snow
                let top = fasciaY - 0.4, bot: CGFloat = 30.5
                let c1 = r.pick(Env.season == .winter ? [RGBA(0xC32A32), RGBA(0x1F6A45), RGBA(0x24407E), RGBA(0x8A1E38), RGBA(0x16161C)]
                                                      : [RGBA(0xC0502A), RGBA(0x2A7A78), RGBA(0x2A5A9A), RGBA(0xC8902A), RGBA(0x2A2C36), RGBA(0xB03444), RGBA(0x4E7A4A)])
                let c2 = RGBA(0xF0E6D2)
                let poly = [P(3, top), P(W - 3, top), P(W - 1, bot), P(1, bot)]
                let stripe: CGFloat = 6.4
                clipped(ctx, to: poly) {
                    var x: CGFloat = 0
                    var k = 0
                    while x < W {
                        fillRect(ctx, R(x, bot, stripe, top - bot), k % 2 == 0 ? c1 : c2)
                        x += stripe
                        k += 1
                    }
                    vGradient(ctx, R(0, bot, W, top - bot), [(0, RGBA(0x000008, lerp(0.42, 0.14, sun))), (1, RGBA(0x000008, lerp(0.05, 0, sun)))])
                }
                var x: CGFloat = 1
                var k = 0
                while x < W - 1 {                                              // scalloped valance
                    let c = (k % 2 == 0 ? c1 : c2).scaled(lerp(0.62, 0.84, sun))
                    let wdt = min(stripe, W - 1 - x)
                    ctx.saveGState()
                    ctx.clip(to: R(x, bot - 4, wdt, 4))
                    fillEllipse(ctx, R(x, bot - 3.2, wdt, 6.4), c)
                    ctx.restoreGState()
                    x += stripe
                    k += 1
                }
                drawSnow(ctx, along: [P(2, top), P(W - 2, top)], thick: 3.4, color: snow, seed: r.next(), highlight: true)
            } else if Env.dressing.lights.garlands {
                // a garland along the sign board, lit, with red bows
                fx.string(ctx, [P(3, fasciaY + 0.4), P(W - 3, fasciaY + 0.4)], sag: 2.5, spacing: 3.8, span: 22,
                          colors: lightScheme, rad: 0.85, wire: FX.garland, wireWidth: FX.garlandWidth(2.3))
                let spans = max(1, Int(((W - 6) / 22).rounded()))
                for i in 0...spans {
                    let bx = 3 + (W - 6) * CGFloat(i) / CGFloat(spans)
                    Env.dressing.knot(ctx, P(bx, fasciaY + 0.2), 2.2)
                }
            }

            // potted firs by the door
            for dx: CGFloat in [-5.5, doorW + 5.5] {
                let px = doorX + dx
                if px > 7 && px < W - 7 { Env.dressing.pot(ctx, P(px, -0.6), height: r.range(15, 21), fx: fx, rng: &r) }
            }

            // ---------------- roofline ----------------
            let corniceC = stoneC.scaled(lerp(0.82, 0.92, sun)), slate = Daylit.near(RGBA(0x1A2040), RGBA(0x626D7C))
            switch roofKind {
            case .cornice, .pediment:
                fillRect(ctx, R(-2.5, bodyH - 7, W + 5, 7), corniceC)
                ctx.setFillColor(corniceC.scaled(0.66).cg)
                var dx: CGFloat = -1
                while dx < W {
                    ctx.fill(R(dx, bodyH - 9.6, 2.2, 2.6))
                    dx += 5.2
                }
                fillRect(ctx, R(-2.5, bodyH - 1.6, W + 5, 1.6), stoneC)
                if roofKind == .pediment {
                    let pw = min(W * 0.5, 54)
                    let block = R(W / 2 - pw / 2, bodyH, pw, 9)
                    fillRect(ctx, block, corniceC)
                    let tri = [P(block.minX - 2, bodyH + 9), P(W / 2, bodyH + 17), P(block.maxX + 2, bodyH + 9)]
                    fillPoly(ctx, tri, corniceC.scaled(0.9))
                    drawLabel(ctx, r.pick(["1887", "1891", "1903", "1912", "1889"]), font: makeFont("Didot-Bold", 5.2),
                              center: P(W / 2, bodyH + 4.4), color: Env.isDay ? Daylit.near(wall, RGBA(0x5A4E46)) : wall.scaled(0.5))
                    drawSnow(ctx, along: tri, thick: 3.4, color: snow, seed: r.next(), highlight: true)
                    drawSnow(ctx, along: [P(-3.5, bodyH), P(block.minX - 1, bodyH)], thick: 5, color: snow, seed: r.next(), highlight: true)
                    drawSnow(ctx, along: [P(block.maxX + 1, bodyH), P(W + 3.5, bodyH)], thick: 5, color: snow, seed: r.next(), highlight: true)
                } else {
                    if r.chance(0.6) {                                          // chimney
                        let cxm = r.chance(0.5) ? r.range(10, 24) : W - r.range(10, 24)
                        fillRect(ctx, R(cxm - 5, bodyH, 10, 15), wall.scaled(0.72))
                        fillRect(ctx, R(cxm - 6, bodyH + 13, 12, 2.4), stoneC.scaled(0.7))
                        drawSnow(ctx, along: [P(cxm - 6.5, bodyH + 15.4), P(cxm + 6.5, bodyH + 15.4)], thick: 3.2, color: snow, seed: r.next())
                    }
                    drawSnow(ctx, along: [P(-3.5, bodyH), P(W + 3.5, bodyH)], thick: 5.2, color: snow, seed: r.next(), highlight: true)
                }
            case .mansard:
                let rh = roofH
                let poly = [P(-2.5, bodyH), P(W + 2.5, bodyH), P(W - 5, bodyH + rh), P(5, bodyH + rh)]
                clipped(ctx, to: poly) {
                    vGradient(ctx, R(-3, bodyH, W + 6, rh), [(0, slate), (1, Daylit.near(RGBA(0x2B3464), RGBA(0x7D8998)))])
                    ctx.setFillColor(RGBA(0x000008, 0.25).cg)
                    var sy = bodyH + 3.2
                    while sy < bodyH + rh {
                        ctx.fill(R(-3, sy, W + 6, 0.5))
                        sy += 3.4
                    }
                    vGradient(ctx, R(-3, bodyH + rh * 0.45, W + 6, rh * 0.55), [(0, snow.with(0)), (1, snow.with(Env.snowy ? (Env.cover > 0.8 ? 0.78 : 0.3) : 0.06))])
                }
                fillRect(ctx, R(-3.5, bodyH - 3.2, W + 7, 4.2), corniceC)
                for b in 0..<bays {
                    let dcx = 7 + bayW * (CGFloat(b) + 0.5)
                    let dy = bodyH + 3
                    fillRect(ctx, R(dcx - 6.6, dy, 13.2, 15.5), stoneC.scaled(0.75))
                    let on = r.chance(0.6)
                    if on { drawGlow(ctx, at: P(dcx, dy + 8), radius: 15, color: RGBA(0xFFD98A), alpha: 0.24) }
                    fillRect(ctx, R(dcx - 4.2, dy + 2.4, 8.4, 10.6), on ? Daylit.near(RGBA(0xFFD98A, 0.94), RGBA(0xE9DCC0, 0.94)) : Daylit.near(RGBA(0x141C3A), RGBA(0x7D9DB6)))
                    fillRect(ctx, R(dcx - 0.4, dy + 2.4, 0.8, 10.6), ink.with(0.85))
                    let ped = [P(dcx - 8.6, dy + 15.5), P(dcx, dy + 23.5), P(dcx + 8.6, dy + 15.5)]
                    fillPoly(ctx, ped, slate)
                    drawSnow(ctx, along: ped, thick: 3, color: snow, seed: r.next(), highlight: true)
                }
                let cxm = r.chance(0.5) ? r.range(12, 22) : W - r.range(12, 22)
                fillRect(ctx, R(cxm - 5, bodyH + rh - 5, 10, 20), wall.scaled(0.72))
                drawSnow(ctx, along: [P(cxm - 6.5, bodyH + rh + 15), P(cxm + 6.5, bodyH + rh + 15)], thick: 3.2, color: snow, seed: r.next())
                drawSnow(ctx, along: [P(4, bodyH + rh), P(W - 4, bodyH + rh)], thick: 4.6, color: snow, seed: r.next(), highlight: true)
                drawSnow(ctx, along: [P(-4, bodyH + 1), P(2, bodyH + 1)], thick: 2.4, color: snow, seed: r.next())
                drawSnow(ctx, along: [P(W - 2, bodyH + 1), P(W + 4, bodyH + 1)], thick: 2.4, color: snow, seed: r.next())
            }

            // lights along the eaves
            let eaveY = bodyH - (roofKind == .mansard ? 4.6 : 9.4)
            let style = r.unit() * 0.82 / max(0.001, Env.dressing.lights.strings)
            if style < 0.5 || (style < 0.82 && !Env.snowy) {
                fx.string(ctx, [P(-1.5, eaveY), P(W + 1.5, eaveY)], sag: 2.8, spacing: 5.4, span: 36, colors: lightScheme, rad: 1.05)
            } else if style < 0.82 {
                // icicle lights
                var ix: CGFloat = 0.5
                while ix < W {
                    let len = r.range(2.5, 9)
                    strokeLine(ctx, [P(ix, eaveY), P(ix, eaveY - len)], RGBA(0x05050C, 0.5), 0.3)
                    var dy: CGFloat = 1.6
                    while dy <= len {
                        fillCircle(ctx, P(ix, eaveY - dy), 0.5, RGBA(0xDCEBFF, 0.5))
                        fx.bulb(P(ix, eaveY - dy), RGBA(0xDCEBFF), rad: 0.55)
                        dy += 2.5
                    }
                    ix += 3.4
                }
            }
        }
        var out = ArtOut(layer: fx.finish(bmp, scale: scale, rng: &r), width: W, padX: padX)
        out.doors = [doorMark]
        out.windows = paneMarks
        return out
    }

    // MARK: - Small things

    static func bow(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA? = nil) {
        let red = color ?? RGBA(0xD8242F)
        fillPoly(ctx, [c, P(c.x - s, c.y + s * 0.6), P(c.x - s, c.y - s * 0.6)], red)
        fillPoly(ctx, [c, P(c.x + s, c.y + s * 0.6), P(c.x + s, c.y - s * 0.6)], red)
        fillPoly(ctx, [c, P(c.x - s * 0.55, c.y - s * 1.5), P(c.x - s * 0.05, c.y - s * 1.2)], red.scaled(0.82))
        fillPoly(ctx, [c, P(c.x + s * 0.55, c.y - s * 1.5), P(c.x + s * 0.05, c.y - s * 1.2)], red.scaled(0.82))
        fillCircle(ctx, c, s * 0.3, red.scaled(1.2))
    }

    static func snowflake(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ color: RGBA) {
        for i in 0..<3 {
            let a = CGFloat(i) / 3 * .pi
            strokeLine(ctx, [P(c.x - cos(a) * s, c.y - sin(a) * s), P(c.x + cos(a) * s, c.y + sin(a) * s)], color, max(0.3, s * 0.16))
        }
    }

    /// A little decorated tree in a pot. `base` is the middle of the bottom of the pot.
    static func pottedFir(_ ctx: CGContext, _ base: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) {
        let hw = height * 0.26
        fillPoly(ctx, [P(base.x - 2.6, base.y + 4.2), P(base.x + 2.6, base.y + 4.2), P(base.x + 2, base.y), P(base.x - 2, base.y)], RGBA(0x7A3A22))
        drawSnow(ctx, along: [P(base.x - 2.8, base.y + 4.2), P(base.x + 2.8, base.y + 4.2)], thick: 1.2, color: snow, seed: r.next())
        let n = 4
        for i in 0..<n {
            let y0 = base.y + 4 + (height - 4) * CGFloat(i) / CGFloat(n) * 0.82
            let w = hw * (1 - CGFloat(i) / CGFloat(n) * 0.72)
            let top = min(base.y + height, y0 + (height - 4) * 0.5)
            fillPoly(ctx, [P(base.x - w, y0), P(base.x + w, y0), P(base.x, top)], i % 2 == 0 ? RGBA(0x0F3A2C) : RGBA(0x14463A))
            if Env.snowy { fillPoly(ctx, [P(base.x - w * 0.7, y0 + (top - y0) * 0.3), P(base.x + w * 0.5, y0 + (top - y0) * 0.3), P(base.x, top)], RGBA(0xC9D6F8, Env.cover > 0.8 ? 0.75 : 0.3)) }
            fx.bulb(P(base.x + r.range(-0.8, 0.8) * w, y0 + 0.8), r.pick(FX.festive), rad: 0.7)
            fx.bulb(P(base.x + r.range(-0.6, 0.6) * w, y0 + (top - y0) * 0.22), r.pick(FX.warmWhite), rad: 0.6)
        }
    }

    /// A decorated tree for a shop window. `base` is the foot of the trunk.
    static func christmasTree(_ ctx: CGContext, _ base: CGPoint, height: CGFloat, fx: FX, rng r: inout RNG) {
        let hw = height * 0.3
        fillRect(ctx, R(base.x - 0.7, base.y, 1.4, height * 0.12), RGBA(0x3A2414))
        let n = 4
        for i in 0..<n {
            let y0 = base.y + height * 0.1 + height * 0.8 * CGFloat(i) / CGFloat(n)
            let w = hw * (1 - CGFloat(i) / CGFloat(n) * 0.74)
            let top = min(base.y + height * 0.96, y0 + height * 0.42)
            fillPoly(ctx, [P(base.x - w, y0), P(base.x + w, y0), P(base.x, top)], i % 2 == 0 ? RGBA(0x176A3A) : RGBA(0x1C7A44))
            for _ in 0..<3 {
                let t = r.range(0.05, 0.6)
                let p = P(base.x + r.range(-0.85, 0.85) * w * (1 - t), y0 + (top - y0) * t)
                if r.chance(0.5) {
                    fillCircle(ctx, p, 0.75, r.pick(FX.festive))
                } else {
                    fx.bulb(p, r.pick(FX.festive), rad: 0.62)
                }
            }
        }
        drawGlow(ctx, at: P(base.x, base.y + height * 0.97), radius: 3.6, color: RGBA(0xFFE680), alpha: 0.9)
        fillPoly(ctx, starPoints(P(base.x, base.y + height * 0.97), 1.7, 0.72), RGBA(0xFFE680))
    }

    static let wraps = [RGBA(0xD12A34), RGBA(0x1F8A4A), RGBA(0xE0B040), RGBA(0x2A5FC0), RGBA(0xF2F2F2), RGBA(0x8A3AB0)]

    /// A pile of wrapped presents between `x0` and `x1`.
    static func gifts(_ ctx: CGContext, _ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, rng r: inout RNG) {
        var x = x0
        while x < x1 - 2.5 {
            let w = min(x1 - x, r.range(2.8, 5.4)), h = r.range(2.2, 5)
            let c = r.pick(wraps)
            let ribbon = c.key == 0xF2F2F2 ? RGBA(0xD12A34) : RGBA(0xFFF2C0)
            fillRect(ctx, R(x, y, w, h), c)
            fillRect(ctx, R(x + w / 2 - 0.35, y, 0.7, h), ribbon)
            fillRect(ctx, R(x, y + h / 2 - 0.3, w, 0.6), ribbon)
            fillCircle(ctx, P(x + w / 2, y + h + 0.3), 0.6, ribbon)
            x += w + r.range(0.2, 1.2)
        }
    }

    // MARK: - Window displays

    static func display(_ ctx: CGContext, _ rc: CGRect, _ kind: Display, goods: Goods = .usual, fx: FX, rng r: inout RNG) {
        ctx.saveGState()
        ctx.clip(to: rc)
        let x0 = rc.minX, y0 = rc.minY, w = rc.width, h = rc.height
        let floorY = y0 + 0.6
        if Env.dressing.display(ctx, rc, kind, fx: fx, rng: &r) {
            ctx.restoreGState()
            return
        }
        fillRect(ctx, R(x0, y0 + h * 0.6, w, h * 0.4), RGBA(0xB05A20, 0.16 * (1 - 0.7 * Daylit.amount)))        // the shop receding behind

        // At Christmas the windows are full of presents; the rest of the year they are full of what the shops sell.
        let plain = Env.holiday != .christmas && stock(ctx, rc, kind, goods, fx: fx, rng: &r)
        if !plain { switch kind {
        case .tree:
            let left = r.chance(0.5)
            let tx = x0 + w * (left ? 0.27 : 0.73)
            Env.dressing.windowPiece(ctx, P(tx, floorY), height: h * 0.9, fx: fx, rng: &r)
            if left { gifts(ctx, tx + h * 0.2, rc.maxX - 2, floorY, rng: &r) } else { gifts(ctx, x0 + 2, tx - h * 0.2, floorY, rng: &r) }
            if w > 40 { Env.dressing.windowPiece(ctx, P(x0 + w * (left ? 0.82 : 0.18), floorY + 4), height: h * 0.5, fx: fx, rng: &r) }

        case .toys:
            var x = x0 + 4.5
            var i = 0
            while x < rc.maxX - 4 {
                switch (i + Int(r.next() % 2)) % 4 {
                case 0: nutcracker(ctx, P(x, floorY), h * r.range(0.55, 0.7), rng: &r)
                case 1: teddy(ctx, P(x, floorY), h * 0.2)
                case 2:
                    toyTrain(ctx, P(x - 2, floorY), rng: &r)
                    x += 9
                default: Env.dressing.windowPiece(ctx, P(x, floorY), height: h * 0.58, fx: fx, rng: &r)
                }
                x += r.range(8, 11)
                i += 1
            }

        case .bakery:
            let shelves: [CGFloat] = [floorY, y0 + h * 0.36, y0 + h * 0.67]
            for (i, sy) in shelves.enumerated() {
                if i > 0 { fillRect(ctx, R(x0, sy - 0.8, w, 0.8), RGBA(0x6A3A1A, 0.8)) }
                var x = x0 + r.range(2.5, 5)
                while x < rc.maxX - 3 {
                    switch r.int(0, 4) {
                    case 0: cake(ctx, P(x, sy), rng: &r)
                    case 1: fillEllipse(ctx, R(x - 3, sy, 6, 3), RGBA(0xB8742E)); fillEllipse(ctx, R(x - 2.2, sy + 1.3, 4.4, 1.2), RGBA(0xE0A860, 0.7))
                    case 2: gingerbreadMan(ctx, P(x, sy), 5.4)
                    case 3: gingerbreadHouse(ctx, P(x, sy))
                    default:
                        for k in 0..<3 {                                        // a stack of cookies or tarts
                            fillEllipse(ctx, R(x - 2.2, sy + CGFloat(k) * 1.1, 4.4, 1.5), k % 2 == 0 ? RGBA(0xC8883A) : RGBA(0xE6B866))
                        }
                    }
                    x += r.range(7.5, 10.5)
                }
            }

        case .books:
            let colors = [RGBA(0x8A2A2A), RGBA(0x1F4A6A), RGBA(0x2A6A3A), RGBA(0x8A6A1E), RGBA(0x4A2A6A), RGBA(0xB8A070), RGBA(0x2A2A3A), RGBA(0xA04A28)]
            let rows = 3
            let rh = (h - 2) / CGFloat(rows)
            for row in 0..<rows {
                let sy = floorY + CGFloat(row) * rh
                fillRect(ctx, R(x0, sy - 0.7, w, 0.7), RGBA(0x4A2A14, 0.9))
                var x = x0 + 1
                while x < rc.maxX - 1 {
                    if r.chance(0.08) {
                        x += r.range(1.5, 4)
                        continue
                    }
                    let bw = r.range(1.1, 2.2), bh = rh * r.range(0.6, 0.88)
                    let c = r.pick(colors)
                    fillRect(ctx, R(x, sy, bw, bh), c)
                    if bw > 1.6 { fillRect(ctx, R(x + 0.3, sy + bh * 0.7, bw - 0.6, 0.5), RGBA(0xF8DE96, 0.8)) }
                    x += bw + 0.25
                }
            }
            Env.dressing.windowPiece(ctx, P(x0 + w * r.range(0.25, 0.75), floorY), height: h * 0.5, fx: fx, rng: &r)

        case .fashion:
            let n = max(2, Int(w / 15))
            for i in 0..<n {
                let mx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n)
                mannequin(ctx, P(mx, floorY), h * 0.86, rng: &r)
            }

        case .cafe, .pub:
            let pub = kind == .pub
            if pub { fillRect(ctx, rc, RGBA(0x8A3210, 0.26 * (1 - 0.5 * Daylit.amount))) }
            fillRect(ctx, R(x0, y0, w, h * 0.3), RGBA(0x4A2814, 0.86))               // counter
            fillRect(ctx, R(x0, y0 + h * 0.3 - 0.8, w, 0.8), RGBA(0x9A6A3A))
            if pub {
                fillRect(ctx, R(x0, y0 + h * 0.62, w, 0.7), RGBA(0x4A2814, 0.9))     // the back bar
                var x = x0 + 2
                while x < rc.maxX - 2 {
                    let bh = r.range(3.4, 5.4)
                    let c = r.pick([RGBA(0x2A6A3A), RGBA(0x9A5A1A), RGBA(0xD8E0E8), RGBA(0x7A1E1E)]).with(0.85)
                    fillRect(ctx, R(x, y0 + h * 0.62 + 0.7, 1.3, bh), c)
                    fillRect(ctx, R(x + 0.4, y0 + h * 0.62 + 0.7 + bh, 0.5, 1.2), c)
                    x += r.range(2, 3.2)
                }
            } else {
                fillRect(ctx, R(x0 + w * 0.08, y0 + h * 0.6, min(16, w * 0.4), h * 0.3), RGBA(0x16181C, 0.82))   // chalkboard menu
                for k in 0..<4 {
                    fillRect(ctx, R(x0 + w * 0.08 + 1.6, y0 + h * 0.84 - CGFloat(k) * 1.7, min(16, w * 0.4) - r.range(3.5, 8), 0.5), RGBA(0xFFFFFF, 0.55))
                }
            }
            let people = max(1, Int(w / 17))
            for i in 0..<people {
                let px = x0 + w * (CGFloat(i) + r.range(0.3, 0.7)) / CGFloat(people)
                person(ctx, P(px, y0 + h * 0.18), h * 0.5, RGBA(0x24120A, 0.82))
            }
            let pendants = max(2, Int(w / 14))
            for i in 0..<pendants {
                let lx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(pendants)
                strokeLine(ctx, [P(lx, rc.maxY), P(lx, rc.maxY - 5.5)], RGBA(0x1A0F0A, 0.8), 0.35)
                drawGlow(ctx, at: P(lx, rc.maxY - 6.6), radius: 6.5, color: RGBA(0xFFF0C0), alpha: 0.85)
                fillPoly(ctx, [P(lx - 1.7, rc.maxY - 6.4), P(lx + 1.7, rc.maxY - 6.4), P(lx + 0.6, rc.maxY - 5), P(lx - 0.6, rc.maxY - 5)], RGBA(0x1A0F0A, 0.9))
            }

        case .flowers:
            var x = x0 + 4.5
            while x < rc.maxX - 3.5 {
                if r.chance(0.3) {
                    Env.dressing.windowPiece(ctx, P(x, floorY), height: h * r.range(0.4, 0.6), fx: fx, rng: &r)
                } else {
                    Env.dressing.bloom(ctx, P(x, floorY), r.range(3.6, 4.8), rng: &r)
                }
                x += r.range(7.5, 10)
            }
            var wr = RNG(r.next())
            let hung = Env.holiday == nil ? 0 : max(1, Int(w / 22))
            for i in 0..<hung {
                let wx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(hung)
                strokeLine(ctx, [P(wx, rc.maxY), P(wx, rc.maxY - 5)], RGBA(0x8A1E28), 0.4)
                StreetArt.wreath(ctx, at: P(wx, rc.maxY - 9.5), radius: 3.6, rng: &wr)
            }
            if Env.holiday == nil {
                let n = max(1, Int(w / 17))
                for i in 0..<n { hangingBasket(ctx, P(x0 + w * (CGFloat(i) + 0.5) / CGFloat(n), rc.maxY), drop: wr.range(4, 6.5), rng: &wr) }
            }

        case .hockey:
            // jerseys on the back wall
            let jerseys: [(RGBA, RGBA)] = [(RGBA(0x1B4FB0), RGBA(0xF4F4F4)), (RGBA(0xF4F4F4), RGBA(0x1B4FB0)), (RGBA(0xC8202C), RGBA(0xF4F4F4))]
            let n = max(1, Int(w / 18))
            for i in 0..<n {
                let jx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n)
                let (c, s) = jerseys[(i + Int(r.next() % 3)) % 3]
                jersey(ctx, P(jx, y0 + h * 0.46), 10.5, c, s)
            }
            // sticks, skates and pucks out front
            var x = x0 + 4
            var i = 0
            while x < rc.maxX - 4 {
                switch i % 3 {
                case 0:
                    strokeLine(ctx, [P(x - 2, floorY + 1), P(x + 2.6, floorY + h * 0.5)], RGBA(0xD8B078), 0.8)
                    strokeLine(ctx, [P(x - 2, floorY + 1), P(x - 5, floorY + 0.4)], RGBA(0x14141A), 1.1)
                    strokeLine(ctx, [P(x + 5, floorY + 1), P(x + 0.4, floorY + h * 0.5)], RGBA(0xD8B078), 0.8)
                    strokeLine(ctx, [P(x + 5, floorY + 1), P(x + 8, floorY + 0.4)], RGBA(0x14141A), 1.1)
                case 1: skate(ctx, P(x, floorY), 6.4)
                default:
                    for k in 0..<3 { fillEllipse(ctx, R(x - 1.6, floorY + CGFloat(k) * 0.9, 3.2, 1.1), RGBA(0x0C0C12)) }
                    trophy(ctx, P(x + 5.5, floorY), 7.5)
                }
                x += r.range(11, 14)
                i += 1
            }

        case .gifts:
            let n = max(4, Int(w / 5.5))
            for i in 0..<n {                                                    // baubles hung at different heights
                let bx = x0 + w * (CGFloat(i) + 0.5) / CGFloat(n) + r.range(-0.8, 0.8)
                let drop = r.range(4, h * 0.55)
                let rad = r.range(1.2, 2.1)
                let c = r.pick(FX.festive + [RGBA(0xE0B040), RGBA(0xF2F2F2)])
                strokeLine(ctx, [P(bx, rc.maxY), P(bx, rc.maxY - drop)], RGBA(0x5A3A14, 0.8), 0.3)
                fillCircle(ctx, P(bx, rc.maxY - drop - rad), rad, c)
                fillCircle(ctx, P(bx - rad * 0.3, rc.maxY - drop - rad * 0.7), rad * 0.28, RGBA(0xFFFFFF, 0.75))
            }
            let sx = x0 + w * r.range(0.3, 0.7)                                  // a paper star lantern
            drawGlow(ctx, at: P(sx, y0 + h * 0.42), radius: 9, color: RGBA(0xFFF6D0), alpha: 0.9)
            fillPoly(ctx, starPoints(P(sx, y0 + h * 0.42), 4.6, 1.9, points: 8), RGBA(0xFFFBEA))
            gifts(ctx, x0 + 2, rc.maxX - 2, floorY, rng: &r)
        } }

        // a lit garland across the top of the glass, a few paper snowflakes, frost in the corners
        if Env.dressing.lights.garlands {
            fx.string(ctx, [P(x0, rc.maxY - 0.6), P(rc.maxX, rc.maxY - 0.6)], sag: 2.6, spacing: 3.6, span: 20,
                      colors: FX.festive, rad: 0.7, wire: FX.garland, wireWidth: FX.garlandWidth(1.5))
        }
        if kind != .gifts && kind != .cafe && kind != .pub && Env.holiday != nil {
            for _ in 0..<max(1, Int(w / 18)) {
                Env.dressing.motif(ctx, P(x0 + r.range(3, w - 3), y0 + h * r.range(0.55, 0.82)), r.range(1.4, 2.2), RGBA(0xFFFFFF, 0.8))
            }
        }
        if Env.season == .winter {
            drawGlow(ctx, at: P(x0, y0), radius: 7, color: .white, alpha: 0.45, additive: false)
            drawGlow(ctx, at: P(rc.maxX, y0), radius: 7, color: .white, alpha: 0.45, additive: false)
        }
        ctx.restoreGState()

        if (kind == .cafe || kind == .pub) && r.chance(0.7) {                    // a neon OPEN sign
            let c = r.pick([RGBA(0xFF3B5B), RGBA(0x3BD6FF), RGBA(0xFF9A3B)])
            let pad: CGFloat = 7
            let sw: CGFloat = 15, sh: CGFloat = 6.5
            let b = makeBitmap(sw + 2 * pad, sh + 2 * pad, scale: max(scaleHint, 2)) { g in
                g.translateBy(x: pad, y: pad)
                g.setStrokeColor(c.with(0.85).cg)
                g.setLineWidth(0.55)
                if Env.isDay { fillRound(g, R(-0.6, -0.6, sw + 1.2, sh + 1.2), 1.2, RGBA(0x2A2A32, 0.78)) }     // you see the board behind it by day
                g.setShadow(offset: .zero, blur: 3 * max(scaleHint, 2), color: c.with(Light.lamp).cg)
                g.stroke(R(0.4, 0.4, sw - 0.8, sh - 0.8))
                g.setShadow(offset: .zero, blur: 0, color: nil)
                drawLitLabel(g, "OPEN", font: makeFont("AvenirNextCondensed-Heavy", 5), center: P(sw / 2, sh / 2), color: c,
                             blur: 3 * max(scaleHint, 2), core: 0.75, kern: 0.5)
            }
            let l = imageLayer(b, origin: P(rc.maxX - sw - 3 - pad, rc.maxY - sh - 6.5 - pad))
            Anim.keyframes(l, values: [1, 1, 0.35, 1, 0.6, 1, 1], keyTimes: [0, 0.86, 0.875, 0.9, 0.925, 0.95, 1],
                           duration: CFTimeInterval(r.range(7, 15)), phase: r.unit())
            fx.overlay(l)
        }
    }

    /// Set by whoever is drawing, so small overlays made inside `display` match the canvas resolution.
    static var scaleHint: CGFloat = 2

    // MARK: - Props for the displays

    static func nutcracker(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        let coat = r.pick([RGBA(0xC8202C), RGBA(0x1F6A45), RGBA(0x24407E)])
        let u = h / 16
        fillRect(ctx, R(b.x - 1.7 * u, b.y, 3.4 * u, 1.2 * u), RGBA(0x0C0C12))
        fillRect(ctx, R(b.x - 1.4 * u, b.y + 1.2 * u, 1.2 * u, 4.4 * u), RGBA(0xF2F2F2))
        fillRect(ctx, R(b.x + 0.2 * u, b.y + 1.2 * u, 1.2 * u, 4.4 * u), RGBA(0xF2F2F2))
        fillRect(ctx, R(b.x - 2.1 * u, b.y + 5.6 * u, 4.2 * u, 4.6 * u), coat)
        fillRect(ctx, R(b.x - 3.1 * u, b.y + 6.2 * u, 1 * u, 3.8 * u), coat.scaled(0.8))
        fillRect(ctx, R(b.x + 2.1 * u, b.y + 6.2 * u, 1 * u, 3.8 * u), coat.scaled(0.8))
        fillRect(ctx, R(b.x - 2.1 * u, b.y + 5.6 * u, 4.2 * u, 0.8 * u), RGBA(0x0C0C12))
        for k in 0..<3 { fillCircle(ctx, P(b.x, b.y + (7.1 + CGFloat(k) * 1.1) * u), 0.3 * u, RGBA(0xF0C850)) }
        fillRect(ctx, R(b.x - 1.6 * u, b.y + 10.2 * u, 3.2 * u, 2.4 * u), RGBA(0xEDC2A2))
        fillRect(ctx, R(b.x - 1.6 * u, b.y + 10.2 * u, 3.2 * u, 0.9 * u), RGBA(0xF6F6F6))
        fillRect(ctx, R(b.x - 1.8 * u, b.y + 12.6 * u, 3.6 * u, 3.4 * u), RGBA(0x0C0C12))
        fillRect(ctx, R(b.x - 1.8 * u, b.y + 12.6 * u, 3.6 * u, 0.7 * u), RGBA(0xF0C850))
    }

    static func teddy(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, ribbon: RGBA? = nil) {
        let fur = RGBA(0x9A6A3A), pale = RGBA(0xD0A870)
        fillEllipse(ctx, R(b.x - s * 0.62, b.y, s * 1.24, s * 1.2), fur)
        fillCircle(ctx, P(b.x - s * 0.62, b.y + s * 0.2), s * 0.26, fur)
        fillCircle(ctx, P(b.x + s * 0.62, b.y + s * 0.2), s * 0.26, fur)
        fillCircle(ctx, P(b.x, b.y + s * 1.5), s * 0.52, fur)
        fillCircle(ctx, P(b.x - s * 0.42, b.y + s * 1.96), s * 0.2, fur)
        fillCircle(ctx, P(b.x + s * 0.42, b.y + s * 1.96), s * 0.2, fur)
        fillCircle(ctx, P(b.x, b.y + s * 1.36), s * 0.24, pale)
        fillEllipse(ctx, R(b.x - s * 0.3, b.y + s * 0.2, s * 0.6, s * 0.66), pale)
        bow(ctx, P(b.x, b.y + s * 1.04), s * 0.26, ribbon)
    }

    static func toyTrain(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        let cars = [RGBA(0xC8202C), RGBA(0x1F6A45), RGBA(0x2A5FC0), RGBA(0xE0B040)]
        var x = b.x
        fillRect(ctx, R(x, b.y + 1, 5.2, 2.6), RGBA(0x16161C))                      // the engine
        fillRect(ctx, R(x + 3.2, b.y + 3.6, 2, 2.2), cars[0])
        fillRect(ctx, R(x + 0.8, b.y + 3.6, 0.9, 1.8), RGBA(0x16161C))
        fillPoly(ctx, [P(x, b.y + 1), P(x - 1.2, b.y + 0.4), P(x, b.y + 2.2)], cars[0])
        for wx in [x + 1, x + 4] { fillCircle(ctx, P(wx, b.y + 0.9), 0.9, RGBA(0xE0B040)) }
        x += 6
        for k in 1...2 {
            fillRect(ctx, R(x, b.y + 1, 4.4, 2.8), cars[(k + Int(r.next() % 3)) % cars.count])
            for wx in [x + 0.9, x + 3.5] { fillCircle(ctx, P(wx, b.y + 0.9), 0.8, RGBA(0x16161C)) }
            x += 5.1
        }
    }

    static func cake(_ ctx: CGContext, _ b: CGPoint, rng r: inout RNG) {
        let sponge = r.pick([RGBA(0x7A3A1E), RGBA(0xF0D8B0), RGBA(0xE89AA8), RGBA(0xB8742E)])
        strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 1.6)], RGBA(0xD8DCE8), 0.6)        // the stand
        fillRect(ctx, R(b.x - 3.6, b.y + 1.6, 7.2, 0.6), RGBA(0xE8ECF4))
        fillRect(ctx, R(b.x - 3, b.y + 2.2, 6, 3.2), sponge)
        fillRound(ctx, R(b.x - 3.2, b.y + 4.4, 6.4, 1.6), 0.8, RGBA(0xFFFAF2))
        for dx: CGFloat in [-2, 0.2, 2.1] { fillCircle(ctx, P(b.x + dx, b.y + 4.3), 0.55, RGBA(0xFFFAF2)) }
        fillCircle(ctx, P(b.x, b.y + 6.4), 0.7, RGBA(0xD8242F))
    }

    static func gingerbreadMan(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let g = RGBA(0xA8642A)
        ctx.setLineCap(.round)
        strokeLine(ctx, [P(b.x - h * 0.2, b.y + h * 0.08), P(b.x, b.y + h * 0.5), P(b.x + h * 0.2, b.y + h * 0.08)], g, h * 0.2)
        strokeLine(ctx, [P(b.x - h * 0.32, b.y + h * 0.58), P(b.x + h * 0.32, b.y + h * 0.58)], g, h * 0.18)
        strokeLine(ctx, [P(b.x, b.y + h * 0.4), P(b.x, b.y + h * 0.62)], g, h * 0.3)
        ctx.setLineCap(.butt)
        fillCircle(ctx, P(b.x, b.y + h * 0.82), h * 0.2, g)
        fillCircle(ctx, P(b.x, b.y + h * 0.56), h * 0.045, .white)
        fillCircle(ctx, P(b.x, b.y + h * 0.42), h * 0.045, .white)
    }

    static func gingerbreadHouse(_ ctx: CGContext, _ b: CGPoint) {
        let g = RGBA(0x9A5A26)
        fillRect(ctx, R(b.x - 3.4, b.y, 6.8, 4), g)
        let roof = [P(b.x - 4.2, b.y + 4), P(b.x, b.y + 7.6), P(b.x + 4.2, b.y + 4)]
        fillPoly(ctx, roof, g.scaled(0.86))
        ctx.setLineJoin(.round)
        strokeLine(ctx, roof, RGBA(0xFFFAF2), 0.8)
        fillRect(ctx, R(b.x - 0.8, b.y, 1.6, 2.4), RGBA(0xD8242F))
        fillCircle(ctx, P(b.x - 2.1, b.y + 2.3), 0.55, RGBA(0xFFE680))
        fillCircle(ctx, P(b.x + 2.1, b.y + 2.3), 0.55, RGBA(0xFFE680))
        fillCircle(ctx, P(b.x, b.y + 5.2), 0.5, RGBA(0x38F07E))
    }

    static func mannequin(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, rng r: inout RNG) {
        let coat = r.pick([RGBA(0xB8202C), RGBA(0x1F6A45), RGBA(0xB88A4A), RGBA(0x24407E), RGBA(0xE8E0D0), RGBA(0x5A2A6A)])
        let scarf = r.pick([RGBA(0xF2F2F2), RGBA(0xD8242F), RGBA(0x1F8A4A), RGBA(0xE0B040)])
        let u = h / 20
        strokeLine(ctx, [P(b.x, b.y), P(b.x, b.y + 5 * u)], RGBA(0x3A2A1A), 0.6)
        fillEllipse(ctx, R(b.x - 2.4 * u, b.y, 4.8 * u, 0.9 * u), RGBA(0x3A2A1A))
        fillPoly(ctx, [P(b.x - 4.2 * u, b.y + 4 * u), P(b.x + 4.2 * u, b.y + 4 * u), P(b.x + 3 * u, b.y + 14 * u), P(b.x - 3 * u, b.y + 14 * u)], coat)
        fillRect(ctx, R(b.x - 0.3 * u, b.y + 4 * u, 0.6 * u, 10 * u), coat.scaled(0.72))
        fillRect(ctx, R(b.x - 4.4 * u, b.y + 4 * u, 8.8 * u, 1 * u), coat.scaled(0.72))
        fillRect(ctx, R(b.x - 3.2 * u, b.y + 13.2 * u, 6.4 * u, 1.6 * u), scarf)
        fillRect(ctx, R(b.x + 1.2 * u, b.y + 9.4 * u, 1.5 * u, 4 * u), scarf.scaled(0.86))
        fillEllipse(ctx, R(b.x - 1.5 * u, b.y + 14.6 * u, 3 * u, 3.4 * u), RGBA(0xF0E4D0))
        ctx.saveGState()                                                           // a toque
        ctx.clip(to: R(b.x - 2 * u, b.y + 16.6 * u, 4 * u, 3 * u))
        fillEllipse(ctx, R(b.x - 1.8 * u, b.y + 14.9 * u, 3.6 * u, 3.9 * u), scarf.scaled(0.9))
        ctx.restoreGState()
        fillRect(ctx, R(b.x - 1.9 * u, b.y + 16.4 * u, 3.8 * u, 0.8 * u), .white)
        fillCircle(ctx, P(b.x, b.y + 19.2 * u), 0.7 * u, .white)
    }

    static func person(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat, _ c: RGBA) {
        fillRound(ctx, R(b.x - h * 0.28, b.y, h * 0.56, h * 0.66), h * 0.2, c)
        fillCircle(ctx, P(b.x, b.y + h * 0.82), h * 0.17, c)
    }

    static func poinsettia(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat, rng r: inout RNG) {
        fillPoly(ctx, [P(b.x - s * 0.55, b.y + s * 0.8), P(b.x + s * 0.55, b.y + s * 0.8), P(b.x + s * 0.4, b.y), P(b.x - s * 0.4, b.y)], RGBA(0xE0B040))
        fillCircle(ctx, P(b.x, b.y + s * 1.25), s * 0.82, RGBA(0x1C6A3A))
        let red = r.chance(0.8) ? RGBA(0xD8202C) : RGBA(0xFFF2E6)
        for i in 0..<6 {
            let a = CGFloat(i) / 6 * 2 * .pi + 0.3
            ctx.saveGState()
            ctx.translateBy(x: b.x, y: b.y + s * 1.35)
            ctx.rotate(by: a)
            fillEllipse(ctx, R(0, -s * 0.2, s * 0.78, s * 0.4), red)
            ctx.restoreGState()
        }
        fillCircle(ctx, P(b.x, b.y + s * 1.35), s * 0.16, RGBA(0xFFE680))
    }

    static func jersey(_ ctx: CGContext, _ c: CGPoint, _ s: CGFloat, _ body: RGBA, _ stripe: RGBA) {
        let w = s * 0.5, h = s
        strokeLine(ctx, [P(c.x, c.y + h * 0.62), P(c.x, c.y + h * 0.8)], RGBA(0x3A2A1A), 0.4)
        let pts = [P(c.x - w, c.y - h * 0.5), P(c.x + w, c.y - h * 0.5), P(c.x + w, c.y + h * 0.18), P(c.x + w * 1.75, c.y - h * 0.02),
                   P(c.x + w * 2.05, c.y + h * 0.2), P(c.x + w * 0.9, c.y + h * 0.5), P(c.x + w * 0.3, c.y + h * 0.5), P(c.x, c.y + h * 0.4),
                   P(c.x - w * 0.3, c.y + h * 0.5), P(c.x - w * 0.9, c.y + h * 0.5), P(c.x - w * 2.05, c.y + h * 0.2),
                   P(c.x - w * 1.75, c.y - h * 0.02), P(c.x - w, c.y + h * 0.18)]
        fillPoly(ctx, pts, body)
        clipped(ctx, to: pts) {
            fillRect(ctx, R(c.x - w * 2.2, c.y - h * 0.36, w * 4.4, h * 0.1), stripe)
            fillRect(ctx, R(c.x - w * 2.2, c.y + h * 0.08, w * 4.4, h * 0.07), stripe)
        }
        fillPoly(ctx, mapleLeaf(P(c.x, c.y - h * 0.16), h * 0.3), stripe)
    }

    static func skate(_ ctx: CGContext, _ b: CGPoint, _ s: CGFloat) {
        fillRect(ctx, R(b.x - s * 0.5, b.y, s, s * 0.1), RGBA(0xD8E0EC))
        strokeLine(ctx, [P(b.x - s * 0.3, b.y + s * 0.1), P(b.x - s * 0.3, b.y + s * 0.26)], RGBA(0xD8E0EC), 0.5)
        strokeLine(ctx, [P(b.x + s * 0.3, b.y + s * 0.1), P(b.x + s * 0.3, b.y + s * 0.26)], RGBA(0xD8E0EC), 0.5)
        fillPoly(ctx, [P(b.x - s * 0.5, b.y + s * 0.26), P(b.x + s * 0.46, b.y + s * 0.26), P(b.x + s * 0.46, b.y + s * 0.5),
                       P(b.x + s * 0.1, b.y + s * 0.56), P(b.x + s * 0.1, b.y + s), P(b.x - s * 0.36, b.y + s), P(b.x - s * 0.36, b.y + s * 0.5)],
                 RGBA(0x16161C))
        fillRect(ctx, R(b.x - s * 0.36, b.y + s * 0.88, s * 0.46, s * 0.12), RGBA(0xF4F4F4))
    }

    static func trophy(_ ctx: CGContext, _ b: CGPoint, _ h: CGFloat) {
        let silver = RGBA(0xD8E0EC)
        fillRect(ctx, R(b.x - h * 0.24, b.y, h * 0.48, h * 0.34), silver.scaled(0.8))
        fillRect(ctx, R(b.x - h * 0.17, b.y + h * 0.34, h * 0.34, h * 0.22), silver)
        fillRect(ctx, R(b.x - h * 0.05, b.y + h * 0.56, h * 0.1, h * 0.14), silver.scaled(0.85))
        ctx.saveGState()
        ctx.clip(to: R(b.x - h * 0.3, b.y + h * 0.7, h * 0.6, h * 0.3))
        fillEllipse(ctx, R(b.x - h * 0.24, b.y + h * 0.7, h * 0.48, h * 0.6), silver)
        ctx.restoreGState()
        fillRect(ctx, R(b.x - h * 0.26, b.y + h * 0.97, h * 0.52, h * 0.05), .white)
    }
}
