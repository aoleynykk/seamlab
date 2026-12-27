#if canImport(UIKit)
import UIKit
import XCTest
import SeamCore
@testable import SeamUI

final class SlidePairViewTests: XCTestCase {
    @MainActor
    func testAdjacentSlidesKeepTheSameFractionalCropAtBothCuts() throws {
        let preview = try XCTUnwrap(UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).image {
            $0.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
        }.cgImage)
        let photo = try XCTUnwrap(PhotoTransform(sourceSize: CGSize(width: 8064, height: 6048),
            scale: 0.58375, origin: CGPoint(x: -307.625, y: -107.375)))
        let pair = SlidePairView(frame: CGRect(x: 0, y: 0, width: 358, height: 220))
        for (index, cut) in [1080, 2160].enumerated() {
            pair.display(preview, photo: photo, seam: index)
            pair.layoutIfNeeded()
            let left = pair.left.photoLayer.contentsRect
            let right = pair.right.photoLayer.contentsRect
            let expected = (CGFloat(cut) + 307.625) / (8064 * 0.58375)
            XCTAssertEqual(left.maxX, expected, accuracy: 1e-9)
            XCTAssertEqual(right.minX, expected, accuracy: 1e-9)
            XCTAssertEqual(left.width, 1080 / (8064 * 0.58375), accuracy: 1e-9)
            XCTAssertEqual(left.size, right.size)
            XCTAssertEqual(left.minY, 107.375 / (6048 * 0.58375), accuracy: 1e-9)
            XCTAssertEqual(left.minY, right.minY)
            XCTAssertEqual(right.height, 1350 / (6048 * 0.58375), accuracy: 1e-9)
            XCTAssertLessThan(pair.left.frame.maxX, pair.right.frame.minX)
            XCTAssertEqual(pair.left.bounds.width / pair.left.bounds.height, 0.8, accuracy: 1e-6)
        }
    }
}
#endif
