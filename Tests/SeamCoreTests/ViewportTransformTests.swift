// A 3240 px document fits into 324 pt starting at x = 18 pt.
// The document seams are at 1080 and 2160 px.
import XCTest
@testable import SeamCore

final class ViewportTransformTests: XCTestCase {
    func test_firstSeam_projectsTo126Points() throws {
        // Arrange
        let scale = 324.0 / 3240.0
        let transform = try XCTUnwrap(
            ViewportTransform(scale: scale, offsetX: 18)
        )

        // Act
        let viewX = transform.viewX(forDocumentX: 1080)

        // Assert
        XCTAssertEqual(viewX, 126, accuracy: 0.000001)
        XCTAssertEqual(transform.viewX(forDocumentX: 2160), 234, accuracy: 0.000001)
    }

    func test_documentX_returnsOriginalCoordinate() throws {
        // Arrange
        let transform = try XCTUnwrap(
            ViewportTransform(scale: 0.1, offsetX: 18)
        )

        // Act
        let documentX = transform.documentX(forViewX: 126)

        // Assert
        XCTAssertEqual(documentX, 1080, accuracy: 0.000001)
    }

    func test_fractionalCoordinate_roundTripsWithNegativeOffset() throws {
        // Arrange
        let transform = try XCTUnwrap(
            ViewportTransform(scale: 0.25, offsetX: -30)
        )
        let originalX = 1079.5

        // Act
        let viewX = transform.viewX(forDocumentX: originalX)
        let restoredX = transform.documentX(forViewX: viewX)

        // Assert
        XCTAssertEqual(viewX, 239.875, accuracy: 0.000001)
        XCTAssertEqual(restoredX, originalX, accuracy: 0.000001)
    }

    func test_invalidScaleOrOffset_rejectsTransform() {
        for scale in [0, -1, Double.nan, .infinity, -.infinity] {
            XCTAssertNil(ViewportTransform(scale: scale, offsetX: 18))
        }
        for offset in [Double.nan, .infinity, -.infinity] {
            XCTAssertNil(ViewportTransform(scale: 0.1, offsetX: offset))
        }
    }
}
