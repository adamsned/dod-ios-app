import SwiftUI
import Testing

@testable import DODDesignSystem

@Suite("DODColor catalog") struct ColorsTests {

    /// Smoke test: ensure every semantic token resolves to a non-default color.
    /// `Color(_:bundle:)` returns a placeholder pink if an asset is missing,
    /// so we round-trip through `Color.description` to spot that.
    @Test func semanticColorsResolve() {
        let semantic: [Color] = [
            DODColor.surface,
            DODColor.surfaceElevated,
            DODColor.surfaceWarm,
            DODColor.surfaceDivider,
            DODColor.label,
            DODColor.labelSecondary,
            DODColor.labelOnAccent,
            DODColor.accent,
            DODColor.accentText,
        ]
        for color in semantic {
            #expect(!color.description.contains("placeholder"))
        }
    }

    @Test func brandColorsResolve() {
        let brand: [Color] = [
            DODColor.castIronBrown,
            DODColor.burntOrange,
            DODColor.warmGold,
            DODColor.cream,
            DODColor.charcoal,
            DODColor.darkEarth,
        ]
        for color in brand {
            #expect(!color.description.contains("placeholder"))
        }
    }
}

/// DUT-3265: caption text in `accentText` must pass WCAG AA on the light surface. Reads the
/// catalog JSON, so it also runs under `swift test` on macOS.
@Suite("accentText contrast") struct AccentTextContrastTests {

    private struct Catalog: Decodable {
        struct Entry: Decodable {
            struct Value: Decodable { let components: [String: String] }
            let color: Value
        }
        let colors: [Entry]
    }

    /// WCAG relative luminance of a colorset's light (first) value.
    private func luminance(_ name: String) throws -> Double {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/DODDesignSystem/Resources/Colors.xcassets/\(name).colorset/Contents.json")
        let components = try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: url)).colors[0].color.components
        let linear = try ["red", "green", "blue"].map { key in
            let hex = try #require(components[key]).dropFirst(2)
            let value = Double(try #require(Int(hex, radix: 16))) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }

    @Test func meetsAAOnLightSurface() throws {
        let ratio = (try luminance("Surface") + 0.05) / (try luminance("AccentText") + 0.05)
        #expect(ratio >= 4.5)
    }
}

// MARK: - v2 "Seasoned Cast Iron" OLED surface resolution

#if canImport(UIKit)
import UIKit

/// Verifies the four background/surface tokens swap to their true-OLED hexes
/// ONLY when `DODColor.isOLEDDark` is set AND the trait is dark, and otherwise
/// resolve to the asset-catalog value. `.serialized` + the `deinit` reset keep
/// the mutated process-global from leaking into the parallel snapshot/color
/// suites (a leaked `true` would render every dark snapshot black).
@Suite("DODColor OLED surfaces (v2)", .serialized) final class DODColorOLEDTests {

    private let dark = UITraitCollection(userInterfaceStyle: .dark)
    private let light = UITraitCollection(userInterfaceStyle: .light)

    init() { DODColor.isOLEDDark = false }
    // tearDown equivalent — never let the global leak past a test.
    deinit { DODColor.isOLEDDark = false }

    /// Resolve a SwiftUI `Color` to concrete 8-bit `[R, G, B]` under a trait.
    private func rgb(_ color: Color, _ traits: UITraitCollection) -> [Int] {
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        UIColor(color).resolvedColor(with: traits)
            .getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return [red, green, blue].map { Int(($0 * 255).rounded()) }
    }

    @Test func oledFlagSwapsSurfacesInDarkTrait() {
        DODColor.isOLEDDark = true
        #expect(rgb(DODColor.surface, dark) == [0x00, 0x00, 0x00])
        #expect(rgb(DODColor.surfaceElevated, dark) == [0x1C, 0x1C, 0x1E])
        #expect(rgb(DODColor.surfaceWarm, dark) == [0x1C, 0x1C, 0x1E])
        #expect(rgb(DODColor.surfaceDivider, dark) == [0x38, 0x38, 0x3A])
    }

    @Test func oledFlagLeavesLightTraitOnAssetValue() {
        DODColor.isOLEDDark = true
        // Light surface is the asset's warm cream `#F2F1EC` — the OLED swap is
        // dark-only. (This asserted `#FFFFFF` when it shipped, which never held:
        // the DOD light background has always been the cream, not white. The
        // suite could not compile, so the wrong expectation went unnoticed.)
        #expect(rgb(DODColor.surface, light) == [0xF2, 0xF1, 0xEC])
    }

    @Test func flagOffKeepsAssetDarkValue() {
        DODColor.isOLEDDark = false
        // Cocoa dark Surface is the warm-brown `#1B140E`, NOT black.
        #expect(rgb(DODColor.surface, dark) == [0x1B, 0x14, 0x0E])
        #expect(rgb(DODColor.surface, dark) != [0x00, 0x00, 0x00])
    }

    /// DUT-1340 — the popup surface (Snackbar / OfflineBanner background) swaps
    /// the brand cast-iron brown for the elevated OLED gray in Seasoned Cast
    /// Iron dark, so a warm brown popup no longer stands out against the
    /// near-black theme.
    @Test func popupSurfaceGoesOLEDGrayInSeasonedCastIronDark() {
        DODColor.isOLEDDark = true
        #expect(rgb(DODColor.popupSurface, dark) == [0x1C, 0x1C, 0x1E])
    }

    /// DUT-1340 — outside Seasoned Cast Iron the popup surface is byte-identical
    /// to the raw `castIronBrown`, so Cocoa / light (and the L4 snapshots that
    /// render them) are untouched.
    @Test func popupSurfaceStaysBrandBrownWhenNotOLED() {
        DODColor.isOLEDDark = false
        #expect(rgb(DODColor.popupSurface, dark) == rgb(DODColor.castIronBrown, dark))
        #expect(rgb(DODColor.popupSurface, light) == rgb(DODColor.castIronBrown, light))
        #expect(rgb(DODColor.popupSurface, dark) != [0x1C, 0x1C, 0x1E])
    }
}
#endif
