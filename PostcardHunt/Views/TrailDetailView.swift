import SwiftUI

struct TrailDetailView: View {
    @EnvironmentObject private var store: TrailStore
    @EnvironmentObject private var location: LocationManager
    @EnvironmentObject private var appState: AppState
    let trail: Trail

    @State private var huntRequest: HuntRequest?
    @State private var showRecap = false

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    hero
                    statRow
                    intro
                    routeSection
                    stopsSection
                    tipsSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
        }
        .navigationTitle("Trail \(trail.numberLabel)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Palette.paper, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomBar
        }
        .fullScreenCover(item: $huntRequest) { request in
            HuntFlowView(trail: trail, startIndex: request.startIndex)
        }
        .fullScreenCover(isPresented: $showRecap) {
            RecapView(trail: trail)
        }
        .onAppear {
            appState.select(trail)
            location.requestPermissionAndStart()
        }
    }

    // MARK: - Computed

    private var completedCount: Int {
        store.completedCount(in: trail)
    }

    private var nextIndex: Int? {
        store.firstUncompletedIndex(in: trail)
    }

    private var ctaTitle: String {
        if completedCount == 0 {
            return "Start the hunt"
        }
        if let nextIndex {
            return "Continue · stop \(nextIndex + 1) of \(trail.stopCount)"
        }
        return "See your postcards"
    }

    // MARK: - Sections

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            FillPhoto(trail.heroImageName)
                .frame(height: 310)

            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.24), location: 0.0),
                    .init(color: .clear, location: 0.32),
                    .init(color: Palette.ink.opacity(0.76), location: 0.72),
                    .init(color: Palette.ink.opacity(0.96), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 4) {
                Kicker(text: "TRAIL \(trail.numberLabel) · \(trail.city.uppercased())", color: .white.opacity(0.8))
                Text(trail.chineseName)
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(3.5)
                    .foregroundStyle(.white.opacity(0.84))
                Text(trail.title)
                    .font(.system(size: 40, weight: .medium, design: .serif))
                    .foregroundStyle(.white)
                Text(trail.tagline)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(18)
        }
        .frame(height: 310)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(.white.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: Palette.ink.opacity(0.12), radius: 14, x: 0, y: 7)
    }

    private var statRow: some View {
        HStack(spacing: 0) {
            statCell("\(trail.stopCount)", "POSTCARDS")
            statDivider
            statCell(String(format: "%.1f", trail.distanceKm), "KM")
            statDivider
            statCell(trail.durationText, "TIME")
            statDivider
            statCell(trail.gradeText, "TERRAIN")
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(Palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .strokeBorder(Palette.line, lineWidth: 1)
        )
    }

    private func statCell(_ value: String, _ label: String, isWide: Bool = false) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: isWide ? 13 : 20, weight: .semibold, design: .serif))
                .foregroundStyle(Palette.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(label)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .tracking(0.7)
                .foregroundStyle(Palette.inkSoft)
        }
        .frame(maxWidth: isWide ? 70 : (isWide ? 78 : 54))
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Palette.line)
            .frame(width: 1, height: 28)
            .padding(.horizontal, 5)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 13) {
            Text(trail.intro)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(Palette.ink)
                .lineSpacing(4)
            HStack(spacing: 18) {
                Label {
                    Text("Start · \(trail.startsAt)")
                } icon: {
                    Image(systemName: "location.fill")
                }
                Label {
                    Text("Finish · \(trail.stops.last?.name ?? "")")
                } icon: {
                    Image(systemName: "flag.fill")
                }
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Palette.inkSoft)
        }
    }

    private var routeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("The route", trailing: "Tap a stop to start there")
            TrailMapView(trail: trail, interactive: false)
                .frame(height: 238)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Palette.line, lineWidth: 1)
                )
                .overlay(alignment: .topLeading) {
                    HStack(spacing: 6) {
                        Image(systemName: "figure.walk")
                        Text("Follow the numbers")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Palette.paperLight.opacity(0.92)))
                    .padding(10)
                }
        }
    }

    private var stopsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader("The \(trail.stopCount) postcards", trailing: "\(completedCount) / \(trail.stopCount) found")
            VStack(spacing: 10) {
                ForEach(Array(trail.stops.enumerated()), id: \.element.id) { index, stop in
                    Button {
                        huntRequest = HuntRequest(startIndex: index)
                    } label: {
                        stopRow(stop)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Stop \(stop.number), \(stop.name), \(store.isCompleted(stop) ? "collected" : "not collected")")
                }
            }
        }
    }

    private func stopRow(_ stop: TrailStop) -> some View {
        let done = store.isCompleted(stop)
        return HStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                FillPhoto(stop.imageName)
                    .frame(width: 74, height: 74)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                Text(stop.numberLabel)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Palette.paperLight)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(done ? Palette.teal : Palette.orange))
                    .offset(x: 4, y: 4)
            }
            VStack(alignment: .leading, spacing: 3) {
                Kicker(text: stop.kicker, color: Palette.inkSoft)
                Text(stop.name)
                    .font(.system(size: 17, weight: .semibold, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                Text(stop.chineseName)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.inkSoft)
            }
            Spacer(minLength: 4)
            Image(systemName: done ? "checkmark.seal.fill" : "chevron.right")
                .font(.system(size: done ? 19 : 13, weight: .semibold))
                .foregroundStyle(done ? Palette.teal : Palette.inkSoft)
        }
        .padding(9)
        .background(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .fill(done ? Palette.mint.opacity(0.55) : Palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 19, style: .continuous)
                .strokeBorder(done ? Palette.teal.opacity(0.35) : Palette.line, lineWidth: 1)
        )
    }

    private var tipsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker(text: "BEFORE YOU GO")
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(trail.tips.enumerated()), id: \.offset) { _, tip in
                    HStack(alignment: .top, spacing: 8) {
                        Circle()
                            .fill(Palette.orange)
                            .frame(width: 5, height: 5)
                            .padding(.top, 6)
                        Text(tip)
                            .font(.system(size: 13, weight: .regular))
                            .foregroundStyle(Palette.inkSoft)
                            .lineSpacing(2)
                    }
                }
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Palette.paperDeep.opacity(0.55))
            )
        }
    }

    private func sectionHeader(_ title: String, trailing: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(PostcardFont.title)
                .foregroundStyle(Palette.ink)
            Spacer()
            Text(trailing)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.inkSoft)
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Hairline()
            Button {
                if let nextIndex {
                    huntRequest = HuntRequest(startIndex: nextIndex)
                } else {
                    showRecap = true
                }
            } label: {
                HStack(spacing: 8) {
                    Text(ctaTitle)
                    Spacer()
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .accessibilityIdentifier("trail.cta")
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
        }
        .background(Palette.paper)
    }
}

/// A fresh identity per presentation means tapping any stop row always opens
/// the hunt at that stop, even after a previous hunt was opened from the CTA.
private struct HuntRequest: Identifiable {
    let id = UUID()
    let startIndex: Int
}
