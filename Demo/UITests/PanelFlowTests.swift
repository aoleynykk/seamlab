import CoreGraphics
import XCTest

final class PanelFlowTests: XCTestCase {
    #if targetEnvironment(simulator)
    func testClosingPhotoPickerPreservesCurrentCrop() throws {
        let app = XCUIApplication()
        app.launch()
        let overview = app.descendants(matching: .any)["inspector.overview"]
        let export = app.buttons["export.png"]
        let ready = expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: export)
        wait(for: [ready], timeout: 15)
        overview.pinch(withScale: 2, velocity: 1.5)
        let before = try XCTUnwrap(overview.value as? String)
        XCTAssertFalse(before.contains("1.00×"))
        app.buttons["photo.choose"].tap()
        let cancel = app.buttons["Cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: 12))
        cancel.tap()
        XCTAssertTrue(overview.waitForExistence(timeout: 5))
        XCTAssertEqual(overview.value as? String, before)
        XCTAssertTrue(export.isEnabled)
    }
    #endif

    func testExportAfterPinchVerifiesAllPixelsAndKeepsFraming() throws {
        let app = XCUIApplication()
        app.launch()
        let export = app.buttons["export.png"]
        let overview = app.descendants(matching: .any)["inspector.overview"]
        let ready = expectation(for: NSPredicate(format: "enabled == true"), evaluatedWith: export)
        wait(for: [ready], timeout: 12)
        overview.pinch(withScale: 2, velocity: 1.5)
        let crop = try XCTUnwrap(overview.value as? String)
        XCTAssertFalse(crop.contains("1.00×"))
        export.tap()
        let result = app.alerts["3 PNGs verified"]
        guard result.waitForExistence(timeout: 25) else { return XCTFail("Missing verified export") }
        XCTAssertTrue(result.buttons["Share"].isHittable)
        result.buttons["Discard"].tap()
        XCTAssertEqual(overview.value as? String, crop)
        XCTAssertTrue(export.isEnabled)
    }

    func testProtectDetailPreviewIgnoreApplyAndUndo() throws {
        let app = XCUIApplication()
        app.launch()
        let overview = app.descendants(matching: .any)["inspector.overview"]
        let advice = app.staticTexts["protection.status"]
        let status = app.staticTexts["inspector.status"]
        let ready = expectation(for: NSPredicate(format: "label CONTAINS %@", "Original tiles"),
                                evaluatedWith: status)
        wait(for: [ready], timeout: 10)
        let cut = overview.coordinate(withNormalizedOffset: CGVector(dx: 1.0 / 3, dy: 0.5))
        cut.press(forDuration: 0.7)
        XCTAssertTrue(advice.label.contains("No safe shift"))
        XCTAssertFalse(app.buttons["Preview"].exists)
        app.buttons["Clear"].tap()

        overview.pinch(withScale: 2, velocity: 1.5)
        let original = try XCTUnwrap(overview.value as? String)
        cut.press(forDuration: 0.7)
        app.buttons["Preview"].tap()
        XCTAssertFalse(app.buttons["export.png"].isEnabled)
        let preview = try XCTUnwrap(overview.value as? String)
        XCTAssertNotEqual(preview, original)
        app.buttons["Ignore"].tap()
        XCTAssertEqual(overview.value as? String, original)
        XCTAssertFalse(app.buttons["Preview"].exists)
        app.buttons["Clear"].tap()

        cut.press(forDuration: 0.7)
        app.buttons["Preview"].tap()
        app.buttons["Apply"].tap()
        XCTAssertTrue(app.buttons["export.png"].isEnabled)
        XCTAssertEqual(overview.value as? String, preview)
        XCTAssertEqual(advice.label, "Both cuts clear")
        app.buttons["Undo"].tap()
        XCTAssertEqual(overview.value as? String, original)
        XCTAssertTrue(app.buttons["Preview"].exists)
    }

    func testSlidePairsAndInspectionPreserveThePendingShift() throws {
        let app = XCUIApplication()
        app.launch()
        let overview = app.descendants(matching: .any)["inspector.overview"]
        let inspect = app.buttons["inspector.toggle"]
        let detail = app.descendants(matching: .any)["inspector.detail"]
        let first = app.images["inspector.slide.1"]
        let middle = app.images["inspector.slide.2"]
        let last = app.images["inspector.slide.3"]
        XCTAssertTrue(first.waitForExistence(timeout: 12))
        XCTAssertTrue(middle.exists)
        XCTAssertFalse(last.exists)
        XCTAssertFalse(detail.exists)

        overview.pinch(withScale: 2, velocity: 1.5)
        app.buttons["seam.second"].tap()
        XCTAssertFalse(first.exists)
        XCTAssertTrue(middle.exists)
        XCTAssertTrue(last.exists)
        XCTAssertTrue(app.buttons["seam.second"].isSelected)
        overview.coordinate(withNormalizedOffset: CGVector(dx: 2.0 / 3, dy: 0.5)).press(forDuration: 0.7)
        app.buttons["Preview"].tap()
        let pending = try XCTUnwrap(overview.value as? String)
        inspect.tap()
        XCTAssertTrue(detail.exists)
        XCTAssertFalse(last.exists)
        XCTAssertTrue(app.staticTexts["inspector.status"].label.contains("2160"))
        inspect.tap()
        XCTAssertTrue(last.exists)
        XCTAssertFalse(detail.exists)
        XCTAssertEqual(overview.value as? String, pending)
        XCTAssertFalse(app.buttons["export.png"].isEnabled)
        app.buttons["Apply"].tap()
        XCTAssertEqual(overview.value as? String, pending)
        XCTAssertTrue(app.buttons["export.png"].isEnabled)
    }

    func testPinchPanUndoAndResetKeepTheCutFixed() throws {
        let app = XCUIApplication()
        app.launch()
        let overview = app.descendants(matching: .any)["inspector.overview"]
        let detail = app.descendants(matching: .any)["inspector.detail"]
        let status = app.staticTexts["inspector.status"]
        let ready = expectation(for: NSPredicate(format: "label CONTAINS %@", "Original tiles"),
                                evaluatedWith: status)
        wait(for: [ready], timeout: 10)
        let initial = try XCTUnwrap(overview.value as? String)
        XCTAssertTrue(initial.contains("1.00×"))
        app.buttons["inspector.toggle"].tap()
        XCTAssertTrue(detail.exists)

        overview.pinch(withScale: 2, velocity: 1.5)
        let zoomed = try XCTUnwrap(overview.value as? String)
        XCTAssertFalse(zoomed.contains("1.00×"))
        let beforePan = detail.screenshot().pngRepresentation

        let from = overview.coordinate(withNormalizedOffset: CGVector(dx: 0.65, dy: 0.60))
        let to = overview.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.30))
        from.press(forDuration: 0.15, thenDragTo: to)
        XCTAssertNotEqual(overview.value as? String, zoomed)
        XCTAssertNotEqual(detail.screenshot().pngRepresentation, beforePan)
        XCTAssertTrue(status.label.contains("1080"))

        let strip = app.scrollViews["editor.tools"]
        let undo = app.buttons["photo.undo"]
        if !undo.isHittable { strip.swipeLeft() }
        undo.tap()
        XCTAssertEqual(overview.value as? String, zoomed)

        overview.pinch(withScale: 0.25, velocity: -1.5)
        XCTAssertEqual(overview.value as? String, initial)
        undo.tap()
        XCTAssertEqual(overview.value as? String, zoomed)

        let reset = app.buttons["seam.reset"]
        if !reset.isHittable { strip.swipeRight() }
        reset.tap()
        XCTAssertEqual(overview.value as? String, initial)
        from.press(forDuration: 0.15, thenDragTo: to)
        XCTAssertEqual(overview.value as? String, initial)
    }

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
        XCTAssertTrue(app.descendants(matching: .any)["inspector.detail"].exists)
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
