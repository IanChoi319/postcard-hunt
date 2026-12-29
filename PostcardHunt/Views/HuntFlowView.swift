import SwiftUI
import UIKit
import CoreLocation

struct HuntFlowView: View {
    @EnvironmentObject private var store: TrailStore
    @EnvironmentObject private var location: LocationManager
    @EnvironmentObject private var content: ContentStore
    @Environment(\.dismiss) private var dismiss

    let trail: Trail
    @State private var index: Int
    @State private var draftImage: UIImage?
    @State private var showPhotoOptions = false
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var showStampCollected = false
    @State private var showRecap = false

    init(trail: Trail, startIndex: Int) {
        self.trail = trail
        let bounded = min(max(startIndex, 0), max(trail.stops.count - 1, 0))
        _index = State(initialValue: bounded)
    }

    private var stop: TrailStop {
        trail.stops[min(index, trail.stops.count - 1)]
    }

    #if DEBUG
    /// Simulator/testing convenience only. Not compiled into Release builds,
    /// so App Store users and reviewers use the camera or their photo library.
    private func loadSamplePhoto() {
        Task {
            if let image = await content.loadImage(named: stop.imageName) {
                draftImage = image
            }
        }
    }
    #endif

    private var isCompleted: Bool {
        store.isCompleted(stop)
    }

    private var isLastStop: Bool {
        index == trail.stops.count - 1
    }

    private var displayImage: UIImage? {
        draftImage ?? store.photo(for: stop)
    }

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    private var nextUncompletedIndex: Int? {
        let remaining = trail.stops.indices.filter { !store.isCompleted(trail.stops[$0]) }
        return remaining.first(where: { $0 > index }) ?? remaining.first
    }

    private var primaryTitle: String {
        if !isCompleted {
            return displayImage == nil ? "Add a photo" : "Claim this postcard"
        }
        if let next = nextUncompletedIndex {
            return "Next postcard · stop \(next + 1)"
        }
        return "See your postcards"
    }

    private var primaryIcon: String {
        if !isCompleted {
            return displayImage == nil ? "camera.fill" : "seal.fill"
        }
        return nextUncompletedIndex == nil ? "square.grid.2x2.fill" : "arrow.right"
    }

    var body: some View {
        ZStack {
            PaperBackground()

            VStack(spacing: 0) {
                topBar
                progressStrip
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        heading
                        referenceCard
                        clueBlock
                        promptCard
                        locationLine
                        captureArea
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .padding(.bottom, 24)
                }
            }

            if showStampCollected {
                StampCollectedOverlay(stop: stop, isLast: isLastStop, stampLabel: trail.stampLabel, trailTitle: trail.title, onContinue: advance)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(2)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.86), value: showStampCollected)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomBar
        }
        .confirmationDialog("Add your postcard", isPresented: $showPhotoOptions, titleVisibility: .visible) {
            if cameraAvailable {
                Button("Take a photo") { showCamera = true }
            }
            Button("Choose from library") { showLibrary = true }
            #if DEBUG
            Button("Use sample photo") { loadSamplePhoto() }
            #endif
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Find the view, then capture your own version of the postcard.")
        }
        .fullScreenCover(isPresented: $showCamera) {
            ImagePicker(
                sourceType: .camera,
                ghostImage: content.cachedImage(named: stop.imageName),
                onImage: { image in
                    draftImage = image
                    showCamera = false
                },
                onCancel: { showCamera = false }
            )
            .ignoresSafeArea()
        }
        .fullScreenCover(isPresented: $showLibrary) {
            ImagePicker(
                sourceType: .photoLibrary,
                onImage: { image in
                    draftImage = image
                    showLibrary = false
                },
                onCancel: { showLibrary = false }
            )
        }
        .fullScreenCover(isPresented: $showRecap, onDismiss: { dismiss() }) {
            RecapView(trail: trail)
        }
        .onAppear {
            location.requestPermissionAndStart()
            if draftImage == nil {
                draftImage = store.photo(for: stop)
            }
        }
        .onChange(of: index) { _, newIndex in
            draftImage = store.photo(for: trail.stops[newIndex])
        }
    }

    // MARK: - Top bar

    private var topBar: some View {
        HStack(spacing: 12) {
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
            .accessibilityLabel("Close the hunt")

            Spacer()

            VStack(spacing: 3) {
                Kicker(text: "STOP \(stop.numberLabel) / \(String(format: "%02d", trail.stopCount))")
                Text(stop.kicker.uppercased())
                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                    .tracking(1.0)
                    .foregroundStyle(Palette.inkSoft)
            }

            Spacer()

            Menu {
                Button {
                    showPhotoOptions = true
                } label: {
                    Label("Add or change photo", systemImage: "camera")
                }
                #if DEBUG
                Button {
                    loadSamplePhoto()
                } label: {
                    Label("Use sample photo", systemImage: "photo")
                }
                #endif
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Palette.ink)
                    .frame(width: 38, height: 38)
                    .background(Circle().fill(Palette.paperLight.opacity(0.72)))
                    .overlay(Circle().strokeBorder(Palette.line, lineWidth: 1))
            }
            .accessibilityLabel("More photo options")
            .accessibilityIdentifier("hunt.more")
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var progressStrip: some View {
        HStack(spacing: 4) {
            ForEach(trail.stops.indices, id: \.self) { index in
                Capsule()
                    .fill(stripColor(for: index))
                    .frame(height: 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 10)
        .accessibilityHidden(true)
    }

    private func stripColor(for itemIndex: Int) -> Color {
        if itemIndex == index { return Palette.orange }
        if store.completedIDs.contains(trail.stops[itemIndex].id) { return Palette.teal }
        return Palette.line.opacity(0.72)
    }

    // MARK: - Content

    private var heading: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(stop.name)
                    .font(.system(size: 35, weight: .medium, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(stop.chineseName)
                    .font(.system(size: 13, weight: .medium))
                    .tracking(2.6)
                    .foregroundStyle(Palette.inkSoft)
            }
            Spacer(minLength: 0)
            StampMark(number: stop.number, topLabel: trail.stampLabel)
                .accessibilityHidden(true)
        }
    }

    private var referenceCard: some View {
        ZStack(alignment: .topLeading) {
            FillPhoto(stop.imageName)
                .frame(height: 214)

            LinearGradient(
                colors: [.black.opacity(0.35), .clear, .black.opacity(0.28)],
                startPoint: .top,
                endPoint: .bottom
            )

            HStack {
                Chip(text: "REFERENCE POSTCARD")
                Spacer()
                Text(stop.numberLabel)
                    .font(PostcardFont.number)
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(12)

            VStack {
                Spacer()
                HStack {
                    Text("Match this view.")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                    Spacer()
                }
                .padding(12)
            }
        }
        .frame(height: 214)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(.white.opacity(0.35), lineWidth: 1)
        )
    }

    private var clueBlock: some View {
        VStack(alignment: .leading, spacing: 7) {
            Kicker(text: "THE CLUE")
            Text(stop.clue)
                .font(.system(size: 20, weight: .regular, design: .serif))
                .foregroundStyle(Palette.ink)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Text(stop.why)
                .font(.system(size: 14.5, weight: .regular))
                .foregroundStyle(Palette.inkSoft)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var promptCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "camera.viewfinder")
                .font(.system(size: 23, weight: .medium))
                .foregroundStyle(Palette.orange)
            VStack(alignment: .leading, spacing: 4) {
                Kicker(text: "YOUR SHOT")
                Text(stop.prompt)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Palette.ink)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.orange.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Palette.orange.opacity(0.30), lineWidth: 1)
        )
    }

    private var locationLine: some View {
        HStack(spacing: 9) {
            Image(systemName: "location.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Palette.orange)
            Text(locationText)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(Palette.inkSoft)
            Spacer(minLength: 4)
            Link(destination: stop.directionsURL) {
                HStack(spacing: 4) {
                    Text("Map")
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .bold))
                }
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Palette.orange)
            }
            .accessibilityLabel("Open directions for \(stop.name)")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.paperLight.opacity(0.58))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Palette.line.opacity(0.8), lineWidth: 1)
        )
    }

    private var locationText: String {
        if let distance = location.distance(to: stop) {
            return distance < 180 ? "You're here — look up." : "You're \(formattedDistance(distance)) away."
        }
        switch location.authorizationStatus {
        case .denied, .restricted:
            return "Location off — use the map to find it."
        case .notDetermined:
            return "Location off — turn it on for live distance."
        default:
            return "Finding your location…"
        }
    }

    @ViewBuilder
    private var captureArea: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                Kicker(text: isCompleted ? "STAMPED POSTCARD" : "YOUR POSTCARD")
                Spacer()
                if displayImage != nil {
                    Button("Change") {
                        showPhotoOptions = true
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.orange)
                }
            }

            if let image = displayImage {
                ZStack(alignment: .topTrailing) {
                    FillPhoto(uiImage: image)
                        .frame(height: 250)

                    HStack(spacing: 5) {
                        Image(systemName: isCompleted ? "checkmark.seal.fill" : "camera.fill")
                        Text(isCompleted ? "STAMPED" : "YOUR SHOT")
                    }
                    .font(PostcardFont.kicker)
                    .tracking(1.1)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Palette.ink.opacity(0.70)))
                    .padding(10)
                }
                .frame(height: 250)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(.white.opacity(0.35), lineWidth: 1)
                )
            } else {
                Button {
                    showPhotoOptions = true
                } label: {
                    VStack(spacing: 8) {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 25, weight: .medium))
                            .foregroundStyle(Palette.orange)
                        Text("Take your postcard")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Palette.ink)
                        Text("Take a photo or choose one from your library.")
                            .font(.system(size: 12))
                            .foregroundStyle(Palette.inkSoft)
                        Text("Photos stay on this device.")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Palette.inkSoft.opacity(0.75))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 170)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(Palette.paperLight.opacity(0.55))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(
                                Palette.inkSoft.opacity(0.38),
                                style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])
                            )
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var bottomBar: some View {
        VStack(spacing: 0) {
            Hairline()
            VStack(spacing: 8) {
                if !isCompleted, displayImage != nil {
                    Text("Photo ready — claim your stamp.")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.inkSoft)
                }
                Button {
                    primaryAction()
                } label: {
                    HStack(spacing: 8) {
                        Text(primaryTitle)
                        Spacer()
                        Image(systemName: primaryIcon)
                    }
                }
                .buttonStyle(PrimaryButtonStyle(fill: isCompleted ? Palette.teal : Palette.ink))
                .accessibilityIdentifier("hunt.primary")
            }
            .padding(.horizontal, 20)
            .padding(.top, 9)
            .padding(.bottom, 10)
        }
        .background(Palette.paper)
    }

    // MARK: - Actions

    private func primaryAction() {
        if isCompleted {
            advance()
        } else if displayImage == nil {
            showPhotoOptions = true
        } else {
            claim()
        }
    }

    private func claim() {
        guard let image = displayImage else { return }
        if store.complete(stop, with: image) {
            draftImage = image
            withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                showStampCollected = true
            }
        }
    }

    private func advance() {
        showStampCollected = false
        let remaining = trail.stops.indices.filter { !store.isCompleted(trail.stops[$0]) }
        let next = remaining.first(where: { $0 > index }) ?? remaining.first
        if let next {
            withAnimation(.easeInOut(duration: 0.22)) {
                index = next
            }
        } else {
            showRecap = true
        }
    }
}

// MARK: - Stamp celebration

struct StampCollectedOverlay: View {
    let stop: TrailStop
    let isLast: Bool
    let stampLabel: String
    let trailTitle: String
    let onContinue: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.44)
                .ignoresSafeArea()

            VStack(spacing: 13) {
                Text("STAMP COLLECTED")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .tracking(2.4)
                    .foregroundStyle(Palette.orange)

                ZStack {
                    Circle()
                        .fill(Palette.mint)
                        .frame(width: 124, height: 124)
                    StampMark(number: stop.number, topLabel: stampLabel, tint: Palette.ink)
                        .scaleEffect(1.25)
                        .rotationEffect(.degrees(-4))
                }
                .padding(.bottom, 2)

                Text("Postcard \(stop.numberLabel)")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .tracking(1.4)
                    .foregroundStyle(Palette.inkSoft)

                Text(stop.name)
                    .font(.system(size: 30, weight: .medium, design: .serif))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)

                Text(isLast ? "That was the last postcard. The city is yours." : "One more corner of \(trailTitle) to find.")
                    .font(.system(size: 14))
                    .foregroundStyle(Palette.inkSoft)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)

                Button(action: onContinue) {
                    HStack(spacing: 8) {
                        Text(isLast ? "See your postcards" : "Next postcard")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .accessibilityIdentifier("stamp.continue")
                .padding(.top, 5)
            }
            .padding(24)
            .frame(maxWidth: 330)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Palette.paper)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(.white.opacity(0.8), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.24), radius: 26, x: 0, y: 14)
            .padding(24)
        }
    }
}
