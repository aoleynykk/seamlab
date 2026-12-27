#if canImport(Vision)
import CoreGraphics
import SeamCore

/// A crop of the upright preview. The cut and acceptance band use document pixels.
struct SeamFaceTile {
    let cut: CGFloat
    let crop: CGRect

    static func tiles(for photo: PhotoTransform, preview: CGSize) -> [Self] {
        let sx = preview.width / photo.sourceSize.width
        let sy = preview.height / photo.sourceSize.height
        let bounds = CGRect(origin: .zero, size: preview)
        let step = CGFloat(Carousel.height) / 3
        // Overlap neighboring rows by 126 document pixels to keep faces at row edges intact.
        let side: CGFloat = 576
        return Carousel.seams.flatMap { seam in
            (0..<3).compactMap { row in
                let start = photo.sourcePoint(forDocumentPoint: CGPoint(
                    x: CGFloat(seam) - side / 2, y: (CGFloat(row) + 0.5) * step - side / 2))
                let crop = CGRect(x: start.x * sx, y: start.y * sy,
                                  width: side * sx / photo.scale, height: side * sy / photo.scale)
                    .integral.intersection(bounds)
                guard !crop.isEmpty else { return nil }
                return Self(cut: CGFloat(seam), crop: crop)
            }
        }
    }

    func sourceRect(_ observation: CGRect, photo: PhotoTransform, preview: CGSize) -> CGRect? {
        // Flip Vision's lower-left coordinates inside the actual rounded crop.
        guard let local = FaceDetection.sourceRect(observation, size: crop.size) else { return nil }
        let sx = photo.sourceSize.width / preview.width
        let sy = photo.sourceSize.height / preview.height
        let box = CGRect(x: (crop.minX + local.minX) * sx, y: (crop.minY + local.minY) * sy,
                         width: local.width * sx, height: local.height * sy)
        let rect = photo.documentRect(forSourceRect: box)
        // The wider crop gives the detector context outside the accepted strip.
        guard abs(rect.midX - cut) <= 180, (0..<CGFloat(Carousel.height)).contains(rect.midY) else { return nil }
        return box
    }
}

extension FaceDetection {
    /// Keep the full-preview boxes first. Only this framing's local observations are merged.
    static func checkingCuts(in preview: CGImage, photo: PhotoTransform, full: [CGRect],
                             detect: FaceScan.Detector) async throws -> [CGRect] {
        let size = CGSize(width: preview.width, height: preview.height)
        var boxes = full
        for tile in SeamFaceTile.tiles(for: photo, preview: size) {
            try Task.checkCancellation()
            guard let image = preview.cropping(to: tile.crop) else { throw ImportedPhoto.Failure.unreadableImage }
            let observations = try await detect(image)
            try Task.checkCancellation()
            for observation in observations {
                guard let box = tile.sourceRect(observation, photo: photo, preview: size),
                      !boxes.contains(where: { isDuplicate($0, box) }) else { continue }
                boxes.append(box)
            }
        }
        return boxes
    }

    private static func isDuplicate(_ a: CGRect, _ b: CGRect) -> Bool {
        let common = a.intersection(b)
        guard !common.isNull else { return false }
        let area = common.width * common.height
        return area >= 0.35 * (a.width * a.height + b.width * b.height - area)
    }
}
#endif
