import Foundation

public enum CastleArrival {
    public static let duration = 30.0
}

public enum CastleArea: String, CaseIterable, Sendable, Codable {
    case hall, sanctuary

    public var title: String {
        switch self {
        case .hall: return "Entrance Hall"
        case .sanctuary: return "Lantern Sanctuary"
        }
    }

    private static let objectsByArea = Dictionary(grouping: CastleObject.allCases, by: \.area)
    public var objects: [CastleObject] { Self.objectsByArea[self] ?? [] }
}

public enum CastleObject: String, CaseIterable, Sendable {
    case sanctuaryDoor, wardrobe, ledger, armillary, nest, memoryBell, hallDoor, roseWindow

    private var site: (area: CastleArea, title: String, position: Vec2) {
        switch self {
        case .sanctuaryDoor: return (.hall, "Sanctuary arch", Vec2(22, HomeMill.floor))
        case .wardrobe: return (.hall, "Dyer’s wardrobe", Vec2(72, HomeMill.floor))
        case .armillary: return (.hall, "Daily round", Vec2(183, HomeMill.floor))
        case .ledger: return (.hall, "Field guide & ledger", Vec2(125, 40))
        case .nest: return (.sanctuary, "Loom’s nest", Vec2(70, HomeMill.floor))
        case .memoryBell: return (.sanctuary, "Bellkeeper’s plinth", Vec2(181, HomeMill.floor))
        case .hallDoor: return (.sanctuary, "Entrance Hall", Vec2(292, HomeMill.floor))
        case .roseWindow: return (.hall, "The moth window", Vec2(151, 40))
        }
    }

    public var area: CastleArea { site.area }
    public var title: String { site.title }
    /// Where the player stands to inspect the object, in simulation units.
    public var position: Vec2 { site.position }

    public func destination(in restoration: CastleRestoration) -> CastleArea? {
        switch self {
        case .sanctuaryDoor: return restoration.opens(.sanctuary) ? .sanctuary : nil
        case .hallDoor: return .hall
        default: return nil
        }
    }

    public func observation(in restoration: CastleRestoration) -> String {
        switch self {
        case .sanctuaryDoor:
            return restoration.opens(.sanctuary) ? "The lamp crew used to sleep through the day on the other side of this arch."
                : "An oil-stained tag hangs from the latch. “Beds for returning keepers.” Finish your first round to open the sanctuary."
        case .wardrobe: return "Choose a lamplighter, try on silk or spend sparks on a keepsake."
        case .armillary: return "Read today’s route in the stars."
        case .ledger:
            return restoration.contains(.readingLamp) ? "Read the field guide, practise in the hall, or browse your discoveries."
                : "A brass needle holds the field guide open at Loom’s first lesson."
        case .nest:
            return restoration.contains(.seedling)
                ? "A bellflower has grown through a darn in the quilt. Someone has unpicked three stitches to give it room. The note on the sill still says, “Leave the top pane open for the late ones.”"
                : "Two neat slits in the quilt leave room for a pair of wings. The last lamp tender left a note on the sill. “Leave the top pane open for the late ones.”"
        case .memoryBell:
            return restoration.contains(.bellflower) ? "The bronze bell is back on its hook. Two dents mark the lip where the lamp crew used to strike the signal for home."
                : "There’s a circle in the dust where the sanctuary bell stood. Its keeper still carries it on his rounds downstairs. Defeat the Bellkeeper to bring it home."
        case .hallDoor:
            return "Beyond the arch, a lit doorway leads down to the rooms."
        case .roseWindow:
            return "Each cleared room sends a firefly home. It folds its wings inside a leaf of glass. When all twelve glow, a light slips from the ring to a shrine below. Follow the shrines from left to right. When the third shrine lights, Loom can travel on."
        }
    }
}

/// Each entry ties a durable journal achievement to one visible restoration.
public enum CastleMilestone: String, CaseIterable, Sendable {
    case firstFlame, seedling, readingLamp, bellflower, starWindow, velvetGarden, lanternCrown, wovenBower

    fileprivate enum Measure { case shifts, bestRoom, fittings, bells }
    fileprivate var entry: (measure: Measure, threshold: Int, title: String, detail: String) {
        switch self {
        case .firstFlame: return (.shifts, 1, "The first flame", "A lantern wakes beside the sanctuary arch. The latch is open.")
        case .seedling: return (.bestRoom, 3, "A green thread", "A shoot from the glasshouse has taken root beside Loom’s nest.")
        case .readingLamp: return (.fittings, 1, "Reading light", "A little lamp burns over the lamplighter’s ledger.")
        case .bellflower: return (.bells, 1, "The quiet bell", "A bronze bell rests on the empty plinth in the sanctuary.")
        case .starWindow: return (.bestRoom, 9, "Borrowed stars", "Old stars shine again in the castle glass.")
        case .velvetGarden: return (.fittings, 4, "Velvet visitors", "Flowering tendrils have reached the rafters. Small velvet moths dance among them.")
        case .lanternCrown: return (.fittings, 8, "A crown of wicks", "A brass lantern crown now burns beneath the restored glass.")
        case .wovenBower: return (.bells, 3, "A woven bower", "Three bell ribbons make a canopy over Loom’s bed.")
        }
    }

    public var title: String { entry.title }
    public var detail: String { entry.detail }
}

public struct CastleRestoration: Equatable, Sendable {
    public let milestones: Set<CastleMilestone>

    public init(totalRuns: Int = 0, bestRoom: Int = 0, fittings: Int = 0, bells: Int = 0) {
        let counts: [CastleMilestone.Measure: Int] = [.shifts: totalRuns, .bestRoom: bestRoom,
                                                       .fittings: fittings, .bells: bells]
        milestones = Set(CastleMilestone.allCases.filter {
            counts[$0.entry.measure, default: 0] >= $0.entry.threshold
        })
    }

    public func contains(_ milestone: CastleMilestone) -> Bool { milestones.contains(milestone) }

    public func opens(_ area: CastleArea) -> Bool {
        switch area {
        case .hall: return true
        case .sanctuary: return contains(.firstFlame)
        }
    }

    public func newMilestones(since previous: CastleRestoration) -> [CastleMilestone] {
        CastleMilestone.allCases.filter { contains($0) && !previous.contains($0) }
    }
}
