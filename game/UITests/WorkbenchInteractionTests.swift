import XCTest

final class WorkbenchInteractionTests: XCTestCase {
    func testRackFreezesRoomAndRejectsOutsidePress() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-qa","-fresh","-room","4","-draft"]
        app.launch()
        let title = app.staticTexts["draft.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'draft.'"))
        XCTAssertEqual(choices.count, 3)
        let wallet = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "9 sparks available")).firstMatch
        XCTAssertTrue(wallet.exists)
        XCTAssertNotEqual(wallet.elementType, .alert)
        XCTAssertFalse(app.buttons["rush.control.jump"].exists)
        XCTAssertFalse(app.buttons["game.pause"].exists)
        let window = app.windows.containing(.staticText, identifier: "draft.title").firstMatch
        let offerBounds = choices.allElementsBoundByIndex.reduce(CGRect.null) { $0.union($1.frame) }
        XCTAssertLessThan(offerBounds.width * offerBounds.height, window.frame.width * window.frame.height * 0.52)

        // A contact at the bottom of this display is normally movement.
        // Keep its XCUIScreen identity when the Duo hosts a second framebuffer.
        let outside = window.coordinate(withNormalizedOffset: CGVector(dx: 0.10,dy: 0.85))
        let display = try presentingScreen(for: window)
        try assertRoomVisible(on: display, attachmentName: "bench-landscape")
        let before = try pixels(of: display)
        outside.press(forDuration: 0.65)
        XCTAssertTrue(title.exists)
        XCTAssertEqual(choices.count, 3)
        let after = try pixels(of: display)
        // The HUD clock and home indicator are outside of the sampled rectangle.
        // A frozen SpriteKit room and rack remain identical across the long press.
        XCTAssertGreaterThan(Set(before).count, 12)
        var changed = 0
        for (previous, current) in zip(before,after) where abs(Int(previous)-Int(current)) > 4 { changed += 1 }
        XCTAssertLessThan(changed, before.count / 100)

        // A finger that began on scenery cannot choose a part by releasing over it.
        let firstOffer = choices.element(boundBy: 0).coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        outside.press(forDuration: 0.25, thenDragTo: firstOffer, withVelocity: .fast, thenHoldForDuration: 0.1)
        XCTAssertTrue(title.exists)
        XCTAssertEqual(choices.count, 3)

        let offerIDs = choices.allElementsBoundByIndex.map(\.identifier)
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.activate()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 8))
        app.terminate()
        app.launchArguments = ["-qa", "-inspect-viewport"]
        app.launch()
        let gate = app.buttons["menu.begin"]
        XCTAssertTrue(gate.waitForExistence(timeout: 8))
        XCTAssertTrue(gate.label.contains("Resume"))
        gate.tap()
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertEqual(choices.allElementsBoundByIndex.map(\.identifier), offerIDs)
        try assertRoomVisible(on: presentingScreen(for: window), attachmentName: "bench-cold-restore")

        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        XCTAssertFalse(app.buttons["rush.control.jump"].exists)
        try assertRoomVisible(on: presentingScreen(for: window), attachmentName: "bench-rotated")
        let ward = app.buttons["draft.ward"]
        XCTAssertTrue(ward.exists)
        XCTAssertGreaterThanOrEqual(ward.frame.height, 44)
        ward.tap()
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 6))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 5")
        XCTAssertFalse(title.exists)

        // The release that fitted the part must never reach the new room's controls.
        let jump = app.buttons["rush.control.jump"]
        let text = try XCTUnwrap(jump.value as? String)
        let report = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
        let input = try XCTUnwrap(report["input"] as? [String: Any])
        for key in ["left", "right", "jumps", "rushes", "fingers"] {
            XCTAssertEqual(input[key] as? Int, 0, key)
        }
        pause.tap()
        let fitted = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Shell Ward, rank 1")).firstMatch
        XCTAssertTrue(fitted.exists)
    }

    func testLargeTypeAndReducedMotionCanFitTheLastOffer() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-room", "4", "-draft", "-reduce-motion",
                               "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"]
        app.launch()
        let title = app.staticTexts["draft.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'draft.'"))
        XCTAssertEqual(choices.count, 3)
        let last = choices.element(boundBy: 2)
        let scroll = app.scrollViews.firstMatch
        for _ in 0..<5 where !last.isHittable && scroll.exists { scroll.swipeUp() }
        XCTAssertTrue(last.isHittable)
        XCTAssertGreaterThanOrEqual(last.frame.height, 44)
        XCTAssertFalse(choices.element(boundBy: 1).frame.intersects(last.frame))
        let window = app.windows.containing(.staticText, identifier: "draft.title").firstMatch
        try assertRoomVisible(on: presentingScreen(for: window), attachmentName: "bench-accessibility-type")
        last.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 5")
        XCTAssertFalse(title.exists)
    }

    func testPracticeOfferAdvancesOneRoomAndCanReturnToTheLab() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-room", "4", "-draft", "-lab-draft"]
        app.launch()
        let title = app.staticTexts["draft.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        let returnToLab = app.buttons["lab.return"]
        XCTAssertTrue(returnToLab.exists)
        XCTAssertGreaterThanOrEqual(returnToLab.frame.height, 44)
        returnToLab.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.04)).tap()
        XCTAssertTrue(app.buttons["lab.room.4"].waitForExistence(timeout: 8))

        app.launch()
        XCTAssertTrue(title.waitForExistence(timeout: 8))
        let choices = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'draft.'"))
        XCTAssertEqual(choices.count, 3)
        choices.firstMatch.tap()
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 5")
        pause.tap()
        app.buttons["lab.return"].tap()
        XCTAssertTrue(app.buttons["lab.room.5"].waitForExistence(timeout: 8))
    }

    private func presentingScreen(for window: XCUIElement) throws -> XCUIScreen {
        // The primary screen can be asleep while the game occupies another display.
        func aspect(_ size: CGSize) -> CGFloat { max(size.width, size.height) / min(size.width, size.height) }
        let expected = aspect(window.frame.size)
        let displays = XCUIScreen.screens.map { screen in
            (screen: screen, distance: abs(aspect(screen.screenshot().image.size) - expected))
        }
        let display = try XCTUnwrap(displays.min { $0.distance < $1.distance })
        XCTAssertLessThan(display.distance, 0.01)
        return display.screen
    }

    private func assertRoomVisible(on display: XCUIScreen, attachmentName: String) throws {
        // The bezel around the fitting rack should contain the room. A blank
        // drawable and the system gesture bar contain only a few colors.
        let region = CGRect(x: 0.03, y: 0.03, width: 0.94, height: 0.94)
        let perimeter = try pixels(of: display, crop: region)
        var edgeColors = Set<UInt32>()
        for y in 0..<52 {
            for x in 0..<78 where x < 3 || x >= 75 || y < 2 || y >= 50 {
                let i = 4 * (y * 78 + x)
                let rgb = UInt32(perimeter[i]) << 16 | UInt32(perimeter[i + 1]) << 8 | UInt32(perimeter[i + 2])
                edgeColors.insert(rgb)
            }
        }
        XCTAssertGreaterThan(edgeColors.count, 18, "The room around the rack should be visible")
        let shot = XCTAttachment(screenshot: display.screenshot())
        shot.name = attachmentName
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func pixels(of display: XCUIScreen, crop: CGRect = CGRect(x: 0.1, y: 0.12, width: 0.8, height: 0.75)) throws -> [UInt8] {
        let screen = try XCTUnwrap(display.screenshot().image.cgImage)
        let source = crop.applying(CGAffineTransform(scaleX: CGFloat(screen.width), y: CGFloat(screen.height)))
        let area = try XCTUnwrap(screen.cropping(to: source))
        let width = 78, height = 52
        var pixels = [UInt8](repeating: 0,count: width * height * 4)
        try pixels.withUnsafeMutableBytes { bytes in
            let canvas = try XCTUnwrap(CGContext(data: bytes.baseAddress,width: width,height: height,bitsPerComponent: 8,
                                                 bytesPerRow: width*4,space: CGColorSpaceCreateDeviceRGB(),
                                                 bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            canvas.interpolationQuality = .low
            canvas.draw(area,in: CGRect(x: 0,y: 0,width: width,height: height))
        }
        return pixels
    }
}
