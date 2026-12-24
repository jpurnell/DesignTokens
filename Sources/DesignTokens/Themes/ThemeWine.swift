#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

public extension Structure {
    /// The platform's own look: what Apple's frameworks draw when an app sets nothing. Added in 1.5.0 for the wine themes.
    ///
    /// Every text role defers to a Dynamic Type style (``TextSpec/platformStyle``), so a renderer that has the style uses it and
    /// the text scales with the reader's setting. The numbers under each style are the iOS defaults at the Large size (headline
    /// 17 pt semibold, subheadline 15, caption 12, caption2 11, body 17, title 28) and are only a fallback. The chart roles map
    /// as the host application's views use them: titles in `headline`, axis and series labels in `caption` and `caption2`.
    ///
    /// Gridlines are ``GridlineStyle/platformAutomatic``, bars flat and square, no title rule, no value labels, a legend, and the
    /// value axis on the trailing side, as Swift Charts draws them by default. The mark sizes are Swift Charts' defaults **as
    /// assumed, not measured**: a probe that renders each chart with and without these values and compares the pixels belongs
    /// to the release that first draws a chart from this structure (the wine themes' host draws its charts itself today).
    static var system: Structure {
        typealias B = ThemeBuilders
        func chart(_ size: Double, _ weight: Int, _ style: PlatformTextStyle) -> TextSpec {
            B.text(.sans, size, weight, platformStyle: style)
        }
        func ui(_ style: TypeStyle, _ platform: PlatformTextStyle, size: Double, weight: Int) -> TextSpec {
            var spec = B.uiRole(style)
            spec.size = size
            spec.weight = weight
            spec.tracking = 0
            spec.uppercase = false
            spec.platformStyle = platform
            return spec
        }
        let type = TypeRoles(
            title: chart(17, B.semibold, .headline), subtitle: chart(15, B.regular, .subheadline),
            axisTitle: chart(12, B.regular, .caption), axisLabel: chart(11, B.regular, .caption2),
            seriesLabel: chart(12, B.regular, .caption), annotation: chart(12, B.regular, .caption),
            source: chart(11, B.regular, .caption2), note: chart(11, B.regular, .caption2), tag: chart(11, B.regular, .caption2),
            label: ui(.label, .subheadline, size: 15, weight: B.regular), caption: ui(.caption, .caption, size: 12, weight: B.regular),
            body: ui(.body, .body, size: 17, weight: B.regular), heading: ui(.heading, .headline, size: 17, weight: B.semibold),
            uiTitle: ui(.title, .title, size: 28, weight: B.regular), display: ui(.display, .title, size: 28, weight: B.regular))
        return Structure(
            rules: B.rules(reference: LineSpec(weight: 1, dash: [])), type: type,
            labels: LabelSpec(values: .off, series: .legend, axisSide: .trailing, axisLabelPlacement: .besideAxis, sourceLine: false),
            layout: B.layout(top: 16, leading: 16, bottom: 14, trailing: 16, title: 4, subtitle: 12, plot: 8, source: 10,
                             gridlines: .platformAutomatic),
            marks: MarkSpec(lineWidth: 2, pointSize: 30, bandOpacity: 0.18, selectedLineWidth: 3, barFill: .flat,
                            barWidthRatio: 0.6, barCornerRadius: 0, lineEnd: .none),
            numbers: B.standardNumbers)
    }
}

/// The wine themes' shared names and values. Added in 1.5.0.
///
/// Six looks of a host application, carried into the package with their values unchanged: each colour is the one the
/// application declared (its `WinePalette`) and each wide-gamut value is its asset catalog's. Where the application named a
/// colour by what it means rather than by a role, the mapping is:
///
/// | Application | Role or extra |
/// |---|---|
/// | the theme's accent | `accent` and `link` |
/// | secondary text | `secondaryInk` |
/// | attention (the warning red; also "not significant") | `warning` and `negative` |
/// | significant (the viridian) | `positive` |
/// | the gauge's high end, also drawn as text | `extras["scale"]` (``scaleName``) |
/// | the gauge's pale low end | `extras["gaugeStart"]` (``gaugeStartName``) |
/// | the heat map | `sequential` |
/// | the seven wine types | `series`, in entity order, at most five to a chart, Light and Full White labelled together |
///
/// Not the application's, and chosen here: `rule` is iOS's separator, `muted` iOS's system grey (no chart draws it: marks
/// take their series colour), and `diverging` is Swiss's, since the application has no two-pole scale.
///
/// The text and surfaces are iOS's `label`, `systemBackground` and `secondarySystemBackground` as stored values. They name
/// no system colour yet: ``SystemColorName`` has no case for them, and adding one waits for the release whose charts draw
/// these surfaces (the application draws its own today, and the system elevates a sheet's dark background, which a stored
/// value cannot).
public enum WineThemes {
    /// The key of the gauge's high end in ``ThemePalette/extras``. It is also drawn as text, so it is held to 4.5:1.
    public static let scaleName = "scale"
    /// The key of the gauge's pale low end in ``ThemePalette/extras``. Decorative: the value is always printed beside it.
    public static let gaugeStartName = "gaugeStart"

    private static func p3(_ red: Double, _ green: Double, _ blue: Double) -> DisplayP3? {
        DisplayP3(red: red, green: green, blue: blue)
    }

    /// A colour with its Display P3 values, attached directly: these are constants, the asset catalog's, and each clamps to the
    /// declared sRGB exactly. The rule ``Adaptive/withDisplayP3(light:dark:)`` enforces is still held: every registered theme
    /// is decoded in the tests, and the decoder refuses a P3 value that does not clamp to its stored colour.
    static func wide(_ base: Adaptive, light: DisplayP3?, dark: DisplayP3?) -> Adaptive {
        var copy = base
        copy.displayP3 = WideGamut(light: light, dark: dark)
        return copy
    }

    private static func wine(_ name: String, _ light: UInt32, _ dark: UInt32, _ p3Light: DisplayP3?, _ p3Dark: DisplayP3?) -> NamedAdaptive {
        NamedAdaptive(name: name, color: wide(Adaptive(light: light, dark: dark), light: p3Light, dark: p3Dark))
    }

    /// The seven wine types, in the application's order. Each asset without a dark appearance of its own draws its one P3
    /// colour in both appearances, so the dark slot carries the same value.
    static var wineTypes: [NamedAdaptive] {
        let rose = p3(0.890, 0.503, 0.435), sparkling = p3(0.645, 0.804, 0.565), lightWhite = p3(0.920, 0.906, 0.325)
        let fullWhite = p3(0.970, 0.835, 0.325), aromatic = p3(0.925, 0.656, 0.337), dessert = p3(0.723, 0.478, 0.282)
        return [
            wine("redWine", 0x8B0010, 0xCC0032, p3(0.498, 0.000, 0.090), p3(0.732, 0.097, 0.218)),
            wine("Rosé", 0xF27A69, 0xF27A69, rose, rose),
            wine("Sparkling", 0x99CF89, 0x99CF89, sparkling, sparkling),
            wine("Light White", 0xEBE722, 0xEBE722, lightWhite, lightWhite),
            wine("Full White", 0xFED32B, 0xFED32B, fullWhite, fullWhite),
            wine("Aromatic White", 0xF8A442, 0xF8A442, aromatic, aromatic),
            wine("Dessert", 0xC3763D, 0xC3763D, dessert, dessert),
        ]
    }

    /// The pairs that fail a separation floor, measured, and so are labelled wherever a chart plots both.
    static let labelRequired: [SeriesPair] = [
        SeriesPair("Rosé", "Sparkling"), SeriesPair("Rosé", "Aromatic White"), SeriesPair("Rosé", "Dessert"),
        SeriesPair("Sparkling", "Light White"), SeriesPair("Sparkling", "Full White"),
        SeriesPair("Sparkling", "Aromatic White"), SeriesPair("Light White", "Full White"),
        SeriesPair("Full White", "Aromatic White"),
    ]

    /// `label`, with its increased-contrast values.
    static let ink = Adaptive(light: 0x000000, dark: 0xFFFFFF, lightIncreased: 0x000000, darkIncreased: 0xFFFFFF)
    /// Secondary text the application draws itself, in place of `secondaryLabel` (under 4.5:1 on the grouped surface).
    static let secondaryInk = Adaptive(light: 0x5C5C61, dark: 0xAEAEB2, lightIncreased: 0x000000, darkIncreased: 0xFFFFFF)
    /// The warning red, the same in every theme. Its light value is the AccentColor asset's Display P3 red, which the
    /// application drew it from (1.5.1); dark is the asset's plain sRGB value.
    static let attention = wide(Adaptive(light: 0x8B0010, dark: 0xF54458, lightIncreased: 0x6E000C, darkIncreased: 0xFF8A94),
                                light: p3(0.498, 0.000, 0.090), dark: nil)
    /// A significant correlation: viridian, darkened in light and lightened in dark to pass as text.
    static let significant = Adaptive(light: 0x007A64, dark: 0x26B595, lightIncreased: 0x005C4B, darkIncreased: 0x5EE0C0)
    /// White on the light appearances' dark accents, black on the dark appearances' bright ones.
    static let onAccent = Adaptive(light: 0xFFFFFF, dark: 0x000000, lightIncreased: 0xFFFFFF, darkIncreased: 0x000000)
    /// `systemBackground`, with its Increase Contrast values.
    static let background = Adaptive(light: 0xFFFFFF, dark: 0x000000, lightIncreased: 0xFFFFFF, darkIncreased: 0x000000)
    /// `secondarySystemBackground`, the grouped-list surface, with its Increase Contrast values.
    static let surface = Adaptive(light: 0xF2F2F7, dark: 0x1C1C1E, lightIncreased: 0xEBEBF0, darkIncreased: 0x242426)
    /// `systemBlue`, the low end of the Red Wine and System gauges at 30%.
    static let systemBlue = Adaptive(light: 0x0088FF, dark: 0x0091FF)
    /// iOS's `separator`: rgba(60, 60, 67, 0.29) in light, rgba(84, 84, 88, 0.6) in dark.
    static let rule = Adaptive(light: .packed(0x3C3C43, alpha: 0x4A), dark: .packed(0x545458, alpha: 0x99))
    /// iOS's `systemGray`.
    static let muted = Adaptive(light: .packed(0x8E8E93), dark: .packed(0x8E8E93), system: .gray)

    /// A colour at an opacity in both appearances, for the gauge's pale end.
    static func faded(_ colour: Adaptive, _ alpha: Double) -> Adaptive {
        Adaptive(light: ColorValue(colour.light.rgb, alpha: alpha), dark: ColorValue((colour.dark ?? colour.light).rgb, alpha: alpha))
    }

    /// One wine theme: what it changes (the accent, the gauge and the heat map) on what they all share.
    static func theme(id: String, name: String, accent: Adaptive, scale: Adaptive, gaugeStart: Adaptive, heatMap: Ramp) -> Theme {
        let palette = ThemePalette(
            ink: ink, secondaryInk: secondaryInk, background: background, surface: surface, rule: rule,
            accent: accent, onAccent: onAccent, link: accent, positive: significant, negative: attention, warning: attention,
            muted: muted, series: wineTypes, sequential: heatMap, diverging: Theme.swiss.palette.diverging,
            extras: [scaleName: scale, gaugeStartName: gaugeStart])
        var ruled = palette
        ruled.seriesOrder = .entityOrder(labelRequired: labelRequired)
        ruled.maxSeriesPerChart = 5
        ruled.labelTogether = [SeriesPair("Light White", "Full White")]
        return Theme(id: id, name: name, structure: .system, palette: ruled, appearances: .both, conformance: conformance)
    }

    /// The application's ledger, exactly: every finding it accepted for the seven wine types as chart series (its
    /// `WinePalette.conformance`, 41 entries, measured by 0.14.0 and reviewed 2026-11-11 and 2026-11-12). None is a theme's
    /// colour: the pale whites are too light for the lightness band and under 3:1 as marks on white, several pairs are too close
    /// to tell apart without labels, and the red is 2.93:1 as a mark on the dark grouped surface. Every theme's accents, text and
    /// heat map pass.
    static let conformance = Conformance(kind: .ledger, entries: [
        ledgerFail(.lightnessBand, .light, "redWine", 0.401, 0.43),
        ledgerFail(.lightnessBand, .light, "Sparkling", 0.8, 0.77),
        ledgerFail(.lightnessBand, .light, "Light White", 0.902, 0.77),
        ledgerFail(.lightnessBand, .light, "Full White", 0.879, 0.77),
        ledgerFail(.lightnessBand, .light, "Aromatic White", 0.785, 0.77),
        ledgerWarn(.cvdSeparation, .light, "Rosé / Sparkling", 7.9, 8.0),
        ledgerWarn(.cvdSeparation, .light, "Rosé / Dessert", 6.5, 8.0),
        ledgerWarn(.cvdSeparation, .light, "Sparkling / Aromatic White", 7.3, 8.0),
        ledgerFail(.cvdSeparation, .light, "Light White / Full White", 2.2, 6.0),
        ledgerFail(.normalSeparation, .light, "Rosé / Aromatic White", 11.8, 15.0),
        ledgerFail(.normalSeparation, .light, "Rosé / Dessert", 10.0, 15.0),
        ledgerFail(.normalSeparation, .light, "Sparkling / Light White", 15.0, 15.0),
        ledgerFail(.normalSeparation, .light, "Sparkling / Full White", 14.6, 15.0),
        ledgerFail(.normalSeparation, .light, "Light White / Full White", 5.6, 15.0),
        ledgerFail(.normalSeparation, .light, "Full White / Aromatic White", 12.1, 15.0),
        ledgerWarn(.markContrast, .light, "Rosé on background", 2.71, 3.0),
        ledgerWarn(.markContrast, .light, "Sparkling on background", 1.8, 3.0),
        ledgerWarn(.markContrast, .light, "Light White on background", 1.31, 3.0),
        ledgerWarn(.markContrast, .light, "Full White on background", 1.44, 3.0),
        ledgerWarn(.markContrast, .light, "Aromatic White on background", 2.02, 3.0),
        ledgerWarn(.markContrast, .light, "Rosé on surface", 2.42, 3.0),
        ledgerWarn(.markContrast, .light, "Sparkling on surface", 1.62, 3.0),
        ledgerWarn(.markContrast, .light, "Light White on surface", 1.18, 3.0),
        ledgerWarn(.markContrast, .light, "Full White on surface", 1.29, 3.0),
        ledgerWarn(.markContrast, .light, "Aromatic White on surface", 1.81, 3.0),
        ledgerFail(.lightnessBand, .dark, "Rosé", 0.714, 0.67),
        ledgerFail(.lightnessBand, .dark, "Sparkling", 0.8, 0.67),
        ledgerFail(.lightnessBand, .dark, "Light White", 0.902, 0.67),
        ledgerFail(.lightnessBand, .dark, "Full White", 0.879, 0.67),
        ledgerFail(.lightnessBand, .dark, "Aromatic White", 0.785, 0.67),
        ledgerWarn(.cvdSeparation, .dark, "Rosé / Sparkling", 7.9, 8.0),
        ledgerWarn(.cvdSeparation, .dark, "Rosé / Dessert", 6.5, 8.0),
        ledgerWarn(.cvdSeparation, .dark, "Sparkling / Aromatic White", 7.3, 8.0),
        ledgerFail(.cvdSeparation, .dark, "Light White / Full White", 2.2, 6.0),
        ledgerFail(.normalSeparation, .dark, "Rosé / Aromatic White", 11.8, 15.0),
        ledgerFail(.normalSeparation, .dark, "Rosé / Dessert", 10.0, 15.0),
        ledgerFail(.normalSeparation, .dark, "Sparkling / Light White", 15.0, 15.0),
        ledgerFail(.normalSeparation, .dark, "Sparkling / Full White", 14.6, 15.0),
        ledgerFail(.normalSeparation, .dark, "Light White / Full White", 5.6, 15.0),
        ledgerFail(.normalSeparation, .dark, "Full White / Aromatic White", 12.1, 15.0),
        ledgerWarn(.markContrast, .dark, "redWine on surface", 2.93, 3.0),
    ])
}

public extension Theme {
    /// Red Wine: a host application's default look. The accent is the wine red, in Display P3 in light. Added in 1.5.0;
    /// ``WineThemes`` describes the family.
    static var wineRed: Theme {
        let accent = Adaptive(light: 0x8B0010, dark: 0xF54458, lightIncreased: 0x6E000C, darkIncreased: 0xFF8A94)
        return WineThemes.theme(
            id: "wine-red", name: "Red Wine",
            accent: WineThemes.wide(accent, light: DisplayP3(red: 0.498, green: 0, blue: 0.090), dark: nil),
            scale: WineThemes.significant, gaugeStart: WineThemes.faded(WineThemes.systemBlue, 0.3),
            heatMap: Ramp(packedLight: [0x78C2CD, 0x3C9E99, 0x007A64], packedDark: [0x08616B, 0x14938D, 0x4FCAA8]))
    }

    /// Champagne: gold. Added in 1.5.0.
    static var wineChampagne: Theme {
        WineThemes.theme(
            id: "wine-champagne", name: "Champagne",
            accent: Adaptive(light: 0x7A5C00, dark: 0xD9B850, lightIncreased: 0x5C4500, darkIncreased: 0xF0D987),
            scale: Adaptive(light: 0x6E5400, dark: 0xC9A43A, lightIncreased: 0x4D3A00, darkIncreased: 0xE8CC70),
            gaugeStart: WineThemes.faded(Adaptive(light: 0xFED32B, dark: 0xFED32B), 0.3),
            heatMap: Ramp(packedLight: [0xCDB25D, 0xAA8722, 0x795700], packedDark: [0x695123, 0xA88831, 0xEACB6C]))
    }

    /// Sauterne: amber. Added in 1.5.0.
    static var wineSauterne: Theme {
        WineThemes.theme(
            id: "wine-sauterne", name: "Sauterne",
            accent: Adaptive(light: 0x8A4A14, dark: 0xE0A060, lightIncreased: 0x6B3608, darkIncreased: 0xF5C08A),
            scale: Adaptive(light: 0x8F4E10, dark: 0xD08A3E, lightIncreased: 0x683606, darkIncreased: 0xF0B070),
            gaugeStart: WineThemes.faded(Adaptive(light: 0xF8A442, dark: 0xF8A442), 0.5),
            heatMap: Ramp(packedLight: [0xD8A266, 0xC17938, 0x8D4917], packedDark: [0x774C32, 0xB37238, 0xF2B772]))
    }

    /// Rosé: pink, with the wine red as the gauge's high end. Added in 1.5.0.
    static var wineRose: Theme {
        WineThemes.theme(
            id: "wine-rose", name: "Rosé",
            accent: Adaptive(light: 0xA8324A, dark: 0xFF8FA3, lightIncreased: 0x851F35, darkIncreased: 0xFFB8C4),
            scale: Adaptive(light: 0x8B0010, dark: 0xF54458, lightIncreased: 0x6E000C, darkIncreased: 0xFF8A94),
            gaugeStart: WineThemes.faded(Adaptive(light: 0xF27A69, dark: 0xF27A69), 0.4),
            heatMap: Ramp(packedLight: [0xDB99A2, 0xD05A6E, 0x9A1C32], packedDark: [0x873E42, 0xCC566B, 0xFBAFBC]))
    }

    /// Monochrome: black and white, greys for the gauge and the heat map. Added in 1.5.0.
    static var wineMonochrome: Theme {
        WineThemes.theme(
            id: "wine-monochrome", name: "Monochrome",
            accent: Adaptive(light: 0x000000, dark: 0xFFFFFF, lightIncreased: 0x000000, darkIncreased: 0xFFFFFF),
            scale: Adaptive(light: 0x3A3A3C, dark: 0xD1D1D6, lightIncreased: 0x1C1C1E, darkIncreased: 0xF2F2F7),
            gaugeStart: WineThemes.faded(Adaptive(light: 0x8E8E93, dark: 0x8E8E93), 0.3),
            heatMap: Ramp(packedLight: [0xAEAEAE, 0x868686, 0x585858], packedDark: [0x585858, 0x868686, 0xCECECE]))
    }

    /// System: the platform's blue, darkened in light to pass as text. Added in 1.5.0.
    static var wineSystem: Theme {
        WineThemes.theme(
            id: "wine-system", name: "System",
            accent: Adaptive(light: 0x0062D9, dark: 0x0091FF, lightIncreased: 0x004BB0, darkIncreased: 0x5CB8FF),
            scale: Adaptive(light: 0x0058C4, dark: 0x5AA9FF, lightIncreased: 0x00439E, darkIncreased: 0x8CC8FF),
            gaugeStart: WineThemes.faded(WineThemes.systemBlue, 0.3),
            heatMap: Ramp(packedLight: [0x89BAE4, 0x3E89D7, 0x004FB1], packedDark: [0x265496, 0x3E89D7, 0x94D3FF]))
    }
}
