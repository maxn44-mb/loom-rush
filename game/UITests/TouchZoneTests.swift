import XCTest

final class TouchZoneTests: XCTestCase {
    private struct Samples: Decodable {
        struct Input: Decodable {
            let left, right, jumps, rushes, fingers, peakFingers: Int
            let twoHands: Bool
        }
        let input: Input
    }

    func testOffSymbolHoldsThumbRollAndPause() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-room", "2", "-inspect-viewport"]
        app.launch()
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 10))
        func sample() throws -> Samples.Input {
            let text = try XCTUnwrap(jump.value as? String)
            return try JSONDecoder().decode(Samples.self, from: Data(text.utf8)).input
        }
        func upper(_ name: String, _ fraction: CGFloat) -> XCUICoordinate {
            // The glyph occupies the bottom of its target. Touch near the far
            // upper corners of the native hit regions the player actually uses.
            app.buttons["rush.control." + name].coordinate(withNormalizedOffset: CGVector(dx: fraction, dy: 0.12))
        }
        let right = app.buttons["rush.control.right"]
        let aboveMovement = upper("right", 0.86).withOffset(CGVector(dx: 0, dy: -right.frame.height * 0.25))
        aboveMovement.press(forDuration: 0.12, thenDragTo: upper("right", 0.86),
                            withVelocity: .fast, thenHoldForDuration: 0.25)
        XCTAssertGreaterThan(try sample().right, 0, "A finger sliding into the deck must immediately move Loom")
        upper("right", 0.86).press(forDuration: 0.32, thenDragTo: upper("left", 0.14),
                                   withVelocity: .fast, thenHoldForDuration: 0.32)
        var input = try sample()
        XCTAssertGreaterThan(input.right, 0); XCTAssertGreaterThan(input.left, 0)
        XCTAssertEqual(input.fingers, 0)
        upper("jump", 0.8).press(forDuration: 0.29)
        XCTAssertEqual(try sample().jumps, 1)
        upper("rush", 0.1).press(forDuration: 0.18, thenDragTo: upper("jump", 0.85),
                                 withVelocity: .fast, thenHoldForDuration: 0.24)
        input = try sample()
        XCTAssertEqual(input.jumps, 2); XCTAssertEqual(input.rushes, 1)
        XCTAssertEqual(input.fingers, 0)

        app.buttons["game.pause"].tap()
        XCTAssertTrue(app.buttons["pause.resume"].waitForExistence(timeout: 3))
        XCTAssertFalse(jump.exists)
        app.buttons["pause.resume"].tap()
        XCTAssertTrue(jump.waitForExistence(timeout: 3))
        let resumed = try sample()
        XCTAssertEqual(resumed.jumps, input.jumps); XCTAssertEqual(resumed.rushes, input.rushes)
        XCTAssertEqual(resumed.fingers, 0)
    }

    func testIndependentThumbsReachOppositeSidesTogether() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-room", "2", "-inspect-viewport", "-inspect-touch-band"]
        app.launch()
        let band = app.descendants(matching: .any)["rush.control.band"].firstMatch
        XCTAssertTrue(band.waitForExistence(timeout: 10))
        band.tap(withNumberOfTaps: 1, numberOfTouches: 2)
        let data = Data(try XCTUnwrap(band.value as? String).utf8)
        let sample = try JSONDecoder().decode(Samples.self, from: data).input
        XCTAssertGreaterThanOrEqual(sample.peakFingers, 2)
        XCTAssertTrue(sample.twoHands)
        XCTAssertEqual(sample.fingers, 0)
        let report = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
        report.name = "simultaneous-thumbs"
        report.lifetime = .keepAlways
        add(report)
    }
}
