import XCTest
import UIKit
@testable import PostcardHunt

@MainActor
final class TrailStoreTests: XCTestCase {
    private let trail = BundledContent.trails[0]
    private var directory: URL!

    override func setUp() {
        super.setUp()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PostcardHuntTests-\(UUID().uuidString)", isDirectory: true)
    }

    override func tearDown() {
        if let directory {
            try? FileManager.default.removeItem(at: directory)
        }
        directory = nil
        super.tearDown()
    }

    private func makeImage() -> UIImage {
        let size = CGSize(width: 120, height: 80)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { context in
            UIColor.systemOrange.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
    }

    func testTrailHasEightRealStops() {
        XCTAssertEqual(trail.stopCount, 8)
        XCTAssertEqual(Set(trail.stops.map(\.id)).count, 8)
        XCTAssertEqual(trail.stops.map(\.number), Array(1...8))
        XCTAssertTrue(trail.stops.allSatisfy { $0.latitude > 22.32 && $0.latitude < 22.34 })
        XCTAssertTrue(trail.stops.allSatisfy { $0.longitude > 114.15 && $0.longitude < 114.17 })
    }

    func testStoreStartsEmpty() {
        let store = TrailStore(directory: directory)
        XCTAssertTrue(store.completedIDs.isEmpty)
        XCTAssertEqual(store.firstUncompletedIndex(in: trail), 0)
        XCTAssertEqual(store.completedCount(in: trail), 0)
    }

    func testCompletingStopPersistsPhotoAndStamp() {
        let store = TrailStore(directory: directory)
        let stop = trail.stops[0]

        XCTAssertTrue(store.complete(stop, with: makeImage()))
        XCTAssertTrue(store.isCompleted(stop))
        XCTAssertEqual(store.completedCount(in: trail), 1)
        XCTAssertNotNil(store.photo(for: stop))
        XCTAssertEqual(store.firstUncompletedIndex(in: trail), 1)

        // Re-opening the store should restore the saved postcard.
        let reopened = TrailStore(directory: directory)
        XCTAssertTrue(reopened.isCompleted(stop))
        XCTAssertNotNil(reopened.photo(for: stop))
        XCTAssertEqual(reopened.completedCount(in: trail), 1)
    }

    func testCompletingSameStopTwiceDoesNotDoubleCount() {
        let store = TrailStore(directory: directory)
        let stop = trail.stops[2]

        store.complete(stop, with: makeImage())
        store.complete(stop, with: makeImage())

        XCTAssertEqual(store.completedCount(in: trail), 1)
        XCTAssertEqual(store.completedIDs.count, 1)
    }

    func testResetClearsEverything() {
        let store = TrailStore(directory: directory)
        store.complete(trail.stops[0], with: makeImage())
        store.complete(trail.stops[1], with: makeImage())
        XCTAssertEqual(store.completedCount(in: trail), 2)

        store.reset()

        XCTAssertTrue(store.completedIDs.isEmpty)
        XCTAssertNil(store.photo(for: trail.stops[0]))
        XCTAssertEqual(store.completedCount(in: trail), 0)
    }

    func testFirstUncompletedIndexSkipsCollectedStops() {
        let store = TrailStore(directory: directory)
        store.complete(trail.stops[0], with: makeImage())
        store.complete(trail.stops[1], with: makeImage())

        XCTAssertEqual(store.firstUncompletedIndex(in: trail), 2)
    }

    func testAllStopsHaveContentAndImageName() {
        for stop in trail.stops {
            XCTAssertFalse(stop.name.isEmpty)
            XCTAssertFalse(stop.chineseName.isEmpty)
            XCTAssertFalse(stop.clue.isEmpty)
            XCTAssertFalse(stop.why.isEmpty)
            XCTAssertFalse(stop.prompt.isEmpty)
            XCTAssertFalse(stop.kicker.isEmpty)
            XCTAssertNotNil(UIImage(named: stop.imageName), "Missing image for \(stop.id)")
        }
        XCTAssertNotNil(UIImage(named: trail.heroImageName))
    }
    func testCatalogCoversFourTrailsAndUniqueStops() {
        let trails = BundledContent.trails
        XCTAssertEqual(trails.count, 4)
        let trailIDs = trails.map(\.id)
        XCTAssertEqual(Set(trailIDs).count, trailIDs.count)

        let allStopIDs = trails.flatMap { $0.stops.map(\.id) }
        XCTAssertEqual(Set(allStopIDs).count, allStopIDs.count, "Stop IDs must be unique across trails")
        XCTAssertEqual(allStopIDs.count, 31)

        for trail in trails {
            XCTAssertEqual(trail.stops.map(\.number), Array(1...trail.stopCount))
            XCTAssertGreaterThanOrEqual(trail.stopCount, 7)
            XCTAssertFalse(trail.title.isEmpty)
            XCTAssertFalse(trail.intro.isEmpty)
            XCTAssertFalse(trail.stampLabel.isEmpty)
            XCTAssertNotNil(UIImage(named: trail.heroImageName), "Missing hero for \(trail.title)")
            let creditedImages = Set(trail.credits.map(\.imageName))
            for stop in trail.stops {
                XCTAssertFalse(stop.clue.isEmpty)
                XCTAssertFalse(stop.why.isEmpty)
                XCTAssertFalse(stop.prompt.isEmpty)
                XCTAssertNotNil(UIImage(named: stop.imageName), "Missing image for \(stop.id)")
                XCTAssertTrue(creditedImages.contains(stop.imageName), "Missing credit for \(stop.id)")
            }
            XCTAssertTrue(creditedImages.contains(trail.heroImageName), "Missing hero credit for \(trail.title)")
        }
    }

    /// The manifest bundled for offline launch must stay in sync with the
    /// published GitHub Pages file; `python3 scripts/publish_content.py` does both.
    func testBundledSnapshotMatchesPublishedManifest() throws {
        let publishedURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("docs/content/trails.json")
        let publishedData = try Data(contentsOf: publishedURL)
        let bundledURL = try XCTUnwrap(Bundle.main.url(forResource: "trails", withExtension: "json"))
        let bundledData = try Data(contentsOf: bundledURL)
        XCTAssertEqual(bundledData, publishedData, "Run python3 scripts/publish_content.py to sync the bundled fallback")
    }

}
