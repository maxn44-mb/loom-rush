import XCTest
@testable import RushCore

final class TestingLabTests: XCTestCase {
    #if DEBUG
    func testLastFireflyRequiresApproachingTheSentryInEachWorld() {
        for chapter in JourneyWorld.allCases {
            let room = GameWorld(seed: 54, character: .wick, lastFireflyIn: chapter)
            for _ in 0..<360 { room.advance(seconds: 1.0 / 60, input: GameInput()) }
            XCTAssertEqual(room.enemies.map(\.kind), [.sentry])
            XCTAssertEqual(room.room.spawns.map(\.kind), [.sentry])
            XCTAssertEqual(room.stats.roomsCleared, 0)
            let toward = room.enemies[0].position.x > room.player.position.x ? 1.0 : -1.0
            var clears = [JourneyWorld]()
            for _ in 0..<480 where clears.isEmpty {
                room.advance(seconds: 1.0 / 60, input: GameInput(move: toward))
                clears += room.drainEvents().compactMap(\.clearedChapter)
            }
            XCTAssertEqual(clears, [chapter])
            XCTAssertEqual(room.stats.kills, 1)
        }
    }

    #endif
    func testEveryPracticeDoorStartsWithTheSelectedPilotAndTheNormalEncounter() {
        for chapter in JourneyWorld.allCases {
            for number in chapter.rooms {
                let visit = GameWorld(seed: 54, character: .fern, startingAtRoom: number)
                let room = RoomGenerator.make(seed: 54, number: number)
                XCTAssertEqual(visit.room.number, number)
                XCTAssertEqual(visit.room.journeyWorld, chapter)
                XCTAssertEqual(visit.room.name, room.name)
                XCTAssertEqual(visit.enemies.map(\.kind), room.spawns.map(\.kind))
                XCTAssertEqual(visit.player.position, room.start)
                XCTAssertEqual(visit.upgrades[.silkSpring], 1)
                XCTAssertEqual(visit.bellEntranceRemaining != nil, room.isBoss)
                XCTAssertEqual(visit.stats.roomsCleared, 0)
            }
        }
    }
}
