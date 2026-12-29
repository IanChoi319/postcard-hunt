import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var store: TrailStore
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var content: ContentStore
    @Binding var tab: AppTab
    @State private var showCredits = false

    private var trail: Trail { appState.trail }

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 26) {
                        header
                        intro
                        heroCard
                        if content.trails.count > 1 {
                            moreTrails
                        }
                        if store.completedCount(in: trail) > 0 {
                            progressCard
                        }
                        howItWorks
                        fieldNote
                        footer
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showCredits) {
                CreditsView()
            }
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text("POSTCARD HUNT")
                    .font(PostcardFont.kicker)
                    .tracking(2.4)
                    .foregroundStyle(Palette.ink)
                Text("Field notes from Hong Kong")
                    .font(.system(size: 12, weight: .regular, design: .serif))
                    .italic()
                    .foregroundStyle(Palette.inkSoft)
            }
            Spacer()
            Button {
                showCredits = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Palette.paperLight.opacity(0.65)))
                    .overlay(Circle().strokeBorder(Palette.line, lineWidth: 1))
            }
            .accessibilityLabel("About Postcard Hunt and photo credits")
            .accessibilityIdentifier("home.info")
        }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "TRAIL \(trail.numberLabel) · \(trail.title.uppercased())")
            headline
                .font(PostcardFont.hero)
                .lineSpacing(-1)
                .fixedSize(horizontal: false, vertical: true)
            Text("Self-guided photo trails across Hong Kong. Pick a neighbourhood and go looking.")
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(Palette.inkSoft)
                .lineSpacing(3)
        }
        .padding(.top, 4)
    }

    private var headline: Text {
        Text("Find the city,\n").foregroundColor(Palette.ink)
            + Text("one postcard").italic().foregroundColor(Palette.orange)
            + Text("\nat a time.").foregroundColor(Palette.ink)
    }

    private var heroCard: some View {
        NavigationLink {
            TrailDetailView(trail: trail)
        } label: {
            ZStack(alignment: .bottomLeading) {
                FillPhoto(trail.heroImageName)
                    .frame(height: 396)

                LinearGradient(
                    stops: [
                        .init(color: .black.opacity(0.22), location: 0.0),
                        .init(color: .clear, location: 0.28),
                        .init(color: Palette.ink.opacity(0.64), location: 0.60),
                        .init(color: Palette.ink.opacity(0.96), location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 9) {
                    HStack {
                        Chip(text: "START HERE")
                        Spacer()
                        Text("TRAIL \(trail.numberLabel)")
                            .font(PostcardFont.number)
                            .tracking(1.4)
                            .foregroundStyle(.white.opacity(0.92))
                    }

                    Spacer(minLength: 70)

                    Text(trail.chineseName)
                        .font(.system(size: 14, weight: .semibold))
                        .tracking(4)
                        .foregroundStyle(.white.opacity(0.82))

                    Text(trail.title)
                        .font(.system(size: 43, weight: .medium, design: .serif))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(trail.tagline)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 15) {
                        heroStat("mappin.and.ellipse", "\(trail.stopCount) stops")
                        heroStat("figure.walk", String(format: "%.1f km", trail.distanceKm))
                        heroStat("clock", trail.durationText)
                    }
                    .padding(.top, 2)

                    HStack {
                        Text("Start the hunt")
                            .font(.system(size: 15, weight: .semibold))
                        Spacer()
                        Image(systemName: "arrow.right")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(Capsule().fill(Palette.paperLight))
                    .padding(.top, 4)
                }
                .padding(18)
            }
            .frame(height: 396)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(.white.opacity(0.35), lineWidth: 1)
            )
            .shadow(color: Palette.ink.opacity(0.16), radius: 16, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open Trail \(trail.numberLabel), \(trail.title)")
        .accessibilityIdentifier("home.hero")
    }

    private func heroStat(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
            Text(text)
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundStyle(.white.opacity(0.88))
    }


    // MARK: - More trails

    private var moreTrails: some View {
        let others = content.trails.filter { $0.id != trail.id }
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Kicker(text: "KEEP WANDERING")
                    Text("More ways to wander")
                        .font(PostcardFont.title)
                        .foregroundStyle(Palette.ink)
                }
                Spacer()
                Text("\(content.trails.count) trails")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.inkSoft)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(others) { other in
                        NavigationLink {
                            TrailDetailView(trail: other)
                        } label: {
                            moreTrailCard(other)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("more.trail.\(other.number)")
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabled()
        }
    }

    private func moreTrailCard(_ other: Trail) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                FillPhoto(other.heroImageName)
                    .frame(height: 112)
                LinearGradient(
                    colors: [.black.opacity(0.28), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 112)
                Chip(text: "TRAIL \(other.numberLabel)")
                    .padding(9)
            }
            .frame(height: 112)
            .clipped()

            VStack(alignment: .leading, spacing: 3) {
                Text(other.title)
                    .font(.system(size: 18, weight: .semibold, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .multilineTextAlignment(.leading)
                Text("\(other.stopCount) stops · \(String(format: "%.1f", other.distanceKm)) km")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Palette.inkSoft)
            }
            .padding(12)
        }
        .frame(width: 218)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.card)
        )
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Palette.line, lineWidth: 1)
        )
    }

    private var progressCard: some View {
        let count = store.completedCount(in: trail)
        let remaining = max(trail.stopCount - count, 0)

        return Button {
            tab = .stamps
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Palette.line, lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: CGFloat(count) / CGFloat(trail.stopCount))
                        .stroke(Palette.orange, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(count)")
                        .font(.system(size: 18, weight: .bold, design: .serif))
                        .foregroundStyle(Palette.ink)
                }
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Your stamp book")
                        .font(PostcardFont.bodyStrong)
                        .foregroundStyle(Palette.ink)
                    Text(remaining == 0 ? "All eight found. Go and see." : "\(remaining) postcards to go.")
                        .font(PostcardFont.small)
                        .foregroundStyle(Palette.inkSoft)
                }

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.orange)
            }
            .padding(15)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Palette.line, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Open your stamp book, \(count) of \(trail.stopCount) postcards found")
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Kicker(text: "HOW IT WORKS")
            Text("Not a checklist.\nA little game.")
                .font(PostcardFont.title)
                .foregroundStyle(Palette.ink)
                .lineSpacing(-1)

            VStack(spacing: 0) {
                howRow(number: "01", title: "Pick up the trail", detail: "\(trail.stopCount) real places, one short walk. Start anywhere you like.")
                Hairline().opacity(0.8)
                howRow(number: "02", title: "Follow the clue", detail: "The map gets you close; the prompt tells you what to look for.")
                Hairline().opacity(0.8)
                howRow(number: "03", title: "Keep the postcard", detail: "Add your shot, claim the stamp and unlock the story.")
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Palette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Palette.line, lineWidth: 1)
            )
        }
    }

    private func howRow(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(number)
                .font(.system(size: 22, weight: .regular, design: .serif))
                .foregroundStyle(Palette.orange)
                .frame(width: 30, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(PostcardFont.bodyStrong)
                    .foregroundStyle(Palette.ink)
                Text(detail)
                    .font(PostcardFont.small)
                    .foregroundStyle(Palette.inkSoft)
                    .lineSpacing(2)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 11)
    }

    private var fieldNote: some View {
        VStack(alignment: .leading, spacing: 10) {
            Kicker(text: "FIELD NOTE")
            Text("“The best way to see a city is to go looking for something small.”")
                .font(.system(size: 23, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(Palette.ink)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Text("— a note in the margin")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.inkSoft)
        }
        .padding(.top, 4)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Text("Made for slow afternoons.")
                .font(.system(size: 12, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(Palette.inkSoft)
            Spacer()
            Button("Credits & sources") {
                showCredits = true
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Palette.ink)
        }
        .padding(.top, 2)
    }
}
