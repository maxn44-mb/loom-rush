import XCTest

/// Attach each display so a gallery from an unfolded simulator contains the actual presenting screen.
final class InterfaceGalleryTests: XCTestCase {
    func testInterfaceGallery() {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = XCUIApplication()

        func start(_ args: [String]) {
            app.launchArguments = ["-qa", "-fresh", "-settled", "-seed", "0"] + args
            app.launch()
        }
        func capture(_ name: String, _ element: XCUIElement) {
            XCTAssertTrue(element.waitForExistence(timeout: 8), name)
            for (index, screen) in XCUIScreen.screens.enumerated() {
                let frame = XCTAttachment(screenshot: screen.screenshot())
                frame.name = name + "-" + String(index + 1)
                frame.lifetime = .keepAlways
                add(frame)
            }
        }
        start([])
        capture("title", app.buttons["menu.begin"])
        for page in ["pilots", "daily", "journal", "settings"] {
            app.buttons["menu." + page].tap()
            capture(page, app.buttons["page.back"])
            if page == "journal" {
                app.buttons["Discoveries"].tap()
                capture("discoveries", app.buttons["Discoveries"])
            }
            app.buttons["page.back"].tap()
        }
        app.buttons["menu.begin"].tap()
        capture("tutorial", app.staticTexts["tutorial.prompt"])

        start(["-room", "2"])
        capture("play", app.buttons["game.pause"])
        app.buttons["game.pause"].tap()
        capture("pause", app.buttons["pause.resume"])
        app.buttons["pause.end"].tap()
        capture("round-ended", app.buttons["menu.begin"])

        start(["-room", "4", "-draft"])
        capture("bench", app.staticTexts["draft.title"])
        start(["-room", "6", "-arrival"])
        capture("bellkeeper", app.buttons["game.pause"])
        start(["-room", "6", "-defeated"])
        capture("gameover", app.buttons["summary.again"])
        app.buttons["Field journal"].tap()
        capture("records", app.buttons["Discoveries"])
        XCTAssertTrue(app.buttons["Records"].isSelected)
    }
}
