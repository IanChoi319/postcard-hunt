import SwiftUI

struct StampBookView: View {
    @EnvironmentObject private var store: TrailStore
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var content: ContentStore
    @Binding var tab: AppTab

    @State private var showRecap = false
    @State private var showReset = false
    @State private var showCredits = false

    private var trail: Trail { appState.trail }
    private let columns = [
        GridItem(.flexible(), spacing: 13, alignment: .top),
        GridItem(.flexible(), spacing: 13, alignment: .top)
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        stampGrid
                        actionArea
                        footerLinks
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .fullScreenCover(isPresented: $showRecap) {
                RecapView(trail: trail)
            }
            .sheet(isPresented: $showCredits) {
                CreditsView()
            }
            .alert("Reset all trails?", isPresented: $showReset) {
                Button("Reset all", role: .destructive) {
                    store.reset()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes all your collected postcards and photos from this phone.")
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Kicker(text: "STAMP BOOK")
                Text("Postcards\nyou've kept.")
                    .font(.system(size: 35, weight: .medium, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .lineSpacing(-1)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Your shots stay on this phone — until you choose to share them.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(Palette.inkSoft)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                trailMenu
                    .padding(.top, 3)
            }
            Spacer(minLength: 0)
            progressRing
        }
    }

    private var trailMenu: some View {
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
            HStack(spacing: 5) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 10, weight: .semibold))
                Text(trail.title)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(Palette.card))
            .overlay(Capsule().strokeBorder(Palette.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("stamps.trail.menu")
        .accessibilityLabel("Change trail, currently \(trail.title)")
    }

    private var progressRing: some View {
        let count = store.completedCount(in: trail)
        return ZStack {
            Circle()
                .stroke(Palette.line, lineWidth: 7)
            Circle()
                .trim(from: 0, to: CGFloat(count) / CGFloat(max(trail.stopCount, 1)))
                .stroke(Palette.orange, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: -2) {
                Text("\(count)")
                    .font(.system(size: 26, weight: .semibold, design: .serif))
                    .foregroundStyle(Palette.ink)
                Text("of \(trail.stopCount)")
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
        .frame(width: 76, height: 76)
        .padding(.top, 3)
        .accessibilityLabel("\(count) of \(trail.stopCount) postcards collected")
    }

    // MARK: - Grid

    private var stampGrid: some View {
        LazyVGrid(columns: columns, spacing: 13) {
            ForEach(Array(trail.stops.enumerated()), id: \.element.id) { index, stop in
                if let photo = store.photo(for: stop) {
                    collectedCard(stop: stop, photo: photo, index: index)
                } else {
                    missingCard(stop: stop, index: index)
                }
            }
        }
    }

    private func collectedCard(stop: TrailStop, photo: UIImage, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topTrailing) {
                FillPhoto(uiImage: photo)
                    .frame(height: 104)
                Text(stop.numberLabel)
                    .font(.system(size: 10, weight: .heavy, design: .monospaced))
                    .foregroundStyle(Palette.paperLight)
                    .frame(width: 27, height: 27)
                    .background(Circle().fill(Palette.teal))
                    .overlay(Circle().strokeBorder(Palette.paperLight.opacity(0.8), lineWidth: 1.5))
                    .padding(7)
            }
            .frame(height: 104)
            .clipped()

            VStack(alignment: .leading, spacing: 3) {
                Text(stop.name)
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .multilineTextAlignment(.leading)
                Text(stop.chineseName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.inkSoft)
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.seal.fill")
                    Text("COLLECTED")
                        .tracking(0.8)
                }
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Palette.teal)
                .padding(.top, 2)
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: 198, alignment: .top)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.card)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Palette.line, lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Postcard \(stop.number), \(stop.name), collected")
    }

    private func missingCard(stop: TrailStop, index: Int) -> some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Palette.paperDeep.opacity(0.8))
                    .frame(width: 62, height: 62)
                Text(stop.numberLabel)
                    .font(.system(size: 25, weight: .semibold, design: .serif))
                    .foregroundStyle(Palette.inkSoft.opacity(0.65))
            }
            Text(stop.name)
                .font(.system(size: 16, weight: .semibold, design: .serif))
                .foregroundStyle(Palette.ink.opacity(0.78))
                .lineLimit(2)
                .minimumScaleFactor(0.82)
                .multilineTextAlignment(.center)
            Text("Not found yet")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(Palette.inkSoft.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .frame(height: 198)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.paperLight.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    Palette.inkSoft.opacity(0.28),
                    style: StrokeStyle(lineWidth: 1.4, dash: [5, 4])
                )
        )
        .overlay(alignment: .topTrailing) {
            Button {
                tab = .hunt
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Palette.orange)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Palette.paperLight.opacity(0.9)))
            }
            .buttonStyle(.plain)
            .padding(7)
            .accessibilityLabel("Find postcard \(stop.number), \(stop.name)")
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Postcard \(stop.number), \(stop.name), not found yet")
    }

    // MARK: - Actions

    private var actionArea: some View {
        let count = store.completedCount(in: trail)
        return VStack(spacing: 10) {
            if count > 0 {
                Button {
                    showRecap = true
                } label: {
                    HStack(spacing: 8) {
                        Text("Share your postcards")
                        Spacer()
                        Image(systemName: "square.and.arrow.up")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
            }

            Button {
                tab = .hunt
            } label: {
                HStack(spacing: 8) {
                    Text(count == 0 ? "Find your first postcard" : "Keep hunting")
                    Spacer()
                    Image(systemName: "arrow.right")
                }
            }
            .buttonStyle(PrimaryButtonStyle(fill: Palette.paperLight, foreground: Palette.ink))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Palette.ink.opacity(0.24), lineWidth: 1)
            )
        }
    }

    private var footerLinks: some View {
        HStack {
            Button("Photo credits") {
                showCredits = true
            }
            Spacer()
            Button("Reset all trails") {
                showReset = true
            }
            .foregroundStyle(Palette.inkSoft)
        }
        .font(.system(size: 12, weight: .semibold))
        .padding(.top, 2)
    }
}
