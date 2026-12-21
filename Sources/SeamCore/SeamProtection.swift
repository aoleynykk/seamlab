#if canImport(CoreGraphics)
import CoreGraphics
#else
import Foundation
#endif

/// A horizontal edit is only offered if every marked detail will remain visible.
public enum SeamProtection: Equatable, Sendable {
    case clear
    case cropped
    case blocked
    case shift(Int)

    public static func evaluate(photo: PhotoTransform, sourceRegions: [CGRect]) -> Self {
        let width = CGFloat(Carousel.width)
        let canvas = CGRect(x: 0, y: 0, width: width, height: CGFloat(Carousel.height))
        var boxes: [ClosedRange<Int>] = []
        for region in sourceRegions {
            let rect = photo.documentRect(forSourceRect: region)
            guard !rect.isEmpty, canvas.contains(rect) else { return .cropped }
            // Enclose the mark and round photo coverage inward for an integer shift.
            boxes.append(Int(floor(rect.minX))...Int(ceil(rect.maxX)))
        }

        // A visible mark never needs to travel more than one canvas width.
        let left = max(-width, photo.origin.x)
        let right = min(2 * width, photo.origin.x + photo.sourceSize.width * photo.scale)
        guard let scene = SeamScene(photo: Int(ceil(left))...Int(floor(right)), regions: boxes),
              let dx = scene.nearestShift() else { return .blocked }
        return dx == 0 ? .clear : .shift(dx)
    }
}

extension PhotoTransform {
    public func documentRect(forSourceRect rect: CGRect) -> CGRect {
        CGRect(origin: documentPoint(forSourcePoint: rect.origin),
               size: CGSize(width: rect.width * scale, height: rect.height * scale))
    }
}
