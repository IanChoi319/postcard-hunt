import SwiftUI

struct StampMark: View {
    let number: Int
    var topLabel: String = "SHAM SHUI PO"
    var tint: Color = Palette.ink

    var body: some View {
        VStack(spacing: 2) {
            Text(topLabel)
                .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                .tracking(0.4)
            Text(String(format: "%02d", number))
                .font(.system(size: 29, weight: .semibold, design: .serif))
                .lineLimit(1)
            Text("POSTCARD")
                .font(.system(size: 6.5, weight: .bold, design: .monospaced))
                .tracking(0.7)
        }
        .foregroundStyle(tint)
        .frame(width: 66, height: 79)
        .background(
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(Palette.paperLight)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .strokeBorder(tint.opacity(0.62), style: StrokeStyle(lineWidth: 1.4, dash: [3.5, 3]))
        )
        .rotationEffect(.degrees(3))
        .accessibilityLabel("Postcard \(number) stamp")
    }
}
