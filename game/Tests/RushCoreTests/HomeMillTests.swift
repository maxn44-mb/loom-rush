import XCTest
@testable import RushCore

final class HomeMillTests: XCTestCase {
    func testHomeUsesMovementAndRushWithoutEarningProgress() {
        let world = HomeMill.make()
        let spawn = world.player.position
        for _ in 0..<720 { world.advance(seconds: 1 / 60, input: GameInput()) }
        XCTAssertEqual(world.room.number, 0)
        XCTAssertEqual(world.stats.elapsed, 0)
        XCTAssertTrue(world.enemies.isEmpty)
        XCTAssertEqual(world.player.position, spawn)
        XCTAssertFalse(world.atHomeEntrance)

        world.advance(seconds: 1 / 60, input: GameInput(move: 1, jumpHeld: true, jumpPressed: true))
        XCTAssertGreaterThan(world.player.position.y, spawn.y)
        world.advance(seconds: 1 / 60, input: GameInput(move: 1, rushPressed: true))
        XCTAssertTrue(world.player.isRushing)
        for _ in 0..<180 where !world.atHomeEntrance {
            world.advance(seconds: 1 / 60, input: GameInput(move: 1))
        }
        XCTAssertTrue(world.atHomeEntrance)
        XCTAssertEqual(world.stats, RunStats())
        XCTAssertEqual(world.player.health, world.player.maxHealth)
    }

    func testWalkingAloneCanReachDoorOnFirstShift() {
        let world = HomeMill.make()
        for _ in 0..<120 where !world.atHomeEntrance {
            world.advance(seconds: 1 / 60, input: GameInput(move: 1))
        }
        XCTAssertTrue(world.atHomeEntrance)
        XCTAssertTrue(world.player.grounded)
        XCTAssertEqual(world.phase, .playing)
    }

    func testSideChamberHasASafeReturnAndReachableObjects() {
        let newCastle = CastleRestoration()
        XCTAssertNil(CastleObject.sanctuaryDoor.destination(in: newCastle))
        let restored = CastleRestoration(totalRuns: 1)
        XCTAssertEqual(CastleObject.sanctuaryDoor.destination(in: restored), .sanctuary)

        let sanctuary = HomeMill.make(area: .sanctuary)
        XCTAssertEqual(sanctuary.castleArea, .sanctuary)
        XCTAssertNil(sanctuary.nearbyCastleObject)
        XCTAssertFalse(sanctuary.atHomeEntrance)
        for _ in 0..<60 where sanctuary.nearbyCastleObject != .hallDoor {
            sanctuary.advance(seconds: 1 / 60, input: GameInput(move: 1))
        }
        XCTAssertEqual(sanctuary.nearbyCastleObject?.destination(in: restored), .hall)
        var visited: Set<CastleObject> = []
        for _ in 0..<150 {
            sanctuary.advance(seconds: 1 / 60, input: GameInput(move: -1))
            if let object = sanctuary.nearbyCastleObject { visited.insert(object) }
            XCTAssertFalse(sanctuary.atHomeEntrance)
        }
        XCTAssertEqual(visited, Set(CastleArea.sanctuary.objects))
        XCTAssertEqual(sanctuary.stats, RunStats())
        XCTAssertFalse(sanctuary.isValidSnapshot)
    }

    func testOnlyStandingAtLedgerOffersInspection() {
        let hall = HomeMill.make()
        hall.player.position = Vec2(CastleObject.ledger.position.x, HomeMill.floor)
        XCTAssertNil(hall.nearbyCastleObject)
        hall.advance(seconds: 1 / 60, input: GameInput(jumpHeld: true, jumpPressed: true))
        var visitedLedger = false
        for _ in 0..<95 {
            hall.advance(seconds: 1 / 60, input: GameInput(jumpHeld: true))
            if !hall.player.grounded { XCTAssertNil(hall.nearbyCastleObject) }
            if hall.nearbyCastleObject == .ledger { visitedLedger = true }
        }
        XCTAssertTrue(visitedLedger)
        XCTAssertNil(CastleObject.ledger.destination(in: CastleRestoration()))
    }
}
