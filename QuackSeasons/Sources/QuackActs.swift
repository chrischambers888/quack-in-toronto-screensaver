import AppKit
import QuartzCore

/// One thing Quack knows how to do.
///
/// He works through every act open to him, in a fresh order each time round, before doing any of
/// them twice. An act writes a `Script`: where he goes, how he stands, and cues for anything else.
/// Each helper on `Script` starts from where the last one left off (`s.t` is the time the script
/// has reached and `s.p` where he is by then), except `key`, `hop`, `wobble` and `cue`, which
/// add something from `s.t` onwards without taking up any time themselves.
struct Act {
    let name: String
    /// For something done at a particular kind of place.
    var place: ((Spot.Kind) -> Bool)? = nil
    /// It takes him out of the picture for a while. He puts these off when a place he means to visit is about to come by.
    var outing = false
    /// Writes the script. Returns false, having done nothing, if it cannot be done just now.
    let start: (QuackDirector, QuackDirector.Script, CFTimeInterval) -> Bool

    /// Something he can do anywhere on the sidewalk.
    static func anywhere(_ name: String, _ f: @escaping (QuackDirector, QuackDirector.Script) -> Void) -> Act {
        Act(name: name) { d, s, _ in
            f(d, s)
            return true
        }
    }

    /// Something he does at a place marked with `plan.mark(.place("…"), x:)`. He still has to walk there: `s.go(to: spot.abs, speed: 23)`.
    static func at(_ name: String, place: String, _ f: @escaping (QuackDirector, QuackDirector.Script, Spot) -> Void) -> Act {
        at(name, { if case .place(let n) = $0 { return n == place } else { return false } }, f)
    }

    static func at(_ name: String, _ want: @escaping (Spot.Kind) -> Bool, _ f: @escaping (QuackDirector, QuackDirector.Script, Spot) -> Void) -> Act {
        Act(name: name, place: want) { d, s, now in
            guard let sp = d.spot(s, now, want) else { return false }
            d.used.insert(sp.id)
            f(d, s, sp)
            return true
        }
    }

    /// He runs off (ahead of us, or back the way we came), and then `steps` happen one after the other while he is out of the picture.
    /// Each step installs a script of its own, which must leave him `.ahead` or `.behind`; he comes back by himself after the last.
    /// A step returns false to be asked again a moment later.
    static func outing(_ name: String, ahead: Bool, _ steps: [(QuackDirector, CFTimeInterval) -> Bool]) -> Act {
        Act(name: name, outing: true) { d, s, _ in
            if ahead { d.dashOff(s) } else { d.dashBack(s) }
            d.chain = steps
            return true
        }
    }
}

extension QuackDirector {

    /// Things he does in any season.
    static var everydayActs: [Act] {
        [
            .at("shop", { if case .door = $0 { return true } else { return false } }) { $0.visitShop($1, $2) },
            .at("window", { if case .window = $0 { return true } else { return false } }) { $0.windowShop($1, $2) },
            .at("arena", { if case .arena = $0 { return true } else { return false } }) { $0.visitShop($1, $2) },
            .at("stall", { if case .stall = $0 { return true } else { return false } }) { $0.visitStall($1, $2) },
            .at("bench", { if case .bench = $0 { return true } else { return false } }) { $0.sit($1, $2) },
            Act(name: "perch", place: { if case .sign = $0 { return true } else { return false } }) { d, s, now in
                let x = s.p.x
                guard let sp = d.plan.spots.first(where: { sp in
                    guard !d.used.contains(sp.id), case .sign(let tops) = sp.kind else { return false }
                    let hx = d.holderX(sp.abs, at: now)
                    return tops.contains { top in d.within(hx + top, of: x, speed: 30) }
                }) else { return false }
                d.perch(s, sp)
                return true
            },
            Act(name: "tram", outing: true) { d, s, now in
                guard d.scene.tramFree(at: now), s.p.x > d.W * 0.3 else { return false }
                d.boardTram(s)
                return true
            },
            Act(name: "roof", outing: true) { d, s, now in
                guard d.scene.tramFree(at: now), s.p.x > d.W * 0.3 else { return false }
                d.roofRide(s)
                return true
            },
            Act(name: "chase", outing: true) { d, s, now in
                guard d.scene.tramFree(at: now), d.W > 620 else { return false }                 // he gives up a good way back from where he started
                d.chase(s)
                return true
            },
            .outing("peek", ahead: false, [{ d, now in d.peek(now); return true }]),
            .anywhere("carol") { $0.carol($1) },
        ]
    }

    /// Things that need snow on the ground, and ice in the square.
    static var snowActs: [Act] {
        var list: [Act] = [
            Act(name: "skate", place: { if case .rink = $0 { return true } else { return false } }) { d, s, now in
                let x = s.p.x
                guard let sp = d.plan.spots.first(where: { sp in
                    guard !d.used.contains(sp.id), case .rink(let w) = sp.kind else { return false }
                    let hx = d.holderX(sp.abs, at: now)
                    let far = hx + w - 226
                    let a = max(hx + 56, min(x + 24, far)), time = abs(a - x) / 26 + (hx + w - 56 - a) / 42      // to where he steps on, and then right across
                    return hx + 56 < x + 300 && far - max(0, x - far) * d.v0 / 26 > 200 && hx + w - 56 - d.v0 * time < d.W - 24
                }) else { return false }
                d.skate(s, sp)
                return true
            },
            .anywhere("slip") { $0.slip($1) },
            .anywhere("snowball") { $0.snowball($1) },
            .anywhere("snowduck") { $0.snowDuck($1) },
            .anywhere("snowman") { $0.snowman($1) },
            .anywhere("angel") { $0.angel($1) },
            .anywhere("bigball") { $0.bigBall($1) },
            .anywhere("snowdive") { $0.snowDive($1) },
            Act(name: "slide", outing: true) { d, s, _ in
                let left = d.slideLeftNext
                if left { d.dashOff(s) } else { d.dashBack(s) }
                d.chain = [{ d, now in d.bellySlide(now, rightward: !left); return true }]
                d.slideLeftNext.toggle()
                return true
            },
        ]
        if Env.weather.precip == .snow || (Env.holiday == .christmas && Env.weather.precip == .none) { list.append(.anywhere("flakes") { $0.catchFlakes($1) }) }
        return list
    }

    static var christmasActs: [Act] {
        [
            .outing("sleigh", ahead: false, [{ d, now in
                guard d.scene.offerSanta(now) else { return false }
                d.hitchSanta(now)
                return true
            }]),
            Act(name: "wave") { d, s, now in
                guard d.scene.offerSanta(now) else { return false }
                d.wave(s)
                return true
            },
        ]
    }
}
