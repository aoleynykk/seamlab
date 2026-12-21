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

    init(fill: PhotoTransform) {
        photo = fill
        self.fill = fill
    }

    var canUndo: Bool { previous != nil && start == nil }

    mutating func undo() {
        guard canUndo, let previous else { return }
        photo = previous
        self.previous = nil
    }

    mutating func reset() {
        handle(.cancel)
        if photo != fill { previous = photo }
        photo = fill
    }

    mutating func handle(_ gesture: PhotoGesture) {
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
            if photo != start { previous = start }
            self.start = nil
        }
    }
}
#endif
