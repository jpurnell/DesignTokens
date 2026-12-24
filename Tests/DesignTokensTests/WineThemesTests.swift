import Foundation
import Testing
@testable import DesignTokens

/// The six wine themes (1.5.0): a host application's looks, brought into the package unchanged.
///
/// **Every expected value here is the host application's**, copied from its `WinePalette.swift` and its asset catalog at its commit
/// `384a0ef` (2026-12-24), before these themes existed. Nothing is read back from the code under test. A value that differs is a
/// visual change to that application, which this release must not make.
@Suite("Wine themes")
struct WineThemesTests {
    /// light, dark, light increased, dark increased; "-" where a slot is empty.
    private static func slots(_ a: Adaptive) -> [String] {
        [a.light.hex, a.dark?.hex ?? "-", a.lightIncreased?.hex ?? "-", a.darkIncreased?.hex ?? "-"]
    }

    private struct Fixture: Sendable {
        let id: String
        let name: String
        let accent: [String]
        let accentP3: Bool
        let scale: [String]
        /// The gauge's pale end, light and dark, as 8-bit hex with alpha: the application's opacity (0.3, 0.4 or 0.5) times 255,
        /// rounded half up (76.5 is 0x4D, 102 is 0x66, 127.5 is 0x80), which is the precision a colour value holds.
        let gauge: (String, String)
        let heatLight: [String]
        let heatDark: [String]
    }

    private static let fixtures: [Fixture] = [
        Fixture(id: "wine-red", name: "Red Wine", accent: ["#8B0010", "#F54458", "#6E000C", "#FF8A94"], accentP3: true,
                scale: ["#007A64", "#26B595", "#005C4B", "#5EE0C0"], gauge: ("#0088FF4D", "#0091FF4D"),
                heatLight: ["#78C2CD", "#3C9E99", "#007A64"], heatDark: ["#08616B", "#14938D", "#4FCAA8"]),
        Fixture(id: "wine-champagne", name: "Champagne", accent: ["#7A5C00", "#D9B850", "#5C4500", "#F0D987"], accentP3: false,
                scale: ["#6E5400", "#C9A43A", "#4D3A00", "#E8CC70"], gauge: ("#FED32B4D", "#FED32B4D"),
                heatLight: ["#CDB25D", "#AA8722", "#795700"], heatDark: ["#695123", "#A88831", "#EACB6C"]),
        Fixture(id: "wine-sauterne", name: "Sauterne", accent: ["#8A4A14", "#E0A060", "#6B3608", "#F5C08A"], accentP3: false,
                scale: ["#8F4E10", "#D08A3E", "#683606", "#F0B070"], gauge: ("#F8A44280", "#F8A44280"),
                heatLight: ["#D8A266", "#C17938", "#8D4917"], heatDark: ["#774C32", "#B37238", "#F2B772"]),
        Fixture(id: "wine-rose", name: "Rosé", accent: ["#A8324A", "#FF8FA3", "#851F35", "#FFB8C4"], accentP3: false,
                scale: ["#8B0010", "#F54458", "#6E000C", "#FF8A94"], gauge: ("#F27A6966", "#F27A6966"),
                heatLight: ["#DB99A2", "#D05A6E", "#9A1C32"], heatDark: ["#873E42", "#CC566B", "#FBAFBC"]),
        Fixture(id: "wine-monochrome", name: "Monochrome", accent: ["#000000", "#FFFFFF", "#000000", "#FFFFFF"], accentP3: false,
                scale: ["#3A3A3C", "#D1D1D6", "#1C1C1E", "#F2F2F7"], gauge: ("#8E8E934D", "#8E8E934D"),
                heatLight: ["#AEAEAE", "#868686", "#585858"], heatDark: ["#585858", "#868686", "#CECECE"]),
        Fixture(id: "wine-system", name: "System", accent: ["#0062D9", "#0091FF", "#004BB0", "#5CB8FF"], accentP3: false,
                scale: ["#0058C4", "#5AA9FF", "#00439E", "#8CC8FF"], gauge: ("#0088FF4D", "#0091FF4D"),
                heatLight: ["#89BAE4", "#3E89D7", "#004FB1"], heatDark: ["#265496", "#3E89D7", "#94D3FF"]),
    ]

    /// The wine types: name, sRGB light and dark, and the asset's Display P3 light and dark components.
    private static let wines: [(String, String, String, [Double], [Double])] = [
        ("redWine", "#8B0010", "#CC0032", [0.498, 0.000, 0.090], [0.732, 0.097, 0.218]),
        ("Rosé", "#F27A69", "#F27A69", [0.890, 0.503, 0.435], [0.890, 0.503, 0.435]),
        ("Sparkling", "#99CF89", "#99CF89", [0.645, 0.804, 0.565], [0.645, 0.804, 0.565]),
        ("Light White", "#EBE722", "#EBE722", [0.920, 0.906, 0.325], [0.920, 0.906, 0.325]),
        ("Full White", "#FED32B", "#FED32B", [0.970, 0.835, 0.325], [0.970, 0.835, 0.325]),
        ("Aromatic White", "#F8A442", "#F8A442", [0.925, 0.656, 0.337], [0.925, 0.656, 0.337]),
        ("Dessert", "#C3763D", "#C3763D", [0.723, 0.478, 0.282], [0.723, 0.478, 0.282]),
    ]

    private static func theme(_ id: String) throws -> Theme {
        try #require(Theme.named(id))
    }

    private static func components(_ p3: DisplayP3?) -> [Double]? {
        p3.map { [$0.red, $0.green, $0.blue] }
    }

    private static func close(_ a: [Double]?, _ b: [Double]) -> Bool {
        guard let a, a.count == b.count else { return false }
        return zip(a, b).allSatisfy { abs($0 - $1) < 1e-9 }
    }

    @Test("all six are registered, after the existing themes, with the application's names")
    func registered() throws {
        #expect(Theme.all.map(\.id).suffix(6) == Self.fixtures.map(\.id))
        for fixture in Self.fixtures {
            let theme = try Self.theme(fixture.id)
            #expect(theme.name == fixture.name)
            #expect(theme.appearances == .both)
        }
    }

    @Test("each theme's accent, gauge and heat map are the application's", arguments: fixtures.indices)
    func themeColours(index: Int) throws {
        let fixture = Self.fixtures[index]
        let palette = try Self.theme(fixture.id).palette
        #expect(Self.slots(palette.accent) == fixture.accent)
        #expect(Self.slots(palette.link) == fixture.accent, "links are the accent")
        let scale = try #require(palette.extras[WineThemes.scaleName])
        #expect(Self.slots(scale) == fixture.scale)
        let gauge = try #require(palette.extras[WineThemes.gaugeStartName])
        #expect(gauge.light.hex == fixture.gauge.0 && gauge.dark?.hex == fixture.gauge.1)
        #expect(palette.sequential.light.map(\.hex) == fixture.heatLight)
        #expect(palette.sequential.dark?.map(\.hex) == fixture.heatDark)
        if fixture.accentP3 {
            #expect(Self.close(Self.components(palette.accent.displayP3?.light), [0.498, 0.000, 0.090]))
            #expect(palette.accent.displayP3?.dark == nil, "the accent's dark is a plain sRGB colour in the asset")
        } else {
            #expect(palette.accent.displayP3 == nil)
        }
    }

    @Test("what every theme shares: text, meaning, surfaces", arguments: fixtures.map(\.id))
    func shared(id: String) throws {
        let palette = try Self.theme(id).palette
        #expect(Self.slots(palette.ink) == ["#000000", "#FFFFFF", "#000000", "#FFFFFF"])
        #expect(Self.slots(palette.secondaryInk) == ["#5C5C61", "#AEAEB2", "#000000", "#FFFFFF"])
        #expect(Self.slots(palette.onAccent) == ["#FFFFFF", "#000000", "#FFFFFF", "#000000"])
        // attention: the warning red, also "not significant"
        #expect(Self.slots(palette.warning) == ["#8B0010", "#F54458", "#6E000C", "#FF8A94"])
        #expect(Self.slots(palette.negative) == ["#8B0010", "#F54458", "#6E000C", "#FF8A94"])
        // The application drew the warning red from its AccentColor asset: Display P3 (0.498, 0, 0.090) in light, a plain
        // sRGB #F54458 in dark (AccentColor.colorset's Contents.json). Since 1.5.1 the theme carries the same.
        for role in [palette.warning, palette.negative] {
            #expect(Self.close(Self.components(role.displayP3?.light), [0.498, 0.000, 0.090]))
            #expect(role.displayP3?.dark == nil)
        }
        // significant: the darkened and lightened viridian
        #expect(Self.slots(palette.positive) == ["#007A64", "#26B595", "#005C4B", "#5EE0C0"])
        #expect(Self.slots(palette.background) == ["#FFFFFF", "#000000", "#FFFFFF", "#000000"])
        #expect(Self.slots(palette.surface) == ["#F2F2F7", "#1C1C1E", "#EBEBF0", "#242426"])
    }

    @Test("the seven wine types, in the application's order, with their Display P3 values", arguments: fixtures.map(\.id))
    func series(id: String) throws {
        let palette = try Self.theme(id).palette
        #expect(palette.series.map(\.name) == Self.wines.map(\.0))
        for (entry, wine) in zip(palette.series, Self.wines) {
            #expect(entry.color.light.hex == wine.1 && entry.color.dark?.hex == wine.2, "\(wine.0)")
            #expect(Self.close(Self.components(entry.color.displayP3?.light), wine.3), "\(wine.0) light P3")
            #expect(Self.close(Self.components(entry.color.displayP3?.dark), wine.4), "\(wine.0) dark P3")
        }
        #expect(palette.maxSeriesPerChart == 5)
        #expect(palette.labelTogether == [SeriesPair("Light White", "Full White")])
        #expect(palette.seriesOrder == .entityOrder(labelRequired: [
            SeriesPair("Rosé", "Sparkling"), SeriesPair("Rosé", "Aromatic White"), SeriesPair("Rosé", "Dessert"),
            SeriesPair("Sparkling", "Light White"), SeriesPair("Sparkling", "Full White"),
            SeriesPair("Sparkling", "Aromatic White"), SeriesPair("Light White", "Full White"),
            SeriesPair("Full White", "Aromatic White"),
        ]))
    }

    /// The application's ledger, exactly (its `WinePalette.conformance`, 41 entries).
    private static let ledger: [Finding] = {
        func f(_ s: Severity, _ c: Check, _ a: ValidationAppearance, _ subject: String, _ m: Double, _ t: Double) -> Finding {
            Finding(severity: s, check: c, appearance: a, subject: subject, measured: m, threshold: t)
        }
        var out: [Finding] = [f(.fail, .lightnessBand, .light, "redWine", 0.401, 0.43)]
        for appearance in [ValidationAppearance.light, .dark] {
            let band = appearance == .light ? 0.77 : 0.67
            if appearance == .dark { out.append(f(.fail, .lightnessBand, .dark, "Rosé", 0.714, 0.67)) }
            out += [f(.fail, .lightnessBand, appearance, "Sparkling", 0.8, band),
                    f(.fail, .lightnessBand, appearance, "Light White", 0.902, band),
                    f(.fail, .lightnessBand, appearance, "Full White", 0.879, band),
                    f(.fail, .lightnessBand, appearance, "Aromatic White", 0.785, band),
                    f(.warn, .cvdSeparation, appearance, "Rosé / Sparkling", 7.9, 8.0),
                    f(.warn, .cvdSeparation, appearance, "Rosé / Dessert", 6.5, 8.0),
                    f(.warn, .cvdSeparation, appearance, "Sparkling / Aromatic White", 7.3, 8.0),
                    f(.fail, .cvdSeparation, appearance, "Light White / Full White", 2.2, 6.0),
                    f(.fail, .normalSeparation, appearance, "Rosé / Aromatic White", 11.8, 15.0),
                    f(.fail, .normalSeparation, appearance, "Rosé / Dessert", 10.0, 15.0),
                    f(.fail, .normalSeparation, appearance, "Sparkling / Light White", 15.0, 15.0),
                    f(.fail, .normalSeparation, appearance, "Sparkling / Full White", 14.6, 15.0),
                    f(.fail, .normalSeparation, appearance, "Light White / Full White", 5.6, 15.0),
                    f(.fail, .normalSeparation, appearance, "Full White / Aromatic White", 12.1, 15.0)]
            if appearance == .light {
                for (name, background, surface) in [("Rosé", 2.71, 2.42), ("Sparkling", 1.8, 1.62), ("Light White", 1.31, 1.18),
                                                    ("Full White", 1.44, 1.29), ("Aromatic White", 2.02, 1.81)] {
                    out.append(f(.warn, .markContrast, .light, "\(name) on background", background, 3.0))
                    out.append(f(.warn, .markContrast, .light, "\(name) on surface", surface, 3.0))
                }
            }
        }
        out.append(f(.warn, .markContrast, .dark, "redWine on surface", 2.93, 3.0))
        return out
    }()

    @Test("the ledger is the application's, nothing added", arguments: fixtures.map(\.id))
    func ledgerIsTheApplications(id: String) throws {
        let theme = try Self.theme(id)
        #expect(Self.ledger.count == 41)
        #expect(Set(theme.conformance.entries) == Set(Self.ledger))
        #expect(theme.conformance.entries.count == 41)
        #expect(ThemeValidator.deviations(found: ThemeValidator.validate(theme), against: theme.conformance).isEmpty)
    }

    @Test("the increased-contrast text and accents pass in all four appearances", arguments: fixtures.map(\.id))
    func increasedContrast(id: String) throws {
        let theme = try Self.theme(id)
        for appearance in [ValidationAppearance.lightIncreased, .darkIncreased] {
            #expect(ThemeValidator.roleFindings(theme, appearance: appearance).isEmpty, "\(appearance)")
        }
    }

    @Test("the System structure defers every chart text role to the platform's text styles")
    func systemStructure() throws {
        let type = Structure.system.type
        let chart: [(TextSpec, PlatformTextStyle)] = [
            (type.title, .headline), (type.subtitle, .subheadline), (type.axisTitle, .caption), (type.axisLabel, .caption2),
            (type.seriesLabel, .caption), (type.annotation, .caption), (type.source, .caption2), (type.note, .caption2),
            (type.tag, .caption2),
        ]
        for (spec, style) in chart { #expect(spec.platformStyle == style) }
        #expect(type.body.platformStyle == .body && type.heading.platformStyle == .headline && type.uiTitle.platformStyle == .title)
        #expect(Structure.system.layout.gridlines == .platformAutomatic)
        #expect(Structure.system.marks.barFill == .flat)
        for fixture in Self.fixtures { #expect(try Self.theme(fixture.id).structure == Structure.system) }
    }
}
