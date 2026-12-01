import XCTest
@testable import RushCore

final class PlatformMotionTests: XCTestCase {
    func testEveryLaterWorldIntroducesItsOwnMechanismOnAnUnoccupiedShelf() throws {
        for seed: UInt64 in 0..<8 {
            for number in 1...JourneyWorld.finalRoom {
                let room = RoomGenerator.make(seed: seed, number: number)
                let moving = room.platforms.filter { $0.motion != nil }
                if number <= JourneyWorld.roomsPerWorld || room.isBoss {
                    XCTAssertTrue(moving.isEmpty)
                    continue
                }
                XCTAssertEqual(moving.count, 1)
                let shelf = try XCTUnwrap(moving.first)
                XCTAssertEqual(shelf.motion, PlatformMotion(chapter: room.journeyWorld))
                XCTAssertFalse(room.spawns.contains { $0.platformID == shelf.id })
                XCTAssertFalse(room.lampSites.contains { $0.id == shelf.id })
                for time in stride(from: 0.0, through: 5.0, by: 0.25) {
                    let origin = shelf.origin(at: time)
                    XCTAssertGreaterThanOrEqual(origin.x, 0)
                    XCTAssertLessThanOrEqual(origin.x + shelf.width, Tuning.width)
                }
            }
        }
    }

    func testRiderFollowsAFullCycleAndCanJumpOff() {
        for motion in [PlatformMotion.lift, .traverse, .orbit] {
            let shelf = Platform(id: 1, x: 43, y: 52, width: 70, motion: motion)
            let offset = Vec2(31, 0)
            var player = Player(position: shelf.origin(at: 0) + offset)
            for step in 1...600 {
                let time = Double(step) * Tuning.step
                _ = player.step(axis: 0, held: false, platforms: [shelf], bonusJumps: 0, time: time)
                let contact = shelf.origin(at: time) + offset
                XCTAssertTrue(player.grounded)
                XCTAssertEqual(player.position.x, contact.x, accuracy: 0.000001)
                XCTAssertEqual(player.position.y, contact.y, accuracy: 0.000001)
            }
            player.buffered = Tuning.jumpBuffer
            _ = player.step(axis: 0, held: true, platforms: [shelf], bonusJumps: 0, time: 601 * Tuning.step)
            XCTAssertFalse(player.grounded)
            XCTAssertGreaterThan(player.velocity.y, 0)
        }
    }

    func testShutterCountdownDropsTheRiderAndReturnsWithoutCatchingFromBelow() throws {
        let shutter = Platform(id: 1, x: 30, y: 55, width: 84, motion: .shutter)
        let floor = Platform(id: 0, x: 0, y: 13, width: Tuning.width)
        var player = Player(position: Vec2(70, 55))
        for step in 1...600 {
            let time = Double(step) * Tuning.step
            _ = player.step(axis: 0, held: false, platforms: [floor, shutter], bonusJumps: 0, time: time)
            if time < 3.25 { XCTAssertEqual(player.position.y, 55) }
            if step == 390 { XCTAssertFalse(player.grounded) }
        }
        XCTAssertEqual(player.position.y, floor.y)
        XCTAssertEqual(shutter.shutterState(at: 3.15).lamps, 1)
        XCTAssertFalse(shutter.isSolid(at: 3.25))
        XCTAssertEqual(shutter.shutterState(at: 4.9).lamps, 3)
        XCTAssertTrue(shutter.isSolid(at: 5))
        let oldShelf = Data(#"{"id":1,"x":30,"y":55,"width":84}"#.utf8)
        XCTAssertNil(try JSONDecoder().decode(Platform.self, from: oldShelf).motion)
    }
}
