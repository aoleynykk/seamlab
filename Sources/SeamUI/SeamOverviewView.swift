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

    func documentTranslation(_ delta: CGPoint) -> CGPoint {
        CGPoint(x: delta.x * CGFloat(Carousel.width) / imageRect.width,
                y: delta.y * CGFloat(Carousel.height) / imageRect.height)
    }

    func documentPoint(_ point: CGPoint) -> CGPoint {
        documentTranslation(CGPoint(x: point.x - imageRect.minX, y: point.y - imageRect.minY))
    }
}

@MainActor
final class SeamOverviewView: PhotoPreview, UIGestureRecognizerDelegate {
    var onSelect: ((Int) -> Void)?
    var onGesture: ((PhotoGesture) -> Void)?
    let pan = UIPanGestureRecognizer()
    private let pinch = UIPinchGestureRecognizer()
    private var selectedIndex = 0
    private let markers = Carousel.seams.map { _ in CAShapeLayer() }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityIdentifier = "inspector.overview"
        accessibilityLabel = "Panorama seam"
        accessibilityTraits = [.image, .adjustable]
        for marker in markers { layer.addSublayer(marker) }
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
        pan.addTarget(self, action: #selector(panned(_:)))
        pinch.addTarget(self, action: #selector(pinched(_:)))
        for gesture in [tap, pan, pinch] as [UIGestureRecognizer] {
            gesture.delegate = self
            addGestureRecognizer(gesture)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    func display(_ panorama: CGImage, photo: PhotoTransform, selectedIndex: Int) {
        let canvas = CGRect(x: 0, y: 0, width: Carousel.width, height: Carousel.height)
        display(panorama, photo: photo, documentRect: canvas)
        if self.selectedIndex != selectedIndex {
            self.selectedIndex = selectedIndex
            setNeedsLayout()
        }
        let zoom = String(format: "%.2f×", photo.scale)
        let origin = String(format: "(%.0f, %.0f) px", photo.origin.x, photo.origin.y)
        accessibilityValue = "Seam \(selectedIndex + 1) of \(Carousel.seams.count), \(zoom), origin \(origin)"
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        geometry?.imageRect.contains(touch.location(in: self)) == true
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer,
                           shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
        (gestureRecognizer === pan && other === pinch) || (gestureRecognizer === pinch && other === pan)
    }

    @objc private func panned(_ gesture: UIPanGestureRecognizer) {
        guard let geometry else {
            onGesture?(.cancel)
            return
        }
        onGesture?(.pan(gesture.state, translation: geometry.documentTranslation(gesture.translation(in: self))))
    }

    @objc private func pinched(_ gesture: UIPinchGestureRecognizer) {
        guard let geometry else {
            onGesture?(.cancel)
            return
        }
        let center = gesture.numberOfTouches == 2 ? geometry.documentPoint(gesture.location(in: self)) : nil
        onGesture?(.pinch(gesture.state, scale: gesture.scale, centroid: center,
                          panTranslation: geometry.documentTranslation(pan.translation(in: self))))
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
