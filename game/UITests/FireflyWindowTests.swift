import XCTest

final class FireflyWindowTests: XCTestCase {
    func testRoseWindowTargetStaysInsideTheHallAndOpensAtLargeType() {
        continueAfterFailure = false
        let app = XCUIApplication()
        let orientation = XCUIDevice.shared.orientation
        defer { XCUIDevice.shared.orientation = orientation }
        app.launchArguments = ["-qa", "-fresh", "-settled", "-ink-cel", "-living-castle",
                               "-window-lights", "5", "-window-at", "16", "-depth-still",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        for pose in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = pose
            app.launch()
            let glass = app.buttons["castle.roseWindow"]
            XCTAssertTrue(glass.waitForExistence(timeout: 10))
            let bounds = app.windows.firstMatch.frame
            let name = bounds.width > bounds.height ? "rose-landscape" : "rose-portrait"
            for (index, screen) in XCUIScreen.screens.enumerated() {
                let photo = XCTAttachment(screenshot: screen.screenshot())
                photo.name = "\(name)-display-\(index)"
                photo.lifetime = .keepAlways
                add(photo)
            }
            XCTAssertTrue(bounds.contains(glass.frame), "Glass \(glass.frame) extends outside \(bounds)")
            glass.tap()
            let progress = app.staticTexts["castle.window.progress"]
            XCTAssertTrue(progress.waitForExistence(timeout: 5))
            XCTAssertEqual(progress.label, "Ring 1 · 5 of 12 leaves lit")
            app.terminate()
        }
    }

    func testFinalSentrySendsOneFireflyHomeThroughColdResumeAndDock() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-room", "1", "-last-sentry"]
        app.launch()
        let relay = app.staticTexts.matching(identifier: "hud.room")
            .matching(NSPredicate(format: "value == %@ AND label BEGINSWITH %@", "Room 2", "Light the lamps")).firstMatch
        XCTAssertTrue(relay.waitForExistence(timeout: 15))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        let window = app.buttons["castle.roseWindow"]
        XCTAssertTrue(window.waitForExistence(timeout: 10))
        window.tap()
        let progress = app.staticTexts["castle.window.progress"]
        XCTAssertEqual(progress.label, "Ring 1 · 1 of 12 leaves lit")
        app.buttons["castle.close"].tap()
        app.buttons["menu.begin"].tap()
        XCTAssertTrue(relay.waitForExistence(timeout: 8))
        app.buttons["game.pause"].tap()
        app.buttons["pause.dock"].tap()
        window.tap()
        XCTAssertEqual(progress.label, "Ring 1 · 1 of 12 leaves lit")
    }

    func testIndividualGlassArrivalsAndAllFiveListeningGlasses() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        for reduce in [false, true] {
            app.launchArguments = ["-qa", "-fresh", "-settled", "-window-lights", "5", "-three-arrivals",
                                   "-glass-origin", "royal", "-inspect-viewport"] + (reduce ? ["-reduce-motion"] : [])
            app.launch()
            let jump = app.buttons["rush.control.jump"]
            XCTAssertTrue(jump.waitForExistence(timeout: 12))
            let three = NSPredicate { _, _ in
                guard let text = jump.value as? String,
                      let dict = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any],
                      let glass = dict["fireflyWindow"] as? [String: Int] else { return false }
                return glass["glassChimes"] == 3 && glass["leaves"] == 5
            }
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: three, object: nil)],
                                          timeout: 12), .completed)
            app.buttons["castle.roseWindow"].tap()
            let listen = app.buttons["castle.window.listen"]
            XCTAssertTrue(listen.waitForExistence(timeout: 6))
            XCTAssertEqual(listen.value as? String, "5 lights gathered")
            for name in ["The Royal Castle", "The Castle Rooftops", "The Cloud Sea", "The Dungeons", "The Lamp Works"] {
                XCTAssertEqual(listen.label, "Sound the glass of " + name)
                listen.tap()
                app.buttons["castle.window.next"].tap()
            }
            XCTAssertEqual(listen.value as? String, "5 lights gathered")
            app.terminate()
        }
    }

    func testFireflyLandsInPaintedLeafAndNextRingBeginsAboveTheLitReservoir() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        let cases: [(String, Int, String, Int, Int, Int, Int, Int)] = [
            ("partial-window", 6, "2.8", 6, 0, 0, 0, -1),
            ("courier-approach", 12, "0.90", 11, 0, 1, 0, -1),
            ("twelfth-leaf", 12, "1.82", 12, 0, 0, 0, -1),
            ("to-first-shrine", 12, "3.30", 0, 1, 0, 0, 0),
            ("first-shrine-lit", 12, "4.80", 0, 1, 0, 1, -1),
            ("to-second-shrine", 24, "3.30", 0, 2, 0, 1, 1),
            ("to-third-shrine", 36, "3.30", 0, 3, 0, 2, 2)
        ]
        for (name, count, time, lit, ring, flying, credited, target) in cases {
            app.launchArguments = ["-qa", "-fresh", "-settled", "-window-lights", String(count),
                                   "-window-at", time, "-depth-still", "-inspect-viewport"]
            app.launch()
            let jump = app.buttons["rush.control.jump"]
            XCTAssertTrue(jump.waitForExistence(timeout: 8))
            let drawn = NSPredicate { _,_ in
                guard let text = jump.value as? String,
                      let report = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String:Any],
                      let window = report["fireflyWindow"] as? [String:Int] else { return false }
                return window["leaves"] == lit && window["rings"] == ring && window["flying"] == flying
                    && window["shrinesCredited"] == credited && window["shrineTarget"] == target
            }
            XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: drawn, object: nil)],
                                          timeout: 8), .completed, name)
            let attachment = XCTAttachment(screenshot: app.screenshot())
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
            app.terminate()
        }
    }
}
