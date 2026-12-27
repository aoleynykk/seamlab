#if canImport(CoreGraphics) && canImport(ImageIO)
import CoreGraphics
import ImageIO

extension CGImagePropertyOrientation {
    /// Swapping the axes is its own inverse for size conversion.
    func swappingAxesIfNeeded(_ size: CGSize) -> CGSize {
        switch self {
        case .left, .leftMirrored, .right, .rightMirrored:
            return CGSize(width: size.height, height: size.width)
        default:
            return size
        }
    }

    /// Map the stored pixels to an upright destination in a bottom-left bitmap context.
    /// Drawing through the CTM avoids allocating a second full-size portrait bitmap.
    func draw(_ image: CGImage, in rect: CGRect, on context: CGContext) {
        guard self != .up else {
            context.draw(image, in: rect)
            return
        }
        let w = rect.width
        let h = rect.height
        let transform: CGAffineTransform
        switch self {
        case .upMirrored:    transform = .init(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)
        case .down:          transform = .init(a: -1, b: 0, c: 0, d: -1, tx: w, ty: h)
        case .downMirrored:  transform = .init(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: h)
        case .leftMirrored:  transform = .init(a: 0, b: -1, c: -1, d: 0, tx: w, ty: h)
        case .right:         transform = .init(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: h)
        case .rightMirrored: transform = .init(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)
        case .left:          transform = .init(a: 0, b: 1, c: -1, d: 0, tx: w, ty: 0)
        default:             transform = .identity
        }
        context.saveGState()
        context.translateBy(x: rect.minX, y: rect.minY)
        context.concatenate(transform)
        context.draw(image, in: CGRect(origin: .zero, size: swappingAxesIfNeeded(rect.size)))
        context.restoreGState()
    }
}
#endif
