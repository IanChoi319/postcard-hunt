import SwiftUI

/// A collectible stamp token: teal check when collected, orange outline for
/// the next stop, dashed for upcoming stops.
struct StampToken: View {
    enum State {
        case done
        case next
        case upcoming
    }

    let number: Int
    let state: State
    let palette: ThemePalette

    private var label: String { String(format: "%02d", number) }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(fill)
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(stroke, style: strokeStyle)
            content
        }
        .frame(width: 23, height: 26)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        switch state {
        case .done:
            Image(systemName: "checkmark")
                .font(.system(size: 9, weight: .heavy))
                .foregroundStyle(palette.cardColor)
        case .next:
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.accentDeepColor)
        case .upcoming:
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(palette.cardInkSoftColor)
        }
    }

    private var fill: Color {
        switch state {
        case .done: return palette.tealColor
        case .next: return Color.white.opacity(0.65)
        case .upcoming: return palette.cardColor.opacity(0.55)
        }
    }

    private var stroke: Color {
        switch state {
        case .done: return palette.tealColor
        case .next: return palette.accentColor
        case .upcoming: return palette.cardInkSoftColor.opacity(0.45)
        }
    }

    private var strokeStyle: StrokeStyle {
        switch state {
        case .done: return StrokeStyle(lineWidth: 1.4)
        case .next: return StrokeStyle(lineWidth: 1.5)
        case .upcoming: return StrokeStyle(lineWidth: 1.4, dash: [3, 2.5])
        }
    }
}

/// Small stamp pip used on trail picker cards.
struct MiniStampPip: View {
    let done: Bool
    let palette: ThemePalette

    var body: some View {
        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
            .fill(done ? palette.tealColor : Color.clear)
            .frame(width: 11, height: 13)
            .overlay(
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .strokeBorder(
                        done ? palette.tealColor : palette.cardInkSoftColor.opacity(0.5),
                        style: StrokeStyle(lineWidth: 1, dash: done ? [] : [2, 2])
                    )
            )
            .accessibilityHidden(true)
    }
}
