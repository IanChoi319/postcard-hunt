import Foundation
import Combine

/// App-level selection. The chosen trail is shared by Home, Map and Stamp Book.
@MainActor
final class AppState: ObservableObject {
    @Published var selectedTrailID: String

    private let content: ContentStore
    private static let storageKey = "postcardhunt.selectedTrailID"

    init(content: ContentStore) {
        self.content = content
        let fallbackID = content.defaultTrail.id
        if ProcessInfo.processInfo.arguments.contains("--reset-progress") {
            selectedTrailID = fallbackID
        } else {
            selectedTrailID = UserDefaults.standard.string(forKey: Self.storageKey) ?? fallbackID
        }
    }

    /// Resolves the selected trail against the live catalogue. If a remote
    /// update removed the previously selected trail, fall back to the first one.
    var trail: Trail {
        content.trail(withID: selectedTrailID) ?? content.defaultTrail
    }

    func select(_ trail: Trail) {
        selectedTrailID = trail.id
        UserDefaults.standard.set(trail.id, forKey: Self.storageKey)
    }
}
