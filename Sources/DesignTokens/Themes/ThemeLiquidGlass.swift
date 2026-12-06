#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

public extension Theme {
    /// Liquid Glass, the material of macOS 27, as a theme (unreleased): translucent surfaces that blur and tint what is behind them, in light
    /// and dark, drawn at any scale. The real material is a function of its backdrop, so this skin is **an approximation with an honest ledger**
    /// (``Theme/fidelityLedger``): the web draws a blur, a lift in colour and a tint, and does not bend the backdrop at the rim, which the real
    /// glass does.
    ///
    /// **Source of record:** the real macOS 27.2.1 glass on the owner's machine, read on 2026-11-29 through a throwaway SwiftUI window over
    /// nine greys, nine colours and a striped checker (`docs/SkinMeasurements.md`, "Liquid Glass, Phase 0 re-measure"). Light
    /// regular glass is linear in the backdrop (a = 0.52, tint about `#E2E2E2`), light and dark clear glass are linear too, and **dark regular
    /// glass is a curve** that no one tint fits (the best line is wrong by up to 23 levels at the ends, ledgered). The blur is a Gaussian of about
    /// 9 pt.
    ///
    /// **Chosen or assumed, not read:** the half-point edge line and the specular rim (a flat backdrop cannot show them), the tinted default
    /// button, the clear glass's blur, and every dimension. The face is the system sans: on an Apple platform that is SF Pro, elsewhere an honest
    /// fallback, and nothing is bundled.
    static var liquidGlass: Theme {
        var palette = Theme.swiss.palette
        // the accent is the system blue, set to the depth that white (light) and near-black (dark) text can sit on at 4.5:1
        palette.accent = Adaptive(light: ColorValue(RGB(rgb: 0x0A5FC4)), dark: ColorValue(RGB(rgb: 0x5AB0FF)), system: .blue)
        palette.onAccent = Adaptive(light: ColorValue(RGB(rgb: 0xFFFFFF)), dark: ColorValue(RGB(rgb: 0x07162B)))
        // two chart series that hold 3:1 against the ground in both appearances and stay apart under colour-vision simulation (a blue and an
        // orange), and the blue ramps Swiss already passes
        palette.series = [NamedAdaptive(name: "glass blue", color: Adaptive(light: ColorValue(RGB(rgb: 0x0A5FC4)), dark: ColorValue(RGB(rgb: 0x2F8FEA)))),
                          NamedAdaptive(name: "ember", color: Adaptive(light: ColorValue(RGB(rgb: 0xB84F00)), dark: ColorValue(RGB(rgb: 0xD8681A))))]
        // a muted grey that holds 3:1 on the ground (Swiss's is ledgered below it)
        palette.muted = Adaptive(light: ColorValue(RGB(rgb: 0x6E6E73)), dark: ColorValue(RGB(rgb: 0x9A9AA0)))
        palette.sequential = Theme.swiss.palette.extraRamps["sequentialBlue"] ?? palette.sequential
        palette.diverging = Theme.swiss.palette.extraRamps["divergingBlueOrange"] ?? palette.diverging
        palette.extraRamps = [:]
        palette.extras = glassExtras
        return Theme(id: "liquid-glass", name: "Liquid Glass (macOS 27)", structure: Theme.swiss.structure, palette: palette, appearances: .both,
                     conformance: .strict, surfaces: glassSurfaces, fidelityLedger: glassLedger)
    }

    /// The glass's colours. A tint carries its own alpha, per appearance, because the two fits differ: light regular `a = 0.52` over `#E2E2E2`,
    /// dark regular `a = 0.56` over `#4D4D4D` (a straight line through a curve), light clear `a = 0.33` over `#DADADA`, dark clear `a = 0.29`
    /// over `#575757`.
    private static var glassExtras: [String: Adaptive] {
        func tint(_ light: UInt32, _ lightAlpha: Double, _ dark: UInt32, _ darkAlpha: Double) -> Adaptive {
            Adaptive(light: ColorValue(RGB(rgb: light), alpha: lightAlpha), dark: ColorValue(RGB(rgb: dark), alpha: darkAlpha))
        }
        return [
            "glassTint": tint(0xE2E2E2, 0.52, 0x4D4D4D, 0.56),
            "glassClearTint": tint(0xDADADA, 0.33, 0x575757, 0.29),
            // assumed: a thin dark line around glass (darker than both sides over mid grey in both appearances) and a light line along the top
            "glassEdge": tint(0x000000, 0.25, 0x000000, 0.35),
            "glassRim": tint(0xFFFFFF, 0.55, 0xFFFFFF, 0.25),
            // what a surface becomes when transparency is reduced: a solid that the ink can be proven against
            "glassSolid": Adaptive(light: ColorValue(RGB(rgb: 0xEDEDF1)), dark: ColorValue(RGB(rgb: 0x2A2A2E))),
        ]
    }

    private static var glassSurfaces: SurfaceSet {
        func ref(_ name: String, _ opacity: Double = 1) -> ColourReference { ColourReference(source: name, opacity: opacity) }
        // a half-point line all round (the edge measured as one device pixel at 2x), darker than the glass
        let line = Edges(top: [EdgeStep(literal: ref("glassEdge"), 0.5)], leading: [EdgeStep(literal: ref("glassEdge"), 0.5)],
                         bottom: [EdgeStep(literal: ref("glassEdge"), 0.5)], trailing: [EdgeStep(literal: ref("glassEdge"), 0.5)])
        let foot = Edges(top: [], leading: [], bottom: [EdgeStep(literal: ref("glassEdge"), 0.5)], trailing: [])
        // the specular rim along the top (assumed)
        let rim = SurfaceLayer.shadow(ShadowLayer(shadow: ShadowSpec(colour: ref("glassRim"), radius: 0, x: 0, y: 1), inset: true))
        let blur = 9.0
        let lift = 1.8
        func glass(radius: CornerRadius, edges: Edges? = nil, tint: String = "glassTint", blur: Double = blur, lift: Double = lift, ink: String = "ink",
                   fidelity: Fidelity? = nil) -> SurfaceRecipe {
            SurfaceRecipe(layers: [.fill(ref(tint)), rim], edges: edges ?? line, radius: radius, backdropBlur: blur, ink: ref(ink), scale: .free,
                          backdropSaturation: lift, opaqueFallback: ref("glassSolid"), fidelity: fidelity)
        }
        // the default button is tinted with the accent (assumed: the probe measured only the plain glass button)
        let tinted = SurfaceRecipe(layers: [.fill(ref("accent", 0.8)), rim], edges: line, radius: .capsule, backdropBlur: blur, ink: ref("onAccent"), scale: .free,
                                   backdropSaturation: lift, opaqueFallback: ref("accent"), fidelity: .assumed)
        var disabled = glass(radius: .capsule, ink: "muted")
        disabled.layers = [.fill(ref("glassClearTint"))]
        let selection = SurfaceRecipe(layers: [.fill(ref("accent", 0.35))], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        func assumed(_ recipe: SurfaceRecipe) -> SurfaceRecipe {
            var recipe = recipe
            recipe.fidelity = .assumed
            return recipe
        }
        return SurfaceSet(recipes: [
            .window: [.rest: glass(radius: .uniform(26))],
            .panel: [.rest: glass(radius: .uniform(20))],
            // no system banner or chip was measured (assumed): a banner is a panel-glass strip with a tighter corner; a chip is clear glass, like a field, as a capsule
            .banner: [.rest: assumed(glass(radius: .uniform(14)))],
            .chip: [.rest: assumed(glass(radius: .capsule, tint: "glassClearTint", blur: 6, lift: 1.3))],
            // clear glass nests in a panel and follows its curve
            .field: [.rest: glass(radius: .concentric(inset: 6), tint: "glassClearTint", blur: 6, lift: 1.3, fidelity: .approximated)],
            .button: [.rest: glass(radius: .capsule), .disabled: disabled],
            .buttonDefault: [.rest: tinted],
            .menu: [.rest: glass(radius: .uniform(12))],
            .menuBar: [.rest: glass(radius: .uniform(0), edges: foot)],
            .selection: [.rest: selection],
        ])
    }

    /// What the look cannot claim, line by line.
    private static var glassLedger: [FidelityEntry] {
        [
            FidelityEntry(topic: "refraction", status: .notReproduced,
                          note: "The real glass bends what is behind its rim (stripes shift and bunch within about 20 pt of the edge in the 2026-11-29 probe). CSS has no lens; the web draws a blur, a lift in colour and a tint."),
            FidelityEntry(topic: "dark regular glass", status: .approximated,
                          note: "The real tint compresses brightness: over nine greys the glass climbs from 21 near black to a peak of 136 and falls to 133 over white. One straight line (a = 0.56, tint #4D4D4D) is wrong by up to 23 levels at the ends."),
            FidelityEntry(topic: "colour lift", status: .approximated,
                          note: "saturate(1.8) leaves greys exactly as measured (a grey has no saturation to lift) but fits the nine colours only roughly (about 7 levels RMS in light); dark glass over colour was read, not fitted."),
            FidelityEntry(topic: "edge line", status: .assumed,
                          note: "A half-point dark line exists over mid grey; its colour and strength cannot be separated from flat backdrops, so a 25% (light) and 35% (dark) black line is chosen."),
            FidelityEntry(topic: "specular rim", status: .assumed,
                          note: "A flat backdrop cannot show a highlight along the top, so a one-pixel white inner line is chosen."),
            FidelityEntry(topic: "banner and chip", status: .assumed,
                          note: "The system has no status banner or chip to measure: the banner is a panel-glass strip with a 14 pt corner and the chip is clear glass as a capsule."),
            FidelityEntry(topic: "tinted default button", status: .assumed,
                          note: "Only the plain glass button was measured; the accent tint at 80% is chosen."),
            FidelityEntry(topic: "clear glass blur", status: .approximated,
                          note: "Clear glass's tint was measured in both appearances; its blur was not separated from regular glass's, and 6 pt is chosen."),
            FidelityEntry(topic: "typeface off Apple platforms", status: .notReproduced,
                          note: "The system face is SF Pro; elsewhere the system sans stands in. Nothing is bundled."),
            FidelityEntry(topic: "reduced transparency and contrast detection", status: .approximated,
                          note: "prefers-reduced-transparency is read by Chrome 118, Safari 17.2 and later; an older browser ignores it and shows the glass. Increase contrast works from Chrome 96, Safari 14.1 and Firefox 101."),
        ]
    }
}
