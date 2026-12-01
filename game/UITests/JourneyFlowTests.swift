import XCTest

final class JourneyFlowTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    func testThirdShrineOpensRoyalCastleAndPersistsAcrossLaunch() {
        // The last needed light can come from an ordinary hunt early in the round.
        app.launchArguments = ["-qa", "-fresh", "-settled", "-window-lights", "35", "-room", "1", "-last-sentry"]
        app.launch()
        let passage = app.descendants(matching: .any)["castle.worldPassage"].firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 26))
        XCTAssertTrue(passage.label.contains("Royal Castle"))
        let frame = XCTAttachment(screenshot: app.screenshot())
        frame.name = "third-shrine-passage"
        frame.lifetime = .keepAlways
        add(frame)
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 10))
        app.terminate()
        app.launchArguments = ["-qa", "-skip-launch"]
        app.launch()
        door.tap()
        let pause = app.buttons["game.pause"]
        XCTAssertTrue(pause.waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 7")
        pause.tap()
        XCTAssertEqual(app.staticTexts["pause.world"].label, "The Royal Castle")
    }

    func testEachLaterGuardianCanEnterCombatInItsOwnArena() {
        for (room, title) in [(12, "The Gilt Regent"), (18, "The Vane Warden"),
                              (24, "The Nimbus Weaver"), (30, "The Sluice Keeper")] {
            app.launchArguments = ["-qa", "-fresh", "-settled", "-room", String(room),
                                   "-bell-entrance"]
            app.launch()
            let skip = app.buttons["bell.skip"]
            XCTAssertFalse(skip.exists)
            XCTAssertEqual(app.staticTexts["hud.room"].label, title)
            XCTAssertTrue(app.buttons["rush.control.jump"].waitForExistence(timeout: 8))
            app.terminate()
        }
    }

    func testFinalShrineCompletesThePathAndKeepsTheDungeonLanding() {
        app.launchArguments = ["-qa", "-fresh", "-settled", "-window-lights", "179", "-room", "30", "-last-bell"]
        app.launch()
        let passage = app.descendants(matching: .any)["castle.worldPassage"].firstMatch
        XCTAssertTrue(passage.waitForExistence(timeout: 26))
        XCTAssertTrue(passage.label.contains("last three shrines"))
        let door = app.buttons["menu.begin"]
        XCTAssertTrue(door.waitForExistence(timeout: 10))
        door.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 25")
    }
}
