#if canImport(UIKit)
import CoreGraphics
import SeamCore
import SeamSamples

enum EditorSource: Sendable {
    case calibration(original: CGImage, striped: CGImage)
    case imported(ImportedPhoto)

    static func loadCalibration() async throws -> EditorSource {
        try Task.checkCancellation()
        return try .calibration(original: Calibration.load("panorama"), striped: Calibration.join(Calibration.damaged))
    }

    var isCalibration: Bool {
        if case .calibration = self { return true }
        return false
    }

    var size: CGSize {
        switch self {
        case let .calibration(image, _): return CGSize(width: image.width, height: image.height)
        case let .imported(photo): return photo.sourceSize
        }
    }

    func preview(striped: Bool) -> CGImage {
        switch self {
        case let .calibration(image, fault): return striped ? fault : image
        case let .imported(photo): return photo.preview
        }
    }

    func writeVerified(photo: PhotoTransform, striped: Bool) async throws -> CarouselPNGExport.Files {
        switch self {
        case .calibration:
            let snapshot = try CarouselPNGExport(source: preview(striped: striped), photo: photo)
            return try await snapshot.writeVerified()
        case let .imported(original):
            return try await original.writeVerified(photo: photo)
        }
    }
}
#endif
