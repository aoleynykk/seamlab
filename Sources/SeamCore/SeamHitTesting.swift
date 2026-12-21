public extension ViewportTransform {

    func nearestSeam(
        toViewX x: Double,
        tolerance: Double
    ) -> Int? {
        guard x.isFinite,
              tolerance.isFinite,
              tolerance >= 0 else {
            return nil
        }

        var nearest: Int?
        var bestDistance = Double.infinity

        for seamX in Carousel.seams {
            let projectedX = viewX(
                forDocumentX: Double(seamX)
            )

            let distance = abs(projectedX - x)

            if distance <= tolerance && distance < bestDistance {
                nearest = seamX
                bestDistance = distance
            }
        }

        return nearest
    }
}
