#if canImport(UIKit)
import UIKit
import SeamCore

/// Geometry shared by the markers and the tap recognizer, local to the image view.
struct OverviewLayout {
    let imageRect: CGRect
    let transform: ViewportTransform

    init?(bounds: CGRect, imageSize: CGSize) {
        guard bounds.width > 0, bounds.height > 0,
              imageSize.width > 0, imageSize.height > 0 else { return nil }

        let fit = min(bounds.width / imageSize.width, bounds.height / imageSize.height)
        let width = imageSize.width * fit
        let height = imageSize.height * fit
        let rect = CGRect(x: bounds.midX - width / 2, y: bounds.midY - height / 2,
                          width: width, height: height)
        // A smaller preview still represents the full document.
        guard let transform = ViewportTransform(
            scale: Double(rect.width) / Double(Carousel.width),
            offsetX: Double(rect.minX)
        ) else { return nil }
        self.imageRect = rect
        self.transform = transform
    }

    func seamIndex(at point: CGPoint) -> Int? {
        guard imageRect.contains(point),
              let cut = transform.nearestSeam(toViewX: Double(point.x), tolerance: 12)
        else { return nil }
        return Carousel.seams.firstIndex(of: cut)
    }
}

@MainActor
final class SeamOverviewView: UIImageView {
    var onSelect: ((Int) -> Void)?
    private var selectedIndex = 0
    private let markers = Carousel.seams.map { _ in CAShapeLayer() }

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentMode = .scaleAspectFit
        isUserInteractionEnabled = true
        isAccessibilityElement = true
        accessibilityIdentifier = "inspector.overview"
        accessibilityLabel = "Panorama seam"
        accessibilityTraits = [.image, .adjustable]
        for marker in markers { layer.addSublayer(marker) }
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped(_:))))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    func display(_ panorama: UIImage, selectedIndex: Int) {
        image = panorama
        self.selectedIndex = selectedIndex
        accessibilityValue = "Seam \(selectedIndex + 1) of \(Carousel.seams.count)"
        setNeedsLayout()
    }

    private var geometry: OverviewLayout? {
        guard let image else { return nil }
        return OverviewLayout(bounds: bounds, imageSize: image.size)
    }

    @objc private func tapped(_ tap: UITapGestureRecognizer) {
        guard let index = geometry?.seamIndex(at: tap.location(in: self)) else { return }
        onSelect?(index)
    }

    override func accessibilityIncrement() {
        if selectedIndex + 1 < markers.count { onSelect?(selectedIndex + 1) }
    }

    override func accessibilityDecrement() {
        if selectedIndex > 0 { onSelect?(selectedIndex - 1) }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard let geometry else {
            for marker in markers { marker.isHidden = true }
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let ink = UIColor(red: 0.09, green: 0.17, blue: 0.24, alpha: 1)
        let lime = UIColor(red: 0.86, green: 0.95, blue: 0.47, alpha: 1)
        for (i, marker) in markers.enumerated() {
            let x = geometry.transform.viewX(forDocumentX: Double(Carousel.seams[i]))
            let selected = i == selectedIndex
            let radius: CGFloat = selected ? 9 : 6
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: radius * 2, y: 0))
            path.addLine(to: CGPoint(x: radius, y: radius + 2))
            path.close()
            marker.isHidden = false
            marker.frame = CGRect(x: CGFloat(x) - radius, y: geometry.imageRect.minY + 2,
                                  width: radius * 2, height: radius + 2)
            marker.path = path.cgPath
            marker.fillColor = (selected ? lime : UIColor.white).cgColor
            marker.strokeColor = ink.cgColor
            marker.lineWidth = selected ? 2 : 1
            marker.lineJoin = .round
        }
    }
}
#endif
