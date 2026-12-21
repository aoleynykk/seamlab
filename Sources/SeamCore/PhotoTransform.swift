#if canImport(CoreGraphics)
import CoreGraphics
#else
import Foundation
#endif

/// An upright photo in the three-slide document. Both spaces start at the top left,
/// with x increasing right and y down. Scale source pixels, then add the document origin.
public struct PhotoTransform: Equatable, Sendable {
    public let sourceSize: CGSize
    public let scale: CGFloat
    public let origin: CGPoint

    private static let width = CGFloat(Carousel.width)
    private static let height = CGFloat(Carousel.height)

    private static func fillScale(for size: CGSize) -> CGFloat {
        let scale = max(width / size.width, height / size.height)
        // Division can round down just enough to leave the limiting edge short.
        if size.width * scale < width || size.height * scale < height {
            return scale.nextUp
        }
        return scale
    }

    /// Start at the smallest centered scale that covers the entire document.
    public init?(filling sourceSize: CGSize) {
        guard sourceSize.width > 0, sourceSize.height > 0 else { return nil }
        let scale = Self.fillScale(for: sourceSize)
        let x = (Self.width - sourceSize.width * scale) / 2
        let y = (Self.height - sourceSize.height * scale) / 2
        self.init(sourceSize: sourceSize, scale: scale, origin: CGPoint(x: x, y: y))
    }

    /// Reject undersized photos and constrain translation separately on each axis.
    public init?(sourceSize: CGSize, scale: CGFloat, origin: CGPoint) {
        let width = sourceSize.width * scale
        let height = sourceSize.height * scale
        guard scale.isFinite, scale > 0, origin.x.isFinite, origin.y.isFinite,
              width.isFinite, width >= Self.width, height.isFinite, height >= Self.height
        else { return nil }
        self.sourceSize = sourceSize
        self.scale = scale
        self.origin = CGPoint(x: min(0, max(Self.width - width, origin.x)),
                              y: min(0, max(Self.height - height, origin.y)))
    }

    public func documentPoint(forSourcePoint point: CGPoint) -> CGPoint {
        CGPoint(x: point.x * scale + origin.x, y: point.y * scale + origin.y)
    }

    public func sourcePoint(forDocumentPoint point: CGPoint) -> CGPoint {
        CGPoint(x: (point.x - origin.x) / scale, y: (point.y - origin.y) / scale)
    }

    /// Capture once at gesture start. On cancellation, restore `initial` exactly.
    public struct Pinch: Sendable {
        public let initial: PhotoTransform
        public let sourceAnchor: CGPoint

        public init?(initial: PhotoTransform, documentCentroid: CGPoint) {
            let anchor = initial.sourcePoint(forDocumentPoint: documentCentroid)
            guard anchor.x.isFinite, anchor.y.isFinite else { return nil }
            self.initial = initial
            self.sourceAnchor = anchor
        }

        /// Both the scale multiplier and the anchor refer to the start of the gesture.
        public func transform(relativeScale: CGFloat, documentCentroid: CGPoint) -> PhotoTransform? {
            guard relativeScale.isFinite, relativeScale > 0 else { return nil }
            let scale = max(initial.scale * relativeScale, PhotoTransform.fillScale(for: initial.sourceSize))
            let origin = CGPoint(x: documentCentroid.x - sourceAnchor.x * scale,
                                 y: documentCentroid.y - sourceAnchor.y * scale)
            return PhotoTransform(sourceSize: initial.sourceSize, scale: scale, origin: origin)
        }
    }
}
