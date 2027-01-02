import SwiftUI
import UIKit

/// Fixed page backdrop for a country theme: gradient plus the theme's seamless
/// pattern tile repeated behind the scrolling content.
struct HomeThemeBase: View {
    let theme: CountryTheme
    @EnvironmentObject private var content: ContentStore
    @State private var pattern: UIImage?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [theme.palette.backgroundTopColor, theme.palette.backgroundBottomColor],
                startPoint: .top,
                endPoint: .bottom
            )
            if let pattern {
                TiledPatternView(image: pattern)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .task(id: "\(theme.patternImage)|\(content.imageVersion)") {
            pattern = content.cachedThemeImage(filename: theme.patternImage)
            let loaded = await content.loadThemeImage(filename: theme.patternImage)
            guard !Task.isCancelled else { return }
            if let loaded { pattern = loaded }
        }
    }
}

/// Top illustration for a country theme (sky, skyline, harbour). Pinned to the
/// top of Home behind the scroll content, so it stays put while cards scroll
/// over it; the scrolling title and current-hunt card sit on top.
struct HomeThemeScene: View {
    let theme: CountryTheme
    @EnvironmentObject private var content: ContentStore
    @State private var scene: UIImage?

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .top) {
                if let scene {
                    Image(uiImage: scene)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geometry.size.width, height: 300, alignment: .top)
                        .clipped()
                }
            }
            .frame(width: geometry.size.width, height: 300, alignment: .top)
        }
        .frame(height: 300)
        .frame(maxWidth: .infinity)
        .allowsHitTesting(false)
        .task(id: "\(theme.sceneImage)|\(content.imageVersion)") {
            scene = content.cachedThemeImage(filename: theme.sceneImage)
            let loaded = await content.loadThemeImage(filename: theme.sceneImage)
            guard !Task.isCancelled else { return }
            if let loaded { scene = loaded }
        }
    }
}

/// Draws a seamless tile repeatedly across its proposed size. Theme art itself
/// carries the subtle opacity, so each country controls how quiet it is.
struct TiledPatternView: View {
    let image: UIImage
    var tileSize: CGFloat = 160

    var body: some View {
        Canvas { context, size in
            let tile = Image(uiImage: image)
            var y: CGFloat = 0
            while y < size.height {
                var x: CGFloat = 0
                while x < size.width {
                    context.draw(tile, in: CGRect(x: x, y: y, width: tileSize, height: tileSize))
                    x += tileSize
                }
                y += tileSize
            }
        }
        .allowsHitTesting(false)
    }
}
