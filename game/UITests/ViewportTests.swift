import XCTest

final class ViewportTests: XCTestCase {
    private struct Geometry: Decodable {
        let scenePoints: [Double]
        let windowPoints: [Double]
        let sceneBoundsInWindow: [Double]
        let touchSafeBounds: [Double]
        let landingEndpointsInView: [[Double]]
        let allLandingsVisible: Bool
        let touchTargets: [Target]
        let groundY: Double

        struct Target: Decodable, Equatable {
            let action: String
            let bounds: [Double]
            let visualBounds: [Double]
            let receivesTouch: Bool
        }
    }

    func testHallAndRoundUseTheSameThumbPositions() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled", "-inspect-viewport"]
        app.launch()
        let jump = app.buttons["rush.control.jump"]
        func targets() throws -> [Geometry.Target] {
            XCTAssertTrue(jump.waitForExistence(timeout: 12))
            let raw = try XCTUnwrap(jump.value as? String)
            return try JSONDecoder().decode(Geometry.self, from: Data(raw.utf8)).touchTargets
                .sorted { $0.action < $1.action }
        }
        let hall = try targets()
        app.buttons["menu.begin"].tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 10))
        XCTAssertEqual(try targets(), hall)
    }

    func testRoomUsesEntireWindowAndKeepsLandingsAndControlsOnScreenAfterRotation() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-room", "2", "-inspect-viewport"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 8))

        for (name, orientation) in [("portrait", UIDeviceOrientation.portrait), ("landscape", .landscapeLeft)] {
            XCUIDevice.shared.orientation = orientation
            // UIKit changes the window bounds at the start of rotation. The
            // simulator framebuffer still contains the rotating window until
            // the compositor settles. Require a stable size before capturing.
            var stableSize: [Double] = []
            var stableSince = Date()
            let stable = NSPredicate { _, _ in
                guard let text = jump.value as? String,
                      let snapshot = try? JSONDecoder().decode(Geometry.self, from: Data(text.utf8)) else { return false }
                if stableSize != snapshot.scenePoints {
                    stableSize = snapshot.scenePoints
                    stableSince = Date()
                }
                return Date().timeIntervalSince(stableSince) >= 0.8
            }
            let settled = XCTNSPredicateExpectation(predicate: stable, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 8), .completed)
            let text = try XCTUnwrap(jump.value as? String)
            let data = Data(text.utf8)
            let g = try JSONDecoder().decode(Geometry.self, from: data)
            XCTAssertEqual(g.sceneBoundsInWindow, g.windowPoints)
            XCTAssertEqual(g.scenePoints, Array(g.windowPoints[2...3]))
            XCTAssertGreaterThan(g.landingEndpointsInView.count, 5)
            XCTAssertTrue(g.allLandingsVisible)
            XCTAssertEqual(g.touchTargets.count, 4)

            func rect(_ numbers: [Double]) -> CGRect {
                CGRect(x: numbers[0], y: numbers[1], width: numbers[2], height: numbers[3])
            }
            let safe = rect(g.touchSafeBounds).insetBy(dx: -0.5, dy: -0.5)
            let hearts = app.descendants(matching: .any)["hud.hearts"].firstMatch
            let pause = app.buttons["game.pause"]
            XCTAssertTrue(hearts.exists)
            XCTAssertTrue(safe.contains(hearts.frame))
            XCTAssertGreaterThanOrEqual(hearts.frame.minX - safe.minX, 25)
            XCTAssertLessThan(hearts.frame.maxX, safe.midX)
            XCTAssertTrue(safe.contains(pause.frame))
            XCTAssertEqual(pause.frame.width, 44, accuracy: 1)
            XCTAssertEqual(safe.maxX - pause.frame.maxX, g.scenePoints[1] < 440 ? 12 : 16, accuracy: 1)
            for t in g.touchTargets {
                let frame = rect(t.bounds)
                XCTAssertTrue(safe.contains(frame), t.action)
                let face = rect(t.visualBounds)
                XCTAssertTrue(frame.insetBy(dx: -0.5, dy: -0.5).contains(face), t.action)
                XCTAssertLessThan(g.groundY + 6, face.minY, "Walking surface must clear the thumb symbols")
                XCTAssertGreaterThan(frame.height, face.height * 1.6)
                XCTAssertGreaterThan(frame.width, face.width * 1.2)
                XCTAssertTrue(t.receivesTouch, t.action)
                XCTAssertGreaterThanOrEqual(frame.width, 44)
                XCTAssertGreaterThanOrEqual(frame.height, 44)
                for other in g.touchTargets where t.action != other.action {
                    let overlap = frame.intersection(rect(other.bounds))
                    XCTAssertTrue(overlap.isEmpty || overlap.width < 0.01 || overlap.height < 0.01)
                }
            }

            let ordered = g.touchTargets.sorted { $0.bounds[0] < $1.bounds[0] }
            XCTAssertEqual(ordered.map(\.action), ["left", "right", "rush", "jump"])
            let boxes = ordered.map { rect($0.bounds) }
            XCTAssertEqual(boxes[0].minX, safe.minX, accuracy: 0.6)
            XCTAssertEqual(boxes[3].maxX, safe.maxX, accuracy: 0.6)
            XCTAssertEqual(boxes[1].maxX, safe.midX, accuracy: 0.6)
            for i in 1..<boxes.count {
                XCTAssertEqual(boxes[i - 1].maxX, boxes[i].minX, accuracy: 0.1)
                XCTAssertEqual(boxes[i].maxY, safe.maxY, accuracy: 0.6)
            }

            let report = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
            report.name = "viewport-" + name
            report.lifetime = .keepAlways
            add(report)
            for (index, screen) in XCUIScreen.screens.enumerated() {
                let shot = XCTAttachment(screenshot: screen.screenshot())
                shot.name = "viewport-\(name)-display-\(index + 1)"
                shot.lifetime = .keepAlways
                add(shot)
            }
        }
    }
}
