#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

public extension Theme {
    /// Princeton's colours as an ``AppPalette``: Princeton orange as the accent, an eight-colour categorical
    /// palette (its orange and blue-orange ramps were retired 2026-11-09: Princeton follows Swiss's grey-to-orange ramps), from `EditorialTheme.swissPrinceton` in
    /// BusinessMath-UI exactly in light (the accent from ``Palette/princetonAccent``).
    ///
    /// **Dark values (added 2026-12-03, chosen, not read from BusinessMath-UI):** the orange at OKLCH lightness 0.66 and the same hue and chroma
    /// (`#DF6E00`, 5.7:1 on Swiss's dark page, inside the dark band); the other seven at lightness 0.63 at their light hue (the dark series
    /// of ``princeton2000``, which are the same hues). The old reference values in BusinessMath-UI's comments were never measured and stay out.
    static var princetonPalette: AppPalette {
        typealias B = ThemeBuilders
        return AppPalette(
            id: "princeton",
            accent: B.adaptive(0xE77500, dark: 0xDF6E00),
            series: [B.series("orange", 0xE77500, dark: 0xDF6E00), B.series("sky", 0x03B9FC, dark: 0x0096D7),
                     B.series("crimson", 0xAD274F, dark: 0xDB5374), B.series("teal", 0x03C4BB, dark: 0x00A199),
                     B.series("violet", 0xA34AAC, dark: 0xBA5FC2), B.series("green", 0x007912, dark: 0x3EA140),
                     B.series("periwinkle", 0x98A1FF, dark: 0x787FD9), B.series("olive", 0x867500, dark: 0x9B8A27)],
            seriesOrder: .validatedOrder)
    }

    /// Princeton: Swiss structure and surfaces with ``princetonPalette`` composed on, in light and in dark.
    ///
    /// ``Theme/composed(with:)`` keeps a both-appearance receiver `both` when every colour the palette supplies has a dark value, and
    /// ``princetonPalette`` now does (it was light only until 2026-12-03). The dark page, surface, rule and text are Swiss's. Only the id
    /// (`princeton`), the name and the ledger are set here.

    /// **Princeton follows Swiss fully** (owner decision 2026-11-09): its structure (neutral marks, the rule above the
    /// title, a hairline target line), its text-safe `positive` and `negative`, and its neutral `muted` grey are Swiss's.
    /// It keeps only its own accent, series and ramps.
    static var princeton: Theme {
        var theme = Theme.swiss.composed(with: princetonPalette)
        theme.id = "princeton"
        theme.name = "Princeton"
        theme.conformance = princetonConformance
        return theme
    }
}
