import Foundation

/// The remote trail catalogue served from GitHub Pages (`docs/content/trails.json`).
/// The same JSON is bundled as the offline fallback.
struct ContentPayload: Codable, Equatable {
    let schemaVersion: Int
    let updatedAt: String
    /// Optional so older cached manifests (and older app builds) stay compatible.
    let themes: [CountryTheme]?
    let trails: [Trail]
}

enum ContentValidation {
    static let supportedSchemaVersion = 1

    /// Defensive checks so a malformed remote manifest can never replace the
    /// working catalogue or crash a view that expects at least one trail.
    static func errors(in payload: ContentPayload) -> [String] {
        var errors: [String] = []

        if payload.schemaVersion != supportedSchemaVersion {
            errors.append("Unsupported content schema version \(payload.schemaVersion).")
        }
        if ISO8601DateFormatter().date(from: payload.updatedAt) == nil {
            errors.append("updatedAt is not an ISO-8601 timestamp.")
        }
        if payload.trails.isEmpty {
            errors.append("The manifest contains no trails.")
            return errors
        }

        var themeCodes = Set<String>()
        if let themes = payload.themes {
            if themes.isEmpty {
                errors.append("The manifest contains an empty themes list.")
            }
            for theme in themes {
                if theme.code.isEmpty || !themeCodes.insert(theme.code).inserted {
                    errors.append("Missing or duplicate theme code '\(theme.code)'.")
                }
                let requiredThemeText = [theme.name, theme.tagline, theme.sceneImage, theme.patternImage]
                if requiredThemeText.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                    errors.append("Theme \(theme.code) is missing required text.")
                }
                if theme.ranks.count != 6 || theme.ranks.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                    errors.append("Theme \(theme.code) must define six rank titles.")
                }
                if theme.palette.allHexValues.contains(where: { !Self.isValidHexColor($0) }) {
                    errors.append("Theme \(theme.code) has an invalid palette colour.")
                }
            }
        }

        var trailIDs = Set<String>()
        var trailNumbers = Set<Int>()
        var stopIDs = Set<String>()

        for trail in payload.trails {
            if trail.id.isEmpty || !trailIDs.insert(trail.id).inserted {
                errors.append("Missing or duplicate trail id '\(trail.id)'.")
            }
            if let themes = payload.themes, !themes.isEmpty {
                if let code = trail.countryCode, !code.isEmpty {
                    if !themeCodes.contains(code) {
                        errors.append("Trail \(trail.id) references unknown theme '\(code)'.")
                    }
                } else {
                    errors.append("Trail \(trail.id) is missing a countryCode.")
                }
            }
            if trail.number < 1 || !trailNumbers.insert(trail.number).inserted {
                errors.append("Trail \(trail.id) has a missing or duplicate number.")
            }
            let requiredTrailText = [trail.title, trail.tagline, trail.intro, trail.heroImageName, trail.stampLabel]
            if requiredTrailText.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                errors.append("Trail \(trail.id) is missing required text.")
            }
            if trail.distanceKm <= 0 {
                errors.append("Trail \(trail.id) has an invalid distance.")
            }
            if trail.stops.isEmpty {
                errors.append("Trail \(trail.id) has no stops.")
                continue
            }
            if trail.stops.map(\.number) != Array(1...trail.stops.count) {
                errors.append("Trail \(trail.id) stop numbers are not sequential.")
            }

            var trailImages = Set<String>()
            for stop in trail.stops {
                if stop.id.isEmpty || !stopIDs.insert(stop.id).inserted {
                    errors.append("Missing or duplicate stop id '\(stop.id)'.")
                }
                let requiredStopText = [stop.name, stop.kicker, stop.clue, stop.why, stop.prompt, stop.imageName]
                if requiredStopText.contains(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                    errors.append("Stop \(stop.id) is missing required text.")
                }
                if !(-90...90).contains(stop.latitude) || !(-180...180).contains(stop.longitude) {
                    errors.append("Stop \(stop.id) has invalid coordinates.")
                }
                trailImages.insert(stop.imageName)
            }
            trailImages.insert(trail.heroImageName)

            if trail.credits.isEmpty {
                errors.append("Trail \(trail.id) has no photo credits.")
            }
            var creditIDs = Set<String>()
            var creditedImages = Set<String>()
            for credit in trail.credits {
                if credit.id.isEmpty || !creditIDs.insert(credit.id).inserted {
                    errors.append("Trail \(trail.id) has a missing or duplicate credit id.")
                }
                if credit.subject.isEmpty || credit.author.isEmpty || credit.license.isEmpty {
                    errors.append("Credit \(credit.id) is missing attribution text.")
                }
                if credit.sourceURL.scheme != "https" || credit.licenseURL.scheme != "https" {
                    errors.append("Credit \(credit.id) must link to https sources.")
                }
                if !credit.imageName.isEmpty {
                    creditedImages.insert(credit.imageName)
                }
            }
            let uncredited = trailImages.subtracting(creditedImages)
            if !uncredited.isEmpty {
                errors.append("Trail \(trail.id) uses uncredited images: \(uncredited.sorted().joined(separator: ", ")).")
            }
            let unusedCredits = creditedImages.subtracting(trailImages)
            if !unusedCredits.isEmpty {
                errors.append("Trail \(trail.id) credits unused images: \(unusedCredits.sorted().joined(separator: ", ")).")
            }
        }

        return errors
    }

    static func isValidHexColor(_ value: String) -> Bool {
        var raw = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasPrefix("#") { raw.removeFirst() }
        return raw.count == 6 && raw.allSatisfy { $0.isHexDigit }
    }
}

/// The snapshot compiled into the app for offline first launch and as the
/// fallback whenever the remote manifest cannot be reached or is invalid.
enum BundledContent {
    static let payload: ContentPayload? = {
        guard let url = Bundle.main.url(forResource: "trails", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let payload = try? JSONDecoder().decode(ContentPayload.self, from: data),
              ContentValidation.errors(in: payload).isEmpty else {
            return nil
        }
        return payload
    }()

    static var trails: [Trail] { payload?.trails ?? [] }

    /// Built-in Hong Kong theme when the bundled snapshot has no themes
    /// (e.g. an older snapshot) or decoding fails.
    static var themes: [CountryTheme] {
        if let themes = payload?.themes, !themes.isEmpty { return themes }
        return [.hongKong]
    }
}
