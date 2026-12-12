#if canImport(SwiftUI)
import DesignTokens
import SwiftUI

/// A push button drawn in the theme's own ornament: the recipe a skin defines for a button (System 7's outlined box, Platinum's bevel,
/// OPENSTEP's shaded face, Water's pinstriped capsule, Liquid Glass's lens) in the state the button is in. A theme with no recipe draws the
/// ruled look from its structure and palette: square, a heavy outline for the primary button, a hairline for the secondary, an underline for
/// the tertiary (see ``ThemedButtonRole``). Before 0.29.0 it drew a flat rounded fill.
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
    let role: ThemedButtonRole

    /// A button in the environment's theme and appearance. `isDefault` draws the theme's default-button recipe (the ring, the pulse), or the
    /// primary button of the ruled look; otherwise it is the secondary button.
    public init(isDefault: Bool = false) {
        self.fixed = nil
        self.role = isDefault ? .primary : .secondary
    }

    /// A button in `theme` and one appearance, whatever the environment says.
    public init(theme: Theme, dark: Bool, isDefault: Bool = false) {
        self.fixed = (theme, dark)
        self.role = isDefault ? .primary : .secondary
    }

    /// A button of one role in the environment's theme and appearance.
    public init(role: ThemedButtonRole) {
        self.fixed = nil
        self.role = role
    }

    /// A button of one role in `theme` and one appearance, whatever the environment says.
    public init(theme: Theme, dark: Bool, role: ThemedButtonRole) {
        self.fixed = (theme, dark)
        self.role = role
    }

    /// The button's view.
    public func makeBody(configuration: Configuration) -> some View {
        ThemedButtonBody(configuration: configuration, fixed: fixed, role: role)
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
}

@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
private struct ThemedButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let fixed: (theme: Theme, dark: Bool)?
    let role: ThemedButtonRole
    @Environment(\.theme) private var environmentTheme
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @State private var isHovered = false

    private var theme: Theme { fixed?.theme ?? environmentTheme }
    private var dark: Bool { fixed?.dark ?? (colorScheme == .dark) }
    private var isDefault: Bool { role == .primary }

    var body: some View {
        let states = ThemedButtonStyle.states(isEnabled: isEnabled, isPressed: configuration.isPressed, isFocused: isFocused, isHovered: isHovered)
        let button = Group {
            if let recipe = ThemedButtonStyle.recipe(in: theme, isDefault: isDefault, states: states) {
                skinned(recipe: recipe)
            } else {
                ruled(states: states)
            }
        }
        .contentShape(Rectangle())
        #if os(watchOS) || os(tvOS)
        // watchOS and tvOS have no pointer and no `onHover`, so nothing there is ever hovered
        button
        #else
        button.onHover { isHovered = $0 }
        #endif
    }

    private func skinned(recipe: SurfaceRecipe) -> some View {
        let ring = ThemedButtonStyle.ringExtra(in: theme, isDefault: isDefault)
        // the ordinary button's own edge depth pads the label for both roles: a default button's recipe is deeper by the ring, and the ring is
        // added once, outside, so the default box is the ordinary one grown by the ring on every side
        let depth = theme.surfaces?.recipes[.button]?[.rest]?.edgeDepth ?? 1
        let colours = SkinColours(theme: theme, dark: dark)
        return configuration.label
            .font(ThemeFont.font(for: theme.structure.type.label))
            .foregroundStyle(colours.color(recipe.ink))
            .fixedSize()
            .padding(.horizontal, 14 + depth)
            .padding(.vertical, 4 + depth)
            .padding(ring)
            .background { RecipeBackground(recipe: recipe, theme: theme, dark: dark) }
    }

    private func ruled(states: [ComponentState]) -> some View {
        let spec = RuledControlSpec.make(theme: theme, dark: dark)
        let look = spec.button(role, states: states)
        let metrics = SwissMetrics(theme: theme)
        let shape = RoundedRectangle(cornerRadius: spec.radius)
        // the box is the same in every state: the outline is drawn inside it, the focus ring outside it, so nothing moves when the state changes
        return configuration.label
            .font(ThemeFont.font(for: theme.structure.type.label))
            .foregroundStyle(Self.color(look.ink))
            .fixedSize()
            .overlay(alignment: .bottom) {
                if let underline = look.underline {
                    Rectangle().fill(Self.color(underline)).frame(height: look.underlineWeight).offset(y: 2)
                }
            }
            .padding(.horizontal, metrics.step(4))
            .padding(.vertical, metrics.step(2))
            .background { if let fill = look.fill { shape.fill(Self.color(fill)) } }
            .overlay { if let stroke = look.stroke { shape.strokeBorder(Self.color(stroke), lineWidth: look.strokeWeight) } }
            .overlay {
                if let ring = look.ring {
                    shape.strokeBorder(Self.color(ring), lineWidth: spec.heavy).padding(-(spec.heavy + metrics.unit / 2))
                }
            }
            .opacity(look.opacity)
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

    /// The themed button style for one role, in the environment's theme and appearance.
    static func themed(role: ThemedButtonRole) -> ThemedButtonStyle { ThemedButtonStyle(role: role) }

    /// The themed button style for one role in one theme and appearance, whatever the environment says.
    static func themed(theme: Theme, dark: Bool, role: ThemedButtonRole) -> ThemedButtonStyle {
        ThemedButtonStyle(theme: theme, dark: dark, role: role)
    }
}
#endif
