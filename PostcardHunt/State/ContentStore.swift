import Foundation
import UIKit

enum ContentSource: Equatable {
    case bundled
    case cache
    case remote
}

enum ContentStoreError: LocalizedError {
    case badResponse(Int)
    case invalidPayload([String])

    var errorDescription: String? {
        switch self {
        case .badResponse(let code):
            return "The content server answered with HTTP \(code)."
        case .invalidPayload(let errors):
            return errors.first ?? "The content server sent invalid trail data."
        }
    }
}

/// Owns the trail catalogue and its images.
///
/// - The bundled `trails.json` snapshot is available synchronously on launch.
/// - A previously fetched manifest in the cache is shown immediately if present.
/// - `refresh()` fetches the GitHub Pages manifest, validates it, applies it,
///   and caches it for the next launch.
/// - Images load from the same content directory, are cached on disk by content
///   version, and fall back to the bundled asset catalogue when offline.
@MainActor
final class ContentStore: ObservableObject {
    @Published private(set) var trails: [Trail]
    @Published private(set) var themes: [CountryTheme]
    @Published private(set) var updatedAt: String
    @Published private(set) var source: ContentSource
    @Published private(set) var lastRefreshError: String?
    @Published private(set) var isRefreshing = false

    /// `nil` means this build is offline-only (bundled snapshot and bundled images).
    let manifestURL: URL?

    private let session: URLSession
    private let cacheDirectory: URL
    private let imageCache = NSCache<NSString, UIImage>()
    private var inFlightImages: [String: Task<UIImage?, Never>] = [:]
    private var inFlightThemeImages: [String: Task<UIImage?, Never>] = [:]

    init(manifestURL: URL? = ContentConfig.manifestURL,
         session: URLSession = .shared,
         cacheDirectory: URL? = nil) {
        self.manifestURL = manifestURL
        self.session = session
        let cache = cacheDirectory ?? Self.defaultCacheDirectory()
        self.cacheDirectory = cache

        guard let bundled = BundledContent.payload else {
            fatalError("Postcard Hunt is missing its bundled trails.json fallback. Run scripts/publish_content.py.")
        }
        self.trails = bundled.trails
        self.themes = Self.resolvedThemes(from: bundled)
        self.updatedAt = bundled.updatedAt
        self.source = .bundled

        try? FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)

        // A cached remote manifest is only trusted when this build is actually
        // configured to fetch from a manifest URL (not for offline-only builds).
        if manifestURL != nil, let cached = Self.loadCachedPayload(from: cache) {
            self.trails = cached.trails
            self.themes = Self.resolvedThemes(from: cached)
            self.updatedAt = cached.updatedAt
            self.source = .cache
        }
        removeStaleImageDirectories()
    }

    // MARK: - Catalogue

    var defaultTrail: Trail { trails[0] }

    func trail(withID id: String) -> Trail? {
        trails.first { $0.id == id }
    }

    // MARK: - Country themes

    var defaultTheme: CountryTheme { themes.first ?? .hongKong }

    /// Resolves a trail's country theme, falling back to the first available theme.
    func theme(for code: String?) -> CountryTheme {
        if let code, let match = themes.first(where: { $0.code == code }) {
            return match
        }
        return defaultTheme
    }

    /// Country code for a trail. Older cached manifests have no countryCode;
    /// those trails belong to the first theme (Hong Kong in current content).
    func countryCode(for trail: Trail) -> String {
        trail.countryCode ?? defaultTheme.code
    }

    /// Themes that actually have at least one trail, in manifest order.
    func themesWithTrails() -> [CountryTheme] {
        let codes = Set(trails.map { countryCode(for: $0) })
        let matched = themes.filter { codes.contains($0.code) }
        return matched.isEmpty ? [defaultTheme] : matched
    }

    private static func resolvedThemes(from payload: ContentPayload) -> [CountryTheme] {
        if let themes = payload.themes, !themes.isEmpty { return themes }
        return [.hongKong]
    }

    var imageVersion: String { updatedAt }

    /// A filesystem-safe token derived from `updatedAt`; used to version image
    /// URLs and the on-disk image cache so a swapped photo with the same name
    /// is picked up the next time content changes.
    var imageVersionToken: String {
        let filtered = updatedAt.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        let token = String(String.UnicodeScalarView(filtered))
        return token.isEmpty ? "current" : String(token.prefix(40))
    }

    /// URL for a country-theme art asset under `content/themes/`.
    func themeAssetURL(for filename: String) -> URL? {
        guard let base = manifestURL?.deletingLastPathComponent() else { return nil }
        let fileURL = base
            .appendingPathComponent("themes", isDirectory: true)
            .appendingPathComponent(filename)
        guard var components = URLComponents(url: fileURL, resolvingAgainstBaseURL: true) else {
            return fileURL
        }
        components.queryItems = [URLQueryItem(name: "v", value: imageVersionToken)]
        return components.url
    }

    func imageURL(for name: String) -> URL? {
        guard let base = manifestURL?.deletingLastPathComponent() else { return nil }
        let fileURL = base
            .appendingPathComponent("images", isDirectory: true)
            .appendingPathComponent("\(name).jpg")
        guard var components = URLComponents(url: fileURL, resolvingAgainstBaseURL: true) else {
            return fileURL
        }
        components.queryItems = [URLQueryItem(name: "v", value: imageVersionToken)]
        return components.url
    }

    // MARK: - Refresh

    /// Fetch the remote manifest once. Failures are non-fatal: the current
    /// content stays in place and `lastRefreshError` records what happened.
    func refresh() async {
        guard let manifestURL, !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            var request = URLRequest(url: manifestURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw ContentStoreError.badResponse(-1)
            }
            guard (200...299).contains(http.statusCode) else {
                throw ContentStoreError.badResponse(http.statusCode)
            }
            let payload: ContentPayload
            do {
                payload = try JSONDecoder().decode(ContentPayload.self, from: data)
            } catch {
                throw ContentStoreError.invalidPayload(["The content server sent unreadable trail data."])
            }
            let errors = ContentValidation.errors(in: payload)
            guard errors.isEmpty else {
                throw ContentStoreError.invalidPayload(errors)
            }

            let versionChanged = payload.updatedAt != updatedAt
            trails = payload.trails
            themes = Self.resolvedThemes(from: payload)
            updatedAt = payload.updatedAt
            source = .remote
            lastRefreshError = nil
            persistCache(data)
            if versionChanged {
                imageCache.removeAllObjects()
                inFlightImages.removeAll()
                inFlightThemeImages.removeAll()
                removeStaleImageDirectories()
                // The theme may have changed the effective country; nothing else to
                // reset here because AppState resolves its trail against the new data.
            }
        } catch {
            lastRefreshError = error.localizedDescription
        }
    }

    // MARK: - Images

    /// Fast, synchronous image for places that cannot wait (camera ghost
    /// overlay): memory cache for the current content version, then bundled.
    func cachedImage(named name: String) -> UIImage? {
        if let cached = imageCache.object(forKey: cacheKey(for: name) as NSString) {
            return cached
        }
        return UIImage(named: name)
    }

    /// Loads the current version of a reference photo: memory cache → disk
    /// cache → remote content directory → bundled asset. The remote version
    /// wins over the bundled asset when both exist, so a swapped photo reaches
    /// the app without a release.
    func loadImage(named name: String) async -> UIImage? {
        let key = cacheKey(for: name)
        if let cached = imageCache.object(forKey: key as NSString) {
            return cached
        }
        if let existing = inFlightImages[name] {
            return await existing.value
        }

        let token = imageVersionToken
        let diskURL = diskImageURL(named: name, token: token)
        let remoteURL = imageURL(for: name)
        let session = self.session

        let task = Task<UIImage?, Never> { [weak self] in
            if let data = await Self.readData(at: diskURL), let image = UIImage(data: data) {
                return image
            }
            guard let remoteURL else {
                return UIImage(named: name)
            }
            var request = URLRequest(url: remoteURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            if let (data, response) = try? await session.data(for: request),
               let http = response as? HTTPURLResponse,
               (200...299).contains(http.statusCode),
               let image = UIImage(data: data) {
                // Don't repopulate an old content version's cache if a refresh
                // moved the catalogue on while this image was downloading.
                if self?.imageVersionToken == token {
                    await Self.writeData(data, to: diskURL)
                }
                return image
            }
            return UIImage(named: name)
        }

        inFlightImages[name] = task
        let image = await task.value
        inFlightImages[name] = nil
        if let image {
            imageCache.setObject(image, forKey: key as NSString)
        }
        return image
    }

    private func cacheKey(for name: String) -> String {
        "\(imageVersionToken)|\(name)"
    }

    // MARK: - Theme artwork

    /// Fast synchronous theme art: current-version memory cache, then bundled
    /// asset. Used as a placeholder while the remote version loads.
    func cachedThemeImage(filename: String) -> UIImage? {
        if let cached = imageCache.object(forKey: themeCacheKey(filename) as NSString) {
            return cached
        }
        return UIImage(named: CountryTheme.assetName(from: filename))
    }

    /// Loads country-theme artwork: memory → disk → `content/themes/<filename>`
    /// → bundled asset. Remote art wins over the bundled fallback so a theme
    /// can be updated or added without a release.
    func loadThemeImage(filename: String) async -> UIImage? {
        let key = themeCacheKey(filename)
        if let cached = imageCache.object(forKey: key as NSString) {
            return cached
        }
        if let existing = inFlightThemeImages[filename] {
            return await existing.value
        }

        let token = imageVersionToken
        let fallback = UIImage(named: CountryTheme.assetName(from: filename))
        let diskURL = diskThemeURL(filename: filename, token: token)
        let remoteURL = themeAssetURL(for: filename)
        let session = self.session

        let task = Task<UIImage?, Never> { [weak self] in
            if let data = await Self.readData(at: diskURL), let image = UIImage(data: data) {
                return image
            }
            guard let remoteURL else { return fallback }
            var request = URLRequest(url: remoteURL, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
            request.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            if let (data, response) = try? await session.data(for: request),
               let http = response as? HTTPURLResponse,
               (200...299).contains(http.statusCode),
               let image = UIImage(data: data) {
                if self?.imageVersionToken == token {
                    await Self.writeData(data, to: diskURL)
                }
                return image
            }
            return fallback
        }

        inFlightThemeImages[filename] = task
        let image = await task.value
        inFlightThemeImages[filename] = nil
        if let image {
            imageCache.setObject(image, forKey: key as NSString)
        }
        return image
    }

    private func themeCacheKey(_ filename: String) -> String {
        "theme|\(imageVersionToken)|\(filename)"
    }

    func diskThemeURL(filename: String, token: String? = nil) -> URL {
        cacheDirectory
            .appendingPathComponent("themes", isDirectory: true)
            .appendingPathComponent(token ?? imageVersionToken, isDirectory: true)
            .appendingPathComponent(filename)
    }

    func diskImageURL(named name: String, token: String? = nil) -> URL {
        cacheDirectory
            .appendingPathComponent("images", isDirectory: true)
            .appendingPathComponent(token ?? imageVersionToken, isDirectory: true)
            .appendingPathComponent("\(name).jpg")
    }

    private func removeStaleImageDirectories() {
        for folder in ["images", "themes"] {
            let root = cacheDirectory.appendingPathComponent(folder, isDirectory: true)
            guard let entries = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else {
                continue
            }
            for entry in entries where entry.lastPathComponent != imageVersionToken {
                try? FileManager.default.removeItem(at: entry)
            }
        }
    }

    private static func readData(at url: URL) async -> Data? {
        await Task.detached(priority: .utility) {
            try? Data(contentsOf: url)
        }.value
    }

    private static func writeData(_ data: Data, to url: URL) async {
        await Task.detached(priority: .utility) {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? data.write(to: url, options: .atomic)
        }.value
    }

    // MARK: - Cache

    private func persistCache(_ data: Data) {
        try? data.write(to: cacheDirectory.appendingPathComponent("trails.json"), options: .atomic)
    }

    private static func loadCachedPayload(from directory: URL) -> ContentPayload? {
        let url = directory.appendingPathComponent("trails.json")
        guard let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(ContentPayload.self, from: data),
              ContentValidation.errors(in: payload).isEmpty else {
            return nil
        }
        return payload
    }

    private static func defaultCacheDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent("PostcardHuntContent", isDirectory: true)
    }
}
