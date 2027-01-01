import AppKit
import QuartzCore

/// Decides what comes next along the street: a block of shops, then one of the set pieces
/// (the arena, a park, the Christmas market, the square), then shops again, round and round.
final class StreetPlan {
    /// Makes one piece of the street at `x` (in the strip's own units, y = 0 being the sidewalk) when its turn comes.
    typealias Maker = (inout RNG, CGFloat) -> StripItem

    private let route: [String]
    private var queue: [Maker] = []
    let scale: CGFloat                              // pixels per unit, to draw at
    let wu: CGFloat                                 // width of the screen in the strip's units
    private var step = 0
    private var deck: [ShopArt.Shop]
    private var card = 0
    private var wares: [String]
    private var ware = 0
    private var opening = true

    /// Places along the street that Quack can do something at, in the strip's absolute units.
    private(set) var spots: [Spot] = []
    private var shift: CGFloat = 0                  // absolute minus local, for the item being made
    private var nextID = 0

    /// Queues one piece of street. `make` draws it when it is about to come into view.
    func add(_ make: @escaping Maker) { queue.append(make) }
    func addGap(_ w: CGFloat) { queue.append(StreetPlan.gap(w)) }

    /// Tells Quack there is something to do at `x`. Call it from within a `Maker`, in the same coordinates as the art.
    func mark(_ kind: Spot.Kind, x: CGFloat, y: CGFloat = QuackDirector.ground) {
        nextID += 1
        spots.append(Spot(kind: kind, abs: x + shift, y: y, id: nextID))
    }

    func forget(before abs: CGFloat) { spots.removeAll { $0.abs < abs } }

    init(scale: CGFloat, viewWidth: CGFloat, first: String?, seed: UInt64) {
        self.scale = scale
        wu = viewWidth
        var r = RNG(seed)
        route = Env.dressing.route
        deck = ShopArt.shops
        wares = MarketArt.wares
        // the shops that are only here for the season get a good place near the front
        let special = Env.dressing.extraShops
        for i in stride(from: deck.count - 1, to: 0, by: -1) { deck.swapAt(i, r.int(0, i)) }
        for i in stride(from: wares.count - 1, to: 0, by: -1) { wares.swapAt(i, r.int(0, i)) }
        for (k, shop) in special.enumerated() { deck.insert(shop, at: min(deck.count, 1 + k * 4 + r.int(0, 2))) }
        if let first, let i = route.firstIndex(of: first) {
            step = i                                    // testing: open on the scene asked for, a little way in
            opening = false
            queue.append(StreetPlan.gap(first == "shops" ? 150 : 640))
        }
    }

    func next(_ r: inout RNG, x: CGFloat, absX: CGFloat) -> StripItem {
        shift = absX - x
        while queue.isEmpty { refill(&r) }
        return queue.removeFirst()(&r, x)
    }

    // MARK: Helpers

    private static func gap(_ w: CGFloat) -> Maker {
        { _, x in StripItem(layers: [], maxX: x, next: x + w) }
    }

    static func item(_ layers: Placed, x: CGFloat, width: CGFloat) -> StripItem {
        var maxX = x + width
        for l in layers { maxX = max(maxX, l.layer.frame.maxX) }
        return StripItem(layers: layers, maxX: maxX, next: x + width)
    }

    /// Street props are made for the kerbside strip, whose planes are numbered differently.
    static func remap(_ p: Placed) -> Placed {
        p.map { (plane: $0.plane >= 2 ? 2 : 1, layer: $0.layer) }
    }

    private func refill(_ r: inout RNG) {
        let kind = route[step % route.count]
        step += 1
        if Env.dressing.segment(kind, plan: self, rng: &r) { return }
        switch kind {
        case "arena": arena()
        case "park": park(&r)
        case "market": market(&r)
        case "square": square(&r)
        default: shops(&r)
        }
    }

    // MARK: Segments

    private func shops(_ r: inout RNG) {
        var count = r.int(3, 5)
        if opening {
            // The first block is cut to length so the arena is coming into view as the saver starts.
            count = max(4, Int((wu * 0.62 + 70) / 122))
            opening = false
        }
        let s = scale
        var tall = false                                    // at most one taller block per run of shops
        for i in 0..<count {
            if !tall && i > 0 && i < count - 1 && r.chance(0.10) {
                tall = true
                queue.append { r, x in                      // an apartment block among the shops
                    let b = BuildingArt.make(&r, .near, scale: s)
                    b.layer.position = P(x - b.padX, 0)
                    return StripItem(layers: [(1, b.layer)], maxX: x + b.width + b.padX, next: x + b.width)
                }
                continue
            }
            let shop = deck[card % deck.count]
            card += 1
            queue.append { [unowned self] r, x in
                let out = ShopArt.building(&r, shop: shop, scale: s)
                for d in out.doors { self.mark(.door(shop.kind), x: x + d) }
                for w in out.windows { self.mark(.window, x: x + w) }
                out.layer.position = P(x - out.padX, -ShopArt.apron)
                return StripItem(layers: [(1, out.layer)], maxX: x + out.width + out.padX, next: x + out.width)
            }
        }
        queue.append { r, x in                              // a side street, with a tree on the corner
            let w = r.range(46, 70)
            let tree = StreetArt.fir(at: P(x + w / 2, Env.snowy ? 6 : 2), height: r.range(84, 126), decorated: true, grand: false, scale: s, rng: &r)
            return StreetPlan.item(StreetPlan.remap(tree), x: x, width: w)
        }
    }

    private func arena() {
        let s = scale
        queue.append(StreetPlan.gap(22))
        queue.append { [unowned self] r, x in
            let out = ArenaArt.scotiabankArena(scale: s, rng: &r)
            for d in out.doors { self.mark(.arena, x: x + d) }
            out.layer.position = P(x - out.padX, -ShopArt.apron)
            return StripItem(layers: [(1, out.layer)], maxX: x + out.width + out.padX, next: x + out.width)
        }
        queue.append(StreetPlan.gap(22))
    }

    private func park(_ r: inout RNG) {
        let s = scale
        let script: [String] = r.chance(0.5) ? ["trees", "gazebo", "grand", "trees"] : ["trees", "grand", "gazebo", "snowmen", "trees"]
        let cellW: CGFloat = 150
        let total = CGFloat(script.count) * cellW
        let seed = r.next()
        for (i, kind) in script.enumerated() {
            let px = CGFloat(i) * cellW
            queue.append { [unowned self] r, x in
                var layers: Placed = ParkArt.mound(at: x, px: px, width: cellW, total: total, scale: s, seed: seed)
                func ground(_ dx: CGFloat) -> CGPoint { P(x + dx, ParkArt.groundY(px + dx, total: total, seed: seed)) }
                func fir(_ dx: CGFloat, _ lo: CGFloat, _ hi: CGFloat, grand: Bool = false) {
                    layers += StreetPlan.remap(StreetArt.fir(at: ground(dx), height: r.range(lo, hi), decorated: grand || r.chance(0.45),
                                                             grand: grand, scale: s, rng: &r))
                }
                switch kind {
                case "gazebo":
                    fir(12, 60, 92)
                    fir(140, 60, 92)
                    layers += ParkArt.gazebo(at: ground(75), scale: s, rng: &r)
                case "grand":
                    layers += StreetPlan.remap(Env.dressing.centrepiece(at: ground(75), height: r.range(188, 226), scale: s, rng: &r))
                    layers += StreetPlan.remap(Env.dressing.parkPiece(at: ground(20), scale: s, rng: &r))
                    layers += StreetPlan.remap(StreetArt.bench(at: ground(130), scale: s))
                    self.mark(.bench, x: x + 130, y: ground(130).y + 15)
                case "snowmen":
                    layers += StreetPlan.remap(Env.dressing.tree(at: ground(40), scale: s, rng: &r))
                    layers += StreetPlan.remap(Env.dressing.parkPiece(at: ground(94), scale: s, rng: &r))
                    layers += StreetPlan.remap(Env.dressing.parkPiece(at: ground(126), scale: s, rng: &r))
                default:
                    layers += StreetPlan.remap(Env.dressing.tree(at: ground(r.range(34, 50)), scale: s, rng: &r))
                    fir(r.range(88, 100), 90, 150)
                    fir(r.range(122, 136), 60, 110)
                    if r.chance(0.6) {
                        layers += StreetPlan.remap(StreetArt.bench(at: ground(66), scale: s))
                        self.mark(.bench, x: x + 66, y: ground(66).y + 15)
                    }
                }
                if kind != "gazebo" { layers += ParkArt.fence(at: x, width: cellW, scale: s) }
                return StreetPlan.item(layers, x: x, width: cellW)
            }
        }
    }

    private func market(_ r: inout RNG) {
        let s = scale
        var cells: [(String, CGFloat)] = [("arch", 198), ("stall", 104), ("stall", 104), ("tree", 176)]
        for _ in 0..<r.int(2, 3) { cells.append(("stall", 104)) }
        cells.append(("end", 30))
        for (kind, w) in cells {
            let name = wares[ware % wares.count]
            if kind == "stall" { ware += 1 }
            queue.append { [unowned self] r, x in
                var layers: Placed = []
                switch kind {
                case "arch": layers += MarketArt.arch(at: x + 11, scale: s, rng: &r)
                case "stall":
                    layers += MarketArt.stall(at: x + 9, name: name, scale: s, rng: &r)
                    self.mark(.stall, x: x + 52)
                case "tree":
                    layers += StreetPlan.remap(Env.dressing.centrepiece(at: P(x + w / 2, 5), height: r.range(206, 236), scale: s, rng: &r))
                default: break
                }
                // lamps run overhead from this cell's pole to the next one
                if kind != "arch" { layers += MarketArt.festoon(at: x, span: kind == "end" ? 0 : w, scale: s, rng: &r) }
                return StreetPlan.item(layers, x: x, width: w)
            }
        }
        queue.append(StreetPlan.gap(18))
    }

    private func square(_ r: inout RNG) {
        let s = scale
        let rinkW: CGFloat = 470
        queue.append(StreetPlan.gap(14))
        queue.append { [unowned self] r, x in
            var layers = SquareArt.rink(at: x, width: rinkW, scale: s, rng: &r)
            let sign = SquareArt.torontoSign(at: 0, scale: s, rng: &r)
            for l in sign.layers { l.layer.position.x += x + (rinkW - sign.width) / 2 }
            if Env.dressing.frozen { self.mark(.rink(width: rinkW), x: x, y: 1) } else { self.mark(.place("pool"), x: x + rinkW * 0.5) }
            self.mark(.sign(tops: sign.tops), x: x + (rinkW - sign.width) / 2, y: sign.topY)
            layers += sign.layers
            return StreetPlan.item(layers, x: x, width: rinkW)
        }
        queue.append { r, x in
            var layers = StreetPlan.remap(Env.dressing.centrepiece(at: P(x + 84, 5), height: r.range(206, 236), scale: s, rng: &r))
            layers += StreetPlan.remap(Env.dressing.parkPiece(at: P(x + 152, 4), scale: s, rng: &r))
            return StreetPlan.item(layers, x: x, width: 176)
        }
        queue.append(StreetPlan.gap(14))
    }
}
