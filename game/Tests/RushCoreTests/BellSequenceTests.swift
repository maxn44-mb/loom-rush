import XCTest
@testable import RushCore

final class BellSequenceTests: XCTestCase {
    func testNaturalEntranceStopsTheEntireFightAndDropsHeldActions() throws {
        let held = GameInput(move: 1, jumpHeld: true, jumpPressed: true, rushPressed: true)
        for number in [6, 12, 18] {
            let world = GameWorld(seed: 32)
            world.enter(RoomGenerator.make(seed: 32, number: number - 1))
            world.enemies.removeAll()
            world.reinforcements = 0
            world.sweepTime = 1.3
            world.advance(seconds: Tuning.step, input: GameInput())
            XCTAssertEqual(world.room.number, number)
            XCTAssertEqual(world.drainEvents().filter { $0.kind == .bossIntro }.count, 1)
            let player = world.player
            let boss = try XCTUnwrap(world.enemies.first)
            let stats = world.stats
            for _ in 0..<312 { world.advance(seconds: Tuning.step, input: held) }
            XCTAssertNil(world.bellEntranceRemaining)
            XCTAssertEqual(world.drainEvents().map(\.kind), [.bossReady])
            XCTAssertEqual(world.shots.count, 0)
            XCTAssertEqual(world.player.position, player.position)
            XCTAssertEqual(world.player.health, player.health)
            XCTAssertEqual(world.player.invulnerability, player.invulnerability)
            XCTAssertEqual(world.stats, stats)
            XCTAssertEqual(world.enemies.first?.age, boss.age)
            XCTAssertEqual(world.enemies.first?.timer, boss.timer)
            XCTAssertEqual(world.roomTime, 0)
            world.advance(seconds: Tuning.step, input: GameInput(jumpHeld: true))
            XCTAssertEqual(world.roomTime, Tuning.step)
            XCTAssertTrue(world.drainEvents().allSatisfy { $0.kind != .rush && $0.kind != .jump })
        }
    }

    func testInterruptedEntranceAndOlderCombatSaveHaveDistinctResumes() throws {
        let world = GameWorld(seed: 9)
        world.enter(RoomGenerator.make(seed: 9, number: 12))
        _ = world.drainEvents()
        world.advance(seconds: 0.1, input: GameInput())
        let encoded = try JSONEncoder().encode(world)
        let restored = try JSONDecoder().decode(GameWorld.self, from: encoded)
        XCTAssertTrue(restored.isValidSnapshot)
        XCTAssertEqual(restored.bellEntranceRemaining, world.bellEntranceRemaining)
        XCTAssertTrue(restored.drainEvents().isEmpty)
        restored.finishBellEntrance()
        restored.finishBellEntrance()
        XCTAssertEqual(restored.drainEvents().map(\.kind), [.bossReady])
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
        legacy.removeValue(forKey: "bellEntranceRemaining")
        let older = try JSONDecoder().decode(GameWorld.self, from: JSONSerialization.data(withJSONObject: legacy))
        XCTAssertTrue(older.isValidSnapshot)
        XCTAssertFalse(older.bellSequenceActive)
        older.advance(seconds: Tuning.step, input: GameInput())
        XCTAssertEqual(older.roomTime, Tuning.step)
    }

    #if DEBUG
    func testLeftFacingGuardianKeepsItsDirectionThroughFarewellAndRestore() throws {
        let world = GameWorld.preview(seed: 54, roomNumber: 12)
        world.enemies[0].facing = -1
        world.strike(0, power: world.enemies[0].health, piercing: true)
        world.resolveDeaths()
        XCTAssertEqual(world.bellFarewell?.facing, -1)
        let data = try JSONEncoder().encode(world)
        let restored = try JSONDecoder().decode(GameWorld.self, from: data)
        XCTAssertTrue(restored.isValidSnapshot)
        XCTAssertEqual(restored.bellFarewell?.facing, -1)

        var journal = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var farewell = try XCTUnwrap(journal["bellFarewell"] as? [String: Any])
        farewell.removeValue(forKey: "facing")
        journal["bellFarewell"] = farewell
        let legacy = try JSONDecoder().decode(GameWorld.self, from: JSONSerialization.data(withJSONObject: journal))
        XCTAssertTrue(legacy.isValidSnapshot)
        XCTAssertNil(legacy.bellFarewell?.facing)
        farewell["facing"] = 0
        journal["bellFarewell"] = farewell
        let corrupt = try JSONDecoder().decode(GameWorld.self, from: JSONSerialization.data(withJSONObject: journal))
        XCTAssertFalse(corrupt.isValidSnapshot)
    }

    func testLethalNeedleStagesOneFarewellAndSettlesOneRewardAcrossRestore() throws {
        let world = GameWorld.preview(seed: 54, roomNumber: 6, lastBell: true)
        _ = world.drainEvents()
        var events: [GameEvent] = []
        for _ in 0..<660 where world.bellFarewell == nil {
            world.advance(seconds: Tuning.step, input: GameInput())
            events += world.drainEvents()
        }
        let farewell = try XCTUnwrap(world.bellFarewell)
        let death = try XCTUnwrap(events.first { $0.kind == .bossDefeat })
        XCTAssertEqual(farewell.position, death.position)
        XCTAssertTrue(events.contains { $0.kind == .hit })
        XCTAssertEqual(events.filter { $0.kind == .kill }.count, 1)
        XCTAssertEqual(world.stats.bosses, 1)
        XCTAssertEqual(world.coins.count, 9)
        XCTAssertFalse(world.shots.contains { $0.kind == .hostile || $0.kind == .wave })
        let frozen = world.stats
        let position = world.player.position
        let health = world.player.health
        for _ in 0..<80 { world.advance(seconds: Tuning.step, input: GameInput(move: -1, rushPressed: true)) }
        let restored = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(world))
        XCTAssertTrue(restored.isValidSnapshot)
        XCTAssertEqual(restored.bellFarewell, world.bellFarewell)
        XCTAssertTrue(restored.drainEvents().isEmpty)
        for _ in 80..<234 { restored.advance(seconds: Tuning.step, input: GameInput(jumpPressed: true)) }
        XCTAssertNil(restored.bellFarewell)
        XCTAssertEqual(restored.player.position, position)
        XCTAssertEqual(restored.player.health, health)
        XCTAssertEqual(restored.stats, frozen)
        XCTAssertEqual(restored.phase, .playing)
        XCTAssertEqual(restored.coins.count, 9)
        XCTAssertTrue(restored.drainEvents().isEmpty)
        for _ in 0..<250 { restored.advance(seconds: Tuning.step, input: GameInput()) }
        XCTAssertEqual(restored.phase, .draft)
        XCTAssertEqual(restored.stats.bosses, 1)
        XCTAssertEqual(restored.stats.roomsCleared, frozen.roomsCleared + 1)
        XCTAssertEqual(restored.stats.coins, frozen.coins + 9)
        XCTAssertEqual(restored.drainEvents().filter { $0.kind == .bossDefeat }.count, 0)
    }
    #endif
}
