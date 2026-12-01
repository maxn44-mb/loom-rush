import XCTest

final class FieldGuideTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func capture(_ name: String) {
        for (index, screen) in XCUIScreen.screens.enumerated() {
            let image = XCTAttachment(screenshot: screen.screenshot())
            image.name = name + "-display-" + String(index + 1)
            image.lifetime = .keepAlways
            add(image)
        }
    }

    func testNewKeeperLessonAndLedgerReplayPreserveShift() {
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-opening-at", "29", "-seed", "0"]
        app.launch()
        let beginLesson = app.buttons["lesson.begin"]
        let prompt = app.staticTexts["lesson.prompt"]
        XCTAssertTrue(beginLesson.waitForExistence(timeout: 9))
        capture("lesson-triptych")
        beginLesson.tap()
        XCTAssertTrue(prompt.label.contains("rocker"))
        app.buttons["rush.control.right"].press(forDuration: 0.33)
        XCTAssertTrue(prompt.label.contains("Jump"))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        XCTAssertTrue(prompt.waitForExistence(timeout: 8))
        XCTAssertTrue(prompt.label.contains("Jump"))
        XCTAssertFalse(app.buttons["castle.skip"].exists)
        app.buttons["rush.control.jump"].tap()
        XCTAssertTrue(prompt.label.contains("Rush"))
        app.buttons["rush.control.rush"].tap()
        XCTAssertTrue(prompt.exists)
        capture("lesson-training")
        let chime = app.buttons["lesson.chime"]
        // Walk past the paper moth's perch. The pin never moves or hurts Loom.
        // The grains can fall on either side, so sweep the floor on the way back.
        for _ in 0..<3 where !chime.exists {
            app.buttons["rush.control.right"].press(forDuration: 1.25)
            if !chime.exists { app.buttons["rush.control.left"].press(forDuration: 1.25) }
        }
        XCTAssertTrue(chime.waitForExistence(timeout: 6))
        chime.tap()
        let spring = app.buttons["lesson.fit.silkSpring"]
        XCTAssertTrue(spring.waitForExistence(timeout: 6))
        capture("lesson-workbench")
        spring.tap()
        app.buttons["lesson.home"].tap()
        app.buttons["menu.begin"].tap()
        app.buttons["game.pause"].tap()
        app.buttons["pause.dock"].tap()
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.label.contains("Resume"))
        app.buttons["menu.journal"].tap()
        let replay = app.buttons["guide.replay"]
        let scroller = app.scrollViews.firstMatch
        if !replay.isHittable { scroller.swipeUp() }
        XCTAssertTrue(replay.isHittable)
        capture("field-guide")
        app.buttons["guide.next"].tap()
        app.buttons["guide.next"].tap()
        capture("field-guide-marks")
        app.buttons["guide.previous"].tap()
        app.buttons["guide.previous"].tap()
        if !replay.isHittable { scroller.swipeUp() }
        replay.tap()
        XCTAssertTrue(beginLesson.waitForExistence(timeout: 6))
        app.buttons["lesson.skip"].tap()
        app.terminate()
        app.launch()
        XCTAssertTrue(door.waitForExistence(timeout: 7))
        XCTAssertTrue(door.label.contains("Resume"))
        XCTAssertFalse(beginLesson.exists)
        door.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 6))
    }
}
