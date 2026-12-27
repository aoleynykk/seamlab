#if canImport(UIKit)
import UIKit
import SeamCore

/// Gesture coordinates have already been converted from view points to document pixels.
enum PhotoGesture {
    case pan(UIGestureRecognizer.State, translation: CGPoint)
    case pinch(UIGestureRecognizer.State, scale: CGFloat, centroid: CGPoint?, panTranslation: CGPoint)
    case cancel
}

/// Overlapping recognizers form one reversible edit. Only the pinch moves the
/// photo while it is active, since its moving center already includes translation.
struct PhotoFraming {
    private(set) var photo: PhotoTransform
    private let fill: PhotoTransform
    private var previous: PhotoTransform?
    private var start: PhotoTransform?
    private var panOrigin: CGPoint?
    private var pinch: PhotoTransform.Pinch?
    private(set) var marks: [CGRect] = [] // Upright source pixels.
    private(set) var detectedFaces: [CGRect] = []
    private(set) var protectsFaces = true
    private(set) var preview: PhotoTransform?
    private(set) var ignored = false

    init(fill: PhotoTransform) {
        photo = fill
        self.fill = fill
    }

    var canUndo: Bool { previous != nil && start == nil && preview == nil }
    var exportPhoto: PhotoTransform? { start == nil && preview == nil ? photo : nil }
    /// The two recognizers share one edit. Never scan an intermediate or proposed crop.
    var faceScanTransform: PhotoTransform? { protectsFaces ? exportPhoto : nil }
    var faces: [CGRect] { protectsFaces ? detectedFaces : [] }
    var hasRegions: Bool { !marks.isEmpty || !faces.isEmpty }

    var protection: SeamProtection? {
        guard hasRegions, !ignored, start == nil else { return nil }
        return SeamProtection.evaluate(photo: photo, sourceRegions: marks + faces)
    }

    mutating func installFaces(_ regions: [CGRect]) {
        detectedFaces = regions
        // A manual suggestion can be on screen when Vision finishes. Never let
        // Apply commit a shift that the newly protected faces make unsafe.
        if let preview, SeamProtection.evaluate(photo: preview, sourceRegions: marks + faces) != .clear {
            self.preview = nil
        }
    }

    mutating func toggleFaceProtection() {
        guard start == nil, preview == nil, !detectedFaces.isEmpty else { return }
        protectsFaces.toggle()
        ignored = false
    }

    mutating func toggleMark(at point: CGPoint) {
        guard start == nil, preview == nil else { return }
        ignored = false
        let sourcePoint = photo.sourcePoint(forDocumentPoint: point)
        if let index = marks.lastIndex(where: { $0.contains(sourcePoint) }) {
            marks.remove(at: index)
            return
        }
        // Keep a new square inside the document even when pressed near a corner.
        let side: CGFloat = 180
        let origin = CGPoint(x: min(max(0, point.x - side / 2), CGFloat(Carousel.width) - side),
                             y: min(max(0, point.y - side / 2), CGFloat(Carousel.height) - side))
        marks.append(CGRect(origin: photo.sourcePoint(forDocumentPoint: origin),
                            size: CGSize(width: side / photo.scale, height: side / photo.scale)))
    }

    mutating func clearMarks() {
        marks.removeAll()
        ignored = false
        preview = nil
    }

    mutating func previewShift() {
        guard case let .shift(dx) = protection else { return }
        let origin = CGPoint(x: photo.origin.x + CGFloat(dx), y: photo.origin.y)
        preview = PhotoTransform(sourceSize: photo.sourceSize, scale: photo.scale, origin: origin)
    }

    mutating func applyShift() {
        guard let preview else { return }
        previous = photo
        photo = preview
        self.preview = nil
    }

    mutating func ignoreShift() {
        preview = nil
        ignored = true
    }

    mutating func undo() {
        guard canUndo, let previous else { return }
        photo = previous
        self.previous = nil
        ignored = false
    }

    mutating func reset() {
        preview = nil
        ignored = false
        handle(.cancel)
        if photo != fill { previous = photo }
        photo = fill
    }

    mutating func handle(_ gesture: PhotoGesture) {
        guard preview == nil else { return }
        switch gesture {
        case .cancel, .pan(.cancelled, _), .pan(.failed, _),
             .pinch(.cancelled, _, _, _), .pinch(.failed, _, _, _):
            if let start { photo = start }
            start = nil
            panOrigin = nil
            pinch = nil
            return

        case let .pan(state, translation):
            if state == .began {
                start = start ?? photo
                panOrigin = photo.origin
            }
            guard let panOrigin else { return }
            if pinch == nil {
                let origin = CGPoint(x: panOrigin.x + translation.x, y: panOrigin.y + translation.y)
                photo = PhotoTransform(sourceSize: photo.sourceSize, scale: photo.scale, origin: origin) ?? photo
            }
            if state == .ended { self.panOrigin = nil }

        case let .pinch(state, scale, centroid, translation):
            if state == .began {
                guard let centroid, let session = PhotoTransform.Pinch(initial: photo, documentCentroid: centroid)
                else { return }
                start = start ?? photo
                pinch = session
            }
            guard let pinch else { return }
            // A lifted finger changes UIKit's reported center. Keep the last two-finger preview.
            if let centroid {
                photo = pinch.transform(relativeScale: scale, documentCentroid: centroid) ?? photo
            }
            if state == .ended {
                self.pinch = nil
                if panOrigin != nil {
                    panOrigin = CGPoint(x: photo.origin.x - translation.x, y: photo.origin.y - translation.y)
                }
            }
        }

        if panOrigin == nil, pinch == nil, let start {
            if photo != start {
                previous = start
                ignored = false
            }
            self.start = nil
        }
    }
}
#endif
