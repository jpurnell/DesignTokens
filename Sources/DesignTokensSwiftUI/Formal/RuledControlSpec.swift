#if canImport(SwiftUI)
import DesignTokens
import SwiftUI

/// The three roles of a push button in the ruled look: the one action a screen is for, the ordinary one, and the quiet one.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public enum ThemedButtonRole: Sendable, Hashable {
    /// The action the screen is for: a heavy outline. In a skinned theme, the default-button recipe.
    case primary
    /// An ordinary action: a hairline outline. In a skinned theme, the button recipe.
    case secondary
    /// A quiet action: words with an underline, no outline. In a skinned theme, the button recipe.
    case tertiary
}

/// How a status banner or chip is drawn in a theme that has no skin. A skinned theme draws its own recipe and ignores this.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public enum StatusTreatment: Sendable, Hashable {
    /// Ruled: a banner has a rule across its top in the status colour and ink words on the surface; a chip is its words with a rule under them.
    /// Colour stays on the rule and the words never depend on it for contrast. The default.
    case ruled
    /// As before 0.29.0: a banner is a solid fill of the status colour; a chip is outlined in its tone.
    case classic
}

/// What one state of a ruled button looks like: every number and colour the drawing needs, so each rule is tested without drawing.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
struct RuledButtonAppearance: Equatable, Sendable {
    /// The fill, or `nil` for none (the page shows through).
    var fill: ColorValue?
    /// The outline, or `nil` for none.
    var stroke: ColorValue?
    /// The outline's weight, in points.
    var strokeWeight: Double
    /// A second ring outside the outline (keyboard focus), or `nil`.
    var ring: ColorValue?
    /// A rule under the words, or `nil`.
    var underline: ColorValue?
    /// The underline's weight: the hairline, and twice that on hover, so hover is a change of weight as well as of colour.
    var underlineWeight: Double
    /// The words' colour.
    var ink: ColorValue
    /// 1, or the disabled opacity.
    var opacity: Double
}

/// The numbers and colours of the ruled controls, read from a theme's structure and palette in one appearance. Nothing here is stored in a
/// theme: a theme that changes its rule weights, radius or palette changes its controls with it.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
struct RuledControlSpec: Equatable, Sendable {
    /// The hairline (the secondary button's outline).
    var hairline: Double
    /// Twice the hairline: the primary button's outline, a chip's rule, a focus ring's weight.
    var heavy: Double
    /// The section rule: a banner's top rule.
    var bannerRule: Double
    /// The container radius (0 in Swiss), for every corner.
    var radius: Double
    var ink: ColorValue
    var surface: ColorValue
    var background: ColorValue
    var accent: ColorValue

    /// How far a disabled control is dimmed.
    static let disabledOpacity = 0.4

    /// The spec for a theme in an appearance; a light-only theme uses its light values in the dark.
    static func make(theme: Theme, dark: Bool) -> RuledControlSpec {
        func value(_ adaptive: Adaptive) -> ColorValue { dark ? (adaptive.dark ?? adaptive.light) : adaptive.light }
        let palette = theme.palette
        let rules = theme.structure.rules
        return RuledControlSpec(hairline: rules.hairline, heavy: 2 * rules.hairline, bannerRule: rules.section,
                                radius: theme.structure.layout.containerRadius, ink: value(palette.ink), surface: value(palette.surface),
                                background: value(palette.background), accent: value(palette.accent))
    }

    /// The button in the first of `states` it has a look for (the preference list ``ThemedButtonStyle/states(isEnabled:isPressed:isFocused:isHovered:)``
    /// builds, most specific first, ending at rest).
    ///
    /// Disabled is the rest shape dimmed. Pressed fills with ink and sets the words in the page colour. Hover draws a heavier underline in the accent under the
    /// words, in ink, so it is a change of weight and not colour alone. Focus adds a second ring in ink, and with the pointer over it the hover look as well.
    func button(_ role: ThemedButtonRole, states: [ComponentState]) -> RuledButtonAppearance {
        var look = RuledButtonAppearance(fill: nil, stroke: role == .tertiary ? nil : ink, strokeWeight: role == .primary ? heavy : hairline,
                                         ring: nil, underline: role == .tertiary ? ink : nil, underlineWeight: hairline, ink: ink, opacity: 1)
        let lead = states.first ?? .rest
        switch lead {
        case .disabled:
            look.opacity = Self.disabledOpacity
        case .active, .activeHover:
            look.fill = ink
            look.stroke = role == .tertiary ? nil : ink
            look.ink = background
            if role == .tertiary { look.underline = background }
        case .hover, .focusHover:
            hover(&look)
            if lead == .focusHover { look.ring = ink }
        case .focus:
            look.ring = ink
        default:
            break
        }
        return look
    }

    /// Hover keeps the ink outline and the ink words (the accent is under 3:1 on the page in Swiss, so it never carries a boundary or words) and
    /// draws a heavier underline in the accent.
    private func hover(_ look: inout RuledButtonAppearance) {
        look.underline = accent
        look.underlineWeight = heavy
    }
}
#endif
