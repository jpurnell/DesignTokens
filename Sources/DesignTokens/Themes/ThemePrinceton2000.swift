#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

public extension Theme {
    /// Princeton 2000: the Class of 2000's own look, for the reunions site (`reunions.princeton2000.org`) and for the class's charts and other
    /// digital work. It recreates the site as it is, in light and in dark, so that it can be changed from here later.
    ///
    /// **Source of record (2026-12-03):** the site's live `[data-bs-theme="princeton-light-light"]` and `"princeton-dark-dark"` blocks (what Ignite
    /// generated from the site's Swift theme) and the Bootstrap defaults under them. Light: ink `#212529`, page `#FFFFFF`, surface `#F8F9FA`
    /// (Bootstrap's tertiary background), rule `#DEE2E6`, the brand orange `#EE7F2D`, the near-black `#2D2C2F` as `secondary`, link hover
    /// `#CC6B26`. Dark: ink `#DEE2E6`, page `#212529`, surface `#2B3035`, rule `#495057`, orange `#FF9F4D`, `secondary` `#4D4C4F`, hover
    /// `#FFBF7D`. `secondaryInk` is Bootstrap's `--bs-secondary-color`, the body colour at 75% over the page (`#595C5F`, dark `#AFB3B7`).
    ///
    /// **Why the orange is `#EE7F2D` and not Princeton's own `#E77500`** (the owner, 2026-12-03): the logo graphic needs the lighter orange to be
    /// seen. That makes this theme a different one from ``princeton``.
    ///
    /// **The deliberate departures (accessibility):** `link` is `#B1530E` (5.11:1 on the page, 4.84 on the surface), because the site's own
    /// orange links are 2.72:1 on white and fail WCAG AA for text. The brand orange stays as `accent`; the `brand` extra is the same orange in
    /// both appearances (the site hard-codes it, in dark too) and `accentHover` is the site's hover orange, so the site can look as it does until it chooses to use `link`. `onAccent` is `#212529` (the orange with white
    /// on it is 2.72:1). `positive`, `negative`, `warning` and `muted` are Swiss's, which are already text-safe.
    ///
    /// **Chosen, not read from the site:** the dark values of the series other than the orange; the dark red; the ramps (grey to the brand orange, the dark ones for the lighter page); the chart structure, which is Swiss's (a rule
    /// above the title, neutral marks, the accent for emphasis); the Swiss alternate blue ramps are left out. The type is the site's:
    /// Libre Franklin for text and TAY Lennon for display, each falling back to the system sans.
    static var princeton2000: Theme {
        typealias B = ThemeBuilders
        let swiss = Theme.swiss
        let body = FontFamilyRef.named("Libre Franklin", fallback: .sans)
        let display = FontFamilyRef.named("TAYLennonRegular", fallback: .sans)
        var type = swiss.structure.type
        for keyPath in [\TypeRoles.title, \.subtitle, \.axisTitle, \.axisLabel, \.seriesLabel, \.annotation, \.source, \.note, \.tag,
                        \.label, \.caption, \.body] as [WritableKeyPath<TypeRoles, TextSpec>] {
            type[keyPath: keyPath].family = body
        }
        for keyPath in [\TypeRoles.heading, \.uiTitle, \.display] as [WritableKeyPath<TypeRoles, TextSpec>] {
            type[keyPath: keyPath].family = display
        }
        type.body.lineHeight = 1.15  // the site's `font: 1rem/1.15` (layout.css)
        var structure = swiss.structure
        structure.type = type
        var palette = swiss.palette
        palette.ink = B.adaptive(0x212529, dark: 0xDEE2E6)
        palette.secondaryInk = B.adaptive(0x595C5F, dark: 0xAFB3B7)
        palette.background = B.adaptive(0xFFFFFF, dark: 0x212529)
        palette.surface = B.adaptive(0xF8F9FA, dark: 0x2B3035)
        palette.rule = B.adaptive(0xDEE2E6, dark: 0x495057)
        palette.accent = B.adaptive(0xEE7F2D, dark: 0xFF9F4D)
        palette.onAccent = B.adaptive(0x212529, dark: 0x212529)
        palette.link = B.adaptive(0xB1530E, dark: 0xFF9F4D)
        // The dark series are authored for the site's #212529 page: OKLCH lightness 0.63 (inside the dark band) at the light hue, chroma
        // kept at 0.10 or more. The orange keeps the site's dark accent, #FF9F4D, which is outside the band (ledgered, as Swiss's is).
        palette.series = [B.series("orange", 0xEE7F2D, dark: 0xFF9F4D), B.series("sky", 0x03B9FC, dark: 0x0096D7),
                          B.series("crimson", 0xAD274F, dark: 0xDB5374), B.series("teal", 0x03C4BB, dark: 0x00A199),
                          B.series("violet", 0xA34AAC, dark: 0xBA5FC2), B.series("green", 0x007912, dark: 0x3EA140),
                          B.series("periwinkle", 0x98A1FF, dark: 0x787FD9), B.series("olive", 0x867500, dark: 0x9B8A27)]
        // Swiss's text-safe red is 4.49:1 on the site's dark page and 3.88 on its surface; this one is 5.57 and 4.81.
        palette.negative = Adaptive(light: swiss.palette.negative.light, dark: ColorValue(RGB(rgb: 0xFF6B6E)),
                                    lightIncreased: swiss.palette.negative.lightIncreased, darkIncreased: swiss.palette.negative.darkIncreased)
        // The ramps run grey to the brand orange (Swiss's run to the system orange). The dark ones are authored for the lighter page.
        palette.sequential = B.ramp([0xD6D8DB, 0xE6AE8E, 0xEE7F2D], dark: [0x636363, 0xA6714A, 0xFF9F4D])
        palette.diverging = B.ramp([0x6A6D72, 0xA6A8AA, 0xE8E8E8, 0xEFB693, 0xEE7F2D], dark: [0x606060, 0x737373, 0x868686, 0xCA8B5C, 0xFF9F4D])
        palette.extraRamps = [:]
        palette.extras = [
            ThemePalette.alertName: swiss.palette.extras[ThemePalette.alertName] ?? B.adaptive(0xB04A00, dark: 0xFF7A3D),
            // The logo's orange, the same in both appearances. The site sets its links, navigation and name in this orange in dark as well
            // as light (the dark accent, #FF9F4D, is for the site's own Bootstrap theme), so it needs a colour that does not follow `accent`.
            "brand": B.adaptive(0xEE7F2D, dark: 0xEE7F2D),
            "accentHover": B.adaptive(0xCC6B26, dark: 0xFFBF7D),
            "linkHover": B.adaptive(0x8B420B, dark: 0xFFBF7D),
            "secondary": B.adaptive(0x2D2C2F, dark: 0x4D4C4F),
        ]
        var theme = Theme(id: "princeton2000", name: "Princeton 2000", structure: structure, palette: palette, appearances: .both,
                          conformance: Conformance(kind: .ledger, entries: []))
        theme.conformance = princeton2000Conformance
        return theme
    }
}
