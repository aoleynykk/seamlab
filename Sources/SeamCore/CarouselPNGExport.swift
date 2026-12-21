#if canImport(CoreGraphics) && canImport(ImageIO)
import CoreGraphics
import Foundation
import ImageIO

/// One immutable, upright image and its placement in the three-slide document.
public struct CarouselPNGExport: Sendable {
    public struct Difference: Equatable, Sendable {
        public fileprivate(set) var pixels = 0
        public fileprivate(set) var columns: Set<Int> = []
    }

    public enum Failure: Error {
        case invalidSource, invalidTiles, bitmap, encoding, mismatch(Difference)
    }

    /// Keep this object alive until the share sheet has finished reading its URLs.
    public final class Files: Sendable {
        public let urls: [URL]
        private let directory: URL

        fileprivate init() throws {
            let folder = FileManager.default.temporaryDirectory
                .appendingPathComponent("SeamLab-" + UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            directory = folder
            urls = Carousel.columns.indices.map {
                folder.appendingPathComponent(String(format: "slide-%02d.png", $0 + 1))
            }
        }

        deinit { try? FileManager.default.removeItem(at: directory) }
    }

    private let source: CGImage
    private let photo: PhotoTransform

    public init(source: CGImage, photo: PhotoTransform) throws {
        guard photo.sourceSize == CGSize(width: source.width, height: source.height) else {
            throw Failure.invalidSource
        }
        self.source = source
        self.photo = photo
    }

    /// Runs outside the main actor. Partial files are scoped to this attempt.
    public func writeVerified() async throws -> Files {
        try Task.checkCancellation()
        let files = try Files()
        for (columns, url) in zip(Carousel.columns, files.urls) {
            try Task.checkCancellation()
            try autoreleasepool {
                let tile = try bitmap(width: columns.count)
                // The bitmap context has a bottom-left origin. Translate the global
                // document by one integer slice offset, keeping the source fractional.
                tile.translateBy(x: -CGFloat(columns.lowerBound), y: 0)
                let placed = photo.documentRect(forSourceRect: CGRect(origin: .zero, size: photo.sourceSize))
                tile.draw(source, in: CGRect(x: placed.minX, y: CGFloat(Carousel.height) - placed.maxY,
                                              width: placed.width, height: placed.height))
                guard let image = tile.makeImage(),
                      let target = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)
                else { throw Failure.encoding }
                CGImageDestinationAddImage(target, image, nil)
                guard CGImageDestinationFinalize(target) else { throw Failure.encoding }
            }
        }
        let difference = try compare(files.urls)
        guard difference.pixels == 0 else { throw Failure.mismatch(difference) }
        try Task.checkCancellation()
        return files
    }

    /// Independently draw the source once across the full document. Compare the
    /// saved PNGs in order, including the outer edges and both sides of each cut.
    public func compare(_ urls: [URL]) throws -> Difference {
        guard urls.count == Carousel.count else { throw Failure.invalidTiles }
        try Task.checkCancellation()
        let reference = try bitmap(width: Carousel.width)
        reference.translateBy(x: photo.origin.x, y: CGFloat(Carousel.height) - photo.origin.y)
        reference.scaleBy(x: photo.scale, y: photo.scale)
        reference.draw(source, in: CGRect(x: 0, y: -photo.sourceSize.height,
                                          width: photo.sourceSize.width, height: photo.sourceSize.height))
        guard let expected = reference.data else { throw Failure.bitmap }
        var result = Difference()
        for (columns, url) in zip(Carousel.columns, urls) {
            try Task.checkCancellation()
            try autoreleasepool {
                guard let input = CGImageSourceCreateWithURL(url as CFURL, nil),
                      CGImageSourceGetType(input) as String? == "public.png",
                      let image = CGImageSourceCreateImageAtIndex(input, 0, nil),
                      image.width == columns.count, image.height == Carousel.height
                else { throw Failure.invalidTiles }
                let tile = try bitmap(width: columns.count)
                tile.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                guard let actual = tile.data else { throw Failure.bitmap }
                for y in 0..<Carousel.height {
                    if y.isMultiple(of: 64) { try Task.checkCancellation() }
                    let lhs = expected.advanced(by: y * reference.bytesPerRow + columns.lowerBound * 4)
                    let rhs = actual.advanced(by: y * tile.bytesPerRow)
                    if memcmp(lhs, rhs, columns.count * 4) == 0 { continue }
                    for x in 0..<columns.count where
                        lhs.load(fromByteOffset: x * 4, as: UInt32.self) !=
                        rhs.load(fromByteOffset: x * 4, as: UInt32.self) {
                        result.pixels += 1
                        result.columns.insert(columns.lowerBound + x)
                    }
                }
            }
        }
        return result
    }

    private func bitmap(width: Int) throws -> CGContext {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: Carousel.height,
                bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
        else { throw Failure.bitmap }
        context.setBlendMode(.copy)
        context.interpolationQuality = .high
        return context
    }
}
#endif
