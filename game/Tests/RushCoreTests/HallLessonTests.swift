import XCTest
@testable import RushCore

final class HallLessonTests: XCTestCase {
    func testPracticePaperUsesRealNeedlesAndWalkToCollect() {
        let hall = HomeMill.make()
        hall.prepareLesson(.target)
        XCTAssertEqual(hall.enemies.count, 1)
        let pin = hall.enemies[0].position
        hall.player.position.x = pin.x - Tuning.needleReach * 0.75
        var seen = Set<EventKind>()
        for _ in 0..<240 {
            hall.advance(seconds: 1 / 60, input: GameInput())
            seen.formUnion(hall.drainEvents().map(\.kind))
        }
        XCTAssertTrue(seen.contains(.fire))
        XCTAssertTrue(seen.contains(.kill))
        XCTAssertFalse(seen.contains(.hurt))
        XCTAssertEqual(hall.enemies.count, 0)
        XCTAssertEqual(hall.player.health, 4)
        XCTAssertGreaterThan(hall.coins.count, 0)
        hall.player.position.x = hall.coins[0].position.x
        for _ in 0..<90 {
            hall.advance(seconds: 1 / 60, input: GameInput())
            seen.formUnion(hall.drainEvents().map(\.kind))
        }
        XCTAssertTrue(seen.contains(.coin))
        XCTAssertEqual(hall.stats.roomsCleared, 0)
        XCTAssertEqual(hall.stats.elapsed, 0)
        XCTAssertFalse(hall.isValidSnapshot)
    }

    func testPracticeHeartAndChoiceAreConfinedToHall() {
        let hall = HomeMill.make()
        hall.ringPracticeChime()
        hall.ringPracticeChime()
        XCTAssertEqual(hall.player.health, 3)
        XCTAssertEqual(hall.drainEvents().filter { $0.kind == .hurt }.count, 1)
        hall.tryPracticeFitting(.heartglass)
        XCTAssertEqual(hall.player.health, 4)
        hall.tryPracticeFitting(.silkSpring)
        XCTAssertEqual(hall.upgrades[.silkSpring], 1)
        let live = GameWorld(seed: 0)
        live.prepareLesson(.target)
        live.ringPracticeChime()
        live.tryPracticeFitting(.silkSpring)
        XCTAssertEqual(live.player.health, 4)
        XCTAssertNil(live.upgrades[.silkSpring])
        XCTAssertEqual(live.stats, RunStats())
    }

    func testInterruptedPracticeRestoresNeededObject() {
        let hall = HomeMill.make()
        hall.prepareLesson(.pollen)
        hall.prepareLesson(.pollen)
        XCTAssertEqual(hall.coins.count, 1)
        hall.prepareLesson(.bench)
        XCTAssertEqual(hall.player.health, 3)
    }
}
