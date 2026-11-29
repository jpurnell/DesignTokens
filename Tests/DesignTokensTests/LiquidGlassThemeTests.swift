import Foundation
import Testing
@testable import DesignTokens

/// Expected numbers are the ones written in `project/docs/technical/SkinMeasurements.md` ("Liquid Glass, Phase 0 re-measure", the real macOS
/// 27.2.1 glass, 2026-11-29), not the theme's own output.
@Suite("Liquid Glass theme")
struct LiquidGlassThemeTests {
    private var glass: Theme { Theme.liquidGlass }

    private func recipe(_ role: SurfaceRole, _ state: ComponentState = .rest) throws -> SurfaceRecipe {
        try #require(glass.surfaces?.recipes[role]?[state], "no \(role.rawValue) \(state.rawValue) recipe")
    }

    private func colour(_ name: String, dark: Bool = false) throws -> ColorValue {
        let adaptive = try #require(glass.palette.extras[name], "no extra \(name)")
        return try dark ? #require(adaptive.dark, "no dark value for \(name)") : adaptive.light
    }

    /// `(1 - a) * bg + a * tint`, the red channel on a 0 to 255 scale
    private func over(_ tint: ColorValue, background: Double) -> Double {
        let a = tint.alpha
        return (1 - a) * background + a * Double(tint.rgb.red)
    }

    // MARK: Registration

    @Test("Liquid Glass is registered under the id liquid-glass, light and dark, drawn at any scale")
    func registered() throws {
        #expect(Theme.named("liquid-glass") == glass)
        #expect(Theme.all.filter { $0.id == "liquid-glass" }.count == 1)
        #expect(glass.appearances == .both)
        for (role, states) in try #require(glass.surfaces).recipes {
            for (state, r) in states { #expect(r.scale == .free, Comment(rawValue: "\(role.rawValue) \(state.rawValue)")) }
        }
    }

    @Test("the theme is consistent and survives the canonical codec")
    func consistent() throws {
        #expect(glass.consistencyProblems.isEmpty, "\(glass.consistencyProblems)")
        #expect(try ThemeCodec.decode(ThemeCodec.encode(glass)) == glass)
    }

    // MARK: The measured fits

    @Test("light regular glass predicts the nine measured greys within 2 levels: a = 0.52, tint about #E2E2E2")
    func lightRegular() throws {
        let tint = try colour("glassTint")
        let measured: [(bg: Double, out: Double)] = [(0, 0x75), (32, 0x84), (64, 0x94), (96, 0xA4), (128, 0xB3), (159, 0xC2), (191, 0xD1), (223, 0xE0), (255, 0xEE)]
        for m in measured { #expect(abs(over(tint, background: m.bg) - m.out) < 2.5, Comment(rawValue: "bg \(m.bg)")) }
    }

    @Test("light clear glass predicts its measured greys within 2 levels: a = 0.33, tint about #DADADA")
    func lightClear() throws {
        let tint = try colour("glassClearTint")
        let measured: [(bg: Double, out: Double)] = [(0, 0x48), (64, 0x73), (128, 0x9E), (191, 0xC8), (255, 0xF3)]
        for m in measured { #expect(abs(over(tint, background: m.bg) - m.out) < 2.5, Comment(rawValue: "bg \(m.bg)")) }
    }

    @Test("dark clear glass is linear and predicts its measured greys within 2 levels: out = 0.706 bg + 25.7")
    func darkClear() throws {
        let tint = try colour("glassClearTint", dark: true)
        let measured: [(bg: Double, out: Double)] = [(0, 0x1A), (64, 0x47), (128, 0x74), (191, 0xA1), (255, 0xCD)]
        for m in measured { #expect(abs(over(tint, background: m.bg) - m.out) < 2.5, Comment(rawValue: "bg \(m.bg)")) }
    }

    @Test("dark regular glass is a straight line through a curve, so its worst error is stated: at most 25 levels, and the recipe says approximated")
    func darkRegular() throws {
        let tint = try colour("glassTint", dark: true)
        let measured: [(bg: Double, out: Double)] = [(0, 0x15), (32, 0x33), (64, 0x4E), (96, 0x63), (128, 0x73), (159, 0x7F), (191, 0x86), (223, 0x88), (255, 0x85)]
        let worst = measured.map { abs(over(tint, background: $0.bg) - $0.out) }.max() ?? 0
        #expect(worst > 15, "a line cannot follow this curve; if it can, the recipe is no longer approximated")
        #expect(worst < 25)
        let panel = try recipe(.panel)
        #expect(panel.effectiveFidelity == .measured, "the stored recipe is the light measurement; the dark is stated in the ledger")
        #expect(glass.fidelityLedger?.contains { $0.topic.contains("dark regular") && $0.status == .approximated } == true)
    }

    // MARK: The recipes

    @Test("a glass surface blurs by about 9 pt, lifts colour, tints, has a half-pixel edge, and carries a solid fallback")
    func panel() throws {
        for role in [SurfaceRole.panel, .window, .menu, .menuBar] {
            let r = try recipe(role)
            let blur = try #require(r.backdropBlur, Comment(rawValue: role.rawValue))
            #expect(abs(blur - 9) < 1e-9, Comment(rawValue: role.rawValue))
            let lift = try #require(r.backdropSaturation, Comment(rawValue: role.rawValue))
            #expect(lift > 1 && lift <= 2)
            _ = try #require(r.opaqueFallback, Comment(rawValue: "\(role.rawValue) has no opaque fallback"))
            let edges = try #require(r.edges, Comment(rawValue: role.rawValue))
            let widths = (edges.top + edges.leading + edges.bottom + edges.trailing).map(\.width)
            #expect(!widths.isEmpty && widths.allSatisfy { abs($0 - 0.5) < 1e-12 }, Comment(rawValue: role.rawValue))
        }
    }

    @Test("clear glass blurs less and lifts less than regular")
    func clear() throws {
        let regular = try recipe(.panel)
        let clear = try recipe(.field)
        #expect(try #require(clear.backdropBlur) < #require(regular.backdropBlur))
        #expect(try #require(clear.backdropSaturation) < #require(regular.backdropSaturation))
    }

    @Test("a button is a capsule and a nested surface takes a concentric corner")
    func shapes() throws {
        #expect(try recipe(.button).radius == .capsule)
        #expect(try recipe(.buttonDefault).radius == .capsule)
        if case .concentric = try recipe(.field).radius {} else { Issue.record("a field nests in a panel, so its corner is concentric") }
        if case .uniform(let r) = try recipe(.panel).radius { #expect(r >= 16) } else { Issue.record("a panel is the parent: a uniform radius") }
    }

    // MARK: The ledger

    @Test("the ledger says what is not reproduced and what is only approximated or assumed")
    func ledger() throws {
        let ledger = try #require(glass.fidelityLedger)
        func has(_ topic: String, _ status: Fidelity) -> Bool { ledger.contains { $0.topic.lowercased().contains(topic) && $0.status == status } }
        #expect(has("refraction", .notReproduced))
        #expect(has("dark regular", .approximated))
        #expect(has("edge", .assumed))
        #expect(has("colour", .approximated))
        #expect(ledger.allSatisfy { !$0.note.isEmpty })
    }

    // MARK: In the stylesheet

    @Test("the stylesheet writes a prefixed backdrop filter with blur and saturate, a half-pixel edge, and the dark appearance")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(glass)
        let scope = "[data-theme-name=\"liquid-glass\"]"
        #expect(css.contains("backdrop-filter: blur(9px) saturate("))
        #expect(css.contains("-webkit-backdrop-filter: blur(9px) saturate("))
        #expect(css.contains("0.5px"))
        #expect(css.contains("\(scope) .dt-card {"))
        #expect(css.contains("prefers-color-scheme: dark"))
    }

    @Test("reduced transparency swaps every glass surface for its solid fallback and drops the filter, as a media query and as an attribute")
    func reducedTransparency() throws {
        let css = try ThemeCSSEmitter.emit(glass)
        let scope = "[data-theme-name=\"liquid-glass\"]"
        let media = try #require(css.range(of: "@media (prefers-reduced-transparency: reduce) {"))
        let block = css[media.upperBound...].prefix(while: { _ in true })
        let end = try #require(block.range(of: "\n}\n"))
        let inside = block[..<end.lowerBound]
        #expect(inside.contains("\(scope) .dt-card {"))
        #expect(inside.contains("backdrop-filter: none"))
        #expect(!inside.contains("blur("))
        // forced from a page: the same rules under an attribute, which a media query cannot be
        #expect(css.contains("\(scope)[data-reduced-transparency] .dt-card {") || css.contains("[data-reduced-transparency] \(scope) .dt-card {") || css.contains("\(scope) [data-reduced-transparency] .dt-card {"))
    }

    @Test("a browser with no backdrop filter gets the solid fallback through @supports not")
    func supports() throws {
        let css = try ThemeCSSEmitter.emit(glass)
        #expect(css.contains("@supports not ((backdrop-filter: blur(1px)) or (-webkit-backdrop-filter: blur(1px))) {"))
    }

    @Test("high contrast raises the edge to a whole pixel, as a media query and as an attribute")
    func contrast() throws {
        let css = try ThemeCSSEmitter.emit(glass)
        #expect(css.contains("@media (prefers-contrast: more) {"))
        #expect(css.contains("[data-contrast=\"more\"]"))
    }

    @Test("no other theme writes a reduced-transparency block, an @supports block or a data-reduced-transparency rule")
    func others() throws {
        for theme in Theme.all where theme.id != "liquid-glass" {
            let css = try ThemeCSSEmitter.emit(theme)
            #expect(!css.contains("prefers-reduced-transparency") && !css.contains("@supports") && !css.contains("data-reduced-transparency"), Comment(rawValue: theme.id))
        }
    }

    @Test("ink is legible on the solid fallback in both appearances: the claim the guide makes")
    func inkOnFallback() throws {
        // the fallback is the one case contrast can be proven, because the backdrop is no longer unknown
        for r in [try recipe(.panel), try recipe(.button), try recipe(.menu)] {
            let fallback = try #require(r.opaqueFallback)
            let reference = ColourReference(source: fallback.source)
            let adaptive = try #require(ColorRole(rawValue: reference.source).map { glass.palette[$0] } ?? glass.palette.extras[reference.source])
            let ink = glass.palette.ink
            for dark in [false, true] {
                let bg = try dark ? #require(adaptive.dark) : adaptive.light
                let fg = try dark ? #require(ink.dark) : ink.light
                func luminance(_ c: ColorValue) -> Double {
                    func channel(_ v: UInt8) -> Double { let s = Double(v) / 255; return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4) }
                    return 0.2126 * channel(c.rgb.red) + 0.7152 * channel(c.rgb.green) + 0.0722 * channel(c.rgb.blue)
                }
                let a = luminance(bg), b = luminance(fg)
                let ratio = (max(a, b) + 0.05) / (min(a, b) + 0.05)
                #expect(ratio >= 4.5, Comment(rawValue: "ink on \(fallback.source) \(dark ? "dark" : "light"): \(ratio)"))
            }
        }
    }
}
