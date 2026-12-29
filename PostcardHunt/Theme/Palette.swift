import SwiftUI

enum Palette {
    static let paper = Color(hex: 0xF4EAD8)
    static let paperLight = Color(hex: 0xFBF6EB)
    static let paperDeep = Color(hex: 0xEADFC9)
    static let ink = Color(hex: 0x153D35)
    static let inkSoft = Color(hex: 0x51675E)
    static let orange = Color(hex: 0xE45B39)
    static let orangeDeep = Color(hex: 0xBF4528)
    static let gold = Color(hex: 0xD5AC56)
    static let mint = Color(hex: 0xDCEAE2)
    static let teal = Color(hex: 0x1F7767)
    static let card = Color(hex: 0xFFFCF4)
    static let line = Color(hex: 0xD8CDB7)
}

extension Color {
    init(hex: Int, alpha: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}

enum PostcardFont {
    static let hero = Font.system(size: 44, weight: .regular, design: .serif)
    static let display = Font.system(size: 34, weight: .medium, design: .serif)
    static let title = Font.system(size: 28, weight: .medium, design: .serif)
    static let cardTitle = Font.system(size: 22, weight: .semibold, design: .serif)
    static let body = Font.system(size: 15, weight: .regular)
    static let bodyStrong = Font.system(size: 15, weight: .semibold)
    static let small = Font.system(size: 13, weight: .regular)
    static let smallStrong = Font.system(size: 13, weight: .semibold)
    static let caption = Font.system(size: 11, weight: .medium)
    static let kicker = Font.system(size: 10.5, weight: .bold, design: .monospaced)
    static let number = Font.system(size: 12, weight: .bold, design: .monospaced)
}

struct PaperBackground: View {
    var body: some View {
        ZStack {
            Palette.paper
            LinearGradient(
                colors: [Color.white.opacity(0.28), Palette.paperDeep.opacity(0.35)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Canvas { context, size in
                // A deterministic sprinkle of paper flecks.
                for index in 0..<56 {
                    let x = CGFloat((index * 73 + 19) % 100) / 100
                    let y = CGFloat((index * 37 + 11) % 100) / 100
                    let diameter = CGFloat((index % 4) + 1)
                    let rect = CGRect(
                        x: x * size.width,
                        y: y * size.height,
                        width: diameter,
                        height: diameter
                    )
                    context.fill(Path(ellipseIn: rect), with: .color(Palette.ink.opacity(0.035)))
                }
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }
}

struct Kicker: View {
    let text: String
    var color: Color = Palette.orange

    var body: some View {
        Text(text.uppercased())
            .font(PostcardFont.kicker)
            .tracking(1.6)
            .foregroundStyle(color)
    }
}

struct Hairline: View {
    var color: Color = Palette.line

    var body: some View {
        Rectangle()
            .fill(color)
            .frame(height: 1)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    var fill: Color = Palette.ink
    var foreground: Color = Palette.paperLight

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 18)
            .padding(.vertical, 15)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(fill.opacity(configuration.isPressed ? 0.82 : 1))
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct Chip: View {
    let text: String
    var backgroundColor: Color = Palette.paperLight.opacity(0.18)
    var foregroundColor: Color = Palette.paperLight

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .tracking(0.9)
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(backgroundColor))
    }
}
