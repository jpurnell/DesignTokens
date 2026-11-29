import Foundation
import Testing
@testable import DesignTokens

/// The model additions the Water skin (Mac OS X 10.0's look) needs, one per suite: a smooth pattern, an inset layer (the gel's gloss) and
/// a round control shape. Each is optional and absent from the JSON of every theme that does not use it, so each test compares the feature
/// with the same recipe without it.
private func ref(_ name: String, _ opacity: Double = 1) -> ColourReference { ColourReference(source: name, opacity: opacity) }

private func json<T: Encodable>(_ value: T) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    return String(decoding: try encoder.encode(value), as: UTF8.self)
}

// MARK: - PatternSpec.smooth

@Suite("Water model: smooth patterns")
struct SmoothPatternTests {
    private func stripe(smooth: Bool) throws -> PatternSpec {
        try PatternSpec(width: 1, height: 4, cells: [ref("ink"), ref("background"), ref("background"), ref("background")], smooth: smooth)
    }

    private func recipe(_ tile: PatternSpec) -> SurfaceRecipe {
        SurfaceRecipe(layers: [.pattern(tile)], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
    }

    @Test("a pattern is not smooth unless it says so")
    func defaultIsCrisp() throws {
        let plain = try PatternSpec(width: 1, height: 4, cells: Array(repeating: ref("ink"), count: 4))
        #expect(!plain.smooth)
    }

    @Test("a crisp pattern writes no smooth key, and a smooth one writes it")
    func jsonKey() throws {
        #expect(!(try json(stripe(smooth: false))).contains("smooth"))
        #expect(try json(stripe(smooth: true)).contains("\"smooth\":true"))
    }

    @Test("a pattern written before the key existed decodes as crisp")
    func legacyDecodes() throws {
        let legacy = "{\"width\":1,\"height\":1,\"cells\":[{\"source\":\"ink\",\"opacity\":1}]}"
        let decoded = try JSONDecoder().decode(PatternSpec.self, from: Data(legacy.utf8))
        #expect(!decoded.smooth)
    }

    @Test("a smooth pattern survives a round trip")
    func roundTrip() throws {
        let tile = try stripe(smooth: true)
        let back = try JSONDecoder().decode(PatternSpec.self, from: JSONEncoder().encode(tile))
        #expect(back == tile)
        #expect(back.smooth)
    }

    @Test("a crisp pattern is pixelated, a smooth one is not, and nothing else in the declarations differs")
    func cssDiffersOnlyInSampling() throws {
        let resolve: (ColourReference) -> String = { $0.source }
        let crisp = SurfaceCSS.declarations(for: recipe(try stripe(smooth: false)), resolve: resolve)
        let smooth = SurfaceCSS.declarations(for: recipe(try stripe(smooth: true)), resolve: resolve)
        #expect(crisp.contains("image-rendering: pixelated"))
        #expect(!smooth.contains("image-rendering: pixelated"))
        #expect(!smooth.contains { $0.hasPrefix("image-rendering") })
        // the same recipe with the sampler removed from the crisp output is the smooth output apart from the tile's shape-rendering
        let withoutSampler = crisp.filter { $0 != "image-rendering: pixelated" }
        #expect(withoutSampler.count == smooth.count)
        #expect(smooth.contains { $0.hasPrefix("background-size: 1px 4px") })
    }

    @Test("the tile of a smooth pattern is drawn with geometric precision, a crisp one with crisp edges")
    func tileShapeRendering() throws {
        let resolve: (ColourReference) -> String = { $0.source }
        #expect(SurfaceCSS.pattern(try stripe(smooth: false), resolve: resolve).contains("crispEdges"))
        let smooth = SurfaceCSS.pattern(try stripe(smooth: true), resolve: resolve)
        #expect(smooth.contains("geometricPrecision"))
        #expect(!smooth.contains("crispEdges"))
    }

    @Test("transposing a recipe keeps a pattern's smoothness")
    func transposeKeepsSmooth() throws {
        let turned = recipe(try stripe(smooth: true)).transposed
        guard case .pattern(let tile)? = turned.layers.first else { Issue.record("no pattern layer"); return }
        #expect(tile.smooth)
        #expect(tile.width == 4 && tile.height == 1)
    }
}

// MARK: - SurfaceLayer.inset

@Suite("Water model: inset layers")
struct InsetLayerTests {
    private let side = Insets(top: 1, leading: 1, bottom: 0, trailing: 1)

    private func gloss() throws -> GradientSpec {
        try GradientSpec(angleDegrees: 180, stops: [GradientStop(colour: ref("background", 0.9), position: 0), GradientStop(colour: ref("background", 0.1), position: 1)])
    }

    private func button(inset: Bool) throws -> SurfaceRecipe {
        var layers: [SurfaceLayer] = [.fill(ref("surface"))]
        if inset { layers.append(.inset(by: side, height: 0.5, radius: .uniform(8), paint: .gradient(try gloss()))) }
        return SurfaceRecipe(layers: layers, edges: nil, radius: .capsule, backdropBlur: nil, ink: ref("ink"), scale: .free)
    }

    private func theme(_ recipes: [ComponentState: SurfaceRecipe]) -> Theme {
        var theme = Theme.swiss
        theme.surfaces = SurfaceSet(recipes: [.button: recipes])
        return theme
    }

    // MARK: Model

    @Test("an inset layer survives a round trip and a recipe without one writes no inset key")
    func roundTrip() throws {
        let with = try button(inset: true)
        #expect(try JSONDecoder().decode(SurfaceRecipe.self, from: JSONEncoder().encode(with)) == with)
        #expect(!(try json(button(inset: false))).contains("inset"))
    }

    @Test("a recipe may carry one inset layer, not two")
    func oneInsetOnly() throws {
        let paint = SurfaceLayerPaint.fill(ref("ink"))
        var recipe = try button(inset: true)
        #expect(throws: Never.self) { try recipe.validate() }
        recipe.layers.append(.inset(by: side, height: nil, radius: nil, paint: paint))
        #expect(throws: SurfaceError.insetCount(2)) { try recipe.validate() }
    }

    @Test("an inset must be a finite number of pixels, not negative, and a height a fraction above 0 up to 1")
    func insetValues() throws {
        func recipe(_ layer: SurfaceLayer) -> SurfaceRecipe {
            SurfaceRecipe(layers: [layer], edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        }
        let paint = SurfaceLayerPaint.fill(ref("ink"))
        #expect(throws: SurfaceError.insets) { try recipe(.inset(by: Insets(top: -1, leading: 0, bottom: 0, trailing: 0), height: nil, radius: nil, paint: paint)).validate() }
        #expect(throws: SurfaceError.insets) { try recipe(.inset(by: Insets(top: .nan, leading: 0, bottom: 0, trailing: 0), height: nil, radius: nil, paint: paint)).validate() }
        #expect(throws: SurfaceError.insetHeight(0)) { try recipe(.inset(by: side, height: 0, radius: nil, paint: paint)).validate() }
        #expect(throws: SurfaceError.insetHeight(1.5)) { try recipe(.inset(by: side, height: 1.5, radius: nil, paint: paint)).validate() }
        #expect(throws: Never.self) { try recipe(.inset(by: side, height: 1, radius: nil, paint: paint)).validate() }
    }

    @Test("an inset layer's colours are the recipe's colours, so an unknown one is refused")
    func insetColoursAreChecked() throws {
        let recipe = SurfaceRecipe(layers: [.inset(by: side, height: nil, radius: nil, paint: .fill(ref("no-such-colour")))], edges: nil,
                                   radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        #expect(recipe.colourReferences.contains { $0.source == "no-such-colour" })
        #expect(throws: (any Error).self) { try ThemeCodec.encode(theme([.rest: recipe])) }
    }

    @Test("transposing a recipe swaps an inset's sides and keeps its paint")
    func transposeSwapsSides() throws {
        let turned = try button(inset: true).transposed
        guard case .inset(let box, let fraction, let radius, _)? = turned.layers.last else { Issue.record("no inset layer"); return }
        let height = try #require(fraction)
        #expect(box == Insets(top: 1, leading: 1, bottom: 1, trailing: 0))
        #expect(abs(height - 0.5) < 1e-12)
        #expect(radius == .uniform(8))
    }

    // MARK: Declarations

    @Test("the main declarations ignore an inset layer: they are those of the same recipe without it")
    func mainDeclarationsUnchanged() throws {
        let resolve: (ColourReference) -> String = { $0.source }
        #expect(SurfaceCSS.declarations(for: try button(inset: true), resolve: resolve) == SurfaceCSS.declarations(for: try button(inset: false), resolve: resolve))
    }

    @Test("a recipe without an inset layer has no inset declarations")
    func noInsetNoDeclarations() throws {
        #expect(SurfaceCSS.insetDeclarations(for: try button(inset: false), resolve: { $0.source }) == nil)
    }

    @Test("an inset layer becomes a positioned, non-interactive, content-less box behind the text")
    func insetDeclarations() throws {
        let lines = try #require(SurfaceCSS.insetDeclarations(for: try button(inset: true), resolve: { $0.source }))
        for expected in ["content: \"\"", "position: absolute", "pointer-events: none", "z-index: -1", "inset-block-start: 1px",
                         "inset-inline-start: 1px", "inset-inline-end: 1px", "block-size: 50%", "border-radius: 8px"] {
            #expect(lines.contains(expected), "\(expected) in \(lines)")
        }
        #expect(lines.contains { $0.hasPrefix("background: linear-gradient(180deg") })
        #expect(!lines.contains { $0.hasPrefix("inset-block-end") }, "a fractional height replaces the bottom inset")
    }

    @Test("with no height the bottom inset sets the box, and with no radius it takes the component's")
    func insetFromBottomAndInherit() throws {
        let recipe = SurfaceRecipe(layers: [.inset(by: Insets(top: 2, leading: 3, bottom: 4, trailing: 5), height: nil, radius: nil, paint: .fill(ref("ink")))],
                                   edges: nil, radius: .uniform(0), backdropBlur: nil, ink: ref("ink"), scale: .free)
        let lines = try #require(SurfaceCSS.insetDeclarations(for: recipe, resolve: { $0.source }))
        #expect(lines.contains("inset-block-end: 4px"))
        #expect(lines.contains("inset-inline-end: 5px"))
        #expect(lines.contains("inset-inline-start: 3px"))
        #expect(lines.contains("border-radius: inherit"))
        #expect(lines.contains("background: ink"))
        #expect(!lines.contains { $0.hasPrefix("block-size") })
    }

    // MARK: In the stylesheet

    @Test("the stylesheet draws the gloss on ::before and gives the component what the box needs")
    func stylesheetRules() throws {
        let css = try ThemeCSSEmitter.emit(theme([.rest: try button(inset: true)]))
        let scope = "[data-theme-name=\"swiss\"]"
        #expect(css.contains("\(scope) .dt-button::before {"))
        let rule = try #require(css.firstRange(of: "\(scope) .dt-button {", in: css.startIndex..<css.endIndex))
        let body = String(css[rule.upperBound...].prefix { $0 != "}" })
        #expect(body.contains("position: relative;"))
        #expect(body.contains("isolation: isolate;"))
    }

    @Test("a state with a gloss of its own writes it under that state's selector")
    func stateGloss() throws {
        let hover = SurfaceRecipe(layers: [.fill(ref("surface")), .inset(by: side, height: 0.6, radius: nil, paint: .fill(ref("ink")))], edges: nil,
                                  radius: .capsule, backdropBlur: nil, ink: ref("ink"), scale: .free)
        let css = try ThemeCSSEmitter.emit(theme([.rest: try button(inset: true), .hover: hover]))
        #expect(css.contains("[data-theme-name=\"swiss\"] .dt-button:not(:disabled):hover::before {"))
    }

    @Test("a state without a gloss hides the one its rest state draws")
    func stateWithoutGlossHidesIt() throws {
        let css = try ThemeCSSEmitter.emit(theme([.rest: try button(inset: true), .active: try button(inset: false)]))
        let selector = "[data-theme-name=\"swiss\"] .dt-button:not(:disabled):active::before {"
        let at = try #require(css.firstRange(of: selector, in: css.startIndex..<css.endIndex))
        let body = String(css[at.upperBound...].prefix { $0 != "}" })
        #expect(body.contains("display: none;"))
    }

    @Test("a recipe set with no gloss at all writes no pseudo-element, no isolation, and no hide rule")
    func noGlossNoRules() throws {
        let css = try ThemeCSSEmitter.emit(theme([.rest: try button(inset: false), .active: try button(inset: false)]))
        #expect(!css.contains("::before"))
        #expect(!css.contains("isolation"))
    }

    @Test("only Water, the one theme with a gloss, writes a pseudo-element or isolation")
    func registeredThemesUnchanged() throws {
        for theme in Theme.all {
            let css = try ThemeCSSEmitter.emit(theme)
            let glossed = css.contains("::before") || css.contains("isolation: isolate")
            #expect(glossed == (theme.id == "water"), "\(theme.id)")
        }
    }

    @Test("the gallery's forced states keep the pseudo-element: a held hover glosses like a real one")
    func forcedStatesKeepPseudoElements() throws {
        let hover = SurfaceRecipe(layers: [.fill(ref("surface")), .inset(by: side, height: 0.6, radius: nil, paint: .fill(ref("ink")))], edges: nil,
                                  radius: .capsule, backdropBlur: nil, ink: ref("ink"), scale: .free)
        let css = try ThemeCSSEmitter.emitForcingStates(theme([.rest: try button(inset: true), .hover: hover]))
        #expect(css.contains("[data-theme-name=\"swiss\"] .dt-button:not(:disabled).dt-force-hover::before {"))
        #expect(css.contains("block-size: 60%"), "the copy carries the rule's body unchanged")
    }
}

// MARK: - ControlShape

@Suite("Water model: round window controls")
struct ControlShapeTests {
    private func metrics(_ shape: ControlShape?) -> TitleBarMetrics {
        TitleBarMetrics(height: 22, inset: Insets(top: 0, leading: 8, bottom: 0, trailing: 8), boxSize: 12, gap: 6, stripeHeight: 0, controlShape: shape)
    }

    private func theme(shape: ControlShape?, radius: CornerRadius) -> Theme {
        var theme = Theme.swiss
        theme.windowControls = WindowControls(leading: [.close, .minimize, .zoom], trailing: [], titleBar: metrics(shape))
        let box = SurfaceRecipe(layers: [.fill(ref("surface"))], edges: nil, radius: radius, backdropBlur: nil, ink: ref("ink"), scale: .free)
        theme.surfaces = SurfaceSet(recipes: [.windowBox: [.rest: box]])
        return theme
    }

    @Test("a title bar is square-controlled unless it says so, and the default is not written")
    func defaultAbsent() throws {
        #expect(metrics(nil).controlShape == nil)
        #expect(!(try json(metrics(nil))).contains("controlShape"))
    }

    @Test("a circle round-trips and is written by name")
    func circleRoundTrips() throws {
        let encoded = try json(metrics(.circle))
        #expect(encoded.contains("\"controlShape\":\"circle\""))
        #expect(try JSONDecoder().decode(TitleBarMetrics.self, from: Data(encoded.utf8)) == metrics(.circle))
        #expect(ControlShape.allCases.map(\.rawValue).sorted() == ["circle", "square"])
    }

    @Test("round controls need a capsule box recipe: a theme that says circle and draws a square corner is inconsistent")
    func circleNeedsCapsule() {
        let bad = theme(shape: .circle, radius: .uniform(0)).consistencyProblems.filter { $0.contains("controlShape") }
        #expect(bad.count == 1, "\(bad)")
        let good = theme(shape: .circle, radius: .capsule).consistencyProblems.filter { $0.contains("controlShape") }
        #expect(good.isEmpty, "\(good)")
    }

    @Test("a square or unset shape puts no constraint on the box recipe")
    func squareIsFree() {
        for shape in [ControlShape.square, nil] {
            #expect(theme(shape: shape, radius: .uniform(0)).consistencyProblems.filter { $0.contains("controlShape") }.isEmpty)
        }
    }
}
