import Foundation

/// The bench compares the equipped kit with the result of taking this offer.
/// Both columns are measured at the start of the next room, after wards refill.
public struct FittingPreview: Equatable, Sendable {
    public let effect: String
    public let measure: String
    public let before: String
    public let after: String
    public let duration: String
}

public extension GameWorld {
    func previewFitting(_ item: UpgradeID) -> FittingPreview {
        let current = rank(item)
        let next = current + 1
        func comparison(_ effect: String, _ measure: String, _ before: Int, _ after: Int,
                        duration: String = "This round") -> FittingPreview {
            FittingPreview(effect: effect, measure: measure, before: String(before), after: String(after), duration: duration)
        }
        switch item {
        case .silkSpring:
            let effect = current == 0 ? "Jump again in midair." : "Jump twice in midair."
            return comparison(effect, "Air jumps", current, next)
        case .blastSole:
            let effect = current == 0 ? "Blast nearby foes on hard landings and stomps." : "Landing blasts hit harder and farther."
            return comparison(effect, "Shockwave damage", current == 0 ? 0 : current + 1, next + 1)
        case .arcSpool:
            let effect = current == 0 ? "Needle hits spark a second foe." : "Needle sparks hit harder and reach farther."
            return comparison(effect, "Spark damage", current, next)
        case .satellite:
            let effect = current == 0 ? "A circling mote burns nearby foes." : "\(next) circling motes burn nearby foes."
            return comparison(effect, "Orbiting motes", current, next)
        case .forkedWick:
            return comparison("Fire \(next + 1) needles at once.", "Needles per shot", current + 1, next + 1)
        case .glasswing:
            let shards = 3 + 2 * next
            return comparison("Scatter \(shards) shards with each jump.", "Shards per jump",
                              current == 0 ? 0 : 3 + 2 * current, shards)
        case .sapMagnet:
            func reach(_ level: Int) -> String {
                let ratio = (Tuning.magnetReach + Double(level * 29)) / Tuning.magnetReach
                return String(format: "%.1f×", ratio)
            }
            let effect = current == 0 ? "Draw in distant sparks. Catch 12 in battle to mend a heart." : "Draw sparks from even farther away."
            return FittingPreview(effect: effect, measure: "Spark reach",
                                  before: reach(current), after: reach(next), duration: "This round")
        case .overclock:
            let seconds = "\(next + 1).5"
            return FittingPreview(effect: "Each spark doubles fire rate for \(seconds)s.", measure: "Rapid fire",
                                  before: current == 0 ? "0 s" : "\(current + 1).5 s", after: seconds + " s", duration: "This round")
        case .ward:
            let effect = next == 1 ? "Block 1 hit between benches." : "Block \(next) hits between benches."
            return comparison(effect, "Shield charges", current, next)
        case .ricochet:
            let effect = next == 1 ? "Needles can bounce off a wall." : "Needles can bounce up to \(next) times."
            return comparison(effect, "Bounces per needle", current, next)
        case .thornCrown:
            let damage = 1 + current * 2
            return comparison("Gain 2 needle damage. Lose 1 max heart.", "Needle damage", damage, damage + 2)
        case .afterburn:
            let embers = Self.emberCount(at: next)
            return comparison("Kills scatter \(embers) embers. One aims at a nearby foe.", "Embers per foe",
                              Self.emberCount(at: current), embers)
        case .heartglass:
            if player.health == player.maxHealth {
                return comparison("Block 1 extra hit until the next bench.", "Shield charges", rank(.ward), rank(.ward) + 1,
                                  duration: "Until next bench")
            }
            let restored = min(2, player.maxHealth - player.health)
            let effect = restored == 1 ? "Mend 1 heart now." : "Mend 2 hearts now."
            return comparison(effect, "Hearts", player.health, player.health + restored, duration: "Immediate")
        case .bounty:
            return comparison("Gain 12 sparks now.", "Sparks", availablePollen, availablePollen + 12, duration: "Immediate")
        case .quickmatch:
            let damage = 1 + 2 * rank(.thornCrown)
            return comparison("+2 needle damage for the next room.", "Needle damage", damage, damage + 2, duration: "Next room only")
        }
    }
}
