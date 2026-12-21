#if canImport(UIKit)
import UIKit
import XCTest
@testable import SeamUI

final class OverviewLayoutTests: XCTestCase {
    private let panorama = CGSize(width: 3240, height: 1350)

    func test_horizontalPadding_countsOnce() throws {
        let layout = try XCTUnwrap(OverviewLayout(
            bounds: CGRect(x: 0, y: 0, width: 360, height: 135), imageSize: panorama
        ))
        XCTAssertEqual(layout.imageRect.minX, 18, accuracy: 0.000001)
        XCTAssertEqual(layout.seamIndex(at: CGPoint(x: 126, y: 60)), 0)
        XCTAssertEqual(layout.seamIndex(at: CGPoint(x: 234, y: 60)), 1)
        XCTAssertNil(layout.seamIndex(at: CGPoint(x: 108, y: 60)))
    }

    func test_tapInVerticalPadding_doesNotSelectSeam() throws {
        let layout = try XCTUnwrap(OverviewLayout(
            bounds: CGRect(x: 0, y: 0, width: 324, height: 175), imageSize: panorama
        ))
        XCTAssertEqual(layout.imageRect.minY, 20, accuracy: 0.000001)
        XCTAssertNil(layout.seamIndex(at: CGPoint(x: 108, y: 10)))
        XCTAssertEqual(layout.seamIndex(at: CGPoint(x: 108, y: 80)), 0)
        XCTAssertNil(layout.seamIndex(at: CGPoint(x: 108, y: 160)))
    }

    func test_thumbnailAndOriginal_projectToSamePositions() throws {
        let bounds = CGRect(x: 0, y: 0, width: 324, height: 135)
        for size in [panorama, CGSize(width: 648, height: 270)] {
            let layout = try XCTUnwrap(OverviewLayout(bounds: bounds, imageSize: size))
            XCTAssertEqual(layout.seamIndex(at: CGPoint(x: 216, y: 60)), 1)
            XCTAssertNil(layout.seamIndex(at: CGPoint(x: 162, y: 60)))
        }
    }

    func test_emptyGeometry_hasNoLayout() {
        XCTAssertNil(OverviewLayout(bounds: .zero, imageSize: panorama))
        XCTAssertNil(OverviewLayout(bounds: CGRect(x: 0, y: 0, width: 320, height: 150),
                                    imageSize: .zero))
    }
}
#endif
