import Foundation
import XCTest
import RushCore
import RushSave

final class HallLessonSaveTests: XCTestCase {
    func testRehearsalBookmarksAndCinematicAreIndependent() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: dir) }
        let vault = CabinetVault(directory: dir)
        var profile = vault.load()
        XCTAssertEqual(profile.hallLesson, .hearth)
        profile.completeIntroduction()
        profile.bookmarkLesson(.pollen)
        try vault.save(profile)
        var reopened = CabinetVault(directory: dir).load()
        XCTAssertTrue(reopened.introductionCompleted)
        XCTAssertEqual(reopened.hallLesson, .pollen)
        let id = UUID()
        reopened.activeID = id
        reopened.checkpoint = Data([1, 2, 3])
        reopened.bookmarkLesson(.threshold, fitting: .silkSpring)
        let receipt = try JSONEncoder().encode(reopened)
        XCTAssertEqual(try JSONDecoder().decode(CabinetProfile.self, from: receipt).trialFitting, .silkSpring)
        reopened.bookmarkLesson(.complete)
        XCTAssertNil(reopened.trialFitting)
        reopened.bookmarkLesson(.hearth)
        XCTAssertTrue(reopened.introductionCompleted)
        XCTAssertEqual(reopened.activeID, id)
        XCTAssertEqual(reopened.checkpoint, Data([1, 2, 3]))
        XCTAssertEqual(reopened.totalPollen, 0)
    }

    func testMissingBookmarkOffersLessonOnlyToInexperiencedJournals() throws {
        var fresh = CabinetProfile()
        fresh.completeIntroduction()
        var legacy = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(fresh)) as? [String: Any])
        legacy.removeValue(forKey: "lessonBookmark")
        func migrated() throws -> CabinetProfile {
            try JSONDecoder().decode(CabinetProfile.self, from: JSONSerialization.data(withJSONObject: legacy))
        }
        XCTAssertEqual(try migrated().hallLesson, .hearth)
        legacy["totalRuns"] = 1
        XCTAssertEqual(try migrated().hallLesson, .complete)
        legacy["totalRuns"] = 0
        legacy["activeID"] = UUID().uuidString
        XCTAssertEqual(try migrated().hallLesson, .complete)
    }
}
