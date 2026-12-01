import XCTest
@testable import RushCore

final class MovementParallaxTests: XCTestCase {
    func testRestAtEntryAndReturnToTheSameSpot() {
        let entry = Vec2(40, 64)
        XCTAssertEqual(MovementParallax.offset(player: entry, roomStart: entry), Vec2())
        let ledge = entry + Vec2(Tuning.width / 4, Tuning.height / 8)
        XCTAssertEqual(MovementParallax.offset(player: ledge, roomStart: entry), Vec2(0.5, 0.25))
        XCTAssertEqual(MovementParallax.offset(player: ledge + entry, roomStart: entry + entry), Vec2(0.5, 0.25))
    }

    func testBothAxesStayWithinReservedTravel() {
        for direction in [-1.0, 1.0] {
            let point = Vec2(direction * 10_000, -direction * 10_000)
            XCTAssertEqual(MovementParallax.offset(player: point, roomStart: Vec2()), Vec2(direction, -direction))
        }
    }
}
