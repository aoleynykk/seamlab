/// Pixel coordinates on the output document. The viewport never changes these edges.
public enum Carousel {
    public static let slideWidth = 1080
    public static let height = 1350
    public static let count = 3
    public static let width = slideWidth * count
    public static let seams = (1..<count).map { $0 * slideWidth }
    public static let columns = (0..<count).map { index in
        (index * slideWidth)..<((index + 1) * slideWidth)
    }
}

/// An integer horizontal projection of a fully visible, protected box.
/// `photo` and `regions` use geometric edges in document space. Y coverage is a precondition.
public struct SeamScene: Equatable, Sendable {
    public let photo: ClosedRange<Int>
    public let regions: [ClosedRange<Int>]
    public let margin: Int

    public init?(photo: ClosedRange<Int>, regions: [ClosedRange<Int>], margin: Int = 12) {
        guard photo.lowerBound <= 0, photo.upperBound >= Carousel.width,
              photo.lowerBound > Int.min, (0...Carousel.slideWidth).contains(margin),
              regions.allSatisfy({ $0.lowerBound >= 0 && $0.upperBound <= Carousel.width
                                  && $0.lowerBound < $0.upperBound }) else { return nil }
        self.photo = photo
        self.regions = regions
        self.margin = margin
    }

    public struct Conflict: Equatable, Sendable {
        public let seamX: Int
        public let regionIndex: Int
    }

    public var conflicts: [Conflict] {
        var result: [Conflict] = []
        for (i, box) in regions.enumerated() {
            for seam in Carousel.seams where box.upperBound > seam - margin
                && box.lowerBound < seam + margin {
                result.append(Conflict(seamX: seam, regionIndex: i))
            }
        }
        return result
    }

    /// Zero means no change. Nil means no safe translation exists.
    /// A nearest valid integer is zero or lies on a constraint boundary.
    public func nearestShift() -> Int? {
        var lower = Carousel.width - photo.upperBound
        var upper = -photo.lowerBound
        var candidates: Set<Int> = [0]
        for box in regions {
            lower = max(lower, -box.lowerBound)
            upper = min(upper, Carousel.width - box.upperBound)
            for seam in Carousel.seams {
                candidates.insert(seam - margin - box.upperBound)
                candidates.insert(seam + margin - box.lowerBound)
            }
        }
        candidates.insert(lower)
        candidates.insert(upper)
        return candidates.filter { dx in
            guard lower <= dx && dx <= upper else { return false }
            return regions.allSatisfy { box in
                Carousel.seams.allSatisfy { seam in
                    box.upperBound + dx <= seam - margin || box.lowerBound + dx >= seam + margin
                }
            }
        }.min { a, b in
            abs(a) == abs(b) ? a < b : abs(a) < abs(b)
        }
    }
}
