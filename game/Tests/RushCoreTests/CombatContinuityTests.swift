import XCTest
@testable import RushCore

final class CombatContinuityTests: XCTestCase {
    func testVisitingEnemiesHaveDistinctIntroductionsAndStablePerches() {
        let debuts: [(EnemyKind, Int)] = [(.bobbinSpider, 3), (.giltMender, 8), (.vaneFinch, 13)]
        for seed in UInt64(1)...64 {
            for (kind, firstRoom) in debuts {
                for n in 1..<firstRoom { XCTAssertFalse(RoomGenerator.make(seed: seed, number: n).spawns.contains { $0.kind == kind }) }
                let room = RoomGenerator.make(seed: seed, number: firstRoom)
                let visitors = room.spawns.filter { $0.kind == kind }
                XCTAssertEqual(visitors.count, 1)
                for foe in visitors {
                    let perch = room.platforms[foe.platformID]
                    XCTAssertNil(perch.motion)
                    if kind == .bobbinSpider { XCTAssertEqual(foe.position.y, perch.y - Enemy.silkLengthAtRest) }
                }
            }
        }
    }

    func testSpiderWarnsBeforeDroppingThenReturnsToSameSilk() throws {
        let game = GameWorld(seed: 54, startingAtRoom: 3)
        let spider = try XCTUnwrap(game.enemies.first { $0.kind == .bobbinSpider })
        game.enemies = [spider]
        game.enemies[0].timer = 0
        game.player.position = spider.position - Vec2(0, 15)
        game.updateEnemies()
        XCTAssertGreaterThan(game.enemies[0].warning, 0.65)
        let lowest = game.enemies[0].target.y
        game.player.position.x += 70
        let restored = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
        var low = spider.position.y
        for _ in 0..<700 {
            restored.updateEnemies()
            XCTAssertEqual(restored.enemies[0].position.x, spider.position.x)
            low = min(low, restored.enemies[0].position.y)
        }
        XCTAssertLessThan(low, spider.position.y)
        XCTAssertEqual(low, lowest)
        XCTAssertEqual(restored.enemies[0].position, spider.position)
        XCTAssertEqual(restored.enemies[0].silkAttachment, spider.silkAttachment)
    }

    func testMenderCommitsToOneLivingAllyAndCanBeInterrupted() throws {
        let game = GameWorld(seed: 5, startingAtRoom: 8)
        game.enemies.removeAll()
        for (kind, x) in [(EnemyKind.giltMender, 65.0), (.sentry, 75.0), (.sentry, 100.0)] {
            game.addEnemy(Spawn(kind: kind, position: Vec2(x, 19), platformID: 0), elite: false, emerging: 0)
        }
        game.enemies[0].timer = 0
        game.enemies[1].health = 1
        game.enemies[2].health = 1
        game.updateEnemies()
        XCTAssertEqual(game.enemies[0].mendingTargetID, game.enemies[1].id)
        let restored = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
        game.enemies[1].health = 0
        for _ in 0..<100 { game.updateEnemies(); restored.updateEnemies() }
        XCTAssertEqual(game.enemies.map(\.health), [2, 0, 1])
        XCTAssertEqual(restored.enemies.map(\.health), [2, 2, 1])
    }

    func testFinchBoltLocksItsLaneAndReturnsFromOneWall() throws {
        let game = GameWorld(seed: 6, startingAtRoom: 13)
        game.enemies.removeAll()
        game.addEnemy(Spawn(kind: .vaneFinch, position: Vec2(285, 80), platformID: 0), elite: false, emerging: 0)
        game.enemies[0].timer = 0
        game.player.position = Vec2(300, 73)
        game.updateEnemies()
        XCTAssertGreaterThan(game.enemies[0].warning, 0.7)
        game.player.position = Vec2(40, 140)
        for _ in 0..<88 { game.updateEnemies() }
        XCTAssertGreaterThan(try XCTUnwrap(game.shots.first).velocity.x, 0)
        for _ in 0..<45 { game.updateShots() }
        let returning = try XCTUnwrap(game.shots.first)
        XCTAssertLessThan(returning.velocity.x, 0)
        XCTAssertEqual(returning.position.y, 80)
        XCTAssertEqual(returning.banks, 0)
        for _ in 0..<420 { game.updateShots() }
        XCTAssertTrue(game.shots.isEmpty)
    }

    func testSentryFacesItsLockedShotWhenLoomCrossesTheBarrel() throws {
        let game = GameWorld(seed: 17)
        game.enemies.removeAll()
        game.addEnemy(Spawn(kind: .sentry, position: Vec2(150, 19), platformID: 0), elite: false, emerging: 0)
        game.enemies[0].timer = 0
        game.player.position.x = 120
        game.updateEnemies()
        let aim = try XCTUnwrap(game.enemies[0].aimPoint)
        game.player.position.x = 180
        for _ in 0..<120 where game.enemies[0].warning > 0 {
            XCTAssertEqual(game.enemies[0].aimPoint, aim)
            game.updateEnemies()
            if game.enemies[0].facing != -1 {
                return XCTFail("The barrel turned away from the locked shot")
            }
        }
        let shot = try XCTUnwrap(game.shots.first)
        XCTAssertLessThan(shot.velocity.x, 0)
        game.updateEnemies()
        XCTAssertEqual(game.enemies[0].facing, 1)
    }

    func testRooftopHopperLandsWhereItsWarningPointsAtShelfEdge() throws {
        let game = GameWorld(seed: 43, startingAtRoom: 13)
        let shelf = game.room.platforms[1]
        let radius = EnemyKind.hopper.radius
        let edge = Vec2(shelf.x + radius, shelf.y + radius)
        game.enemies.removeAll()
        game.addEnemy(Spawn(kind: .hopper, position: edge, platformID: shelf.id), elite: false, emerging: 0)
        game.enemies[0].timer = 0
        game.player.position.x = edge.x - 14
        game.updateEnemies()
        let shown = try XCTUnwrap(game.enemies[0].aimPoint)
        XCTAssertEqual(shown, edge)
        for _ in 0..<240 where game.shots.isEmpty { game.updateEnemies() }
        XCTAssertEqual(game.shots.count, 2)
        XCTAssertEqual(game.enemies[0].position, shown)
    }

    func testRoyalReinforcementsStandOnTheirPerches() {
        for room in [7, 12] {
            let game = GameWorld(seed: 43, startingAtRoom: room)
            let initial = game.enemies.count
            game.summon(2, boss: game.room.isBoss)
            let reinforcements = game.enemies.dropFirst(initial)
            XCTAssertFalse(reinforcements.isEmpty)
            for herald in reinforcements {
                XCTAssertEqual(herald.kind, .charger)
                XCTAssertEqual(herald.position.y - herald.radius, game.room.platforms[herald.platformID].y)
            }
        }
    }

    func testHeldMovementResumesOnTheFirstCombatTickAtAnyRefreshRate() {
        func enterFight(stepsPerFrame: Int) -> GameWorld {
            let game = GameWorld(seed: 43, startingAtRoom: 6)
            game.bellEntranceRemaining = Tuning.step
            let input = GameInput(move: 1, jumpHeld: true)
            for _ in 0..<(4 / stepsPerFrame) {
                game.advance(seconds: Double(stepsPerFrame) * Tuning.step, input: input)
            }
            return game
        }
        let fast = enterFight(stepsPerFrame: 1)
        XCTAssertNotEqual(fast.player.position.x, fast.room.start.x)
        for stepsPerFrame in [2, 4] {
            let slower = enterFight(stepsPerFrame: stepsPerFrame)
            XCTAssertEqual(slower.roomTime, fast.roomTime)
            XCTAssertEqual(slower.player.position, fast.player.position)
            XCTAssertFalse(slower.drainEvents().contains { $0.kind == .jump })
        }
    }
}
