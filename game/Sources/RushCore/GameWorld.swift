import Foundation

/// Coordinates are world units, y-up. A room stays in memory during a draft. The
/// next room is generated only after a valid choice, including after restoring a save.
public final class GameWorld: Codable {
    public let seed: UInt64, character: Pilot
    public internal(set) var room: Room, player: Player
    public internal(set) var phase = GamePhase.playing
    public internal(set) var stats = RunStats()
    public internal(set) var enemies: [Enemy] = [], shots: [Shot] = [], coins: [Coin] = []
    public internal(set) var choices: [UpgradeID] = [], upgrades: [UpgradeID:Int] = [:]
    // Optional so earlier checkpoints keep decoding before the app binds them to a landing.
    private(set) var endsAtGuardian: Bool?
    public static let redrawCost = 5
    // A journal from before the workbench economy has spent none of its pollen.
    var spentPollen: Int?
    private var lastRedrawRoom: Int?
    public var availablePollen: Int { stats.coins - (spentPollen ?? 0) }
    public var didRedraw: Bool { lastRedrawRoom == room.number }
    public var canRedraw: Bool {
        phase == .draft && !didRedraw && availablePollen >= Self.redrawCost
            && benchPool.contains { !choices.contains($0) }
    }
    public internal(set) var practiceLesson: HallLesson?
    public internal(set) var roomTime = 0.0
    public static let bellEntranceDuration = 2.6
    public static let bellFarewellDuration = 1.95
    // Missing in older journals. A saved fight that has already started
    // must never replay the entrance, even if its room time is still zero.
    public internal(set) var bellEntranceRemaining: Double?
    public internal(set) var bellFarewell: BellFarewell?
    public var bellSequenceActive: Bool { bellEntranceRemaining != nil || bellFarewell != nil }
    public internal(set) var shieldCharges = 0
    var healingGrains: Int?
    public internal(set) var lamps: [RelayLamp] = []
    var rng: SeedStream
    var serial = 0, gunTimer = 0.0, orbitTimer = 0.0, rapidTime = 0.0, sweepTime = 0.0
    var remainder = 0.0, freeze = 0.0, lastJumpHeld = false, pendingJump = false
    var bonusPower = 0
    var reinforcements = 0, bossRetinue = false
    #if DEBUG
    private var lastBellFixture: Bool?
    #endif
    var events: [GameEvent] = []
    // The line vents spit twice, the greenhouse exhales slowly, and the kiln
    // holds a longer flame. Each opening has a separate visual warning state.
    private var ventState: (active: Bool, warning: Bool) {
        switch room.biome {
        case .brass:
            let t = roomTime.truncatingRemainder(dividingBy:5.4)
            return ((2.6..<3.0).contains(t) || (3.7..<4.1).contains(t),
                    (1.9..<2.6).contains(t) || (3.0..<3.7).contains(t))
        case .grove:
            let t = roomTime.truncatingRemainder(dividingBy:5.0)
            return ((3.0..<4.1).contains(t),(2.1..<3.0).contains(t))
        case .kiln:
            let t = roomTime.truncatingRemainder(dividingBy:4.6)
            return ((2.3..<3.7).contains(t),(1.55..<2.3).contains(t))
        }
    }
    public var hazardActive: Bool { sweepTime == 0 && ventState.active }
    public var hazardWarning: Bool { sweepTime == 0 && ventState.warning }
    public var rushReadyFraction: Double {
        1 - (player.rush?.recovery ?? 0) / Tuning.rushRecovery
    }
    public var orbits: [Vec2] {
        let count = rank(.satellite)
        guard count > 0 else { return [] }
        return (0..<count).map { index in
            let angle = roomTime * 3.4 + Double(index) * 2 * .pi / Double(count)
            return player.center + Vec2(cos(angle) * 25, sin(angle) * 20)
        }
    }

    public init(seed: UInt64, character: Pilot = .wick, startingAtRoom: Int = 1) {
        self.seed = seed; self.character = character
        room = RoomGenerator.make(seed: seed, number: min(JourneyWorld.finalRoom, max(1, startingAtRoom)))
        player = Player(position: room.start)
        rng = SeedStream(state: seed ^ 0xaec4e86e37d241f9)
        if character == .fern { upgrades[.silkSpring] = 1 }
        if character == .cinder { upgrades[.blastSole] = 1; player.health = 3; player.maxHealth = 3 }
        enter(room)
    }

    public convenience init(seed: UInt64, character: Pilot = .wick, landing: JourneyWorld) {
        self.init(seed: seed, character: character, startingAtRoom: landing.rooms.lowerBound)
        stayInCurrentWorld()
    }

    #if DEBUG
    /// Rehearse a single ordinary hunt. The sentry waits beyond needle range on the opposite end of the sill.
    public convenience init(seed: UInt64, character: Pilot, lastFireflyIn chapter: JourneyWorld) {
        self.init(seed: seed, character: character, landing: chapter)
        reinforcements = 0
        enemies.removeAll()
        let target = Vec2(Tuning.width - room.start.x, room.start.y + EnemyKind.sentry.radius)
        let sentry = Spawn(kind: .sentry, position: target, platformID: 0)
        room.spawns = [sentry]
        addEnemy(sentry, elite: false, emerging: 0)
    }

    #endif
    public func stayInCurrentWorld() {
        endsAtGuardian = true
    }

    func rank(_ upgrade: UpgradeID) -> Int { upgrades[upgrade, default: 0] }
    func nextID() -> Int { serial += 1; return serial }
    func emit(_ kind: EventKind, _ position: Vec2, to target: Vec2? = nil, defeatedEnemy: DefeatedEnemy? = nil) {
        guard events.count < 128 else { return }
        events.append(GameEvent(clearedChapter: kind == .roomClear ? room.journeyWorld : nil,
                                kind: kind, position: position, target: target, defeatedEnemy: defeatedEnemy))
    }
    public func drainEvents() -> [GameEvent] {
        let delivered = events
        events.removeAll(keepingCapacity: true)
        return delivered
    }
    public func cancelInput() {
        clearBufferedActions()
        remainder = 0
    }

    func clearBufferedActions() {
        player.buffered = 0; pendingJump = false; lastJumpHeld = false
        player.rush?.buffered = 0
    }

    func enter(_ next: Room, continuingPair: Bool = false) {
        room = next; roomTime = 0; sweepTime = 0; freeze = 0
        bellEntranceRemaining = next.isBoss ? Self.bellEntranceDuration : nil
        bellFarewell = nil
        reinforcements = next.number >= 7 && next.number % 3 == 1 ? 1 : 0
        bossRetinue = false; lamps = next.lampSites
        phase = .playing; choices.removeAll(); shots.removeAll(keepingCapacity: true); coins.removeAll(keepingCapacity: true)
        enemies.removeAll(keepingCapacity: true)
        let hp = player.health, cap = player.maxHealth
        player = Player(position: next.start)
        player.facing = next.start.x < 160 ? 1 : -1
        player.health = hp; player.maxHealth = cap
        player.invulnerability = 0.7
        if !continuingPair {
            shieldCharges = rank(.ward)
            cancelInput()
        }
        gunTimer = 0.22; orbitTimer = 0; rapidTime = 0
        for (i,spawn) in next.spawns.enumerated() {
            addEnemy(spawn, elite: !next.isBoss && next.number >= 4 && (i == 0 || next.number >= 10 && i % 3 == 0), emerging: 0)
        }
        if next.objective == .warden && !enemies.isEmpty { enemies[0].marked = true }
        emit(.roomEnter, next.start)
        if next.isBoss {
            clearBufferedActions()
            emit(.bossIntro, Vec2(160,154))
        }
    }

    func addEnemy(_ spawn: Spawn, elite: Bool, emerging: Double) {
        guard enemies.count < Tuning.maxEnemies else { return }
        let base: Int
        switch spawn.kind {
        case .bellkeeper: base = 28 + min(38, (room.number / 6 - 1) * 6)
        case .charger: base = 4
        case .sentry, .hopper: base = 3
        default: base = 2
        }
        let health = base + (elite ? 3 : 0)
        let id = nextID()
        enemies.append(Enemy(id:id, kind:spawn.kind, position:spawn.position, health:health, maxHealth:health,
                             isElite:elite, emerging:emerging, anchor:spawn.position, platformID:spawn.platformID,
                             timer:spawn.kind == .bellkeeper ? 0.52 : rng.between(0.8,2.2)))
        if emerging > 0 { emit(.spark,spawn.position) }
    }

    func summon(_ count: Int, boss: Bool) {
        // Farthest unoccupied perches get a long visible hatch window. No
        // reinforcement can materialize at the player's current location.
        let ranked = room.platforms.filter { $0.id != 0 && $0.motion == nil }.sorted {
            let a = Vec2($0.x + $0.width / 2,$0.y) - player.center
            let b = Vec2($1.x + $1.width / 2,$1.y) - player.center
            return a.lengthSquared > b.lengthSquared
        }
        var added = 0
        for p in ranked {
            let kind: EnemyKind = room.journeyWorld != .works ? room.journeyWorld.signatureKind :
                (boss ? .moth : (added.isMultiple(of:2) ? .hopper : .sentry))
            let pos = Vec2(p.x + p.width / 2, p.y + kind.radius)
            guard (pos - player.center).lengthSquared >= 66 * 66,
                  !enemies.contains(where: { ($0.position - pos).lengthSquared < 22 * 22 }) else { continue }
            addEnemy(Spawn(kind:kind,position:pos,platformID:p.id),elite:room.number >= 12 && added == 0,emerging:1.0)
            added += 1
            if added == count { break }
        }
    }

    public func advance(seconds: Double, input: GameInput) {
        guard seconds.isFinite, seconds >= 0, phase == .playing else { return }
        if !bellSequenceActive {
            pendingJump = pendingJump || input.jumpPressed || (input.jumpHeld && !lastJumpHeld)
            if input.rushPressed { player.requestRush(axis: input.move.isFinite ? input.move : 0) }
        }
        lastJumpHeld = input.jumpHeld
        remainder += min(seconds, Tuning.maxFrame)
        let axis = input.move.isFinite ? max(-1,min(1,input.move)) : 0
        while remainder + 0.00000001 >= Tuning.step, phase == .playing {
            remainder -= Tuning.step
            if advanceBellSequence() { continue }
            if freeze > 0 { freeze -= Tuning.step; continue }
            if pendingJump { player.buffered = Tuning.jumpBuffer; pendingJump = false }
            tick(axis: axis, held: input.jumpHeld)
        }
    }

    public func finishBellEntrance() {
        guard bellEntranceRemaining != nil else { return }
        bellEntranceRemaining = nil
        emit(.bossReady, enemies.first(where: { $0.kind == .bellkeeper })?.position ?? room.start)
    }

    private func advanceBellSequence() -> Bool {
        if let remaining = bellEntranceRemaining {
            if remaining <= Tuning.step + 0.00000001 { finishBellEntrance() }
            else { bellEntranceRemaining = remaining - Tuning.step }
            return true
        }
        if var farewell = bellFarewell {
            farewell.remaining -= Tuning.step
            bellFarewell = farewell.remaining > 0.00000001 ? farewell : nil
            return true
        }
        return false
    }

    func tick(axis: Double, held: Bool) {
        let dt = Tuning.step
        roomTime += dt
        #if DEBUG
        if lastBellFixture == true, roomTime >= 3.2 {
            lastBellFixture = nil
            if let i = enemies.firstIndex(where: { $0.kind == .bellkeeper }) {
                enemies[i].health = 1
                enemies[i].warning = 1.1
                enemies[i].bellTell = nil
                if room.journeyWorld != .works {
                    // Hold a real, announced attack until the travelling fixture
                    // needle lands. A champion otherwise might finish its dive.
                    enemies[i].journeyTell = .volley(bearings: [Double.pi], speed: 72)
                }
                bossRetinue = true
                let side = enemies[i].position.x < 70 ? 1.0 : -1.0
                shoot(.needle, from: enemies[i].position + Vec2(side * 68, 0), velocity: Vec2(-side * 63, 0), power: 2, life: 3)
            }
        }
        #endif
        if !isHomeMill { stats.elapsed += dt }
        player.invulnerability = max(0, player.invulnerability - dt)
        rapidTime = max(0, rapidTime - dt)
        let wasRecharging = rushReadyFraction < 1
        if player.prepareRush() {
            let range = player.facing * Tuning.rushSpeed * Tuning.rushDuration
            let endX = max(Tuning.halfWidth, min(Tuning.width - Tuning.halfWidth, player.center.x + range))
            emit(.rush, player.center, to: Vec2(endX, player.center.y))
        } else if wasRecharging && rushReadyFraction == 1 {
            emit(.rushReady, player.position)
        }
        let previous = player.position
        switch player.step(axis: axis, held: held, platforms: room.platforms, bonusJumps: rank(.silkSpring), time: roomTime) {
        case .jumped:
            emit(.jump, player.position)
            if rank(.glasswing) > 0 {
                let count = 3 + 2 * rank(.glasswing)
                for i in 0..<count {
                    let angle = Double(i) / Double(count - 1) * .pi
                    shoot(.shard, from: player.center, velocity: Vec2(cos(angle),sin(angle)) * 130, power: 1, life: 0.62)
                }
            }
        case .landed(let speed):
            if speed > 75 { emit(.land, player.position) }
            if speed > 210 && rank(.blastSole) > 0 { impact() }
        case .none: break
        }
        // The hiring floor shares the complete locomotion step. Its props and
        // doorway do not participate in combat, room scoring or a run checkpoint.
        if isHomeMill {
            practiceTick(previous: previous)
            return
        }
        updateEnemies()
        if !enemies.isEmpty { updateGun() }
        updateShots()
        updateContacts(previous: previous)
        resolveDeaths()
        guard phase == .playing, bellFarewell == nil else { return }
        updateCoins()
        if room.objective == .relay {
            updateLamps()
            if lamps.contains(where: { !$0.lit }) { return }
        }
        if room.isBoss && !bossRetinue, let boss = enemies.first(where: { $0.kind == .bellkeeper }), boss.health * 2 <= boss.maxHealth {
            bossRetinue = true; summon(room.number >= 12 ? 2 : 1, boss:true)
        }
        if enemies.isEmpty && reinforcements > 0 && room.objective == .hunt {
            reinforcements -= 1; summon(min(4,1 + room.number / 8),boss:false)
        }
        if enemies.isEmpty {
            if sweepTime == 0 { shots.removeAll { $0.kind == .hostile || $0.kind == .wave } }
            sweepTime += dt
            if sweepTime >= (coins.isEmpty ? 0.4 : 1.3) {
                // Magnetic cleanup guarantees that every defeated enemy pays out.
                for coin in coins { collect(coin) }
                coins.removeAll(); shots.removeAll()
                stats.roomsCleared += 1
                let repair = room.isBoss ? 2 : (room.objective == .relay ? 1 : 0)
                player.health = min(player.maxHealth, player.health + repair)
                if room.isBoss && (endsAtGuardian == true || room.journeyWorld == .dungeons) {
                    choices.removeAll()
                    phase = endsAtGuardian == true ? .chapterComplete : .victory
                    cancelInput()
                    emit(.roomClear, player.position)
                } else if room.number.isMultiple(of: 2) {
                    draft()
                } else {
                    emit(.roomClear, player.position)
                    bonusPower = 0
                    enter(RoomGenerator.make(seed: seed, number: room.number + 1), continuingPair: true)
                }
            }
        }
    }

    func updateLamps() {
        for i in lamps.indices where !lamps[i].lit {
            let delta = player.center - lamps[i].position
            guard abs(delta.x) <= 12 && abs(delta.y) <= 15 else { continue }
            lamps[i].lit = true
            emit(.lampLit,lamps[i].position)
            for _ in 0..<3 { collect(Coin(id:nextID(),position:lamps[i].position,velocity:Vec2()), fieldPickup: false) }
        }
        if !lamps.contains(where: { !$0.lit }) { dismissEscorts() }
    }

    func dismissEscorts() {
        for enemy in enemies { emit(.spark,enemy.position) }
        enemies.removeAll()
        shots.removeAll { $0.kind == .hostile || $0.kind == .wave }
    }

    private var benchPool: [UpgradeID] {
        var pool = UpgradeID.allCases.filter { !$0.consumable && rank($0) < $0.maxRank && ($0 != .thornCrown || player.maxHealth > 1) }
        if player.health < player.maxHealth || room.isBoss { pool.append(.heartglass) }
        for option in [UpgradeID.quickmatch,.bounty,.heartglass] where pool.count < 3 && !pool.contains(option) { pool.append(option) }
        return pool
    }

    private func drawParts(from candidates: [UpgradeID], count: Int) -> [UpgradeID] {
        var pool = candidates
        var drawn: [UpgradeID] = []
        for _ in 0..<min(count,pool.count) {
            let weights = pool.map { id -> Int in
                switch id.rarity { case .common: return 5; case .rare: return 4; case .radiant: return room.isBoss ? 9 : 3; case .cursed: return 2 }
            }
            var pick = rng.int(weights.reduce(0,+)), index = 0
            while index + 1 < pool.count && pick >= weights[index] { pick -= weights[index]; index += 1 }
            drawn.append(pool.remove(at: index))
        }
        return drawn
    }

    func draft() {
        phase = .draft; pendingJump = false
        choices = drawParts(from: benchPool, count: 3)
        emit(.roomClear, player.position)
    }

    @discardableResult
    public func redrawParts() -> Bool {
        guard canRedraw else { return false }
        let pool = benchPool
        let previous = Set(choices)
        var next = drawParts(from: pool.filter { !previous.contains($0) }, count: 3)
        if next.count < 3 {
            next += drawParts(from: pool.filter { previous.contains($0) }, count: 3 - next.count)
        }
        choices = next
        spentPollen = (spentPollen ?? 0) + Self.redrawCost
        lastRedrawRoom = room.number
        return true
    }

    public func choose(_ upgrade: UpgradeID) {
        guard phase == .draft, choices.contains(upgrade) else { return }
        let spareShield = upgrade == .heartglass && player.health == player.maxHealth
        applyFitting(upgrade)
        emit(.upgrade, player.position)
        enter(RoomGenerator.make(seed: seed, number: room.number + 1))
        if spareShield { shieldCharges += 1 }
    }

    func applyFitting(_ upgrade: UpgradeID) {
        if !upgrade.consumable { upgrades[upgrade, default: 0] += 1 }
        bonusPower = upgrade == .quickmatch ? 2 : 0
        switch upgrade {
        case .thornCrown:
            player.maxHealth = max(1, player.maxHealth - 1); player.health = min(player.health, player.maxHealth)
        case .heartglass: player.health = min(player.maxHealth, player.health + 2)
        case .bounty: stats.coins += 12
        default: break
        }
    }

    #if DEBUG
    public func stageVisitingEnemy() {
        guard let i = enemies.firstIndex(where: { [.bobbinSpider, .giltMender, .vaneFinch].contains($0.kind) }) else { return }
        let visitor = enemies[i]
        gunTimer = 8
        player.invulnerability = 8
        enemies[i].timer = 0
        switch visitor.kind {
        case .bobbinSpider:
            player.position = visitor.position - Vec2(0, 15)
        case .giltMender:
            if let ally = nearest(to: visitor.position, within: 108, excluding: visitor.id) {
                enemies[ally].health = max(1, enemies[ally].health - 1)
            }
        case .vaneFinch:
            let nearSide = visitor.position.x < Tuning.width / 2 ? -1.0 : 1.0
            player.position = visitor.position + Vec2(nearSide * 16, -23)
        default: break
        }
    }

    public static func preview(seed: UInt64 = 42, roomNumber: Int = 1, phase: GamePhase = .playing,
                               lastHeart: Bool = false, lastSentry: Bool = false, rushTarget: Bool = false,
                               bellEntrance: Bool = false, lastBell: Bool = false, ashBloom: Bool = false) -> GameWorld {
        let game = GameWorld(seed: seed)
        game.events.removeAll()
        game.enter(RoomGenerator.make(seed: seed, number: roomNumber))
        if !(bellEntrance && phase == .playing) {
            game.bellEntranceRemaining = nil
            game.events.removeAll { $0.kind == .bossIntro }
        }
        if lastBell, game.room.isBoss, phase == .playing {
            // The entrance and first attack phrase remain ordinary. A travelling
            // needle supplies the final hit through normal combat collision.
            game.lastBellFixture = true
            game.stats.roomsCleared = roomNumber - 1
            game.stats.bosses = roomNumber / JourneyWorld.roomsPerWorld - 1
        }
        if lastSentry && game.room.objective == .hunt {
            // One ordinary shot must defeat the final sentry before the
            // ordinary room transition, journal write and homecoming can run.
            game.enemies.removeAll()
            game.reinforcements = 0
            game.addEnemy(Spawn(kind: .sentry, position: game.player.center + Vec2(28, 0),
                                platformID: 0), elite: false, emerging: 0)
            game.enemies[0].health = 1
        }
        if rushTarget && game.room.objective == .relay {
            game.enemies.removeAll()
            game.gunTimer = 120
            let target = game.player.center + Vec2(30 * game.player.facing, 0)
            game.addEnemy(Spawn(kind: .sentry, position: target, platformID: 0), elite: false, emerging: 0)
            game.enemies[0].health = 3
            game.enemies[0].timer = 120
        }
        if ashBloom {
            game.applyFitting(.afterburn)
            game.gunTimer = 2
        }
        if phase == .draft {
            game.enemies.removeAll()
            game.stats.roomsCleared = roomNumber
            game.stats.coins = Self.redrawCost + 4
            game.draft()
        }
        if phase == .defeated || lastHeart {
            game.stats.coins = 12
            game.stats.kills = 7
            game.stats.elapsed = 43
            game.stats.roomsCleared = max(0, roomNumber - 1)
        }
        if phase == .defeated { game.player.health = 0; game.phase = .defeated }
        else if phase == .victory, game.room.journeyWorld == .dungeons && game.room.isBoss {
            game.enemies.removeAll()
            game.stats.roomsCleared = roomNumber
            game.stats.bosses = JourneyWorld.allCases.count
            game.phase = .victory
        }
        else if lastHeart {
            game.player.health = 1
            game.gunTimer = 3
            let toward = game.player.facing
            game.shoot(.hostile, from: game.player.center + Vec2(48 * toward, 0),
                       velocity: Vec2(-24 * toward, 0), power: 1, life: 3)
        }
        return game
    }
    #endif
}
