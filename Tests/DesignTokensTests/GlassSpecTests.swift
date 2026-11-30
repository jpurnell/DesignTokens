import Foundation
import Testing
@testable import DesignTokens

/// Expected numbers are the Phase 0 fits written in `project/docs/technical/SkinMeasurements.md` (light regular glass: tint #E2E2E2 at 0.52;
/// light clear: #DADADA at 0.33; dark clear: #575757 at 0.29; a blur of about 9 pt), not the theme's own output.
@Suite("GlassSpec: a glass role resolved to numbers for one appearance")
struct GlassSpecTests {
    /// Colour alpha is stored in eighths of a byte, so a fitted 0.52 reads back within half of 1/255.
    private static let quantum = 0.5 / 255 + 1e-9

    private func spec(_ role: SurfaceRole, dark: Bool = false, theme: Theme = .liquidGlass) throws -> GlassSpec {
        try #require(GlassSpec(theme: theme, role: role, dark: dark), "no glass for \(role.rawValue)")
    }

    @Test("light regular glass is the #E2E2E2 tint at 0.52 over a 9 pt blur lifted by 1.8")
    func lightRegular() throws {
        let panel = try spec(.panel)
        #expect(panel.red == 0xE2 && panel.green == 0xE2 && panel.blue == 0xE2)
        #expect(abs(panel.tintAlpha - 0.52) <= Self.quantum)
        #expect(abs(panel.blur - 9) < 1e-9)
        #expect(abs(panel.saturation - 1.8) < 1e-9)
    }

    @Test("clear glass (a field) is the lighter #DADADA at 0.33 in light and #575757 at 0.29 in dark")
    func clear() throws {
        let light = try spec(.field)
        #expect(light.red == 0xDA && abs(light.tintAlpha - 0.33) <= Self.quantum)
        let dark = try spec(.field, dark: true)
        #expect(dark.red == 0x57 && abs(dark.tintAlpha - 0.29) <= Self.quantum)
    }

    @Test("dark differs from light for the same role")
    func appearances() throws {
        #expect(try spec(.panel, dark: true) != spec(.panel))
    }

    @Test("a button is a capsule, a panel a 20 pt rounded rectangle")
    func shapes() throws {
        #expect(try spec(.button).radius == .capsule)
        #expect(try spec(.panel).radius == .uniform(20))
    }

    @Test("the edge line is a translucent black, stronger in dark than in light")
    func edge() throws {
        let light = try spec(.panel).edgeAlpha
        let dark = try spec(.panel, dark: true).edgeAlpha
        #expect(abs(light - 0.25) <= Self.quantum && abs(dark - 0.35) <= Self.quantum)
    }

    @Test("a theme with no blur, or a role without a recipe, has no glass spec")
    func noGlass() {
        #expect(GlassSpec(theme: .swiss, role: .panel, dark: false) == nil)
        #expect(GlassSpec(theme: .water, role: .panel, dark: false) == nil)
        #expect(GlassSpec(theme: .liquidGlass, role: .dockTile, dark: false) == nil)
    }

    @Test("the solid fallback is the theme's own colour for the appearance")
    func solid() throws {
        let light = try spec(.panel)
        let dark = try spec(.panel, dark: true)
        #expect(light.solid != dark.solid)
        #expect(light.solid.alpha > 0.99)
    }
}

@Suite("GalleryBackdrop: the greys the web gallery and the app share")
struct GalleryBackdropTests {
    @Test("nine greys from black to white, in steps of 32 and the last of 31, as the page draws them")
    func greys() {
        #expect(GalleryBackdrop.greys == [0, 32, 64, 96, 128, 160, 192, 224, 255])
    }

    @Test("the page's nine grey backdrops are exactly these")
    func matchesPage() throws {
        let files = try GalleryEmitter.emit()
        let text = files.map(\.contents).joined(separator: "\n").lowercased()
        for grey in GalleryBackdrop.greys {
            let digits = String(grey, radix: 16)
            let pair = digits.count == 1 ? "0" + digits : digits
            let hex = "#" + pair + pair + pair
            #expect(text.contains("background: \(hex);"), Comment(rawValue: hex))
        }
    }
}
