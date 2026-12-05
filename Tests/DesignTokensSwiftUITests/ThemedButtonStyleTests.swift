#if canImport(SwiftUI) && os(macOS)
import AppKit
import DesignTokens
import SwiftUI
import Testing
@testable import DesignTokensSwiftUI

/// `ThemedButtonStyle`: which state a button is in, which recipe the theme draws for it, what a theme with no recipe falls back to, and that
/// the environment's theme and an explicit one draw the same. Expected values are written out from the stated rules and read from the
/// themes' own recipe tables, never from what the style draws.
@MainActor
@Suite("ThemedButtonStyle")
struct ThemedButtonStyleTests {
    // MARK: State

    private typealias Style = ThemedButtonStyle

    @Test("state precedence: disabled, then pressed, then focus, then hover, then rest; each lists its fallbacks and ends at rest")
    func statePrecedence() {
        // (isEnabled, isPressed, isFocused, isHovered) -> the preference list, written out for all sixteen combinations
        let table: [(Bool, Bool, Bool, Bool, [ComponentState])] = [
            (true, false, false, false, [.rest]),
            (true, false, false, true, [.hover, .rest]),
            (true, false, true, false, [.focus, .rest]),
            (true, false, true, true, [.focusHover, .focus, .hover, .rest]),
            (true, true, false, false, [.active, .rest]),
            (true, true, false, true, [.activeHover, .active, .rest]),
            (true, true, true, false, [.active, .rest]),
            (true, true, true, true, [.activeHover, .active, .rest]),
            (false, false, false, false, [.disabled, .rest]),
            (false, false, false, true, [.disabled, .rest]),
            (false, false, true, false, [.disabled, .rest]),
            (false, false, true, true, [.disabled, .rest]),
            (false, true, false, false, [.disabled, .rest]),
            (false, true, false, true, [.disabled, .rest]),
            (false, true, true, false, [.disabled, .rest]),
            (false, true, true, true, [.disabled, .rest]),
        ]
        for (enabled, pressed, focused, hovered, expected) in table {
            #expect(Style.states(isEnabled: enabled, isPressed: pressed, isFocused: focused, isHovered: hovered) == expected,
                    "enabled \(enabled) pressed \(pressed) focused \(focused) hovered \(hovered)")
        }
    }

    // MARK: Recipe

    @Test("an ordinary button draws the theme's button recipe for the state, a default button its buttonDefault recipe")
    func recipeByRoleAndState() throws {
        let system7 = try #require(Theme.system7.surfaces)
        let rest = try #require(system7.recipes[.button]?[.rest])
        let pressed = try #require(system7.recipes[.button]?[.active])
        let ring = try #require(system7.recipes[.buttonDefault]?[.rest])
        #expect(Style.recipe(in: .system7, isDefault: false, states: [.rest]) == rest)
        #expect(Style.recipe(in: .system7, isDefault: false, states: [.active, .rest]) == pressed)
        #expect(Style.recipe(in: .system7, isDefault: true, states: [.rest]) == ring)
        #expect(rest != pressed && rest != ring)
    }

    @Test("a state the theme does not define falls to the next in the list: Liquid Glass has only rest and disabled")
    func missingStateFallsBack() throws {
        let glass = try #require(Theme.liquidGlass.surfaces)
        let rest = try #require(glass.recipes[.button]?[.rest])
        let disabled = try #require(glass.recipes[.button]?[.disabled])
        #expect(glass.recipes[.button]?[.active] == nil, "the premise: Liquid Glass has no pressed recipe")
        #expect(Style.recipe(in: .liquidGlass, isDefault: false, states: [.active, .rest]) == rest)
        #expect(Style.recipe(in: .liquidGlass, isDefault: false, states: [.disabled, .rest]) == disabled)
    }

    @Test("a theme with no surfaces has no recipe, in either role")
    func noRecipe() {
        for theme in [Theme.swiss, .house, .princeton, .princeton2000, .ft, .economist, .console] {
            #expect(theme.surfaces?.recipes[.button] == nil, Comment(rawValue: "\(theme.id): the premise"))
            #expect(Style.recipe(in: theme, isDefault: false, states: [.rest]) == nil, Comment(rawValue: theme.id))
            #expect(Style.recipe(in: theme, isDefault: true, states: [.rest]) == nil, Comment(rawValue: theme.id))
        }
    }

    @Test("the default button's ring grows the box by the theme's own ring width, and a theme with none grows it by nothing")
    func ringExtra() {
        #expect(Style.ringExtra(in: .system7, isDefault: true) == 4)
        #expect(Style.ringExtra(in: .platinum, isDefault: true) == 3)
        #expect(Style.ringExtra(in: .openstep, isDefault: true) == 0)
        #expect(Style.ringExtra(in: .system7, isDefault: false) == 0, "an ordinary button has no ring")
        #expect(Style.ringExtra(in: .swiss, isDefault: true) == 0)
    }

    // MARK: Flat fallback

    @Test("a theme with no recipe draws a flat button: the accent for a default one, the surface for an ordinary one, a rule outline, the control radius")
    func flatAppearance() {
        let swiss = Theme.swiss
        let ordinary = Style.flatAppearance(in: swiss, dark: false, isDefault: false)
        #expect(ordinary.fill == swiss.palette.surface.light)
        #expect(ordinary.stroke == swiss.palette.rule.light)
        #expect(ordinary.ink == swiss.palette.ink.light)
        #expect(ordinary.radius == swiss.structure.layout.controlRadius)
        let primary = Style.flatAppearance(in: swiss, dark: false, isDefault: true)
        #expect(primary.fill == swiss.palette.accent.light)
        #expect(primary.ink == swiss.palette.onAccent.light)
    }

    @Test("the flat fallback follows the appearance: dark values where the theme has them, light where it is light only")
    func flatAppearanceDark() throws {
        let swiss = Theme.swiss
        let dark = Style.flatAppearance(in: swiss, dark: true, isDefault: true)
        #expect(dark.fill == (try #require(swiss.palette.accent.dark)))
        #expect(dark.ink == (try #require(swiss.palette.onAccent.dark)))
        let princeton = Theme.princeton  // has dark values since 0.26.0
        #expect(Style.flatAppearance(in: princeton, dark: true, isDefault: false).fill == (try #require(princeton.palette.surface.dark)))
        let water = Theme.water  // light only
        #expect(Style.flatAppearance(in: water, dark: true, isDefault: false).fill == water.palette.surface.light)
    }

    // MARK: Drawing

    private func render<V: View>(_ view: V) throws -> NSBitmapImageRep {
        let renderer = ImageRenderer(content: view.padding(8).background(Color.white))
        renderer.scale = 1
        return NSBitmapImageRep(cgImage: try #require(renderer.cgImage, "no image"))
    }

    private func pixels(_ rep: NSBitmapImageRep) -> [UInt8] {
        guard let data = rep.bitmapData else { return [] }
        return Array(UnsafeBufferPointer(start: data, count: rep.bytesPerRow * rep.pixelsHigh))
    }

    @Test("the environment's theme and an explicit theme draw the same button, and two themes draw different ones")
    func environmentMatchesExplicit() throws {
        // the first text render in a process can differ in anti-aliasing from later ones (fonts and glyph caches warm up), so render once to warm up
        _ = try render(Button("Done") {}.buttonStyle(.themed(theme: .system7, dark: false)))
        let fromEnvironment = try render(Button("Done") {}.buttonStyle(.themed).environment(\.theme, .system7).environment(\.colorScheme, .light))
        let explicit = try render(Button("Done") {}.buttonStyle(.themed(theme: .system7, dark: false)))
        let other = try render(Button("Done") {}.buttonStyle(.themed(theme: .water, dark: false)))
        #expect(pixels(fromEnvironment) == pixels(explicit))
        #expect(pixels(explicit) != pixels(other))
        #expect(fromEnvironment.pixelsWide > 16 && fromEnvironment.pixelsHigh > 16, "a button with a label has a size")
    }

    @Test("a default button is larger than an ordinary one by the ring on every side, in a theme with a ring")
    func defaultButtonIsLarger() throws {
        let ordinary = try render(Button("Done") {}.buttonStyle(.themed(theme: .system7, dark: false)))
        let primary = try render(Button("Done") {}.buttonStyle(.themed(theme: .system7, dark: false, isDefault: true)))
        #expect(primary.pixelsWide - ordinary.pixelsWide == 8, "4 px each side")
        #expect(primary.pixelsHigh - ordinary.pixelsHigh == 8)
    }

    @Test("the label is drawn on top of the ornament in every skinned theme: the same button with words differs from one with a blank label of the same width")
    func labelIsDrawn() throws {
        for theme in [Theme.system7, .platinum, .openstep, .water, .liquidGlass, .swiss] {
            let words = try render(Button("Failed") {}.buttonStyle(.themed(theme: theme, dark: false)))
            let blank = try render(Button("      ") {}.buttonStyle(.themed(theme: theme, dark: false)))
            #expect(pixels(words) != pixels(blank), Comment(rawValue: "\(theme.id): the words are drawn"))
        }
    }
}
#endif
