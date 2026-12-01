import Foundation

public enum RoomGenerator {
    // Named arrangements give each room a legible route. Pairs share a tier
    // and permit lateral shortcuts. Coordinates are authored at 320 world units.
    private struct Shelf { let left, width: Int }
    private static func s(_ left: Int, _ width: Int) -> Shelf { Shelf(left: left, width: width) }
    private static let patterns: [[[Shelf]]] = [
        [[s(32,80),s(203,82)],[s(92,110)],[s(23,83),s(192,91)],[s(104,94)],[s(32,82),s(221,67)]],
        [[s(65,94),s(226,64)],[s(147,99)],[s(66,97)],[s(11,77),s(170,75)],[s(89,93)]],
        [[s(16,83),s(180,102)],[s(72,81),s(216,77)],[s(142,69)],[s(57,87),s(210,85)],[s(124,81)]],
        [[s(55,71),s(186,99)],[s(14,64),s(126,85)],[s(60,91),s(213,73)],[s(132,100)],[s(46,77)]],
        [[s(18,104),s(213,72)],[s(93,75),s(239,68)],[s(24,83),s(158,78)],[s(78,85),s(226,73)],[s(134,86)]],
        [[s(33,76),s(196,91)],[s(90,105)],[s(16,84),s(211,75)],[s(110,82)],[s(39,69),s(206,79)]]
    ]
    private static let titles = [
        ["The Winding Hall","Flywheel Stair","Pendulum Yard","Switch Loft","Spindle Crossing","Lantern Gallery"],
        ["Dewglass House","Fern Ladder","Root Lanterns","Orchid Press","Canopy Walk","The Pollen Loft"],
        ["Cinder Gallery","Annealing Stair","Furnace Crown","Ash Exchange","Ember Crossing","Vitrified Loft"]
    ]

    // Two staircases feed an open shaft. The bottom shelf on either side
    // clears the first floor sweep. The high bridge gives a clean stomp line
    // onto the bell, with an exposed jump back when it crosses to the far side.
    private static let bellPerches = [
        [s(20,80), s(220,80)], [s(76,58), s(186,58)],
        [s(28,66), s(226,66)], [s(74,59), s(187,59)], [s(126,68)]
    ]

    // One architectural rhythm per chapter. The second arrangement opens
    // alternate crossings. Bosses keep the first arrangement without jitter.
    private static func layout(world: JourneyWorld, pattern: Int, boss: Bool) -> [[Shelf]] {
        let first = boss || pattern.isMultiple(of: 2)
        switch world {
        case .works: return boss ? bellPerches : patterns[pattern]
        case .royal:
            return first
                ? [[s(18,88),s(214,88)],[s(78,164)],[s(23,75),s(222,75)],[s(63,76),s(181,76)],[s(112,96)]]
                : [[s(38,102),s(203,84)],[s(103,116)],[s(23,82),s(199,88)],[s(75,144)],[s(41,66),s(213,67)]]
        case .rooftops:
            return first
                ? [[s(20,106),s(210,80)],[s(99,114)],[s(26,84),s(192,106)],[s(96,109)],[s(25,89),s(204,66)]]
                : [[s(34,84),s(199,96)],[s(142,91)],[s(61,103),s(225,71)],[s(24,83)],[s(90,102),s(219,64)]]
        case .clouds:
            return first
                ? [[s(22,72),s(222,72)],[s(88,58),s(174,58)],[s(35,66),s(215,66)],[s(115,86)],[s(44,67),s(209,67)]]
                : [[s(45,73),s(192,70)],[s(125,74)],[s(44,63),s(208,62)],[s(90,63),s(173,62)],[s(129,68)]]
        case .dungeons:
            return first
                ? [[s(14,119),s(194,111)],[s(96,122)],[s(19,91),s(205,95)],[s(66,66),s(176,78)],[s(108,96)]]
                : [[s(27,106),s(189,106)],[s(62,80),s(184,69)],[s(104,125)],[s(21,91),s(205,88)],[s(84,139)]]
        }
    }

    public static func make(seed: UInt64, number: Int) -> Room {
        let n = max(1, number)
        let world = JourneyWorld.at(room: n)
        var rng = SeedStream(state: seed ^ (UInt64(n) &* 0xd1b54a32d192ed03))
        let boss = n % 6 == 0
        let biome = Biome.allCases[((n - 1) / 2) % 3]
        let pattern = boss ? 0 : rng.int(patterns.count)
        let mirror = rng.int(2) == 1
        let start = Vec2(mirror ? 292 : 28, 13)
        var platforms = [Platform(id: 0, x: 0, y: start.y, width: Tuning.width)]
        let heights: [Double]
        if boss {
            heights = [47, 87, 126, 167, 210]
        } else {
            switch biome {
            case .brass: heights = [52, 92, 132, 172, 212]
            case .grove: heights = [44, 94, 122, 174, 216]
            case .kiln: heights = [56, 86, 136, 168, 219]
            }
        }
        for (tier, shelves) in layout(world: world, pattern: pattern, boss: boss).enumerated() {
            for shelf in shelves {
                let width = Double(shelf.width + (boss ? 0 : rng.int(7) - 3))
                let left = Double(shelf.left + (boss ? 0 : rng.int(11) - 5))
                let x = mirror ? Tuning.width - left - width : left
                platforms.append(Platform(id: platforms.count, x: x, y: heights[tier], width: width))
            }
        }
        // Introduce the mechanism close to the entrance, opposite a fixed landing.
        // Lamps, enemies and vents remain anchored to fixed masonry.
        if !boss, let motion = PlatformMotion(chapter: world),
           let index = platforms.indices.filter({ platforms[$0].y == heights[0] }).min(by: {
               abs(platforms[$0].x + platforms[$0].width / 2 - start.x)
                   < abs(platforms[$1].x + platforms[$1].width / 2 - start.x)
           }) {
            platforms[index].motion = motion
        }
        var slots = platforms.dropFirst().filter { $0.motion == nil }
        // Stable Fisher-Yates. Keep enemies off the ledges immediately over the entrance.
        for i in slots.indices.reversed() where i > 0 { slots.swapAt(i, rng.int(i + 1)) }
        var spawns: [Spawn] = []
        if boss {
            spawns = [Spawn(kind: .bellkeeper, position: Vec2(160, 154), platformID: 0)]
        } else if n == 1 {
            // The first crossing gives the player a close cut, a shot to return,
            // and a target above. The upper foe is outside the entrance's reach.
            let direction = mirror ? -1.0 : 1.0
            spawns.append(Spawn(kind: .crawler, position: Vec2(start.x + 86 * direction, start.y + 6), platformID: 0))
            for (height, kind) in [(heights[0], EnemyKind.sentry), (heights[2], .hopper)] {
                let shelf = platforms.filter { $0.y == height }.max {
                    abs($0.x + $0.width / 2 - start.x) < abs($1.x + $1.width / 2 - start.x)
                }!
                let midpoint = shelf.x + shelf.width / 2
                spawns.append(Spawn(kind: kind, position: Vec2(midpoint, shelf.y + kind.radius), platformID: shelf.id))
            }
        } else {
            let pool: [EnemyKind]
            switch biome {
            case .brass: pool = [.crawler,.sentry,.charger,.hopper]
            case .grove: pool = [.moth,.hopper,.crawler,.sentry]
            case .kiln: pool = [.charger,.sentry,.hopper,.moth]
            }
            let count = n % 6 == 2 ? min(4,2 + n / 12) : min(9, 2 + (n + 1) / 2)
            let groundKind = world == .works ? pool[rng.int(pool.count)] : world.signatureKind
            spawns.append(Spawn(kind: groundKind, position: Vec2(mirror ? 106 : 214, start.y + groundKind.radius), platformID: 0))
            for p in slots {
                if spawns.count >= count { break }
                let mid = p.x + p.width * 0.5
                if hypot(mid - start.x, p.y - start.y) < 62 { continue }
                let kind = world != .works && spawns.count.isMultiple(of: 3) ? world.signatureKind : pool[rng.int(pool.count)]
                spawns.append(Spawn(kind: kind, position: Vec2(mid, p.y + kind.radius + (kind == .moth ? 9 : 0)), platformID: p.id))
            }
        }
        if n % 6 == 4 {
            // The marked guard occupies a high perch; the shortest firing route
            // requires climbing. Its escorts are optional kills.
            let guardShelf = platforms.first { $0.y == heights[3] }!
            spawns.removeAll { $0.platformID == guardShelf.id }
            spawns.insert(Spawn(kind:.sentry,position:Vec2(guardShelf.x + guardShelf.width / 2,guardShelf.y + 6),platformID:guardShelf.id),at:0)
        }
        if let newcomer = visitingEnemy(in: n), let replaced = spawns.lastIndex(where: { $0.platformID != 0 }), replaced > 0 {
            // Keep the chapter's resident on the ground and the warden at the
            // head of the encounter. Give one ordinary perch to the visitor.
            var others = spawns
            others.remove(at: replaced)
            let perches = slots.filter { shelf in !others.contains { $0.platformID == shelf.id } }
            let candidates = perches.map { shelf in
                let offset = newcomer == .bobbinSpider ? -Enemy.silkLengthAtRest : newcomer.radius
                return Spawn(kind: newcomer, position: Vec2(shelf.x + shelf.width / 2, shelf.y + offset), platformID: shelf.id)
            }.filter { candidate in
                (candidate.position - start).lengthSquared >= 58 * 58 &&
                !others.contains { ($0.position - candidate.position).lengthSquared < 18 * 18 }
            }
            // A mender needs a neighbour within reach, especially on its debut.
            let nearestAlly = { (spawn: Spawn) in
                others.map { ($0.position - spawn.position).lengthSquared }.min() ?? 0
            }
            let chosen = newcomer == .giltMender
                ? candidates.min { nearestAlly($0) < nearestAlly($1) }
                : candidates.first
            if let chosen { spawns[replaced] = chosen }
        }
        var hazards: [Hazard] = []
        if n >= 3 && !boss && n % 6 != 2 {
            let options = platforms.filter { $0.id > 0 && $0.y > 68 && $0.width >= 78 && !spawns.map(\.platformID).contains($0.id) }
            for p in options.prefix(n % 6 == 4 ? 2 : 1) {
                hazards.append(Hazard(x:p.x + p.width * 0.5 - 9,y:p.y,width:18))
            }
        }
        let title = boss ? world.bossTitle : world.roomName(n, worksName: titles[Biome.allCases.firstIndex(of: biome)!][pattern])
        var room = Room(number: n, name: title, biome: biome, isBoss: boss, platforms: platforms, hazards: hazards, spawns: spawns, start: start, chapter: world)
        if room.objective == .relay {
            var previous = start.x
            // Weave across three distinct tiers; every site uses the same
            // reachable, full-width perch geometry validated below.
            for y in [heights[0], heights[2], heights[4]] {
                let p = platforms.filter { $0.y == y && $0.motion == nil }.max { abs($0.x + $0.width / 2 - previous) < abs($1.x + $1.width / 2 - previous) }!
                let x = p.x + p.width * (previous < 160 ? 0.65 : 0.35)
                room.lampSites.append(RelayLamp(id:p.id,position:Vec2(x,p.y + 10)))
                previous = x
            }
        }
        return room
    }

    private static func visitingEnemy(in room: Int) -> EnemyKind? {
        switch room {
        case 3, 5, 9, 15, 21, 27: .bobbinSpider
        case 8, 11, 17, 23, 29: .giltMender
        case 13, 16, 19, 22, 25, 28: .vaneFinch
        default: nil
        }
    }
}

public enum RoomValidator {
    /// A directed edge requires a complete successful jump using the live movement
    /// integrator and all platforms. Walking across a shelf is always possible;
    /// timed vents cycle off and occupy only a small part of their shelf.
    static func jumpOrigin(from a: Platform, on b: Platform, in room: Room) -> Double? {
        if b.y - a.y > 63 { return nil }
        let target = b.x + b.width / 2
        let nearest = max(a.x + 2, min(a.right - 2, target))
        if max(b.x - a.right, a.x - b.right) > 155 { return nil }
        for x in [nearest, a.x + a.width / 2, a.x + 2, a.right - 2] {
            var p = Player(position: Vec2(x, a.y))
            p.buffered = Tuning.jumpBuffer
            for _ in 0..<190 {
                let dx = target - p.position.x
                let axis = min(1, max(-1, dx / 9))
                _ = p.step(axis: axis, held: true, platforms: room.platforms, bonusJumps: 0)
                if p.grounded {
                    if abs(p.position.y - b.y) < 0.0001 && p.position.x >= b.x - 2 && p.position.x <= b.right + 2 { return x }
                    break
                }
                if p.position.y < b.y && p.velocity.y < 0 { break }
            }
        }
        return nil
    }

    public static func issues(in room: Room) -> [String] {
        var issues: [String] = []
        guard let first = room.platforms.first, first.id == 0, first.x == 0, first.width == Tuning.width,
              first.y == room.start.y, room.start.x >= Tuning.halfWidth, room.start.x <= Tuning.width - Tuning.halfWidth else { return ["unsafe entrance or missing floor"] }
        var reached = Set([0])
        var pending = [first]
        while let p = pending.popLast() {
            for b in room.platforms where !reached.contains(b.id) && jumpOrigin(from: p, on: b, in: room) != nil {
                reached.insert(b.id); pending.append(b)
            }
        }
        if reached.count != room.platforms.count { issues.append("unreachable shelf") }
        for (idx,p) in room.platforms.enumerated() {
            if p.id != idx || p.x < 0 || p.right > Tuning.width || p.width < 12 || p.y < 0 || p.y + Tuning.bodyHeight > Tuning.height {
                issues.append("invalid shelf")
            }
            if room.platforms.prefix(idx).contains(where: { abs(p.y - $0.y) < 4 && p.right > $0.x && p.x < $0.right }) {
                issues.append("overlapping shelves")
            }
        }
        if room.objective == .relay {
            if room.lampSites.count != 3 || Set(room.lampSites.map(\.id)).count != 3 { issues.append("invalid relay route") }
            for lamp in room.lampSites {
                guard room.platforms.indices.contains(lamp.id), reached.contains(lamp.id) else { issues.append("unreachable relay lamp"); continue }
                let p = room.platforms[lamp.id]
                if lamp.position.x < p.x + 5 || lamp.position.x > p.right - 5 || abs(lamp.position.y - p.y - 10) > 0.001 { issues.append("inaccessible relay lamp") }
            }
        }
        if room.objective == .warden && (room.spawns.first?.kind != .sentry || (room.spawns.first?.position.y ?? 0) < 150) {
            issues.append("missing marked warden")
        }
        if room.spawns.isEmpty { issues.append("empty encounter") }
        for (i,spawn) in room.spawns.enumerated() {
            guard room.platforms.indices.contains(spawn.platformID) else { issues.append("invalid enemy perch"); continue }
            let p = room.platforms[spawn.platformID]
            if !reached.contains(p.id) || (spawn.position - room.start).lengthSquared < 58 * 58 { issues.append("unsafe enemy spawn") }
            let correctlyMounted = spawn.kind == .bobbinSpider
                ? p.id != 0 && spawn.position.y == p.y - Enemy.silkLengthAtRest : spawn.position.y >= p.y + spawn.kind.radius
            if spawn.kind != .bellkeeper && (spawn.position.x < p.x || spawn.position.x > p.right || !correctlyMounted) {
                issues.append("enemy outside perch")
            }
            if room.spawns.prefix(i).contains(where: { ($0.position - spawn.position).lengthSquared < 18 * 18 }) {
                issues.append("overlapping enemy spawns")
            }
        }
        for h in room.hazards {
            if !room.platforms.contains(where: { $0.y == h.y && h.x >= $0.x + 12 && h.x + h.width <= $0.right - 12 && reached.contains($0.id) }) {
                issues.append("obstructed shelf")
            }
            if h.y == room.start.y && h.x - 12 < room.start.x && room.start.x < h.x + h.width + 12 { issues.append("obstructed entrance") }
        }
        return issues
    }
}
