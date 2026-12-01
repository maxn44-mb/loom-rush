import XCTest
import RushCore
import RushSave

final class DisplayPreferencesTests: XCTestCase {
    func testDisplayPreferencesRoundTripThroughVaultAndDefaultForOlderSettings() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let vault = CabinetVault(directory: directory)
        var journal = vault.load()
        XCTAssertEqual(journal.settings.livingDepth, .subtle)
        XCTAssertEqual(journal.settings.frameRate, .automatic)
        journal.settings.livingDepth = .off
        journal.settings.frameRate = .sixty
        try vault.save(journal)
        XCTAssertEqual(CabinetVault(directory: directory).load(), journal)
        let old = #"{"music":false,"effects":true,"haptics":false,"reducedMotion":true,"reducedFlashes":true,"screenShake":false,"controlSize":1.2,"controlLift":10,"controlInset":2,"opacity":0.55}"#
        let migrated = try JSONDecoder().decode(CabinetSettings.self, from: Data(old.utf8))
        XCTAssertEqual(migrated.livingDepth, .subtle)
        XCTAssertEqual(migrated.frameRate, .automatic)
        XCTAssertTrue(migrated.reducedMotion)
        XCTAssertEqual(migrated.opacity, 0.55)
        var object = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(old.utf8)) as? [String: Any])
        for (saved, expected) in [("standard", LivingDepthIntensity.subtle), ("enhanced", .subtle), ("off", .off), ("active", .active)] {
            object["depthPreference"] = saved
            let data = try JSONSerialization.data(withJSONObject: object)
            XCTAssertEqual(try JSONDecoder().decode(CabinetSettings.self, from: data).livingDepth, expected, saved)
        }
    }
}
