import Foundation

/// Where the app looks for trail content.
///
/// Resolution order:
/// 1. `--content-offline` launch argument → never fetch (bundled/cached only)
/// 2. `--content-url <url>` launch argument → local testing / staging
/// 3. `CONTENT_MANIFEST_URL` environment variable → CI / simulator testing
/// 4. `ContentManifestURL` in Info.plist, if present
/// 5. `productionManifestURL` below → production GitHub Pages manifest
///
/// A placeholder URL containing `YOUR_GITHUB_USERNAME` is treated as unset, so
/// the app quietly uses its bundled snapshot until the publisher is configured.
enum ContentConfig {
    static let infoPlistKey = "ContentManifestURL"

    /// GitHub Pages URL of the repository that publishes `docs/` from `main`.
    /// The account is the existing GitHub handle; if the repository is named
    /// something other than `postcard-hunt`, change that path segment. This is
    /// the only line to edit before the first release; after that, content
    /// updates never touch the app binary.
    static let productionManifestURL = "https://ianchoi319.github.io/postcard-hunt/content/trails.json"

    static var manifestURL: URL? {
        let process = ProcessInfo.processInfo
        if process.arguments.contains("--content-offline") {
            return nil
        }
        if let override = launchArgumentValue(after: "--content-url") {
            return validated(override)
        }
        if let env = process.environment["CONTENT_MANIFEST_URL"], !env.isEmpty {
            return validated(env)
        }
        if let raw = Bundle.main.object(forInfoDictionaryKey: infoPlistKey) as? String {
            return validated(raw)
        }
        return validated(productionManifestURL)
    }

    static func launchArgumentValue(after flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        for (index, argument) in arguments.enumerated() {
            if argument == flag, index + 1 < arguments.count {
                return arguments[index + 1]
            }
            if argument.hasPrefix(flag + "=") {
                return String(argument.dropFirst(flag.count + 1))
            }
        }
        return nil
    }

    /// Only https is accepted in production; plain http is allowed solely for
    /// a local content server running on this machine while testing.
    static func validated(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("YOUR_GITHUB_USERNAME") else { return nil }
        guard let url = URL(string: trimmed),
              let scheme = url.scheme?.lowercased(),
              let host = url.host?.lowercased() else { return nil }
        if scheme == "https" {
            return url
        }
        if scheme == "http", host == "localhost" || host == "127.0.0.1" {
            return url
        }
        return nil
    }
}
