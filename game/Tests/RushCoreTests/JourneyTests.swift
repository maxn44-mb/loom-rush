import XCTest
@testable import RushCore

final class JourneyTests: XCTestCase {
    func testHomeRoundReturnsFromEachGuardianWithoutOpeningAnotherChapter() throws {
        for chapter in JourneyWorld.allCases {
            let game = GameWorld(seed: 54, landing: chapter)
            XCTAssertEqual(game.room.number, chapter.rooms.lowerBound)
            game.enter(RoomGenerator.make(seed: 54, number: chapter.rooms.upperBound))
            game.finishBellEntrance()
            game.enemies.removeAll()
            for _ in 0..<240 { game.advance(seconds: Tuning.step, input: GameInput()) }
            XCTAssertEqual(game.room.journeyWorld, chapter)
            XCTAssertEqual(game.phase, .chapterComplete)
            XCTAssertTrue(game.choices.isEmpty)
            XCTAssertTrue(game.isValidSnapshot)
            let restored = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
            XCTAssertEqual(restored.phase, .chapterComplete)
            XCTAssertTrue(restored.isValidSnapshot)
        }
    }

    func testThirtyRoomsLeadToOneFinalSettlement() throws {
        let game = GameWorld(seed: 71)
        var champions: [String] = []
        for number in 1...JourneyWorld.finalRoom {
            let room = game.room
            XCTAssertEqual(room.number, number)
            XCTAssertEqual(room.journeyWorld, JourneyWorld.allCases[(number - 1) / 6])
            XCTAssertTrue(RoomValidator.issues(in: room).isEmpty)
            if room.isBoss {
                champions.append(room.name)
                game.finishBellEntrance()
            } else if room.journeyWorld != .works {
                XCTAssertTrue(room.spawns.contains { $0.kind == room.journeyWorld.signatureKind })
            }
            _ = game.drainEvents()
            // Resolve all three objective types through the live room-clear path.
            for _ in 0..<620 where game.phase == .playing && game.room.number == number {
                for index in game.enemies.indices { game.enemies[index].health = 0 }
                if let lamp = game.lamps.first(where: { !$0.lit }) {
                    game.player.position = lamp.position - Vec2(0, Tuning.bodyHeight / 2)
                }
                game.advance(seconds: Tuning.step, input: GameInput())
            }
            XCTAssertEqual(game.stats.roomsCleared, number)
            XCTAssertEqual(game.drainEvents().filter { $0.kind == .roomClear }.count, 1)
            if number < JourneyWorld.finalRoom, number.isMultiple(of: 2) {
                XCTAssertEqual(game.phase, .draft)
                game.choose(try XCTUnwrap(game.choices.first))
            }
        }
        XCTAssertEqual(champions, JourneyWorld.allCases.map(\.bossTitle))
        XCTAssertEqual(game.stats.bosses, 5)
        XCTAssertEqual(game.phase, .victory)
        XCTAssertTrue(game.choices.isEmpty)
        XCTAssertTrue(game.isValidSnapshot)
        let restored = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
        restored.choose(.bounty)
        restored.advance(seconds: 0.1, input: GameInput(rushPressed: true))
        XCTAssertTrue(restored.isValidSnapshot)
        XCTAssertEqual(restored.stats, game.stats)
        XCTAssertEqual(restored.room.number, 30)
        XCTAssertTrue(restored.drainEvents().isEmpty)
    }

    func testEachChampionReleasesThePhraseItShowed() throws {
        let expected: [JourneyWorld: [String]] = [
            .royal: ["volley", "lunge"], .rooftops: ["flood", "volley"],
            .clouds: ["volley", "volley", "lunge"], .dungeons: ["flood", "flood", "volley"]
        ]
        for (index, world) in JourneyWorld.allCases.enumerated() where world != .works {
            let game = GameWorld(seed: 8)
            game.enter(RoomGenerator.make(seed: game.seed, number: (index + 1) * 6))
            game.finishBellEntrance()
            var boss = game.enemies[0]
            for kind in try XCTUnwrap(expected[world]) {
                game.shots.removeAll()
                boss.timer = 0
                game.journeyBoss(&boss)
                XCTAssertGreaterThan(boss.warning, 0.7)
                XCTAssertTrue(game.shots.isEmpty)
                let phrase = try XCTUnwrap(boss.journeyTell)
                let lanes = boss.bellSweepLanes
                let angles = boss.bellRingAngles
                let target = boss.aimPoint
                game.player.position.x = Tuning.width - game.player.position.x
                boss.health = 1
                for _ in 0..<600 where boss.journeyTell != nil { game.journeyBoss(&boss) }
                XCTAssertNil(boss.journeyTell)
                switch phrase {
                case .lunge:
                    XCTAssertEqual(kind, "lunge")
                    XCTAssertEqual(boss.position, target)
                case let .volley(_, speed):
                    XCTAssertEqual(kind, "volley")
                    XCTAssertEqual(game.shots.count, angles.count)
                    for (shot, angle) in zip(game.shots, angles) {
                        XCTAssertEqual(shot.velocity.x, cos(angle) * speed, accuracy: 0.00001)
                        XCTAssertEqual(shot.velocity.y, sin(angle) * speed, accuracy: 0.00001)
                    }
                case .flood:
                    XCTAssertEqual(kind, "flood")
                    XCTAssertFalse(lanes.isEmpty)
                    XCTAssertEqual(Set(lanes), Set(game.shots.map(\.position.y)))
                    XCTAssertEqual(game.shots.count, lanes.count * 2)
                }
            }
        }
    }

    func testSignatureEnemiesResumeTheirLockedAttack() throws {
        for number in [7, 13, 19, 25] {
            let game = GameWorld(seed: 43)
            game.enter(RoomGenerator.make(seed: game.seed, number: number))
            var signature = try XCTUnwrap(game.enemies.first { $0.kind == game.room.journeyWorld.signatureKind })
            signature.timer = 0
            game.player.position = Vec2(signature.position.x + 40, game.room.start.y)
            game.enemies = [signature]
            game.updateEnemies()
            let showing = try XCTUnwrap(game.enemies.first)
            XCTAssertNotNil(showing.journeyTell)
            XCTAssertGreaterThan(showing.warning, 0.5)
            XCTAssertFalse(showing.isJourneyLunging)
            let resumed = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
            XCTAssertTrue(resumed.isValidSnapshot)
            var lunged = false
            for _ in 0..<500 {
                game.updateEnemies()
                resumed.updateEnemies()
                lunged = lunged || resumed.enemies[0].isJourneyLunging
            }
            XCTAssertEqual(game.shots.map(\.velocity), resumed.shots.map(\.velocity))
            XCTAssertEqual(game.enemies[0].position, resumed.enemies[0].position)
            switch game.room.journeyWorld {
            case .royal, .clouds:
                XCTAssertTrue(lunged)
                XCTAssertGreaterThan(game.enemies[0].sequence, 0)
            case .rooftops: XCTAssertTrue(game.shots.contains { $0.velocity.x < 0 && $0.velocity.y == 0 })
            case .dungeons: XCTAssertEqual(game.shots.count, 3)
            case .works: XCTFail("Wrong chapter")
            }
        }
    }

    func testOlderEndlessCheckpointPreservesItsRoomAndEntersTheDungeonOnAdvance() throws {
        let game = GameWorld(seed: 34)
        game.enter(RoomGenerator.make(seed: game.seed, number: 34))
        game.enemies.removeAll()
        game.draft()
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(game)) as? [String: Any])
        var room = try XCTUnwrap(old["room"] as? [String: Any])
        room.removeValue(forKey: "chapter")
        room["name"] = "The old foundry"
        old["room"] = room
        let resumed = try JSONDecoder().decode(GameWorld.self, from: JSONSerialization.data(withJSONObject: old))
        XCTAssertTrue(resumed.isValidSnapshot)
        XCTAssertEqual(resumed.room.journeyWorld, .works)
        XCTAssertEqual(resumed.room.name, "The old foundry")
        resumed.choose(try XCTUnwrap(resumed.choices.first))
        XCTAssertEqual(resumed.room.number, 35)
        XCTAssertEqual(resumed.room.journeyWorld, .dungeons)
    }

    #if DEBUG
    func testAllFiveLiveFinalHitFixturesComplete() {
        for number in [6, 12, 18, 24, 30] {
            let game = GameWorld.preview(seed: 54, roomNumber: number, lastBell: true)
            for _ in 0..<1200 where game.phase == .playing { game.advance(seconds: Tuning.step, input: GameInput()) }
            XCTAssertEqual(game.stats.bosses, number / JourneyWorld.roomsPerWorld, "room \(number)")
            XCTAssertEqual(game.stats.roomsCleared, number)
            XCTAssertEqual(game.phase, number == 30 ? .victory : .draft, "room \(number)")
        }
    }
    #endif
}
