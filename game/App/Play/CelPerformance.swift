import SpriteKit
import RushCore

/// The simulation reuses proven collision rigs. Each later chapter casts its
/// signature rig and keeper with a separate registered performance.
enum JourneyCast {
    private static func smallKeeper(_ kind: EnemyKind) -> JourneyWorld? {
        switch kind {
        case .bobbinSpider: .clouds
        case .giltMender: .royal
        case .vaneFinch: .rooftops
        default: nil
        }
    }

    static func sheet(for kind: EnemyKind, in world: JourneyWorld, cel: Bool = true) -> String {
        if let home = smallKeeper(kind) { return (cel ? "cel_cast_" : "cast_") + home.rawValue + "_keeper" }
        if world != .works, kind == .bellkeeper || kind == world.signatureKind {
            let role = kind == .bellkeeper ? "_keeper" : "_guardian"
            return (cel ? "cel_cast_" : "cast_") + world.rawValue + role
        }
        return (cel ? "cel_beast_" : "foe_") + kind.rawValue
    }

    static func frameCount(for kind: EnemyKind, in world: JourneyWorld, cel: Bool) -> Int {
        if cel || smallKeeper(kind) != nil { return 16 }
        return world != .works && (kind == .bellkeeper || kind == world.signatureKind) ? 16 : 6
    }
}

/// Each drawing is a registered exposure in an illustrated twelve-cel strip.
/// These clocks only select textures. Player position still comes from GameWorld.
struct MothExposure: Equatable {
    enum Reel: String { case parade, flight, acting, evening, breath }
    let reel: Reel
    let index: Int

    init(_ reel: Reel, _ index: Int) { self.reel = reel; self.index = index }

    @MainActor func texture(for name: String) -> SKTexture {
        RoomSprites.shared.frame("cel_motion_" + name + "_" + reel.rawValue, index, count: reel == .breath ? 8 : 12)
    }

    @MainActor static func prepare(pilot: Pilot, dress: LoomDress, company: Set<EnemyKind>,
                                   world: JourneyWorld) {
        let art = RoomSprites.shared
        var names = [pilot.rawValue]
        if let scarf = dress[.scarf] { names.append(scarf.rawValue) }
        if let wings = dress[.wings] { names.append(wings.rawValue) }
        let mothReels = names.flatMap { name in
            [Reel.parade, .flight, .acting, .evening, .breath].map { "cel_motion_" + name + "_" + $0.rawValue }
        }
        art.prepareCompany(Set(mothReels).union(company.map { JourneyCast.sheet(for: $0, in: world) }))
    }

    static func flight(at time: Double, still: Bool) -> Self {
        if still { return Self(.flight, 9) }
        let beat = Int(time * 12) % 6
        return Self(.flight, [7, 7, 9, 8, 8, 9][beat])
    }

    static func farewell(at time: Double, still: Bool) -> Self {
        if still { return Self(.evening, 10) }
        return Self(.evening, time < 0.20 ? 8 : time < 0.46 ? 9 : time < 0.88 ? 10 : 11)
    }
}

struct MothPerformance {
    private var lastTime = -1.0
    private var stride = 0.0, resting = 0.0
    private var facing = 1.0, speed = 0.0, vertical = 0.0
    private var lastMove = 0.0, lastTurn = -10.0, lastBrake = -10.0, lastWake = -10.0
    private var lastJump = -10.0, lastLand = -10.0, lastRush = -10.0
    private var lastFire = -10.0, lastHurt = -10.0, lastReward = -10.0
    private var lastCelebrate = -10.0, lastDiscover = -10.0
    private var hardLanding = false

    mutating func observe(_ kind: EventKind, at time: Double) {
        switch kind {
        case .roomEnter: self = Self()
        case .jump: lastJump = time
        case .land: lastLand = time; hardLanding = vertical < -170
        case .rush: lastRush = time
        case .fire: lastFire = time
        case .hurt: lastHurt = time
        case .coin: lastReward = time
        case .roomClear, .bossDefeat: lastCelebrate = time
        case .upgrade, .lampLit: lastDiscover = time
        default: break
        }
    }

    mutating func drawing(world: GameWorld, input: GameInput, still: Bool) -> MothExposure {
        let t = world.roomTime, p = world.player, horizontal = abs(p.velocity.x)
        let delta = max(0, min(Tuning.maxFrame, t - lastTime))
        let moving = !p.grounded || horizontal > 5 || abs(input.move) > 0.1
        if moving {
            if resting > 16 { lastWake = t }
            resting = 0
        } else { resting += delta }
        if p.facing != facing, speed > 15 { lastTurn = t }
        if abs(input.move) < 0.1, abs(lastMove) > 0.1, speed > 65 { lastBrake = t }
        stride += delta * horizontal / (horizontal > 76 ? 10.5 : 12.0)
        lastTime = t; facing = p.facing; speed = horizontal
        vertical = p.velocity.y; lastMove = input.move

        if p.isRushing { return MothExposure(.flight, 10) }
        if t - lastHurt < 0.28 { return MothExposure(.acting, t - lastHurt < 0.14 ? 8 : 9) }
        if t - lastRush < Tuning.rushDuration + 0.12 { return MothExposure(.flight, 11) }
        if !p.grounded {
            if t - lastJump < 0.055 { return MothExposure(.flight, 0) }
            if p.velocity.y > 200 { return MothExposure(.flight, 1) }
            if p.velocity.y > 48 { return MothExposure(.flight, 2) }
            return MothExposure(.flight, p.velocity.y > -65 ? 3 : 4)
        }
        if t - lastLand < (hardLanding ? 0.13 : 0.075) {
            return MothExposure(.flight, hardLanding ? 5 : 6)
        }
        if t - lastTurn < 0.105 { return MothExposure(.acting, 5) }
        if t - lastBrake < 0.15, abs(input.move) < 0.1 { return MothExposure(.acting, 6) }
        if t - lastFire < 0.105 { return MothExposure(.acting, 7) }
        if !still, t - lastWake < 0.105 { return MothExposure(.evening, 3) }
        if world.atHomeEntrance, input.move > 0.1 { return MothExposure(.evening, 4) }
        if moving {
            if horizontal < 30 { return MothExposure(.acting, 4) }
            if horizontal < 76 { return MothExposure(.parade, Int(stride) % 4) }
            return MothExposure(.parade, 4 + Int(stride) % 8)
        }
        if t - lastCelebrate < 0.8 || world.phase == .draft { return MothExposure(.acting, 10) }
        if t - lastDiscover < 0.55 { return MothExposure(.acting, 3) }
        if t - lastReward < 0.35 { return MothExposure(.acting, 11) }
        if still { return MothExposure(.breath, 0) }
        if world.isHomeMill, resting > 13 {
            let sleep = (resting - 13).truncatingRemainder(dividingBy: 14)
            return MothExposure(.evening, sleep < 0.35 ? 0 : sleep < 2 ? 1 : sleep < 12.9 ? 2 : 3)
        }
        let hold = resting.truncatingRemainder(dividingBy: 4.35)
        if hold > 2.8, hold < 3.45 { return MothExposure(.acting, 1) }
        if hold > 3.65, hold < 3.82 { return MothExposure(.breath, hold < 3.74 ? 5 : 6) }
        let breath = Int(resting * 4) % 8
        return MothExposure(.breath, [0, 1, 2, 3, 3, 4, 7, 0][breath])
    }
}

enum BeastPerformance {
    static func exposure(for enemy: Enemy, in world: JourneyWorld, walking: Int, striking: Bool,
                         time: Double, still: Bool) -> Int {
        if enemy.emerging > 0.3 { return 6 }
        if enemy.kind == .bobbinSpider, enemy.velocity.y < -5 { return 8 }
        if enemy.isJourneyLunging { return 8 }
        if enemy.warning > 0 {
            if enemy.kind == .bellkeeper {
                // First draw the intake of weight; the existing lane/ring sight
                // is visible from the very first simulation tick of its tell.
                if enemy.warning > 0.64, !still { return 4 }
                if !enemy.bellRingAngles.isEmpty { return 11 }
                if !enemy.bellSweepLanes.isEmpty { return 10 }
                return 9
            }
            return 4
        }
        if enemy.flash > 0 { return 7 }
        if enemy.kind == .giltMender || enemy.kind == .vaneFinch || enemy.kind == .bobbinSpider {
            if striking { return 5 }
            return still ? 0 : [0, 0, 1, 0, 0, 2, 0, 0][Int(time * 3) % 8]
        }
        if world == .rooftops, enemy.kind == .hopper, enemy.velocity.y < -18 { return 12 }
        if striking { return 5 }
        if enemy.kind == .bellkeeper {
            if still { return 0 }
            if time < 0.17 { return 2 }
            if time < 0.37 { return 6 }
            let swing = Int(time * 5) % 10
            if enemy.health * 2 <= enemy.maxHealth, swing < 2 { return 12 }
            return [0, 0, 1, 1, 2, 1, 0, 0, 3, 0][swing]
        }
        if (world == .royal && enemy.kind == .charger) || (world == .dungeons && enemy.kind == .sentry) {
            // Both rigs plant their feet while waiting for the next attack.
            return still ? 0 : [0, 0, 1, 0, 0, 0, 3, 0][Int(time * 3) % 8]
        }
        return walking
    }
}
