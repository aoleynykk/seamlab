import CoreGraphics
import XCTest

final class PanelFlowTests: XCTestCase {
    func testPanoramaTapsAndToolbarSelectTheSameSeam() {
        let app = XCUIApplication()
        app.launch()
        let status = app.staticTexts["inspector.status"]
        let overview = app.descendants(matching: .any)["inspector.overview"]
        let ready = expectation(for: NSPredicate(format: "label CONTAINS %@", "1080"),
                                evaluatedWith: status)
        wait(for: [ready], timeout: 8)
        XCTAssertTrue(overview.waitForExistence(timeout: 3))

        func tap(_ fraction: CGFloat) {
            overview.coordinate(withNormalizedOffset: CGVector(dx: fraction, dy: 0.5)).tap()
        }

        tap(2.0 / 3.0)
        XCTAssertTrue(status.label.contains("2160"))
        tap(0.5) // Outside both hit areas. Preserve the previous selection.
        XCTAssertTrue(status.label.contains("2160"))
        tap(1.0 / 3.0)
        XCTAssertTrue(status.label.contains("1080"))
        app.buttons["seam.second"].tap()
        XCTAssertTrue(status.label.contains("2160"))
    }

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
        // A single swipe can stop before the last action on compact screens.
        if !fault.isHittable { strip.swipeLeft() }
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
