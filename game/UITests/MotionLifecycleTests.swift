import XCTest

final class MotionLifecycleTests: XCTestCase {
    struct Motion: Decodable { let source: String; let x, y: Double; let systemReduceMotion: Bool }
    private struct State: Decodable { let livingDepth: Motion }
    func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-living-castle", "-inspect-viewport"]
        app.launch()
        return app
    }

    func report(_ app: XCUIApplication, matching predicate: (Motion) -> Bool) throws -> Motion {
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 10))
        let state = try JSONDecoder().decode(State.self, from: Data(try XCTUnwrap(jump.value as? String).utf8))
        XCTAssertTrue(predicate(state.livingDepth))
        return state.livingDepth
    }

    func testStationaryPlayerStaysRegisteredAfterBackgrounding() throws {
        let app = launch()
        let before = try report(app) { $0.source == "movement" }
        XCUIDevice.shared.press(.home)
        app.activate()
        let after = try report(app) { $0.source == "movement" }
        XCTAssertEqual(before.x, after.x)
        XCTAssertEqual(before.y, after.y)
    }
}

// Opt-in integration check for a simulator whose system Settings may be changed.
#if SYSTEM_MOTION_UI_CHECK && targetEnvironment(simulator)
extension MotionLifecycleTests {
    func testLiveSystemReduceMotionAndRestoration() throws {
        XCUIDevice.shared.orientation = .portrait
        let app = launch()
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launch()
        let accessibility = settings.staticTexts["Accessibility"].firstMatch
        XCTAssertTrue(accessibility.waitForExistence(timeout: 6))
        accessibility.tap()
        let motion = settings.staticTexts["Motion"].firstMatch
        XCTAssertTrue(motion.waitForExistence(timeout: 6))
        motion.tap()
        let toggle = settings.switches["Reduce Motion"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 6))
        let original = try XCTUnwrap(toggle.value as? String)
        func setSwitch(to value: String) {
            guard toggle.value as? String != value else { return }
            // Settings exposes the complete row as a switch on iPad. The
            // interactive thumb is at its trailing edge.
            if toggle.switches.firstMatch.exists {
                toggle.switches.firstMatch.tap()
            } else {
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.93, dy: 0.5)).tap()
            }
            let updated = NSPredicate(format: "value == %@", value)
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: updated, object: toggle)],
                                          timeout: 4), .completed, toggle.debugDescription)
        }
        defer {
            settings.activate()
            setSwitch(to: original)
            app.activate()
        }
        for on in [true, false] {
            settings.activate()
            setSwitch(to: on ? "1" : "0")
            app.activate()
            let state = try report(app) {
                $0.systemReduceMotion == on && (on ? $0.source == "disabled" : $0.source == "movement")
            }
            if on { XCTAssertEqual(state.x, 0) }
            let capture = XCTAttachment(screenshot: app.screenshot())
            capture.name = on ? "system-reduce-motion-on" : "system-reduce-motion-off"
            capture.lifetime = .keepAlways
            add(capture)
        }
    }
}
#endif
