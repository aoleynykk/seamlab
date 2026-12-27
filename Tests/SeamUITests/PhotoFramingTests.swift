#if canImport(UIKit)
import UIKit
import XCTest
import SeamCore
@testable import SeamUI

final class PhotoFramingTests: XCTestCase {
    private let size = CGSize(width: 3240, height: 1350)
    private let center = CGPoint(x: 1620, y: 675)

    private func zoomed() throws -> PhotoFraming {
        var edit = PhotoFraming(fill: try XCTUnwrap(PhotoTransform(filling: size)))
        edit.handle(.pinch(.began, scale: 1, centroid: center, panTranslation: .zero))
        edit.handle(.pinch(.changed, scale: 2, centroid: center, panTranslation: .zero))
        edit.handle(.pinch(.ended, scale: 2, centroid: nil, panTranslation: .zero))
        return edit
    }

    func test_protectionPreviewIsNonDestructiveAndUndoRestoresTheExactCrop() throws {
        var edit = try zoomed()
        let original = edit.photo
        let point = CGPoint(x: 1080, y: 675)
        edit.toggleMark(at: point)
        let mark = try XCTUnwrap(edit.marks.first)
        XCTAssertEqual(edit.protection, .shift(-102))
        edit.previewShift()
        let preview = try XCTUnwrap(edit.preview)
        XCTAssertNil(edit.exportPhoto)
        XCTAssertEqual(edit.photo, original)
        XCTAssertEqual(preview.documentRect(forSourceRect: mark).maxX, 1068)
        XCTAssertEqual(preview.origin.y, original.origin.y)
        XCTAssertFalse(edit.canUndo)
        edit.applyShift()
        XCTAssertEqual(edit.exportPhoto, preview)
        XCTAssertNil(edit.preview)
        XCTAssertEqual(edit.photo, preview)
        XCTAssertEqual(edit.protection, .clear)
        edit.undo()
        XCTAssertEqual(edit.exportPhoto, original)
        XCTAssertEqual(edit.photo, original)
        XCTAssertEqual(edit.marks, [mark])
        edit.toggleMark(at: point)
        XCTAssertTrue(edit.marks.isEmpty)
    }

    func test_ignorePreservesPreviousEditAndMarksFollowTheSource() throws {
        var edit = try zoomed()
        let original = edit.photo
        edit.toggleMark(at: CGPoint(x: 2160, y: 675))
        edit.previewShift()
        edit.ignoreShift()
        XCTAssertEqual(edit.photo, original)
        XCTAssertNil(edit.preview)
        XCTAssertNil(edit.protection)
        edit.undo()
        let mark = try XCTUnwrap(edit.marks.first)
        XCTAssertEqual(edit.photo.documentRect(forSourceRect: mark).midX, 1890)
        XCTAssertEqual(edit.protection, .clear)
        edit.clearMarks()
        XCTAssertNil(edit.protection)
    }

    func test_markAtFillCannotOfferAnUncoveredShift() throws {
        var edit = PhotoFraming(fill: try XCTUnwrap(PhotoTransform(filling: size)))
        edit.toggleMark(at: CGPoint(x: 1080, y: 675))
        XCTAssertEqual(edit.protection, .blocked)
        edit.previewShift()
        XCTAssertNil(edit.preview)
        XCTAssertFalse(edit.canUndo)
    }

    func testFaceAndManualMarkUseBothCutsAndShareOneUndoableEdit() throws {
        let fill = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 3520, height: 1350)))
        var edit = PhotoFraming(fill: fill)
        let face = CGRect(x: 1180, y: 500, width: 100, height: 90)
        edit.installFaces([face])
        XCTAssertEqual(edit.protection, .shift(52))
        edit.toggleMark(at: CGPoint(x: 2030, y: 600))
        let marks = edit.marks
        XCTAssertEqual(edit.protection, .shift(-72))
        edit.previewShift()
        edit.toggleFaceProtection()
        XCTAssertEqual(edit.faces, [face])
        XCTAssertNil(edit.exportPhoto)
        edit.applyShift()
        XCTAssertEqual(edit.photo.origin.x, -212)
        XCTAssertEqual(edit.protection, .clear)
        edit.undo()
        XCTAssertEqual(edit.exportPhoto, fill)
        edit.toggleFaceProtection()
        XCTAssertTrue(edit.faces.isEmpty)
        XCTAssertEqual(edit.marks, marks)
        XCTAssertEqual(edit.protection, .clear)
        edit.toggleFaceProtection()
        XCTAssertEqual(edit.faces, [face])
        edit.clearMarks()
        XCTAssertEqual(edit.protection, .shift(52))
        edit.ignoreShift()
        XCTAssertNil(edit.protection)
        XCTAssertEqual(edit.exportPhoto, fill)
    }

    func testLateFacesInvalidateOnlyAnUnsafeManualPreview() throws {
        let fill = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 3520, height: 1350)))
        var edit = PhotoFraming(fill: fill)
        edit.toggleMark(at: CGPoint(x: 1130, y: 500))
        edit.previewShift()
        let pending = try XCTUnwrap(edit.preview)
        var safe = edit
        safe.installFaces([CGRect(x: 500, y: 500, width: 80, height: 90)])
        XCTAssertEqual(safe.preview, pending)
        edit.installFaces([CGRect(x: 2190, y: 500, width: 70, height: 90)])
        XCTAssertNil(edit.preview)
        edit.applyShift()
        XCTAssertEqual(edit.exportPhoto, fill)
        XCTAssertFalse(edit.canUndo)
        XCTAssertEqual(edit.marks.count, 1)
        XCTAssertEqual(edit.protection, .shift(122))
    }

    func testFacesSurvivePinchCancellationAndReprojectWithoutAnotherScan() throws {
        let fill = try XCTUnwrap(PhotoTransform(filling: size))
        var edit = PhotoFraming(fill: fill)
        let face = CGRect(x: 1040, y: 600, width: 100, height: 80)
        edit.handle(.pinch(.began, scale: 1, centroid: center, panTranslation: .zero))
        edit.installFaces([face])
        XCTAssertNil(edit.protection)
        edit.handle(.cancel)
        XCTAssertEqual(edit.protection, .blocked)
        edit.handle(.pinch(.began, scale: 1, centroid: center, panTranslation: .zero))
        edit.handle(.pinch(.ended, scale: 2, centroid: center, panTranslation: .zero))
        XCTAssertEqual(edit.protection, .clear)
        XCTAssertEqual(edit.photo.documentRect(forSourceRect: face).minX, 460)
        edit.handle(.pan(.began, translation: .zero))
        edit.handle(.pan(.ended, translation: CGPoint(x: -500, y: 0)))
        XCTAssertEqual(edit.protection, .cropped)
        edit.reset()
        XCTAssertEqual(edit.faces, [face])
        XCTAssertEqual(edit.protection, .blocked)
    }

    func test_panUsesTotalTranslationAndRespectsFillAtBothExtremes() throws {
        var edit = try zoomed()
        edit.handle(.pan(.began, translation: CGPoint(x: 50, y: 0)))
        XCTAssertNil(edit.exportPhoto)
        edit.handle(.pan(.changed, translation: CGPoint(x: 100.5, y: -31.25)))
        XCTAssertEqual(edit.photo.origin, CGPoint(x: -1519.5, y: -706.25))
        edit.handle(.pan(.changed, translation: CGPoint(x: 5000, y: 5000)))
        XCTAssertEqual(edit.photo.origin, .zero)
        edit.handle(.pan(.ended, translation: CGPoint(x: -5000, y: -5000)))
        XCTAssertEqual(edit.photo.origin, CGPoint(x: -3240, y: -1350))
        edit.reset()
        edit.handle(.pan(.began, translation: .zero))
        edit.handle(.pan(.ended, translation: CGPoint(x: 100, y: -30)))
        XCTAssertEqual(edit.photo.origin, .zero)
    }

    func test_panPinchPanTracksCenterOnceAndUndoesAsOneEdit() throws {
        var edit = try zoomed()
        let original = edit.photo
        XCTAssertEqual(edit.faceScanTransform, original)
        edit.handle(.pan(.began, translation: CGPoint(x: 100, y: 0)))
        XCTAssertNil(edit.faceScanTransform)
        let anchor = edit.photo.sourcePoint(forDocumentPoint: center)
        edit.handle(.pinch(.began, scale: 1, centroid: center, panTranslation: .zero))
        let translation = CGPoint(x: 180, y: 50)
        let moved = CGPoint(x: 1700, y: 725)
        edit.handle(.pinch(.changed, scale: 1.25, centroid: moved, panTranslation: translation))
        edit.handle(.pan(.changed, translation: translation))
        XCTAssertEqual(edit.photo.documentPoint(forSourcePoint: anchor), moved)
        let lastTwoFingerFrame = edit.photo
        edit.handle(.pinch(.ended, scale: 1.25, centroid: nil, panTranslation: translation))
        XCTAssertNil(edit.faceScanTransform)
        edit.handle(.pan(.changed, translation: translation))
        XCTAssertEqual(edit.photo, lastTwoFingerFrame)
        edit.handle(.pan(.ended, translation: CGPoint(x: 210, y: 50)))
        XCTAssertEqual(edit.faceScanTransform, edit.photo)
        XCTAssertEqual(edit.photo.origin.x, lastTwoFingerFrame.origin.x + 30)
        edit.undo()
        XCTAssertEqual(edit.faceScanTransform, original)
        XCTAssertEqual(edit.photo, original)
        XCTAssertFalse(edit.canUndo)
    }

    func test_cancellingEitherRecognizerRestoresTheWholeEditAndPriorUndo() throws {
        for cancellation in [PhotoGesture.pan(.cancelled, translation: .zero),
                             .pinch(.cancelled, scale: 1, centroid: nil, panTranslation: .zero),
                             .cancel] {
            var edit = try zoomed()
            let original = edit.photo
            edit.handle(.pan(.began, translation: CGPoint(x: 100, y: 0)))
            edit.handle(.pinch(.began, scale: 1.5, centroid: center, panTranslation: .zero))
            XCTAssertNotEqual(edit.photo, original)
            edit.handle(cancellation)
            edit.handle(.pan(.ended, translation: .zero))
            edit.handle(.pinch(.ended, scale: 1.5, centroid: nil, panTranslation: .zero))
            XCTAssertEqual(edit.photo, original)
            edit.undo()
            XCTAssertEqual(edit.photo, PhotoTransform(filling: size))
        }
    }

    func test_viewportPaddingAndScaleDoNotChangeTheDocumentEdit() throws {
        for width in [CGFloat(324), 648] {
            let bounds = CGRect(x: 11, y: 17, width: width + 36, height: width * 1350 / 3240)
            let layout = try XCTUnwrap(OverviewLayout(bounds: bounds, imageSize: size))
            let point = layout.documentPoint(CGPoint(x: bounds.midX, y: bounds.midY))
            let delta = layout.documentTranslation(CGPoint(x: width / 10, y: -width / 20))
            XCTAssertEqual(point, center)
            var edit = try zoomed()
            edit.handle(.pan(.began, translation: .zero))
            edit.handle(.pan(.ended, translation: delta))
            XCTAssertEqual(edit.photo.origin, CGPoint(x: -1296, y: -837))
        }
    }

    @MainActor
    func test_overviewAndDetailSampleTheSamePhotoAtTheSeam() async throws {
        let image = try XCTUnwrap(UIGraphicsImageRenderer(size: CGSize(width: 24, height: 10)).image { _ in }.cgImage)
        let overview = SeamOverviewView(frame: CGRect(x: 0, y: 0, width: 324, height: 135))
        let detail = PhotoPreview(frame: CGRect(x: 0, y: 0, width: 192, height: 96))
        let photo = try zoomed().photo
        let window = CGRect(x: 1032, y: 716, width: 96, height: 48)
        overview.display(image, photo: photo, selectedIndex: 0)
        detail.display(image, photo: photo, documentRect: window)
        let full = overview.photoLayer.contentsRect
        let sample = detail.photoLayer.contentsRect
        XCTAssertEqual(full, CGRect(x: 0.25, y: 0.25, width: 0.5, height: 0.5))
        XCTAssertEqual(sample.midX, full.minX + full.width / 3, accuracy: 1e-6)
        XCTAssertEqual(sample.midY, full.minY + full.height * 740 / 1350, accuracy: 1e-6)
        XCTAssertEqual(sample.width * size.width, 48, accuracy: 1e-6)
        XCTAssertEqual(sample.height * size.height, 24, accuracy: 1e-6)
    }
}
#endif
