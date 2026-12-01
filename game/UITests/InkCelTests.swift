import XCTest

final class InkCelTests: XCTestCase {
    private let app = XCUIApplication()
    private func reveal(_ element: XCUIElement) {
        for _ in 0..<8 where !element.isHittable { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(element.exists)
    }

    private func captured(_ name: String) {
        for (index, display) in XCUIScreen.screens.enumerated() {
            let attachment = XCTAttachment(screenshot: display.screenshot())
            attachment.name = "\(name)-display-\(index)"
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    func testPrivacyAndSupportBookletsOpenOfflineAndReturnToSettings() {
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-qa", "-fresh", "-settled"]
        app.launch()
        app.buttons["menu.settings"].tap()
        for (button, heading) in [("settings.privacy", "Playing Loom Rush"),
                                  ("settings.support", "How do I start or resume a round?")] {
            let link = app.buttons[button]
            reveal(link)
            captured(button + "-entry")
            link.tap()
            XCTAssertTrue(app.staticTexts[heading].waitForExistence(timeout: 5))
            captured(button + "-page")
            app.buttons["page.back"].tap()
            XCTAssertTrue(app.staticTexts["Settings"].exists)
        }
        app.buttons["page.back"].tap()
        XCTAssertTrue(app.buttons["menu.settings"].exists)
    }

    func testCastleSwitchPersistsAndDockedShiftResumesInBothStyles() {
        app.launchArguments = ["-qa", "-fresh", "-settled", "-seed", "54"]
        app.launch()
        let settings = app.buttons["menu.settings"]
        let classic = app.buttons["settings.art.classic"]
        let cel = app.buttons["settings.art.inkAndCel"]
        settings.tap()
        reveal(cel)
        XCTAssertTrue(cel.isSelected)
        captured("art-style")
        classic.tap()
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        settings.tap()
        reveal(classic)
        XCTAssertTrue(classic.isSelected)
        app.buttons["page.back"].tap()
        app.buttons["menu.begin"].tap()
        app.buttons["game.pause"].tap()
        app.buttons["Settings"].tap()
        reveal(classic)
        XCTAssertFalse(classic.isEnabled)
        app.buttons["page.back"].tap()
        app.buttons["pause.dock"].tap()
        settings.tap()
        reveal(classic)
        cel.tap()
        app.buttons["page.back"].tap()
        XCTAssertTrue(app.buttons["menu.begin"].label.contains("Resume"))
        app.buttons["menu.begin"].tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 5))
    }

    func testMissingPaintedCatalogueFallsBackToPlayableClassic() {
        app.launchArguments = ["-qa", "-fresh", "-settled", "-missing-cel"]
        app.launch()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "using Classic")).firstMatch.exists)
        app.buttons["journal.acknowledge"].tap()
        app.buttons["menu.begin"].tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 5))
    }

    func testPaintedCastleStationsReplayDraftAndRetry() {
        app.launchArguments = ["-qa", "-fresh", "-living-castle", "-ink-cel"]
        app.launch()
        for station in ["pilots", "journal", "daily"] {
            app.buttons["menu." + station].tap()
            XCTAssertTrue(app.buttons["page.back"].waitForExistence(timeout: 6))
            captured("ink-" + station)
            app.buttons["page.back"].tap()
        }
        app.buttons["menu.settings"].tap()
        app.buttons["castle.replay"].tap()
        app.buttons["castle.skip"].tap()
        XCTAssertTrue(app.buttons["menu.begin"].waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["castle.skip"].exists)

        app.launchArguments = ["-qa", "-fresh", "-ink-cel", "-room", "4", "-draft"]
        app.launch()
        XCTAssertTrue(app.staticTexts["draft.title"].waitForExistence(timeout: 8))
        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'draft.'"))
        XCTAssertEqual(choices.count, 3)
        captured("ink-workbench")
        choices.firstMatch.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 6))

        app.launchArguments = ["-qa", "-fresh", "-ink-cel", "-room", "6", "-defeated"]
        app.launch()
        let retry = app.buttons["summary.again"]
        XCTAssertTrue(retry.waitForExistence(timeout: 8))
        captured("ink-summary")
        retry.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 6))
    }

    func testEditionsRegisterTheSameActorsLandingsControlsAndDepthPlanes() throws {
        for (name, arguments) in [("hall", ["-living-castle"]), ("grove", ["-room", "3"]), ("boss", ["-room", "6"])] {
            var classic: [String: Any]?
            for cel in [false, true] {
                app.launchArguments = ["-qa", "-fresh", "-depth-still", "-inspect-viewport"]
                    + arguments + (cel ? [] : ["-classic-art"])
                app.launch()
                let jump = app.buttons["rush.control.jump"]
                XCTAssertTrue(jump.waitForExistence(timeout: 10))
                let raw = try XCTUnwrap(jump.value as? String)
                let state = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [String: Any])
                XCTAssertEqual(state["artStyle"] as? String, cel ? "inkAndCel" : "classic")
                if let classic {
                    for key in ["player", "renderedPlayer", "landingEndpointsInView"] {
                        XCTAssertEqual(classic[key] as? NSArray, state[key] as? NSArray, key)
                    }
                    let targets = try XCTUnwrap(state["touchTargets"] as? [[String: Any]])
                    let previous = try XCTUnwrap(classic["touchTargets"] as? [[String: Any]])
                    for target in targets {
                        let action = target["action"] as? String
                        XCTAssertEqual(target["bounds"] as? NSArray,
                                       previous.first { $0["action"] as? String == action }?["bounds"] as? NSArray)
                    }
                    XCTAssertEqual(Set((state["depthPlanes"] as? [String: Any] ?? [:]).keys),
                                   ["sky", "distance", "structure", "decoration", "atmosphere"])
                } else { classic = state }
                captured((cel ? "ink-" : "classic-") + name)
                app.terminate()
            }
        }
    }
}
