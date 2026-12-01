import XCTest

/// Uses screen-space events, then observes progress driven by the simulation.
final class PhysicalControlTests: XCTestCase {
    func testRushRechargesAndOpeningHuntFlowsIntoRelay() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-seed", "0", "-inspect-viewport"]
        app.launch()
        app.buttons["menu.begin"].tap()

        let right = app.buttons["rush.control.right"]
        let rush = app.buttons["rush.control.rush"]
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(rush.waitForExistence(timeout: 8))
        XCTAssertLessThanOrEqual(rush.frame.intersection(jump.frame).width, 0.01)
        XCTAssertGreaterThanOrEqual(rush.frame.width, 44)
        XCTAssertEqual(rush.value as? String, "Ready")

        // Approach the far sentry, then take the perch below the hopper.
        right.press(forDuration: 0.95)
        rush.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        // Accessibility snapshots can take longer than the whole cooldown on a
        // secondary display. Check the charge the running simulation observed.
        let snapshot = try XCTUnwrap((jump.value as? String)?.data(using: .utf8))
        let report = try XCTUnwrap(try JSONSerialization.jsonObject(with: snapshot) as? [String: Any])
        XCTAssertLessThan(try XCTUnwrap(report["lowestRushCharge"] as? Double), 0.5)
        jump.press(forDuration: 0.46)
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == 'Ready'"), object: rush)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 4), .completed)
        let relay = app.staticTexts.containing(NSPredicate(format: "label BEGINSWITH 'Light the lamps'")).firstMatch
        for _ in 0..<3 where !relay.exists {
            jump.press(forDuration: 0.55)
        }
        XCTAssertTrue(relay.waitForExistence(timeout: 8))
        XCTAssertFalse(app.staticTexts["draft.title"].exists)
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "relay-after-first-hunt"
        capture.lifetime = .keepAlways
        add(capture)
    }

    func testCoordinatePressesMoveAndJumpOnLiveRoom() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa","-fresh", "-settled","-seed","0"]
        app.launch()
        app.buttons["menu.begin"].tap()
        let right = app.buttons["rush.control.right"]
        let left = app.buttons["rush.control.left"]
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(right.waitForExistence(timeout: 10))
        XCTAssertTrue(left.exists)
        XCTAssertTrue(jump.exists)
        func hold(_ key: XCUIElement, for duration: TimeInterval) {
            let r = key.frame
            XCTAssertGreaterThanOrEqual(r.width,44)
            XCTAssertGreaterThanOrEqual(r.height,44)
            let window = app.windows.containing(.button, identifier:"rush.control.jump").firstMatch
            XCTAssertTrue(window.frame.contains(CGPoint(x:r.midX,y:r.midY)))
            // Keep the key's display identity when injecting the physical touch.
            // An app-root coordinate may resolve to the other display of an open Duo.
            key.coordinate(withNormalizedOffset: CGVector(dx: 0.5,dy: 0.5)).press(forDuration:duration)
        }
        func instruction(_ value: String) -> XCUIElement {
            app.staticTexts.matching(NSPredicate(format:"label == %@",value)).firstMatch
        }
        let walking = instruction("Hold the left side to move")
        let jumping = instruction("Hold jump to reach a ledge")
        // The round card yields this space to the lesson after the entrance.
        XCTAssertTrue(walking.waitForExistence(timeout: 10))
        hold(right,for:0.4)
        if !jumping.exists { hold(left,for:0.4) }
        XCTAssertTrue(jumping.waitForExistence(timeout:4))
        hold(jump,for:0.30)
        let changed = XCTNSPredicateExpectation(predicate:NSPredicate(format:"exists == false"),object:jumping)
        XCTAssertEqual(XCTWaiter.wait(for:[changed],timeout:5),.completed)
        XCTAssertTrue(app.buttons["game.pause"].exists)
    }

    func testKeyboardPausesAndResumesAnActiveRoom() {
        continueAfterFailure = false
        // A relay cannot clear from automatic fire alone. This keeps an active
        // room on screen while the automation keyboard connects.
        let app = XCUIApplication()
        app.launchArguments = ["-qa","-fresh","-room","2"]
        app.launch()
        let key = app.buttons["rush.control.right"]
        XCTAssertTrue(key.waitForExistence(timeout:8))
        key.coordinate(withNormalizedOffset:CGVector(dx:0.5,dy:0.5)).press(forDuration:0.25)
        let window = app.windows.containing(.button,identifier:"game.pause").firstMatch
        window.typeKey("p",modifierFlags:[])
        XCTAssertTrue(app.buttons["pause.resume"].waitForExistence(timeout:5))
        app.windows.containing(.button,identifier:"pause.resume").firstMatch.typeKey("p",modifierFlags:[])
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout:5))
    }
}
