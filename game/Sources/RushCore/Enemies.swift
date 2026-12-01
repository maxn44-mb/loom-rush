import Foundation

extension GameWorld {
    func updateEnemies() {
        for i in enemies.indices {
            // A local value lets enemy attacks append effects without aliasing
            // the enemies buffer during an exclusive element mutation.
            var e = enemies[i]
            guard e.health > 0 else { continue }
            if e.emerging > 0 {
                e.emerging = max(0,e.emerging - Tuning.step); enemies[i] = e; continue
            }
            let previous = e.position
            e.age += Tuning.step; e.flash = max(0, e.flash - Tuning.step)
            e.timer -= Tuning.step
            let shelf = room.platforms[e.platformID]
            switch e.kind {
            case .crawler:
                patrol(&e, on: shelf, speed: (e.isElite ? 38 : 21) + Double(min(10,room.number)))
                if e.isElite { ranged(&e,shots:2,cooldown:2.7,speed:83) }
            case .moth:
                if room.journeyWorld == .clouds { lanternMoth(&e); break }
                e.position = e.anchor + Vec2(sin(e.age * 1.18) * 25, sin(e.age * 2.35) * 10)
                e.facing = cos(e.age * 1.18) < 0 ? -1 : 1
                ranged(&e, shots: e.isElite ? 3 : 1, cooldown: 3.6, speed: 66)
            case .hopper:
                if room.journeyWorld == .rooftops { gutterHopper(&e, on: shelf); break }
                let altitude = e.position.y - (shelf.y + e.radius)
                if e.timer <= 0 && altitude <= 0.01 && e.warning <= 0 {
                    e.warning = 0.34; e.timer = e.isElite ? 1.4 : 2.1
                }
                if e.warning > 0 {
                    e.warning = max(0,e.warning - Tuning.step)
                    if e.warning == 0 {
                        e.facing = player.position.x < e.position.x ? -1 : 1
                        e.velocity = Vec2(e.facing * (e.isElite ? 63 : 35),e.isElite ? 184 : 156)
                        if e.isElite { e.target = player.center; enemyFan(e,count:2,spread:0.29,speed:72) }
                    }
                }
                if altitude > 0.001 || e.velocity.y > 0 {
                    e.velocity.y -= 405 * Tuning.step
                    e.position = e.position + e.velocity * Tuning.step
                    e.position.x = max(shelf.x + e.radius,min(shelf.right - e.radius,e.position.x))
                    if e.position.y <= shelf.y + e.radius { e.position.y = shelf.y + e.radius; e.velocity = Vec2() }
                }
            case .charger:
                if room.journeyWorld == .royal { herald(&e, on: shelf); break }
                if e.charge > 0 {
                    patrol(&e, on: shelf, speed: e.isElite ? 148 : 116)
                    e.charge = max(0,e.charge - Tuning.step)
                } else if e.warning > 0 {
                    e.warning = max(0,e.warning - Tuning.step)
                    if e.warning == 0 { e.charge = 0.53; emit(.spark,e.position) }
                } else if e.timer <= 0 && abs(player.center.y - e.position.y) < 33 && abs(player.center.x - e.position.x) < 109 {
                    e.warning = 0.55; e.timer = 2.2
                    e.facing = player.center.x < e.position.x ? -1 : 1
                } else { patrol(&e, on: shelf, speed: 13) }
            case .sentry:
                if room.journeyWorld == .dungeons { lockSentry(&e); break }
                let aimX = e.warning > 0 ? e.target.x : player.center.x
                e.facing = aimX < e.position.x ? -1 : 1
                ranged(&e, shots: e.isElite ? 3 : 1, cooldown: e.isElite ? 2.2 : 2.65, speed: 81)
            case .bellkeeper:
                if room.journeyWorld == .works { boss(&e) } else { journeyBoss(&e) }
            case .bobbinSpider: bobbinSpider(&e)
            case .giltMender: giltMender(&e)
            case .vaneFinch: vaneFinch(&e)
            }
            if e.kind != .hopper { e.velocity = (e.position - previous) * (1 / Tuning.step) }
            enemies[i] = e
        }
    }

    func patrol(_ e: inout Enemy, on shelf: Platform, speed: Double) {
        let right = shelf.right - e.radius, left = shelf.x + e.radius
        e.position.x += e.facing * speed * Tuning.step
        if e.position.x >= right { e.position.x = right; e.facing = -1 }
        if e.position.x <= left { e.position.x = left; e.facing = 1 }
    }

    private func bobbinSpider(_ e: inout Enemy) {
        if e.warning > 0 {
            e.warning = max(0, e.warning - Tuning.step)
            if e.warning == 0 { e.sequence = 1 }
        } else if e.sequence == 1 {
            e.position.y = max(e.target.y, e.position.y - 174 * Tuning.step)
            if e.position.y == e.target.y { e.sequence = 2; e.timer = 0.32 }
        } else if e.sequence == 2 {
            guard e.timer <= 0 else { return }
            e.position.y = min(e.anchor.y, e.position.y + 53 * Tuning.step)
            if e.position.y == e.anchor.y { e.sequence = 0; e.timer = 1.5 }
        } else if e.timer <= 0, abs(player.center.x - e.position.x) < 32, player.center.y < e.position.y {
            // Pay out only as far as the next solid sill under the bobbin.
            let floor = room.platforms.filter {
                $0.y < e.position.y && e.position.x >= $0.x && e.position.x <= $0.right
            }.map(\.y).max() ?? room.start.y
            let stop = max(floor + e.radius, e.position.y - 90)
            guard player.center.y >= stop - 14, stop < e.position.y else { return }
            e.target = Vec2(e.anchor.x, stop)
            e.warning = 0.66
        }
    }

    private func giltMender(_ e: inout Enemy) {
        let reach = 108.0 * 108.0
        if let id = e.mendingTargetID {
            e.warning = max(0, e.warning - Tuning.step)
            guard e.warning == 0 else { return }
            if let i = enemies.firstIndex(where: { $0.id == id && $0.health > 0 }),
               (enemies[i].position - e.position).lengthSquared <= reach, enemies[i].health < enemies[i].maxHealth {
                enemies[i].health += 1
                emit(.spark, e.position, to: enemies[i].position)
            }
            e.mendingTargetID = nil
            e.timer = 2.4
        } else if e.timer <= 0 {
            let injured = enemies.filter { $0.id != e.id && $0.health > 0 && $0.health < $0.maxHealth && $0.emerging == 0 }
            e.timer = 0.2
            guard let ally = injured.min(by: {
                ($0.position - e.position).lengthSquared < ($1.position - e.position).lengthSquared
            }), (ally.position - e.position).lengthSquared <= reach else { return }
            e.mendingTargetID = ally.id
            e.facing = ally.position.x < e.position.x ? -1 : 1
            e.warning = 0.8
        }
    }

    private func vaneFinch(_ e: inout Enemy) {
        if e.warning > 0 {
            e.warning = max(0, e.warning - Tuning.step)
            guard e.warning == 0 else { return }
            let beak = e.position + Vec2(e.facing * (e.radius + 2), 0)
            shoot(.hostile, from: beak, velocity: Vec2(98 * e.facing, 0),
                  power: 1, life: 6.5, banks: 1, sourceID: e.id)
            emit(.spark, beak)
            e.timer = 3.2
        } else if e.timer <= 0, abs(player.center.y - e.position.y) < 34 {
            e.facing = player.center.x < e.position.x ? -1 : 1
            e.warning = 0.72
        }
    }

    func ranged(_ e: inout Enemy, shots count: Int, cooldown: Double, speed: Double) {
        if e.warning > 0 {
            e.warning = max(0,e.warning - Tuning.step)
            if e.warning == 0 {
                enemyFan(e, count: count, spread: 0.28, speed: speed)
                e.timer = cooldown
            }
        } else if e.timer <= 0 && (player.center - e.position).lengthSquared < 165 * 165 {
            e.target = player.center; e.warning = 0.62
        }
    }

    func enemyFan(_ e: Enemy, count: Int, spread: Double, speed: Double) {
        let direction = (e.target - e.position).unit
        for i in 0..<count {
            let ray = direction.rotated((Double(i) - Double(count - 1) / 2) * spread)
            shoot(.hostile, from: e.position + ray * (e.radius + 2), velocity: ray * speed, power: 1, life: 3.7, sourceID: e.id)
        }
        emit(.spark,e.position)
    }

    // The Bellkeeper beats a visible three-note phrase: aimed peal, two low
    // sweeping clappers, circular chime. Below half health it adds satellites
    // between beats and closes the dodge gaps, while the tell remains intact.
    func boss(_ e: inout Enemy) {
        let frenzy = e.health * 2 <= e.maxHealth
        let desired = e.anchor + Vec2(sin(e.age * (frenzy ? 0.75 : 0.55)) * 96, sin(e.age * 0.95) * 37 - 12)
        if e.warning <= 0 { e.position = e.position + (desired - e.position) * (2.0 * Tuning.step) }
        e.facing = player.center.x < e.position.x ? -1 : 1
        if e.warning > 0 {
            // A previous-version checkpoint can resume halfway through a tell.
            if e.bellTell == nil { e.bellTell = bellTell(for: e, frenzy: frenzy) }
            e.warning = max(0,e.warning - Tuning.step)
            guard e.warning == 0, let tell = e.bellTell else { return }
            switch e.sequence % 3 {
            case 0: enemyFan(e, count: tell.frenzy ? 5 : 3, spread: 0.28, speed: tell.frenzy ? 87 : 74)
            case 1:
                // Travel from the boss's own column. Both fronts originate
                // beneath the bell; the descending strike is telegraphed in gold.
                for side in [-1.0,1.0] {
                    for (index, y) in tell.lanes.enumerated() {
                        shoot(.wave, from: Vec2(e.position.x, y), velocity: Vec2(side * (index == 0 ? 89 : 72), 0),
                              power: 1, life: index == 0 ? 3.5 : 3.4, sourceID: e.id)
                    }
                }
                emit(.pulse,Vec2(e.position.x,room.start.y + 2))
            default:
                for angle in tell.angles {
                    let ray = Vec2(1,0).rotated(angle)
                    shoot(.hostile,from:e.position + ray * 16,velocity:ray * 59,power:1,life:3.35,sourceID: e.id)
                }
                emit(.pulse,e.position)
            }
            e.bellTell = nil; e.sequence += 1; e.timer = frenzy ? 0.9 : 1.3
        } else if e.timer <= 0 {
            e.target = player.center; e.warning = frenzy ? 0.77 : 0.94
            e.bellTell = bellTell(for: e, frenzy: frenzy)
            switch e.sequence % 3 {
            case 0: emit(.bellAim, e.position, to: e.target)
            case 1: emit(.bellSweep, e.position, to: Vec2(e.position.x, room.start.y))
            default: emit(.bellRing, e.position)
            }
        }
    }

    private func bellTell(for enemy: Enemy, frenzy: Bool) -> BellTell {
        let attackTime = enemy.age + ceil(enemy.warning / Tuning.step) * Tuning.step
        return BellTell(frenzy: frenzy, floor: room.start.y, rotation: attackTime * 0.19)
    }
}
