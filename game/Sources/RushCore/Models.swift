import Foundation

public struct Vec2: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public init(_ x: Double = 0, _ y: Double = 0) { self.x = x; self.y = y }
    static func + (a: Self, b: Self) -> Self { Self(a.x + b.x, a.y + b.y) }
    static func - (a: Self, b: Self) -> Self { Self(a.x - b.x, a.y - b.y) }
    static func * (a: Self, b: Double) -> Self { Self(a.x * b, a.y * b) }
    var lengthSquared: Double { x * x + y * y }
    var unit: Self { self * (1 / max(0.0001, sqrt(lengthSquared))) }
    func rotated(_ angle: Double) -> Self {
        Self(x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle))
    }
}

public enum Tuning {
    public static let width = 320.0, height = 280.0
    public static let step = 1.0 / 120, maxFrame = 0.125
    public static let runSpeed = 135.0, groundAccel = 1220.0, airAccel = 800.0, brake = 1450.0
    public static let gravity = 670.0, jumpSpeed = 291.0, cutSpeed = 127.0, fallCap = 390.0
    public static let coyote = 0.09, jumpBuffer = 0.115, halfWidth = 4.0, bodyHeight = 14.0
    public static let needleReach = 104.0, needleSpeed = 231.0, needleInterval = 0.62
    public static let rushSpeed = 342.0, rushDuration = 0.15, rushRecovery = 1.15
    public static let damageGrace = 1.42, stompRebound = 193.0, magnetReach = 27.0
    public static let maxShots = 96, maxCoins = 64, maxEnemies = 14
}

public struct GameInput: Sendable {
    public var move: Double
    public var jumpHeld: Bool
    public var jumpPressed: Bool
    public var rushPressed: Bool
    public init(move: Double = 0, jumpHeld: Bool = false, jumpPressed: Bool = false, rushPressed: Bool = false) {
        self.move = move; self.jumpHeld = jumpHeld; self.jumpPressed = jumpPressed; self.rushPressed = rushPressed
    }
}

public enum Pilot: String, Codable, CaseIterable, Sendable {
    // The raw value also identifies existing save records and sprite sheets.
    case wick, fern, cinder

    public var title: String {
        switch self {
        case .wick: "Loom"
        case .fern: "Fern"
        case .cinder: "Cinder"
        }
    }
    public var detail: String {
        switch self {
        case .wick: return "The lamplighter. A steady brass needle and four hearts."
        case .fern: return "The windkeeper. Starts with Silk Spring for a second jump."
        case .cinder: return "The glassblower. Starts with Blast Sole and three hearts."
        }
    }
}

public enum Rarity: String, Codable, Sendable { case common, rare, radiant, cursed }
public enum UpgradeID: String, CaseIterable, Codable, Sendable {
    case silkSpring, blastSole, arcSpool, satellite, forkedWick, glasswing, sapMagnet, overclock, ward, ricochet, thornCrown, afterburn, heartglass, bounty, quickmatch
    public var title: String {
        switch self {
        case .silkSpring: return "Silk Spring"
        case .blastSole: return "Blast Sole"
        case .arcSpool: return "Arc Spool"
        case .satellite: return "Halo Mote"
        case .forkedWick: return "Split Filament"
        case .glasswing: return "Glasswing"
        case .sapMagnet: return "Spark Lure"
        case .overclock: return "Hot Filament"
        case .ward: return "Shell Ward"
        case .ricochet: return "Bank Shot"
        case .thornCrown: return "Briar Crown"
        case .heartglass: return "Heart Glass"
        case .bounty: return "Spark Cache"
        case .quickmatch: return "Quick Match"
        case .afterburn: return "Ash Bloom"
        }
    }
    public var detail: String {
        switch self {
        case .silkSpring: return "Gain one midair jump per rank."
        case .blastSole: return "Hard landings and stomps send a damaging ring."
        case .arcSpool: return "Needle hits arc to a second nearby enemy."
        case .satellite: return "An orbiting mote sears enemies on contact."
        case .forkedWick: return "Fire an additional angled needle in every volley."
        case .glasswing: return "Jumping scatters hot glass in a fan."
        case .sapMagnet: return "Draw sparks from farther away. Gather twelve during combat to mend a heart."
        case .overclock: return "Spark pickups briefly double your firing rate."
        case .ward: return "Block one hit per rank. The workbench restores your charges."
        case .ricochet: return "Needles rebound from walls and seek a fresh target."
        case .thornCrown: return "Lose one maximum heart. Each rank adds two needle damage."
        case .heartglass: return "Mend up to two hearts. At full health, carry a spare shield until the next bench."
        case .bounty: return "Collect twelve sparks immediately."
        case .quickmatch: return "Your needle deals two extra damage throughout the next room."
        case .afterburn: return "Defeated foes burst into damaging embers. One aims at a nearby foe."
        }
    }
    public var rarity: Rarity {
        switch self {
        case .thornCrown: return .cursed
        case .arcSpool, .afterburn: return .radiant
        case .satellite, .glasswing, .ward, .forkedWick: return .rare
        default: return .common
        }
    }
    public var partner: UpgradeID? {
        switch self {
        case .silkSpring: return .glasswing
        case .glasswing: return .silkSpring
        case .arcSpool: return .blastSole
        case .blastSole: return .arcSpool
        case .satellite: return .ward
        case .ward: return .satellite
        case .forkedWick: return .thornCrown
        case .thornCrown: return .forkedWick
        case .sapMagnet: return .overclock
        case .overclock: return .sapMagnet
        case .ricochet: return .afterburn
        case .afterburn: return .ricochet
        case .quickmatch: return .forkedWick
        case .heartglass, .bounty: return nil
        }
    }
    public var pairingEffect: String {
        switch self {
        case .silkSpring, .glasswing: return "Air jumps cast another fan of glass."
        case .blastSole, .arcSpool: return "Landing shocks arc to a second foe."
        case .sapMagnet, .overclock: return "Gathering sparks keeps the rapid fire going."
        case .afterburn, .ricochet: return "Embers bounce toward another foe."
        case .forkedWick, .thornCrown: return "Every needle in the spread deals briar damage."
        case .satellite, .ward: return "A blocked hit makes the halo flare."
        case .quickmatch: return "The whole spread carries the match’s extra damage."
        case .heartglass: return "Cracks after one use."
        case .bounty: return "Funds a redraw at a later bench."
        }
    }
    public var synergy: String {
        guard let partner else { return pairingEffect }
        return partner.title + " · " + pairingEffect
    }
    public var consumable: Bool { self == .heartglass || self == .bounty || self == .quickmatch }
    public var maxRank: Int {
        switch self {
        case .silkSpring, .ward, .forkedWick, .thornCrown: return 2
        default: return 3
        }
    }
}

public enum Biome: String, Codable, CaseIterable, Sendable { case brass, grove, kiln }
public enum GamePhase: String, Codable, Sendable {
    case playing, draft, defeated, victory, chapterComplete
    public var isFinished: Bool { self == .defeated || self == .victory || self == .chapterComplete }
}
public struct BellFarewell: Codable, Equatable, Sendable {
    public let position: Vec2
    public internal(set) var remaining: Double
    /// Earlier journals only recorded the impact position and time.
    public let facing: Double?

    init(position: Vec2, remaining: Double, facing: Double? = nil) {
        self.position = position
        self.remaining = remaining
        self.facing = facing
    }
}

public enum EnemyKind: String, Codable, CaseIterable, Sendable {
    case crawler, moth, hopper, sentry, charger, bellkeeper
    case bobbinSpider, giltMender, vaneFinch
}
public enum ShotKind: String, Codable, Sendable { case needle, ember, hostile, wave, shard }
public enum EventKind: String, Codable, Sendable {
    case jump, land, fire, hit, kill, hurt, coin, roomEnter, roomClear, upgrade, bossIntro, bossReady, bossDefeat, death, stomp, pulse, spark, shield
    case rush, rushReady, parry, bellAim, bellSweep, bellRing, lampLit
}
public struct GameEvent: Codable, Sendable {
    public var clearedChapter: JourneyWorld?
    public var kind: EventKind
    public var position: Vec2
    public var target: Vec2?
    public var defeatedEnemy: DefeatedEnemy?
}
public struct DefeatedEnemy: Codable, Sendable {
    public let id: Int, kind: EnemyKind, facing: Double
    public let rushDirection: Double?
}
public struct RunStats: Codable, Equatable, Sendable {
    public internal(set) var coins = 0, kills = 0, roomsCleared = 0, bosses = 0
    public internal(set) var elapsed = 0.0
}
public struct Player: Codable, Sendable {
    public internal(set) var position: Vec2
    public internal(set) var velocity = Vec2()
    public internal(set) var facing = 1.0, invulnerability = 0.0
    public internal(set) var grounded = true
    public internal(set) var health = 4, maxHealth = 4
    var coyote = Tuning.coyote, buffered = 0.0, airJumps = 0, jumpCanCut = false
    var rush: RushState?
    public var isRushing: Bool { (rush?.active ?? 0) > 0 }
    public var center: Vec2 { position + Vec2(0, Tuning.bodyHeight / 2) }
}
struct RushState: Codable, Sendable {
    var active = 0.0, recovery = 0.0, buffered = 0.0
    var direction = 1.0
    var struck: [Int] = []
}
public struct Platform: Codable, Equatable, Sendable {
    public let id: Int
    public let x, y, width: Double
    public internal(set) var motion: PlatformMotion? = nil
    var right: Double { x + width }
}
public struct Hazard: Codable, Equatable, Sendable {
    public let x, y, width: Double
}
public struct Spawn: Codable, Equatable, Sendable {
    public let kind: EnemyKind
    public let position: Vec2
    public let platformID: Int
}
public enum RoomObjective: String, Codable, Sendable { case hunt, relay, warden, boss }
public struct RelayLamp: Codable, Equatable, Sendable {
    public let id: Int, position: Vec2
    public internal(set) var lit = false
}
public struct Room: Codable, Equatable, Sendable {
    public let number: Int, name: String, biome: Biome, isBoss: Bool
    public let platforms: [Platform], hazards: [Hazard]
    public internal(set) var spawns: [Spawn]
    public let start: Vec2
    // A pre-journey checkpoint keeps its original encounter until the next room.
    var chapter: JourneyWorld?
    public var journeyWorld: JourneyWorld { chapter ?? .works }
    public internal(set) var castleArea: CastleArea?
    public internal(set) var lampSites: [RelayLamp] = []
    public var objective: RoomObjective {
        if isBoss { return .boss }
        switch number % 6 { case 2: return .relay; case 4: return .warden; default: return .hunt }
    }
}
public struct Enemy: Codable, Sendable {
    public internal(set) var id: Int, kind: EnemyKind, position: Vec2, velocity = Vec2()
    public internal(set) var facing = -1.0, health: Int, maxHealth: Int, warning = 0.0, flash = 0.0
    public var radius: Double { kind.radius }
    public internal(set) var isElite = false, marked = false
    public internal(set) var emerging = 0.0
    var bellTell: BellTell?
    var rushKillDirection: Double?
    var journeyTell: JourneyTell?
    var mendingTargetID: Int?
    static let silkLengthAtRest = 21.0
    public var silkAttachment: Vec2? { kind == .bobbinSpider ? anchor + Vec2(0, Self.silkLengthAtRest - 2) : nil }
    public var isJourneyLunging: Bool {
        guard warning <= 0, case .lunge = journeyTell else { return false }
        return true
    }
    public var bellSweepLanes: [Double] {
        if let tell = journeyTell, warning > 0 { return tell.lanes }
        guard warning > 0, sequence % 3 == 1 else { return [] }
        return bellTell?.lanes ?? []
    }
    public var bellRingAngles: [Double] {
        if let tell = journeyTell, warning > 0 { return tell.angles }
        guard warning > 0, sequence % 3 == 2 else { return [] }
        return bellTell?.angles ?? []
    }
    public var bellAimAngles: [Double] {
        guard kind == .bellkeeper, warning > 0, sequence % 3 == 0, let bellTell else { return [] }
        let center = atan2(target.y - position.y, target.x - position.x)
        let spread = bellTell.frenzy ? 2 : 1
        return (-spread...spread).map { center + Double($0) * 0.28 }
    }
    public var aimPoint: Vec2? {
        guard warning > 0 else { return nil }
        if let tell = journeyTell { return tell.destination }
        if kind == .sentry || kind == .moth || (kind == .crawler && isElite) { return target }
        if kind == .bellkeeper {
            if sequence % 3 == 1 { return Vec2(position.x,13) }
            if sequence % 3 == 0 { return target }
        }
        return nil
    }
    var anchor: Vec2, platformID: Int, timer: Double, age = 0.0, charge = 0.0, target = Vec2(), sequence = 0
}
struct BellTell: Codable, Sendable {
    let frenzy: Bool, floor: Double, rotation: Double
    var lanes: [Double] { frenzy ? [floor + 5, floor + 44] : [floor + 5] }
    var angles: [Double] {
        let count = frenzy ? 11 : 8
        return (0..<count).map { rotation + Double($0) * 2 * .pi / Double(count) }
    }
}
extension EnemyKind {
    var radius: Double {
        switch self { case .bellkeeper: return 15; case .charger: return 8; default: return 6 }
    }
}
public struct Shot: Codable, Sendable {
    public internal(set) var id: Int, position: Vec2, velocity: Vec2, kind: ShotKind, radius: Double
    var life: Double, power: Int, banks: Int
    var sourceID: Int?
}
public struct Coin: Codable, Sendable {
    public internal(set) var id: Int, position: Vec2
    var velocity: Vec2, rest = false
}
struct SeedStream: Codable {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9e3779b97f4a7c15
        var z = state
        z = (z ^ (z >> 30)) &* 0xbf58476d1ce4e5b9
        z = (z ^ (z >> 27)) &* 0x94d049bb133111eb
        return z ^ (z >> 31)
    }
    mutating func int(_ count: Int) -> Int { Int(next() % UInt64(count)) }
    mutating func between(_ lower: Double, _ upper: Double) -> Double {
        lower + (upper - lower) * Double(next() >> 11) / 9_007_199_254_740_992
    }
}
