import XCTest

final class AdaptiveLabelTests: XCTestCase {
    private let app = XCUIApplication()

    private func capture(_ name: String, safe: CGRect, elements: [XCUIElement]) {
        var lines = ["\(name) window \(app.frame)"]
        lines.append("safe \(safe)")
        for element in elements {
            lines.append("\(element.identifier) \(element.frame)")
        }
        let text = XCTAttachment(string: lines.joined(separator: "\n"))
        text.name = name + "-frames"
        text.lifetime = .keepAlways
        add(text)
        for (index, screen) in XCUIScreen.screens.enumerated() {
            let image = XCTAttachment(screenshot: screen.screenshot())
            image.name = name + "-display-" + String(index)
            image.lifetime = .keepAlways
            add(image)
        }
    }

    private func safeBounds() throws -> CGRect {
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 12))
        let text = try XCTUnwrap(jump.value as? String)
        let report = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
        let v = try XCTUnwrap(report["touchSafeBounds"] as? [Double])
        return CGRect(x: v[0], y: v[1], width: v[2], height: v[3])
    }

    func testReadAndTapLabelsAcrossRotations() throws {
        continueAfterFailure = false
        var verified = Set<String>()
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            app.launchArguments = ["-qa", "-fresh", "-ink-cel", "-living-castle", "-inspect-viewport"]
            app.launch()
            let safe = try safeBounds()
            let pose = app.frame.width > app.frame.height ? "landscape" : "portrait"
            guard verified.insert(pose).inserted else { app.terminate(); continue }
            let lab = app.buttons["menu.testingLab"]
            let settings = app.buttons["menu.settings"]
            XCTAssertTrue(settings.waitForExistence(timeout: 10))
            XCTAssertFalse(app.staticTexts["castle.location"].exists)
            capture("hall-" + pose, safe: safe, elements: [lab, settings])
            for element in [lab, settings] { XCTAssertTrue(safe.insetBy(dx: -1, dy: -1).contains(element.frame), element.identifier) }
            settings.tap()
            let back = app.buttons["page.back"]
            let replay = app.buttons["castle.replay"]
            XCTAssertTrue(back.waitForExistence(timeout: 5))
            capture("settings-" + pose, safe: safe, elements: [back, replay])
            XCTAssertTrue(safe.insetBy(dx: -1, dy: -1).contains(back.frame))
            XCTAssertFalse(back.frame.intersects(replay.frame))
            back.tap()
            app.buttons["menu.begin"].tap()
            let pause = app.buttons["game.pause"]
            XCTAssertTrue(pause.waitForExistence(timeout: 10))
            let hearts = app.descendants(matching: .any)["hud.hearts"].firstMatch
            let objective = app.staticTexts["hud.room"]
            let gameSafe = try safeBounds()
            capture("game-" + pose, safe: gameSafe, elements: [hearts, objective, pause])
            for element in [hearts, objective, pause] { XCTAssertTrue(gameSafe.insetBy(dx: -1, dy: -1).contains(element.frame), element.identifier) }
            pause.tap()
            XCTAssertTrue(app.buttons["pause.resume"].waitForExistence(timeout: 5))
            app.buttons["pause.resume"].tap()
            XCTAssertTrue(pause.waitForExistence(timeout: 5))
            app.terminate()
        }
    }
    func testEntranceTitleCentersOnArtworkWhenItFits() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-qa", "-fresh", "-settled", "-ink-cel", "-room", "2", "-inspect-viewport"]
        app.launch()
        let safe = try safeBounds()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-ink-cel", "-room", "6", "-bell-entrance", "-hold-bell-entrance"]
        app.launch()
        let skip = app.buttons["bell.skip"]
        let plaque = app.descendants(matching: .any)["room.arrival"].firstMatch
        XCTAssertTrue(plaque.waitForExistence(timeout: 8))
        XCTAssertFalse(skip.exists)
        capture("boss-caption", safe: safe, elements: [plaque])
        let frame = plaque.frame
        XCTAssertTrue(safe.insetBy(dx: -1, dy: -1).contains(frame))
        let presentingWindow = app.windows.containing(.button, identifier: "game.pause").firstMatch.frame
        let canCenter = min(presentingWindow.midX - safe.minX, safe.maxX - presentingWindow.midX) >= frame.width / 2 + 16
        if canCenter { XCTAssertEqual(frame.midX, presentingWindow.midX, accuracy: 2) }
    }

    func testLargeTypeStationsAndSummaryActions() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        let options = ["-qa", "-fresh", "-ink-cel", "-inspect-viewport",
                       "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launchArguments = options + ["-living-castle"]
        app.launch()
        let safe = try safeBounds()
        for station in ["pilots", "journal", "daily"] {
            let button = app.buttons["menu." + station]
            XCTAssertTrue(button.waitForExistence(timeout: 8))
            let stationFrame = button.frame
            button.tap()
            let back = app.buttons["page.back"]
            guard back.waitForExistence(timeout: 6) else {
                capture("large-" + station + "-miss", safe: safe, elements: button.exists ? [button] : [])
                return XCTFail("Tapping \(station) at \(stationFrame) did not open its page.\n\(app.debugDescription)")
            }
            capture("large-" + station, safe: safe, elements: [back])
            XCTAssertTrue(safe.insetBy(dx: -1, dy: -1).contains(back.frame))
            back.tap()
        }
        app.launchArguments = options + ["-room", "6", "-defeated"]
        app.launch()
        let again = app.buttons["summary.again"]
        let home = app.buttons["summary.home"]
        XCTAssertTrue(again.waitForExistence(timeout: 10))
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<6 where !again.isHittable && scroll.exists { scroll.swipeUp() }
        XCTAssertFalse(again.frame.intersects(home.frame))
        capture("large-summary", safe: safe, elements: [again, home])
        again.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 8))
    }

}
