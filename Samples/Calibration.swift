#if canImport(CoreGraphics) && canImport(ImageIO)
import CoreGraphics
import Foundation
import ImageIO
import SeamCore

/// Known, upright, opaque sRGB PNGs only. The original and the tiles are separate files.
public enum Calibration {
    public static func load(_ name: String) throws -> CGImage {
        let url = try Fixtures.url(name)
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw Fixtures.Failure.decode(name)
        }
        return image
    }

    private static func surface(width: Int, height: Int) throws -> CGContext {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width * 4, space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue |
                            CGBitmapInfo.byteOrder32Big.rawValue) else {
            throw Fixtures.Failure.decode("sRGB surface")
        }
        context.interpolationQuality = .none
        context.setBlendMode(.copy)
        return context
    }

    /// Draw the saved PNGs in output space, without rescaling or spacing.
    /// This full allocation is a small calibration oracle, not the export pipeline.
    public static func join(_ names: [String]) throws -> CGImage {
        guard names.count == Carousel.count else { throw Fixtures.Failure.unexpectedDimensions }
        let target = try surface(width: Carousel.width, height: Carousel.height)
        for (name, range) in zip(names, Carousel.columns) {
            let image = try load(name)
            guard image.width == range.count, image.height == Carousel.height else {
                throw Fixtures.Failure.unexpectedDimensions
            }
            target.draw(image, in: CGRect(x: range.lowerBound, y: 0,
                                          width: range.count, height: Carousel.height))
        }
        guard let image = target.makeImage() else { throw Fixtures.Failure.decode("joined") }
        return image
    }

    public static let correct = ["slide-01", "slide-02", "slide-03"]
    public static let damaged = ["fault-01-right-1px", "slide-02", "slide-03"]

    /// Canonical RGBA for pixel tests, independent of source file compression or row padding.
    public static func rgba(_ image: CGImage) throws -> Data {
        let context = try surface(width: image.width, height: image.height)
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let data = context.data else { throw Fixtures.Failure.decode("pixels") }
        return Data(bytes: data, count: context.bytesPerRow * context.height)
    }
}
#endif
