import XCTest
import UIKit
@testable import PostcardHunt

/// Minimal URLProtocol stub so ContentStore can be tested without a network.
final class StubURLProtocol: URLProtocol {
    struct Stub {
        var statusCode: Int = 200
        var data: Data = Data()
        var headers: [String: String] = ["Content-Type": "application/json"]
    }

    private static let lock = NSLock()
    private static var handler: ((URLRequest) throws -> Stub)?
    private static var recorded: [URLRequest] = []

    static func reset() {
        lock.lock()
        handler = nil
        recorded = []
        lock.unlock()
    }

    static func setHandler(_ newHandler: @escaping (URLRequest) throws -> Stub) {
        lock.lock()
        handler = newHandler
        lock.unlock()
    }

    static func install() {
        lock.lock()
        handler = { _ in throw URLError(.unsupportedURL) }
        recorded = []
        lock.unlock()
    }

    static var requests: [URLRequest] {
        lock.lock()
        defer { lock.unlock() }
        return recorded
    }

    private static func currentHandler() -> ((URLRequest) throws -> Stub)? {
        lock.lock()
        defer { lock.unlock() }
        return handler
    }

    private static func record(_ request: URLRequest) {
        lock.lock()
        recorded.append(request)
        lock.unlock()
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.record(request)
        guard let handler = Self.currentHandler() else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        do {
            let stub = try handler(request)
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: stub.statusCode,
                httpVersion: nil,
                headerFields: stub.headers
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: stub.data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

@MainActor
final class ContentStoreTests: XCTestCase {
    private let manifestURL = URL(string: "https://example.github.io/postcard-hunt/content/trails.json")!
    private var cacheDirectory: URL!

    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
        cacheDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PostcardHuntContentTests-\(UUID().uuidString)", isDirectory: true)
    }

    override func tearDown() {
        StubURLProtocol.reset()
        if let cacheDirectory {
            try? FileManager.default.removeItem(at: cacheDirectory)
        }
        cacheDirectory = nil
        super.tearDown()
    }

    // MARK: - Helpers

    private func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    private func bundledJSONObject() throws -> [String: Any] {
        let bundledURL = try XCTUnwrap(Bundle.main.url(forResource: "trails", withExtension: "json"))
        return try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: bundledURL)) as? [String: Any])
    }

    private func modifiedManifest(
        updatedAt: String = "2026-12-30T00:00:00Z",
        transform: (inout [String: Any]) -> Void = { _ in }
    ) throws -> Data {
        var root = try bundledJSONObject()
        root["updatedAt"] = updatedAt
        var trails = try XCTUnwrap(root["trails"] as? [[String: Any]])
        transform(&trails[0])
        root["trails"] = trails
        return try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
    }

    private func makeJPEG(width: Int, height: Int, color: UIColor) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: width, height: height)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        return image.jpegData(compressionQuality: 0.9)!
    }

    private func serveManifest(_ data: Data) {
        StubURLProtocol.setHandler { request in
            if request.url?.path.hasSuffix("/content/trails.json") == true {
                return StubURLProtocol.Stub(statusCode: 200, data: data, headers: ["Content-Type": "application/json"])
            }
            throw URLError(.fileDoesNotExist)
        }
    }

    // MARK: - Tests

    func testBundledContentIsValidAndCoversFourTrails() throws {
        let payload = try XCTUnwrap(BundledContent.payload)
        XCTAssertEqual(payload.schemaVersion, 1)
        XCTAssertTrue(ContentValidation.errors(in: payload).isEmpty)
        XCTAssertEqual(payload.trails.count, 4)
        XCTAssertEqual(payload.trails.reduce(0) { $0 + $1.stopCount }, 31)
        XCTAssertEqual(payload.trails.reduce(0) { $0 + $1.credits.count }, 32)
    }

    func testStoreStartsWithBundledContentWhenOffline() async {
        let store = ContentStore(manifestURL: nil, session: makeSession(), cacheDirectory: cacheDirectory)
        XCTAssertEqual(store.source, .bundled)
        XCTAssertEqual(store.trails.count, 4)
        XCTAssertEqual(store.defaultTrail.id, "sham-shui-po-001")
        XCTAssertNil(store.imageURL(for: "stop-apliu"))
        XCTAssertNil(store.lastRefreshError)

        await store.refresh()
        XCTAssertTrue(StubURLProtocol.requests.isEmpty)
    }

    func testRemoteRefreshReplacesContentCachesItAndBuildsVersionedImageURL() async throws {
        let remoteData = try modifiedManifest { trail in
            trail["title"] = "Sham Shui Po (remote)"
            trail["tagline"] = "Updated without a rebuild."
        }
        serveManifest(remoteData)

        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        XCTAssertEqual(store.source, .bundled)
        XCTAssertEqual(store.trails[0].title, "Sham Shui Po")

        await store.refresh()

        XCTAssertEqual(store.source, .remote)
        XCTAssertNil(store.lastRefreshError)
        XCTAssertEqual(store.trails[0].title, "Sham Shui Po (remote)")
        XCTAssertEqual(store.trails[0].tagline, "Updated without a rebuild.")
        XCTAssertEqual(store.updatedAt, "2026-12-30T00:00:00Z")
        XCTAssertTrue(FileManager.default.fileExists(atPath: cacheDirectory.appendingPathComponent("trails.json").path))

        let imageURL = try XCTUnwrap(store.imageURL(for: "stop-apliu"))
        XCTAssertEqual(
            imageURL.absoluteString,
            "https://example.github.io/postcard-hunt/content/images/stop-apliu.jpg?v=20261230T000000Z"
        )

        // Next launch: the cached manifest is used immediately, before any fetch.
        let relaunched = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        XCTAssertEqual(relaunched.source, .cache)
        XCTAssertEqual(relaunched.trails[0].title, "Sham Shui Po (remote)")
        XCTAssertEqual(relaunched.updatedAt, "2026-12-30T00:00:00Z")
    }

    func testInvalidRemotePayloadKeepsCurrentContent() async throws {
        let goodData = try modifiedManifest { trail in
            trail["title"] = "Sham Shui Po (good update)"
        }
        serveManifest(goodData)
        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        await store.refresh()
        XCTAssertEqual(store.source, .remote)
        XCTAssertEqual(store.trails[0].title, "Sham Shui Po (good update)")

        // A malformed or semantically invalid manifest must not replace good content.
        let broken = try modifiedManifest(updatedAt: "2026-12-31T00:00:00Z") { trail in
            trail["title"] = "Should never appear"
            var stops = trail["stops"] as! [[String: Any]]
            stops[1]["id"] = stops[0]["id"] as! String
            trail["stops"] = stops
        }
        serveManifest(broken)
        await store.refresh()

        XCTAssertEqual(store.source, .remote)
        XCTAssertEqual(store.trails[0].title, "Sham Shui Po (good update)")
        XCTAssertNotNil(store.lastRefreshError)
    }

    func testServerErrorAndGarbageJSONKeepCurrentContent() async throws {
        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)

        StubURLProtocol.setHandler { _ in
            StubURLProtocol.Stub(statusCode: 503, data: Data("unavailable".utf8))
        }
        await store.refresh()
        XCTAssertEqual(store.source, .bundled)
        XCTAssertNotNil(store.lastRefreshError)
        XCTAssertEqual(store.trails[0].title, "Sham Shui Po")

        StubURLProtocol.setHandler { _ in
            StubURLProtocol.Stub(statusCode: 200, data: Data("{ not json".utf8))
        }
        await store.refresh()
        XCTAssertEqual(store.source, .bundled)
        XCTAssertNotNil(store.lastRefreshError)
        XCTAssertEqual(store.trails[0].title, "Sham Shui Po")
    }

    func testRemoteImageWinsOverBundledAndIsCachedOnDisk() async throws {
        let remoteData = try modifiedManifest(updatedAt: "2026-12-30T00:00:00Z")
        let remoteJPEG = makeJPEG(width: 8, height: 6, color: .systemRed)
        StubURLProtocol.setHandler { request in
            let path = request.url?.path ?? ""
            if path.hasSuffix("/content/trails.json") {
                return StubURLProtocol.Stub(statusCode: 200, data: remoteData)
            }
            if path.hasSuffix("/content/images/stop-apliu.jpg") {
                return StubURLProtocol.Stub(statusCode: 200, data: remoteJPEG, headers: ["Content-Type": "image/jpeg"])
            }
            throw URLError(.fileDoesNotExist)
        }

        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        await store.refresh()

        let loadedRemote = await store.loadImage(named: "stop-apliu")
        let image = try XCTUnwrap(loadedRemote)
        XCTAssertEqual(image.size.width, 8, accuracy: 0.01)
        XCTAssertEqual(image.size.height, 6, accuracy: 0.01)

        let imageRequests = StubURLProtocol.requests.filter { $0.url?.path.hasSuffix("stop-apliu.jpg") == true }
        XCTAssertEqual(imageRequests.count, 1)
        XCTAssertEqual(imageRequests.first?.url?.query, "v=20261230T000000Z")
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.diskImageURL(named: "stop-apliu").path))

        // Second request is served from memory without touching the network.
        _ = await store.loadImage(named: "stop-apliu")
        let requestsAfterSecondLoad = StubURLProtocol.requests.filter { $0.url?.path.hasSuffix("stop-apliu.jpg") == true }
        XCTAssertEqual(requestsAfterSecondLoad.count, 1)

        // A fresh launch reads the disk cache for the same content version.
        let relaunched = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        let loadedCached = await relaunched.loadImage(named: "stop-apliu")
        let cached = try XCTUnwrap(loadedCached)
        XCTAssertEqual(cached.size.width, 8, accuracy: 0.01)
        XCTAssertEqual(StubURLProtocol.requests.filter { $0.url?.path.hasSuffix("stop-apliu.jpg") == true }.count, 1)
    }

    func testImageFallsBackToBundledAssetWhenRemoteFails() async {
        StubURLProtocol.setHandler { _ in throw URLError(.notConnectedToInternet) }
        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        let image = await store.loadImage(named: "stop-apliu")
        XCTAssertNotNil(image, "Bundled fallback image should be used when the network is unavailable")
        XCTAssertGreaterThan(image?.size.width ?? 0, 100)
    }

    func testContentConfigRejectsPlaceholderAndInsecureURLs() {
        XCTAssertNil(ContentConfig.validated("https://YOUR_GITHUB_USERNAME.github.io/postcard-hunt/content/trails.json"))
        XCTAssertNil(ContentConfig.validated(""))
        XCTAssertNil(ContentConfig.validated("http://example.com/postcard-hunt/content/trails.json"))
        XCTAssertNotNil(ContentConfig.validated("https://someone.github.io/postcard-hunt/content/trails.json"))
        XCTAssertNotNil(ContentConfig.validated("http://127.0.0.1:8765/content/trails.json"))
        XCTAssertNotNil(ContentConfig.validated("http://localhost:8765/content/trails.json"))
        XCTAssertTrue(ContentConfig.productionManifestURL.hasPrefix("https://"))
        XCTAssertNotNil(ContentConfig.validated(ContentConfig.productionManifestURL))
    }
}
