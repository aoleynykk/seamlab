#if canImport(CoreGraphics) && canImport(ImageIO)
import CoreGraphics
import ImageIO
import XCTest
import SeamCore
import SeamSamples

final class CarouselPNGExportTests: XCTestCase {
    private let canvas = CGSize(width: 3240, height: 1350)

    func testIdentityMatchesEveryFixturePixelAndReleasesFiles() async throws {
        let source = try Calibration.load("panorama")
        let export = try CarouselPNGExport(source: source, photo: XCTUnwrap(PhotoTransform(filling: canvas)))
        var files: CarouselPNGExport.Files? = try await export.writeVerified()
        let urls = try XCTUnwrap(files?.urls)
        XCTAssertEqual(urls.map(\.lastPathComponent), ["slide-01.png", "slide-02.png", "slide-03.png"])
        for (url, name) in zip(urls, Calibration.correct) {
            let input = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
            let image = try XCTUnwrap(CGImageSourceCreateImageAtIndex(input, 0, nil))
            XCTAssertEqual(image.width, 1080)
            XCTAssertEqual(image.height, 1350)
            XCTAssertEqual(try Calibration.rgba(image), try Calibration.rgba(Calibration.load(name)))
        }
        files = nil
        XCTAssertFalse(FileManager.default.fileExists(atPath: urls[0].deletingLastPathComponent().path))
    }

    func testFractionalCropAndAppliedHorizontalShiftMatchOneFullRender() async throws {
        let source = try Calibration.load("panorama")
        for dx in [0.0, -72.0] {
            let photo = try XCTUnwrap(PhotoTransform(sourceSize: canvas, scale: 1.28375,
                origin: CGPoint(x: -235.625 + dx, y: -107.375)))
            let export = try CarouselPNGExport(source: source, photo: photo)
            let files = try await export.writeVerified()
            XCTAssertEqual(files.urls.count, 3)
            let identity = try CarouselPNGExport(source: source, photo: XCTUnwrap(PhotoTransform(filling: canvas)))
            XCTAssertGreaterThan(try identity.compare(files.urls).pixels, 0)
        }
    }

    func testSlicedCanvasMatchesSeparateTileDrawsForMeasuredCrop() async throws {
        let source = try Calibration.load("panorama")
        let photo = try XCTUnwrap(PhotoTransform(sourceSize: canvas, scale: 1.8299672463343217,
            origin: CGPoint(x: -1442.7785900171457, y: -541.0982430016642)))
        let export = try CarouselPNGExport(source: source, photo: photo)
        let files = try await export.writeVerified()
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        XCTAssertEqual(files.urls.count, 3)
        for (index, url) in files.urls.enumerated() {
            // Reproduce the previous tile-local draw independently of the slice ranges.
            let tile = try XCTUnwrap(CGContext(data: nil, width: 1080, height: 1350,
                bitsPerComponent: 8, bytesPerRow: 1080 * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            tile.setBlendMode(.copy)
            tile.interpolationQuality = .high
            tile.translateBy(x: -CGFloat(index * 1080), y: 0)
            let height = canvas.height * photo.scale
            tile.draw(source, in: CGRect(x: photo.origin.x, y: canvas.height - (photo.origin.y + height),
                                         width: canvas.width * photo.scale, height: height))
            let input = try XCTUnwrap(CGImageSourceCreateWithURL(url as CFURL, nil))
            let actual = try XCTUnwrap(CGImageSourceCreateImageAtIndex(input, 0, nil))
            let expected = try XCTUnwrap(tile.makeImage())
            XCTAssertEqual(try Calibration.rgba(actual), try Calibration.rgba(expected), url.lastPathComponent)
        }
    }

    func testFaultReportsGlobalColumnAndAnIntentionalStripeIsValid() async throws {
        let fill = try XCTUnwrap(PhotoTransform(filling: canvas))
        let reference = try CarouselPNGExport(source: Calibration.load("panorama"), photo: fill)
        let striped = try CarouselPNGExport(source: Calibration.join(Calibration.damaged), photo: fill)
        let files = try await striped.writeVerified()
        let diff = try reference.compare(files.urls)
        XCTAssertEqual(diff.pixels, 1350)
        XCTAssertEqual(diff.columns, [1079])
    }

    func testMissingWrongSizeAndReorderedTiles() throws {
        let fill = try XCTUnwrap(PhotoTransform(filling: canvas))
        XCTAssertThrowsError(try CarouselPNGExport(source: Calibration.load("slide-01"), photo: fill))
        let export = try CarouselPNGExport(source: Calibration.load("panorama"), photo: fill)
        var urls = try Calibration.correct.map { try Fixtures.url($0) }
        XCTAssertThrowsError(try export.compare(Array(urls.prefix(2))))
        urls.swapAt(1, 2)
        XCTAssertEqual(try export.compare(urls).pixels, 224326)
        urls[0] = try Fixtures.url("panorama")
        XCTAssertThrowsError(try export.compare(urls))
    }

    func testCancelledAttemptProducesNoFiles() async throws {
        let export = try CarouselPNGExport(source: Calibration.load("panorama"),
                                           photo: XCTUnwrap(PhotoTransform(filling: canvas)))
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await export.writeVerified()
        }
        do {
            _ = try await task.value
            XCTFail("Cancelled export returned files")
        } catch is CancellationError {}
    }
}
#endif
