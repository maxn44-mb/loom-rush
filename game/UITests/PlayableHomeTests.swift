import XCTest

final class PlayableHomeTests: XCTestCase {
    func testWalkThroughEntranceWithHeldThumbThenReturnToHome() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-seed", "0", "-inspect-viewport"]
        app.launch()
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 8))
        XCTAssertTrue(door.label.contains("Begin"))
        XCTAssertFalse(app.buttons["game.pause"].exists)
        let jump = app.buttons["rush.control.jump"]
        let move = app.buttons["rush.control.right"]
        // Use the high edge of each zone, well above the small visible glyph.
        jump.coordinate(withNormalizedOffset: .init(dx: 0.74, dy: 0.12)).tap()
        move.coordinate(withNormalizedOffset: .init(dx: 0.84, dy: 0.1)).press(forDuration: 2.2)
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 6), "Crossing the threshold should open the saved or next shift.")
        XCTAssertFalse(door.exists)
        let data = try XCTUnwrap((jump.value as? String)?.data(using: .utf8))
        let report = try XCTUnwrap(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let input = try XCTUnwrap(report["input"] as? [String: Any])
        XCTAssertEqual(input["fingers"] as? Int, 0)
        XCTAssertEqual(input["right"] as? Int, 0, "The walking finger must end at the threshold.")
        XCTAssertEqual(input["jumps"] as? Int, 0)
        XCTAssertEqual(input["rushes"] as? Int, 0)
        pause.tap()
        app.buttons["pause.dock"].tap()
        XCTAssertTrue(door.waitForExistence(timeout: 5))
        XCTAssertTrue(door.label.contains("Resume"))
        app.buttons["menu.journal"].tap()
        XCTAssertFalse(app.buttons["rush.control.jump"].exists)
        app.buttons["page.back"].tap()
        door.tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 5))
    }
}
