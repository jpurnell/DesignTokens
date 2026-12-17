#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// Print as a design target: the values of a theme for paper, with guarantees.
///
/// `PrintTokens` is *derived* from a ``Theme`` by ``make(for:overrides:)``, with a validated override table, and adds nothing to
/// ``Theme`` or ``Structure``, so no theme's wire format and no generated file changes. It holds data and guarantees, in points:
///
/// - ``inks``: paper-safe light inks whose pairs hold their contrast (see ``pairs``), in colour and in grayscale;
/// - ``type``: a type scale in points for each paper class, never under 8 pt;
/// - ``rules``, ``grids`` and ``bleed``: rule weights, margins, gutters, the baseline unit, and bleed and crop geometry;
/// - ``images``: aspect ratios, sizes in grid columns, positions, fit and crop, resolution policy and captions;
/// - ``paperClasses``: the three paper classes as data.
///
/// The print kit holds the mechanism (paper, pagination, templates) and maps these values to its own types in an adapter, so the
/// kit does not depend on this package.
///
/// ```swift
/// let tokens = try PrintTokens.make(for: .swiss)
/// let grid = tokens.grid(for: .a4)
/// let width = tokens.images.sizes["half"]?.width(on: .a4, grid: grid, bleed: tokens.bleed.bleed, bleedOn: false)   // 235.64 pt
/// ```
///
/// Colour is sRGB. There is no CMYK conversion or PDF/X; inks are chosen so a naive conversion stays sane, and fills are held under
/// 240% total ink.
public struct PrintTokens: Sendable, Hashable, Codable {
    /// The id of the theme these were derived from.
    public var themeID: String
    /// The inks in colour; ``inks(for:)`` gives the grayscale set.
    public var inks: PrintInks
    /// The type scale, in points.
    public var type: PrintTypeScale
    /// The rule weights.
    public var rules: PrintRules
    /// The page grid for each paper class.
    public var grids: PerClass<PrintPageGridTokens>
    /// Bleed and crop-mark geometry.
    public var bleed: PrintBleedTokens
    /// The image tokens.
    public var images: ImageTokens
    /// The three paper classes, smallest first.
    public var paperClasses: [PaperClassDefinition]

    /// Creates tokens from their parts, unvalidated; ``make(for:overrides:)`` is how a validated set is made.
    public init(themeID: String, inks: PrintInks, type: PrintTypeScale, rules: PrintRules, grids: PerClass<PrintPageGridTokens>,
                bleed: PrintBleedTokens, images: ImageTokens, paperClasses: [PaperClassDefinition] = PaperClassDefinition.all) {
        self.themeID = themeID
        self.inks = inks
        self.type = type
        self.rules = rules
        self.grids = grids
        self.bleed = bleed
        self.images = images
        self.paperClasses = paperClasses
    }

    /// The inks in an ink mode.
    public func inks(for mode: PrintInkMode) -> PrintInks {
        switch mode {
        case .colour: inks
        case .grayscale: inks.grayscale()
        }
    }

    /// The grid for a sheet of paper.
    public func grid(for paper: PrintPaperSize) -> PrintPageGridTokens {
        grids[paper.paperClass]
    }

    /// Every foreground and background the tokens promise a ratio for, in colour.
    public var pairs: [ContrastPair] { pairs(in: .colour) }

    /// Every pair, measured on the inks of a mode.
    ///
    /// Body text is 7:1 on the paper; secondary text and any text on a fill is 4.5:1; a rule or a chart mark is 3:1; neighbouring
    /// series are 1.5:1 from each other (so they stay two in grayscale); an overlaid caption is 4.5:1 on its scrim over white
    /// paper; and a fill's total ink is at most 2.4.
    public func pairs(in mode: PrintInkMode) -> [ContrastPair] {
        let set = inks(for: mode)
        var result: [ContrastPair] = []
        func add(_ name: String, _ foreground: ColorValue, _ background: ColorValue, _ kind: ContrastKind, _ required: Double) {
            result.append(ContrastPair(name: name, foreground: foreground, background: background, kind: kind, required: required))
        }
        add("text on paper", set.text, set.paper, .bodyText, PrintContrastRequirement.bodyText)
        add("secondaryText on paper", set.secondaryText, set.paper, .text, PrintContrastRequirement.text)
        add("text on fill", set.text, set.fill, .text, PrintContrastRequirement.text)
        add("secondaryText on fill", set.secondaryText, set.fill, .text, PrintContrastRequirement.text)
        add("emphasis on paper", set.emphasis, set.paper, .text, PrintContrastRequirement.text)
        add("emphasis on fill", set.emphasis, set.fill, .text, PrintContrastRequirement.text)
        add("rule on paper", set.rule, set.paper, .nonText, PrintContrastRequirement.nonText)
        for (name, ink, fill, fillName) in [("positive", set.positive, set.positiveFill, "positiveFill"),
                                            ("negative", set.negative, set.negativeFill, "negativeFill"),
                                            ("warning", set.warning, set.warningFill, "warningFill")] {
            add("\(name) on paper", ink, set.paper, .text, PrintContrastRequirement.text)
            add("\(name) on \(fillName)", ink, fill, .text, PrintContrastRequirement.text)
        }
        for (index, series) in set.series.enumerated() {
            add("series \(index + 1) on paper", series, set.paper, .nonText, PrintContrastRequirement.nonText)
        }
        for index in set.series.indices.dropLast() {
            add("series \(index + 1) and \(index + 2) apart", set.series[index], set.series[index + 1], .grayscaleSeparation,
                PrintContrastRequirement.seriesSeparation)
        }
        add("onScrim on scrim", set.onScrim, ThemeValidator.resolved(set.scrim, over: set.paper), .text, PrintContrastRequirement.text)
        for (name, fill) in [("fill", set.fill), ("positiveFill", set.positiveFill), ("negativeFill", set.negativeFill),
                             ("warningFill", set.warningFill)] {
            add("\(name) total ink", fill, set.paper, .totalInk, PrintContrastRequirement.totalInk)
        }
        return result
    }

    /// Derives print tokens from a theme, applies the overrides and validates the result.
    ///
    /// The derivation is a pure function of the theme and the overrides: the same input gives equal tokens, with no clock, no
    /// locale and no randomness.
    ///
    /// - Parameters:
    ///   - theme: The theme whose face, weights, accent, status and series colours the print tokens follow.
    ///   - overrides: Values to pin instead of deriving.
    /// - Throws: ``PrintTokenError/invalid(_:)`` when a value is out of range or an override names something that does not
    ///   exist; ``PrintTokenError/contrast(_:)`` when a pair falls short in colour or in grayscale, naming each.
    public static func make(for theme: Theme, overrides: PrintOverrides = .none) throws -> PrintTokens {
        var problems = overrides.unknownNames()
        let type = PrintDerivation.typeScale(theme: theme, overrides: overrides.type)
        let tokens = PrintTokens(
            themeID: theme.id,
            inks: PrintDerivation.inks(theme: theme, overrides: overrides.inks),
            type: type,
            rules: PrintDerivation.rules(theme: theme, overrides: overrides.rules),
            grids: PrintDerivation.grids(type: type, overrides: overrides.grids),
            bleed: overrides.bleed ?? .standard,
            images: PrintDerivation.images(overrides: overrides.images))
        problems.append(contentsOf: PrintTokenValidator.structure(tokens))
        guard problems.isEmpty else { throw PrintTokenError.invalid(problems) }
        let findings = PrintTokenValidator.check(tokens)
        guard findings.isEmpty else { throw PrintTokenError.contrast(findings) }
        return tokens
    }
}

/// The ratios the pairs hold, in one place.
enum PrintContrastRequirement {
    /// Body text on the paper.
    static let bodyText = 7.0
    /// Secondary text, and any text on a fill.
    static let text = 4.5
    /// A rule or a mark: the WCAG non-text ratio.
    static let nonText = 3.0
    /// Neighbouring series, against each other.
    static let seriesSeparation = 1.5
    /// A fill's total ink, at most.
    static let totalInk = 2.4
    /// The margin the derivation aims past a requirement by, so rounding to 8-bit channels (and to grey) cannot drop under it.
    static let headroom = 1.03
}

extension PrintOverrides {
    /// The names in the table that are not a paper class or a type role, one message each.
    func unknownNames() -> [String] {
        var problems: [String] = []
        let classNames = Set(PaperClassName.allCases.map(\.rawValue))
        for key in grids.keys.sorted() where !classNames.contains(key) {
            problems.append("grid override names an unknown paper class: \(key)")
        }
        let roles = Set(TypeStyle.allCases.map(\.name))
        for key in type.sizes.keys.sorted() where !roles.contains(key) {
            problems.append("type override names an unknown role: \(key)")
        }
        if let quality = images.jpegQuality, !(quality > 0 && quality <= 1) {
            problems.append("jpegQuality override \(quality) is outside over 0 to 1")
        }
        return problems
    }
}
