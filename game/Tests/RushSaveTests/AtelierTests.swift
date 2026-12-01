import XCTest
import RushCore
import RushSave

final class AtelierTests: XCTestCase {
    private func temporaryVault() throws -> CabinetVault {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        return CabinetVault(directory: folder)
    }

    func testReturnedPollenPaysForOnePurchaseAndAFreeRefitAfterRelaunch() throws {
        let vault = try temporaryVault()
        var profile = vault.load()
        XCTAssertFalse(profile.purchase(.tarnSilk))
        XCTAssertFalse(profile.equip(.foxglove, worn: true))
        let id = UUID()
        profile.activeID = id
        let result = ShiftResult(id: id, date: Date(), pilot: "wick", room: 3, kills: 4,
                                 pollen: 19, bells: 0, duration: 80, daily: nil, bankedPollen: 11)
        profile.finish(result)
        profile.finish(result)
        XCTAssertEqual(profile.pollenBalance, 11)
        XCTAssertEqual(profile.totalPollen, 19)
        XCTAssertTrue(profile.purchase(.tarnSilk))
        XCTAssertFalse(profile.purchase(.tarnSilk))
        XCTAssertTrue(profile.purchase(.honeyStitch))
        XCTAssertFalse(profile.purchase(.dewJar))
        XCTAssertEqual(profile.dress[.scarf], .tarnSilk)
        XCTAssertEqual(profile.pollenBalance, 1)
        try vault.save(profile)
        let next = CabinetVault(directory: vault.directory)
        var reopened = next.load()
        XCTAssertEqual(reopened.dress[.trail], .honeyStitch)
        XCTAssertTrue(reopened.equip(.tarnSilk, worn: false))
        XCTAssertNil(reopened.dress[.scarf])
        XCTAssertTrue(reopened.owns(.tarnSilk))
        XCTAssertTrue(reopened.equip(.tarnSilk, worn: true))
        XCTAssertEqual(reopened.pollenBalance, 1)
        XCTAssertEqual(reopened.castleRestoration, profile.castleRestoration)
    }

    func testDockedDailyCheckpointAndPurchaseOutliveQueuedAndStaleWriters() throws {
        let vault = try temporaryVault()
        var profile = vault.load()
        let prior = UUID()
        profile.activeID = prior
        profile.finish(ShiftResult(id: prior, date: Date(), pilot: "wick", room: 3, kills: 4,
                                   pollen: 20, bells: 0, duration: 65, daily: nil))

        let run = UUID(), daily = "2026-11-30"
        let world = GameWorld(seed: DailyShift.seed(for: daily), character: .wick)
        world.advance(seconds: 1 / 60, input: GameInput(move: 1))
        let checkpoint = try JSONEncoder().encode(world)
        profile.activeID = run
        profile.activeDaily = daily
        profile.checkpoint = checkpoint
        try vault.save(profile)
        let otherWindow = CabinetVault(directory: vault.directory)
        var stale = otherWindow.load()

        // A gameplay autosave submitted before docking must finish before the sale.
        vault.scheduleSave(profile) { error in XCTAssertNil(error) }
        XCTAssertTrue(profile.purchase(.tarnSilk))
        try vault.save(profile)
        XCTAssertTrue(stale.purchase(.foxglove))
        XCTAssertThrowsError(try otherWindow.save(stale))
        let recoveredVault = CabinetVault(directory: vault.directory)
        let docked = recoveredVault.load()
        XCTAssertEqual(docked.activeID, run)
        XCTAssertEqual(docked.activeDaily, daily)
        XCTAssertEqual(docked.checkpoint, checkpoint)
        XCTAssertTrue(docked.owns(.tarnSilk))
        XCTAssertFalse(docked.owns(.foxglove))
        XCTAssertEqual(docked.pollenBalance, 17)

        let receipt = ShiftResult(id: run, date: Date(), pilot: "wick", room: 2, kills: 2,
                                  pollen: 7, bells: 0, duration: 36, daily: daily, bankedPollen: 7)
        _ = try recoveredVault.record(receipt, in: docked)
        let finished = try recoveredVault.record(receipt, in: docked)
        XCTAssertTrue(finished.owns(.tarnSilk))
        XCTAssertEqual(finished.pollenBalance, 24)
        XCTAssertEqual(finished.dailyBest[daily], 2)
        XCTAssertNil(finished.activeID)
    }

    func testLegacyWalletUsesHistoricEarningsOnceAndRemembersReplacedDecor() throws {
        let vault = try temporaryVault()
        let journal = vault.directory.appendingPathComponent("cabinet.json")
        try Data(#"{"version":1,"bestRoom":10,"totalRuns":4,"totalKills":42,"totalPollen":49}"#.utf8).write(to: journal)
        var profile = vault.load()
        XCTAssertEqual(profile.pollenBalance, 49)
        XCTAssertTrue(profile.purchase(.dewJar))
        XCTAssertTrue(profile.purchase(.moonStandard))
        XCTAssertFalse(profile.equip(.dewJar, worn: false))
        XCTAssertEqual(profile.dress[.nest], .moonStandard)
        XCTAssertTrue(profile.equip(.dewJar, worn: true))
        try vault.save(profile)
        let restored = CabinetVault(directory: vault.directory).load()
        XCTAssertEqual(restored.pollenBalance, 7)
        XCTAssertTrue(restored.owns(.moonStandard))
        XCTAssertEqual(restored.dress[.nest], .dewJar)
        XCTAssertEqual(restored.totalPollen, 49)
    }
}
