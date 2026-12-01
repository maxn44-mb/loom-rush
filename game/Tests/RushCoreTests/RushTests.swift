import XCTest
@testable import RushCore

final class RushTests: XCTestCase {
    private func lane() -> GameWorld {
        let game = GameWorld(seed: 7)
        game.player.position = Vec2(100, 13)
        game.player.facing = 1; game.player.invulnerability = 0
        game.enemies.removeAll(); game.gunTimer = 100
        _ = game.drainEvents()
        return game
    }

    private func sentry(_ x: Double, in game: GameWorld, elite: Bool = false) {
        game.addEnemy(Spawn(kind: .sentry, position: Vec2(x, 19), platformID: 0), elite: elite, emerging: 0)
    }

    func testShortRushKeepsDirectionAndCutsEachFoeOnce() {
        let game = lane()
        sentry(127, in: game, elite: true)
        let health = game.enemies[0].health
        game.advance(seconds: 0.001, input: GameInput(move: 1, rushPressed: true))
        for _ in 0..<30 {
            game.advance(seconds: Tuning.step, input: GameInput(move: -1))
        }
        XCTAssertEqual(game.enemies[0].health, health - 3)
        XCTAssertEqual(game.player.health, 4)
        XCTAssertGreaterThan(game.player.position.x, 144)
        XCTAssertFalse(game.player.isRushing)
        XCTAssertLessThan(game.rushReadyFraction, 0.3)
        game.advance(seconds: Tuning.step, input: GameInput(rushPressed: true))
        for _ in 0..<150 { game.advance(seconds: Tuning.step, input: GameInput()) }
        XCTAssertEqual(game.rushReadyFraction, 1)
        let events = game.drainEvents()
        XCTAssertEqual(events.filter { $0.kind == .rush }.count, 1)
        XCTAssertEqual(events.filter { $0.kind == .rushReady }.count, 1)
    }

    func testReturnSeeksOriginalShooterAndNeverHurtsPilot() {
        for kind: ShotKind in [.hostile, .wave] {
            let game = lane()
            sentry(75, in: game)
            sentry(220, in: game)
            let shooter = game.enemies[1].id
            game.shoot(kind, from: Vec2(112, 20), velocity: Vec2(-80, 0), power: 1, life: 2, sourceID: shooter)
            game.advance(seconds: Tuning.step, input: GameInput(rushPressed: true))
            XCTAssertEqual(game.shots.first?.kind, .shard)
            XCTAssertGreaterThan(game.shots.first?.velocity.x ?? 0, 200)
            for _ in 0..<90 { game.advance(seconds: Tuning.step, input: GameInput()) }
            XCTAssertEqual(game.player.health, 4)
            XCTAssertEqual(game.enemies.map(\.position.x), [75])
            XCTAssertEqual(game.drainEvents().filter { $0.kind == .parry }.count, 1)
        }
    }

    func testOnlyDirectRushKillsCarryTheExitDirection() throws {
        for direction in [-1.0, 1.0] {
            let game = lane()
            sentry(100 + 7 * direction, in: game)
            sentry(180, in: game)
            let struckID = game.enemies[0].id, shotID = game.enemies[1].id
            game.strike(1, power: 20)
            game.advance(seconds: Tuning.step, input: GameInput(move: direction, rushPressed: true))
            let defeated = game.drainEvents().compactMap(\.defeatedEnemy)
            XCTAssertEqual(try XCTUnwrap(defeated.first { $0.id == struckID }).rushDirection, direction)
            XCTAssertNil(try XCTUnwrap(defeated.first { $0.id == shotID }).rushDirection)
            XCTAssertEqual(game.stats.kills, 2)
            XCTAssertEqual(game.coins.count + game.stats.coins, 4)
        }
    }

    func testStompRechargesAndAirRushCatchesFall() {
        let game = lane()
        sentry(160, in: game, elite: true)
        game.player.position.y = 85
        game.player.grounded = false; game.player.velocity.y = -190
        game.advance(seconds: Tuning.step, input: GameInput(rushPressed: true))
        XCTAssertTrue(game.player.isRushing)
        XCTAssertGreaterThan(game.player.velocity.y, -10)
        game.player.position = Vec2(160, 24); game.player.velocity.y = -100
        game.updateContacts(previous: Vec2(160, 27))
        XCTAssertEqual(game.rushReadyFraction, 1)
        XCTAssertFalse(game.player.isRushing)
        XCTAssertEqual(game.drainEvents().filter { $0.kind == .rushReady }.count, 1)
        XCTAssertGreaterThan(game.player.velocity.y, 180)
    }

    func testMidRushCheckpointAndPreviousCheckpointWithoutRushFields() throws {
        let game = lane()
        sentry(116, in: game, elite: true)
        game.advance(seconds: 0.033, input: GameInput(rushPressed: true))
        let data = try JSONEncoder().encode(game)
        let restored = try JSONDecoder().decode(GameWorld.self, from: data)
        XCTAssertTrue(restored.isValidSnapshot)
        for _ in 0..<50 {
            for world in [game, restored] { world.advance(seconds: Tuning.step, input: GameInput()) }
        }
        XCTAssertEqual(restored.player.position, game.player.position)
        XCTAssertEqual(restored.enemies.map(\.health), game.enemies.map(\.health))
        XCTAssertEqual(restored.rushReadyFraction, game.rushReadyFraction)
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var player = try XCTUnwrap(legacy["player"] as? [String: Any])
        player.removeValue(forKey: "rush")
        legacy["player"] = player
        let older = try JSONDecoder().decode(GameWorld.self, from: JSONSerialization.data(withJSONObject: legacy))
        XCTAssertTrue(older.isValidSnapshot)
        XCTAssertEqual(older.rushReadyFraction, 1)
    }

    func testOpeningNeedsAnApproachAndFlowsIntoRelayBeforeDraft() {
        for seed in 0..<24 {
            let game = GameWorld(seed: UInt64(seed))
            for _ in 0..<900 { game.advance(seconds: 1.0 / 60, input: GameInput()) }
            XCTAssertEqual(game.room.number, 1)
            XCTAssertEqual(game.phase, .playing)
            XCTAssertGreaterThan(game.enemies.count, 0)
        }
        let game = lane()
        game.player.health = 2
        for _ in 0..<100 { game.advance(seconds: Tuning.step, input: GameInput()) }
        XCTAssertEqual(game.room.number, 2)
        XCTAssertEqual(game.stats.roomsCleared, 1)
        XCTAssertEqual(game.phase, .playing)
        XCTAssertEqual(game.player.health, 2)
        XCTAssertTrue(game.choices.isEmpty)
        XCTAssertEqual(game.drainEvents().map(\.kind), [.roomClear, .roomEnter])
        for index in game.lamps.indices {
            game.player.position = game.lamps[index].position - Vec2(0, Tuning.bodyHeight / 2)
            game.updateLamps()
        }
        for _ in 0..<100 { game.advance(seconds: Tuning.step, input: GameInput()) }
        XCTAssertEqual(game.phase, .draft)
        XCTAssertEqual(game.choices.count, 3)
        XCTAssertEqual(game.player.health, 3)
    }

    func testRushFingerCanRollToJumpAndCancelsWithOtherTouches() {
        var pad = PadContacts<Int>()
        pad.set(1, on: .left); pad.set(2, on: .rush)
        pad.set(2, on: .jump)
        XCTAssertTrue(pad.takeRushPress()); XCTAssertFalse(pad.takeRushPress())
        XCTAssertTrue(pad.takeJumpPress()); XCTAssertTrue(pad.isHeld(.left))
        pad.set(2, on: .rush); pad.cancelAll()
        XCTAssertFalse(pad.takeRushPress()); XCTAssertFalse(pad.isHeld(.left))
    }

    func testWardIsSharedAcrossPairAndOnlyCombatPickupsMend() {
        let game = lane()
        game.upgrades[.ward] = 2; game.shieldCharges = 1
        game.upgrades[.sapMagnet] = 1; game.player.health = 2
        let grain = Coin(id: 1, position: game.player.center, velocity: Vec2())
        for _ in 0..<20 { game.collect(grain) }
        XCTAssertEqual(game.player.health, 2)
        for _ in 0..<60 { game.advance(seconds: Tuning.step, input: GameInput()) }
        XCTAssertEqual(game.room.number, 2)
        XCTAssertEqual(game.shieldCharges, 1)
        for _ in 0..<11 { game.collect(grain) }
        game.collect(grain, fieldPickup: false)
        XCTAssertEqual(game.player.health, 2)
        game.collect(grain)
        XCTAssertEqual(game.player.health, 3)
        game.draft()
        game.choose(game.choices[0])
        XCTAssertEqual(game.shieldCharges, 2)
    }

    func testAutomaticNeedleLeavesAnImminentStompToThePilot() {
        let game = lane()
        sentry(100, in: game)
        game.enemies[0].health = 1; game.gunTimer = 0
        game.player.position.y = 39; game.player.velocity.y = -130; game.player.grounded = false
        for _ in 0..<20 { game.advance(seconds: Tuning.step, input: GameInput()) }
        let events = game.drainEvents().map(\.kind)
        XCTAssertTrue(events.contains(.stomp)); XCTAssertFalse(events.contains(.fire))
        XCTAssertEqual(game.stats.kills, 1)
    }

    func testOverlappingSideContactCannotStealACleanRebound() {
        for reverseOrder in [false, true] {
            let game = lane()
            sentry(100, in: game, elite: true)
            sentry(105, in: game, elite: true)
            game.enemies[1].position.y = 33
            if reverseOrder { game.enemies.reverse() }
            game.player.position.y = 24
            game.updateContacts(previous: Vec2(100, 27))
            XCTAssertEqual(game.player.health, 4)
            XCTAssertEqual(game.player.velocity.y, Tuning.stompRebound)
            XCTAssertEqual(game.drainEvents().filter { $0.kind == .stomp }.count, 1)
        }
    }

    func testClearSweepExtinguishesVentsAndRetiresEnemyFire() throws {
        let game = lane()
        let room = try XCTUnwrap((0..<32).map { RoomGenerator.make(seed: UInt64($0), number: 3) }.first { !$0.hazards.isEmpty })
        game.enter(room)
        let vent = try XCTUnwrap(room.hazards.first)
        game.roomTime = 3.13
        XCTAssertTrue(game.hazardActive)
        game.enemies.removeAll()
        game.shoot(.hostile, from: Vec2(160, 100), velocity: Vec2(-40, 0), power: 1, life: 2)
        game.advance(seconds: Tuning.step, input: GameInput())
        XCTAssertFalse(game.hazardActive); XCTAssertTrue(game.shots.isEmpty)
        game.player.invulnerability = 0; game.player.position = Vec2(vent.x + 2, vent.y)
        for _ in 0..<25 { game.advance(seconds: Tuning.step, input: GameInput()) }
        XCTAssertEqual(game.player.health, 4)
    }
}
