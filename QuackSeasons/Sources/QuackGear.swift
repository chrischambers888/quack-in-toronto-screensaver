import AppKit
import QuartzCore

/// Which way he is turned: a thing he wears or carries may have to be drawn differently for each.
enum QuackView { case front, back, side }

/// Something Quack wears. Each slot is a fixed place on him, and moves with that part of him.
///
/// The part's hinge (the origin of the box it is drawn in) goes at:
///
///     slot    front and back                                        side (facing right)
///     .body   the ground between his feet; over the body, under     the same; over the body, under the
///             the head (body 28 wide, from 2.5 up to 29)            near wing (body from -13 to 12)
///     .neck   the middle of his neck, 25.6 up                       (4.4, 25.4)
///     .hood   where the head joins, 27 up; over the head but        (6.2, 26.4); over the head, under the bill
///             under the bill (head from -13.5 to 15, -4 to 12.5)    (head from -11 to 11.6, -3 to 10)
///     .eyes   the same, over the bill too. Eyes at (-7.2, 6.3)      the same. His eye is at (6.5, 5.2)
///             and (6.9, 5.5), about 1.5 across
///     .hat    the top of the head, tilted with it: the middle of the brim, which is about 20 across
struct Wear {
    enum Slot: CaseIterable { case body, neck, hood, eyes, hat }
    let name: String
    let slot: Slot
    /// Draws it, at so many pixels to the unit. nil if there is nothing to see from there.
    let make: (QuackView, CGFloat) -> QuackArt.Part?
    init(_ name: String, _ slot: Slot, _ make: @escaping (QuackView, CGFloat) -> QuackArt.Part?) {
        self.name = name
        self.slot = slot
        self.make = make
    }
}

/// Something Quack carries. The hinge is where he holds it: about 10 units up at his right hand side (our
/// left) from the front, and in front of his chest, 17 up, from the side.
struct Carry {
    let name: String
    let make: (QuackView, CGFloat) -> QuackArt.Part?
    init(_ name: String, _ make: @escaping (QuackView, CGFloat) -> QuackArt.Part?) {
        self.name = name
        self.make = make
    }
    static func item(_ k: QuackArt.Item) -> Carry {
        let nudge: CGPoint
        switch k {
        case .stick: nudge = P(-2, -6)
        case .tree: nudge = P(1, -6)
        case .pizza: nudge = P(1, 2)
        default: nudge = .zero
        }
        return Carry("item-\(k)") { _, s in
            let p = QuackArt.item(k, scale: s)
            return QuackArt.Part(bmp: p.bmp, origin: P(p.origin.x - nudge.x, p.origin.y - nudge.y))
        }
    }
}

// MARK: - His wardrobe for any time of year

extension Wear {
    static let toque = Wear("toque", .hat) { _, s in QuackArt.toque(scale: s) }
    static let snowCap = Wear("snowCap", .hat) { _, s in QuackArt.snowCap(scale: s) }
    static let scarf = Wear("scarf", .neck) { v, s in QuackArt.scarf(scale: s, side: v == .side) }

    static let sunglasses = Wear("sunglasses", .eyes) { v, s in
        guard v != .back else { return nil }
        return QuackArt.part(R(-15, 0, 30, 12), scale: s) { ctx in
            let lens = RGBA(0x14141C), rim = RGBA(0xF04A6A)
            func glass(_ c: CGPoint, _ rx: CGFloat, _ ry: CGFloat, _ rot: CGFloat) {
                let p = QuackArt.ellipse(c, rx, ry, rot: rot)
                QuackArt.outline(ctx, [p], width: 0.9)
                ctx.addPath(p)
                ctx.setFillColor(rim.cg)
                ctx.fillPath()
                ctx.addPath(QuackArt.ellipse(c, rx - 0.7, ry - 0.7, rot: rot))
                ctx.setFillColor(lens.cg)
                ctx.fillPath()
                QuackArt.crease(ctx, [P(c.x - rx * 0.45, c.y + ry * 0.1), P(c.x - rx * 0.1, c.y + ry * 0.5)], RGBA(0xFFFFFF, 0.75), 0.6)
            }
            if v == .side {
                strokeLine(ctx, [P(-3, 6.4), P(6, 5.8)], QuackArt.ink, 1.9)
                strokeLine(ctx, [P(-3, 6.4), P(6, 5.8)], rim, 1.0)
                glass(P(7.0, 5.3), 3.1, 3.3, -0.15)
            } else {
                strokeLine(ctx, [P(-4, 6.7), P(4, 6.2)], QuackArt.ink, 1.9)
                strokeLine(ctx, [P(-4, 6.7), P(4, 6.2)], rim, 1.0)
                glass(P(-7.2, 6.3), 4.2, 3.6, 0.1)
                glass(P(6.9, 5.6), 4.0, 3.4, -0.18)
            }
        }
    }
}

extension Carry {
    /// Up whenever it rains.
    static let umbrella = Carry("umbrella") { v, s in
        // he leans it so that it is over his head rather than beside it
        let side = v == .side
        let top = side ? P(-7, 31) : P(11, 36)
        return QuackArt.part(side ? R(-29, -8, 44, 52) : R(-11, -8, 45, 58), scale: s) { ctx in
            ctx.setLineCap(.round)
            let foot = P(-top.x * 0.1, -5)
            strokeLine(ctx, [foot, top], QuackArt.ink, 2.0)
            strokeLine(ctx, [foot, top], RGBA(0xD8C8A8), 0.9)
            QuackArt.crease(ctx, [foot, P(foot.x + 1.2, foot.y - 1.8), P(foot.x + 3.0, foot.y - 0.6)], QuackArt.ink, 1.9)
            QuackArt.crease(ctx, [foot, P(foot.x + 1.2, foot.y - 1.8), P(foot.x + 3.0, foot.y - 0.6)], RGBA(0xB05A2A), 1.0)
            ctx.setLineCap(.butt)
            ctx.translateBy(x: top.x, y: top.y)
            ctx.rotate(by: side ? 0.14 : -0.2)
            // the canopy: six panels, scalloped along the bottom
            let w: CGFloat = 19.5, h: CGFloat = 11
            let edge: [CGFloat] = [-1, -0.62, -0.2, 0.2, 0.62, 1]
            func panel(_ i: Int) -> CGPath {
                let a = P(edge[i] * w, -h * 0.55), b = P(edge[i + 1] * w, -h * 0.55), apex = P(0, h * 0.5)
                let p = CGMutablePath()
                p.move(to: a)
                p.addQuadCurve(to: b, control: P((a.x + b.x) / 2, a.y + 3.4))
                p.addQuadCurve(to: apex, control: P(b.x * 0.92, h * 0.42))
                p.addQuadCurve(to: a, control: P(a.x * 0.92, h * 0.42))
                p.closeSubpath()
                return p
            }
            let panels = (0..<5).map(panel)
            QuackArt.outline(ctx, panels, width: 0.55)
            for (i, p) in panels.enumerated() {
                ctx.addPath(p)
                ctx.setFillColor((i % 2 == 0 ? RGBA(0xE0303A) : RGBA(0xF8F2E4)).scaled(1 - 0.07 * CGFloat(i)).cg)
                ctx.fillPath()
            }
            QuackArt.crease(ctx, [P(-w * 0.62, 0), P(-w * 0.34, h * 0.3)], RGBA(0xFFFFFF, 0.5), 0.8)
            strokeLine(ctx, [P(0, h * 0.5), P(0, h * 0.5 + 2.6)], QuackArt.ink, 1.3)
        }
    }
}
