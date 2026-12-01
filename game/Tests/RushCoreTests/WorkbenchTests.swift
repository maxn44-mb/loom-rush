import XCTest
@testable import RushCore

final class WorkbenchTests: XCTestCase {
    func testEquippedAshBloomChainsAKillAfterRestoringTheBurst() throws {
        let game = GameWorld(seed: 54, startingAtRoom: 2)
        game.draft()
        game.choices = [.afterburn, .heartglass, .ward]
        XCTAssertEqual(game.previewFitting(.afterburn).after, "5")
        game.choose(.afterburn)
        game.enemies.removeAll()
        let floor = game.room.start.y
        game.player.position = Vec2(25, floor)
        for position in [Vec2(61, floor + 7), Vec2(105, floor + 45)] {
            game.addEnemy(Spawn(kind: .sentry, position: position, platformID: 0), elite: false, emerging: 0)
            game.enemies[game.enemies.count - 1].health = 1
        }
        game.gunTimer = 0
        for _ in 0..<100 where game.stats.kills == 0 { game.advance(seconds: Tuning.step, input: GameInput()) }
        let embers = game.shots.filter { $0.kind == .ember }
        XCTAssertEqual(embers.count, 5)
        XCTAssertEqual(game.stats.kills, 1)
        game.gunTimer = 10
        let restored = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
        XCTAssertTrue(restored.isValidSnapshot)
        for _ in 0..<120 where restored.stats.kills == 1 { restored.advance(seconds: Tuning.step, input: GameInput()) }
        XCTAssertEqual(restored.stats.kills, 2, "An ember must hit the second sentry before another needle fires.")
        XCTAssertTrue(restored.shots.contains { $0.kind == .ember && $0.id > (embers.last?.id ?? 0) })
    }

    func testHeartGlassShowsActualRepairOrCarriesOneSpareCharge() throws {
        let game = GameWorld(seed: 54)
        game.upgrades[.ward] = 2
        game.enter(RoomGenerator.make(seed: game.seed, number: 6))
        game.draft()
        game.choices = [.heartglass, .bounty, .quickmatch]
        game.player.health = game.player.maxHealth - 1
        XCTAssertEqual(game.previewFitting(.heartglass).after, String(game.player.maxHealth))
        XCTAssertEqual(game.previewFitting(.heartglass).duration, "Immediate")
        let wounded = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
        wounded.choose(.heartglass)
        XCTAssertEqual(wounded.player.health, wounded.player.maxHealth)
        XCTAssertEqual(wounded.shieldCharges, 2)

        game.player.health = game.player.maxHealth
        XCTAssertEqual(game.previewFitting(.heartglass).after, "3")
        game.choose(.heartglass)
        XCTAssertEqual(game.shieldCharges, 3)
        let reopened = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(game))
        XCTAssertTrue(reopened.isValidSnapshot)
        reopened.player.invulnerability = 0
        reopened.hurt(from: reopened.player.position)
        XCTAssertEqual(reopened.shieldCharges, 2)
        XCTAssertEqual(reopened.player.health, reopened.player.maxHealth)
        game.enter(RoomGenerator.make(seed: game.seed, number: 8), continuingPair: true)
        XCTAssertEqual(game.shieldCharges, 3)
        game.enter(RoomGenerator.make(seed: game.seed, number: 9))
        XCTAssertEqual(game.shieldCharges, 2)
    }

    func testBenchReadsTheEquippedKitAndUnspentSparks() {
        let game = GameWorld(seed: 20, character: .fern)
        XCTAssertEqual(game.previewFitting(.silkSpring).before, "1")
        XCTAssertEqual(game.previewFitting(.silkSpring).after, "2")
        game.upgrades[.thornCrown] = 1
        XCTAssertEqual(game.previewFitting(.quickmatch).after, "5")
        XCTAssertEqual(game.previewFitting(.quickmatch).duration, "Next room only")
        game.stats.coins = 15
        game.draft()
        XCTAssertTrue(game.redrawParts())
        XCTAssertEqual(game.previewFitting(.bounty).before, "10")
        XCTAssertEqual(game.previewFitting(.bounty).after, "22")
    }

    func testRedrawChargesOnceAndRestoresTheSameOffers() throws {
        let world = GameWorld(seed: 54)
        world.draft()
        let original = Set(world.choices)
        world.stats.coins = 4
        XCTAssertFalse(world.redrawParts())
        world.stats.coins = 19
        let saved = try JSONEncoder().encode(world)
        let replay = try JSONDecoder().decode(GameWorld.self, from: saved)
        XCTAssertTrue(world.redrawParts())
        XCTAssertTrue(replay.redrawParts())
        XCTAssertEqual(world.choices, replay.choices)
        XCTAssertTrue(original.isDisjoint(with: world.choices))
        XCTAssertEqual(world.availablePollen, 14)
        XCTAssertEqual(world.stats.coins, 19)
        let resumed = try JSONDecoder().decode(GameWorld.self, from: JSONEncoder().encode(world))
        XCTAssertTrue(resumed.isValidSnapshot)
        XCTAssertEqual(resumed.choices, world.choices)
        XCTAssertTrue(resumed.didRedraw)
        XCTAssertFalse(resumed.redrawParts())
        resumed.choose(resumed.choices[0])
        XCTAssertFalse(resumed.canRedraw)
        resumed.draft()
        XCTAssertTrue(resumed.redrawParts())
        XCTAssertEqual(resumed.availablePollen, 9)
    }

    func testRedrawUsesEveryRemainingAlternativeAndNeverSellsAnIdenticalBench() {
        let world = GameWorld(seed: 3)
        world.stats.coins = 20
        for part in UpgradeID.allCases where !part.consumable { world.upgrades[part] = part.maxRank }
        world.draft()
        XCTAssertFalse(world.canRedraw)
        XCTAssertFalse(world.redrawParts())
        XCTAssertEqual(world.availablePollen, 20)
        world.upgrades[.silkSpring] = nil
        world.upgrades[.blastSole] = nil
        // A pre-existing saved offer is still selectable after eligibility changes.
        XCTAssertTrue(world.redrawParts())
        XCTAssertEqual(Set(world.choices).count, 3)
        XCTAssertTrue(world.choices.contains(.silkSpring))
        XCTAssertTrue(world.choices.contains(.blastSole))
    }
}
