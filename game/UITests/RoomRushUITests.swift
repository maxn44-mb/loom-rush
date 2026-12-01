import XCTest

final class RoomRushUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }
    private func cabinet(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-qa","-fresh", "-settled","-seed","0"] + extra
        app.launch()
        return app
    }
    private func saveFrame(_ name: String, _ app: XCUIApplication) {
        // A simulator may present the app on a secondary display. Capture each
        // available framebuffer, retaining its identity in the test attachment.
        for (index, screen) in XCUIScreen.screens.enumerated() {
            let capture = XCTAttachment(screenshot:screen.screenshot())
            capture.name = name + "-display-" + String(index+1)
            capture.lifetime = .keepAlways
            add(capture)
        }
    }

    func testFirstShiftTouchPauseAndColdResume() throws {
        let app = cabinet()
        let begin = app.buttons["menu.begin"]
        XCTAssertTrue(begin.waitForExistence(timeout:10))
        saveFrame("title",app)
        begin.tap()
        let right = app.buttons["rush.control.right"]
        XCTAssertTrue(right.waitForExistence(timeout:8))
        // The spawn can mirror. Both directions challenge thumb tracking.
        right.press(forDuration:0.5)
        app.buttons["rush.control.left"].press(forDuration:0.5)
        app.buttons["rush.control.jump"].press(forDuration:0.24)
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.exists)
        saveFrame("first-shift",app)
        pause.tap()
        XCTAssertTrue(app.buttons["pause.resume"].waitForExistence(timeout:5))
        app.buttons["pause.dock"].tap()
        XCTAssertTrue(app.buttons["menu.begin"].label.contains("Resume"))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        XCTAssertTrue(app.buttons["menu.begin"].waitForExistence(timeout:6))
        XCTAssertTrue(app.buttons["menu.begin"].label.contains("Resume"))
        app.buttons["menu.begin"].tap()
        XCTAssertTrue(app.buttons["game.pause"].exists)
        // Bringing another application forward exercises the presenting scene
        // even on a simulator whose Home button targets its cover display.
        let settings = XCUIApplication(bundleIdentifier:"com.apple.Preferences")
        settings.activate()
        // iOS may move the game through background and suspended before
        // XCTest takes its next sample. Check the foreground handoff, then
        // verify that the very same resumed room presents its pause menu.
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 8))
        app.activate()
        XCTAssertTrue(app.buttons["pause.resume"].waitForExistence(timeout:6))
        app.buttons["pause.resume"].tap()
    }

    func testUpgradeSelectionBellkeeperAndRotation() throws {
        let app = cabinet(["-room","4","-draft"])
        XCTAssertTrue(app.staticTexts["draft.title"].waitForExistence(timeout:8))
        saveFrame("upgrade-bench",app)
        let parts = app.buttons.matching(NSPredicate(format:"identifier BEGINSWITH 'draft.'"))
        XCTAssertEqual(parts.count,3)
        let before = Set(parts.allElementsBoundByIndex.map(\.identifier))
        let redraw = app.buttons["bench.redraw"]
        XCTAssertTrue(redraw.isEnabled)
        redraw.tap()
        let replacement = Set(parts.allElementsBoundByIndex.map(\.identifier))
        XCTAssertTrue(before.isDisjoint(with: replacement))
        XCTAssertEqual(replacement.count, 3)
        XCTAssertFalse(redraw.isEnabled)
        parts.element(boundBy:0).tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout:6))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 5")
        app.terminate()
        app.launchArguments = ["-qa", "-fresh", "-room", "6"]
        app.launch()
        XCTAssertTrue(app.staticTexts["The Bellkeeper"].firstMatch.waitForExistence(timeout:6))
        saveFrame("bellkeeper",app)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["rush.control.jump"].waitForExistence(timeout:5))
        saveFrame("landscape-bellkeeper",app)
        app.buttons["game.pause"].tap()
        XCTAssertTrue(app.buttons["pause.resume"].exists)
    }

    func testSettingsJournalDailyAndDebrief() throws {
        let app = cabinet()
        app.buttons["menu.settings"].tap()
        let music = app.switches["Music"]
        XCTAssertTrue(music.exists)
        let value = music.value as? String
        music.tap()
        app.buttons["page.back"].tap()
        app.buttons["menu.settings"].tap()
        XCTAssertNotEqual(music.value as? String,value)
        app.buttons["page.back"].tap()
        app.buttons["menu.pilots"].tap()
        app.buttons["Lamplighters"].tap()
        XCTAssertTrue(app.staticTexts["Reach room 3"].exists)
        app.buttons["page.back"].tap()
        app.buttons["menu.journal"].tap()
        app.buttons["Discoveries"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format:"label CONTAINS 'CATALOGUED'")).firstMatch.exists)
        app.buttons["page.back"].tap()
        app.buttons["menu.daily"].tap()
        saveFrame("daily",app)
        app.buttons["daily.start"].tap()
        app.buttons["game.pause"].tap()
        app.buttons["pause.end"].tap()
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 6))
        XCTAssertEqual(door.label, "Begin round")
        door.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 6))
    }
}
