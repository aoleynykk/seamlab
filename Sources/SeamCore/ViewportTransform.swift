public struct ViewportTransform {
    private let scale: Double
    private let offsetX: Double

    public init?(scale: Double, offsetX: Double) {
        guard scale.isFinite,
              scale > 0,
              offsetX.isFinite else {
            return nil
        }

        self.scale = scale
        self.offsetX = offsetX
    }

    public func viewX(forDocumentX x: Double) -> Double {
        x * scale + offsetX
    }

    public func documentX(forViewX x: Double) -> Double {
        (x - offsetX) / scale
    }
}
