#if !DEBUG
import XCTest

final class ReleaseLabSmokeTests: XCTestCase {
    func testRetailHallStartsAndSavesAnOrdinaryRound() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        // Retail must ignore development launch arguments as well as omit the register.
        app.launchArguments = ["-qa", "-fresh", "-room", "30", "-lab-draft", "-depth-lab", "-frame-overlay"]
        app.launch()
        let intro = app.buttons["castle.skip"]
        if intro.waitForExistence(timeout: 8) { intro.tap() }
        let settings = app.buttons["menu.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 12))
        XCTAssertFalse(app.buttons["menu.testingLab"].exists)

        let lesson = app.buttons["lesson.skip"]
        if lesson.exists { lesson.tap() }
        XCTAssertFalse(app.buttons["menu.testingLab"].exists)
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 8))
        XCTAssertTrue(["Begin round", "Resume round"].contains(door.label))
        let beginsNewRound = door.label == "Begin round"
        addScreenshot("retail-hall", app)
        door.tap()
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        let room = app.staticTexts["hud.room"]
        let firstRoom = room.value as? String
        XCTAssertNotNil(firstRoom)
        if beginsNewRound {
            XCTAssertTrue(["Room 1", "Room 7", "Room 13", "Room 19", "Room 25"].contains(firstRoom ?? ""))
        }
        pause.tap()
        XCTAssertFalse(app.buttons["lab.return"].exists)
        let save = app.buttons["pause.dock"]
        XCTAssertTrue(save.isHittable)
        save.tap()
        XCTAssertTrue(door.waitForExistence(timeout: 8))
        XCTAssertEqual(door.label, "Resume round")
        door.tap()
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(room.value as? String, firstRoom)
    }

    private func addScreenshot(_ name: String, _ app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
#endif
