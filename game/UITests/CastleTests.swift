import XCTest

final class CastleTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-qa", "-skip-launch"] + arguments
        app.launch()
        return app
    }

    private func capture(_ name: String) {
        for (index, screen) in XCUIScreen.screens.enumerated() {
            let image = XCTAttachment(screenshot: screen.screenshot())
            image.name = "\(name)-display-\(index + 1)"
            image.lifetime = .keepAlways
            add(image)
        }
    }


    func testWorldPathShowsTheSavedRoomAndUnexploredWorlds() {
        let app = launch(["-fresh", "-settled", "-ink-cel", "-room", "13"])
        app.buttons["game.pause"].tap()
        app.buttons["pause.dock"].tap()
        let path = app.buttons["menu.worldPath"]
        XCTAssertTrue(path.waitForExistence(timeout: 8))
        path.tap()
        let rooftops = app.descendants(matching: .any)["guide.path.rooftops"].firstMatch
        XCTAssertTrue(rooftops.waitForExistence(timeout: 6))
        XCTAssertTrue(rooftops.label.contains("Saved at room 13"), rooftops.label)
        let works = app.descendants(matching: .any)["guide.path.works"].firstMatch
        XCTAssertTrue(works.label.contains("0 of 3 shrines lit"))
        let dungeon = app.descendants(matching: .any)["guide.path.dungeons"].firstMatch
        for _ in 0..<3 where !dungeon.isHittable { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(dungeon.label.contains("Unexplored"))
        capture("world-path-saved")
        app.buttons["page.back"].tap()
        XCTAssertTrue(app.buttons["menu.begin"].label.contains("Resume"))
    }

    func testNewDyesAndRushThreadsShareTheFittingCounter() {
        let app = launch(["-fresh", "-living-castle"])
        let shop = app.buttons["menu.pilots"]
        shop.tap()
        for name in ["rosehipSilk", "verdigris", "starLace"] {
            app.buttons["wardrobe." + name].tap()
            app.buttons["wardrobe.buy"].tap()
            XCTAssertEqual(app.buttons["wardrobe.equip"].label, "Take off")
        }
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("29"))
        for thread in ["honeyStitch", "glassThread"] {
            app.buttons["wardrobe." + thread].tap()
            XCTAssertTrue(app.buttons["wardrobe." + thread].isSelected)
            if ProcessInfo.processInfo.environment["WARDROBE_FILM"] == "1" {
                // Leave two complete return trips on screen for the studio's 1× capture.
                Thread.sleep(forTimeInterval: 5.3)
            }
            capture("counter-" + thread)
        }
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        shop.tap()
        for name in ["rosehipSilk", "verdigris", "starLace"] {
            app.buttons["wardrobe." + name].tap()
            XCTAssertEqual(app.buttons["wardrobe.equip"].label, "Take off")
        }
    }

    func testWardrobePurchaseAndEquipmentSurviveRelaunch() {
        let app = launch(["-fresh", "-living-castle"])
        let shop = app.buttons["menu.pilots"]
        XCTAssertTrue(shop.waitForExistence(timeout: 8))
        shop.tap()
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("72"))
        app.buttons["wardrobe.tarnSilk"].tap()
        app.buttons["wardrobe.buy"].tap()
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("69"))
        XCTAssertEqual(app.buttons["wardrobe.equip"].label, "Take off")
        capture("wardrobe-tarn-silk")
        app.buttons["wardrobe.dewJar"].tap()
        app.buttons["wardrobe.buy"].tap()
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("57"))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        XCTAssertTrue(shop.waitForExistence(timeout: 8))
        capture("living-hall")
        shop.tap()
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("57"))
        app.buttons["wardrobe.equip"].tap()
        XCTAssertEqual(app.buttons["wardrobe.equip"].label, "Put on")
        app.buttons["wardrobe.equip"].tap()
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("57"))
        app.buttons["page.back"].tap()
        app.buttons["castle.sanctuaryDoor"].tap()
        XCTAssertTrue(app.buttons["castle.nest"].waitForExistence(timeout: 6))
        capture("woven-bower-and-terrarium")
        app.buttons["castle.hallDoor"].tap()
        app.buttons["menu.begin"].tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 8))
        capture("equipped-silk-in-room")
    }

    func testEightSecondArrivalLandsAndPlaysAgainOnColdLaunch() {
        let app = launch(["-fresh", "-inspect-opening"])
        let skip = app.buttons["castle.skip"]
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 11))
        XCTAssertFalse(skip.exists)
        XCTAssertTrue(app.buttons["rush.control.jump"].exists)
        capture("entrance-hall")
        app.terminate()
        // Hold the returning frame so UI automation cannot miss the short flight.
        app.launchArguments = ["-qa", "-depth-still"]
        app.launch()
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        XCTAssertFalse(door.exists)
        capture("returning-flight")
        skip.tap()
        XCTAssertTrue(door.waitForExistence(timeout: 3))
    }

    func testLegacyArrivalBookmarkLandsAndBackgroundKeepsHall() {
        let app = launch(["-fresh", "-opening-at", "24"])
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 6))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(door.waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["castle.skip"].exists)
    }

    func testReplayKeepsTheResumableShiftAndDoesNotRearmFirstLaunch() {
        let app = launch(["-fresh", "-settled"])
        let skip = app.buttons["castle.skip"]
        let door = app.buttons["menu.begin"]
        door.tap()
        app.buttons["game.pause"].tap()
        app.buttons["pause.dock"].tap()
        app.buttons["menu.settings"].tap()
        let replay = app.buttons["castle.replay"]
        for _ in 0..<4 where !replay.isHittable { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(replay.isHittable)
        replay.tap()
        XCTAssertTrue(skip.waitForExistence(timeout: 6))
        XCTAssertFalse(door.exists)
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        XCTAssertTrue(door.waitForExistence(timeout: 8))
        XCTAssertTrue(door.label.contains("Resume"))
        XCTAssertFalse(skip.exists)
        door.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 6))
    }

    func testLowerCastlePromptsWindowJournalAndAnsweringBell() throws {
        let app = launch(["-fresh", "-living-castle", "-inspect-viewport"])
        let window = app.windows.containing(.button, identifier: "menu.settings").firstMatch
        let gear = app.buttons["menu.settings"]
        XCTAssertTrue(gear.waitForExistence(timeout: 8))
        XCTAssertEqual(gear.label, "Settings")
        XCTAssertGreaterThanOrEqual(gear.frame.height, 44)
        let left = app.buttons["rush.control.left"]
        let prompt = app.buttons["castle.nearby"]
        left.coordinate(withNormalizedOffset: .init(dx: 0.50, dy: 0.18)).press(forDuration: 1.4)
        let probe = try XCTUnwrap((app.buttons["rush.control.jump"].value as? String)?.data(using: .utf8))
        let report = try XCTUnwrap(JSONSerialization.jsonObject(with: probe) as? [String: Any])
        XCTAssertTrue(prompt.waitForExistence(timeout: 5), "Position \(report["player"] ?? "unknown"), input \(report["input"] ?? "unknown"), targets \(report["touchTargets"] ?? "unknown")")
        XCTAssertEqual(prompt.label, "Enter sanctuary")
        let targets = try XCTUnwrap(report["touchTargets"] as? [[String: Any]])
        for target in targets {
            let box = try XCTUnwrap(target["visualBounds"] as? [CGFloat])
            let face = CGRect(x: box[0], y: box[1], width: box[2], height: box[3])
            XCTAssertFalse(prompt.frame.intersects(face), "Castle action covers \(target["action"] ?? "control")")
        }
        XCTAssertGreaterThan(prompt.frame.midY, window.frame.minY + window.frame.height * 0.53)
        let safe = try XCTUnwrap(report["touchSafeBounds"] as? [CGFloat])
        XCTAssertEqual(prompt.frame.midX, safe[0] + safe[2] / 2, accuracy: 2)
        capture("lower-hall-action")
        prompt.tap()
        app.buttons["castle.nest"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'top pane open'")).firstMatch.exists)
        app.buttons["castle.close"].tap()
        app.buttons["castle.memoryBell"].tap()
        let bell = app.buttons["castle.bell.ring"]
        XCTAssertTrue(bell.waitForExistence(timeout: 4))
        bell.tap()
        XCTAssertEqual(bell.label, "Ring again")
        bell.tap()
        XCTAssertTrue(app.staticTexts["castle.bell.reply"].waitForExistence(timeout: 4))
        capture("sanctuary-bell")
        app.buttons["castle.close"].tap()
        app.buttons["castle.hallDoor"].tap()
        app.buttons["castle.roseWindow"].tap()
        XCTAssertTrue(app.staticTexts["castle.window.progress"].waitForExistence(timeout: 4))
        capture("window-inscription")
        app.buttons["castle.close"].tap()
        gear.tap()
        XCTAssertTrue(app.buttons["settings.depth.subtle"].waitForExistence(timeout: 4)
                      || app.switches["Reduce motion"].exists)
    }

    func testFirstReturnOpensSanctuaryAndTheArchStaysOpen() {
        let app = launch(["-fresh", "-settled", "-seed", "0"])
        let arch = app.buttons["castle.sanctuaryDoor"]
        let close = app.buttons["castle.close"]
        let nest = app.buttons["castle.nest"]
        XCTAssertTrue(arch.waitForExistence(timeout: 8))
        arch.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 6))
        XCTAssertFalse(nest.exists)
        close.tap()
        app.buttons["menu.begin"].tap()
        app.buttons["game.pause"].tap()
        app.buttons["pause.end"].tap()
        XCTAssertFalse(app.buttons["summary.home"].exists)
        XCTAssertTrue(arch.waitForExistence(timeout: 6))
        capture("first-lantern")
        arch.tap()
        XCTAssertTrue(nest.waitForExistence(timeout: 6))
        XCTAssertFalse(app.buttons["menu.begin"].exists)
        capture("first-sanctuary")
        nest.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 6))
        close.tap()
        app.buttons["castle.hallDoor"].tap()
        XCTAssertTrue(arch.waitForExistence(timeout: 6))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        arch.tap()
        XCTAssertTrue(nest.waitForExistence(timeout: 6))
    }

    func testReducedMotionAndFlashSettingsSurviveReplay() {
        let app = launch(["-fresh", "-settled"])
        app.buttons["menu.settings"].tap()
        let motion = app.switches["Reduce motion"], flashes = app.switches["Reduce flashes"]
        for setting in [motion, flashes] {
            if !setting.isHittable { app.scrollViews.firstMatch.swipeUp() }
            setting.tap()
            XCTAssertEqual(setting.value as? String, "1")
        }
        app.buttons["castle.replay"].tap()
        let skip = app.buttons["castle.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 8))
        skip.tap()
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        app.buttons["menu.settings"].tap()
        XCTAssertEqual(motion.value as? String, "1")
        XCTAssertEqual(flashes.value as? String, "1")
    }

    func testRestoredCastleFitsThePresentingWindowAfterRotation() throws {
        struct Geometry: Decodable {
            let scenePoints: [Double]
            let windowPoints: [Double]
            let sceneBoundsInWindow: [Double]
            let allLandingsVisible: Bool
        }
        let app = launch(["-fresh", "-restored", "-inspect-viewport"])
        let arch = app.buttons["castle.sanctuaryDoor"]
        let jump = app.buttons["rush.control.jump"]
        let directions: [(UIDeviceOrientation, String)] = [(.portrait, "portrait"), (.landscapeLeft, "landscape")]
        for (orientation, name) in directions {
            XCUIDevice.shared.orientation = orientation
            XCTAssertTrue(arch.waitForExistence(timeout: 6))
            let window = app.windows.containing(.button, identifier: "menu.begin").firstMatch
            var previous: [Double] = []
            var start = Date()
            let settled = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
                guard let report = jump.value as? String,
                      let g = try? JSONDecoder().decode(Geometry.self, from: Data(report.utf8)),
                      g.sceneBoundsInWindow == g.windowPoints else { return false }
                if g.scenePoints != previous {
                    previous = g.scenePoints
                    start = Date()
                }
                return Date().timeIntervalSince(start) > 0.8
            }, object: nil)
            XCTAssertEqual(XCTWaiter.wait(for: [settled], timeout: 8), .completed)
            let report = Data(try XCTUnwrap(jump.value as? String).utf8)
            let g = try JSONDecoder().decode(Geometry.self, from: report)
            XCTAssertEqual(g.scenePoints, Array(g.windowPoints.suffix(2)))
            XCTAssertTrue(g.allLandingsVisible)
            let geometry = XCTAttachment(data: report, uniformTypeIdentifier: "public.json")
            geometry.name = "restored-hall-geometry-" + name
            geometry.lifetime = .keepAlways
            add(geometry)
            for key in [arch, app.buttons["menu.begin"], jump, app.buttons["rush.control.left"]] {
                let frame = key.frame
                XCTAssertGreaterThanOrEqual(frame.width, 44)
                XCTAssertGreaterThanOrEqual(frame.height, 44)
                XCTAssertTrue(window.frame.contains(CGPoint(x: frame.midX, y: frame.midY)))
            }
            capture("restored-hall-" + name)
        }
        arch.tap()
        let bell = app.buttons["castle.memoryBell"]
        XCTAssertTrue(bell.waitForExistence(timeout: 6))
        capture("restored-sanctuary")
        bell.tap()
        let inscription = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'bronze bell'")).firstMatch
        XCTAssertTrue(inscription.waitForExistence(timeout: 6))
        app.buttons["castle.close"].tap()
        app.buttons["castle.hallDoor"].tap()
        XCTAssertTrue(arch.waitForExistence(timeout: 6))
    }
}
