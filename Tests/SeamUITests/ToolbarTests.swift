#if canImport(UIKit)
import UIKit
import XCTest
@testable import SeamUI

final class ToolbarTests: XCTestCase {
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
