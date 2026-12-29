import SwiftUI

struct CreditsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var content: ContentStore

    var body: some View {
        NavigationStack {
            ZStack {
                PaperBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        VStack(alignment: .leading, spacing: 8) {
                            Kicker(text: "ABOUT THIS PROJECT")
                            Text("Credits & sources")
                                .font(PostcardFont.display)
                                .foregroundStyle(Palette.ink)
                            Text("Postcard Hunt is a self-guided photo-trail app for Hong Kong. The stops are real; the photographs below are used with credit. Check opening hours before you set out.")
                                .font(.system(size: 15))
                                .foregroundStyle(Palette.inkSoft)
                                .lineSpacing(3)
                        }

                        contentStatusSection

                        ForEach(content.trails) { trail in
                            photoSection(for: trail)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Kicker(text: "MAP DATA")
                            Text("Stop coordinates were checked against OpenStreetMap data (© OpenStreetMap contributors, ODbL) via Nominatim.")
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.inkSoft)
                                .lineSpacing(2)
                            Link("OpenStreetMap copyright", destination: URL(string: "https://www.openstreetmap.org/copyright")!)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Palette.orange)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Kicker(text: "A NOTE ON SAFETY")
                            Text("This is a self-guided walk. Stay on public paths, use your judgement, and take care near roads, stairs and the harbour. The trail is not an official tourism service.")
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.inkSoft)
                                .lineSpacing(2)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Kicker(text: "PRIVACY & SUPPORT")
                            Text("Your photos and stamps stay on this device, and location is used only on-device to show where you are. No account is needed.")
                                .font(.system(size: 13))
                                .foregroundStyle(Palette.inkSoft)
                                .lineSpacing(2)
                            HStack(spacing: 16) {
                                Link("Privacy policy", destination: URL(string: "https://ianchoi319.github.io/postcard-hunt/privacy.html")!)
                                Link("Support", destination: URL(string: "https://ianchoi319.github.io/postcard-hunt/support.html")!)
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.orange)
                        }

                        Text("Built with SwiftUI & MapKit · December 2026")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Palette.inkSoft)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 32)
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                }
            }
            .toolbarBackground(Palette.paper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
    }

    // MARK: - Content status

    private var contentStatusSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Kicker(text: "TRAIL CONTENT")
            Text(contentSummary)
                .font(.system(size: 13))
                .foregroundStyle(Palette.inkSoft)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            if let error = content.lastRefreshError {
                Text("Last check failed: \(error) Showing the copy already on this phone.")
                    .font(.system(size: 12))
                    .foregroundStyle(Palette.orange)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if content.manifestURL != nil {
                Button {
                    Task { await content.refresh() }
                } label: {
                    HStack(spacing: 6) {
                        if content.isRefreshing {
                            ProgressView().controlSize(.small)
                        }
                        Text(content.isRefreshing ? "Checking for updates…" : "Check for updates")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.orange)
                }
                .buttonStyle(.plain)
                .disabled(content.isRefreshing)
                .accessibilityIdentifier("credits.refresh")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20).fill(Palette.card))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.line, lineWidth: 1))
    }

    private var contentSummary: String {
        let stamp = Self.dateText(from: content.updatedAt)
        switch content.source {
        case .remote:
            return "Trail copy, stops and photos were updated from GitHub Pages · \(stamp)."
        case .cache:
            return "Showing trail content saved from the last update · \(stamp)."
        case .bundled:
            if content.manifestURL == nil {
                return "Showing the trail snapshot bundled in this build · \(stamp). Remote content is not configured in this build."
            }
            return "Showing the trail snapshot bundled in this build · \(stamp). Live content will appear when GitHub Pages can be reached."
        }
    }

    private static func dateText(from iso: String) -> String {
        let isoFormatter = ISO8601DateFormatter()
        guard let date = isoFormatter.date(from: iso) else { return iso }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_GB")
        formatter.timeZone = .current
        formatter.dateFormat = "d MMMM yyyy 'at' HH:mm"
        return formatter.string(from: date)
    }

    // MARK: - Photography

    private func photoSection(for trail: Trail) -> some View {
        let credits = trail.credits

        return VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Kicker(text: "PHOTOGRAPHY")
                Text("Trail \(trail.numberLabel) · \(trail.title)")
                    .font(.system(size: 17, weight: .semibold, design: .serif))
                    .foregroundStyle(Palette.ink)
            }

            VStack(alignment: .leading, spacing: 12) {
                ForEach(credits) { credit in
                    Link(destination: credit.sourceURL) {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(credit.subject)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Palette.ink)
                                Text("\(credit.author) · \(credit.license)")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Palette.inkSoft)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.orange)
                        }
                        .padding(.vertical, 3)
                    }
                    if credit.id != credits.last?.id {
                        Hairline().opacity(0.7)
                    }
                }
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 20).fill(Palette.card))
            .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.line, lineWidth: 1))
        }
    }
}
