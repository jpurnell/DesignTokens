#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// Writes a set of print tokens as JSON and as CSS for the web's paged media.
///
/// Both are deterministic: the same tokens give the same bytes. They are not written by ``Generator`` (which makes the files in
/// `Generated/`), so no generated file changes with this release; a caller writes them where it wants them.
public enum PrintTokensEmitter {
    /// The tokens as JSON, with sorted keys and a trailing newline. Besides the tokens it carries `grayscaleInks`, the grayscale
    /// form of ``PrintTokens/inks``, so a reader that cannot compute a luminance has them.
    public static func json(_ tokens: PrintTokens) throws -> String {
        struct Document: Encodable {
            var themeID: String
            var inks: PrintInks
            var grayscaleInks: PrintInks
            var type: PrintTypeScale
            var rules: PrintRules
            var grids: PerClass<PrintPageGridTokens>
            var bleed: PrintBleedTokens
            var images: ImageTokens
            var paperClasses: [PaperClassDefinition]
        }
        let document = Document(themeID: tokens.themeID, inks: tokens.inks, grayscaleInks: tokens.inks.grayscale(), type: tokens.type,
                                rules: tokens.rules, grids: tokens.grids, bleed: tokens.bleed, images: tokens.images,
                                paperClasses: tokens.paperClasses)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        return String(decoding: try encoder.encode(document), as: UTF8.self) + "\n"
    }

    /// The tokens as a stylesheet: custom properties for the inks, rules and type sizes, and `@page` rules for the margins.
    ///
    /// `@page` is the default (standard) margin; `@page compact` and `@page large` are named pages, used with `page: compact`
    /// or `page: large` on the element that starts the page.
    public static func css(_ tokens: PrintTokens) -> String {
        let inks = tokens.inks
        var lines: [String] = ["/* DesignTokens \(DesignTokens.version): print tokens for \(tokens.themeID). Generated; do not edit. */", ":root {"]
        func property(_ name: String, _ value: String) { lines.append("  --print-\(name): \(value);") }
        func points(_ value: Double) -> String { number(value) + "pt" }
        for (name, ink) in [("paper", inks.paper), ("text", inks.text), ("secondary-text", inks.secondaryText), ("rule", inks.rule),
                            ("fill", inks.fill), ("emphasis", inks.emphasis), ("positive", inks.positive),
                            ("negative", inks.negative), ("warning", inks.warning), ("positive-fill", inks.positiveFill),
                            ("negative-fill", inks.negativeFill), ("warning-fill", inks.warningFill)] {
            property(name, ink.hex)
        }
        for (index, ink) in inks.series.enumerated() { property("series-\(index + 1)", ink.hex) }
        property("hairline", points(tokens.rules.hairline.standard))
        property("hairline-compact", points(tokens.rules.hairline.compact))
        property("hairline-large", points(tokens.rules.hairline.large))
        property("section-rule", points(tokens.rules.section))
        property("page-rule", points(tokens.rules.page))
        for role in TypeStyle.allCases {
            for name in PaperClassName.allCases {
                property("\(role.name)-size-\(name.rawValue)", points(tokens.type.style(role, for: name).size))
            }
        }
        property("gutter", points(tokens.grids.standard.gutter))
        property("bleed", points(tokens.bleed.bleed))
        lines.append("}")
        lines.append("@page {\n  margin: \(points(tokens.grids.standard.margins.top));\n}")
        lines.append("@page compact {\n  margin: \(points(tokens.grids.compact.margins.top));\n}")
        lines.append("@page large {\n  margin: \(points(tokens.grids.large.margins.top));\n}")
        return lines.joined(separator: "\n") + "\n"
    }

    /// A number with at most three decimals and no trailing zeros, independent of the locale.
    static func number(_ value: Double) -> String {
        let rounded = (value * 1000).rounded() / 1000
        if rounded == rounded.rounded(), abs(rounded) < 1e15 { return String(Int64(rounded)) }
        return String(rounded)
    }
}
