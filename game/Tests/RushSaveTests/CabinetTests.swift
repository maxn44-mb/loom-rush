import XCTest
@testable import RushSave
import RushCore

final class CabinetTests: XCTestCase {
    var directory: URL!
    override func setUp() {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }
    override func tearDown() { try? FileManager.default.removeItem(at: directory) }

    func testInterruptedRunRoundTripAndIdempotentFinalization() throws {
        let vault = CabinetVault(directory: directory)
        var p = vault.load()
        let id = UUID()
        p.activeID = id; p.checkpoint = Data([1, 3, 7]); p.activeDaily = "2026-11-29"
        try vault.save(p)
        XCTAssertEqual(vault.load(), p)
        let r = ShiftResult(id: id, date: Date(), pilot: "wick", room: 5, kills: 18, pollen: 12, bells: 1, duration: 90, daily: p.activeDaily)
        p.finish(r); p.finish(r)
        XCTAssertEqual(p.totalRuns, 1); XCTAssertEqual(p.totalKills, 18)
        XCTAssertEqual(p.dailyBest[r.daily!], 5); XCTAssertTrue(p.isUnlocked("cinder")); XCTAssertTrue(p.isUnlocked("fern"))
        XCTAssertNil(p.checkpoint)
        try vault.save(p)
        XCTAssertEqual(vault.load(), p)
    }

    func testCorruptPrimaryUsesReadableBackup() throws {
        let vault = CabinetVault(directory: directory)
        var p = CabinetProfile()
        p.discovered = ["glasswing"]
        try vault.save(p)
        try Data([0, 1]).write(to: directory.appendingPathComponent("cabinet.json"))
        XCTAssertEqual(vault.load(), p)
        XCTAssertEqual(vault.state, .recovered)
        try vault.save(p)
        XCTAssertEqual(vault.load(), p)
    }

    func testUnknownVersionAndUnrecoverableFilesArePreserved() throws {
        let vault = CabinetVault(directory: directory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("cabinet.json")
        for data in [Data(#"{"version":8}"#.utf8), Data([0, 1, 2])] {
            try data.write(to: url); _ = vault.load()
            XCTAssertThrowsError(try vault.save(CabinetProfile()))
            XCTAssertEqual(try Data(contentsOf: url), data)
        }
    }

    func testLegacyMigrationAndUTCSeed() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(#"{"version":1,"bestRoom":4,"totalRuns":12,"totalKills":20,"totalPollen":42}"#.utf8)
            .write(to: directory.appendingPathComponent("cabinet.json"))
        let vault = CabinetVault(directory: directory)
        let p = vault.load()
        XCTAssertTrue(p.introductionCompleted)
        XCTAssertTrue(p.castleRestoration.opens(.sanctuary))
        XCTAssertEqual(p.bestRoom, 4); XCTAssertEqual(p.totalPollen, 42)
        try vault.save(p); XCTAssertEqual(vault.load(), p)
        XCTAssertEqual(DailyShift.key(for: Date(timeIntervalSince1970: 86399)), "1970-01-01")
        XCTAssertNotEqual(DailyShift.seed(for: "1970-01-01"), DailyShift.seed(for: "1970-01-02"))
    }

    func testFirstViewingResumesAndCompletionSurvivesReplayAndRelaunch() throws {
        let vault = CabinetVault(directory: directory)
        var first = vault.load()
        XCTAssertFalse(first.introductionCompleted)
        XCTAssertEqual(first.introductionSeconds, 0)
        first.rememberIntroduction(seconds: 12.75)
        first.rememberIntroduction(seconds: 5)
        first.rememberIntroduction(seconds: .nan)
        try vault.save(first)

        let nextLaunch = CabinetVault(directory: directory)
        var resumed = nextLaunch.load()
        XCTAssertFalse(resumed.introductionCompleted)
        XCTAssertEqual(resumed.introductionSeconds, 12.75)
        resumed.completeIntroduction()
        resumed.rememberIntroduction(seconds: 6)
        try nextLaunch.save(resumed)
        let home = CabinetVault(directory: directory).load()
        XCTAssertTrue(home.introductionCompleted)
        XCTAssertEqual(home.castleRestoration, first.castleRestoration)
        XCTAssertNil(home.activeID)
        XCTAssertEqual(home.tutorialStep, 0)
    }

    func testCastleRewardsReflectPermanentJournalAfterRestartAndRetry() throws {
        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        let cold = profile.castleRestoration
        XCTAssertTrue(cold.milestones.isEmpty)
        let id = UUID()
        profile.activeID = id
        profile.discovered.insert("silkSpring")
        let result = ShiftResult(id: id, date: Date(), pilot: "wick", room: 3, kills: 4,
                                 pollen: 16, bells: 0, duration: 10, daily: nil)
        profile.finish(result)
        profile.finish(result)
        let warm = profile.castleRestoration
        XCTAssertEqual(warm.newMilestones(since: cold), [.firstFlame, .seedling, .readingLamp])
        XCTAssertTrue(warm.opens(.sanctuary))
        try vault.save(profile)
        let reopened = CabinetVault(directory: directory)
        var old = reopened.load()
        XCTAssertEqual(old.castleRestoration, warm)
        let nextID = UUID()
        old.activeID = nextID
        old.finish(ShiftResult(id: nextID, date: Date(), pilot: "wick", room: 9, kills: 20,
                               pollen: 25, bells: 1, duration: 35, daily: nil))
        XCTAssertEqual(old.castleRestoration.newMilestones(since: warm), [.bellflower, .starWindow])
        let originalRewards: Set<CastleMilestone> = [.firstFlame, .seedling, .readingLamp, .bellflower, .starWindow]
        XCTAssertEqual(old.castleRestoration.milestones, originalRewards)
        old.discovered = Set(UpgradeID.allCases.prefix(4).map(\.rawValue))
        XCTAssertTrue(old.castleRestoration.contains(.velvetGarden))
        XCTAssertFalse(old.castleRestoration.contains(.lanternCrown))
        old.discovered = Set(UpgradeID.allCases.prefix(8).map(\.rawValue))
        XCTAssertTrue(old.castleRestoration.contains(.lanternCrown))
        XCTAssertFalse(old.castleRestoration.contains(.wovenBower))
        let journey = UUID()
        old.activeID = journey
        old.finish(ShiftResult(id: journey, date: Date(), pilot: "wick", room: 11, kills: 20,
                               pollen: 18, bells: 2, duration: 75, daily: nil))
        try reopened.save(old)
        XCTAssertEqual(CabinetVault(directory: directory).load().castleRestoration.milestones, Set(CastleMilestone.allCases))
    }

    func testSaveRechecksPrimaryAndBackupForNewerVersion() throws {
        let vault = CabinetVault(directory: directory)
        let p = vault.load()
        try vault.save(p)
        let primary = directory.appendingPathComponent("cabinet.json")
        let backup = directory.appendingPathComponent("cabinet.backup.json")
        let old = try Data(contentsOf: primary)
        let future = Data(#"{"version":42}"#.utf8)
        for url in [backup, primary] {
            try old.write(to: primary)
            try old.write(to: backup)
            XCTAssertEqual(vault.load(), p)
            try future.write(to: url)
            XCTAssertThrowsError(try vault.save(p))
            XCTAssertEqual(vault.state, .newerVersion)
            XCTAssertEqual(try Data(contentsOf: url), future)
            XCTAssertEqual(try Data(contentsOf: url == primary ? backup : primary), old)
        }
    }

    func testFreshInstanceCannotMaskUnknownOrUnreadableData() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent("cabinet.backup.json")
        for existing in [Data([1, 2, 3]), Data(#"{"version":77}"#.utf8)] {
            try existing.write(to: url)
            let vault = CabinetVault(directory: directory)
            XCTAssertThrowsError(try vault.save(CabinetProfile()))
            XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appendingPathComponent("cabinet.json").path))
            XCTAssertEqual(try Data(contentsOf: url), existing)
        }
    }

    func testNewerConcurrentRecordCannotBeReplacedByStaleWindow() throws {
        let first = CabinetVault(directory: directory)
        let second = CabinetVault(directory: directory)
        let old = first.load()
        var current = second.load()
        current.discovered.insert("arcSpool")
        try second.save(current)
        XCTAssertThrowsError(try first.save(old))
        XCTAssertEqual(first.load(), current)
    }

    func testDamagedPrimaryCannotRollBackRewardsEarnedInAnotherWindow() throws {
        let writer = CabinetVault(directory: directory)
        let oldWindow = CabinetVault(directory: directory)
        var current = writer.load()
        try writer.save(current)
        let old = oldWindow.load()
        let id = UUID()
        current.activeID = id
        current.finish(ShiftResult(id: id, date: Date(), pilot: "wick", room: 3, kills: 4,
                                   pollen: 8, bells: 0, duration: 16, daily: nil))
        current.completeIntroduction()
        try writer.save(current)
        current.settings.haptics = false
        try writer.save(current)
        try Data([0]).write(to: directory.appendingPathComponent("cabinet.json"))

        XCTAssertThrowsError(try oldWindow.save(old))
        let recovered = oldWindow.load()
        XCTAssertEqual(oldWindow.state, .recovered)
        XCTAssertTrue(recovered.introductionCompleted)
        XCTAssertEqual(recovered.castleRestoration.milestones, [.firstFlame, .seedling])
        try oldWindow.save(recovered)
        XCTAssertEqual(CabinetVault(directory: directory).load(), recovered)
    }

    func testKnownJournalCanCheckpointAfterTemporaryReadAccessReturns() throws {
        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        let id = UUID()
        profile.activeID = id
        profile.checkpoint = try JSONEncoder().encode(GameWorld(seed: 193))
        try vault.save(profile)
        let previous = profile
        let other = CabinetVault(directory: directory)
        let earlier = other.load()
        let backup = directory.appendingPathComponent("cabinet.backup.json")
        let manager = FileManager.default
        let permissions = try XCTUnwrap(manager.attributesOfItem(atPath: backup.path)[.posixPermissions] as? NSNumber)
        try manager.setAttributes([.posixPermissions: 0], ofItemAtPath: backup.path)
        defer { try? manager.setAttributes([.posixPermissions: permissions], ofItemAtPath: backup.path) }
        guard !manager.isReadableFile(atPath: backup.path) else {
            throw XCTSkip("This account can read a file with permissions 000")
        }

        profile.tutorialStep = 3
        let blocked = expectation(description: "The unavailable generation blocks the queued checkpoint")
        vault.scheduleSave(profile) { error in
            XCTAssertNotNil(error)
            blocked.fulfill()
        }
        wait(for: [blocked], timeout: 5)
        XCTAssertEqual(vault.state, .waitingForAccess)
        XCTAssertThrowsError(try other.save(earlier))
        let cold = CabinetVault(directory: directory)
        _ = cold.load()
        XCTAssertEqual(cold.state, .unreadable)

        try manager.setAttributes([.posixPermissions: permissions], ofItemAtPath: backup.path)
        XCTAssertThrowsError(try cold.save(CabinetProfile()))
        XCTAssertEqual(CabinetVault(directory: directory).load(), previous)
        try vault.save(profile)
        XCTAssertEqual(vault.state, .ready)
        XCTAssertThrowsError(try other.save(earlier))
        XCTAssertEqual(CabinetVault(directory: directory).load(), profile)
    }

    func testSynchronousSaveFollowsEnqueuedWrites() throws {
        let writer = CabinetVault(directory: directory)
        var record = writer.load()
        let writes = expectation(description: "background writes acknowledged")
        writes.expectedFulfillmentCount = 8
        for step in 0..<8 {
            record.tutorialStep = step
            writer.scheduleSave(record) { error in
                XCTAssertNil(error)
                writes.fulfill()
            }
        }
        record.tutorialStep = 11
        try writer.save(record)
        wait(for: [writes], timeout: 5)
        XCTAssertEqual(CabinetVault(directory: directory).load(), record)
    }

    func testLegacyCounterLimitsSurviveFinalization() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let source = "{\"version\":1,\"bestRoom\":-1,\"totalRuns\":\(Int.max),\"totalKills\":\(Int.max),\"totalPollen\":-3}"
        try Data(source.utf8).write(to: directory.appendingPathComponent("cabinet.json"))
        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        XCTAssertEqual(profile.totalPollen, 0)
        let id = UUID()
        profile.activeID = id
        profile.finish(ShiftResult(id: id, date: Date(), pilot: "wick", room: 1, kills: 3,
                                   pollen: 2, bells: 0, duration: 5, daily: nil))
        XCTAssertEqual(profile.totalRuns, Int.max)
        XCTAssertEqual(profile.totalKills, Int.max)
        XCTAssertEqual(profile.totalPollen, 2)
        try vault.save(profile)
        XCTAssertEqual(vault.load(), profile)
    }
}
