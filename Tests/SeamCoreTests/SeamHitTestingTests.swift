import XCTest
import SeamCore

final class SeamHitTestingTests: XCTestCase {
    func test_firstSeam_includes12PointsButRejects13() throws {
        // Arrange
        let transform = try XCTUnwrap(
            ViewportTransform(scale: 0.1, offsetX: 18)
        )

        // Act
        let inside = transform.nearestSeam(
            toViewX: 138,
            tolerance: 12
        )

        let outside = transform.nearestSeam(
            toViewX: 139,
            tolerance: 12
        )

        // Assert
        XCTAssertEqual(inside, 1080)
        XCTAssertNil(outside)

        XCTAssertEqual(transform.nearestSeam(toViewX: 114, tolerance: 12), 1080)
        XCTAssertNil(transform.nearestSeam(toViewX: 113.99, tolerance: 12))
    }

    func test_secondSeam_returnsDocumentPixelsRatherThanViewPoints() throws {
        let transform = try XCTUnwrap(ViewportTransform(scale: 0.1, offsetX: 18))
        XCTAssertEqual(transform.nearestSeam(toViewX: 234, tolerance: 0), 2160)
        XCTAssertNil(transform.nearestSeam(toViewX: 234.01, tolerance: 0))
    }

    func test_zoomAndPan_keepTheSameToleranceInPoints() throws {
        // After zoom and pan, the first cut projects to 240 pt.
        let transform = try XCTUnwrap(ViewportTransform(scale: 0.25, offsetX: -30))
        XCTAssertEqual(transform.nearestSeam(toViewX: 252, tolerance: 12), 1080)
        XCTAssertNil(transform.nearestSeam(toViewX: 253, tolerance: 12))
    }

    func test_overlappingTargets_chooseNearestAndPreferLeftOnTie() throws {
        let transform = try XCTUnwrap(ViewportTransform(scale: 0.1, offsetX: 18))
        // Both 126 and 234 are within the intentionally large radius.
        XCTAssertEqual(transform.nearestSeam(toViewX: 179, tolerance: 60), 1080)
        XCTAssertEqual(transform.nearestSeam(toViewX: 180, tolerance: 60), 1080)
        XCTAssertEqual(transform.nearestSeam(toViewX: 181, tolerance: 60), 2160)
    }

    func test_invalidInput_returnsNoHit() throws {
        let transform = try XCTUnwrap(ViewportTransform(scale: 0.1, offsetX: 18))
        XCTAssertNil(transform.nearestSeam(toViewX: 126, tolerance: -1))
        for invalid in [Double.nan, Double.infinity, -Double.infinity] {
            XCTAssertNil(transform.nearestSeam(toViewX: invalid, tolerance: 12))
            XCTAssertNil(transform.nearestSeam(toViewX: 126, tolerance: invalid))
        }
    }
}
