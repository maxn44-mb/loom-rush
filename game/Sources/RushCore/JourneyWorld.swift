import Foundation

/// Each chapter occupies one full run of hunt, relay, warden and boss rooms.
public enum JourneyWorld: String, Codable, CaseIterable, Sendable {
    case works, royal, rooftops, clouds, dungeons

    public static let roomsPerWorld = 6
    public static let finalRoom = roomsPerWorld * allCases.count

    public static func at(room number: Int) -> Self {
        let index = (max(1, number) - 1) / roomsPerWorld
        return allCases[min(index, allCases.count - 1)]
    }

    public var rooms: ClosedRange<Int> {
        let first = Self.allCases.firstIndex(of: self)! * Self.roomsPerWorld + 1
        return first...(first + Self.roomsPerWorld - 1)
    }

    public var title: String {
        switch self {
        case .works: "The Lamp Works"
        case .royal: "The Royal Castle"
        case .rooftops: "The Castle Rooftops"
        case .clouds: "The Cloud Sea"
        case .dungeons: "The Dungeons"
        }
    }

    public var bossTitle: String { "The " + bossName }

    public var bossName: String {
        switch self {
        case .works: "Bellkeeper"
        case .royal: "Gilt Regent"
        case .rooftops: "Vane Warden"
        case .clouds: "Nimbus Weaver"
        case .dungeons: "Sluice Keeper"
        }
    }

    public var enemyTitle: String {
        switch self {
        case .works: "Rivet Crawler"
        case .royal: "Herald Beetle"
        case .rooftops: "Gutter Hopper"
        case .clouds: "Lantern Moth"
        case .dungeons: "Lock Sentry"
        }
    }

    public var signatureKind: EnemyKind {
        switch self {
        case .works: .crawler
        case .royal: .charger
        case .rooftops: .hopper
        case .clouds: .moth
        case .dungeons: .sentry
        }
    }

    func roomName(_ number: Int, worksName: String) -> String {
        let names: [String]
        switch self {
        case .works: return worksName
        case .royal: names = ["The Page’s Stair", "Lantern Procession", "The Velvet Gallery", "The Privy Seal", "The Canopy of State"]
        case .rooftops: names = ["The Copper Hatch", "Signal Chimneys", "The Slate Walk", "The Gutter Watch", "The Weather Spire"]
        case .clouds: names = ["Above the Spire", "The Lamp Buoys", "The Mist Crossing", "The Watch Kite", "The Falling Rope"]
        case .dungeons: names = ["The Bell Shaft", "The Lock Lamps", "The Drowned Stair", "The Chain Guard", "The Last Spillway"]
        }
        return names[(number - 1) % Self.roomsPerWorld]
    }
}
