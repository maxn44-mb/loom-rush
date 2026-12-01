import XCTest

final class InkCelMovementTests: XCTestCase {
    private struct Report: Decodable {
        struct Input: Decodable { let left, right, jumps, rushes, fingers: Int }
        let artStyle: String
        let player: [Double]
        let renderedPlayer: [Double]
        let lowestRushCharge: Double
        let input: Input
    }

    func testRushKnocksOutSentryAndRechargesInRelay() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-ink-cel", "-room", "2", "-rush-target"]
        app.launch()
        let rush = app.buttons["rush.control.rush"]
        XCTAssertTrue(rush.waitForExistence(timeout: 12))
        rush.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)).tap()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == '2 sparks'")).firstMatch.waitForExistence(timeout: 8))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == 'Ready'"), object: rush)
        XCTAssertEqual(XCTWaiter.wait(for: [ready], timeout: 12), .completed)
    }

    func testTurnJumpAndRushInPaintedRelay() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-ink-cel", "-room", "2", "-inspect-viewport"]
        app.launch()
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 12))

        func sample() throws -> (data: Data, report: Report) {
            let data = Data(try XCTUnwrap(jump.value as? String).utf8)
            return (data, try JSONDecoder().decode(Report.self, from: data))
        }
        func at(_ name: String) -> XCUICoordinate {
            app.buttons["rush.control." + name].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.38))
        }
        let initial = try sample().report
        XCTAssertEqual(initial.artStyle, "inkAndCel")
        let right = at("right"), left = at("left")
        right.press(forDuration: 0.56, thenDragTo: left, withVelocity: .fast, thenHoldForDuration: 0.23)
        at("jump").press(forDuration: 0.36)
        at("rush").tap()
        let finish = try sample()
        XCTAssertEqual(finish.report.artStyle, "inkAndCel")
        XCTAssertGreaterThan(finish.report.input.left, 0)
        XCTAssertGreaterThan(finish.report.input.right, 0)
        XCTAssertEqual(finish.report.input.jumps, 1)
        XCTAssertEqual(finish.report.input.rushes, 1)
        XCTAssertEqual(finish.report.input.fingers, 0)
        XCTAssertLessThan(finish.report.lowestRushCharge, 0.5)
        XCTAssertNotEqual(finish.report.player, initial.player)
        XCTAssertNotEqual(finish.report.renderedPlayer, initial.renderedPlayer)
        let receipt = XCTAttachment(data: finish.data, uniformTypeIdentifier: "public.json")
        receipt.name = "ink-cel-touch-motion"
        receipt.lifetime = .keepAlways
        add(receipt)
    }
}
