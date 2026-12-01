import XCTest
import RushCore
import RushSave

final class ArtStyleTests: XCTestCase {
    func testNewAndLegacyJournalsUseInkAndExplicitChoicesSurvive() throws {
        let encoder = JSONEncoder()
        let defaults = try encoder.encode(CabinetSettings())
        var record = try XCTUnwrap(JSONSerialization.jsonObject(with: defaults) as? [String: Any])
        XCTAssertNil(record["visualPreference"])
        let decoder = JSONDecoder()
        XCTAssertEqual(try decoder.decode(CabinetSettings.self, from: defaults).visualStyle, .inkAndCel)
        for style in VisualStyle.allCases {
            var settings = CabinetSettings()
            settings.visualStyle = style
            XCTAssertEqual(try decoder.decode(CabinetSettings.self, from: encoder.encode(settings)).visualStyle, style)
            XCTAssertTrue(settings.paperFinish)
            XCTAssertTrue(settings.chamberScore)
        }
        record["visualPreference"] = "future-edition"
        XCTAssertEqual(try decoder.decode(CabinetSettings.self, from: JSONSerialization.data(withJSONObject: record)).visualStyle, .classic)
    }

    func testChangingEditionPreservesDockedDailyWardrobeAndReceipts() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = CabinetVault(directory: directory)
        var journal = vault.load()
        journal.activeID = UUID()
        journal.finish(ShiftResult(id: try XCTUnwrap(journal.activeID), date: Date(), pilot: "wick",
                                   room: 8, kills: 12, pollen: 35, bells: 1, duration: 182, daily: nil))
        XCTAssertTrue(journal.purchase(.tarnSilk))
        journal.completeIntroduction()
        journal.bookmarkLesson(.complete)
        journal.activeID = UUID()
        journal.activeDaily = "2026-11-30"
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let world = GameWorld(seed: 95)
        world.advance(seconds: 1 / 60, input: GameInput(move: 1))
        journal.checkpoint = try encoder.encode(world)
        let original = journal
        for style in [VisualStyle.inkAndCel, .classic] {
            journal.settings.visualStyle = style
            journal.settings.chamberScore = false
            journal.settings.paperFinish = false
            try vault.save(journal)
            var reopened = vault.load()
            XCTAssertEqual(reopened.settings, journal.settings)
            reopened.settings = original.settings
            XCTAssertEqual(reopened, original)
            let resumed = try JSONDecoder().decode(GameWorld.self, from: XCTUnwrap(reopened.checkpoint))
            let control = try JSONDecoder().decode(GameWorld.self, from: XCTUnwrap(original.checkpoint))
            for frame in 0..<120 {
                let input = GameInput(move: frame < 60 ? 1 : -1, jumpHeld: frame < 30,
                                      jumpPressed: frame == 5, rushPressed: frame == 70)
                resumed.advance(seconds: 1 / 120, input: input)
                control.advance(seconds: 1 / 120, input: input)
            }
            XCTAssertEqual(try encoder.encode(resumed), try encoder.encode(control))
        }
    }
}
