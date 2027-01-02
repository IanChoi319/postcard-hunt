import SwiftUI

/// Home = quest board. A country theme drives the backdrop, palette, copy and
/// rank names; the current hunt card is the one primary action; all trails in
/// the selected country sit in a game-like picker below it.
struct HomeView: View {
    @EnvironmentObject private var store: TrailStore
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var content: ContentStore
    @Binding var tab: AppTab

    @State private var showCredits = false
    @State private var showHowItWorks = false
    @State private var huntRequest: HomeHuntRequest?
    @State private var recapRequest: HomeRecapRequest?

    // MARK: - Derived state

    private var trail: Trail { appState.trail }
    private var countryCode: String { content.countryCode(for: trail) }
    private var theme: CountryTheme { content.theme(for: countryCode) }
    private var palette: ThemePalette { theme.palette }

    private var countryTrails: [Trail] {
        content.trails.filter { content.countryCode(for: $0) == countryCode }
    }

    private var countryThemes: [CountryTheme] {
        var available = content.themesWithTrails()
        if !available.contains(where: { $0.code == theme.code }) {
            available.append(theme)
        }
        return available
    }

    private var totalStops: Int {
        countryTrails.reduce(0) { $0 + $1.stopCount }
    }

    private var totalStamps: Int {
        countryTrails.reduce(0) { $0 + store.completedCount(in: $1) }
    }

    private var completedHunts: Int {
        countryTrails.filter { $0.stopCount > 0 && store.completedCount(in: $0) == $0.stopCount }.count
    }

    private var completedInTrail: Int { store.completedCount(in: trail) }
    private var nextIndex: Int? { store.firstUncompletedIndex(in: trail) }
    private var nextStop: TrailStop? { nextIndex.map { trail.stops[$0] } }
    private var isTrailComplete: Bool { nextIndex == nil }
    private var shouldShowOnboarding: Bool { totalStamps == 0 }
    private var rankTitle: String { theme.rankTitle(forCollected: totalStamps, total: totalStops) }

    private var ctaTitle: String {
        if isTrailComplete { return "See your postcards" }
        return completedInTrail > 0 ? "Continue hunt" : "Start the hunt"
    }

    private var nextCountText: String {
        if completedInTrail > 0 || isTrailComplete {
            return "\(completedInTrail) of \(trail.stopCount) done"
        }
        return "\(trail.stopCount) stops to go"
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                ZStack(alignment: .top) {
                    HomeThemeBase(theme: theme)

                    ScrollView(.vertical, showsIndicators: false) {
                        ZStack(alignment: .top) {
                            HomeThemeScene(theme: theme)
                            VStack(alignment: .leading, spacing: 0) {
                                header
                                titleBlock
                                currentHuntCard
                                if shouldShowOnboarding {
                                    howItWorksStrip
                                        .padding(.top, 13)
                                }
                                huntPickerSection
                                    .padding(.top, 21)
                                collectionCard
                                    .padding(.top, 17)
                                footer
                                    .padding(.top, 20)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 18)
                            .padding(.top, geometry.safeAreaInsets.top + 2)
                            .padding(.bottom, 112)
                        }
                    }
                    .ignoresSafeArea(edges: .top)
                    .scrollIndicators(.hidden)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showCredits) {
                CreditsView()
            }
            .sheet(isPresented: $showHowItWorks) {
                HowItWorksSheet(theme: theme)
            }
            .fullScreenCover(item: $huntRequest) { request in
                HuntFlowView(trail: request.trail, startIndex: request.startIndex)
            }
            .fullScreenCover(item: $recapRequest) { request in
                RecapView(trail: request.trail)
            }
            .animation(.easeInOut(duration: 0.35), value: theme.code)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text("POSTCARD HUNT")
                    .font(PostcardFont.kicker)
                    .tracking(2.1)
                    .foregroundStyle(palette.inkColor)
                Text(theme.tagline)
                    .font(.system(size: 11.5, weight: .regular, design: .serif))
                    .italic()
                    .foregroundStyle(palette.inkSoftColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 4)

            Button {
                tab = .stamps
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "seal.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.accentColor)
                    HStack(spacing: 1) {
                        Text("\(totalStamps)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.inkColor)
                        Text("/\(totalStops)")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(palette.inkSoftColor)
                    }
                }
                .padding(.horizontal, 10)
                .frame(height: 32)
                .background(Capsule().fill(palette.cardColor))
                .overlay(Capsule().strokeBorder(palette.lineColor, lineWidth: 1))
                .shadow(color: palette.inkColor.opacity(0.06), radius: 4, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home.stamps")
            .accessibilityLabel("\(totalStamps) of \(totalStops) stamps collected. Open stamp book")

            Button {
                showCredits = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(palette.inkColor)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(palette.cardColor))
                    .overlay(Circle().strokeBorder(palette.lineColor, lineWidth: 1))
                    .shadow(color: palette.inkColor.opacity(0.06), radius: 4, x: 0, y: 2)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("About Postcard Hunt and photo credits")
            .accessibilityIdentifier("home.info")
        }
        .padding(.top, 4)
    }

    // MARK: - Title

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Your next hunt")
                    .font(.system(size: 36, weight: .medium, design: .serif))
                    .foregroundStyle(palette.inkColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.76)
                    .layoutPriority(1)
                Spacer(minLength: 4)
                if countryThemes.count > 1 {
                    countryMenu
                }
            }
            Text("Follow the clues. Snap a postcard. Keep the stamp.")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.inkSoftColor)
                .padding(.top, 7)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 10)
        .padding(.bottom, 54)
    }

    private var countryMenu: some View {
        Menu {
            ForEach(countryThemes) { option in
                Button {
                    appState.selectCountry(option)
                } label: {
                    Label(option.name, systemImage: option.code == theme.code ? "checkmark.circle.fill" : "circle")
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: "globe.americas.fill")
                    .font(.system(size: 10, weight: .semibold))
                Text(theme.name)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .bold))
            }
            .foregroundStyle(palette.inkColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(palette.cardColor))
            .overlay(Capsule().strokeBorder(palette.lineColor, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.country")
        .accessibilityLabel("Change country, currently \(theme.name)")
    }

    // MARK: - Current hunt card

    private var currentHuntCard: some View {
        VStack(spacing: 0) {
            NavigationLink {
                TrailDetailView(trail: trail)
            } label: {
                heroPhoto
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Trail \(trail.numberLabel), \(trail.title). View trail details")

            heroBody
        }
        .background(palette.cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(palette.lineColor, lineWidth: 1)
        )
        .shadow(color: palette.inkColor.opacity(0.15), radius: 18, x: 0, y: 8)
    }

    private var heroPhoto: some View {
        ZStack(alignment: .bottomLeading) {
            FillPhoto(trail.heroImageName)
                .frame(height: 214)

            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.32), location: 0.0),
                    .init(color: .clear, location: 0.34),
                    .init(color: Color(hex: 0x0A1A16, alpha: 0.36), location: 0.62),
                    .init(color: Color(hex: 0x0A1A16, alpha: 0.92), location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(isTrailComplete ? palette.tealColor : palette.accentColor)
                            .frame(width: 6, height: 6)
                        Text(isTrailComplete ? "HUNT COMPLETE" : "CURRENT HUNT")
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .tracking(1.3)
                            .foregroundStyle(palette.cardInkColor)
                    }
                    .padding(.horizontal, 10)
                    .frame(height: 25)
                    .background(Capsule().fill(palette.cardColor.opacity(0.94)))
                    .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)

                    Spacer(minLength: 4)

                    Text("TRAIL \(trail.numberLabel)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(1.6)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .frame(height: 25)
                        .background(Capsule().fill(Color(hex: 0x0C1E1A, alpha: 0.58)))
                        .overlay(Capsule().strokeBorder(.white.opacity(0.28), lineWidth: 1))
                }

                Spacer(minLength: 0)

                Text(trail.chineseName)
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(4)
                    .foregroundStyle(.white.opacity(0.86))
                Text(trail.title)
                    .font(.system(size: 36, weight: .medium, design: .serif))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .padding(.top, 3)
                    .shadow(color: .black.opacity(0.28), radius: 12, x: 0, y: 2)
                Text(trail.tagline)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .padding(.top, 13)
            .padding(.bottom, 13)
        }
        .frame(height: 214)
        .clipped()
        .contentShape(Rectangle())
    }

    private var heroBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 8) {
                HStack(spacing: 12) {
                    statItem("mappin.and.ellipse", "\(trail.stopCount) stops")
                    statItem("figure.walk", String(format: "%.1f km", trail.distanceKm))
                    statItem("clock", trail.durationText)
                }
                Spacer(minLength: 4)
                Text(trail.gradeText.uppercased())
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(1.1)
                    .foregroundStyle(palette.tealColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(palette.mintColor))
                    .lineLimit(1)
            }

            Rectangle()
                .fill(palette.lineColor.opacity(0.8))
                .frame(height: 1)
                .padding(.top, 9)
                .padding(.bottom, 8)

            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text("NEXT STOP")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(1.3)
                    .foregroundStyle(palette.accentColor)
                if let nextStop {
                    Text("\(nextStop.numberLabel) · \(nextStop.name)")
                        .font(.system(size: 15, weight: .semibold, design: .serif))
                        .foregroundStyle(palette.cardInkColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.78)
                } else {
                    Text("All stops collected")
                        .font(.system(size: 15, weight: .semibold, design: .serif))
                        .foregroundStyle(palette.cardInkColor)
                }
                Spacer(minLength: 4)
                Text(nextCountText)
                    .font(.system(size: 9, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.cardInkSoftColor)
                    .lineLimit(1)
            }

            stampRow
                .padding(.top, 8)

            ctaButton
                .padding(.top, 10)

            NavigationLink {
                TrailDetailView(trail: trail)
            } label: {
                HStack(spacing: 3) {
                    Text("View trail details")
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.accentColor)
                }
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(palette.cardInkSoftColor)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 2)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("home.hero")
            .accessibilityLabel("Open Trail \(trail.numberLabel), \(trail.title) details")
            .padding(.top, 7)
        }
        .padding(.horizontal, 16)
        .padding(.top, 11)
        .padding(.bottom, 12)
    }

    private func statItem(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(palette.cardInkSoftColor)
            Text(text)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(palette.cardInkColor)
                .lineLimit(1)
        }
    }

    private var stampRow: some View {
        HStack(spacing: 7) {
            Text("STAMPS")
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .tracking(1.1)
                .foregroundStyle(palette.cardInkSoftColor)

            HStack(spacing: 4) {
                ForEach(Array(trail.stops.enumerated()), id: \.element.id) { index, stop in
                    StampToken(number: stop.number, state: tokenState(index: index), palette: palette)
                }
            }

            Spacer(minLength: 4)

            HStack(spacing: 1) {
                Text("\(completedInTrail)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.cardInkColor)
                Text("/\(trail.stopCount)")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.cardInkSoftColor)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stampAccessibilityLabel)
    }

    private func tokenState(index: Int) -> StampToken.State {
        if store.isCompleted(trail.stops[index]) { return .done }
        if nextIndex == index { return .next }
        return .upcoming
    }

    private var stampAccessibilityLabel: String {
        if let nextStop {
            return "\(completedInTrail) of \(trail.stopCount) stamps collected. Next stop: \(nextStop.name)."
        }
        return "\(completedInTrail) of \(trail.stopCount) stamps collected. All stops done."
    }

    private var ctaButton: some View {
        Button {
            if let nextIndex {
                huntRequest = HomeHuntRequest(trail: trail, startIndex: nextIndex)
            } else {
                recapRequest = HomeRecapRequest(trail: trail)
            }
        } label: {
            HStack(spacing: 9) {
                ZStack {
                    Circle()
                        .fill(palette.goldColor)
                        .frame(width: 26, height: 26)
                    Image(systemName: "play.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(palette.inkColor)
                        .offset(x: 1)
                }
                Text(ctaTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(palette.collectionInkColor)
                Spacer(minLength: 4)
                Image(systemName: "arrow.right")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(palette.collectionInkColor)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(palette.inkColor)
            )
            .shadow(color: palette.inkColor.opacity(0.22), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.continue")
        .accessibilityLabel(ctaAccessibilityLabel)
    }

    private var ctaAccessibilityLabel: String {
        if let nextStop {
            return "\(ctaTitle), \(trail.title). Next stop \(nextStop.numberLabel), \(nextStop.name)."
        }
        return "\(ctaTitle), \(trail.title)."
    }

    // MARK: - First-run onboarding

    private var howItWorksStrip: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("HOW A HUNT WORKS")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(1.3)
                    .foregroundStyle(palette.accentColor)
                Spacer(minLength: 4)
                Text("Three steps, one afternoon")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(palette.cardInkSoftColor)
            }
            HStack(alignment: .top, spacing: 8) {
                howStep(number: "1", title: "Pick a hunt", detail: "Choose a trail below.")
                howStep(number: "2", title: "Follow the clue", detail: "Find the view and shoot.")
                howStep(number: "3", title: "Keep the stamp", detail: "Claim it, fill your book.")
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 11)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(palette.cardColor))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(palette.lineColor, lineWidth: 1)
        )
    }

    private func howStep(number: String, title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(number)
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.collectionInkColor)
                .frame(width: 20, height: 20)
                .background(Circle().fill(palette.accentColor))
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .serif))
                .foregroundStyle(palette.cardInkColor)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
                .padding(.top, 6)
            Text(detail)
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(palette.cardInkSoftColor)
                .lineSpacing(1.5)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 9)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(palette.backgroundBottomColor.opacity(0.45))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(palette.lineColor.opacity(0.65), lineWidth: 1)
        )
    }

    // MARK: - Choose your hunt

    private var huntPickerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("CHOOSE YOUR HUNT")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .tracking(1.5)
                        .foregroundStyle(palette.accentColor)
                    Text("Pick your next trail")
                        .font(.system(size: 25, weight: .medium, design: .serif))
                        .foregroundStyle(palette.inkColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 6)
                Text("\(countryTrails.count) TRAILS · \(totalStops) STOPS")
                    .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundStyle(palette.inkSoftColor)
                    .padding(.bottom, 3)
                    .lineLimit(1)
            }

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 11),
                    GridItem(.flexible(), spacing: 11)
                ],
                spacing: 11
            ) {
                ForEach(countryTrails) { other in
                    NavigationLink {
                        TrailDetailView(trail: other)
                    } label: {
                        huntPickerCard(other)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("more.trail.\(other.number)")
                    .accessibilityLabel(pickerAccessibilityLabel(for: other))
                }
            }
        }
    }

    private func pickerAccessibilityLabel(for other: Trail) -> String {
        let done = store.completedCount(in: other)
        var state = ""
        if other.id == trail.id {
            state = ". Current hunt."
        } else if other.stopCount > 0, done == other.stopCount {
            state = ". Completed."
        } else if done == 0 {
            state = ". New."
        }
        return "Trail \(other.numberLabel), \(other.title), \(other.stopCount) stops, \(String(format: "%.1f", other.distanceKm)) kilometres, \(other.gradeText), \(done) of \(other.stopCount) stamps collected\(state)"
    }

    private func huntPickerCard(_ other: Trail) -> some View {
        let done = store.completedCount(in: other)
        let isCurrent = other.id == trail.id
        let isComplete = other.stopCount > 0 && done == other.stopCount

        return VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                FillPhoto(other.heroImageName)
                    .frame(height: 91)
                LinearGradient(
                    colors: [Color(hex: 0x0A1A16, alpha: 0.32), .clear, Color(hex: 0x0A1A16, alpha: 0.14)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 91)

                HStack(alignment: .top) {
                    Text(other.numberLabel)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .tracking(1)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .frame(height: 22)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(Color(hex: 0x0C1E1A, alpha: 0.68)))
                        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(.white.opacity(0.22), lineWidth: 1))
                    Spacer(minLength: 4)
                    if isCurrent {
                        pickerChip("CURRENT", background: palette.accentColor, foreground: palette.cardColor)
                    } else if isComplete {
                        pickerChip("DONE", background: palette.tealColor, foreground: palette.cardColor)
                    } else if done == 0 {
                        pickerChip("NEW", background: palette.cardColor.opacity(0.94), foreground: palette.cardInkColor)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.top, 8)
            }
            .frame(height: 91)
            .clipped()

            VStack(alignment: .leading, spacing: 0) {
                Text(other.title)
                    .font(.system(size: 16, weight: .semibold, design: .serif))
                    .foregroundStyle(palette.cardInkColor)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: 35, alignment: .topLeading)

                Text("\(other.stopCount) stops · \(String(format: "%.1f", other.distanceKm)) km · \(other.gradeText)")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(palette.cardInkSoftColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                    .padding(.top, 4)

                HStack(spacing: 3) {
                    ForEach(other.stops) { stop in
                        MiniStampPip(done: store.isCompleted(stop), palette: palette)
                    }
                    Spacer(minLength: 2)
                    Text("\(done)/\(other.stopCount)")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(isCurrent ? palette.accentDeepColor : palette.cardInkSoftColor)
                        .lineLimit(1)
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 10)
            .padding(.top, 9)
            .padding(.bottom, 10)
        }
        .background(palette.cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(isCurrent ? palette.accentColor : palette.lineColor, lineWidth: isCurrent ? 1.8 : 1.3)
        )
        .shadow(color: isCurrent ? palette.accentColor.opacity(0.16) : palette.inkColor.opacity(0.07), radius: isCurrent ? 8 : 6, x: 0, y: 4)
    }

    private func pickerChip(_ text: String, background: Color, foreground: Color) -> some View {
        Text(text)
            .font(.system(size: 8, weight: .bold, design: .monospaced))
            .tracking(0.9)
            .foregroundStyle(foreground)
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(Capsule().fill(background))
    }

    // MARK: - Collection

    private var collectionCard: some View {
        let fraction: CGFloat = totalStops > 0 ? CGFloat(totalStamps) / CGFloat(totalStops) : 0
        let meta = "\(totalStamps) of \(totalStops) postcards · \(completedHunts) of \(countryTrails.count) hunts complete"

        return Button {
            tab = .stamps
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().fill(.white.opacity(0.06))
                    Circle().strokeBorder(palette.goldColor.opacity(0.85), lineWidth: 1.5)
                    VStack(spacing: 2) {
                        Image(systemName: "seal.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.goldColor)
                        Text("\(totalStamps)/\(totalStops)")
                            .font(.system(size: 8, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.goldColor)
                    }
                }
                .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 0) {
                    Text("YOUR COLLECTION")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .tracking(1.35)
                        .foregroundStyle(palette.goldColor)
                    Text(rankTitle)
                        .font(.system(size: 20, weight: .medium, design: .serif))
                        .foregroundStyle(palette.collectionInkColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .padding(.top, 2)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(palette.collectionInkColor.opacity(0.17))
                            Capsule()
                                .fill(palette.goldColor)
                                .frame(width: max(0, geo.size.width * fraction))
                        }
                    }
                    .frame(height: 5)
                    .padding(.top, 7)

                    Text(meta)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(palette.collectionInkColor.opacity(0.72))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                        .padding(.top, 6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.collectionInkColor)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(.white.opacity(0.1)))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: 23, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [palette.collectionColor, palette.collectionColor.opacity(0.88)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay {
                        // Soft gold glow in the top-right corner. A gradient
                        // (not a fixed-size Circle view) so the decoration can
                        // never influence the card's layout height.
                        RadialGradient(
                            colors: [palette.goldColor.opacity(0.17), palette.goldColor.opacity(0)],
                            center: UnitPoint(x: 0.9, y: 0.0),
                            startRadius: 0,
                            endRadius: 115
                        )
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 23, style: .continuous))
            }
            .shadow(color: palette.inkColor.opacity(0.22), radius: 12, x: 0, y: 8)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("home.collection")
        .accessibilityLabel("Collection, \(rankTitle), \(totalStamps) of \(totalStops) postcards, \(completedHunts) of \(countryTrails.count) hunts complete. Open stamp book")
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(alignment: .center, spacing: 8) {
            Text("Made for slow afternoons.")
                .font(.system(size: 11.5, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(palette.inkSoftColor)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            HStack(spacing: 7) {
                Button("How it works") { showHowItWorks = true }
                Circle().fill(palette.inkSoftColor.opacity(0.6)).frame(width: 3, height: 3)
                Button("Credits & sources") { showCredits = true }
            }
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(palette.inkColor)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 2)
    }
}

// MARK: - Presentation payloads

private struct HomeHuntRequest: Identifiable {
    let id = UUID()
    let trail: Trail
    let startIndex: Int
}

private struct HomeRecapRequest: Identifiable {
    let id = UUID()
    let trail: Trail
}

// MARK: - How it works sheet

private struct HowItWorksSheet: View {
    let theme: CountryTheme
    @Environment(\.dismiss) private var dismiss

    private var palette: ThemePalette { theme.palette }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    Kicker(text: "HOW A HUNT WORKS")
                    Text("Three steps,\none afternoon.")
                        .font(.system(size: 30, weight: .medium, design: .serif))
                        .foregroundStyle(palette.inkColor)
                        .lineSpacing(-1)

                    step(number: "1", title: "Pick a hunt", detail: "Choose a trail, check its stops and set off at your own pace. You can start anywhere along the route.")
                    step(number: "2", title: "Follow the clue", detail: "At each stop read the short story, look at the reference postcard and find the view. Take a photo or choose one from your library.")
                    step(number: "3", title: "Keep the stamp", detail: "Add the photo to claim the stamp. Finish the trail to fill your stamp book and share a postcard sheet.")

                    Text("Location is a helpful hint, not a gate. No account is needed; photos and stamps stay on your device.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.inkSoftColor)
                        .lineSpacing(2)
                        .padding(.top, 2)
                }
                .padding(.horizontal, 22)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .background(palette.backgroundBottomColor.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.inkColor)
                }
            }
            .toolbarBackground(palette.backgroundBottomColor, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .presentationDetents([.medium, .large])
    }

    private func step(number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.collectionInkColor)
                .frame(width: 24, height: 24)
                .background(Circle().fill(palette.accentColor))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 17, weight: .semibold, design: .serif))
                    .foregroundStyle(palette.inkColor)
                Text(detail)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(palette.inkSoftColor)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(13)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(palette.cardColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(palette.lineColor, lineWidth: 1)
        )
    }
}
