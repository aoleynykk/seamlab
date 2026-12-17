import XCTest

final class PanelFlowTests: XCTestCase {
    func testScrollToLastActionThenCloseAndReopen() {
        let app = XCUIApplication()
        app.launch()
        let close = app.buttons["editor.close"]
        let open = app.buttons["editor.open"]
        let fault = app.buttons["seam.fault"]
        let status = app.staticTexts["inspector.status"]
        XCTAssertTrue(close.waitForExistence(timeout: 8))
        let loaded = NSPredicate(format: "label CONTAINS %@", "Original tiles")
        let ready = expectation(for: loaded, evaluatedWith: status)
        wait(for: [ready], timeout: 8)
        let strip = app.scrollViews["editor.tools"]
        XCTAssertTrue(strip.waitForExistence(timeout: 3))
        strip.swipeLeft()
        XCTAssertTrue(fault.isHittable)
        fault.tap()
        XCTAssertTrue(status.label.contains("1079"))
        XCTAssertFalse(open.exists)
        XCTAssertTrue(close.isHittable)
        close.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 3))
        XCTAssertFalse(close.exists)
        XCTAssertTrue(status.label.contains("1079"))
        open.tap()
        XCTAssertTrue(close.waitForExistence(timeout: 3))
        XCTAssertTrue(status.label.contains("1079"))
        close.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 3))
    }
}
