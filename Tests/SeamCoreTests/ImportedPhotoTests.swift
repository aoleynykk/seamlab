#if canImport(CoreGraphics) && canImport(ImageIO)
import CoreGraphics
import ImageIO
import XCTest
import SeamSamples
@testable import SeamCore

final class ImportedPhotoTests: XCTestCase {
    private func fixture(width: Int = 96, height: Int = 64, orientation: Int, type: String = "public.jpeg") throws -> URL {
        let context = try XCTUnwrap(CGContext(data: nil, width: width, height: height,
            bitsPerComponent: 8, bytesPerRow: width * 4,
            space: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        // Top row red/green, bottom row blue/yellow, before orientation.
        for (index, rgb) in [(1, 0, 0), (0, 1, 0), (0, 0, 1), (1, 1, 0)].enumerated() {
            context.setFillColor(red: CGFloat(rgb.0), green: CGFloat(rgb.1), blue: CGFloat(rgb.2), alpha: 1)
            context.fill(CGRect(x: index % 2 * width / 2, y: (1 - index / 2) * height / 2,
                                width: width / 2, height: height / 2))
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let output = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, type as CFString, 1, nil))
        CGImageDestinationAddImage(output, try XCTUnwrap(context.makeImage()),
                                   [kCGImagePropertyOrientation: orientation] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(output))
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func corners(_ image: CGImage) throws -> [Int] {
        let bytes = try Calibration.rgba(image)
        return [image.height / 4, image.height * 3 / 4].flatMap { y in
            [image.width / 4, image.width * 3 / 4].map { x in
                let i = (y * image.width + x) * 4
                return (bytes[i] > 128 ? 4 : 0) + (bytes[i + 1] > 128 ? 2 : 0) + (bytes[i + 2] > 128 ? 1 : 0)
            }
        }
    }

    func testAllEXIFOrientationsAndMirrorsProduceUprightSourceCoordinates() async throws {
        let expected = [[4,2,1,6], [2,4,6,1], [6,1,2,4], [1,6,4,2],
                        [4,1,2,6], [1,4,6,2], [6,2,1,4], [2,6,4,1]]
        for orientation in 1...8 {
            let photo = try await ImportedPhoto.load(copying: fixture(orientation: orientation))
            let size = orientation < 5 ? CGSize(width: 96, height: 64) : CGSize(width: 64, height: 96)
            XCTAssertEqual(photo.sourceSize, size)
            XCTAssertEqual(CGSize(width: photo.preview.width, height: photo.preview.height), size)
            XCTAssertEqual(try corners(photo.preview), expected[orientation - 1], "EXIF \(orientation)")
            // Check EXIF geometry before either rendering path interpolates.
            let input = try XCTUnwrap(CGImageSourceCreateWithURL(photo.originalURL as CFURL, nil))
            let stored = try XCTUnwrap(CGImageSourceCreateImageAtIndex(input, 0, nil))
            let bitmap = try XCTUnwrap(CGContext(data: nil, width: Int(size.width), height: Int(size.height),
                bitsPerComponent: 8, bytesPerRow: 4 * Int(size.width),
                space: XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB)),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            let exif = try XCTUnwrap(CGImagePropertyOrientation(rawValue: UInt32(orientation)))
            exif.draw(stored, in: CGRect(origin: .zero, size: size), on: bitmap)
            let upright = try XCTUnwrap(bitmap.makeImage())
            XCTAssertEqual(try Calibration.rgba(upright), try Calibration.rgba(photo.preview), "EXIF \(orientation)")

            let fill = try XCTUnwrap(PhotoTransform(filling: size))
            let files = try await photo.writeVerified(photo: fill)
            let colors = expected[orientation - 1]
            for (index, column) in [(0, 0), (2, 1)] {
                let input = try XCTUnwrap(CGImageSourceCreateWithURL(files.urls[index] as CFURL, nil))
                let tile = try XCTUnwrap(CGImageSourceCreateImageAtIndex(input, 0, nil))
                XCTAssertEqual(try corners(tile), [colors[column], colors[column], colors[column+2], colors[column+2]])
            }
        }
    }

    func testExportUsesOwnedOriginalAfterPickerFileExpiresAndReleasesIt() async throws {
        let url = try fixture(width: 1350, height: 3240, orientation: 6)
        var asset: ImportedPhoto? = try await ImportedPhoto.load(copying: url)
        try FileManager.default.removeItem(at: url)
        let copy = try XCTUnwrap(asset?.originalURL)
        XCTAssertEqual(asset?.sourceSize, CGSize(width: 3240, height: 1350))
        XCTAssertEqual(asset?.preview.width, 2048)
        let fill = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 3240, height: 1350)))
        let files = try await asset?.writeVerified(photo: fill)
        asset = nil
        XCTAssertFalse(FileManager.default.fileExists(atPath: copy.path))
        let urls = try XCTUnwrap(files?.urls)
        XCTAssertEqual(urls.count, 3)
        for (index, expected) in [(0, [1,1,6,6]), (2, [4,4,2,2])] {
            let input = try XCTUnwrap(CGImageSourceCreateWithURL(urls[index] as CFURL, nil))
            let tile = try XCTUnwrap(CGImageSourceCreateImageAtIndex(input, 0, nil))
            XCTAssertEqual(try corners(tile), expected)
        }
    }

    func testHEICPortraitWithFractionalPlacement() async throws {
        let types = CGImageDestinationCopyTypeIdentifiers() as? [String] ?? []
        try XCTSkipUnless(types.contains("public.heic"), "HEIC encoder unavailable")
        let url = try fixture(width: 640, height: 480, orientation: 6, type: "public.heic")
        let asset = try await ImportedPhoto.load(copying: url)
        XCTAssertEqual(asset.sourceSize, CGSize(width: 480, height: 640))
        XCTAssertEqual(try corners(asset.preview), [1,4,6,2])
        let photo = try XCTUnwrap(PhotoTransform(sourceSize: asset.sourceSize, scale: 7.125,
                                                  origin: CGPoint(x: -73.25, y: -1602.875)))
        let files = try await asset.writeVerified(photo: photo)
        XCTAssertEqual(files.urls.count, 3)
    }

    func testInvalidInputAndCancellationLeaveTheProviderFileIntact() async throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let data = Data("Invalid photo".utf8)
        try data.write(to: url)
        do {
            _ = try await ImportedPhoto.load(copying: url)
            XCTFail("Accepted invalid image data")
        } catch ImportedPhoto.Failure.unreadableImage {}
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await ImportedPhoto.load(copying: url)
        }
        do {
            _ = try await task.value
            XCTFail("Cancelled import returned an image")
        } catch is CancellationError {}
        XCTAssertEqual(try Data(contentsOf: url), data)
    }
}
#endif
