import SwiftUI
import MapKit
import CoreLocation

struct MapTabView: View {
    @EnvironmentObject private var store: TrailStore
    @EnvironmentObject private var location: LocationManager
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var content: ContentStore

    private var trail: Trail { appState.trail }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                TrailMapView(trail: trail, region: trail.mapTabRegion)
                    .id(trail.id)
                    .ignoresSafeArea(edges: .top)

                LinearGradient(
                    colors: [Palette.paper.opacity(0.98), Palette.paper.opacity(0.72), Palette.paper.opacity(0)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 190)
                .ignoresSafeArea(edges: .top)
                .allowsHitTesting(false)

                VStack(spacing: 0) {
                    topHeader
                    Spacer()
                    bottomPanel
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                location.requestPermissionAndStart()
            }
        }
    }

    private var topHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Kicker(text: "TRAIL \(trail.numberLabel) · MAP")
                trailTitleMenu
                Text("\(trail.stopCount) postcards across the old streets.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.inkSoft)
            }
            Spacer()
            ZStack {
                Circle()
                    .fill(Palette.ink)
                VStack(spacing: -2) {
                    Text("\(store.completedCount(in: trail))")
                        .font(.system(size: 20, weight: .semibold, design: .serif))
                    Text("of \(trail.stopCount)")
                        .font(.system(size: 7, weight: .bold, design: .monospaced))
                }
                .foregroundStyle(Palette.paperLight)
            }
            .frame(width: 49, height: 49)
            .padding(.top, 3)
        }
        .padding(.top, 8)
    }

    private var trailTitleMenu: some View {
        Menu {
            ForEach(content.trails) { option in
                Button {
                    appState.select(option)
                } label: {
                    Label(
                        "\(option.numberLabel) · \(option.title)",
                        systemImage: option.id == trail.id ? "checkmark.circle.fill" : "circle"
                    )
                }
            }
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(trail.title)
                    .font(.system(size: 31, weight: .medium, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.68)
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("map.trail.menu")
        .accessibilityLabel("Change trail, currently \(trail.title)")
    }

    private var bottomPanel: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Kicker(text: "THE ROUTE")
                    Text("\(trail.stopCount) stops · \(String(format: "%.1f", trail.distanceKm)) km")
                        .font(PostcardFont.bodyStrong)
                        .foregroundStyle(Palette.ink)
                }
                Spacer()
                Text(trail.durationText)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.inkSoft)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(trail.stops) { stop in
                        HStack(spacing: 5) {
                            Text(stop.numberLabel)
                                .font(.system(size: 9, weight: .heavy, design: .monospaced))
                            Text(stop.name)
                                .font(.system(size: 11, weight: .semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(store.isCompleted(stop) ? Palette.paperLight : Palette.ink)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(
                            Capsule().fill(store.isCompleted(stop) ? Palette.teal : Palette.paperDeep.opacity(0.9))
                        )
                    }
                }
            }
            .scrollClipDisabled()

            NavigationLink {
                TrailDetailView(trail: trail)
            } label: {
                HStack(spacing: 8) {
                    Text(store.completedCount(in: trail) == 0 ? "Open the trail" : "Continue the hunt")
                    Spacer()
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("map.openTrail")
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .fill(Palette.card.opacity(0.97))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 25, style: .continuous)
                .strokeBorder(Palette.line, lineWidth: 1)
        )
        .shadow(color: Palette.ink.opacity(0.18), radius: 20, x: 0, y: 10)
        .accessibilityElement(children: .contain)
    }
}
