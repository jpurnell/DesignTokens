import Foundation
import Testing
@testable import DesignTokens

/// Expected colours are the numbers written in `project/docs/technical/SkinMeasurements.md`: the push button, pressed, disabled, focus and
/// text field readings from a live Mac OS X 10.3, and, for the default button, the Log Out dialog of the same 10.3 (a screen recording, 2026-12-02). Not the theme's output.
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

    @Test("the default button is the 10.3 blue gel read from a live Log Out dialog: a hard step at 45%, no separate gloss, a navy top, blue sides and a grey foot")
    func defaultButton() throws {
        let button = try recipe(.buttonDefault)
        #expect(button.radius == .capsule && button.scale == .free)
        // the darkest frame of the pulse, one row per guest pixel of a 20 px button (position is (row + 0.5) / 20)
        expect(try stops(button), [("#B7BDE0", 0.075), ("#A3B7DE", 0.175), ("#8EAFDE", 0.225), ("#72A5DA", 0.325), ("#6CA4E0", 0.45), ("#3C87DA", 0.45),
                                   ("#4591E3", 0.525), ("#54A0F4", 0.625), ("#60AFFE", 0.725), ("#6ABDFE", 0.825), ("#71CBFD", 0.925), ("#70CDF7", 0.975)], "the resting gel")
        let gloss = button.layers.filter { if case .inset = $0 { return true } else { return false } }
        #expect(gloss.isEmpty, "the measured gel already includes its highlight, so no gloss is laid over it")
        #expect(try outline(button) == ["#24248E", "#115EC8", "#555557", "#115EC8"], "top, sides (one row read), foot")
        try button.validate()
    }

    @Test("the default button pulses once a second, half a second each way, between the darkest and palest frames of a live recording")
    func defaultPulse() throws {
        let pulse = try #require(try recipe(.buttonDefault).pulse)
        #expect(abs(pulse.period - 0.5) < 1e-12, "a full cycle was 0.364 s of video while the guest's own clock ticked at the same rate: one guest second")
        expect(try pulse.alternate.stops.map { (try hex($0.colour.source), $0.position) },
               [("#BCC6E6", 0.075), ("#A7C4E6", 0.175), ("#98BDE0", 0.225), ("#8CB6E0", 0.325), ("#8AB6E8", 0.45), ("#61A1EA", 0.45),
                ("#68AAEF", 0.525), ("#7BBBFC", 0.625), ("#87C9FB", 0.725), ("#92D8FE", 0.825), ("#9DE8FC", 0.925), ("#9BEEF9", 0.975)], "the palest frame")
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

    @Test("the stylesheet draws the focus glow as a box-shadow and no longer lays a gloss over the default button")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(water)
        let scope = "[data-theme-name=\"water\"]"
        #expect(!css.contains("\(scope) .dt-button--primary::before"), "no gloss ::before: the measured gel has the highlight in it")
        #expect(css.lowercased().contains("#849cb5"), "the focus glow")
    }
}
