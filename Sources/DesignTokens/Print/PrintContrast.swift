#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// What a ``ContrastPair`` promises. Open: a kind may be added in a minor release.
public enum ContrastKind: String, Sendable, Hashable, Codable, CaseIterable {
    /// Body text on the paper: at least 7:1.
    case bodyText
    /// Other text, or text on a fill: at least 4.5:1.
    case text
    /// A rule or a mark: at least 3:1 (the WCAG non-text ratio).
    case nonText
    /// Two neighbouring series, measured against each other: at least 1.5:1, so they stay two in grayscale.
    case grayscaleSeparation
    /// The total ink of a fill by the naive CMYK formula: at most 2.4 (240%). The one kind with an upper bound.
    case totalInk
}

/// A foreground and a background the tokens promise a ratio for.
///
/// `PrintTokens.pairs` lists every one; the documentation table is generated from the same list and one test walks it for every
/// theme in both ink modes. For ``ContrastKind/totalInk`` the background is the paper and only the foreground is measured.
public struct ContrastPair: Sendable, Hashable, Codable {
    /// A name unique within a set of tokens, such as `"text on paper"`, that identifies the pair in a finding.
    public var name: String
    /// The foreground (the ink).
    public var foreground: ColorValue
    /// The background it is drawn on, opaque.
    public var background: ColorValue
    /// What the pair promises.
    public var kind: ContrastKind
    /// The ratio it needs (at most this, for ``ContrastKind/totalInk``).
    public var required: Double

    /// Creates a pair.
    public init(name: String, foreground: ColorValue, background: ColorValue, kind: ContrastKind, required: Double) {
        self.name = name
        self.foreground = foreground
        self.background = background
        self.kind = kind
        self.required = required
    }

    /// The measured WCAG contrast ratio (1 to 21) between the two colours, or the foreground's total ink for
    /// ``ContrastKind/totalInk``. Unrounded.
    public var measured: Double {
        switch kind {
        case .totalInk: PrintInks.totalInk(of: foreground)
        case .bodyText, .text, .nonText, .grayscaleSeparation: Contrast.ratio(foreground.rgb, background.rgb)
        }
    }

    /// Whether the measured value meets the requirement; a pair that sits exactly on it passes.
    public var passes: Bool {
        switch kind {
        case .totalInk: measured <= required
        case .bodyText, .text, .nonText, .grayscaleSeparation: measured >= required
        }
    }
}

/// A pair that fell short, in one ink mode.
public struct ContrastFinding: Sendable, Hashable, Codable {
    /// The pair's name.
    public var name: String
    /// The ink mode it was measured in.
    public var mode: PrintInkMode
    /// What the pair promises.
    public var kind: ContrastKind
    /// The ratio it needs.
    public var required: Double
    /// The ratio it measured.
    public var measured: Double

    /// Creates a finding.
    public init(name: String, mode: PrintInkMode, kind: ContrastKind, required: Double, measured: Double) {
        self.name = name
        self.mode = mode
        self.kind = kind
        self.required = required
        self.measured = measured
    }
}

/// Why a set of print tokens was refused. Open.
public enum PrintTokenError: Error, Sendable, Hashable {
    /// One or more pairs fall short, in colour, in grayscale, or both.
    case contrast([ContrastFinding])
    /// A value is out of range, or an override names something that does not exist; one reason each.
    case invalid([String])
}

/// Checks a set of print tokens against the promises they make.
public enum PrintTokenValidator {
    /// Every pair that falls short, in both ink modes. Empty when the tokens keep their promises.
    public static func check(_ tokens: PrintTokens) -> [ContrastFinding] {
        PrintInkMode.allCases.flatMap { check(tokens, mode: $0) }
    }

    /// Every pair that falls short in one ink mode.
    public static func check(_ tokens: PrintTokens, mode: PrintInkMode) -> [ContrastFinding] {
        tokens.pairs(in: mode).filter { !$0.passes }.map {
            ContrastFinding(name: $0.name, mode: mode, kind: $0.kind, required: $0.required, measured: $0.measured)
        }
    }

    /// Every value that is out of range, one reason each: a size under the 8 pt floor, a rule under 0.5 pt, a grid that leaves
    /// no content on the narrowest sheet of its class, a resolution policy that contradicts itself, an aspect that is not a
    /// positive number. Empty when the structure is sound.
    public static func structure(_ tokens: PrintTokens) -> [String] {
        var problems: [String] = []
        for role in TypeStyle.allCases {
            for name in PaperClassName.allCases {
                let style = tokens.type.style(role, for: name)
                if !(style.size >= PrintTypeScale.minimumSize) {
                    problems.append("type \(role.name) on \(name.rawValue) is \(style.size) pt, under the \(PrintTypeScale.minimumSize) pt floor")
                }
            }
        }
        for name in PaperClassName.allCases {
            let hairline = tokens.rules.hairline[name]
            if !(hairline >= PrintRules.minimumDrawn) {
                problems.append("hairline on \(name.rawValue) is \(hairline) pt, under the \(PrintRules.minimumDrawn) pt minimum")
            }
            problems.append(contentsOf: grid(tokens.grids[name], named: name))
        }
        if !(tokens.rules.section >= PrintRules.minimumDrawn) { problems.append("section rule is under \(PrintRules.minimumDrawn) pt") }
        if !(tokens.rules.page >= PrintRules.minimumDrawn) { problems.append("page rule is under \(PrintRules.minimumDrawn) pt") }
        let images = tokens.images
        if images.minimumDPI < 1 { problems.append("minimumDPI \(images.minimumDPI) is under 1") }
        if images.minimumDPI > images.targetDPI {
            problems.append("minimumDPI \(images.minimumDPI) is above targetDPI \(images.targetDPI)")
        }
        if !(images.maxCropFraction >= 0 && images.maxCropFraction < 1) {
            problems.append("maxCropFraction \(images.maxCropFraction) is outside 0 to under 1")
        }
        if !(images.jpegQuality > 0 && images.jpegQuality <= 1) { problems.append("jpegQuality \(images.jpegQuality) is outside over 0 to 1") }
        for (name, ratio) in images.aspects.sorted(by: { $0.key < $1.key }) where !(ratio.isFinite && ratio > 0) {
            problems.append("aspect \(name) is \(ratio), not a positive number")
        }
        let bleed = tokens.bleed
        for (name, value) in [("bleed", bleed.bleed), ("cropMarkLength", bleed.cropMarkLength), ("cropMarkOffset", bleed.cropMarkOffset),
                              ("cropMarkWeight", bleed.cropMarkWeight)] where !(value.isFinite && value >= 0) {
            problems.append("\(name) is \(value), not a length of at least 0")
        }
        return problems
    }

    private static func grid(_ grid: PrintPageGridTokens, named name: PaperClassName) -> [String] {
        var problems: [String] = []
        let label = name.rawValue
        if grid.columns < 1 { problems.append("grid \(label) has \(grid.columns) columns") }
        if !(grid.gutter.isFinite && grid.gutter >= 0) { problems.append("grid \(label) gutter \(grid.gutter) is not a length of at least 0") }
        if !(grid.baseline.isFinite && grid.baseline > 0) { problems.append("grid \(label) baseline \(grid.baseline) is not over 0") }
        let m = grid.margins
        if !([m.top, m.bottom, m.leading, m.trailing].allSatisfy { $0.isFinite && $0 >= 0 }) {
            problems.append("grid \(label) has a margin that is not a length of at least 0")
        }
        guard grid.columns >= 1, grid.gutter.isFinite, m.leading.isFinite, m.trailing.isFinite else { return problems }
        let narrowest = name.smallestShortEdge
        let room = narrowest - m.leading - m.trailing - Double(grid.columns - 1) * grid.gutter
        if !(room > 0) { problems.append("grid \(label) leaves no room for a column on a sheet \(narrowest) pt wide") }
        return problems
    }
}
