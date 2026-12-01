#if DEBUG
import XCTest

final class TestingLabTests: XCTestCase {
    private let app = XCUIApplication()

    private func capture(_ name: String) {
        for (index, screen) in XCUIScreen.screens.enumerated() {
            let shot = XCTAttachment(screenshot: screen.screenshot())
            shot.name = "\(name)-display-\(index)"
            shot.lifetime = .keepAlways
            add(shot)
        }
    }

    private func press(_ element: XCUIElement) {
        // The open Duo can host the scene on its secondary display.
        if XCUIScreen.screens.count > 1 {
            element.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        } else {
            element.tap()
        }
    }

    private func reveal(_ button: XCUIElement) {
        let scroll = app.scrollViews.firstMatch
        guard scroll.exists else { return }
        for _ in 0..<4 {
            let frame = button.frame
            if button.isHittable && scroll.frame.contains(CGPoint(x: frame.midX, y: frame.midY)) { return }
            scroll.swipeUp()
        }
    }

    private func clearLastFireflyRoom() throws {
        struct Snapshot: Decodable { let player: [Double] }
        let jump = app.buttons["rush.control.jump"]
        XCTAssertTrue(jump.waitForExistence(timeout: 10))
        let report = try JSONDecoder().decode(Snapshot.self, from: Data(try XCTUnwrap(jump.value as? String).utf8))
        let toward = try XCTUnwrap(report.player.first) < 160 ? "right" : "left"
        app.buttons["rush.control." + toward].press(forDuration: 1.65)
    }

    func testOneFireflyShortClearsIntoRoyalCastleAndPreservesSavedRound() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-qa", "-fresh", "-living-castle", "-settled", "-room", "3", "-inspect-viewport"]
        app.launch()
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 10))
        press(pause)
        press(app.buttons["pause.dock"])
        let register = app.buttons["menu.testingLab"]
        press(register)
        let visit = app.buttons["lab.lastFirefly"]
        XCTAssertTrue(visit.waitForExistence(timeout: 5))
        capture("last-firefly-register")
        press(visit)
        try clearLastFireflyRoom()
        let passage = app.descendants(matching: .any)["castle.worldPassage"].firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 25))
        XCTAssertTrue(passage.label.contains("Royal Castle"))
        capture("practice-third-shrine")
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 10))
        XCTAssertEqual(door.label, "Practice room 7")
        capture("practice-royal-arrival")
        press(door)
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 7")
        press(pause)
        press(app.buttons["lab.return"])
        press(app.buttons["page.back"])
        XCTAssertTrue(door.label.contains("Resume"))
        press(register)
        press(visit)
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        XCTAssertTrue(door.waitForExistence(timeout: 10))
        press(app.buttons["menu.pilots"])
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("72"))
        press(app.buttons["page.back"])
        press(door)
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 3")
    }

    func testOneFireflyShortInDungeonsPlaysTheFinalDedication() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-qa", "-fresh", "-settled", "-inspect-viewport"]
        app.launch()
        let register = app.buttons["menu.testingLab"]
        XCTAssertTrue(register.waitForExistence(timeout: 10))
        press(register)
        let rooms = app.buttons["lab.rooms.dungeons"]
        reveal(rooms)
        press(rooms)
        press(app.buttons["lab.lastFirefly"])
        try clearLastFireflyRoom()
        let passage = app.descendants(matching: .any)["castle.worldPassage"].firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 25))
        XCTAssertTrue(passage.label.contains("last three shrines"))
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 10))
        XCTAssertEqual(door.label, "Practice room 25")
        press(register)
        press(app.buttons["page.back"])
        XCTAssertEqual(door.label, "Begin round")
    }

    func testWorldAndBossVisitsPreserveParkedShiftAcrossRelaunch() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-qa", "-fresh", "-settled", "-room", "3"]
        app.launch()
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 12))
        press(pause)
        press(app.buttons["pause.dock"])
        let entry = app.buttons["menu.testingLab"]
        XCTAssertTrue(entry.waitForExistence(timeout: 8))
        press(entry)
        capture("testing-lab-world-register")
        let clouds = app.buttons["lab.world.clouds"]
        reveal(clouds)
        press(clouds)
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 8))
        XCTAssertEqual(door.label, "Practice room 19")
        capture("main-menu-clouds-landscape")
        press(door)
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 19")
        press(pause)
        press(app.buttons["lab.return"])
        press(app.buttons["lab.worlds"])
        let dungeons = app.buttons["lab.rooms.dungeons"]
        reveal(dungeons)
        press(dungeons)
        let keeper = app.buttons["lab.room.30"]
        reveal(keeper)
        XCTAssertEqual(keeper.label, "Play room 30, The Sluice Keeper")
        capture("testing-lab-dungeon-rooms")
        press(keeper)
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].label, "The Sluice Keeper")
        press(pause)
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        let resume = app.buttons["menu.begin"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        XCTAssertTrue(resume.label.contains("Resume"))
        press(resume)
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 3")
    }

    func testVisitAllFiveWorldMenusAndReturnFromAStation() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app.launchArguments = ["-qa", "-fresh", "-living-castle", "-ink-cel", "-reduce-motion"]
        app.launch()
        let register = app.buttons["menu.testingLab"]
        XCTAssertTrue(register.waitForExistence(timeout: 10))
        press(register)
        for (id, number) in [("works", 1), ("royal", 7), ("rooftops", 13), ("clouds", 19), ("dungeons", 25)] {
            let world = app.buttons["lab.world." + id]
            XCTAssertTrue(world.waitForExistence(timeout: 5))
            reveal(world)
            press(world)
            let door = app.buttons["menu.begin"]
            XCTAssertTrue(door.waitForExistence(timeout: 8))
            XCTAssertEqual(door.label, "Practice room \(number)")
            XCTAssertEqual(register.label, "Back to lab")
            capture("main-menu-" + id)
            if id == "royal" {
                press(app.buttons["menu.pilots"])
                let back = app.buttons["page.back"]
                XCTAssertTrue(back.waitForExistence(timeout: 5))
                press(app.buttons["wardrobe.tarnSilk"])
                press(app.buttons["wardrobe.buy"])
                XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("69"))
                press(back)
                XCTAssertEqual(door.label, "Practice room 7")
            }
            press(register)
        }
        press(app.buttons["page.back"])
        XCTAssertEqual(app.buttons["menu.begin"].label, "Begin round")
        press(app.buttons["menu.pilots"])
        XCTAssertTrue(app.staticTexts["wardrobe.balance"].label.contains("72"))
        press(app.buttons["wardrobe.tarnSilk"])
        XCTAssertTrue(app.buttons["wardrobe.buy"].exists)
    }

    func testEarnedRoyalMenuAndLabVisitUseTheSameLanding() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        app.launchArguments = ["-qa", "-fresh", "-ink-cel", "-reduce-motion", "-window-lights", "37"]
        app.launch()
        let register = app.buttons["menu.testingLab"]
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 10))
        capture("earned-royal-menu")
        press(register)
        let royal = app.buttons["lab.world.royal"]
        reveal(royal)
        press(royal)
        XCTAssertTrue(door.waitForExistence(timeout: 7))
        XCTAssertEqual(door.label, "Practice room 7")
        capture("practice-royal-menu")
        press(register)
        press(app.buttons["page.back"])
        XCTAssertEqual(door.label, "Begin round")
        press(door)
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 7))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 7")
    }
}
#endif
