#if canImport(SwiftUI)
import DesignTokens
import SwiftUI

/// What an ``OutlinedChip``'s outline says. The words inside always say it too.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public enum ChipTone: Sendable, Hashable {
    /// Neutral: the secondary ink.
    case neutral
    /// Emphasised: the accent. Use it for the one state that matters, not for decoration.
    case emphasis
    /// Favourable: the theme's text-safe positive.
    case positive
    /// Unfavourable: the theme's text-safe negative.
    case negative
    /// Caution: the theme's `warning` role, a yellow-brown (``StatusKind/caution``).
    case caution
    /// Warning: the stronger orange, the theme's `alert` (``StatusKind/warning``).
    case warning
    /// An app's own colour (a palette role), for a status the theme has no role for.
    case custom(Color)

    /// The tone that says a status: the same colour a ``StatusBanner`` of that kind is filled with.
    public static func status(_ kind: StatusKind) -> ChipTone {
        switch kind {
        case .neutral: .neutral
        case .positive: .positive
        case .caution: .caution
        case .warning: .warning
        case .negative: .negative
        }
    }

    /// The outline colour in a style.
    public func outline(in style: ChartStyle) -> Color {
        switch self {
        case .neutral: style.secondaryInk
        case .emphasis: style.accent
        case .positive: style.positive
        case .negative: style.negative
        case .caution: style.warning
        case .warning: style.alert
        case .custom(let colour): colour
        }
    }
}

/// The corner of an ``OutlinedChip``.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public enum ChipShape: Sendable, Hashable {
    /// The theme's container radius (square in Swiss), as the approved design draws a chip. The default.
    case container
    /// The theme's control radius (4 pt in Swiss), as 0.10.0 drew it.
    case control

    /// The shape in a theme's metrics.
    public func shape(_ metrics: SwissMetrics) -> RoundedRectangle {
        switch self {
        case .container: metrics.containerShape
        case .control: metrics.controlShape
        }
    }
}

/// A state as words in an outlined chip: ink text, the outline in the colour that carries the state, the theme's container radius
/// (square in Swiss; ``ChipShape`` chooses the control radius), no tinted fill. A glyph may precede the words; it is decoration for the eye and hidden from VoiceOver, which reads the words.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public struct OutlinedChip: View {
    private let text: String
    private let tone: ChipTone
    private let glyph: String?
    private let shape: ChipShape
    private let treatment: StatusTreatment

    /// Creates a chip.
    ///
    /// - Parameters:
    ///   - text: The words. Always present: colour and glyph only add to them.
    ///   - tone: What the outline says.
    ///   - glyph: An SF Symbol name, or `nil`.
    ///   - shape: The corner of a ``StatusTreatment/classic`` chip; the container radius by default. A ruled chip has no corner.
    ///   - treatment: ``StatusTreatment/ruled`` (the default) draws the words with a rule under them in the tone's colour;
    ///     ``StatusTreatment/classic`` outlines them as before 0.29.0. A skinned theme draws its own recipe either way.
    public init(_ text: String, tone: ChipTone = .neutral, glyph: String? = nil, shape: ChipShape = .container,
                treatment: StatusTreatment = .ruled) {
        self.treatment = treatment
        self.text = text
        self.tone = tone
        self.glyph = glyph
        self.shape = shape
    }

    /// The chip.
    public var body: some View {
        ChartStyleReader { style in
            let metrics = SwissMetrics(theme: style.theme)
            HStack(spacing: metrics.step(1)) {
                if let glyph {
                    Image(systemName: glyph).foregroundStyle(tone.outline(in: style)).accessibilityHidden(true)
                }
                Text(text).foregroundStyle(style.ink)
            }
            .uiText(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, metrics.step(2))
            .padding(.vertical, metrics.unit / 2)
            .modifier(ChipOrnament(style: style, metrics: metrics, tone: tone, shape: shape, treatment: treatment))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
        }
    }
}

/// A chip's box: the skin's `chip` recipe where the theme has one (the words in the recipe's ink, the tone on the glyph only), else the
/// rule under the words in the tone's colour (``StatusTreatment/ruled``), or the outline it had before 0.29.0.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
private struct ChipOrnament: ViewModifier {
    let style: ChartStyle
    let metrics: SwissMetrics
    let tone: ChipTone
    let shape: ChipShape
    let treatment: StatusTreatment

    func body(content: Content) -> some View {
        if let recipe = style.theme.surfaces?.recipes[.chip]?[.rest] {
            content
                .padding(recipe.edgeDepth)
                .foregroundStyle(SkinColours(theme: style.theme, dark: style.appearance == .dark).color(recipe.ink))
                .background { RecipeBackground(recipe: recipe, theme: style.theme, dark: style.appearance == .dark) }
        } else if treatment == .ruled {
            content
                .padding(.bottom, metrics.unit / 2)
                .overlay(alignment: .bottom) { Rectangle().fill(tone.outline(in: style)).frame(height: metrics.chipOutline) }
        } else {
            content.overlay(shape.shape(metrics).strokeBorder(tone.outline(in: style), lineWidth: metrics.chipOutline))
        }
    }
}

/// A banner's box: the skin's `banner` recipe where the theme has one, with a bar down its leading edge in the status's fill (the glyph and the
/// words say the status; the bar is for the eye); else a rule across the top in the status's fill on the surface (``StatusTreatment/ruled``), or the solid fill it had before 0.29.0.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
private struct BannerOrnament: ViewModifier {
    let style: ChartStyle
    let metrics: SwissMetrics
    let fill: Color
    let treatment: StatusTreatment

    func body(content: Content) -> some View {
        if let recipe = style.theme.surfaces?.recipes[.banner]?[.rest] {
            let dark = style.appearance == .dark
            content
                .padding(recipe.edgeDepth)
                .foregroundStyle(SkinColours(theme: style.theme, dark: dark).color(recipe.ink))
                .background { RecipeBackground(recipe: recipe, theme: style.theme, dark: dark) }
                .overlay(alignment: .leading) { Rectangle().fill(fill).frame(width: metrics.step(1) / 2).padding(.leading, 3).padding(.vertical, 6) }
        } else if treatment == .ruled {
            content
                .background(style.surface, in: metrics.containerShape)
                .overlay(alignment: .top) { Rectangle().fill(fill).frame(height: metrics.sectionRule) }
        } else {
            content.background(fill, in: metrics.controlShape)
        }
    }
}

/// A status banner: a solid fill in the status's role, a glyph and the words, with text measured to read on the fill in the
/// appearance it is drawn in (``StatusBannerStyle``).
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
public struct StatusBanner: View {
    private let kind: StatusKind
    private let text: String
    private let treatment: StatusTreatment

    /// Creates a banner.
    ///
    /// - Parameters:
    ///   - kind: The status.
    ///   - text: The words that say it, such as "Healthy, 100% passing".
    ///   - treatment: ``StatusTreatment/ruled`` (the default): a rule in the status colour across the top, the words in ink on the surface.
    ///     ``StatusTreatment/classic``: the solid status fill, as before 0.29.0. A skinned theme draws its own recipe either way.
    public init(_ kind: StatusKind, text: String, treatment: StatusTreatment = .ruled) {
        self.treatment = treatment
        self.kind = kind
        self.text = text
    }

    /// The banner.
    public var body: some View {
        ChartStyleReader { style in
            let metrics = SwissMetrics(theme: style.theme)
            let resolved = StatusBannerStyle.resolve(kind, style: style)
            // on a skin's own banner the words are in the recipe's ink (the status fill is only the bar); elsewhere they are measured to read on the fill
            let words = style.theme.surfaces?.recipes[.banner]?[.rest]
                .map { SkinColours(theme: style.theme, dark: style.appearance == .dark).color($0.ink) }
                ?? (treatment == .ruled ? style.ink : resolved.text.color)
            HStack(spacing: metrics.step(2)) {
                Image(systemName: kind.glyph).foregroundStyle(words).accessibilityHidden(true)
                Text(text).uiText(.heading, ink: .custom(words))
                Spacer(minLength: 0)
            }
            .padding(.horizontal, metrics.step(3))
            .padding(.vertical, metrics.step(2))
            .padding(.top, treatment == .ruled && style.theme.surfaces?.recipes[.banner] == nil ? metrics.sectionRule : 0)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(BannerOrnament(style: style, metrics: metrics, fill: resolved.fill.color, treatment: treatment))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text)
        }
    }
}
#endif
