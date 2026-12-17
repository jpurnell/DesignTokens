/// The inks an adopter pins instead of deriving. A `nil` ink is derived from the theme.
public struct PrintInkOverrides: Sendable, Hashable, Codable {
    /// The paper; white when `nil`.
    public var paper: ColorValue?
    /// Body text.
    public var text: ColorValue?
    /// Secondary text.
    public var secondaryText: ColorValue?
    /// Rules and borders.
    public var rule: ColorValue?
    /// The neutral fill.
    public var fill: ColorValue?
    /// The accent.
    public var emphasis: ColorValue?
    /// Positive status.
    public var positive: ColorValue?
    /// Negative status.
    public var negative: ColorValue?
    /// Warning status.
    public var warning: ColorValue?
    /// The tint behind a positive status.
    public var positiveFill: ColorValue?
    /// The tint behind a negative status.
    public var negativeFill: ColorValue?
    /// The tint behind a warning status.
    public var warningFill: ColorValue?
    /// The chart series, replacing all of them.
    public var series: [ColorValue]?
    /// The caption scrim.
    public var scrim: ColorValue?
    /// The caption ink on the scrim.
    public var onScrim: ColorValue?

    /// Creates an override set with nothing pinned.
    public init() {}
}

/// Type sizes an adopter pins, by role name (`label`, `caption`, `body`, `heading`, `title`, `display`).
public struct PrintTypeOverrides: Sendable, Hashable, Codable {
    /// The size in points for a role on each class; the leading follows.
    public var sizes: [String: PerClass<Double>] = [:]

    /// Creates an override set with nothing pinned.
    public init() {}
}

/// Rule weights an adopter pins.
public struct PrintRuleOverrides: Sendable, Hashable, Codable {
    /// The hairline for each class.
    public var hairline: PerClass<Double>?
    /// The section rule.
    public var section: Double?
    /// The page rule.
    public var page: Double?

    /// Creates an override set with nothing pinned.
    public init() {}
}

/// A grid an adopter pins for one class. A `nil` field is derived.
public struct PrintGridOverride: Sendable, Hashable, Codable {
    /// The number of columns.
    public var columns: Int?
    /// The gutter in points.
    public var gutter: Double?
    /// One margin for every side, in points.
    public var margin: Double?

    /// Creates a grid override.
    public init(columns: Int? = nil, gutter: Double? = nil, margin: Double? = nil) {
        self.columns = columns
        self.gutter = gutter
        self.margin = margin
    }
}

/// Image values an adopter pins.
public struct PrintImageOverrides: Sendable, Hashable, Codable {
    /// The target resolution.
    public var targetDPI: Int?
    /// The minimum resolution.
    public var minimumDPI: Int?
    /// What happens under the minimum.
    public var minimumDPIAction: MinimumDPIAction?
    /// The crop cap.
    public var maxCropFraction: Double?
    /// The JPEG quality.
    public var jpegQuality: Double?
    /// Aspects to add or replace, by name, width over height.
    public var aspects: [String: Double] = [:]

    /// Creates an override set with nothing pinned.
    public init() {}
}

/// The override table: what an adopter pins instead of deriving, with a validated result.
///
/// An override beats the derived value, and whatever depends on it follows (the baseline follows an overridden body size). The
/// result is validated like any other: an override that fails a contrast pair or leaves the structure unsound is refused, with the
/// pair named, and never silently corrected. A house style that must differ from its theme in print states it here, and the theme's
/// wire format does not change.
public struct PrintOverrides: Sendable, Hashable, Codable {
    /// Inks.
    public var inks = PrintInkOverrides()
    /// Type sizes.
    public var type = PrintTypeOverrides()
    /// Rule weights.
    public var rules = PrintRuleOverrides()
    /// Grids, by class name (`compact`, `standard`, `large`).
    public var grids: [String: PrintGridOverride] = [:]
    /// Bleed and crop marks, replacing the default.
    public var bleed: PrintBleedTokens?
    /// Image values.
    public var images = PrintImageOverrides()

    /// Creates an override table with nothing pinned.
    public init() {}

    /// The table with nothing pinned.
    public static let none = PrintOverrides()
}
