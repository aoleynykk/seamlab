#if canImport(Vision)
import ImageIO
import XCTest
import SeamCore
@testable import SeamUI

final class FaceDetectionTests: XCTestCase {
    func testLowerLeftVisionBoxMapsToUprightSourceAndClipsAtEdges() {
        let size = CGSize(width: 6048, height: 8064)
        let top = CGRect(x: 0.25, y: 0.625, width: 0.125, height: 0.25)
        XCTAssertEqual(FaceDetection.sourceRect(top, size: size),
                       CGRect(x: 1512, y: 1008, width: 756, height: 2016))
        let edge = CGRect(x: -0.125, y: 0.75, width: 0.25, height: 0.5)
        XCTAssertEqual(FaceDetection.sourceRect(edge, size: size),
                       CGRect(x: 0, y: 0, width: 756, height: 2016))
        for box in [CGRect.zero, CGRect(x: CGFloat.infinity, y: 0, width: 1, height: 1),
                    CGRect(x: 1, y: 0.2, width: 0.3, height: 0.2)] {
            XCTAssertNil(FaceDetection.sourceRect(box, size: size))
        }
    }

    private func photo() async throws -> ImportedPhoto {
        let context = try XCTUnwrap(CGContext(data: nil, width: 3072, height: 1536,
            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let destination = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, "public.jpeg" as CFString, 1, nil))
        CGImageDestinationAddImage(destination, try XCTUnwrap(context.makeImage()),
                                   [kCGImagePropertyOrientation: 6] as CFDictionary)
        XCTAssertTrue(CGImageDestinationFinalize(destination))
        return try await ImportedPhoto.load(copying: url)
    }

    #if canImport(UIKit)
    func testVisionAcceptsAnOrientedBlankPreviewWithoutInventingFaces() async throws {
        let input = try await photo()
        let observations = try await FaceDetection.detect(in: input.preview)
        XCTAssertTrue(observations.isEmpty)
    }
    #endif

    @MainActor
    func testOneScanPerSourceUsesOrientedPreviewAndCachesFullSizeCoordinates() async throws {
        let input = try await photo()
        let scan = FaceScan { image in
            guard image === input.preview else { return [] }
            XCTAssertEqual(image.width, 1024)
            XCTAssertEqual(image.height, 2048)
            return [CGRect(x: 0.25, y: 0.625, width: 0.25, height: 0.25)]
        }
        var results: [[CGRect]] = []
        for _ in 0..<3 {
            await scan.scan(input, at: PhotoTransform(filling: input.sourceSize)) { results.append($0) }?.value
        }
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results, [[CGRect(x: 384, y: 384, width: 384, height: 768)]])
    }

    @MainActor
    func testReplacementRejectsLateResultsEvenIfDetectorIgnoresCancellation() async throws {
        let old = try await photo()
        let new = try await photo()
        let gate = PendingDetection()
        let scan = FaceScan { image in
            if image === old.preview { return await gate.suspend() }
            return []
        }
        let stale = scan.scan(old, at: PhotoTransform(filling: old.sourceSize)) { _ in XCTFail("Stale detection reached the new photo") }
        await fulfillment(of: [gate.started], timeout: 3)
        var current: [CGRect]?
        await scan.scan(new, at: PhotoTransform(filling: new.sourceSize)) { current = $0 }?.value
        await gate.finish()
        await stale?.value
        XCTAssertEqual(current, [])
    }

    @MainActor
    func testCalibrationCancelsDetectionAndFailureIsDistinctFromNoFaces() async throws {
        let input = try await photo()
        let gate = PendingDetection()
        let scan = FaceScan { _ in await gate.suspend() }
        let stale = scan.scan(input, at: PhotoTransform(filling: input.sourceSize)) { _ in XCTFail("Updated the sample") }
        await fulfillment(of: [gate.started], timeout: 3)
        scan.cancel()
        await gate.finish()
        await stale?.value

        let failing = FaceScan { _ in throw CocoaError(.fileReadUnknown) }
        var failed = false
        await failing.scan(input, at: PhotoTransform(filling: input.sourceSize)) { failed = $0.isEmpty && failing.status == .incomplete }?.value
        XCTAssertTrue(failed)
    }

    func testTilesClipAtFillAndLiftBottomLeftObservationsToSourcePixels() throws {
        let photo = try XCTUnwrap(PhotoTransform(filling: CGSize(width: 3240, height: 1350)))
        let preview = CGSize(width: 1620, height: 675)
        let tiles = SeamFaceTile.tiles(for: photo, preview: preview)
        XCTAssertEqual(tiles.map(\.cut), [1080, 1080, 1080, 2160, 2160, 2160])
        XCTAssertEqual(tiles.first?.crop, CGRect(x: 396, y: 0, width: 288, height: 257))
        XCTAssertEqual(tiles.last?.crop, CGRect(x: 936, y: 418, width: 288, height: 257))
        let top = CGRect(x: 0.375, y: 0.75, width: 0.25, height: 0.25)
        XCTAssertEqual(tiles[0].sourceRect(top, photo: photo, preview: preview),
                       CGRect(x: 1008, y: 0, width: 144, height: 128.5))
        XCTAssertEqual(tiles[5].sourceRect(top, photo: photo, preview: preview),
                       CGRect(x: 2088, y: 836, width: 144, height: 128.5))
        let outside = CGRect(x: 0, y: 0, width: 0.1, height: 0.1)
        XCTAssertNil(tiles[0].sourceRect(outside, photo: photo, preview: preview))
    }

    func testTilesUseBothRoundedPreviewDimensionsAfterZoomAndPan() throws {
        let size = CGSize(width: 7918, height: 5376)
        let preview = CGSize(width: 2048, height: 1391)
        let photo = try XCTUnwrap(PhotoTransform(sourceSize: size, scale: 0.72,
                                                origin: CGPoint(x: -723.5, y: -1144.75)))
        for tile in SeamFaceTile.tiles(for: photo, preview: preview) {
            let center = CGRect(x: 0.4, y: 0.4, width: 0.2, height: 0.2)
            let box = try XCTUnwrap(tile.sourceRect(center, photo: photo, preview: preview))
            XCTAssertEqual(box.midX, tile.crop.midX * size.width / preview.width, accuracy: 1e-8)
            XCTAssertEqual(box.midY, tile.crop.midY * size.height / preview.height, accuracy: 1e-8)
            XCTAssertEqual(photo.documentRect(forSourceRect: box).midX, tile.cut, accuracy: 1.5)
        }
    }

    func testDuplicateLocalBoxesAndGlobalMatchesMergeOnce() async throws {
        let input = try await photo()
        let crop = try XCTUnwrap(PhotoTransform(filling: input.sourceSize))
        let size = CGSize(width: input.preview.width, height: input.preview.height)
        let center = CGRect(x: 0.4, y: 0.4, width: 0.2, height: 0.2)
        let tile = try XCTUnwrap(SeamFaceTile.tiles(for: crop, preview: size).first)
        let original = try XCTUnwrap(tile.sourceRect(center, photo: crop, preview: size))
        let full = [original.offsetBy(dx: 1, dy: 1)]
        let boxes = try await FaceDetection.checkingCuts(in: input.preview, photo: crop, full: full) { _ in
            [center, center.offsetBy(dx: 0.01, dy: 0)]
        }
        XCTAssertEqual(boxes.count, 6)
        XCTAssertEqual(boxes.first, full.first)
    }

    @MainActor
    func testNewFramingReusesAnInFlightFullScanAndDiscardsOldTiles() async throws {
        let input = try await photo()
        let gate = PendingDetection()
        let calls = RequestLog()
        let crop = try XCTUnwrap(PhotoTransform(filling: input.sourceSize))
        let zoom = try XCTUnwrap(PhotoTransform(sourceSize: crop.sourceSize, scale: crop.scale * 2, origin: .zero))
        let scan = FaceScan { image in
            if image === input.preview {
                await calls.recordFull()
                return await gate.suspend()
            }
            await calls.recordTile()
            return []
        }
        let stale = scan.scan(input, at: crop) { _ in XCTFail("Published an obsolete crop") }
        await fulfillment(of: [gate.started], timeout: 3)
        scan.scan(input, at: nil) { _ in XCTFail("Scanned during a gesture") }
        var value = [CGRect]()
        let latest = scan.scan(input, at: zoom) { value = $0 }
        await gate.finish()
        await stale?.value
        await latest?.value
        XCTAssertEqual(value.count, 1)
        let counts = await calls.counts
        XCTAssertEqual(counts, [1, 6])
    }

    @MainActor
    func testRapidReframeRejectsDelayedLocalResultAndKeepsGlobalCache() async throws {
        let input = try await photo()
        let crop = try XCTUnwrap(PhotoTransform(filling: input.sourceSize))
        let zoom = try XCTUnwrap(PhotoTransform(sourceSize: crop.sourceSize, scale: crop.scale * 2, origin: .zero))
        let gate = PendingDetection()
        let calls = RequestLog()
        let scan = FaceScan { image in
            if image === input.preview { await calls.recordFull(); return [] }
            if await calls.recordTile() == 1 { return await gate.suspend() }
            return []
        }
        let old = scan.scan(input, at: crop) { _ in XCTFail("Published a late local result") }
        await fulfillment(of: [gate.started], timeout: 3)
        var result: [CGRect]?
        await scan.scan(input, at: zoom) { result = $0 }?.value
        await gate.finish()
        await old?.value
        XCTAssertEqual(result, [])
        XCTAssertEqual(scan.status, .complete)
        let counts = await calls.counts
        XCTAssertEqual(counts, [1, 7])
    }

    @MainActor
    func testFailedCutPassPreservesFullBoxesAndReportsIncompleteCoverage() async throws {
        let input = try await photo()
        let scan = FaceScan { image in
            if image === input.preview { return [CGRect(x: 0.25, y: 0.25, width: 0.1, height: 0.1)] }
            throw CocoaError(.fileReadUnknown)
        }
        var regions = [CGRect]()
        await scan.scan(input, at: PhotoTransform(filling: input.sourceSize)) { regions = $0 }?.value
        XCTAssertEqual(regions.count, 1)
        XCTAssertEqual(scan.status, .incomplete)
    }
}

private actor RequestLog {
    private(set) var counts = [0, 0]
    func recordFull() { counts[0] += 1 }
    @discardableResult
    func recordTile() -> Int {
        counts[1] += 1
        return counts[1]
    }
}

private actor PendingDetection {
    nonisolated let started = XCTestExpectation(description: "Vision request started")
    private var pending: CheckedContinuation<[CGRect], Never>?

    func suspend() async -> [CGRect] {
        await withCheckedContinuation {
            pending = $0
            started.fulfill()
        }
    }

    func finish() {
        pending?.resume(returning: [CGRect(x: 0.25, y: 0.25, width: 0.2, height: 0.2)])
        pending = nil
    }
}
#endif
