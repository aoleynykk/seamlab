#if canImport(Vision)
import CoreGraphics
import Foundation
import SeamCore
import Vision

enum FaceDetection {
    /// Vision uses a lower-left origin. Image I/O already oriented the preview.
    /// Use each upright source dimension independently of thumbnail rounding.
    static func sourceRect(_ box: CGRect, size: CGSize) -> CGRect? {
        guard box.origin.x.isFinite, box.origin.y.isFinite,
              box.width.isFinite, box.height.isFinite, box.width > 0, box.height > 0,
              size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else { return nil }
        let clipped = box.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard !clipped.isEmpty else { return nil }
        return CGRect(x: clipped.minX * size.width, y: (1 - clipped.maxY) * size.height,
                      width: clipped.width * size.width, height: clipped.height * size.height)
    }

    /// The synchronous Vision request runs outside the main actor.
    static func detect(in preview: CGImage) async throws -> [CGRect] {
        let request = VNDetectFaceRectanglesRequest()
        #if targetEnvironment(simulator)
        // The simulated GPU can fail to create Vision's inference context.
        // Leave device selection to Vision on hardware.
        if #available(iOS 17, *) {
            let devices = try request.supportedComputeStageDevices[.main] ?? []
            for case .cpu(let cpu) in devices {
                request.setComputeDevice(.cpu(cpu), for: .main)
                break
            }
        } else {
            request.usesCPUOnly = true
        }
        #endif
        return try await withTaskCancellationHandler {
            try Task.checkCancellation()
            let handler = VNImageRequestHandler(cgImage: preview, orientation: .up)
            try handler.perform([request])
            try Task.checkCancellation()
            return request.results?.map(\.boundingBox) ?? []
        } onCancel: {
            request.cancel()
        }
    }
}

/// The full scan belongs to the imported image. Only the cut scan depends on framing.
@MainActor
final class FaceScan {
    typealias Detector = @Sendable (CGImage) async throws -> [CGRect]
    enum Status { case idle, checking, complete, incomplete }

    private let detect: Detector
    private weak var current: ImportedPhoto?
    private var full: Task<[CGRect]?, Never>?
    private var cuts: Task<Void, Never>?
    private var target: PhotoTransform?
    private(set) var status = Status.idle

    init(detect: @escaping Detector = { try await FaceDetection.detect(in: $0) }) {
        self.detect = detect
    }

    deinit {
        full?.cancel()
        cuts?.cancel()
    }

    func cancel() {
        full?.cancel()
        full = nil
        current = nil
        cancelCuts()
    }

    private func cancelCuts() {
        cuts?.cancel()
        cuts = nil
        target = nil
        status = .idle
    }

    /// A nil transform suspends local work while editing. A cancelled gesture
    /// can immediately reuse the last completed result for the restored crop.
    @discardableResult
    func scan(_ input: ImportedPhoto, at transform: PhotoTransform?,
              receive: @escaping ([CGRect]) -> Void) -> Task<Void, Never>? {
        if current !== input {
            cancel()
            current = input
            let size = input.sourceSize
            full = Task { [detect, preview = input.preview] in
                let observations = try? await detect(preview)
                return observations?.compactMap { FaceDetection.sourceRect($0, size: size) }
            }
        }
        guard let transform, let full else {
            if status == .checking { cancelCuts() }
            return nil
        }
        if target == transform { return cuts }
        cancelCuts()
        target = transform
        status = .checking
        let task = Task { [weak self, detect, preview = input.preview] in
            let global = await full.value
            guard !Task.isCancelled else { return }
            let combined = try? await FaceDetection.checkingCuts(
                in: preview, photo: transform, full: global ?? [], detect: detect)
            guard !Task.isCancelled, let self else { return }
            status = global == nil || combined == nil ? .incomplete : .complete
            receive(combined ?? global ?? [])
        }
        cuts = task
        return task
    }
}
#endif
