import Foundation
import Testing
@testable import DesignTokens

/// A theme's own series rules (1.5.0): entity order, the most series one chart may plot, and pairs labelled together. Until 1.5.0
/// only an ``AppPalette`` could say these; a theme that is an app's whole look needs them too.
///
/// The expected findings are a host application's ledger (written by its owner from 0.14.0's measurements, 2026-11-11), not this
/// code's output: the wine colours below are the seven it declares, in its order.
@Suite("Theme series rules")
struct ThemeSeriesRulesTests {
    private static let wines: [NamedAdaptive] = [
        NamedAdaptive(name: "redWine", color: Adaptive(light: 0x8B0010, dark: 0xCC0032)),
        NamedAdaptive(name: "Rosé", color: Adaptive(light: 0xF27A69, dark: 0xF27A69)),
        NamedAdaptive(name: "Sparkling", color: Adaptive(light: 0x99CF89, dark: 0x99CF89)),
        NamedAdaptive(name: "Light White", color: Adaptive(light: 0xEBE722, dark: 0xEBE722)),
        NamedAdaptive(name: "Full White", color: Adaptive(light: 0xFED32B, dark: 0xFED32B)),
        NamedAdaptive(name: "Aromatic White", color: Adaptive(light: 0xF8A442, dark: 0xF8A442)),
        NamedAdaptive(name: "Dessert", color: Adaptive(light: 0xC3763D, dark: 0xC3763D)),
    ]

    private static let listed: [SeriesPair] = [
        SeriesPair("Rosé", "Sparkling"), SeriesPair("Rosé", "Aromatic White"), SeriesPair("Rosé", "Dessert"),
        SeriesPair("Sparkling", "Light White"), SeriesPair("Sparkling", "Full White"),
        SeriesPair("Sparkling", "Aromatic White"), SeriesPair("Light White", "Full White"),
        SeriesPair("Full White", "Aromatic White"),
    ]

    private static func wineTheme(order: SeriesOrder?) -> Theme {
        var theme = Theme.swiss
        theme.palette.series = wines
        theme.palette.seriesOrder = order
        theme.palette.maxSeriesPerChart = 5
        theme.palette.labelTogether = [SeriesPair("Light White", "Full White")]
        return theme
    }

    @Test("no theme registered before 1.5.0 declares a rule, and a theme without one writes no key")
    func absentByDefault() throws {
        let swiss = Theme.swiss.palette
        #expect(swiss.seriesOrder == nil && swiss.maxSeriesPerChart == nil && swiss.labelTogether == nil)
        let json = try String(decoding: JSONEncoder().encode(Theme.swiss), as: UTF8.self)
        for key in ["seriesOrder", "maxSeriesPerChart", "labelTogether"] { #expect(!json.contains("\"\(key)\"")) }
    }

    @Test("the rules round-trip")
    func roundTrip() throws {
        let theme = Self.wineTheme(order: .entityOrder(labelRequired: Self.listed))
        let back = try JSONDecoder().decode(Theme.self, from: JSONEncoder().encode(theme))
        #expect(back == theme)
        #expect(back.palette.maxSeriesPerChart == 5)
        #expect(back.palette.labelTogether == [SeriesPair("Light White", "Full White")])
        #expect(back.palette.seriesOrder?.mode == .entityOrder)
    }

    @Test("an app palette's rules carry onto the theme it is composed with; a palette with none adds none")
    func composedCarriesRules() {
        let app = AppPalette(id: "wine", series: Self.wines, seriesOrder: .entityOrder(labelRequired: Self.listed),
                             maxSeriesPerChart: 5, labelTogether: [SeriesPair("Light White", "Full White")])
        let composed = Theme.swiss.composed(with: app).palette
        #expect(composed.seriesOrder == .entityOrder(labelRequired: Self.listed))
        #expect(composed.maxSeriesPerChart == 5)
        #expect(composed.labelTogether == [SeriesPair("Light White", "Full White")])
        let princeton = Theme.princeton.palette
        #expect(princeton.seriesOrder == nil && princeton.maxSeriesPerChart == nil && princeton.labelTogether == nil)
    }

    @Test("entity order measures every pair, not only neighbours: Rosé and Dessert are six apart")
    func entityOrderMeasuresEveryPair() {
        let entity = ThemeValidator.validate(Self.wineTheme(order: .entityOrder(labelRequired: Self.listed)))
        let expected = Finding(severity: .fail, check: .normalSeparation, appearance: .light, subject: "Rosé / Dessert",
                               measured: 10.0, threshold: 15.0)
        #expect(entity.contains(expected))
        let adjacent = ThemeValidator.validate(Self.wineTheme(order: nil))
        #expect(!adjacent.contains(expected), "without entity order only neighbours are compared, as before 1.5.0")
    }

    @Test("entity order requires every failing pair to be listed, and reports a listed pair that does not fail")
    func entityOrderLabelRequirements() {
        var listed = Self.listed.filter { $0 != SeriesPair("Rosé", "Dessert") }
        listed.append(SeriesPair("redWine", "Dessert"))
        let findings = ThemeValidator.validate(Self.wineTheme(order: .entityOrder(labelRequired: listed)))
        let labels = findings.filter { $0.check == .labelRequired }
        #expect(labels.contains(Finding(severity: .fail, check: .labelRequired, appearance: .light, subject: "Rosé / Dessert",
                                        measured: 0, threshold: 1)))
        #expect(labels.contains(Finding(severity: .warn, check: .labelRequired, appearance: .light,
                                        subject: "redWine / Dessert (stale: the pair does not need labels)", measured: 0, threshold: 1)))
        let clean = ThemeValidator.validate(Self.wineTheme(order: .entityOrder(labelRequired: Self.listed)))
        #expect(clean.filter { $0.check == .labelRequired }.isEmpty)
    }

    @Test("a limit under one and a labelled pair naming an unknown series are structure failures")
    func structureFindings() {
        var theme = Self.wineTheme(order: nil)
        theme.palette.maxSeriesPerChart = 0
        theme.palette.labelTogether = [SeriesPair("Light White", "Claret")]
        let structure = ThemeValidator.validate(theme).filter { $0.check == .structure }.map(\.subject)
        #expect(structure.contains("palette.maxSeriesPerChart"))
        #expect(structure.contains("palette.labelTogether Light White / Claret (unknown series)"))
    }

    @Test("a theme's chart rules: the limit, unknown series, and pairs to label")
    func chartViolations() {
        let palette = Self.wineTheme(order: .entityOrder(labelRequired: Self.listed)).palette
        #expect(palette.chartViolations(plotting: ["redWine", "Rosé"]).isEmpty)
        let six = ["redWine", "Rosé", "Sparkling", "Aromatic White", "Dessert", "Light White"]
        #expect(palette.chartViolations(plotting: six, labelled: Set(six)) == [.tooManySeries(plotted: 6, max: 5)])
        #expect(palette.chartViolations(plotting: ["redWine", "Claret"]) == [.unknownSeries("Claret")])
        #expect(palette.chartViolations(plotting: ["Light White", "Full White"], labelled: ["Light White"])
                == [.unlabelledPair(SeriesPair("Light White", "Full White"))])
        // no rules: the method's eight, and no pairs
        let swiss = Theme.swiss.palette
        let nine = swiss.series.map(\.name) + ["extra"]
        #expect(swiss.chartViolations(plotting: Array(swiss.series.map(\.name).prefix(8))).isEmpty)
        #expect(swiss.chartViolations(plotting: nine).first == .tooManySeries(plotted: 9, max: 8))
    }
}
