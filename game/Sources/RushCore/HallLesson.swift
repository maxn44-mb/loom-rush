import Foundation

/// A rehearsal takes place in a disposable castle world. Its target, pollen,
/// injuries and fittings can never become part of an actual shift.
public enum HallLesson: String, Codable, CaseIterable, Sendable {
    case hearth, walk, jump, rush, target, pollen, heart, bench, threshold, complete
}

public extension GameWorld {
    func prepareLesson(_ lesson: HallLesson, fitting: UpgradeID? = nil) {
        guard castleArea == .hall else { return }
        practiceLesson = lesson
        switch lesson {
        case .target:
            if enemies.isEmpty {
                let paper = Spawn(kind: .moth, position: Vec2(151, HomeMill.floor + 19), platformID: 0)
                addEnemy(paper, elite: false, emerging: 0)
            }
        case .pollen:
            // Restore a fresh demonstrator at its drawing if a lesson was interrupted.
            if coins.isEmpty && stats.coins == 0 {
                coins.append(Coin(id: nextID(), position: Vec2(151, HomeMill.floor + 4), velocity: Vec2()))
            }
        case .heart:
            coins.removeAll()
        case .threshold:
            if let fitting {
                player.health = player.maxHealth - 1
                tryPracticeFitting(fitting)
            }
        case .bench:
            player.health = player.maxHealth - 1
        default: break
        }
    }

    var practiceLight: Vec2? {
        switch practiceLesson {
        case .walk: Vec2(78, HomeMill.floor + 18)
        case .jump: Vec2(105, 52)
        case .rush: Vec2(144, HomeMill.floor + 20)
        case .target: enemies.first.map { $0.position + Vec2(0, 18) }
        case .pollen: coins.min { ($0.position - player.center).lengthSquared < ($1.position - player.center).lengthSquared }
            .map { $0.position + Vec2(0, 12) }
        case .threshold: Vec2(HomeMill.doorX, HomeMill.floor + 36)
        default: nil
        }
    }

    func ringPracticeChime() {
        guard castleArea == .hall, player.health == player.maxHealth else { return }
        hurt(from: player.position + Vec2(1, 0))
    }

    func tryPracticeFitting(_ fitting: UpgradeID) {
        guard castleArea == .hall, fitting == .heartglass || fitting == .silkSpring else { return }
        if fitting == .silkSpring && rank(fitting) > 0 { return }
        applyFitting(fitting)
    }
}

extension GameWorld {
    func practiceTick(previous: Vec2) {
        // The paper moth has no AI and cannot inflict contact damage. Needles,
        // rush and stomp still use their ordinary damage and feedback paths.
        if !enemies.isEmpty {
            updateGun()
            updateShots()
            if player.isRushing || (player.velocity.y < 0 && previous.y >= enemies[0].position.y + enemies[0].radius - 2.5) {
                let grace = player.invulnerability
                player.invulnerability = max(Tuning.step, grace)
                updateContacts(previous: previous)
                player.invulnerability = grace
            }
            resolveDeaths()
        } else if !shots.isEmpty { updateShots() }
        if !coins.isEmpty { updateCoins(sweepIfClear: false) }
    }
}
