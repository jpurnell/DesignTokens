#if canImport(SwiftUI) && os(macOS)
import AppKit
import DesignTokens
import SwiftUI
import Testing
@testable import DesignTokensSwiftUI

/// Ruled controls for the themes with no skin: the spec derived from a theme's structure and palette, the state table for the three button
/// roles, and what a banner and a chip draw. Expected values are the stated rules (proposal 2026-12-05_RuledControls, section 1) read from
/// the theme's own numbers, never from what the controls draw.
@MainActor
@Suite("Ruled controls")
struct RuledControlTests {
    private static let unskinned: [Theme] = [.swiss, .princeton, .princeton2000, .house, .ft, .economist, .console]

    // MARK: Spec from structure

    @Test("the spec's weights and radius are the theme's: hairline, twice the hairline, the section rule, the container radius")
    func specFromStructure() {
        for theme in Self.unskinned {
            let spec = RuledControlSpec.make(theme: theme, dark: false)
            let rules = theme.structure.rules
            #expect(spec.hairline == rules.hairline, Comment(rawValue: "\(theme.id) hairline"))
            #expect(spec.heavy == 2 * rules.hairline, Comment(rawValue: "\(theme.id) heavy"))
            #expect(spec.bannerRule == rules.section, Comment(rawValue: "\(theme.id) banner rule"))
            #expect(spec.radius == theme.structure.layout.containerRadius, Comment(rawValue: "\(theme.id) radius"))
        }
    }

    @Test("the spec's colours are the palette's, in the appearance asked for, and a light-only theme uses light in the dark")
    func specColours() throws {
        let swiss = Theme.swiss
        let light = RuledControlSpec.make(theme: swiss, dark: false)
        #expect(light.ink == swiss.palette.ink.light)
        #expect(light.surface == swiss.palette.surface.light)
        #expect(light.background == swiss.palette.background.light)
        #expect(light.accent == swiss.palette.accent.light)
        let dark = RuledControlSpec.make(theme: swiss, dark: true)
        #expect(dark.ink == (try #require(swiss.palette.ink.dark)))
        #expect(dark.accent == (try #require(swiss.palette.accent.dark)))
        let water = Theme.water  // light only
        #expect(RuledControlSpec.make(theme: water, dark: true).ink == water.palette.ink.light)
    }

    // MARK: Button states

    private let swiss = RuledControlSpec.make(theme: .swiss, dark: false)

    @Test("primary: a heavy ink outline and ink words; hover keeps both and draws a heavier accent underline; pressed fills with ink and sets the words in the page colour")
    func primaryStates() {
        let rest = swiss.button(.primary, states: [.rest])
        #expect(rest.stroke == swiss.ink && rest.strokeWeight == swiss.heavy && rest.fill == nil && rest.ink == swiss.ink)
        #expect(rest.ring == nil && rest.underline == nil && rest.opacity == 1)
        let hover = swiss.button(.primary, states: [.hover, .rest])
        #expect(hover.stroke == swiss.ink && hover.ink == swiss.ink, "the accent never carries the outline or the words: it is under 3:1 on the page")
        #expect(hover.underline == swiss.accent && hover.underlineWeight == swiss.heavy)
        let pressed = swiss.button(.primary, states: [.active, .rest])
        #expect(pressed.fill == swiss.ink && pressed.stroke == swiss.ink && pressed.ink == swiss.background)
        let pressedHover = swiss.button(.primary, states: [.activeHover, .active, .rest])
        #expect(pressedHover.fill == swiss.ink && pressedHover.ink == swiss.background && pressedHover.underline == nil, "pressed wins over hover")
    }

    @Test("focus adds a second ring outside the first, in ink, and keeps the rest of the look; with the pointer over it, the hover look as well")
    func focusRing() {
        let focus = swiss.button(.primary, states: [.focus, .rest])
        #expect(focus.ring == swiss.ink)
        #expect(focus.stroke == swiss.ink && focus.strokeWeight == swiss.heavy)
        let both = swiss.button(.primary, states: [.focusHover, .focus, .hover, .rest])
        #expect(both.ring == swiss.ink && both.stroke == swiss.ink && both.underline == swiss.accent)
    }

    @Test("secondary: the same states in a hairline outline")
    func secondaryStates() {
        let rest = swiss.button(.secondary, states: [.rest])
        #expect(rest.stroke == swiss.ink && rest.strokeWeight == swiss.hairline && rest.fill == nil)
        let hover = swiss.button(.secondary, states: [.hover, .rest])
        #expect(hover.stroke == swiss.ink && hover.underline == swiss.accent)
        let pressed = swiss.button(.secondary, states: [.active, .rest])
        #expect(pressed.fill == swiss.ink && pressed.ink == swiss.background)
        #expect(swiss.button(.secondary, states: [.focus, .rest]).ring == swiss.ink)
    }

    @Test("tertiary: no outline, ink words with a hairline underline; hover makes the underline heavier and accent; pressed inverts like the others")
    func tertiaryStates() {
        let rest = swiss.button(.tertiary, states: [.rest])
        #expect(rest.stroke == nil && rest.fill == nil && rest.ink == swiss.ink && rest.underline == swiss.ink && rest.underlineWeight == swiss.hairline)
        let hover = swiss.button(.tertiary, states: [.hover, .rest])
        #expect(hover.ink == swiss.ink && hover.underline == swiss.accent && hover.underlineWeight == swiss.heavy && hover.stroke == nil)
        let pressed = swiss.button(.tertiary, states: [.active, .rest])
        #expect(pressed.fill == swiss.ink && pressed.ink == swiss.background && pressed.stroke == nil)
    }

    @Test("disabled is the rest shape at 0.4 opacity, for every role, whatever else is true")
    func disabledIsRestDimmed() {
        for role in [ThemedButtonRole.primary, .secondary, .tertiary] {
            var expected = swiss.button(role, states: [.rest])
            expected.opacity = 0.4
            #expect(swiss.button(role, states: [.disabled, .rest]) == expected, Comment(rawValue: "\(role)"))
        }
    }

    // MARK: Drawing

    private func render<V: View>(_ view: V, padded: Bool = true) throws -> NSBitmapImageRep {
        let content = padded ? AnyView(view.padding(8).background(Color.white)) : AnyView(view.background(Color.white))
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        return NSBitmapImageRep(cgImage: try #require(renderer.cgImage, "no image"))
    }

    private func rgb(_ rep: NSBitmapImageRep, _ x: Int, _ y: Int) throws -> (Double, Double, Double) {
        let colour = try #require(rep.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), "no pixel")
        return (Double(colour.redComponent), Double(colour.greenComponent), Double(colour.blueComponent))
    }

    /// A colour as the same render pipeline draws it, so a comparison is between two pixels that went through the same colour handling.
    private func drawn(_ value: ColorValue) throws -> (Double, Double, Double) {
        let swatch = Color(.sRGB, red: Double(value.rgb.red) / 255, green: Double(value.rgb.green) / 255, blue: Double(value.rgb.blue) / 255)
        return try rgb(try render(swatch.frame(width: 8, height: 8), padded: false), 4, 4)
    }

    /// Whether a pixel is the colour, within 2/255 of the same colour drawn through the same pipeline.
    private func colourMatches(_ got: (Double, Double, Double), _ want: ColorValue) throws -> Bool {
        let swatch = try drawn(want)
        let tolerance = 2.0 / 255
        return abs(got.0 - swatch.0) <= tolerance && abs(got.1 - swatch.1) <= tolerance && abs(got.2 - swatch.2) <= tolerance
    }

    @Test("a Swiss primary button is square: the outline's corner pixel is ink, not the page")
    func primaryIsSquare() throws {
        _ = try render(Button("Done") {}.buttonStyle(.themed(theme: .swiss, dark: false, isDefault: true)))  // warm up
        let rep = try render(Button("Done") {}.buttonStyle(.themed(theme: .swiss, dark: false, isDefault: true)))
        #expect(try colourMatches(try rgb(rep, 8, 8), swiss.ink), "top-left corner")
        #expect(try colourMatches(try rgb(rep, rep.pixelsWide - 9, rep.pixelsHigh - 9), swiss.ink), "bottom-right corner")
    }

    @Test("a tertiary button has no outline: the corner pixel is the page")
    func tertiaryHasNoOutline() throws {
        let rep = try render(Button("Done") {}.buttonStyle(.themed(theme: .swiss, dark: false, role: .tertiary)))
        let white = ColorValue(RGB(red: 255, green: 255, blue: 255))
        #expect(try colourMatches(try rgb(rep, 8, 8), white), "corner")
    }

    @Test("skinned themes keep their recipes: a System 7 primary is still larger than the ordinary button by the ring")
    func skinnedUnchanged() throws {
        let ordinary = try render(Button("Done") {}.buttonStyle(.themed(theme: .system7, dark: false)))
        let primary = try render(Button("Done") {}.buttonStyle(.themed(theme: .system7, dark: false, role: .primary)))
        #expect(primary.pixelsWide - ordinary.pixelsWide == 8)
    }

    private func bannerRep(_ kind: StatusKind, treatment: StatusTreatment) throws -> NSBitmapImageRep {
        try render(StatusBanner(kind, text: "3 checks failing", treatment: treatment)
            .environment(\.theme, .swiss).environment(\.colorScheme, .light).frame(width: 240), padded: false)
    }

    @Test("a ruled banner has a rule across the top in the status colour, then the surface; the classic one is the solid status fill")
    func bannerTreatment() throws {
        let style = ChartStyle(theme: .swiss, appearance: .light)
        let fill = StatusBannerStyle.resolve(.negative, style: style).fill
        let ruled = try bannerRep(.negative, treatment: .ruled)
        #expect(try colourMatches(try rgb(ruled, 120, 0), fill), "ruled: top row")
        #expect(try colourMatches(try rgb(ruled, 120, 1), fill), "ruled: second row (the rule is 3 pt)")
        #expect(try colourMatches(try rgb(ruled, 120, 2), fill), "ruled: third row")
        #expect(try colourMatches(try rgb(ruled, 2, ruled.pixelsHigh / 2), swiss.surface), "ruled: the body is the surface")
        let classic = try bannerRep(.negative, treatment: .classic)
        #expect(try colourMatches(try rgb(classic, 2, classic.pixelsHigh / 2), fill), "classic: the body is the fill")
    }

    private func chipRep(treatment: StatusTreatment) throws -> NSBitmapImageRep {
        try render(OutlinedChip("Failing", tone: .negative, treatment: treatment).environment(\.theme, .swiss).environment(\.colorScheme, .light))
    }

    @Test("a ruled chip is the words with a rule under them in the tone's colour and nothing at the sides; the classic chip is outlined all round")
    func chipTreatment() throws {
        let style = ChartStyle(theme: .swiss, appearance: .light)
        let tone = style.value(.negative)
        let white = ColorValue(RGB(red: 255, green: 255, blue: 255))
        _ = try chipRep(treatment: .ruled)  // warm up
        let ruled = try chipRep(treatment: .ruled)
        let midX = ruled.pixelsWide / 2, midY = ruled.pixelsHigh / 2
        #expect(try colourMatches(try rgb(ruled, midX, ruled.pixelsHigh - 9), tone), "ruled: the rule, last row of the chip")
        #expect(try colourMatches(try rgb(ruled, 8, midY), white), "ruled: nothing at the left edge")
        let classic = try chipRep(treatment: .classic)
        #expect(try colourMatches(try rgb(classic, 8, classic.pixelsHigh / 2), tone), "classic: the outline at the left edge")
    }

    // MARK: Contrast of the ruled look, measured (reported to the owner, not suppressed)

    /// Words and rules in the ruled look, measured on the page they sit on. A finding is a pair under its threshold: 4.5:1 for words, 3:1 for a
    /// rule or outline (WCAG non-text). Each unskinned theme is measured in each appearance it has.
    private func findings(for theme: Theme) -> [String] {
        var out: [String] = []
        for dark in theme.appearances == .both ? [false, true] : [false] {
            let spec = RuledControlSpec.make(theme: theme, dark: dark)
            let style = ChartStyle(theme: theme, appearance: dark ? .dark : .light, defersToSystemColors: false)
            let tag = dark ? "dark" : "light"
            func check(_ name: String, _ a: ColorValue, _ b: ColorValue, _ threshold: Double) {
                let ratio = a.rgb.contrastRatio(with: b.rgb)
                if ratio < threshold { out.append("\(tag) \(name) \((ratio * 10).rounded() / 10)") }
            }
            check("ink/background", spec.ink, spec.background, 4.5)
            check("ink/surface", spec.ink, spec.surface, 4.5)
            check("background/ink (pressed words)", spec.background, spec.ink, 4.5)
            for kind in [StatusKind.positive, .caution, .warning, .negative] {
                check("\(kind) rule/surface", style.value(kind.adaptive(in: theme)), spec.surface, 3)
            }
        }
        return out
    }

    @Test("Swiss and its composed themes: every word and every rule of the ruled look reads, in every appearance they have")
    func swissFamilyContrast() {
        for theme in [Theme.swiss, .princeton, .princeton2000] {
            #expect(findings(for: theme) == Self.ledger[theme.id, default: []], Comment(rawValue: "\(theme.id): \(findings(for: theme))"))
        }
    }

    @Test("the other unskinned themes: what falls under its threshold is exactly the recorded list")
    func otherThemesContrast() {
        for theme in [Theme.house, .ft, .economist, .console] {
            #expect(findings(for: theme) == Self.ledger[theme.id, default: []], Comment(rawValue: "\(theme.id): \(findings(for: theme))"))
        }
    }

    /// The measured findings, recorded from the first measurement (2026-12-05) and reported to the owner; never loosened to pass. A theme that
    /// changes a colour and removes a finding must remove its line here, so this stays exact.
    ///
    /// - Swiss, Princeton, Princeton 2000: none. The accent (2.2, 2.9, 2.7 on the page in light) once drew the hover outline; it now draws
    ///   only the hover underline, which is also heavier, so the outline and the words are ink in every state and the accent is not measured.
    /// - FT, Economist: the caution and warning colours as a rule are under 3:1 on the surface (1.9, 1.7). The words and the glyph say the
    ///   status; the rule is the third signal.
    private static let ledger: [String: [String]] = [
        "ft": ["light caution rule/surface 1.9", "light warning rule/surface 1.9"],
        "economist": ["light caution rule/surface 1.7", "light warning rule/surface 1.7"],
    ]
}
#endif
