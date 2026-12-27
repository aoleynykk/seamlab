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
    var onMark: ((CGPoint) -> Void)?
    var onGesture: ((PhotoGesture) -> Void)?
    let pan = UIPanGestureRecognizer()
    private let pinch = UIPinchGestureRecognizer()
    private var selectedIndex = 0
    private let markers = Carousel.seams.map { _ in CAShapeLayer() }
    private let cuts = CAShapeLayer()
    private let outlines = CAShapeLayer()
    private let faceOutlines = CAShapeLayer()
    private var boxes: [CGRect] = []
    private var faceBoxes: [CGRect] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = true
        accessibilityIdentifier = "inspector.overview"
        accessibilityLabel = "Panorama seam"
        accessibilityTraits = [.image, .adjustable]
        cuts.strokeColor = UIColor.white.cgColor
        cuts.lineDashPattern = [4, 3]
        outlines.fillColor = UIColor.systemYellow.withAlphaComponent(0.3).cgColor
        outlines.strokeColor = UIColor.systemYellow.cgColor
        outlines.lineWidth = 2
        faceOutlines.fillColor = nil
        faceOutlines.strokeColor = UIColor.systemCyan.cgColor
        faceOutlines.lineWidth = 2
        for guide in [cuts, faceOutlines, outlines] {
            guide.shadowColor = UIColor.black.cgColor
            guide.shadowOpacity = 0.8
            guide.shadowRadius = 1
            guide.shadowOffset = .zero
            layer.addSublayer(guide)
        }
        for marker in markers { layer.addSublayer(marker) }
        let tap = UITapGestureRecognizer(target: self, action: #selector(tapped(_:)))
        let hold = UILongPressGestureRecognizer(target: self, action: #selector(held(_:)))
        pan.addTarget(self, action: #selector(panned(_:)))
        pinch.addTarget(self, action: #selector(pinched(_:)))
        for gesture in [tap, hold, pan, pinch] as [UIGestureRecognizer] {
            gesture.delegate = self
            addGestureRecognizer(gesture)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Use init(frame:)") }

    func display(_ panorama: CGImage, photo: PhotoTransform, selectedIndex: Int,
                 marks: [CGRect] = [], faces: [CGRect] = []) {
        let canvas = CGRect(x: 0, y: 0, width: Carousel.width, height: Carousel.height)
        display(panorama, photo: photo, documentRect: canvas)
        let boxes = marks.map { photo.documentRect(forSourceRect: $0) }
        let faceBoxes = faces.map { photo.documentRect(forSourceRect: $0) }
        if self.selectedIndex != selectedIndex || self.boxes != boxes || self.faceBoxes != faceBoxes {
            self.boxes = boxes
            self.faceBoxes = faceBoxes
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

    @objc private func held(_ hold: UILongPressGestureRecognizer) {
        guard hold.state == .began, let geometry else { return }
        onMark?(geometry.documentPoint(hold.location(in: self)))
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
            cuts.path = nil
            outlines.path = nil
            faceOutlines.path = nil
            return
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let ink = UIColor(red: 0.09, green: 0.17, blue: 0.24, alpha: 1)
        let lime = UIColor(red: 0.86, green: 0.95, blue: 0.47, alpha: 1)
        let guides = UIBezierPath()
        let rect = geometry.imageRect
        let scale = rect.width / CGFloat(Carousel.width)
        func path(for regions: [CGRect]) -> CGPath {
            let path = UIBezierPath()
            for box in regions {
                let frame = CGRect(x: rect.minX + box.minX * scale, y: rect.minY + box.minY * scale,
                                   width: box.width * scale, height: box.height * scale)
                path.append(UIBezierPath(roundedRect: frame, cornerRadius: 3))
            }
            return path.cgPath
        }
        outlines.path = path(for: boxes)
        faceOutlines.path = path(for: faceBoxes)
        for (i, marker) in markers.enumerated() {
            let x = geometry.transform.viewX(forDocumentX: Double(Carousel.seams[i]))
            guides.move(to: CGPoint(x: x, y: rect.minY))
            guides.addLine(to: CGPoint(x: x, y: rect.maxY))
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
        cuts.path = guides.cgPath
    }
}
#endif
