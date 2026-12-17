#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The derivation of print tokens from a theme: pure functions, no clock, no locale, no randomness.
enum PrintDerivation {
    // MARK: Inks

    /// The relative luminances the series are moved to, repeating every four: far enough apart that neighbours stay two in
    /// grayscale, none lighter than a 3:1 mark on white allows (luminance 0.30).
    static let seriesLuminances = [0.26, 0.07, 0.19, 0.035]

    /// The lightest a neutral fill is allowed to be darker than: luminance 0.90, so text holds 4.5:1 on it.
    static let fillLuminance = 0.90

    /// The luminance a status tint is lightened to (a tint a status ink still holds 4.5:1 on).
    static let statusFillLuminance = 0.84

    static func inks(theme: Theme, overrides: PrintInkOverrides) -> PrintInks {
        let palette = theme.palette
        let headroom = PrintContrastRequirement.headroom
        let paper = overrides.paper ?? ColorValue(RGB(rgb: 0xFFFFFF))
        let fill = overrides.fill ?? ColorValue(PrintColour.atLeastLuminance(palette.surface.light.rgb, fillLuminance))
        let onPaperAndFill: [PrintColour.Constraint] = [
            (paper.rgb, PrintContrastRequirement.text * headroom), (fill.rgb, PrintContrastRequirement.text * headroom),
        ]
        let text = overrides.text ?? ColorValue(PrintColour.darkened(
            palette.ink.light.rgb,
            toMeet: [(paper.rgb, PrintContrastRequirement.bodyText * headroom), (fill.rgb, PrintContrastRequirement.text * headroom)]))
        let secondary = overrides.secondaryText ?? ColorValue(PrintColour.darkened(palette.secondaryInk.light.rgb, toMeet: onPaperAndFill))
        let rule = overrides.rule ?? ColorValue(PrintColour.darkened(
            palette.rule.light.rgb, toMeet: [(paper.rgb, PrintContrastRequirement.nonText * headroom)]))
        let emphasis = overrides.emphasis ?? ColorValue(PrintColour.darkened(palette.accent.light.rgb, toMeet: onPaperAndFill))

        func status(_ source: Adaptive, ink: ColorValue?, fill tint: ColorValue?) -> (ink: ColorValue, fill: ColorValue) {
            let fillValue = tint ?? ColorValue(PrintColour.atLeastLuminance(source.light.rgb, statusFillLuminance))
            let inkValue = ink ?? ColorValue(PrintColour.darkened(
                source.light.rgb,
                toMeet: [(paper.rgb, PrintContrastRequirement.text * headroom), (fillValue.rgb, PrintContrastRequirement.text * headroom)]))
            return (inkValue, fillValue)
        }
        let positive = status(palette.positive, ink: overrides.positive, fill: overrides.positiveFill)
        let negative = status(palette.negative, ink: overrides.negative, fill: overrides.negativeFill)
        let warning = status(palette.warning, ink: overrides.warning, fill: overrides.warningFill)

        // A skin has one or two series; print always has eight, the rest from the chart palette.
        let sources = palette.series.map { $0.color.light.rgb } + Palette.series.dropFirst(palette.series.count)
        let series = overrides.series ?? sources.enumerated().map { index, source in
            let level = seriesLuminances[index % seriesLuminances.count]
            let moved = PrintColour.moved(source, toLuminance: level)
            return ColorValue(PrintColour.darkened(moved, toMeet: [(paper.rgb, PrintContrastRequirement.nonText * headroom)]))
        }
        let scrim = overrides.scrim ?? ColorValue(text.rgb, alpha: PrintInks.scrimOpacity)
        let onScrim = overrides.onScrim ?? paper
        return PrintInks(paper: paper, text: text, secondaryText: secondary, rule: rule, fill: fill, emphasis: emphasis,
                         positive: positive.ink, negative: negative.ink, warning: warning.ink, positiveFill: positive.fill,
                         negativeFill: negative.fill, warningFill: warning.fill, series: series, scrim: scrim, onScrim: onScrim)
    }

    // MARK: Type

    static func typeScale(theme: Theme, overrides: PrintTypeOverrides) -> PrintTypeScale {
        func styles(_ role: TypeStyle) -> PerClass<PrintTextStyle> {
            let spec = theme.structure.type.spec(for: role)
            let sizes = overrides.sizes[role.name] ?? PrintTypeScale.authoredSizes(for: role)
            return sizes.map { PrintTypeScale.style(from: spec, role: role, size: $0) }
        }
        return PrintTypeScale(label: styles(.label), caption: styles(.caption), body: styles(.body), heading: styles(.heading),
                              title: styles(.title), display: styles(.display))
    }

    // MARK: Rules

    static func rules(theme: Theme, overrides: PrintRuleOverrides) -> PrintRules {
        let section = theme.structure.rules.section
        let page = theme.structure.rules.page
        return PrintRules(
            hairline: overrides.hairline ?? PerClass(compact: 1, standard: 0.5, large: 1),
            section: overrides.section ?? (section.isFinite ? min(max(section, 2), 4) : 3),
            page: overrides.page ?? (page.isFinite ? min(max(page, 6), 12) : 8))
    }

    // MARK: Grids

    static func grids(type: PrintTypeScale, overrides: [String: PrintGridOverride]) -> PerClass<PrintPageGridTokens> {
        func grid(_ name: PaperClassName, columns: Int, margin: Double) -> PrintPageGridTokens {
            let pinned = overrides[name.rawValue]
            let margin = pinned?.margin ?? margin
            return PrintPageGridTokens(columns: pinned?.columns ?? columns, gutter: pinned?.gutter ?? Double(Grid.gutter),
                                       margins: PrintMargins(all: margin), baseline: type.body[name].leading)
        }
        return PerClass(compact: grid(.compact, columns: 6, margin: 36), standard: grid(.standard, columns: 12, margin: 54),
                        large: grid(.large, columns: 12, margin: 72))
    }

    // MARK: Images

    static func images(overrides: PrintImageOverrides) -> ImageTokens {
        var tokens = ImageTokens.standard
        if let value = overrides.targetDPI { tokens.targetDPI = value }
        if let value = overrides.minimumDPI { tokens.minimumDPI = value }
        if let value = overrides.minimumDPIAction { tokens.minimumDPIAction = value }
        if let value = overrides.maxCropFraction { tokens.maxCropFraction = value }
        if let value = overrides.jpegQuality { tokens.jpegQuality = value }
        for (name, ratio) in overrides.aspects { tokens.aspects[name] = ratio }
        return tokens
    }
}
