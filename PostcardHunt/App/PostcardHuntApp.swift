import SwiftUI

@main
struct PostcardHuntApp: App {
    @StateObject private var content: ContentStore
    @StateObject private var store: TrailStore
    @StateObject private var location = LocationManager()
    @StateObject private var appState: AppState

    init() {
        let content = ContentStore()
        let store = TrailStore()
        if ProcessInfo.processInfo.arguments.contains("--reset-progress") {
            store.reset()
        }
        _content = StateObject(wrappedValue: content)
        _store = StateObject(wrappedValue: store)
        _appState = StateObject(wrappedValue: AppState(content: content))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(content)
                .environmentObject(store)
                .environmentObject(location)
                .environmentObject(appState)
                .preferredColorScheme(.light)
        }
    }
}
