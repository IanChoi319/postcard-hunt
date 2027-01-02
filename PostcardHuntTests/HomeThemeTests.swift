import XCTest
import UIKit
@testable import PostcardHunt

/// Covers the country-theme layer: rank tiers, bundled HK artwork, remote theme
/// art loading/caching, legacy manifests without themes, and switching country.
@MainActor
final class HomeThemeTests: XCTestCase {
    private let manifestURL = URL(string: "https://example.github.io/postcard-hunt/content/trails.json")!
    private var cacheDirectory: URL!
    private var defaultsSuite: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        StubURLProtocol.reset()
        cacheDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PostcardHuntThemeTests-\(UUID().uuidString)", isDirectory: true)
        defaultsSuite = "PostcardHuntThemeTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: defaultsSuite)
    }

    override func tearDown() {
        StubURLProtocol.reset()
        defaults.removePersistentDomain(forName: defaultsSuite)
        if let cacheDirectory {
            try? FileManager.default.removeItem(at: cacheDirectory)
        }
        cacheDirectory = nil
        defaults = nil
        defaultsSuite = nil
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

    /// A manifest with the bundled HK content plus a second country (JP) and
    /// its own trail (a clone of Central with unique IDs), to exercise switching.
    private func manifestWithJapan(updatedAt: String = "2027-01-03T00:00:00Z") throws -> Data {
        var root = try bundledJSONObject()
        root["updatedAt"] = updatedAt

        var themes = try XCTUnwrap(root["themes"] as? [[String: Any]])
        var japan = try XCTUnwrap(themes.first)
        japan["code"] = "JP"
        japan["name"] = "Japan"
        japan["tagline"] = "Field notes from Japan"
        japan["ranks"] = ["Curious Wanderer", "Tokyo Walker", "Neighbourhood Explorer", "Trail Collector", "City Explorer", "Japan Chronicler"]
        themes.append(japan)
        root["themes"] = themes

        var trails = try XCTUnwrap(root["trails"] as? [[String: Any]])
        var tokyo = try XCTUnwrap(trails.first { ($0["id"] as? String) == "central-sheung-wan-002" })
        tokyo["id"] = "tokyo-005"
        tokyo["number"] = 5
        tokyo["countryCode"] = "JP"
        tokyo["city"] = "Tokyo"
        tokyo["title"] = "Tokyo"
        tokyo["chineseName"] = "東京"
        var stops = try XCTUnwrap(tokyo["stops"] as? [[String: Any]])
        for index in stops.indices {
            stops[index]["id"] = "jp-" + (stops[index]["id"] as? String ?? "\(index)")
            stops[index]["imageName"] = "stop-csw-westernmarket"
        }
        tokyo["stops"] = stops
        // Credits only need to cover the trail's images; Western Market covers all 8 stops + hero.
        let westernCredit = try XCTUnwrap(tokyo["credits"] as? [[String: Any]]).first {
            ($0["imageName"] as? String) == "stop-csw-westernmarket"
        }
        if let westernCredit {
            var credit = westernCredit
            credit["id"] = "jp-westernmarket"
            tokyo["credits"] = [credit]
        }
        trails.append(tokyo)
        root["trails"] = trails

        return try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
    }

    private func smallPNG(width: Int, height: Int, color: UIColor) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width: width, height: height)
        let image = UIGraphicsImageRenderer(size: size, format: format).image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        return image.pngData()!
    }

    // MARK: - Ranks

    func testHongKongRankThresholds() {
        let theme = CountryTheme.hongKong
        XCTAssertEqual(theme.rankTitle(forCollected: 0, total: 31), "Curious Wanderer")
        XCTAssertEqual(theme.rankTitle(forCollected: 1, total: 31), "Postcard Hunter")
        XCTAssertEqual(theme.rankTitle(forCollected: 5, total: 31), "Postcard Hunter")
        XCTAssertEqual(theme.rankTitle(forCollected: 7, total: 31), "Postcard Hunter")
        XCTAssertEqual(theme.rankTitle(forCollected: 8, total: 31), "Neighbourhood Explorer")
        XCTAssertEqual(theme.rankTitle(forCollected: 16, total: 31), "Trail Collector")
        XCTAssertEqual(theme.rankTitle(forCollected: 24, total: 31), "City Explorer")
        XCTAssertEqual(theme.rankTitle(forCollected: 31, total: 31), "Hong Kong Chronicler")
        XCTAssertEqual(theme.rankTitle(forCollected: 8, total: 8), "Hong Kong Chronicler")
        XCTAssertEqual(theme.rankTitle(forCollected: 0, total: 0), "Curious Wanderer")
    }

    func testCustomThemeUsesItsOwnRankNames() {
        let theme = CountryTheme(
            code: "JP",
            name: "Japan",
            tagline: "Field notes from Japan",
            sceneImage: "jp-scene.png",
            patternImage: "jp-pattern.png",
            palette: CountryTheme.hongKong.palette,
            ranks: ["Newcomer", "Tokyo Walker", "Neighbourhood Explorer", "Trail Collector", "City Explorer", "Japan Chronicler"]
        )
        XCTAssertEqual(theme.rankTitle(forCollected: 1, total: 8), "Tokyo Walker")
        XCTAssertEqual(theme.rankTitle(forCollected: 8, total: 8), "Japan Chronicler")
    }

    // MARK: - Bundled content

    func testBundledThemeDefinesArtworkAndRanks() throws {
        let payload = try XCTUnwrap(BundledContent.payload)
        let themes = try XCTUnwrap(payload.themes)
        XCTAssertEqual(themes.map(\.code), ["HK"])
        let theme = try XCTUnwrap(themes.first)
        XCTAssertEqual(theme.ranks.count, 6)
        XCTAssertTrue(theme.palette.allHexValues.allSatisfy { ContentValidation.isValidHexColor($0) })
        XCTAssertNotNil(UIImage(named: theme.sceneFallbackAsset), "Bundled HK scene art missing")
        XCTAssertNotNil(UIImage(named: theme.patternFallbackAsset), "Bundled HK pattern art missing")
        XCTAssertTrue(payload.trails.allSatisfy { $0.countryCode == "HK" })
    }

    func testValidationRejectsUnknownCountryAndBadPalette() throws {
        var root = try bundledJSONObject()
        var trails = try XCTUnwrap(root["trails"] as? [[String: Any]])
        trails[0]["countryCode"] = "ZZ"
        root["trails"] = trails
        let badCountry = try JSONDecoder().decode(ContentPayload.self, from: JSONSerialization.data(withJSONObject: root))
        XCTAssertTrue(ContentValidation.errors(in: badCountry).contains { $0.contains("unknown theme") })

        root = try bundledJSONObject()
        var themes = try XCTUnwrap(root["themes"] as? [[String: Any]])
        var palette = try XCTUnwrap(themes[0]["palette"] as? [String: Any])
        palette["ink"] = "not-a-colour"
        themes[0]["palette"] = palette
        root["themes"] = themes
        let badPalette = try JSONDecoder().decode(ContentPayload.self, from: JSONSerialization.data(withJSONObject: root))
        XCTAssertTrue(ContentValidation.errors(in: badPalette).contains { $0.contains("invalid palette") })
    }

    // MARK: - Legacy manifests / theme art

    func testLegacyManifestWithoutThemesFallsBackToHongKong() async throws {
        var root = try bundledJSONObject()
        root.removeValue(forKey: "themes")
        var trails = try XCTUnwrap(root["trails"] as? [[String: Any]])
        for index in trails.indices {
            trails[index].removeValue(forKey: "countryCode")
        }
        root["trails"] = trails
        let legacyData = try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
        StubURLProtocol.setHandler { _ in StubURLProtocol.Stub(statusCode: 200, data: legacyData) }

        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        await store.refresh()

        XCTAssertEqual(store.source, .remote)
        XCTAssertEqual(store.themes, [.hongKong])
        XCTAssertEqual(store.countryCode(for: store.defaultTrail), "HK")
        XCTAssertEqual(store.theme(for: nil).code, "HK")
        XCTAssertEqual(store.trails.count, 4)
    }

    func testThemeArtworkLoadsFromRemoteAndFallsBackToBundled() async throws {
        let remoteSceneData = smallPNG(width: 6, height: 4, color: .systemBlue)
        var root = try bundledJSONObject()
        root["updatedAt"] = "2027-01-03T00:00:00Z"
        let manifestData = try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
        StubURLProtocol.setHandler { request in
            let path = request.url?.path ?? ""
            if path.hasSuffix("/content/trails.json") {
                return StubURLProtocol.Stub(statusCode: 200, data: manifestData)
            }
            if path.hasSuffix("/content/themes/theme-hk-scene.png") {
                return StubURLProtocol.Stub(statusCode: 200, data: remoteSceneData, headers: ["Content-Type": "image/png"])
            }
            throw URLError(.fileDoesNotExist)
        }

        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        await store.refresh()

        let url = try XCTUnwrap(store.themeAssetURL(for: "theme-hk-scene.png"))
        XCTAssertEqual(
            url.absoluteString,
            "https://example.github.io/postcard-hunt/content/themes/theme-hk-scene.png?v=20270103T000000Z"
        )

        let remote = await store.loadThemeImage(filename: "theme-hk-scene.png")
        let remoteImage = try XCTUnwrap(remote)
        XCTAssertEqual(remoteImage.size.width, 6, accuracy: 0.01)
        XCTAssertTrue(FileManager.default.fileExists(atPath: store.diskThemeURL(filename: "theme-hk-scene.png").path))
        XCTAssertEqual(
            StubURLProtocol.requests.filter { $0.url?.path.hasSuffix("theme-hk-scene.png") == true }.count,
            1
        )

        // A theme art request that fails falls back to the bundled HK asset.
        StubURLProtocol.setHandler { _ in throw URLError(.notConnectedToInternet) }
        let pattern = await store.loadThemeImage(filename: "theme-hk-pattern.png")
        let patternImage = try XCTUnwrap(pattern)
        XCTAssertEqual(patternImage.size.width, 480, accuracy: 1)
    }

    // MARK: - Country selection

    func testCountrySelectionSwitchesThemeAndTrailAndPersists() async throws {
        let data = try manifestWithJapan()
        StubURLProtocol.setHandler { _ in StubURLProtocol.Stub(statusCode: 200, data: data) }

        let store = ContentStore(manifestURL: manifestURL, session: makeSession(), cacheDirectory: cacheDirectory)
        await store.refresh()
        XCTAssertEqual(store.themes.map(\.code), ["HK", "JP"])
        XCTAssertEqual(store.themesWithTrails().map(\.code), ["HK", "JP"])
        XCTAssertEqual(store.source, .remote)

        let appState = AppState(content: store, defaults: defaults)
        XCTAssertEqual(appState.selectedCountryCode, "HK")
        XCTAssertEqual(store.countryCode(for: appState.trail), "HK")

        let japan = try XCTUnwrap(store.themes.first { $0.code == "JP" })
        appState.selectCountry(japan)
        XCTAssertEqual(appState.selectedCountryCode, "JP")
        XCTAssertEqual(appState.trail.id, "tokyo-005")
        XCTAssertEqual(store.countryCode(for: appState.trail), "JP")
        XCTAssertEqual(appState.theme.code, "JP")
        XCTAssertEqual(appState.theme.rankTitle(forCollected: 8, total: 8), "Japan Chronicler")

        // Selection persists across relaunch.
        let relaunched = AppState(content: store, defaults: defaults)
        XCTAssertEqual(relaunched.selectedCountryCode, "JP")
        XCTAssertEqual(relaunched.trail.id, "tokyo-005")

        // Selecting a Hong Kong trail moves the country (and theme) back.
        let shamShuiPo = try XCTUnwrap(store.trail(withID: "sham-shui-po-001"))
        relaunched.select(shamShuiPo)
        XCTAssertEqual(relaunched.selectedCountryCode, "HK")
        XCTAssertEqual(relaunched.trail.id, "sham-shui-po-001")
        XCTAssertEqual(relaunched.theme.code, "HK")
    }
}
