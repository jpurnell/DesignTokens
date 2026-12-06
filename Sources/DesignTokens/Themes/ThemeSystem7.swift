#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

public extension Theme {
    /// System 7, the one-bit Macintosh look, as a theme (unreleased): black on white, one-pixel outlines, no bevel, no shadow, and a
    /// 50% checkerboard desktop. Light only; there is no dark appearance because the look has no third colour to make one from.
    ///
    /// **Source of record: pixels read from period screenshots** (`docs/SkinMeasurements.md`, System 7.0 section).
    /// What was measured: the only two colours are `#000000` and `#FFFFFF`; a button is a 1 px black outline on white with no bevel; the
    /// desktop is a 2 x 2 checkerboard. **Measured on a running System 7.0** (Infinite Mac, 2026-11-18): a button is 78 x 20 px with a 1 px
    /// outline and a corner that steps in two pixels (radius 3), and the default button has a 3 px ring, 1 px of white, then the outline.
    /// What was **not** measured and is chosen here: the pressed state (inverted), and the typeface (Chicago for the system face is general
    /// knowledge, named with the system sans as its fallback because the face is not installed on most machines).
    ///
    /// Every surface is `ScalePolicy.integer`: drawn at 1x, 2x or 3x and never in between, so the outlines stay one logical pixel wide.
    /// The ledger records what a two-colour palette cannot do (a chart's series are not distinguishable by colour; use direct labels and
    /// the pattern layers of ``SurfaceRecipe``).
    static var system7: Theme {
        Theme(id: "system7", name: "System 7 (1-bit)", structure: classicMacStructure(family: system7Family, monospace: macMonospace), palette: system7Palette,
              appearances: .lightOnly, conformance: system7Conformance, surfaces: system7Surfaces,
              windowControls: WindowControls(leading: [.close], trailing: [.zoom]), menus: system7Menus,
              fidelityLedger: [FidelityEntry(topic: "banner and chip", status: .assumed,
                                           note: "System 7 drew no status banner or chip, so the recipes are chosen to look right in its idiom: the banner is the panel's chrome and the chip is a flat box that does not look pressable.")])
    }

    /// Measured from the menu bar of the System 7.0 desktop capture: 20 rows, 19 of white and a black one under them, titles 43 px in after the
    /// apple and 15 px apart (8 px each side). The highlighted title (inverted) is assumed.
    private static var system7Menus: MenuMetrics {
        MenuMetrics(barHeight: 20, barInset: Insets(top: 0, leading: 0, bottom: 1, trailing: 0), itemHeight: 20, itemPadding: 8)
    }

    /// The Macintosh's fixed-pitch face is Monaco 9 (the Terminal, MPW and code windows): general knowledge, named first, then Menlo, which
    /// ships with macOS, then the system monospace. Not measured from a capture. Shared with Platinum.
    static var macMonospace: TextSpec {
        TextSpec(family: .named("Monaco", fallback: .named("Menlo", fallback: .mono)), size: 9, weight: 400, tracking: 0,
                 italic: false, uppercase: false, lineHeight: 1.25)
    }

    private static var system7Family: FontFamilyRef { .named("Chicago", fallback: .named("Geneva", fallback: .sans)) }

    private static var system7Palette: ThemePalette {
        typealias B = ThemeBuilders
        let black: UInt32 = 0x000000, white: UInt32 = 0xFFFFFF
        return ThemePalette(
            ink: B.adaptive(black), secondaryInk: B.adaptive(black), background: B.adaptive(white), surface: B.adaptive(white),
            rule: B.adaptive(black), accent: B.adaptive(black), onAccent: B.adaptive(white), link: B.adaptive(black),
            positive: B.adaptive(black), negative: B.adaptive(black), warning: B.adaptive(black), muted: B.adaptive(black),
            series: [B.series("black", black)],
            sequential: B.ramp([black, white]), diverging: B.ramp([black, white, black]),
            extras: ["dim": B.adaptive(0x808080)])
    }

    /// The structure shared by the fixed-metric skins (System 7, Platinum, OPENSTEP): the Macintosh skins have the same metrics and differ in
    /// the face; OPENSTEP passes its own control height.
    static func classicMacStructure(family system7Family: FontFamilyRef, controlHeight: Double = 20,
                                    monospace: TextSpec? = nil) -> Structure {
        typealias B = ThemeBuilders
        // Chicago 12 is the system font (menus, buttons, dialog text); sizes are the Macintosh's, and the line is 1.25 so a
        // 20 px control pads 2.5 px. Caption 10 is chosen, not measured: Geneva 9 is not legible in a fallback face.
        func role(_ style: TypeStyle, size: Double) -> TextSpec {
            var spec = B.uiRole(style)
            spec.family = system7Family
            spec.size = size
            spec.lineHeight = 1.25
            spec.weight = 400
            // the original systems set interface text in sentence case with no added spacing; the modern label style's capitals and
            // tracking would be an anachronism
            spec.uppercase = false
            spec.tracking = 0
            return spec
        }
        func chart(_ size: Double, _ weight: Int) -> TextSpec { B.text(system7Family, size, weight) }
        let type = TypeRoles(
            title: chart(17, B.bold), subtitle: chart(13, B.regular), axisTitle: chart(11, B.regular),
            axisLabel: chart(11, B.regular), seriesLabel: chart(12, B.regular), annotation: chart(11, B.regular),
            source: chart(11, B.regular), note: chart(11, B.regular), tag: chart(11, B.regular),
            label: role(.label, size: 12), caption: role(.caption, size: 10), body: role(.body, size: 12),
            heading: role(.heading, size: 12), uiTitle: role(.title, size: 12), display: role(.display, size: 24))
        let layout = LayoutSpec(
            margins: Insets(top: 6, leading: 8, bottom: 12, trailing: 8),
            gaps: Gaps(title: 4, subtitle: 12, plot: 8, source: 10, referenceLabel: 5),
            gutter: Double(Grid.gutter), columns: Grid.columns, baseUnit: Double(Grid.baseUnit),
            containerRadius: 0, controlRadius: 4, gridlines: .baselineOnly,
            annotationRadius: 0, cardBorder: 1, cardPadding: 16, cardChrome: .bordered,
            // Measured: System 7's push button is 20 px tall. That is under WCAG 2.2's 24 px minimum target size (2.5.8) and
            // the 44 pt touch floor; the conformance ledger covers colour only, so the deviation is recorded here, not flagged.
            controlHeight: controlHeight)
        let labels = LabelSpec(values: .aboveOrEnd, series: .direct, axisSide: .leading,
                               axisLabelPlacement: .besideAxis, sourceLine: true, valueHalo: 0)
        let marks = MarkSpec(lineWidth: 1, pointSize: 16, bandOpacity: 0, selectedLineWidth: 2,
                             barFill: .flat, barWidthRatio: 0.7, barCornerRadius: 0,
                             lineEnd: .none, defaultFill: .muted, defaultEmphasis: .latest, emphasisFill: .accent)
        return Structure(rules: B.rules(reference: LineSpec(weight: 1, dash: [])), type: type,
                         labels: labels, layout: layout, marks: marks, numbers: B.standardNumbers, monospace: monospace)
    }

    /// The control surfaces, in logical pixels on the one-bit grid.
    private static var system7Surfaces: SurfaceSet {
        func ref(_ name: String) -> ColourReference { ColourReference(source: name) }
        func step(_ name: String, _ width: Double) -> EdgeStep { EdgeStep(literal: ref(name), width) }
        func around(_ steps: [EdgeStep]) -> Edges { Edges(top: steps, leading: steps, bottom: steps, trailing: steps) }
        let outline = around([step("ink", 1)])
        // Measured from the Open dialog of System 7.0 (see SkinMeasurements.md): a 3 px ring, 1 px of white, the 1 px outline.
        let defaultRing = around([step("ink", 3), step("background", 1), step("ink", 1)])
        func recipe(fill: String, ink: String, edges: Edges?, radius: Double, layers: [SurfaceLayer]? = nil) -> SurfaceRecipe {
            SurfaceRecipe(layers: layers ?? [.fill(ref(fill))], edges: edges, radius: .uniform(radius), backdropBlur: nil,
                          ink: ref(ink), scale: .integer)
        }
        // Disabled (measured from the Open dialog of the System 7.0 capture): the outline stays black and the label is #808080, the one grey the
        // 1-bit screen shows for a dimmed label (it is a 50% pattern of black and white). Assumed: a disabled default button keeps its ring.
        // The keyboard focus ring is chosen (System 7 draws none): two black pixels outside the control.
        func focused(_ base: SurfaceRecipe) -> SurfaceRecipe {
            SurfaceRecipe(layers: base.layers + [.shadow(ShadowLayer(shadow: ShadowSpec(colour: ref("ink"), radius: 0, x: 0, y: 0), spread: 2))],
                          edges: base.edges, radius: base.radius, backdropBlur: nil, ink: base.ink, scale: .integer)
        }
        let buttonRest = recipe(fill: "background", ink: "ink", edges: outline, radius: 3)
        let buttonDefaultRest = recipe(fill: "background", ink: "ink", edges: defaultRing, radius: 7)
        let fieldRest = recipe(fill: "background", ink: "ink", edges: outline, radius: 0)
        let menuDim = SurfaceRecipe(layers: [], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("dim"), scale: .integer)
        let checkerboard = PatternSpec(literal: 2, 2, [ref("ink"), ref("background"), ref("background"), ref("ink")])
        func assumed(_ recipe: SurfaceRecipe) -> SurfaceRecipe {
            var recipe = recipe
            recipe.fidelity = .assumed
            return recipe
        }
        return SurfaceSet(recipes: [
            .desktop: [.rest: recipe(fill: "background", ink: "ink", edges: nil, radius: 0, layers: [.fill(ref("background")), .pattern(checkerboard)])],
            .window: [.rest: recipe(fill: "background", ink: "ink", edges: outline, radius: 0)],
            .panel: [.rest: recipe(fill: "surface", ink: "ink", edges: outline, radius: 0)],
            // no System 7 banner or chip exists; each is the plain outlined box the OS draws everything else with (assumed), square so a chip does not look like a button
            .banner: [.rest: assumed(recipe(fill: "surface", ink: "ink", edges: outline, radius: 0))],
            .chip: [.rest: assumed(recipe(fill: "background", ink: "ink", edges: outline, radius: 0))],
            .button: [.rest: buttonRest, .active: recipe(fill: "ink", ink: "background", edges: outline, radius: 3),
                      .disabled: recipe(fill: "background", ink: "dim", edges: outline, radius: 3), .focus: focused(buttonRest)],
            .buttonDefault: [.rest: buttonDefaultRest, .active: recipe(fill: "ink", ink: "background", edges: defaultRing, radius: 7),
                             .disabled: recipe(fill: "background", ink: "dim", edges: defaultRing, radius: 7), .focus: focused(buttonDefaultRest)],
            .field: [.rest: fieldRest, .disabled: recipe(fill: "background", ink: "dim", edges: outline, radius: 0), .focus: focused(fieldRest)],
            .menuBar: [.rest: recipe(fill: "background", ink: "ink", edges: Edges(top: [], leading: [], bottom: [step("ink", 1)], trailing: []), radius: 0)],
            .menuItem: [.hover: recipe(fill: "ink", ink: "background", edges: nil, radius: 0), .disabled: menuDim],
        ])
    }

    /// What the validator finds in a two-colour palette, recorded exactly. The one series is black, so it is below the lightness band
    /// (0.0 against 0.43) and has no chroma (0.0 against 0.1); there is nothing to separate it from, so the pairwise checks do not run.
    /// The sequential ramp runs black to white and its light end fails the ramp check (1.0 against 2.0). A chart in this theme labels
    /// series directly and tells them apart by pattern, not by colour.
    static var system7Conformance: Conformance {
        Conformance(kind: .ledger, entries: [
            ledgerFail(.lightnessBand, .light, "black", 0.0, 0.43),
            ledgerFail(.chromaFloor, .light, "black", 0.0, 0.1),
            ledgerFail(.rampLightEnd, .light, "sequential", 1.0, 2.0),
        ])
    }
}
