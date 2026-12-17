import Foundation
import XCTest
import SeamCore
import SeamSamples

final class GeometryTests: XCTestCase {
    private struct Table: Decodable {
        struct Row: Decodable {
            let id: String
            let photo: [Int]
            let regions: [[Int]]
            let expectedDX: Int?
        }
        let seams: [Int]
        let canvasWidth: Int
        let margin: Int
        let cases: [Row]
    }

    func testThreeTilesPartitionTheCanvas() {
        XCTAssertEqual(Carousel.columns.flatMap { $0 }, Array(0..<3240))
        XCTAssertEqual(Carousel.columns.map { $0.count }, [1080, 1080, 1080])
        XCTAssertEqual(Carousel.seams, [1080, 2160])
    }

    func testShiftFixtures() throws {
        let data = try Data(contentsOf: Fixtures.url("shift-cases", ext: "json"))
        let table = try JSONDecoder().decode(Table.self, from: data)
        XCTAssertEqual(table.canvasWidth, Carousel.width)
        XCTAssertEqual(table.seams, Carousel.seams)
        XCTAssertEqual(table.cases.count, 12)
        for row in table.cases {
            let scene = try XCTUnwrap(SeamScene(photo: row.photo[0]...row.photo[1],
                                                regions: row.regions.map { $0[0]...$0[1] },
                                                margin: table.margin), row.id)
            XCTAssertEqual(scene.nearestShift(), row.expectedDX, row.id)
        }
    }

    func testConflictsUseOpenExclusionZoneAtBothSeams() throws {
        let scene = try XCTUnwrap(SeamScene(photo: 0...3240,
            regions: [1000...1068, 1092...1200, 1060...1070, 2155...2170]))
        XCTAssertEqual(scene.conflicts.map { $0.seamX }, [1080, 2160])
        XCTAssertEqual(scene.conflicts.map { $0.regionIndex }, [2, 3])
        XCTAssertNil(scene.nearestShift())
    }

    func testInvalidInputsAreDistinctFromNoSolution() {
        XCTAssertNil(SeamScene(photo: 1...3240, regions: []))
        XCTAssertNil(SeamScene(photo: 0...3240, regions: [(-1)...20]))
        XCTAssertNil(SeamScene(photo: 0...3240, regions: [72...72]))
        XCTAssertNil(SeamScene(photo: 0...3240, regions: [], margin: -1))
    }

    func testCandidateSearchMatchesAnExhaustiveReference() throws {
        for i in 0..<120 {
            let x = 930 + 23 * i % 230
            let y = 2010 + 19 * i % 230
            let photo = (-(i % 100))...(3240 + (i * 7) % 120)
            let boxes = [x...(x + 80), y...(y + 70)]
            let scene = try XCTUnwrap(SeamScene(photo: photo, regions: boxes))
            var expected: Int?
            for magnitude in 0...120 {
                for dx in [-magnitude, magnitude] {
                    if photo.lowerBound + dx > 0 || photo.upperBound + dx < 3240 { continue }
                    let safe = boxes.allSatisfy { box in
                        let expanded = (box.lowerBound + dx - 11)...(box.upperBound + dx + 11)
                        return !expanded.contains(1080) && !expanded.contains(2160)
                    }
                    if safe { expected = dx; break }
                }
                if expected != nil { break }
            }
            XCTAssertEqual(scene.nearestShift(), expected, "Case \(i)")
        }
    }
}
