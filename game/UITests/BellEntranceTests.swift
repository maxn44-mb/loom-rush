import XCTest

final class BellEntranceTests: XCTestCase {
    func testBossEntrancePausesAndResumesNaturallyInCombat() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-room", "6", "-bell-entrance", "-hold-bell-entrance"]
        app.launch()
        let skip = app.buttons["bell.skip"]
        let pause = app.buttons["game.pause"]
        let rush = app.buttons["rush.control.rush"]
        XCTAssertTrue(app.descendants(matching: .any)["room.arrival"].firstMatch.waitForExistence(timeout: 12))
        XCTAssertFalse(skip.exists)
        XCTAssertFalse(rush.exists)
        pause.tap()
        app.buttons["pause.dock"].tap()
        XCTAssertTrue(app.buttons["menu.begin"].waitForExistence(timeout: 8))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        app.buttons["menu.begin"].tap()
        XCTAssertFalse(skip.exists)
        XCTAssertTrue(rush.waitForExistence(timeout: 8))
        pause.tap()
        app.buttons["pause.dock"].tap()
        app.buttons["menu.begin"].tap()
        XCTAssertTrue(rush.waitForExistence(timeout: 8))
        XCTAssertFalse(skip.exists)
    }

    func testLethalBellStrikeReturnsHomeWithoutUnlockingTheCastle() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-room", "6", "-last-bell"]
        app.launch()
        XCTAssertTrue(app.buttons["menu.begin"].waitForExistence(timeout: 18))
        app.buttons["menu.begin"].tap()
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 1")
        XCTAssertFalse(app.buttons["bell.skip"].exists)
    }
}
