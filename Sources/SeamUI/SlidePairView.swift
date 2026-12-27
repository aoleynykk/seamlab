#if canImport(UIKit)
import UIKit
import SeamCore

/// Two adjacent document windows share the current crop and the same preview bitmap.
/// The gap belongs to the UI. Neither slide loses any columns at the cut.
@MainActor
final class SlidePairView: UIStackView {
    let left = PhotoPreview(frame: .zero)
    let right = PhotoPreview(frame: .zero)
    private var selectedSeam: Int?

    override init(frame: CGRect) {
        super.init(frame: frame)
        semanticContentAttribute = .forceLeftToRight
        distribution = .fillEqually
        spacing = 6
        for slide in [left, right] {
            slide.layer.cornerRadius = 0
            slide.isAccessibilityElement = true
            slide.accessibilityTraits = .image
            addArrangedSubview(slide)
        }
        let aspect = left.heightAnchor.constraint(equalTo: left.widthAnchor,
            multiplier: CGFloat(Carousel.height) / CGFloat(Carousel.slideWidth))
        // The stack collapses to zero height when the magnifier is open.
        aspect.priority = .defaultHigh
        aspect.isActive = true
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("Use init(frame:)") }

    func display(_ image: CGImage, photo: PhotoTransform, seam: Int) {
        for (index, slide) in [(seam, left), (seam + 1, right)] {
            let columns = Carousel.columns[index]
            slide.display(image, photo: photo, documentRect: CGRect(
                x: columns.lowerBound, y: 0, width: columns.count, height: Carousel.height))
            if selectedSeam != seam {
                slide.accessibilityIdentifier = "inspector.slide.\(index + 1)"
                slide.accessibilityLabel = "Slide \(index + 1) of \(Carousel.count)"
            }
        }
        selectedSeam = seam
    }
}
#endif
