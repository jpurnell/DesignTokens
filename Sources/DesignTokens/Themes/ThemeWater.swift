#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

public extension Theme {
    /// Water, the look of Mac OS X 10.0 (2001), as a theme (unreleased): a pinstriped window, round "lights" for close, minimize and zoom, and
    /// grey and blue gel controls. Light only; the era has no dark appearance. Nothing later than Tiger is built (owner, 2026-11-28), and the
    /// registered name is "Water", not the era's own, which is Apple's.
    ///
    /// **This is the window layer** (slice 2 of the plan in `DesignTokens-project/plans/proposals/2026-11-20_AquaSkin.md`): the pinstripe, the window frame,
    /// the title bar, the three lights, the palette and the face. Buttons, fields, selection, menus, scroll bars and the dock follow in their
    /// own slices; until then a control is drawn by the shared components stylesheet.
    ///
    /// **Source of record, geometry and ground:** the Mac OS X 10.0 captures (GUIdebook, 2026-11-17): the pinstripe's four rows
    /// (`#F1F1F1 #FFFFFF #F1F1F1 #EAEAEA`, a 4 px period, flat across), the title bar's pinstripe and its `#7E7E7E` bottom line.
    /// **Source of record, the lights and the states:** a live Mac OS X 10.3 (Infinite Mac, 2026-11-28, read by keyboard; the owner chose 10.3
    /// for states and refinement): each light is a 14 px disc whose fill runs five stops top to bottom, with a dark rim that is near black on
    /// top and a dark tint of the fill at the sides and foot; an inactive window's lights are one grey disc.
    ///
    /// **Not measured, chosen here:** the window shadow, the desktop colour (the stock wallpaper is Apple's artwork and is not reproduced),
    /// the window's corners (square here; 10.0 rounds the top two), the lights' hover glyphs, the chart status colours and series, and the
    /// light rims' exact tints. The face is Lucida Grande, named first with Lucida Sans Unicode and then the system sans as the fallbacks
    /// (nothing is bundled); the sizes are the classic Macintosh skins' 12 point, which is 1 point under the system's 13.
    static var water: Theme {
        Theme(id: "water", name: "Water (Mac OS X 10.0)", structure: classicMacStructure(family: waterFamily, controlHeight: 22, monospace: macMonospace),
              palette: waterPalette, appearances: .lightOnly, conformance: .strict, surfaces: waterSurfaces,
              windowControls: WindowControls(leading: [.close, .minimize, .zoom], trailing: [], titleBar: waterTitleBar), scrollBar: waterScrollBar, menus: waterMenus,
              dock: DockMetrics(tileSize: 48, magnification: 1.5), icons: waterIcons,
              fidelityLedger: [FidelityEntry(topic: "banner and chip", status: .assumed,
                                           note: "Mac OS X 10.3 drew no status banner or chip, so the recipes are chosen to look right in its idiom: the banner is the panel's chrome and the chip is a flat box that does not look pressable.")])
    }

    /// The scroll bar: 14 px thick, both arrows together at the foot, each 14 px long (read from a live Mac OS X 10.3).
    private static var waterScrollBar: ScrollBarMetrics {
        ScrollBarMetrics(thickness: 14, arrowLength: 14, arrows: .together)
    }

    /// The menus: the bar is 22 px with a 1 px foot line; a row is 19 px with 18 px before its text for a check mark and 12 px after; a
    /// separator row is 12 px. The bar's 22 px and the open menu's rows, separator and padding were read from a 2x screenshot of a live 10.3 Finder
    /// menu (2026-12-01).
    private static var waterMenus: MenuMetrics {
        MenuMetrics(barHeight: 22, barInset: Insets(top: 0, leading: 0, bottom: 1, trailing: 0), itemHeight: 19, itemPadding: 8, menuWidth: 160,
                    menuInset: Insets(top: 4, leading: 0, bottom: 4, trailing: 0), itemInset: Insets(top: 0, leading: 18, bottom: 0, trailing: 12),
                    separatorHeight: 12)
    }

    /// The title bar of a 10.0 or 10.3 window: 22 px high, the lights 14 px across and 6 px apart, the first 8 px in (read from a live 10.3
    /// dialog at twice the pixel density: centres 20.6 px apart, the first 14.4 px from the left edge). There are no stripes between the lights
    /// and the title, so the stripes' height is zero.
    private static var waterTitleBar: TitleBarMetrics {
        TitleBarMetrics(height: 22, inset: Insets(top: 4, leading: 8, bottom: 4, trailing: 8), boxSize: 14, gap: 6, stripeHeight: 0, boxGap: 6,
                        controlShape: .circle)
    }

    private static var waterFamily: FontFamilyRef { .named("Lucida Grande", fallback: .named("Lucida Sans Unicode", fallback: .sans)) }

    private static var waterPalette: ThemePalette {
        typealias B = ThemeBuilders
        // The light discs' five stops, top to bottom, from a live Mac OS X 10.3 (2x screenshot, sampled down each disc's centre line). The close
        // and minimize lights are from the Connect To Server dialog and an active Finder window, the zoom light from the Finder window, and the grey
        // from the same windows made inactive.
        var extras: [String: Adaptive] = [
            "pinstripeLight": B.adaptive(0xF1F1F1), "pinstripeWhite": B.adaptive(0xFFFFFF), "pinstripeDark": B.adaptive(0xEAEAEA),
            "desktop": B.adaptive(0x5B87B8), "selection": B.adaptive(0x4873D0),
            "lightRimTop": B.adaptive(0x1A1A1A), "lightRimDim": B.adaptive(0x989898), "lightRimTopDim": B.adaptive(0x494949),
            "closeRim": B.adaptive(0x795048), "minimizeRim": B.adaptive(0x848241), "zoomRim": B.adaptive(0x6D8243),
        ]
        let discs: [(String, [UInt32])] = [
            ("close", [0xB86860, 0xC7675B, 0xE99288, 0xEFB9AE, 0xD9A69C]),
            ("minimize", [0xD8A95D, 0xECB556, 0xF7DB7C, 0xFDFC9F, 0xE6E38E]),
            ("zoom", [0x90B55F, 0x95C156, 0xC0E980, 0xE1FCA2, 0xCCE391]),
            ("dim", [0xCCCCCC, 0xBEBEBE, 0xCFCFCF, 0xDEDEDE, 0xCCCCCC]),
        ]
        // Controls, from the 10.3 push button, pressed button, disabled button and text field readings; the default button's blue is the
        // Mac OS X 10.0 gel. Each list is a gradient's stops top to bottom, named name0, name1, ...
        let controls: [(String, [UInt32])] = [
            ("btn", [0xF3F3F3, 0xECECEC, 0xDADADA, 0xE6E6E6, 0xF3F3F3, 0xFFFFFF]),
            ("btnOff", [0xEBEBEB, 0xEDEDED, 0xE4E4E4, 0xF7F7F7]),
            ("btnHeld", [0xBDCCE6, 0x9DBDE4, 0x76A5E3, 0x80AEEB, 0x93C0FA, 0xB2E2FC]),
            ("menuBar", [0xFAFAFA, 0xEAEAEA, 0xE8E8E8]),
            ("lit", [0x5A98DD, 0x265BC5]),
            ("groove", [0xB8B8B8, 0xD3D3D3, 0xEBEBEB, 0xFCFCFC, 0xEFEFEF]),
            ("thumb", [0x80A5DB, 0xA0BFE5, 0x96B9E6, 0x6495E0, 0x76A6EA, 0x99CBFA, 0xB1E5FC, 0xA9D9FB]),
            ("thumbHeld", [0x6E93CB, 0x88A8D3, 0x7FA1D6, 0x4F7FCB, 0x5F8DDB, 0x7FB0E5, 0x98D0EE, 0x90C4EB]),
            ("thumbOff", [0xE1E1E1, 0xF6F6F6, 0xDADADA, 0xE7E7E7, 0xEEEEEE, 0xF7F7F7]),
            // the default button, read from a live 10.3's Log Out dialog (a screen recording, 2026-12-02): the darkest and palest frames of its
            // pulse, one stop per chosen guest row of the 20 px button (the step at 45% is the hard step between the bands)
            ("gelPeak", [0xBCC6E6, 0xA7C4E6, 0x98BDE0, 0x8CB6E0, 0x8AB6E8, 0x61A1EA, 0x68AAEF, 0x7BBBFC, 0x87C9FB, 0x92D8FE, 0x9DE8FC, 0x9BEEF9]),
            // the General Preferences controls (a 2x screenshot of a live 10.3, read 2026-12-02), one stop per chosen guest row
            ("chk", [0xF9F9F9, 0xF3F3F3, 0xEFEFEF, 0xECECEC, 0xE9E9E9, 0xE9E9E9, 0xDADADA, 0xDFDFDF, 0xE6E6E6, 0xEDEDED, 0xF7F7F7, 0xFFFFFF, 0xFFFFFF]),
            ("chkOn", [0xC9D5EC, 0xA4C1E3, 0x9AB9E0, 0x87ADDD, 0x87ADDD, 0x5F93DC, 0x6EA3E9, 0x7EB2F8, 0x8EC1FA, 0x9CD3FB, 0xB3EFFD, 0xC4FDFE]),
            ("popup", [0xFCFCFC, 0xF0F0F0, 0xEDEDED, 0xECECEC, 0xECECEC, 0xE1E1E1, 0xE6E6E6, 0xECECEC, 0xF3F3F3, 0xF8F8F8, 0xFFFFFF, 0xFFFFFF]),
            ("sliderTrack", [0x565656, 0x767676, 0x929292, 0xA6A6A6, 0xB0B0B0]),
            ("sliderThumb", [0xCDD5EA, 0x9DBADE, 0x82A7D6, 0x7BA3D3, 0x719BD3, 0x719BD3, 0x5386CE, 0x6295DA, 0x75A7E8, 0x85B5F7, 0x93C4FA, 0xA4D5FB, 0xB4E4FC, 0xBDF0FD, 0xC8F9FE, 0xD0FDFE, 0xD9FEFE, 0xE5FEFF]),
            ("gel", [0xB7BDE0, 0xA3B7DE, 0x8EAFDE, 0x72A5DA, 0x6CA4E0, 0x3C87DA, 0x4591E3, 0x54A0F4, 0x60AFFE, 0x6ABDFE, 0x71CBFD, 0x70CDF7]),
        ]
        for (name, stops) in discs + controls {
            for (index, value) in stops.enumerated() { extras["\(name)\(index)"] = B.adaptive(value) }
        }
        let lines: [String: UInt32] = [
            "btnOutline": 0x6D6D6D, "dockSlab": 0x7582A3, "dockTopLine": 0x1B3068, "menuLine": 0xACACAC, "grooveLine": 0xABABAB, "thumbBlue": 0x1538AC, "thumbDark": 0x5C5C5C, "thumbCapTop": 0x2655B2,
            "thumbCapFoot": 0x676767, "thumbOffEdge": 0x8C8C8C, "thumbOffCap": 0xADADAD, "arrowLine": 0x9E9E9E, "arrowGlyph": 0x434343, "menuRule": 0xCDD0D2, "menuRuleLight": 0xEEF0F2, "menuTopLine": 0x838383, "menuStripeA": 0xEAEDEF, "menuStripeB": 0xE9ECEF, "menuStripeC": 0xE5E8EB, "menuStripeD": 0xE6E9EB, "btnOffOutline": 0xACACAC, "btnHeldOutline": 0x758DC3, "chkTop": 0x666666, "chkLeft": 0xABABAB, "chkFoot": 0x343434, "chkRight": 0xA6A6A6, "chkOnTop": 0x000058, "chkOnSide": 0x115EC8, "chkOnFoot": 0x353535, "popupTop": 0x8B8B8B, "popupSide": 0x8B8B8B, "popupFoot": 0x505050, "popupCell": 0x7BAEF0, "sliderThumbTop": 0x000061, "sliderThumbSide": 0x4075C2, "sliderThumbFoot": 0x7C7C7C, "gelTop": 0x24248E, "gelSide": 0x115EC8, "gelFoot": 0x555557, "focusGlow": 0x849CB5, "sheetStripeA": 0xECECEC, "sheetStripeB": 0xF0F0F0, "sheetTop0": 0xE7E7E7, "sheetTop1": 0xCACACA, "sheetTop2": 0x989898,
            "fieldOutline": 0x7C7C7C, "fieldInner": 0xC3C3C3, "fieldFoot": 0xDDDDDD,
        ]
        for (name, value) in lines { extras[name] = B.adaptive(value) }
        return ThemePalette(
            ink: B.adaptive(0x000000), secondaryInk: B.adaptive(0x4D4D4D), background: B.adaptive(0xF1F1F1), surface: B.adaptive(0xFFFFFF),
            rule: B.adaptive(0x7E7E7E), accent: B.adaptive(0x4873D0), onAccent: B.adaptive(0xFFFFFF), link: B.adaptive(0x2F5FB8),
            positive: B.adaptive(0x2E7D32), negative: B.adaptive(0xB3261E), warning: B.adaptive(0x8A5A00), muted: B.adaptive(0x6B6B6B),
            series: [B.series("gel blue", 0x3F7FD6), B.series("light red", 0xB5472E)],
            sequential: B.ramp([0x86A9E0, 0x5F8DD6, 0x3F72C8, 0x2652B0, 0x0F3A8A]),
            diverging: B.ramp([0x3F72C8, 0xF1F1F1, 0xB3261E]),
            extras: extras)
    }

    /// The surfaces of the window layer, in logical pixels, drawn at any scale (`ScalePolicy.free`).
    private static var waterSurfaces: SurfaceSet {
        func ref(_ name: String) -> ColourReference { ColourReference(source: name) }
        func step(_ name: String, _ width: Double = 1) -> EdgeStep { EdgeStep(literal: ref(name), width) }
        func gradient(_ names: [String]) -> GradientSpec {
            // a gradient has at least two stops; one name is a flat colour, and the guard keeps the division safe
            guard names.count > 1 else { return GradientSpec(literalAngle: 180, names.map { GradientStop(colour: ref($0), position: 0) } + names.map { GradientStop(colour: ref($0), position: 1) }) }
            let last = Double(names.count - 1)
            return GradientSpec(literalAngle: 180, names.enumerated().map { GradientStop(colour: ref($0.element), position: Double($0.offset) / last) })
        }
        // the pinstripe: four rows, top to bottom, smooth so a zoom filters it instead of doubling pixels
        let stripe = PatternSpec(literal: 1, 4, [ref("pinstripeLight"), ref("pinstripeWhite"), ref("pinstripeLight"), ref("pinstripeDark")], smooth: true)
        func ground(_ edges: Edges?, ink: String = "ink", shadow: ShadowLayer? = nil) -> SurfaceRecipe {
            var layers: [SurfaceLayer] = [.fill(ref("pinstripeLight")), .pattern(stripe)]
            if let shadow { layers.append(.shadow(shadow)) }
            return SurfaceRecipe(layers: layers, edges: edges, radius: .uniform(0), backdropBlur: nil, ink: ref(ink), scale: .free)
        }
        let outline = Edges(top: [step("rule")], leading: [step("rule")], bottom: [step("rule")], trailing: [step("rule")])
        // chosen: a soft drop shadow under the window
        let windowShadow = ShadowLayer(shadow: ShadowSpec(colour: ColourReference(source: "ink", opacity: 0.4), radius: 20, x: 0, y: 8))
        // the title bar is the same pinstripe with the window's line along its foot
        let barEdges = Edges(top: [], leading: [], bottom: [step("rule")], trailing: [])
        // a light: a 14 px disc, near-black rim on top, a dark tint of the fill at the sides and the foot (read from a live Mac OS X 10.3)
        func light(_ name: String, rim: String, top: String = "lightRimTop") -> SurfaceRecipe {
            let sides = [step(rim)]
            return SurfaceRecipe(layers: [.gradient(gradient((0..<5).map { "\(name)\($0)" }))],
                                 edges: Edges(top: [step(top)], leading: sides, bottom: sides, trailing: sides),
                                 radius: .capsule, backdropBlur: nil, ink: ref("ink"), scale: .free)
        }
        let dim = light("dim", rim: "lightRimDim", top: "lightRimTopDim")

        // Controls. A gel is a gradient whose stops sit at the given positions; two stops at one position are the hard step between the bands.
        func gel(_ name: String, _ positions: [Double]) -> SurfaceLayer {
            .gradient(GradientSpec(literalAngle: 180, positions.enumerated().map { GradientStop(colour: ref("\(name)\($0.offset)"), position: $0.element) }))
        }
        func ring(_ name: String) -> Edges {
            let side = [step(name)]
            return Edges(top: side, leading: side, bottom: side, trailing: side)
        }
        func capsule(_ layers: [SurfaceLayer], _ edges: Edges, ink: String = "ink") -> SurfaceRecipe {
            SurfaceRecipe(layers: layers, edges: edges, radius: .capsule, backdropBlur: nil, ink: ref(ink), scale: .free)
        }
        // keyboard focus: a blue glow outside the outline, #849CB5 at the edge and about 3 px wide (read from a live 10.3)
        func glowing(_ base: SurfaceRecipe) -> SurfaceRecipe {
            var next = base
            next.pulse = nil
            next.layers.append(.shadow(ShadowLayer(shadow: ShadowSpec(colour: ref("focusGlow"), radius: 3, x: 0, y: 0), spread: 1)))
            return next
        }
        // the grey button's two bands step at 55% of the height (10.3)
        let greyBands: [Double] = [0, 0.55, 0.55, 0.7, 0.9, 1]
        let heldBands: [Double] = [0, 0.55, 0.55, 0.65, 0.8, 1]
        let buttonRest = capsule([gel("btn", greyBands)], ring("btnOutline"))
        let buttonOff = capsule([gel("btnOff", [0, 0.55, 0.55, 1])], ring("btnOffOutline"), ink: "muted")
        let buttonHeld = capsule([gel("btnHeld", heldBands)], ring("btnHeldOutline"))
        // the default button is the 10.3 blue gel, read from a live Log Out dialog (2026-12-02): a navy top line, blue sides (one row read), a grey
        // foot, and a hard step at 45% of the height. The highlight is already in the readings, so no gloss is laid over it. The soft shadow rows
        // under the foot (#AAA9AA, #DCDBDC) are not drawn.
        let gelBands: [Double] = [0.075, 0.175, 0.225, 0.325, 0.45, 0.45, 0.525, 0.625, 0.725, 0.825, 0.925, 0.975]
        let gelEdges = Edges(top: [step("gelTop")], leading: [step("gelSide")], bottom: [step("gelFoot")], trailing: [step("gelSide")])
        var defaultRest = capsule([gel("gel", gelBands)], gelEdges)
        // the default button breathes between the darkest and palest frames of the recording: one full cycle per guest second, so half a second
        // each way (the guest's own countdown ticked at the same rate as the pulse's cycle, so this is guest time, not the emulator's speed)
        defaultRest.pulse = PulseSpec(layer: 0, period: 0.5, alternate: GradientSpec(literalAngle: 180, gelBands.enumerated().map { GradientStop(colour: ref("gelPeak\($0.offset)"), position: $0.element) }))
        // The General Preferences controls (a 2x screenshot of a live 10.3, 2026-12-01, read 2026-12-02). A checkbox is 14 guest rows with a step at
        // row 6; the checked one is the default button's blue gel, the unchecked one the grey button's. The corner radius, the checked box's sides, the
        // popup's sides, a thumb's radius and the checked box's row 4 (the tick covers it, so it takes row 3's neighbour) are chosen. Not drawn: the
        // tick, the thumb's pointed foot, the soft shadow rows under a foot, and the popup stepper's left edge line and any gradient in its cell.
        func box(_ name: String, _ positions: [Double], _ edges: Edges, radius: CornerRadius, extra: [SurfaceLayer] = []) -> SurfaceRecipe {
            SurfaceRecipe(layers: [gel(name, positions)] + extra, edges: edges, radius: radius, backdropBlur: nil, ink: ref("ink"), scale: .free)
        }
        func sides(_ top: String, _ left: String, _ foot: String, _ right: String) -> Edges {
            Edges(top: [step(top)], leading: [step(left)], bottom: [step(foot)], trailing: [step(right)])
        }
        // The centre of each listed row of a control `height` rows tall, as a fraction of it. The stops are written as a few small typed
        // values rather than one long chain of `+` and `map`: Xcode 26's type checker gives up on the chain ("unable to type-check this
        // expression in reasonable time"), where Xcode 27's does not.
        func rowCentres(_ rows: [Int], of height: Double) -> [Double] {
            guard height > 0 else { return [] }
            var centres: [Double] = []
            for row in rows { centres.append((Double(row) + 0.5) / height) }
            return centres
        }
        func stops(above: [Int], step: Double, below: [Int], of height: Double) -> [Double] {
            var all: [Double] = rowCentres(above, of: height)
            all.append(step)
            all.append(step)
            all.append(contentsOf: rowCentres(below, of: height))
            return all
        }
        let step14 = 6.0 / 14
        let checkbox = box("chk", stops(above: [1, 2, 3, 4, 5], step: step14, below: [7, 8, 9, 10, 11, 12], of: 14),
                           sides("chkTop", "chkLeft", "chkFoot", "chkRight"), radius: .uniform(2))
        let checkboxOn = box("chkOn", stops(above: [1, 2, 3, 5], step: step14, below: [7, 8, 9, 10, 11, 12], of: 14),
                             sides("chkOnTop", "chkOnSide", "chkOnFoot", "chkOnSide"), radius: .uniform(2))
        let step21 = 9.0 / 21
        let popupCell = SurfaceLayer.inset(by: Insets(top: 1, leading: 99, bottom: 1, trailing: 1), height: nil, radius: .uniform(3), paint: .fill(ref("popupCell")))
        let popup = box("popup", stops(above: [1, 3, 5, 8], step: step21, below: [10, 12, 14, 16, 18, 19], of: 21),
                        sides("popupTop", "popupSide", "popupFoot", "popupSide"), radius: .uniform(4), extra: [popupCell])
        let sliderTrack = SurfaceRecipe(layers: [gel("sliderTrack", (0..<5).map { (Double($0) + 0.5) / 5 })], edges: nil, radius: .capsule, backdropBlur: nil, ink: ref("ink"), scale: .free)
        let step19 = 6.0 / 19
        let sliderThumb = box("sliderThumb", stops(above: [1, 2, 3, 4, 5], step: step19, below: [7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17], of: 19),
                              sides("sliderThumbTop", "sliderThumbSide", "sliderThumbFoot", "sliderThumbSide"), radius: .uniform(3))
        // a text field: white, a #7C7C7C outline, a lighter line inside it, and a pale line under the foot (read from a live 10.3)
        let fieldSide = [step("fieldOutline"), step("fieldInner")]
        let fieldEdges = Edges(top: fieldSide, leading: fieldSide, bottom: [step("fieldOutline"), step("fieldFoot")], trailing: fieldSide)
        let fieldRest = SurfaceRecipe(layers: [.fill(ref("surface"))], edges: fieldEdges, radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        // The sheet (10.3 Customize Toolbar, 2026-12-01 screenshot): a four-row grey pinstripe (two rows #ECECEC, two #F0F0F0), three rows along the
        // top, and a shadow at the sides. The shadow is a fit to the seven guest pixels read over white (0.24 at the edge down to nothing), not a reading.
        let sheetShadow = ShadowLayer(shadow: ShadowSpec(colour: ColourReference(source: "ink", opacity: 0.55), radius: 6, x: 0, y: 0))
        let sheetStripe = PatternSpec(literal: 1, 4, [ref("sheetStripeA"), ref("sheetStripeA"), ref("sheetStripeB"), ref("sheetStripeB")], smooth: true)
        let sheetBox = SurfaceRecipe(layers: [.fill(ref("sheetStripeA")), .pattern(sheetStripe), .shadow(sheetShadow)],
                                     edges: Edges(top: [step("sheetTop0"), step("sheetTop1"), step("sheetTop2")], leading: [], bottom: [], trailing: []),
                                     radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        // Menus. The bar, the lit row and the open menu are read from 10.3: the bar's gradient, the sidebar's selection blue (a lit row borrows
        // it), and (2026-12-01, a 2x screenshot of the Finder menu) the open menu's four-row blue-grey pinstripe, its one top line with no outline
        // on the other sides, and its separator. The menu's shadow is a fit to the three sides that show (black, 0.74 peak, 8 down, 14 blur), not a
        // reading.
        func gradientRecipe(_ name: String, _ positions: [Double], edges: Edges? = nil, ink: String = "ink") -> SurfaceRecipe {
            SurfaceRecipe(layers: [gel(name, positions)], edges: edges, radius: .uniform(0), backdropBlur: nil, ink: ref(ink), scale: .free)
        }
        let barFoot = Edges(top: [], leading: [], bottom: [step("menuLine")], trailing: [])
        let litRow = gradientRecipe("lit", [0, 1], ink: "surface")
        let dimRow = SurfaceRecipe(layers: [], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("muted"), scale: .free)
        let menuShadow = ShadowLayer(shadow: ShadowSpec(colour: ColourReference(source: "ink", opacity: 0.74), radius: 14, x: 0, y: 8))
        let menuStripe = PatternSpec(literal: 1, 4, [ref("menuStripeA"), ref("menuStripeB"), ref("menuStripeC"), ref("menuStripeD")], smooth: true)
        let menuBox = SurfaceRecipe(layers: [.fill(ref("menuStripeA")), .pattern(menuStripe), .shadow(menuShadow)],
                                    edges: Edges(top: [step("menuTopLine")], leading: [], bottom: [], trailing: []),
                                    radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        // a twelve-pixel row over nothing: a dark line at pixel 5 and a light line under it at pixel 6
        let clear = ColourReference(source: "surface", opacity: 0)
        let rule = ref("menuRule")
        let ruleLight = ref("menuRuleLight")
        let ruleStops: [(ColourReference, Double)] = [(clear, 0), (clear, 5.0 / 12), (rule, 5.0 / 12), (rule, 6.0 / 12), (ruleLight, 6.0 / 12), (ruleLight, 7.0 / 12),
                                                      (clear, 7.0 / 12), (clear, 1)]
        let separator = SurfaceRecipe(layers: [.gradient(GradientSpec(literalAngle: 180, ruleStops.map { GradientStop(colour: $0.0, position: $0.1) }))],
                                      edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        // The scroll bar, written for a horizontal bar and turned for a vertical one. 10.3's vertical bar shades across its width, so here the
        // gradients run top to bottom (across the thickness); the track's outline is on its leading side, which is the top here.
        let grooveEdges = Edges(top: [step("grooveLine")], leading: [], bottom: [], trailing: [])
        let groove = gradientRecipe("groove", [0, 0.3, 0.55, 0.8, 1], edges: grooveEdges)
        func thumb(_ name: String, _ positions: [Double], _ edges: Edges) -> SurfaceRecipe {
            SurfaceRecipe(layers: [gel(name, positions)], edges: edges, radius: .capsule, backdropBlur: nil, ink: ref("ink"), scale: .free)
        }
        let thumbBands: [Double] = [0, 0.15, 0.3, 0.45, 0.6, 0.8, 0.9, 1]
        let thumbEdges = Edges(top: [step("thumbBlue")], leading: [step("thumbCapTop")], bottom: [step("thumbDark")], trailing: [step("thumbCapFoot")])
        let thumbOffEdges = Edges(top: [step("thumbOffEdge")], leading: [step("thumbOffCap")], bottom: [step("thumbDark")], trailing: [step("thumbOffEdge")])
        // an arrow: the grey button's bands under a solid triangle (chosen: an original glyph), a hairline round it
        func triangle(pointingLeading: Bool) -> PatternSpec {
            let drawn = ref("arrowGlyph")
            let clear = ColourReference(source: "arrowGlyph", opacity: 0)
            var cells: [ColourReference] = []
            for row in 0..<14 {
                for column in 0..<14 {
                    let across = pointingLeading ? column - 4 : 9 - column
                    let reach = Double(across) * 0.8 + 0.5
                    cells.append(across >= 0 && across <= 5 && abs(Double(row) - 6.5) <= reach ? drawn : clear)
                }
            }
            return PatternSpec(literal: 14, 14, cells, smooth: true)
        }
        func arrow(pointingLeading: Bool) -> SurfaceRecipe {
            SurfaceRecipe(layers: [gel("btn", greyBands), .pattern(triangle(pointingLeading: pointingLeading))], edges: ring("arrowLine"),
                          radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        }
        // The dock: the 10.3 slab, flat #7582A3 with a #1B3068 line along its top (read from a live 10.3). The tile is bare: the icon is the tile. A tile grows 1.5 times under the pointer (chosen).
        let shelf = SurfaceRecipe(layers: [.fill(ref("dockSlab"))], edges: Edges(top: [step("dockTopLine")], leading: [], bottom: [], trailing: []),
                                  radius: .uniform(0), backdropBlur: nil, ink: ref("surface"), scale: .free)
        let dockTile = SurfaceRecipe(layers: [], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("surface"), scale: .free)
        var fieldOff = fieldRest
        fieldOff.ink = ref("muted")
        func assumed(_ recipe: SurfaceRecipe) -> SurfaceRecipe {
            var recipe = recipe
            recipe.fidelity = .assumed
            return recipe
        }
        return SurfaceSet(recipes: [
            .desktop: [.rest: SurfaceRecipe(layers: [.fill(ref("desktop"))], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("surface"), scale: .free)],
            .window: [.rest: ground(outline, shadow: windowShadow), .disabled: ground(outline, ink: "muted", shadow: windowShadow)],
            // no Aqua banner or chip exists (assumed): a banner is the panel's flat box; a chip is the same outline as a capsule, flat, so it does not take the button's gel
            .banner: [.rest: assumed(SurfaceRecipe(layers: [.fill(ref("surface"))], edges: outline, radius: .uniform(6), backdropBlur: nil, ink: ref("ink"), scale: .free))],
            .chip: [.rest: assumed(SurfaceRecipe(layers: [.fill(ref("surface"))], edges: outline, radius: .capsule, backdropBlur: nil, ink: ref("ink"), scale: .free))],
            .panel: [.rest: SurfaceRecipe(layers: [.fill(ref("surface"))], edges: outline, radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)],
            .titleBar: [.rest: ground(barEdges), .disabled: ground(barEdges, ink: "muted")],
            // an inactive window's lights are all one grey disc
            .windowBox: [.rest: light("close", rim: "closeRim"), .disabled: dim],
            .windowBoxMinimize: [.rest: light("minimize", rim: "minimizeRim"), .disabled: dim],
            .windowBoxZoom: [.rest: light("zoom", rim: "zoomRim"), .disabled: dim],
            .button: [.rest: buttonRest, .active: buttonHeld, .disabled: buttonOff, .focus: glowing(buttonRest)],
            .buttonDefault: [.rest: defaultRest, .active: buttonHeld, .disabled: buttonOff, .focus: glowing(defaultRest)],
            .checkbox: [.rest: checkbox], .checkboxChecked: [.rest: checkboxOn], .popupButton: [.rest: popup],
            .sliderTrack: [.rest: sliderTrack], .sliderThumb: [.rest: sliderThumb],
            .field: [.rest: fieldRest, .disabled: fieldOff, .focus: glowing(fieldRest)],
            .menuBar: [.rest: gradientRecipe("menuBar", [0, 2.0 / 3, 1], edges: barFoot)],
            .menu: [.rest: menuBox],
            .sheet: [.rest: sheetBox],
            .menuSeparator: [.rest: separator],
            .menuItem: [.hover: litRow, .disabled: dimRow],
            .menuBarItem: [.hover: litRow, .disabled: dimRow],
            .scrollTrack: [.rest: groove],
            .scrollThumb: [.rest: thumb("thumb", thumbBands, thumbEdges), .active: thumb("thumbHeld", thumbBands, thumbEdges),
                           .disabled: thumb("thumbOff", [0, 0.2, 0.4, 0.6, 0.8, 1], thumbOffEdges)],
            .scrollArrowStart: [.rest: arrow(pointingLeading: true)],
            .scrollArrowEnd: [.rest: arrow(pointingLeading: false)],
            .dockShelf: [.rest: shelf],
            .dockTile: [.rest: dockTile],
            .selection: [.rest: SurfaceRecipe(layers: [.fill(ref("selection"))], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("surface"), scale: .free)],
        ])
    }
}
