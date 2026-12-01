import XCTest
import RushCore
import RushSave

final class FireflyJournalTests: XCTestCase {
    #if DEBUG
    func testLastFireflyVisitKeepsItsOwnRoundAndCanPractiseEarlierWorlds() throws {
        var player = CabinetProfile()
        let originalRun = UUID()
        player.activeID = originalRun
        player.checkpoint = Data([14])
        for room in 1...80 { player.sendFirefly(run: originalRun, roomsCleared: room, chapter: .royal) }
        player.settleFireflies(through: 77)
        for chapter in JourneyWorld.allCases {
            var visit = player.oneFireflyShort(in: chapter)
            let window = visit.fireflies.landing(in: chapter)
            XCTAssertEqual(window.delivered, 35)
            XCTAssertEqual(window.total, 35)
            XCTAssertEqual(visit.homeWorld, chapter)
            XCTAssertFalse(visit.hasWorldPassage)
            XCTAssertNil(visit.checkpoint)
            let run = try XCTUnwrap(visit.activeID)
            XCTAssertNotEqual(run, originalRun)
            XCTAssertTrue(visit.sendFirefly(run: run, roomsCleared: 1, chapter: chapter))
            XCTAssertTrue(visit.hasWorldPassage)
            visit.settleFireflies(through: visit.shrineThreshold)
            XCTAssertEqual(visit.homeWorld, JourneyWorld.at(room: min(JourneyWorld.finalRoom, chapter.rooms.upperBound + 1)))
        }
        XCTAssertEqual(player.activeID, originalRun)
        XCTAssertEqual(player.checkpoint, Data([14]))
        XCTAssertEqual(player.fireflies.total, 80)
        XCTAssertEqual(player.fireflies.delivered, 77)
    }

    #endif
    func testThreeDeliveredShrinesAdvanceOneWorldAndResetItsWells() throws {
        let id = UUID()
        var profile = CabinetProfile()
        profile.activeID = id
        for (index, chapter) in JourneyWorld.allCases.enumerated() {
            let previous = FireflyWindow.lightsPerWorld * index
            for light in 1...FireflyWindow.lightsPerWorld {
                XCTAssertTrue(profile.sendFirefly(run: id, roomsCleared: previous + light, chapter: chapter))
                if light < FireflyWindow.lightsPerWorld {
                    profile.settleFireflies(through: previous + light)
                    XCTAssertFalse(profile.hasWorldPassage)
                }
            }
            XCTAssertEqual(profile.homeWorld, chapter)
            XCTAssertTrue(profile.hasWorldPassage)
            XCTAssertEqual(profile.fireflies.landing(in: chapter).rings, 3)
            let bytes = try JSONEncoder().encode(profile)
            profile = try JSONDecoder().decode(CabinetProfile.self, from: bytes)
            XCTAssertTrue(profile.hasWorldPassage)
            profile.settleFireflies(through: profile.shrineThreshold)
            XCTAssertFalse(profile.hasWorldPassage)
            if index < JourneyWorld.allCases.count - 1 {
                XCTAssertEqual(profile.homeWorld, JourneyWorld.allCases[index + 1])
                XCTAssertEqual(profile.fireflies.landing(in: profile.homeWorld).total, 0)
            }
        }
        XCTAssertEqual(profile.homeWorld, .dungeons)
        XCTAssertTrue(profile.hasCompletedWorldPath)
    }

    func testWorldLightsKeepTheirOriginAcrossRedeliveryRotationAndReload() throws {
        let run = UUID()
        var profile = CabinetProfile()
        profile.activeID = run
        XCTAssertTrue(profile.sendFirefly(run: run, roomsCleared: 1))
        XCTAssertTrue(profile.sendFirefly(run: run, roomsCleared: 2, chapter: .royal))
        XCTAssertFalse(profile.sendFirefly(run: run, roomsCleared: 2, chapter: .dungeons))
        let source = try JSONEncoder().encode(profile)
        profile = try JSONDecoder().decode(CabinetProfile.self, from: source)
        XCTAssertEqual(profile.fireflies.origin(of: 1), .works)
        XCTAssertEqual(profile.fireflies.origin(of: 2), .royal)
        XCTAssertEqual(profile.fireflies.lights(in: .royal), 1)
        XCTAssertEqual(profile.fireflies.lights(in: .dungeons), 0)
        for i in 3...40 {
            XCTAssertTrue(profile.sendFirefly(run: run, roomsCleared: i, chapter: .clouds))
        }
        profile.settleFireflies(through: 40)
        XCTAssertEqual(profile.fireflies.rings, 3)
        XCTAssertEqual(profile.fireflies.delivered, 40)
        XCTAssertEqual(profile.fireflies.lights(in: .works), 1)
        XCTAssertEqual(profile.fireflies.lights(in: .clouds), 38)
        XCTAssertEqual(profile.fireflies.latestWorld, .clouds)
        XCTAssertEqual(profile.fireflies.origin(of: 17), .clouds)
    }

    func testOldUnattributedLightsKeepTheirWorksWindowAndShrines() throws {
        let profile = CabinetProfile()
        let bytes = try JSONEncoder().encode(profile)
        var contents = try XCTUnwrap(JSONSerialization.jsonObject(with: bytes) as? [String: Any])
        contents["fireflyJournal"] = ["total": 26, "delivered": 24, "lastClear": 4]
        let reloaded = try JSONDecoder().decode(CabinetProfile.self,
            from: JSONSerialization.data(withJSONObject: contents))
        XCTAssertEqual(reloaded.fireflies.rings, 2)
        XCTAssertEqual(reloaded.fireflies.lights(in: .works), 26)
        XCTAssertEqual(reloaded.fireflies.lights(in: .royal), 0)
        XCTAssertEqual(reloaded.fireflies.origin(of: 25), .works)
    }

    func testRingDedicationsLandInOrderAndSettledRingsDoNotReplay() {
        let one = ShrineHomecoming(FireflyWindow(total: 12, delivered: 11))
        XCTAssertEqual(one.transfers.map(\.shrine), [0])
        XCTAssertGreaterThan(one.transfers[0].start, one.landingTime(0))
        XCTAssertGreaterThan(one.duration, one.transfers[0].end)
        let three = ShrineHomecoming(FireflyWindow(total: 36, delivered: 4))
        XCTAssertEqual(three.transfers.map(\.shrine), [0, 1, 2])
        XCTAssertGreaterThan(three.transfers[1].start, three.transfers[0].end)
        let fourth = ShrineHomecoming(FireflyWindow(total: 48, delivered: 47))
        XCTAssertEqual(fourth.transfers.map(\.shrine), [0])
        XCTAssertEqual(ShrineHomecoming(FireflyWindow(total: 48, delivered: 48)).duration, 0)
    }

    func testClearsAcrossRunsSurviveDockingAndSettlementExactlyOnce() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        var vault = CabinetVault(directory: directory)
        var journal = vault.load()
        let a = UUID(), b = UUID()
        journal.activeID = a
        for clear in 1...11 {
            XCTAssertTrue(journal.sendFirefly(run: a, roomsCleared: clear))
            XCTAssertFalse(journal.sendFirefly(run: a, roomsCleared: clear))
        }
        journal.settleFireflies(through: 10)
        try vault.save(journal)
        vault = CabinetVault(directory: directory)
        journal = vault.load()
        XCTAssertEqual(journal.fireflies, FireflyWindow(total: 11, delivered: 10))
        XCTAssertFalse(journal.sendFirefly(run: a, roomsCleared: 9))
        XCTAssertTrue(journal.sendFirefly(run: a, roomsCleared: 12))
        XCTAssertTrue(journal.sentFireflyForCurrentClear(12))
        XCTAssertEqual(journal.fireflies.litLeaves, 0)
        XCTAssertEqual(journal.fireflies.rings, 1)
        let result = ShiftResult(id: a, date: Date(), pilot: "wick", room: 13, kills: 5,
                                 pollen: 4, bells: 1, duration: 60, daily: nil)
        journal = try vault.record(result, in: journal)
        journal = try vault.record(result, in: journal)
        XCTAssertFalse(journal.sendFirefly(run: a, roomsCleared: 13))
        journal.activeID = b
        XCTAssertFalse(journal.sentFireflyForCurrentClear(12))
        XCTAssertFalse(journal.sendFirefly(run: a, roomsCleared: 13))
        XCTAssertTrue(journal.sendFirefly(run: b, roomsCleared: 1))
        journal.settleFireflies(through: 500)
        journal.settleFireflies(through: 2)
        try vault.save(journal)
        XCTAssertEqual(CabinetVault(directory: directory).load().fireflies, FireflyWindow(total: 13, delivered: 13))
        XCTAssertEqual(journal.fireflies.litLeaves, 1)
    }

    func testLegacyRunStartsAtItsNextClearKeepingTheExistingCheckpoint() throws {
        let sample = try XCTUnwrap(Bundle.module.url(forResource: "build5-ongoing-relay", withExtension: "json",
                                                      subdirectory: "Fixtures"))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.copyItem(at: sample, to: directory.appendingPathComponent("cabinet.json"))
        let vault = CabinetVault(directory: directory)
        var journal = vault.load()
        let id = try XCTUnwrap(journal.activeID)
        XCTAssertEqual(journal.fireflies, FireflyWindow())
        XCTAssertFalse(journal.sentFireflyForCurrentClear(2))
        let oldCheckpoint = journal.checkpoint
        XCTAssertTrue(journal.sendFirefly(run: id, roomsCleared: 2))
        try vault.save(journal)
        let reopened = CabinetVault(directory: directory).load()
        XCTAssertEqual(reopened.fireflies, FireflyWindow(total: 1))
        XCTAssertEqual(reopened.checkpoint, oldCheckpoint)
        XCTAssertEqual(reopened.activeID, id)
    }
}
