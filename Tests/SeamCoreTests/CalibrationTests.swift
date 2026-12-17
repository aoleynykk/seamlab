#if canImport(CoreGraphics) && canImport(ImageIO)
import Foundation
import XCTest
import SeamCore
import SeamSamples

final class CalibrationTests: XCTestCase {
    func testReassembledTilesMatchAllPixels() throws {
        let reference = try Calibration.rgba(Calibration.load("panorama"))
        let actual = try Calibration.rgba(Calibration.join(Calibration.correct))
        XCTAssertEqual(actual.count, 4 * 3240 * 1350)
        XCTAssertTrue(actual == reference)
    }

    func testFaultChangesExactlyTheLastColumnOfTileOne() throws {
        let reference = try Calibration.rgba(Calibration.load("panorama"))
        let fault = try Calibration.rgba(Calibration.join(Calibration.damaged))
        guard reference.count == fault.count, reference.count == 4 * 3240 * 1350 else {
            return XCTFail("Invalid image size")
        }
        var differences = 0
        var columns: Set<Int> = []
        reference.withUnsafeBytes { (lhs: UnsafeRawBufferPointer) in
            fault.withUnsafeBytes { (rhs: UnsafeRawBufferPointer) in
                for index in 0..<(reference.count / 4) {
                    let offset = 4 * index
                    if lhs.loadUnaligned(fromByteOffset: offset, as: UInt32.self) !=
                        rhs.loadUnaligned(fromByteOffset: offset, as: UInt32.self) {
                        differences += 1
                        columns.insert(index % Carousel.width)
                    }
                }
            }
        }
        XCTAssertEqual(differences, 1350)
        XCTAssertEqual(columns, Set([1079]))
    }

    func testOrderAndInvalidTiles() throws {
        let wrong = try Calibration.rgba(Calibration.join(["slide-01", "slide-03", "slide-02"]))
        let reference = try Calibration.rgba(Calibration.load("panorama"))
        XCTAssertFalse(wrong == reference)
        XCTAssertThrowsError(try Calibration.join(["slide-01", "slide-02"]))
        XCTAssertThrowsError(try Calibration.join(["panorama", "slide-02", "slide-03"]))
    }
}
#endif
