#if canImport(CoreGraphics) && canImport(ImageIO)
import CoreGraphics
import Foundation
import ImageIO

/// An owned copy of the picker representation and a bounded, upright editing image.
public final class ImportedPhoto: Sendable {
    public enum Failure: Error { case unreadableImage }
    public let preview: CGImage
    public let sourceSize: CGSize
    private let orientation: CGImagePropertyOrientation
    let originalURL: URL

    private init(url: URL, preview: CGImage, sourceSize: CGSize, orientation: CGImagePropertyOrientation) {
        self.orientation = orientation
        self.originalURL = url
        self.preview = preview
        self.sourceSize = sourceSize
    }

    deinit { try? FileManager.default.removeItem(at: originalURL) }

    /// The picker may invalidate its URL as soon as the transfer callback returns.
    public static func load(copying url: URL) async throws -> ImportedPhoto {
        try Task.checkCancellation()
        let manager = FileManager.default
        let copy = manager.temporaryDirectory.appendingPathComponent("SeamLab-" + UUID().uuidString)
        do {
            try manager.copyItem(at: url, to: copy)
            try Task.checkCancellation()
            let photo = try autoreleasepool {
                let source = try open(copy)
                let index = CGImageSourceGetPrimaryImageIndex(source)
                guard let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any],
                      let width = properties[kCGImagePropertyPixelWidth] as? Int,
                      let height = properties[kCGImagePropertyPixelHeight] as? Int,
                      width > 0, height > 0 else { throw Failure.unreadableImage }
                let raw = properties[kCGImagePropertyOrientation] as? UInt32 ?? 1
                let orientation = CGImagePropertyOrientation(rawValue: raw) ?? .up
                let size = orientation.swappingAxesIfNeeded(CGSize(width: width, height: height))
                let preview = try makePreview(source, maxEdge: min(2048, max(width, height)))
                return ImportedPhoto(url: copy, preview: preview, sourceSize: size, orientation: orientation)
            }
            try Task.checkCancellation()
            return photo
        } catch {
            try? manager.removeItem(at: copy)
            throw error
        }
    }

    /// Decode from the original only for the lifetime of this export attempt.
    public func writeVerified(photo: PhotoTransform) async throws -> CarouselPNGExport.Files {
        try Task.checkCancellation()
        // The image provider can read the file lazily during either draw.
        defer { withExtendedLifetime(self) {} }
        let snapshot = try autoreleasepool {
            let source = try Self.open(originalURL)
            let options = [kCGImageSourceShouldCache: false] as CFDictionary
            let index = CGImageSourceGetPrimaryImageIndex(source)
            guard let image = CGImageSourceCreateImageAtIndex(source, index, options)
            else { throw Failure.unreadableImage }
            return try CarouselPNGExport(source: image, photo: photo, orientation: orientation)
        }
        return try await snapshot.writeVerified()
    }

    private static func open(_ url: URL) throws -> CGImageSource {
        let options = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithURL(url as CFURL, options),
              CGImageSourceGetCount(source) > 0 else { throw Failure.unreadableImage }
        return source
    }

    private static func makePreview(_ source: CGImageSource, maxEdge: Int) throws -> CGImage {
        // Image I/O applies all eight EXIF transforms, including mirrored rotations.
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxEdge,
            kCGImageSourceShouldCacheImmediately: true
        ]
        let index = CGImageSourceGetPrimaryImageIndex(source)
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, index, options as CFDictionary)
        else { throw Failure.unreadableImage }
        return image
    }
}
#endif
