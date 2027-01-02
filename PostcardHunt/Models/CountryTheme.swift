import SwiftUI
import UIKit

/// Colours for a country's Home theme. Values are `#RRGGBB` strings in the
/// content manifest so themes can be added or adjusted without an app build.
struct ThemePalette: Codable, Hashable {
    let backgroundTop: String
    let backgroundBottom: String
    let ink: String
    let inkSoft: String
    let card: String
    let cardInk: String
    let cardInkSoft: String
    let accent: String
    let accentDeep: String
    let gold: String
    let teal: String
    let mint: String
    let line: String
    let collection: String
    let collectionInk: String

    var allHexValues: [String] {
        [backgroundTop, backgroundBottom, ink, inkSoft, card, cardInk, cardInkSoft,
         accent, accentDeep, gold, teal, mint, line, collection, collectionInk]
    }

    var backgroundTopColor: Color { Color(hexString: backgroundTop, fallback: 0xF6CCA2) }
    var backgroundBottomColor: Color { Color(hexString: backgroundBottom, fallback: 0xF4EAD8) }
    var inkColor: Color { Color(hexString: ink, fallback: 0x153D35) }
    var inkSoftColor: Color { Color(hexString: inkSoft, fallback: 0x51675E) }
    var cardColor: Color { Color(hexString: card, fallback: 0xFFFCF4) }
    var cardInkColor: Color { Color(hexString: cardInk, fallback: 0x153D35) }
    var cardInkSoftColor: Color { Color(hexString: cardInkSoft, fallback: 0x51675E) }
    var accentColor: Color { Color(hexString: accent, fallback: 0xE45B39) }
    var accentDeepColor: Color { Color(hexString: accentDeep, fallback: 0xBF4528) }
    var goldColor: Color { Color(hexString: gold, fallback: 0xD5AC56) }
    var tealColor: Color { Color(hexString: teal, fallback: 0x1F7767) }
    var mintColor: Color { Color(hexString: mint, fallback: 0xDCEAE2) }
    var lineColor: Color { Color(hexString: line, fallback: 0xD8CDB7) }
    var collectionColor: Color { Color(hexString: collection, fallback: 0x153D35) }
    var collectionInkColor: Color { Color(hexString: collectionInk, fallback: 0xFFF9ED) }
}

extension Color {
    /// Parses `#RRGGBB` / `RRGGBB` (or shorthand RGB) content colours.
    init(hexString: String, fallback: Int) {
        var raw = hexString.trimmingCharacters(in: .whitespacesAndNewlines)
        if raw.hasPrefix("#") { raw.removeFirst() }
        if raw.count == 3 {
            raw = raw.map { "\($0)\($0)" }.joined()
        }
        let value = UInt32(raw, radix: 16).map { Int($0) } ?? fallback
        self.init(hex: value)
    }
}

/// A country's Home look: palette, background artwork, copy and rank names.
struct CountryTheme: Identifiable, Hashable, Codable {
    let code: String
    let name: String
    let tagline: String
    let sceneImage: String
    let patternImage: String
    let palette: ThemePalette
    let ranks: [String]

    var id: String { code }

    /// The app needs exactly six tiers; malformed counts fall back to built-in names.
    var resolvedRanks: [String] {
        ranks.count == 6 ? ranks : Self.fallbackRanks
    }

    var sceneFallbackAsset: String { Self.assetName(from: sceneImage) }
    var patternFallbackAsset: String { Self.assetName(from: patternImage) }

    static func assetName(from filename: String) -> String {
        (filename as NSString).deletingPathExtension
    }

    static let fallbackRanks = [
        "Curious Wanderer",
        "Postcard Hunter",
        "Neighbourhood Explorer",
        "Trail Collector",
        "City Explorer",
        "Hong Kong Chronicler"
    ]

    static func rankIndex(forCollected collected: Int, total: Int) -> Int {
        guard total > 0, collected > 0 else { return 0 }
        if collected >= total { return 5 }
        let fraction = Double(collected) / Double(total)
        if fraction < 0.25 { return 1 }
        if fraction < 0.50 { return 2 }
        if fraction < 0.75 { return 3 }
        return 4
    }

    func rankTitle(forCollected collected: Int, total: Int) -> String {
        let tiers = resolvedRanks
        return tiers[min(Self.rankIndex(forCollected: collected, total: total), tiers.count - 1)]
    }

    /// Built-in Hong Kong theme. Used for offline launch, as the fallback for
    /// older cached manifests that predate country theming, and when a remote
    /// manifest has no themes.
    static let hongKong = CountryTheme(
        code: "HK",
        name: "Hong Kong",
        tagline: "Field notes from Hong Kong",
        sceneImage: "theme-hk-scene.png",
        patternImage: "theme-hk-pattern.png",
        palette: ThemePalette(
            backgroundTop: "#F6CCA2",
            backgroundBottom: "#F4EAD8",
            ink: "#153D35",
            inkSoft: "#51675E",
            card: "#FFFCF4",
            cardInk: "#153D35",
            cardInkSoft: "#51675E",
            accent: "#E45B39",
            accentDeep: "#BF4528",
            gold: "#D5AC56",
            teal: "#1F7767",
            mint: "#DCEAE2",
            line: "#D8CDB7",
            collection: "#153D35",
            collectionInk: "#FFF9ED"
        ),
        ranks: fallbackRanks
    )
}
