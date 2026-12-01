#if DEBUG
import Foundation

extension GameWorld {
    /// A bounded, seeded rendering fixture. Actors use their ordinary combat,
    /// physics, lifetimes and presentation. Only their supply is artificial.
    fileprivate func replenishStressEncounter() {
        guard phase == .playing, !isHomeMill else { return }
        for item in [UpgradeID.arcSpool, .forkedWick, .glasswing, .satellite, .afterburn, .ricochet, .overclock] {
            upgrades[item] = item.maxRank
        }
        player.invulnerability = 2
        while enemies.count < Tuning.maxEnemies {
            let shelf = room.platforms[rng.int(room.platforms.count)]
            let kind: EnemyKind = serial.isMultiple(of: 2) ? .moth : .sentry
            addEnemy(Spawn(kind: kind, position: Vec2(shelf.x + shelf.width / 2, shelf.y + 10),
                           platformID: shelf.id), elite: true, emerging: 0)
        }
        // Keep space for natural volleys, death embers and bank shots.
        while shots.count < Tuning.maxShots - 8 {
            let point = Vec2(rng.between(8, 312), rng.between(20, 242))
            let angle = rng.between(0, .pi * 2)
            let kind: ShotKind = serial.isMultiple(of: 3) ? .hostile : .ember
            shoot(kind, from: point, velocity: Vec2(cos(angle), sin(angle)) * 74,
                  power: 1, life: 2.2, banks: 1)
        }
        while coins.count < Tuning.maxCoins - 4 {
            let point = Vec2(rng.between(10, 310), rng.between(20, 208))
            coins.append(Coin(id: nextID(), position: point, velocity: Vec2(3, -12)))
        }
    }
}

/// Splitting only the stress fixture's elapsed time at quarter-second boundaries
/// gives both A/B captures the same reinforcements, even if callbacks arrive at
/// different rates. The shipping integrator still owns all simulation steps.
public struct StressEncounter {
    private var untilRefill = 0.0

    public init() {}

    public mutating func advance(_ world: GameWorld, seconds: Double, input: GameInput) {
        var remaining = min(Tuning.maxFrame, seconds)
        var input = input
        repeat {
            if untilRefill < 1e-9 {
                world.replenishStressEncounter()
                untilRefill = 0.25
            }
            let slice = min(remaining, untilRefill)
            world.advance(seconds: slice, input: input)
            untilRefill -= slice
            remaining -= slice
            input.jumpPressed = false
            input.rushPressed = false
        } while remaining > 1e-9
    }
}
#endif
