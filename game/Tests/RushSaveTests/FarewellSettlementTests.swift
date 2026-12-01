import XCTest
@testable import RushSave

final class FarewellSettlementTests: XCTestCase {
    func testFinalGuardianStaysOnWorldPathAfterReceiptRollsOff() throws {
        var profile = CabinetProfile()
        for number in 0..<18 {
            let id = UUID()
            profile.activeID = id
            profile.finish(ShiftResult(id: id, date: Date(), pilot: "wick", room: number == 0 ? 30 : 1,
                                       kills: 0, pollen: 0, bells: 0, duration: 10, daily: nil,
                                       journeyCompleted: number == 0))
        }
        XCTAssertFalse(profile.recent.contains(where: \.journeyCompleted))
        let restored = try JSONDecoder().decode(CabinetProfile.self, from: JSONEncoder().encode(profile))
        XCTAssertTrue(restored.hasCompletedWorldPath)
    }

    func testVictoryReceiptSurvivesBankingAndOlderResultsHaveNoVictoryFlag() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        let id = UUID()
        profile.activeID = id
        try vault.save(profile)
        let won = ShiftResult(id: id, date: Date(), pilot: "wick", room: 30, kills: 132,
                              pollen: 119, bells: 5, duration: 712, daily: nil, bankedPollen: 95, journeyCompleted: true)
        let sealed = try vault.record(won, in: profile)
        XCTAssertTrue(try XCTUnwrap(sealed.recent.first).journeyCompleted)
        let reopened = CabinetVault(directory: directory).load()
        XCTAssertEqual(reopened.recent, [won])
        XCTAssertEqual(reopened.pollenBalance, 95)
        XCTAssertEqual(reopened.bells, 5)
        XCTAssertEqual(try vault.record(won, in: sealed).totalRuns, 1)

        var older = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(won)) as? [String: Any])
        older.removeValue(forKey: "completedJourney")
        let receipt = try JSONDecoder().decode(ShiftResult.self, from: JSONSerialization.data(withJSONObject: older))
        XCTAssertFalse(receipt.journeyCompleted)
    }

    func testRetryAfterUnreadableBackupAndCompetingSettlement() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let first = CabinetVault(directory: directory)
        var profile = first.load()
        let id = UUID()
        profile.activeID = id
        try first.save(profile)
        let second = CabinetVault(directory: directory)
        let concurrent = second.load()
        let result = ShiftResult(id: id, date: Date(), pilot: "wick", room: 2, kills: 1,
                                 pollen: 10, bells: 0, duration: 18, daily: nil)
        let backup = directory.appendingPathComponent("cabinet.backup.json")
        let previous = try Data(contentsOf: backup)
        try FileManager.default.removeItem(at: backup)
        try FileManager.default.createDirectory(at: backup, withIntermediateDirectories: false)
        XCTAssertThrowsError(try first.record(result, in: profile))
        try FileManager.default.removeItem(at: backup)
        try previous.write(to: backup)
        let saved = try first.record(result, in: profile)
        XCTAssertEqual(saved.pollenBalance, 10)
        XCTAssertEqual(try second.record(result, in: concurrent), saved)
        XCTAssertEqual(CabinetVault(directory: directory).load().totalRuns, 1)
    }

    func testReceiptBeforeSealRecoversTwiceAndNeverCreditsTwice() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        let id = UUID()
        profile.activeID = id
        profile.checkpoint = Data([1, 2])
        let result = ShiftResult(id: id, date: Date(), pilot: "wick", room: 4, kills: 5,
                                 pollen: 19, bells: 0, duration: 25.4, daily: nil, bankedPollen: 11)
        profile.pendingResult = result
        try vault.save(profile)
        for _ in 0..<2 {
            let afterKill = CabinetVault(directory: directory)
            let recovered = afterKill.load()
            XCTAssertEqual(recovered.totalPollen, 19)
            XCTAssertEqual(recovered.pollenBalance, 11)
            XCTAssertEqual(recovered.totalRuns, 1)
            XCTAssertEqual(recovered.recent, [result])
            XCTAssertNil(recovered.activeID)
            XCTAssertNil(recovered.checkpoint)
            XCTAssertEqual(try afterKill.record(result, in: recovered), recovered)
        }

        let sealed = try vault.record(result, in: profile)
        try vault.save(sealed)
        try Data([0]).write(to: directory.appendingPathComponent("cabinet.json"))
        let reopened = CabinetVault(directory: directory)
        XCTAssertEqual(reopened.load(), sealed)
        XCTAssertEqual(reopened.state, .recovered)
    }

    func testRecordingLeavesRecoverableFarewellInBothGenerations() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        let id = UUID()
        profile.activeID = id
        try vault.save(profile)
        let result = ShiftResult(id: id, date: Date(), pilot: "wick", room: 3, kills: 4,
                                 pollen: 7, bells: 0, duration: 14, daily: "2026-11-30")
        let sealed = try vault.record(result, in: profile)
        XCTAssertEqual(sealed.totalRuns, 1)
        XCTAssertEqual(sealed.pollenBalance, 7)
        XCTAssertTrue(sealed.isUnlocked("fern"))
        XCTAssertEqual(sealed.dailyBest["2026-11-30"], 3)
        var later = sealed
        later.activeID = UUID()
        try vault.save(later)
        XCTAssertEqual(try vault.record(result, in: profile), later)
        XCTAssertEqual(CabinetVault(directory: directory).load(), later)
    }
}
