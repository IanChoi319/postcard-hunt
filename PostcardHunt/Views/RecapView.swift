import SwiftUI
import UIKit

struct RecapView: View {
    @EnvironmentObject private var store: TrailStore
    @Environment(\.dismiss) private var dismiss

    let trail: Trail
    @State private var shareImage: Image?

    private var completedCount: Int {
        store.completedCount(in: trail)
    }

    private var completedDateText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter.string(from: Date())
    }

    var body: some View {
        ZStack {
            PaperBackground()
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 21) {
                    topBar
                    titleBlock
                    mosaic
                    statsStrip
                    closingNote
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 22)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomBar
        }
        .onAppear {
            prepareShareImage()
        }
    }

    // MARK: - Sections

    private var topBar: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Palette.paperLight.opacity(0.72)))
                    .overlay(Circle().strokeBorder(Palette.line, lineWidth: 1))
            }
            .accessibilityLabel("Close postcards")
            .accessibilityIdentifier("recap.close")

            Spacer()

            Kicker(text: "FIELD NOTES · TRAIL \(trail.numberLabel)")

            Spacer()

            Color.clear
                .frame(width: 38, height: 38)
        }
    }

    private var titleBlock: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("\(trail.title),\ncollected.")
                .font(.system(size: 42, weight: .medium, design: .serif))
                .foregroundStyle(Palette.ink)
                .lineSpacing(-2)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Text("\(completedCount) of \(trail.stopCount) postcards")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.orange)
                Circle()
                    .fill(Palette.inkSoft.opacity(0.4))
                    .frame(width: 3, height: 3)
                Text(completedDateText)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Palette.inkSoft)
            }
        }
    }

    private var mosaic: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 7), count: 3),
            spacing: 7
        ) {
            ForEach(trail.stops) { stop in
                ZStack(alignment: .topLeading) {
                    if let photo = store.photo(for: stop) {
                        FillPhoto(uiImage: photo)
                            .frame(height: 138)
                    } else {
                        FillPhoto(stop.imageName)
                            .frame(height: 138)
                            .saturation(0.2)
                            .opacity(0.38)
                        Text(stop.numberLabel)
                            .font(.system(size: 22, weight: .semibold, design: .serif))
                            .foregroundStyle(Palette.inkSoft)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Palette.paperDeep.opacity(0.38))
                    }

                    Text(stop.numberLabel)
                        .font(.system(size: 8, weight: .heavy, design: .monospaced))
                        .foregroundStyle(Palette.paperLight)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 3)
                        .background(
                            Capsule().fill(store.isCompleted(stop) ? Palette.ink.opacity(0.76) : Palette.inkSoft.opacity(0.62))
                        )
                        .padding(6)
                }
                .frame(height: 138)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(
                            store.isCompleted(stop) ? Color.clear : Palette.inkSoft.opacity(0.25),
                            style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                        )
                )
                .accessibilityLabel(
                    "\(stop.name), \(store.isCompleted(stop) ? "collected" : "not collected")"
                )
            }
        }
    }

    private var statsStrip: some View {
        HStack(spacing: 0) {
            miniStat(value: "\(trail.stopCount)", label: "STOPS")
            miniDivider
            miniStat(value: String(format: "%.1f", trail.distanceKm), label: "KILOMETRES")
            miniDivider
            miniStat(value: trail.durationText, label: "AFTERNOON")
        }
        .padding(.vertical, 13)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Palette.line, lineWidth: 1)
        )
    }

    private func miniStat(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 21, weight: .semibold, design: .serif))
                .foregroundStyle(Palette.ink)
            Text(label)
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .tracking(0.8)
                .foregroundStyle(Palette.inkSoft)
        }
        .frame(maxWidth: .infinity)
    }

    private var miniDivider: some View {
        Rectangle()
            .fill(Palette.line)
            .frame(width: 1, height: 27)
    }

    private var closingNote: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("“Not the whole city. Just \(trail.stopCount) corners of it — and a reason to look twice.”")
                .font(.system(size: 19, weight: .regular, design: .serif))
                .italic()
                .foregroundStyle(Palette.ink)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Text("POSTCARD HUNT · \(trail.title.uppercased())")
                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                .tracking(1.4)
                .foregroundStyle(Palette.inkSoft)
        }
        .padding(.top, 2)
    }

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Hairline()
            VStack(spacing: 8) {
                if let shareImage {
                    ShareLink(
                        item: shareImage,
                        preview: SharePreview("My \(trail.title) postcards", image: shareImage)
                    ) {
                        HStack(spacing: 8) {
                            Text("Share postcard sheet")
                            Spacer()
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                } else {
                    ShareLink(item: "I found \(completedCount) of \(trail.stopCount) postcards in \(trail.title) with Postcard Hunt.") {
                        HStack(spacing: 8) {
                            Text("Share postcard sheet")
                            Spacer()
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                }

                Button("Back to the trail") {
                    dismiss()
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Palette.inkSoft)
                .padding(.vertical, 2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 9)
            .padding(.bottom, 8)
        }
        .background(Palette.paper)
    }

    // MARK: - Share image

    @MainActor
    private func prepareShareImage() {
        guard shareImage == nil else { return }
        let card = ShareCardView(
            trail: trail,
            photos: store.photos,
            completedCount: completedCount,
            dateText: completedDateText
        )
        let renderer = ImageRenderer(content: card)
        renderer.scale = 1
        renderer.proposedSize = ProposedViewSize(width: 1080, height: 1350)
        if let image = renderer.uiImage {
            shareImage = Image(uiImage: image)
        }
    }
}

// MARK: - Share poster (1080 × 1350)

struct ShareCardView: View {
    let trail: Trail
    let photos: [String: UIImage]
    let completedCount: Int
    let dateText: String

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 4)

    var body: some View {
        ZStack {
            Palette.ink

            // Warm halo behind the title.
            Circle()
                .fill(Palette.orange.opacity(0.92))
                .frame(width: 560, height: 560)
                .blur(radius: 2)
                .offset(x: 400, y: -560)

            VStack(alignment: .leading, spacing: 22) {
                HStack(alignment: .firstTextBaseline) {
                    Text("POSTCARD HUNT")
                        .font(.system(size: 26, weight: .bold, design: .monospaced))
                        .tracking(5)
                    Spacer()
                    Text("FIELD NOTES / \(trail.numberLabel)")
                        .font(.system(size: 20, weight: .bold, design: .monospaced))
                        .tracking(3)
                        .opacity(0.72)
                }
                .foregroundStyle(Palette.paperLight)

                Text(trail.title)
                    .font(.system(size: 118, weight: .medium, design: .serif))
                    .foregroundStyle(Palette.paperLight)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.top, 6)

                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(completedCount) of \(trail.stopCount) postcards found")
                        .font(.system(size: 31, weight: .semibold))
                        .foregroundStyle(Palette.gold)
                    Text("·")
                        .foregroundStyle(Palette.paperLight.opacity(0.45))
                    Text(dateText)
                        .font(.system(size: 28, weight: .medium))
                        .foregroundStyle(Palette.paperLight.opacity(0.76))
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(trail.stops) { stop in
                        ZStack {
                            if let image = photos[stop.id] {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                Palette.paperDeep.opacity(0.18)
                                Text(stop.numberLabel)
                                    .font(.system(size: 53, weight: .semibold, design: .serif))
                                    .foregroundStyle(Palette.paperLight.opacity(0.37))
                            }
                        }
                        .frame(width: 218, height: 218)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(Palette.paperLight.opacity(0.18), lineWidth: 1)
                        )
                    }
                }
                .padding(.top, 8)

                Spacer(minLength: 0)

                HStack(alignment: .bottom) {
                    Text("One afternoon.\n\(trail.stopCount) postcards.")
                        .font(.system(size: 52, weight: .medium, design: .serif))
                        .foregroundStyle(Palette.paperLight)
                        .lineSpacing(-2)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 5) {
                        Text("\(String(format: "%.1f", trail.distanceKm)) KM")
                        Text(trail.durationText.uppercased())
                    }
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .tracking(2)
                    .foregroundStyle(Palette.gold)
                }
            }
            .padding(54)
        }
        .frame(width: 1080, height: 1350)
        .overlay(
            Rectangle()
                .strokeBorder(Palette.paperLight.opacity(0.26), lineWidth: 2)
                .padding(22)
        )
        .environment(\.colorScheme, .light)
    }
}
