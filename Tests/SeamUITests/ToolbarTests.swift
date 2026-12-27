#if canImport(UIKit)
import UIKit
import XCTest
@testable import SeamUI

final class ToolbarTests: XCTestCase {
    @MainActor
    func testFourEditingToolsFitBeforeTheLongCalibrationAction() async {
        let bar = EditorToolbar(frame: CGRect(x: 0, y: 0, width: 373, height: 78))
        let actions = [("Seam 1", "rectangle.lefthalf.filled"), ("Seam 2", "rectangle.righthalf.filled"),
                       ("Undo crop", "arrow.uturn.backward"), ("Reset", "arrow.counterclockwise")]
        let controls = actions.map { title, symbol in bar.addTool(title, id: title, symbol: symbol) {} }
        let stripe = bar.addTool("Add 1 px stripe", id: "stripe", symbol: "testtube.2") {}
        bar.layoutIfNeeded()
        for control in controls {
            XCTAssertTrue(bar.strip.bounds.contains(control.convert(control.bounds, to: bar.strip)))
            XCTAssertGreaterThanOrEqual(control.bounds.width + 0.5, control.intrinsicContentSize.width)
        }
        XCTAssertGreaterThan(bar.strip.contentSize.width, bar.strip.bounds.width)
        stripe.isHidden = true
        bar.setNeedsLayout()
        bar.layoutIfNeeded()
        bar.strip.layoutIfNeeded()
        XCTAssertEqual(bar.strip.contentSize.width, bar.strip.bounds.width, accuracy: 0.5)
    }

    @MainActor
    func testCloseOwnsItsHitAreaEvenWhenToolsScroll() async throws {
        for width in [320, 390, 430] {
            for direction in [UISemanticContentAttribute.forceLeftToRight, .forceRightToLeft] {
                let bar = EditorToolbar(frame: CGRect(x: 0, y: 0, width: width, height: 72))
                bar.semanticContentAttribute = direction
                var closes = 0
                var edits = 0
                bar.onClose = { closes += 1 }
                for id in 1...6 { bar.addTool("Tool \(id)", id: "tool.\(id)") {} }
                let last = bar.addTool("Edit the selected layer", id: "edit") { edits += 1 }
                bar.layoutIfNeeded()
                let close = bar.closeButton
                XCTAssertTrue(bar.bounds.contains(close.frame))
                XCTAssertEqual(close.bounds.size, CGSize(width: 44, height: 44))
                XCTAssertFalse(close.frame.intersects(bar.strip.frame))
                XCTAssertGreaterThan(bar.strip.contentSize.width, bar.strip.bounds.width)
                for offset in [CGFloat.zero, bar.strip.contentSize.width - bar.strip.bounds.width] {
                    bar.strip.contentOffset = CGPoint(x: offset, y: 0)
                    bar.layoutIfNeeded()
                    for x in [CGFloat(2), 22, 42] {
                        for y in [CGFloat(2), 22, 42] {
                            let point = close.convert(CGPoint(x: x, y: y), to: bar)
                            let hit = try XCTUnwrap(bar.hitTest(point, with: nil))
                            XCTAssertTrue(hit === close || hit.isDescendant(of: close))
                        }
                    }
                }
                last.sendActions(for: .touchUpInside)
                XCTAssertEqual(edits, 1)
                XCTAssertEqual(closes, 0)
                close.sendActions(for: .touchUpInside)
                XCTAssertEqual(closes, 1)
                XCTAssertEqual(edits, 1)
            }
        }
    }
}
#endif
