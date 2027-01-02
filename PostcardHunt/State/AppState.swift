import Foundation
import Combine

/// App-level selection. The chosen trail and its country theme are shared by
/// Home, Map and Stamp Book.
@MainActor
final class AppState: ObservableObject {
    @Published var selectedTrailID: String
    @Published var selectedCountryCode: String

    private let content: ContentStore
    private let defaults: UserDefaults

    static let trailStorageKey = "postcardhunt.selectedTrailID"
    static let countryStorageKey = "postcardhunt.selectedCountryCode"

    init(content: ContentStore, defaults: UserDefaults = .standard) {
        self.content = content
        self.defaults = defaults

        let fallbackTrail = content.defaultTrail
        let fallbackCountry = content.countryCode(for: fallbackTrail)

        if ProcessInfo.processInfo.arguments.contains("--reset-progress") {
            selectedTrailID = fallbackTrail.id
            selectedCountryCode = fallbackCountry
            defaults.set(selectedTrailID, forKey: Self.trailStorageKey)
            defaults.set(selectedCountryCode, forKey: Self.countryStorageKey)
        } else {
            let savedTrail = defaults.string(forKey: Self.trailStorageKey)
                .flatMap { content.trail(withID: $0) } ?? fallbackTrail
            selectedTrailID = savedTrail.id

            if let savedCountry = defaults.string(forKey: Self.countryStorageKey),
               content.themes.contains(where: { $0.code == savedCountry }),
               content.trails.contains(where: { content.countryCode(for: $0) == savedCountry }) {
                selectedCountryCode = savedCountry
            } else {
                selectedCountryCode = content.countryCode(for: savedTrail)
            }
        }
    }

    /// Resolves the selected trail against the live catalogue and selected
    /// country. If the selected trail belongs to another country, fall back to
    /// the first trail of the selected country.
    var trail: Trail {
        if let current = content.trail(withID: selectedTrailID),
           content.countryCode(for: current) == selectedCountryCode {
            return current
        }
        if let inCountry = content.trails.first(where: { content.countryCode(for: $0) == selectedCountryCode }) {
            return inCountry
        }
        return content.trail(withID: selectedTrailID) ?? content.defaultTrail
    }

    var theme: CountryTheme {
        content.theme(for: selectedCountryCode)
    }

    func select(_ trail: Trail) {
        selectedTrailID = trail.id
        selectedCountryCode = content.countryCode(for: trail)
        defaults.set(selectedTrailID, forKey: Self.trailStorageKey)
        defaults.set(selectedCountryCode, forKey: Self.countryStorageKey)
    }

    /// Switches the selected country/theme and, if needed, selects that
    /// country's first trail.
    func selectCountry(_ theme: CountryTheme) {
        selectedCountryCode = theme.code
        defaults.set(theme.code, forKey: Self.countryStorageKey)

        if let current = content.trail(withID: selectedTrailID),
           content.countryCode(for: current) == theme.code {
            return
        }
        if let first = content.trails.first(where: { content.countryCode(for: $0) == theme.code }) {
            selectedTrailID = first.id
            defaults.set(first.id, forKey: Self.trailStorageKey)
        }
    }
}
