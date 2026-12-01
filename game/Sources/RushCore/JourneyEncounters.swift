import Foundation

/// Capture an entire phrase at the start of its warning. A moving player,
/// a mid-phrase health change or a save/reload cannot retarget the release.
enum JourneyTell: Codable {
    case volley(bearings: [Double], speed: Double)
    case flood(heights: [Double], speed: Double, strike: Vec2)
    case lunge(to: Vec2, speed: Double)

    var lanes: [Double] {
        if case let .flood(heights, _, _) = self { return heights }
        return []
    }
    var angles: [Double] {
        if case let .volley(bearings, _) = self { return bearings }
        return []
    }
    var destination: Vec2? {
        switch self {
        case .volley: nil
        case let .flood(_, _, strike): strike
        case let .lunge(to, _): to
        }
    }

    var isValid: Bool {
        func validPoint(_ p: Vec2) -> Bool {
            (0...Tuning.width).contains(p.x) && (0...Tuning.height + 30).contains(p.y)
        }
        switch self {
        case let .volley(bearings, speed):
            return (1...16).contains(bearings.count) && bearings.allSatisfy(\.isFinite) && (1...250).contains(speed)
        case let .flood(heights, speed, strike):
            return (1...4).contains(heights.count) && heights.allSatisfy { (0...Tuning.height).contains($0) }
                && (1...250).contains(speed) && validPoint(strike)
        case let .lunge(to, speed):
            return validPoint(to) && (1...250).contains(speed)
        }
    }
}

extension GameWorld {
    /// Move at a constant world speed and stop on the published target.
    private func stepToward(_ target: Vec2, enemy: inout Enemy, speed: Double) -> Bool {
        let delta = target - enemy.position
        let step = speed * Tuning.step
        if delta.lengthSquared <= step * step {
            enemy.position = target
            return true
        }
        enemy.position = enemy.position + delta.unit * step
        return false
    }

    private func begin(_ tell: JourneyTell, enemy: inout Enemy, warning: Double) {
        enemy.journeyTell = tell
        enemy.warning = warning
        if let point = tell.destination {
            enemy.target = point
            if point.x != enemy.position.x { enemy.facing = point.x < enemy.position.x ? -1 : 1 }
        }
        if enemy.kind == .bellkeeper {
            switch tell {
            case .volley: emit(.bellRing, enemy.position)
            case let .flood(_, _, strike): emit(.bellSweep, enemy.position, to: strike)
            case let .lunge(target, _): emit(.bellAim, enemy.position, to: target)
            }
        }
    }

    private func perform(_ tell: JourneyTell, enemy: inout Enemy, recovery: Double) {
        if enemy.warning > 0 {
            enemy.warning = max(0, enemy.warning - Tuning.step)
            if enemy.warning > 0 { return }
        }
        switch tell {
        case let .volley(bearings, speed):
            for angle in bearings {
                let dir = Vec2(cos(angle), sin(angle))
                shoot(.hostile, from: enemy.position + dir * (enemy.radius + 2),
                      velocity: dir * speed, power: 1, life: 4, sourceID: enemy.id)
            }
            emit(.spark, enemy.position)
        case let .flood(heights, speed, strike):
            for height in heights {
                for direction in [-1.0, 1.0] {
                    shoot(.wave, from: Vec2(strike.x, height), velocity: Vec2(speed * direction, 0),
                          power: 1, life: 4.3, sourceID: enemy.id)
                }
            }
            emit(.pulse, strike)
        case let .lunge(target, speed):
            guard stepToward(target, enemy: &enemy, speed: speed) else { return }
            emit(.spark, target)
        }
        enemy.journeyTell = nil
        enemy.sequence += 1
        enemy.timer = recovery
    }

    private func aimedBearings(from point: Vec2, count: Int, spacing: Double) -> [Double] {
        let delta = player.center - point
        let center = atan2(delta.y, delta.x)
        return (0..<count).map { center + (Double($0) - Double(count - 1) / 2) * spacing }
    }

    private func diveTarget(radius: Double) -> Vec2 {
        Vec2(min(Tuning.width - radius, max(radius, player.center.x)),
             min(Tuning.height - radius, max(room.start.y + radius, player.center.y)))
    }

    func journeyBoss(_ enemy: inout Enemy) {
        let world = room.journeyWorld
        let intense = enemy.health * 2 <= enemy.maxHealth
        if let tell = enemy.journeyTell {
            perform(tell, enemy: &enemy, recovery: intense ? 0.80 : 1.15)
            return
        }
        let t = enemy.age
        let station: Vec2
        switch world {
        case .works: return
        case .royal: station = enemy.anchor + Vec2(sin(t * 0.55) * 62, 10 + sin(t) * 9)
        case .rooftops: station = enemy.anchor + Vec2(sin(t * 0.90) * 103, cos(t * 0.54) * 24)
        case .clouds: station = enemy.anchor + Vec2(cos(t * 0.64) * 78, 28 + sin(t * 0.84) * 29)
        case .dungeons: station = enemy.anchor + Vec2(sin(t * 0.37) * 68, -42 + sin(t * 0.75) * 15)
        }
        _ = stepToward(station, enemy: &enemy, speed: world == .dungeons ? 35 : 78)
        enemy.facing = player.center.x < enemy.position.x ? -1 : 1
        guard enemy.timer <= 0 else { return }

        let phrase: JourneyTell
        switch world {
        case .works: return
        case .royal:
            if enemy.sequence.isMultiple(of: 2) {
                phrase = .volley(bearings: aimedBearings(from: enemy.position, count: intense ? 5 : 3, spacing: 0.36), speed: 82)
            } else {
                phrase = .lunge(to: diveTarget(radius: enemy.radius), speed: intense ? 196 : 157)
            }
        case .rooftops:
            if enemy.sequence.isMultiple(of: 2) {
                // A crosswind passes over the two nearest inhabited roof tiers.
                let nearest = room.platforms.dropFirst().min { abs($0.y - player.position.y) < abs($1.y - player.position.y) } ?? room.platforms[0]
                let heights = intense ? [nearest.y + 6, nearest.y + 42] : [nearest.y + 6]
                phrase = .flood(heights: heights, speed: 93, strike: Vec2(enemy.position.x, heights[0]))
            } else {
                let facingAngle = enemy.facing < 0 ? Double.pi : 0
                let offsets = intense ? [-0.82, -0.41, 0, 0.41, 0.82] : [-0.70, 0, 0.70]
                phrase = .volley(bearings: offsets.map { facingAngle + $0 }, speed: 107)
            }
        case .clouds:
            if enemy.sequence % 3 < 2 {
                // Two interlocking rings leave a broad window aimed at Loom's
                // old bearing. The second ring places rays in the first gaps.
                let count = intense ? 12 : 9
                let gap = aimedBearings(from: enemy.position, count: 1, spacing: 0)[0]
                let step = 2 * Double.pi / Double(count)
                let offset = enemy.sequence % 3 == 0 ? 0 : 0.5
                let angles = (1..<(count - 1)).map { gap + (Double($0) + offset) * step }
                phrase = .volley(bearings: angles, speed: 54)
            } else {
                phrase = .lunge(to: diveTarget(radius: enemy.radius), speed: 169)
            }
        case .dungeons:
            let floor = room.start.y
            switch enemy.sequence % 3 {
            case 0: phrase = .flood(heights: [floor + 5, floor + 86], speed: 72, strike: Vec2(enemy.position.x, floor))
            case 1: phrase = .flood(heights: [floor + 46, floor + 131], speed: 86, strike: Vec2(enemy.position.x, floor + 46))
            default: phrase = .volley(bearings: aimedBearings(from: enemy.position, count: intense ? 5 : 3, spacing: 0.19), speed: 98)
            }
        }
        begin(phrase, enemy: &enemy, warning: intense ? 0.78 : 0.98)
    }

    func herald(_ enemy: inout Enemy, on shelf: Platform) {
        if let tell = enemy.journeyTell {
            perform(tell, enemy: &enemy, recovery: 1.55)
        } else if enemy.timer <= 0 {
            let left = shelf.x + enemy.radius, right = shelf.right - enemy.radius
            let farEdge = enemy.position.x < (left + right) / 2 ? right : left
            begin(.lunge(to: Vec2(farEdge, enemy.position.y), speed: 145), enemy: &enemy, warning: 0.75)
        }
    }

    func lanternMoth(_ enemy: inout Enemy) {
        if let tell = enemy.journeyTell {
            perform(tell, enemy: &enemy, recovery: 2.1)
            return
        }
        let perch = enemy.anchor + Vec2(sin(enemy.age) * 21, sin(enemy.age * 1.7) * 8 + 6)
        _ = stepToward(perch, enemy: &enemy, speed: 49)
        enemy.facing = player.center.x < enemy.position.x ? -1 : 1
        if enemy.timer <= 0 && (player.center - enemy.position).lengthSquared < 150 * 150 {
            begin(.lunge(to: diveTarget(radius: enemy.radius), speed: 112), enemy: &enemy, warning: 0.72)
        }
    }

    func gutterHopper(_ enemy: inout Enemy, on shelf: Platform) {
        let ground = shelf.y + enemy.radius
        if enemy.position.y > ground + 0.001 || enemy.velocity.y > 0 {
            enemy.velocity.y -= 420 * Tuning.step
            enemy.position = enemy.position + enemy.velocity * Tuning.step
            enemy.position.x = max(shelf.x + enemy.radius, min(shelf.right - enemy.radius, enemy.position.x))
            if enemy.position.y <= ground {
                enemy.position.y = ground
                enemy.velocity = Vec2()
                for side in [-1.0, 1.0] {
                    shoot(.hostile, from: enemy.position + Vec2(side * (enemy.radius + 2), 0),
                          velocity: Vec2(side * 72, 0), power: 1, life: 1.8, sourceID: enemy.id)
                }
                emit(.spark, enemy.position)
                enemy.journeyTell = nil
                enemy.timer = 2.15
            }
        } else if enemy.warning > 0 {
            enemy.warning = max(0, enemy.warning - Tuning.step)
            if enemy.warning == 0 { enemy.velocity = Vec2(enemy.facing * 54, 158) }
        } else if enemy.timer <= 0 {
            enemy.facing = player.center.x < enemy.position.x ? -1 : 1
            let reach = 54.0 * 2 * 158 / 420
            let landingX = max(shelf.x + enemy.radius, min(shelf.right - enemy.radius, enemy.position.x + enemy.facing * reach))
            begin(.flood(heights: [ground], speed: 72, strike: Vec2(landingX, ground)), enemy: &enemy, warning: 0.64)
        }
    }

    func lockSentry(_ enemy: inout Enemy) {
        if let tell = enemy.journeyTell {
            perform(tell, enemy: &enemy, recovery: 2.15)
            return
        }
        enemy.facing = player.center.x < enemy.position.x ? -1 : 1
        if enemy.timer <= 0 && (player.center - enemy.position).lengthSquared < 175 * 175 {
            let count = enemy.sequence.isMultiple(of: 2) ? 1 : 2
            begin(.volley(bearings: aimedBearings(from: enemy.position, count: count, spacing: 0.56), speed: 90),
                  enemy: &enemy, warning: 0.74)
        }
    }
}
