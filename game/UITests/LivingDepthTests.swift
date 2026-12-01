import XCTest

final class LivingDepthTests: XCTestCase {
    private struct State: Decodable {
        struct Plane: Decodable { let offsetPoints, maximumPoints: [Double] }
        struct Target: Decodable, Equatable { let action: String; let bounds: [Double] }
        let depthPlanes: [String: Plane]
        let depthInput, player, renderedPlayer, scenePoints: [Double]
        let touchTargets: [Target]
        let fixedLandingsInChamber: [[Double]]
    }

    private func checkMovement(_ extra: [String], enabled: Bool, room: Int = 2, active: Bool = false) throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-room", String(room), "-inspect-viewport"] + extra
        app.launch()
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 10))
        func sample() throws -> State {
            try JSONDecoder().decode(State.self, from: Data(try XCTUnwrap(jump.value as? String).utf8))
        }
        let before = try sample()
        let fromRight = active && before.renderedPlayer[0] > before.scenePoints[0] / 2
        let direction: Double = fromRight ? -1 : 1
        let move = app.buttons[fromRight ? "rush.control.left" : "rush.control.right"]
        move.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)).press(forDuration: active ? 0.95 : 0.48)
        let after = try sample()
        XCTAssertGreaterThan(direction * (after.player[0] - before.player[0]), 3)
        XCTAssertEqual(after.touchTargets.sorted { $0.action < $1.action }, before.touchTargets.sorted { $0.action < $1.action })
        XCTAssertFalse(before.fixedLandingsInChamber.isEmpty)
        XCTAssertEqual(after.fixedLandingsInChamber, before.fixedLandingsInChamber)
        XCTAssertEqual(Set(after.depthPlanes.keys), ["sky", "distance", "structure", "decoration", "atmosphere"])
        for (role, plane) in after.depthPlanes {
            XCTAssertLessThanOrEqual(plane.maximumPoints[0], active ? 24.001 : 2.001)
            XCTAssertLessThanOrEqual(plane.maximumPoints[1], active ? 10.001 : 0.801)
            if enabled, role == "sky" {
                XCTAssertGreaterThan(direction * (plane.offsetPoints[0] - before.depthPlanes[role]!.offsetPoints[0]), 0)
                if active { XCTAssertGreaterThan(plane.maximumPoints[0], 8) }
            } else if !enabled { XCTAssertEqual(plane.offsetPoints, [0, 0]) }
        }
        if active {
            let report = try XCTUnwrap((jump.value as? String)?.data(using: .utf8))
            let attachment = XCTAttachment(data: report, uniformTypeIdentifier: "public.json")
            attachment.name = "active-scenery-room-\(room)"
            attachment.lifetime = .keepAlways
            add(attachment)
            if room == 13 {
                let reverse = app.buttons[fromRight ? "rush.control.right" : "rush.control.left"]
                reverse.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)).press(forDuration: 0.8)
                let returned = try sample()
                XCTAssertLessThan(direction * (try XCTUnwrap(returned.depthPlanes["sky"]?.offsetPoints.first) -
                                               XCTUnwrap(after.depthPlanes["sky"]?.offsetPoints.first)), 0)
            }
        }
    }

    func testMovementShiftsOnlySceneryWithinTwoPoints() throws {
        try checkMovement([], enabled: true)
    }

    func testActiveSceneryMovesFurtherInEveryWorld() throws {
        for room in [2, 7, 13, 19, 25] {
            try checkMovement(["-depth-mode", "active"], enabled: true, room: room, active: true)
        }
    }

    func testReduceMotionAndOffHoldThePaintingsStill() throws {
        try checkMovement(["-reduce-motion", "-depth-mode", "active"], enabled: false)
        try checkMovement(["-depth-mode", "off"], enabled: false)
    }

    func testDisplaySelectionsSurviveRelaunch() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-fresh", "-settled"]
        app.launch()
        let settings = app.buttons["menu.settings"]
        let depth = app.buttons["settings.depth.active"], rate = app.buttons["settings.frameRate.sixty"]
        func findSetting(_ control: XCUIElement) {
            for _ in 0..<5 where !control.exists { app.scrollViews.firstMatch.swipeUp() }
            XCTAssertTrue(control.exists)
        }
        settings.tap()
        findSetting(depth)
        depth.tap()
        XCTAssertTrue(depth.isSelected)
        findSetting(rate)
        rate.tap()
        XCTAssertTrue(rate.isSelected)
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        settings.tap()
        findSetting(depth)
        XCTAssertTrue(depth.isSelected)
        findSetting(rate)
        XCTAssertTrue(rate.isSelected)
    }
}
