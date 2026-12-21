import XCTest
import SeamCore
#if canImport(CoreGraphics)
import CoreGraphics
#endif

final class PhotoTransformTests: XCTestCase {
    private let source = CGSize(width: 4000, height: 2000)
    private let start = CGPoint(x: 1080, y: 540)
    private let end = CGPoint(x: 1200, y: 600)

    private func makePinch() throws -> PhotoTransform.Pinch {
        let initial = try XCTUnwrap(PhotoTransform(
            sourceSize: source, scale: 0.9, origin: CGPoint(x: -180, y: -180)
        ))
        return try XCTUnwrap(PhotoTransform.Pinch(initial: initial, documentCentroid: start))
    }

    func test_pinchWithMovingCentroid_preservesSourcePoint() throws {
        let pinch = try makePinch()
        let result = try XCTUnwrap(pinch.transform(relativeScale: 1.25, documentCentroid: end))

        XCTAssertEqual(pinch.sourceAnchor, CGPoint(x: 1400, y: 800))
        XCTAssertEqual(result.scale, 1.125, accuracy: 1e-6)
        XCTAssertEqual(result.origin, CGPoint(x: -375, y: -300))
        let projected = result.documentPoint(forSourcePoint: pinch.sourceAnchor)
        XCTAssertEqual(projected.x, end.x, accuracy: 1e-6)
        XCTAssertEqual(projected.y, end.y, accuracy: 1e-6)
    }

    func test_zoomOutToFill_keepsTrackingOnTheUnconstrainedAxis() throws {
        let pinch = try makePinch()
        let result = try XCTUnwrap(pinch.transform(relativeScale: 0.5, documentCentroid: end))

        XCTAssertEqual(result.scale, 0.81, accuracy: 1e-6)
        XCTAssertEqual(result.origin.x, 0, accuracy: 1e-6)
        XCTAssertEqual(result.origin.y, -48, accuracy: 1e-6)
        let projected = result.documentPoint(forSourcePoint: pinch.sourceAnchor)
        XCTAssertEqual(projected.x, 1134, accuracy: 1e-6)
        XCTAssertEqual(projected.y, end.y, accuracy: 1e-6)
    }

    func test_translationStopsAtAllFourEdges() throws {
        let pinch = try makePinch()
        let leftTop = try XCTUnwrap(pinch.transform(
            relativeScale: 1, documentCentroid: CGPoint(x: 3000, y: 1200)
        ))
        let rightBottom = try XCTUnwrap(pinch.transform(relativeScale: 1, documentCentroid: .zero))
        XCTAssertEqual(leftTop.origin, .zero)
        XCTAssertEqual(rightBottom.origin, CGPoint(x: -360, y: -450))
    }

    func test_fillCentersWidePhotoAndCoversFractionalEdges() throws {
        let wide = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 5000, height: 1500)))
        XCTAssertEqual(wide.scale, 0.9, accuracy: 1e-6)
        XCTAssertEqual(wide.origin, CGPoint(x: -630, y: 0))

        for size in [source, CGSize(width: 3210, height: 1700), CGSize(width: 1500, height: 5000)] {
            let photo = try XCTUnwrap(PhotoTransform(filling: size))
            let corner = photo.documentPoint(forSourcePoint: CGPoint(x: size.width, y: size.height))
            XCTAssertLessThanOrEqual(photo.origin.x, 0)
            XCTAssertLessThanOrEqual(photo.origin.y, 0)
            XCTAssertGreaterThanOrEqual(corner.x, CGFloat(Carousel.width))
            XCTAssertGreaterThanOrEqual(corner.y, CGFloat(Carousel.height))
        }
    }

    func test_reversingAfterClamp_usesOriginalGestureSnapshot() throws {
        let pinch = try makePinch()
        let target = CGPoint(x: 1200.25, y: 600.75)
        let direct = try XCTUnwrap(pinch.transform(relativeScale: 1.125, documentCentroid: target))
        var preview = try XCTUnwrap(pinch.transform(relativeScale: 0.2, documentCentroid: .zero))
        XCTAssertNotEqual(preview, direct)
        preview = try XCTUnwrap(pinch.transform(relativeScale: 1.125, documentCentroid: target))
        XCTAssertEqual(preview, direct)
        XCTAssertEqual(preview.documentPoint(forSourcePoint: pinch.sourceAnchor), target)
        XCTAssertEqual(pinch.initial.scale, 0.9)
        XCTAssertEqual(pinch.initial.origin, CGPoint(x: -180, y: -180))
    }

    func test_invalidInputs_doNotProduceAPreview() throws {
        XCTAssertNil(PhotoTransform(filling: .zero))
        XCTAssertNil(PhotoTransform(sourceSize: source, scale: 0.5, origin: .zero))
        let pinch = try makePinch()
        for scale in [CGFloat.zero, -1, .nan, .infinity, .greatestFiniteMagnitude] {
            XCTAssertNil(pinch.transform(relativeScale: scale, documentCentroid: end))
        }
        let invalid = CGPoint(x: CGFloat.nan, y: 100)
        XCTAssertNil(PhotoTransform.Pinch(initial: pinch.initial, documentCentroid: invalid))
        XCTAssertNil(pinch.transform(relativeScale: 1, documentCentroid: invalid))
    }
}
