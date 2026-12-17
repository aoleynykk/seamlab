import Foundation

public enum Fixtures {
    public enum Failure: Error { case missing(String), decode(String), unexpectedDimensions }

    public static func url(_ name: String, ext: String = "png") throws -> URL {
        guard let result = Bundle.module.url(forResource: name, withExtension: ext,
                                             subdirectory: "Fixtures") else {
            throw Failure.missing(name)
        }
        return result
    }
}
