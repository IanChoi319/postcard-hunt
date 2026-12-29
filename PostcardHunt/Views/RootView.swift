import SwiftUI

enum AppTab: Hashable {
    case hunt
    case map
    case stamps
}

struct RootView: View {
    @State private var tab: AppTab = .hunt
    @State private var lastAutomaticRefresh = Date.distantPast
    @EnvironmentObject private var content: ContentStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView(selection: $tab) {
            HomeView(tab: $tab)
                .tabItem { Label("Hunt", systemImage: "photo.on.rectangle.angled") }
                .tag(AppTab.hunt)

            MapTabView()
                .tabItem { Label("Map", systemImage: "map") }
                .tag(AppTab.map)

            StampBookView(tab: $tab)
                .tabItem { Label("Stamps", systemImage: "rosette") }
                .tag(AppTab.stamps)
        }
        .tint(Palette.orange)
        // Content is fetched at launch and whenever the app returns from the
        // background; a failed fetch silently keeps the last valid snapshot.
        .task {
            await refreshIfDue()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await refreshIfDue() }
            }
        }
    }

    /// Avoids duplicate manifest requests when launch and the first active
    /// scene-phase change arrive together. The Credits screen's manual
    /// "Check for updates" button calls `content.refresh()` directly.
    private func refreshIfDue() async {
        let now = Date()
        guard now.timeIntervalSince(lastAutomaticRefresh) > 8 else { return }
        lastAutomaticRefresh = now
        await content.refresh()
    }
}
