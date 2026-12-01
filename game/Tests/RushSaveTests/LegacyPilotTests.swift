import XCTest
import RushCore
import RushSave

final class LegacyPilotTests: XCTestCase {
    func testBuildFiveDuoRelayResumesWithoutReplayingTheArrivalOrPractice() throws {
        let sample = try XCTUnwrap(Bundle.module.url(forResource: "build5-ongoing-relay", withExtension: "json",
                                                     subdirectory: "Fixtures"))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.copyItem(at: sample, to: directory.appendingPathComponent("cabinet.json"))
        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        let runID = try XCTUnwrap(profile.activeID)
        let checkpoint = try XCTUnwrap(profile.checkpoint)
        let world = try JSONDecoder().decode(GameWorld.self, from: checkpoint)
        XCTAssertTrue(profile.introductionCompleted)
        XCTAssertEqual(profile.hallLesson, .complete)
        XCTAssertEqual(profile.totalRuns, 0)
        XCTAssertEqual(profile.pollenBalance, profile.totalPollen)
        XCTAssertTrue(world.isValidSnapshot)
        XCTAssertEqual(world.room.number, 2)
        XCTAssertEqual(world.room.objective, .relay)
        XCTAssertEqual(world.stats.kills, 1)

        let elapsed = world.stats.elapsed
        world.advance(seconds: 0.1, input: GameInput())
        XCTAssertGreaterThan(world.stats.elapsed, elapsed)
        profile.checkpoint = try JSONEncoder().encode(world)
        try vault.save(profile)
        let reopened = CabinetVault(directory: directory).load()
        XCTAssertEqual(reopened.activeID, runID)
        XCTAssertEqual(reopened, profile)
    }

    /// This is an unmodified QA journal written by shipping build 3, including
    /// an unlocked keeper, a prior shift, and a live world checkpoint.
    func testPreviousBuildOpensExistingRunAndKeepsHistoricKeeper() throws {
        let sample = try XCTUnwrap(Bundle.module.url(forResource: "build3-cabinet", withExtension: "json",
                                                     subdirectory: "Fixtures"))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.copyItem(at: sample, to: directory.appendingPathComponent("cabinet.json"))

        let vault = CabinetVault(directory: directory)
        var profile = vault.load()
        XCTAssertTrue(profile.introductionCompleted)
        XCTAssertEqual(profile.castleRestoration.milestones, [.firstFlame, .seedling])
        let runID = try XCTUnwrap(profile.activeID)
        XCTAssertEqual(profile.bestRoom, 6)
        XCTAssertTrue(profile.isUnlocked(Pilot.fern.rawValue))
        XCTAssertFalse(profile.settings.music)
        XCTAssertEqual(Pilot(rawValue: profile.selectedPilot)?.title, "Loom")
        let historic = try XCTUnwrap(profile.recent.first)
        XCTAssertEqual(Pilot(rawValue: historic.pilot)?.title, "Loom")

        let world = try JSONDecoder().decode(GameWorld.self, from: XCTUnwrap(profile.checkpoint))
        XCTAssertTrue(world.isValidSnapshot)
        XCTAssertEqual(world.character.title, "Loom")
        XCTAssertEqual(world.room.name, "Pendulum Yard")
        let elapsed = world.stats.elapsed
        world.advance(seconds: 0.05, input: GameInput())
        XCTAssertGreaterThan(world.stats.elapsed, elapsed)
        profile.checkpoint = try JSONEncoder().encode(world)
        try vault.save(profile)
        let reopened = CabinetVault(directory: directory).load()
        XCTAssertTrue(reopened.introductionCompleted)
        XCTAssertEqual(reopened.castleRestoration, profile.castleRestoration)
        XCTAssertEqual(reopened.activeID, runID)
        XCTAssertEqual(reopened.selectedPilot, profile.selectedPilot)
        XCTAssertEqual(reopened.recent.first, historic)
    }
}
