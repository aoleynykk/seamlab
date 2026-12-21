#if canImport(UIKit)
import UIKit
import SeamCore

/// The overview and the magnifier are windows onto the same document.
/// Only the sampled rectangle changes during a gesture. Both layers reuse the original bitmap.
@MainActor
class PhotoPreview: UIView {
    let photoLayer = CALayer()
    private var image: CGImage?
    private var windowSize = CGSize.zero

    var geometry: OverviewLayout? {
        OverviewLayout(bounds: bounds, imageSize: windowSize)
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        layer.cornerRadius = 10
        backgroundColor = .secondarySystemBackground
        photoLayer.magnificationFilter = .nearest
        layer.addSublayer(photoLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    func display(_ image: CGImage, photo: PhotoTransform, documentRect: CGRect) {
        if windowSize != documentRect.size {
            windowSize = documentRect.size
            setNeedsLayout()
        }
        let origin = photo.sourcePoint(forDocumentPoint: documentRect.origin)
        let source = photo.sourceSize
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        if self.image !== image {
            self.image = image
            photoLayer.contents = image
        }
        photoLayer.contentsRect = CGRect(
            x: origin.x / source.width, y: origin.y / source.height,
            width: documentRect.width / (source.width * photo.scale),
            height: documentRect.height / (source.height * photo.scale)
        )
        CATransaction.commit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        photoLayer.frame = geometry?.imageRect ?? .zero
        CATransaction.commit()
    }
}
#endif
