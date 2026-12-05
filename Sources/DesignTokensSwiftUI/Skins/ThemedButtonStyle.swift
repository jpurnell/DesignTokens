#if canImport(SwiftUI)
import DesignTokens
import SwiftUI

/// A push button drawn in the theme's own ornament: the recipe a skin defines for a button (System 7's outlined box, Platinum's bevel,
/// OPENSTEP's shaded face, Water's pinstriped capsule, Liquid Glass's lens) in the state the button is in. A theme with no recipe draws a
/// flat button from its palette.
///
/// ```swift
/// import SwiftUI
///
/// func save() {}
/// let done = Button("Done") { save() }.buttonStyle(.themed(isDefault: true))
/// ```
///
/// The theme comes from the environment (``EnvironmentValues/theme``, set with ``SwiftUI/View/chartTheme(_:)``) and light or dark from
/// `colorScheme`; ``init(theme:dark:isDefault:)`` fixes both, for a gallery or a test.
///
/// **The label is still the app's own view.** The style draws the ornament behind it and sets only its ink and text face, so the words stay
/// real text with their own accessibility label, and a glyph or word the app uses to say what a status is stays as it is: the ornament never
/// carries a meaning that colour alone would.
///
/// **States.** Disabled, pressed, keyboard focus and pointer hover each pick the recipe the theme defines for them, in that order of
/// precedence (``states(isEnabled:isPressed:isFocused:isHovered:)``); a state the theme does not define falls to the next, ending at rest.
/// A recipe with a pulse (a default button in Water) pulses unless Reduce Motion is on. A translucent recipe draws its opaque fallback,
/// as a reader who reduces transparency would see it.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public struct ThemedButtonStyle: ButtonStyle {
    let fixed: (theme: Theme, dark: Bool)?
    let isDefault: Bool

    /// A button in the environment's theme and appearance. `isDefault` draws the theme's default-button recipe (the ring, the pulse).
    public init(isDefault: Bool = false) {
        self.fixed = nil
        self.isDefault = isDefault
    }

    /// A button in `theme` and one appearance, whatever the environment says.
    public init(theme: Theme, dark: Bool, isDefault: Bool = false) {
        self.fixed = (theme, dark)
        self.isDefault = isDefault
    }

    /// The button's view.
    public func makeBody(configuration: Configuration) -> some View {
        ThemedButtonBody(configuration: configuration, fixed: fixed, isDefault: isDefault)
    }

    // MARK: What the style decides (pure, so each rule is tested on its own)

    /// The states to look for a recipe in, most specific first, always ending at ``ComponentState/rest``.
    ///
    /// Disabled wins over everything; pressed over focus; focus over hover. A pressed or focused button with the pointer over it asks
    /// for the combined state first, then the plain one.
    public static func states(isEnabled: Bool, isPressed: Bool, isFocused: Bool, isHovered: Bool) -> [ComponentState] {
        guard isEnabled else { return [.disabled, .rest] }
        if isPressed { return isHovered ? [.activeHover, .active, .rest] : [.active, .rest] }
        if isFocused { return isHovered ? [.focusHover, .focus, .hover, .rest] : [.focus, .rest] }
        return isHovered ? [.hover, .rest] : [.rest]
    }

    /// The recipe `theme` defines for a button in the first of `states` it has one for, or `nil` if it defines none for this role.
    public static func recipe(in theme: Theme, isDefault: Bool, states: [ComponentState]) -> SurfaceRecipe? {
        let role: SurfaceRole = isDefault ? .buttonDefault : .button
        guard let byState = theme.surfaces?.recipes[role] else { return nil }
        for state in states { if let recipe = byState[state] { return recipe } }
        return nil
    }

    /// How much wider the box of a default button is than an ordinary one's on every side: the ring's width, 0 for an ordinary button or a
    /// theme with no ring.
    public static func ringExtra(in theme: Theme, isDefault: Bool) -> Double {
        guard isDefault, let surfaces = theme.surfaces else { return 0 }
        return surfaces.defaultRingExtra
    }

    /// What a theme with no button recipe draws.
    public struct FlatAppearance: Equatable, Sendable {
        /// The fill.
        public var fill: ColorValue
        /// The outline.
        public var stroke: ColorValue
        /// The label's colour.
        public var ink: ColorValue
        /// The corner radius, in points.
        public var radius: Double
    }

    /// The flat button for a theme with no recipe: the accent (with `onAccent` text) for a default button, the surface for an ordinary one,
    /// a `rule` outline, the theme's control radius. A light-only theme uses its light values in a dark context.
    public static func flatAppearance(in theme: Theme, dark: Bool, isDefault: Bool) -> FlatAppearance {
        func value(_ adaptive: Adaptive) -> ColorValue { dark ? (adaptive.dark ?? adaptive.light) : adaptive.light }
        let palette = theme.palette
        return FlatAppearance(fill: value(isDefault ? palette.accent : palette.surface), stroke: value(palette.rule),
                              ink: value(isDefault ? palette.onAccent : palette.ink), radius: theme.structure.layout.controlRadius)
    }
}

@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
private struct ThemedButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let fixed: (theme: Theme, dark: Bool)?
    let isDefault: Bool
    @Environment(\.theme) private var environmentTheme
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovered = false

    private var theme: Theme { fixed?.theme ?? environmentTheme }
    private var dark: Bool { fixed?.dark ?? (colorScheme == .dark) }

    var body: some View {
        let states = ThemedButtonStyle.states(isEnabled: isEnabled, isPressed: configuration.isPressed, isFocused: isFocused, isHovered: isHovered)
        let recipe = ThemedButtonStyle.recipe(in: theme, isDefault: isDefault, states: states)
        let ring = ThemedButtonStyle.ringExtra(in: theme, isDefault: isDefault)
        // the ordinary button's own edge depth pads the label for both roles: a default button's recipe is deeper by the ring, and the ring is
        // added once, outside, so the default box is the ordinary one grown by the ring on every side
        let depth = theme.surfaces?.recipes[.button]?[.rest]?.edgeDepth ?? 1
        let colours = SkinColours(theme: theme, dark: dark)
        let flat = ThemedButtonStyle.flatAppearance(in: theme, dark: dark, isDefault: isDefault)
        let ink = recipe.map { colours.color($0.ink) } ?? Self.color(flat.ink)
        configuration.label
            .font(ThemeFont.font(for: theme.structure.type.label))
            .foregroundStyle(ink)
            .fixedSize()
            .padding(.horizontal, 14 + depth)
            .padding(.vertical, 4 + depth)
            .padding(ring)
            .background { ornament(recipe: recipe, flat: flat) }
            .opacity(recipe == nil && !isEnabled ? 0.4 : 1)  // a recipe draws its own disabled look; the flat fallback dims, as the system does
            .contentShape(Rectangle())
            .onHover { isHovered = $0 }
    }

    @ViewBuilder
    private func ornament(recipe: SurfaceRecipe?, flat: ThemedButtonStyle.FlatAppearance) -> some View {
        if let recipe {
            GeometryReader { geometry in
                if reduceMotion || recipe.pulse == nil {
                    RecipeSurface(recipe: recipe, theme: theme, dark: dark, size: geometry.size)
                } else {
                    PulsingSurface(recipe: recipe, theme: theme, dark: dark, size: geometry.size)
                }
            }
        } else {
            RoundedRectangle(cornerRadius: flat.radius)
                .fill(Self.color(flat.fill))
                .overlay(RoundedRectangle(cornerRadius: flat.radius).strokeBorder(Self.color(flat.stroke), lineWidth: 1))
        }
    }

    private static func color(_ value: ColorValue) -> Color {
        Color(.sRGB, red: Double(value.rgb.red) / 255, green: Double(value.rgb.green) / 255, blue: Double(value.rgb.blue) / 255, opacity: value.alpha)
    }
}

@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public extension ButtonStyle where Self == ThemedButtonStyle {
    /// The themed button style, in the environment's theme and appearance.
    static var themed: ThemedButtonStyle { ThemedButtonStyle() }

    /// The themed button style; `isDefault` draws the theme's default-button recipe.
    static func themed(isDefault: Bool) -> ThemedButtonStyle { ThemedButtonStyle(isDefault: isDefault) }

    /// The themed button style in one theme and appearance, whatever the environment says.
    static func themed(theme: Theme, dark: Bool, isDefault: Bool = false) -> ThemedButtonStyle {
        ThemedButtonStyle(theme: theme, dark: dark, isDefault: isDefault)
    }
}
#endif
