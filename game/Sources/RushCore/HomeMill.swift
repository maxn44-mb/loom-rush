import Foundation

/// Castle floors and thresholds use the same coordinates and locomotion as a shift.
public enum HomeMill {
    public static let floor = 12.0
    public static let doorX = 251.0
    public static let doorHeight = 63.0

    public static func make(area: CastleArea = .hall) -> GameWorld {
        let ground = Platform(id: 0, x: 0, y: floor, width: Tuning.width)
        let platforms: [Platform]
        let start: Vec2
        switch area {
        case .hall:
            platforms = [ground, Platform(id: 1, x: 101, y: 40, width: 49)]
            start = Vec2(48, floor)
        case .sanctuary:
            platforms = [ground, Platform(id: 1, x: 92, y: 39, width: 47),
                         Platform(id: 2, x: 151, y: 68, width: 48)]
            start = Vec2(253, floor)
        }
        let room = Room(number: 0, name: area.title, biome: .grove, isBoss: false,
                        platforms: platforms, hazards: [], spawns: [], start: start, castleArea: area)
        let world = GameWorld(seed: 0)
        world.enter(room)
        world.player.invulnerability = 0
        _ = world.drainEvents()
        return world
    }
}

public extension GameWorld {
    var isHomeMill: Bool { room.number == 0 }
    var castleArea: CastleArea? { room.castleArea }

    var atHomeEntrance: Bool {
        castleArea == .hall && abs(player.position.x - HomeMill.doorX) <= 13
            && player.position.y <= HomeMill.floor + HomeMill.doorHeight - Tuning.bodyHeight
    }

    /// Inspecting or entering a side chamber requires an explicit action.
    /// Proximity merely exposes the nearby object.
    var nearbyCastleObject: CastleObject? {
        guard let castleArea, player.grounded else { return nil }
        return castleArea.objects.first {
            abs($0.position.x - player.position.x) <= 18
                && abs($0.position.y - player.position.y) <= 4
        }
    }
}
