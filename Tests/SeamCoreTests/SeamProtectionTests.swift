import XCTest
import SeamCore

final class SeamProtectionTests: XCTestCase {
    private let first = CGRect(x: 1180, y: 500, width: 100, height: 90)
    private let second = CGRect(x: 2190, y: 500, width: 70, height: 90)

    func test_secondMarkRulesOutTheNearestLocalFix() throws {
        let photo = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 3520, height: 1350)))
        XCTAssertEqual(SeamProtection.evaluate(photo: photo, sourceRegions: [first]), .shift(52))
        XCTAssertEqual(SeamProtection.evaluate(photo: photo, sourceRegions: [first, second]), .shift(-72))
        let moved = try XCTUnwrap(PhotoTransform(sourceSize: photo.sourceSize, scale: 1,
                                                origin: CGPoint(x: -212, y: 0)))
        XCTAssertEqual(SeamProtection.evaluate(photo: moved, sourceRegions: [first, second]), .clear)
    }

    func test_fractionalEdgesPreserveClearanceAndFill() throws {
        let photo = try XCTUnwrap(PhotoTransform(sourceSize: CGSize(width: 3400, height: 1350),
                                                scale: 1, origin: CGPoint(x: -51.75, y: 0)))
        let mark = CGRect(x: 1092, y: 500, width: 100, height: 90)
        // A 52 px move to the right would uncover 0.25 px of canvas.
        XCTAssertEqual(SeamProtection.evaluate(photo: photo, sourceRegions: [mark]), .shift(-73))
        XCTAssertEqual(photo.documentRect(forSourceRect: mark).minX, 1040.25)
    }

    func test_noOverscanAndCroppedMarksAreDistinctFromSafeFraming() throws {
        let fill = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 3240, height: 1350)))
        let box = CGRect(x: 1040, y: 500, width: 100, height: 90)
        XCTAssertEqual(SeamProtection.evaluate(photo: fill, sourceRegions: [box]), .blocked)
        XCTAssertEqual(SeamProtection.evaluate(photo: fill, sourceRegions: [first]), .clear)
        XCTAssertEqual(SeamProtection.evaluate(photo: fill, sourceRegions: [box, first.offsetBy(dx: 0, dy: -510)]), .cropped)
    }
}
