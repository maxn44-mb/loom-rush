import XCTest

final class FarewellTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    private func launch(_ arguments: [String]) {
        app.launchArguments = ["-qa", "-settled"] + arguments
        app.launch()
    }

    func testFinalHitRevealsReceiptAndPlayAgainRestoresRun() {
        launch(["-fresh", "-room", "3", "-last-heart"])
        let replay = app.buttons["summary.again"]
        XCTAssertTrue(replay.waitForExistence(timeout: 12))
        XCTAssertEqual(replay.label, "Play Again")
        XCTAssertTrue(app.staticTexts["12 sparks carried home"].exists)
        replay.tap()
        let hearts = app.descendants(matching: .any)["hud.hearts"]
        XCTAssertTrue(hearts.waitForExistence(timeout: 6))
        XCTAssertEqual(hearts.label, "4 of 4 hearts")
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 1")
        XCTAssertFalse(replay.exists)
    }

    func testAutomaticFarewellAndTerminationBankEachRunOnce() {
        launch(["-fresh", "-room", "3", "-last-heart"])
        let skip = app.buttons["farewell.skip"]
        XCTAssertFalse(skip.exists)
        let frame = XCTAttachment(screenshot: app.screenshot())
        frame.name = "returning-spark-mid-flight"
        frame.lifetime = .keepAlways
        add(frame)
        let home = app.buttons["summary.home"]
        XCTAssertTrue(home.waitForExistence(timeout: 14))
        home.tap()
        XCTAssertTrue(app.buttons["menu.begin"].waitForExistence(timeout: 6))
        app.terminate()
        launch(["-room", "3", "-last-heart", "-farewell-frame", "0.70"])
        XCTAssertTrue(app.descendants(matching: .any)["farewell.scene"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(skip.exists)
        app.terminate()
        launch([])
        app.buttons["menu.pilots"].tap()
        let balance = app.staticTexts["wardrobe.balance"]
        XCTAssertTrue(balance.waitForExistence(timeout: 6))
        XCTAssertEqual(balance.label, "24 sparks in your purse")
    }

    func testRestartKeepsUnbankedPollenWhenTheJournalWriteFails() {
        launch(["-fresh", "-room", "4", "-draft", "-fail-first-bank"])
        let ward = app.buttons["draft.ward"]
        XCTAssertTrue(ward.waitForExistence(timeout: 8))
        ward.tap()
        app.buttons["game.pause"].tap()
        app.buttons["pause.restart"].tap()
        app.buttons["pause.restart.confirm"].tap()
        let notice = app.buttons["journal.acknowledge"]
        XCTAssertTrue(notice.waitForExistence(timeout: 8))
        notice.tap()

        let replay = app.buttons["summary.again"]
        XCTAssertTrue(replay.waitForExistence(timeout: 5), "The unpaid round must remain available to retry.")
        XCTAssertTrue(app.staticTexts["9 sparks awaiting the journal"].exists)
        replay.tap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 8))
        XCTAssertEqual(app.staticTexts["hud.room"].value as? String, "Room 1")
        app.terminate()
        launch([])
        app.buttons["menu.pilots"].tap()
        XCTAssertEqual(app.staticTexts["wardrobe.balance"].label, "9 sparks in your purse")
    }

    func testRecoverableWriteFailureCanRetryFromTheReceipt() {
        launch(["-fresh", "-room", "3", "-last-heart", "-fail-first-bank"])
        let acknowledge = app.buttons["journal.acknowledge"]
        XCTAssertTrue(acknowledge.waitForExistence(timeout: 10))
        acknowledge.tap()
        let replay = app.buttons["summary.again"]
        XCTAssertTrue(replay.waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["12 sparks awaiting the journal"].exists)
        replay.doubleTap()
        XCTAssertTrue(app.buttons["game.pause"].waitForExistence(timeout: 6))
        app.terminate()
        launch([])
        XCTAssertTrue(app.buttons["menu.begin"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.buttons["menu.begin"].label.contains("Resume"))
        app.buttons["menu.pilots"].tap()
        XCTAssertEqual(app.staticTexts["wardrobe.balance"].label, "12 sparks in your purse")
    }
}
