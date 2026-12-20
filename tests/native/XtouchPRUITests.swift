import XCTest

final class XtouchPRUITests: XCTestCase {
    func testLaunchShowsWindow() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 10))
        XCTAssertTrue(app.windows.firstMatch.waitForExistence(timeout: 10))
    }
}
