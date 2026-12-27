#if canImport(UIKit)
import UIKit
import XCTest
import SeamCore
@testable import SeamUI

final class ImportedPhotoPreviewTests: XCTestCase {
    @MainActor
    func testPortraitPreviewSamplesTheUprightOriginalAtFillAndAfterPan() throws {
        let image = try XCTUnwrap(UIGraphicsImageRenderer(size: CGSize(width: 30, height: 40)).image {
            $0.fill(CGRect(x: 0, y: 0, width: 30, height: 40))
        }.cgImage)
        let fill = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 6048, height: 8064)))
        var framing = PhotoFraming(fill: fill)
        let preview = PhotoPreview(frame: .zero)
        let document = CGRect(x: 0, y: 0, width: 3240, height: 1350)
        preview.display(image, photo: framing.photo, documentRect: document)
        let rect = preview.photoLayer.contentsRect
        XCTAssertEqual(rect.width, 1, accuracy: 1e-6)
        XCTAssertEqual(rect.height, 1350.0 / 4320.0, accuracy: 1e-6)
        XCTAssertEqual(rect.midY, 0.5, accuracy: 1e-6)
        framing.handle(.pan(.began, translation: .zero))
        framing.handle(.pan(.ended, translation: CGPoint(x: 0, y: 5000)))
        preview.display(image, photo: framing.photo, documentRect: document)
        XCTAssertEqual(preview.photoLayer.contentsRect.minY, 0, accuracy: 1e-6)
        XCTAssertEqual(framing.exportPhoto?.sourceSize, fill.sourceSize)
    }
}
#endif
