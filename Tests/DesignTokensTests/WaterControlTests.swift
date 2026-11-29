import Foundation
import Testing
@testable import DesignTokens

/// Expected colours are the numbers written in `project/docs/technical/SkinMeasurements.md`: the push button, pressed, disabled, focus and
/// text field readings from a live Mac OS X 10.3, and the blue gel of the Mac OS X 10.0 captures for the default button. Not the theme's output.
@Suite("Water theme: buttons, the default button, fields and selection")
struct WaterControlTests {
    private var water: Theme { Theme.water }

    private func hex(_ name: String) throws -> String {
        let reference = ColourReference(source: name)
        let adaptive = try #require(ColorRole(rawValue: reference.source).map { water.palette[$0] } ?? water.palette.extras[reference.source], "no colour \(name)")
        return adaptive.light.hex.uppercased()
    }

    private func recipe(_ role: SurfaceRole, _ state: ComponentState = .rest) throws -> SurfaceRecipe {
        try #require(water.surfaces?.recipes[role]?[state], "no \(role.rawValue) \(state.rawValue) recipe")
    }

    private func stops(_ recipe: SurfaceRecipe) throws -> [(String, Double)] {
        guard case .gradient(let spec)? = recipe.layers.first else { Issue.record("no leading gradient"); return [] }
        return try spec.stops.map { (try hex($0.colour.source), $0.position) }
    }

    private func expect(_ actual: [(String, Double)], _ wanted: [(String, Double)], _ label: Comment) {
        #expect(actual.count == wanted.count, label)
        for (a, w) in zip(actual, wanted) { #expect(a.0 == w.0 && abs(a.1 - w.1) < 1e-12, label) }
    }

    private func outline(_ recipe: SurfaceRecipe) throws -> [String] {
        let edges = try #require(recipe.edges)
        return try [edges.top, edges.leading, edges.bottom, edges.trailing].map { try hex($0[0].colour.source) }
    }

    private func glow(_ recipe: SurfaceRecipe) -> ShadowLayer? {
        recipe.layers.compactMap { if case .shadow(let s) = $0 { return s } else { return nil } }.first { !$0.inset }
    }

    // MARK: Push button (10.3)

    @Test("a button is a capsule with a #6D6D6D outline and two grey bands that step at 55% of the height")
    func buttonRest() throws {
        let button = try recipe(.button)
        #expect(button.radius == .capsule && button.scale == .free)
        #expect(try outline(button) == Array(repeating: "#6D6D6D", count: 4))
        expect(try stops(button), [("#F3F3F3", 0), ("#ECECEC", 0.55), ("#DADADA", 0.55), ("#E6E6E6", 0.7), ("#F3F3F3", 0.9), ("#FFFFFF", 1)], "button rest")
    }

    @Test("a disabled button is the same shape pulled toward the ground, with a #ACACAC outline and a muted label")
    func buttonDisabled() throws {
        let button = try recipe(.button, .disabled)
        #expect(button.radius == .capsule)
        #expect(try outline(button) == Array(repeating: "#ACACAC", count: 4))
        expect(try stops(button), [("#EBEBEB", 0), ("#EDEDED", 0.55), ("#E4E4E4", 0.55), ("#F7F7F7", 1)], "button disabled")
        #expect(try hex(button.ink.source) == "#6B6B6B")
    }

    @Test("a held button turns blue: the pressed readings, a #758DC3 outline, the step still at 55%")
    func buttonPressed() throws {
        let button = try recipe(.button, .active)
        #expect(button.radius == .capsule)
        #expect(try outline(button) == Array(repeating: "#758DC3", count: 4))
        expect(try stops(button), [("#BDCCE6", 0), ("#9DBDE4", 0.55), ("#76A5E3", 0.55), ("#80AEEB", 0.65), ("#93C0FA", 0.8), ("#B2E2FC", 1)], "button pressed")
    }

    @Test("a focused button keeps its rest fill and gains a blue glow, #849CB5 at the outline, about 3 px wide")
    func buttonFocus() throws {
        let rest = try recipe(.button)
        let focus = try recipe(.button, .focus)
        #expect(try stops(focus).map(\.0) == stops(rest).map(\.0))
        let ring = try #require(glow(focus), "a glow")
        #expect(try hex(ring.shadow.colour.source) == "#849CB5")
        #expect(ring.shadow.radius >= 2 && ring.shadow.radius <= 4)
        #expect(glow(rest) == nil || glow(rest) != glow(focus))
    }

    // MARK: Default button

    @Test("the default button is the 10.0 blue gel: a hard step, a pale lower band, and a gloss inset over the top half")
    func defaultButton() throws {
        let button = try recipe(.buttonDefault)
        #expect(button.radius == .capsule && button.scale == .free)
        let blue = try stops(button)
        #expect(blue.first?.0 == "#77A3DE" && blue.last?.0 == "#93D5FF")
        let step = blue.enumerated().first { $0.offset > 0 && abs($0.element.1 - blue[$0.offset - 1].1) < 1e-12 }
        #expect(step?.element.0 == "#4A91E3", "the lower band begins at the hard step #4A91E3")
        let gloss = button.layers.compactMap { layer -> (Insets, Double?)? in if case .inset(let by, let height, _, _) = layer { return (by, height) } else { return nil } }
        #expect(gloss.count == 1)
        let height = try #require(gloss.first?.1, "the gloss has a height")
        #expect(abs(height - 0.5) < 1e-12, "the gloss covers the top half")
        try button.validate()
    }

    @Test("every default-button state draws: pressed is the held blue, disabled is the grey button's, focus adds the glow")
    func defaultStates() throws {
        #expect(try recipe(.buttonDefault, .active) == recipe(.button, .active))
        #expect(try recipe(.buttonDefault, .disabled) == recipe(.button, .disabled))
        let ring = try #require(glow(try recipe(.buttonDefault, .focus)), "a glow")
        #expect(try hex(ring.shadow.colour.source) == "#849CB5")
    }

    // MARK: Field (10.3)

    @Test("a field is white with a #7C7C7C outline, a #C3C3C3 inner line at the top and sides, and #DDDDDD under the foot")
    func field() throws {
        let field = try recipe(.field)
        #expect(field.scale == .free)
        guard case .fill(let fill)? = field.layers.first else { Issue.record("no fill"); return }
        #expect(try hex(fill.source) == "#FFFFFF")
        let edges = try #require(field.edges)
        for side in [edges.top, edges.leading, edges.trailing] {
            #expect(try side.map { try hex($0.colour.source) } == ["#7C7C7C", "#C3C3C3"])
        }
        #expect(try edges.bottom.map { try hex($0.colour.source) } == ["#7C7C7C", "#DDDDDD"])
    }

    @Test("a focused field gains the button's blue glow, and a disabled field keeps the outline but dims the label")
    func fieldStates() throws {
        let ring = try #require(glow(try recipe(.field, .focus)))
        #expect(try hex(ring.shadow.colour.source) == "#849CB5")
        #expect(try hex(recipe(.field, .disabled).ink.source) == "#6B6B6B")
    }

    // MARK: Selection (10.3)

    @Test("a selected row is the flat list blue #4873D0 under white text")
    func selection() throws {
        let row = try recipe(.selection)
        guard case .fill(let fill)? = row.layers.first else { Issue.record("no fill"); return }
        #expect(try hex(fill.source) == "#4873D0")
        #expect(try hex(row.ink.source) == "#FFFFFF")
        #expect(row.scale == .free)
    }

    // MARK: Whole theme

    @Test("with the controls in, the theme is still consistent, strict and codec-stable, and every recipe validates")
    func whole() throws {
        #expect(water.consistencyProblems.isEmpty, "\(water.consistencyProblems)")
        #expect(try ThemeCodec.decode(ThemeCodec.encode(water)) == water)
        for (role, states) in try #require(water.surfaces).recipes {
            for (state, recipe) in states { #expect(throws: Never.self, Comment(rawValue: "\(role.rawValue) \(state.rawValue)")) { try recipe.validate() } }
        }
    }

    @Test("the stylesheet draws the default button's gloss as a ::before and the focus glow as a box-shadow")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(water)
        let scope = "[data-theme-name=\"water\"]"
        #expect(css.contains("\(scope) .dt-button--primary::before"), "the gloss is the default (primary) button's ::before")
        #expect(css.lowercased().contains("#849cb5"), "the focus glow")
    }
}
