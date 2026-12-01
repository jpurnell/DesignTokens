import Foundation
import Testing
@testable import DesignTokens

/// Expected colours are the numbers in `project/docs/technical/SkinMeasurements.md`: the menu bar and the sidebar selection gradient read from
/// a live Mac OS X 10.3, and (2026-12-01) the open Finder menu read from a 2x screenshot of the same system: its pinstripe, its top line, its
/// separator rows and a shadow fitted to the three sides that show. The shadow is a fit, not a reading, and its test says so.
@Suite("Water theme: menus")
struct WaterMenuTests {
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

    @Test("the menu bar runs #FAFAFA, #EAEAEA two thirds down, #E8E8E8, over a #ACACAC line along its foot")
    func menuBar() throws {
        let bar = try recipe(.menuBar)
        let found = try stops(bar)
        #expect(found.map(\.0) == ["#FAFAFA", "#EAEAEA", "#E8E8E8"])
        #expect(abs(found[1].1 - 2.0 / 3) < 1e-9 && abs(found[0].1) < 1e-12 && abs(found[2].1 - 1) < 1e-12)
        let edges = try #require(bar.edges)
        #expect(edges.top.isEmpty && edges.leading.isEmpty && edges.trailing.isEmpty)
        #expect(try edges.bottom.map { try hex($0.colour.source) } == ["#ACACAC"])
        #expect(bar.scale == .free)
    }

    @Test("a lit title or row is the sidebar's selection blue, #5A98DD to #265BC5, under white text")
    func litRows() throws {
        for role in [SurfaceRole.menuItem, .menuBarItem] {
            let lit = try recipe(role, .hover)
            #expect(try stops(lit).map(\.0) == ["#5A98DD", "#265BC5"], "\(role.rawValue)")
            #expect(try hex(lit.ink.source) == "#FFFFFF", "\(role.rawValue)")
            #expect(lit.scale == .free)
        }
    }

    @Test("a disabled title or row keeps its place and dims its label to the muted grey")
    func dimmed() throws {
        for role in [SurfaceRole.menuItem, .menuBarItem] {
            #expect(try hex(recipe(role, .disabled).ink.source) == "#6B6B6B", "\(role.rawValue)")
        }
    }

    @Test("the open menu is a blue-grey pinstripe of four rows, opaque, with a #838383 line along its top only")
    func menuBox() throws {
        let menu = try recipe(.menu)
        guard case .fill(let fill)? = menu.layers.first else { Issue.record("no fill"); return }
        #expect(try hex(fill.source) == "#EAEDEF" && fill.opacity > 0.999, "the first stripe's colour, opaque")
        let pattern = try #require(menu.layers.compactMap { layer -> PatternSpec? in if case .pattern(let p) = layer { return p } else { return nil } }.first, "no pinstripe")
        #expect(pattern.width == 1 && pattern.height == 4)
        #expect(try pattern.cells.map { try hex($0.source) } == ["#EAEDEF", "#E9ECEF", "#E5E8EB", "#E6E9EB"])
        let edges = try #require(menu.edges)
        #expect(try edges.top.map { try hex($0.colour.source) } == ["#838383"])
        #expect(edges.top.map(\.width) == [1])
        #expect(edges.leading.isEmpty && edges.bottom.isEmpty && edges.trailing.isEmpty, "no outline on the other three sides")
    }

    @Test("the open menu's shadow is black, peaks at 0.74, is not moved sideways, and falls 8 pt with a 14 pt blur (fitted to its three visible sides, not read)")
    func menuShadow() throws {
        let menu = try recipe(.menu)
        let outer = menu.layers.compactMap { layer -> ShadowLayer? in if case .shadow(let s) = layer, !s.inset { return s } else { return nil } }
        let shadow = try #require(outer.first, "no outer shadow").shadow
        #expect(try hex(shadow.colour.source) == "#000000" && abs(shadow.colour.opacity - 0.74) < 1e-9)
        #expect(abs(shadow.x) < 1e-12 && abs(shadow.y - 8) < 1e-12 && abs(shadow.radius - 14) < 1e-12)
    }

    @Test("a separator is a #CDD0D2 line with a #EEF0F2 line under it, in a twelve-pixel row, the dark line five pixels down")
    func separator() throws {
        let sep = try recipe(.menuSeparator)
        guard case .gradient(let spec)? = sep.layers.first else { Issue.record("no gradient"); return }
        let solid = spec.stops.filter { $0.colour.opacity > 0.99 }
        #expect(solid.count == 4, "two lines, each a start and an end")
        guard solid.count == 4 else { return }
        #expect(try solid.map { try hex($0.colour.source) } == ["#CDD0D2", "#CDD0D2", "#EEF0F2", "#EEF0F2"])
        #expect(abs(solid[0].position - 5.0 / 12) < 1e-9 && abs(solid[1].position - 6.0 / 12) < 1e-9, "the dark line is pixel 5 of 12")
        #expect(abs(solid[2].position - 6.0 / 12) < 1e-9 && abs(solid[3].position - 7.0 / 12) < 1e-9, "the light line is pixel 6 of 12")
    }

    @Test("the menu geometry: a 22 px bar, 19 px rows with room for a check mark, a 12 px separator, 4 px above and below the rows")
    func metrics() throws {
        let menus = try #require(water.menus)
        #expect(menus.barHeight == 22 && menus.itemHeight == 19 && menus.separatorHeight == 12)
        #expect(abs(menus.barInset.bottom - 1) < 1e-12, "the bar's foot line")
        let inset = try #require(menus.menuInset)
        #expect(abs(inset.top - 4) < 1e-12 && abs(inset.bottom - 4) < 1e-12)
        #expect(abs(try #require(menus.itemInset).leading - 18) < 1e-12)
    }

    @Test("the stylesheet draws the menu: the bar's gradient and the lit row's blue")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(water)
        #expect(css.contains("[data-theme-name=\"water\"] .dt-menubar"))
        #expect(css.lowercased().contains("#265bc5"))
        #expect(css.lowercased().contains("#fafafa"))
    }

    @Test("the whole theme is still consistent and every recipe validates")
    func whole() throws {
        #expect(water.consistencyProblems.isEmpty, "\(water.consistencyProblems)")
        for (role, states) in try #require(water.surfaces).recipes {
            for (state, recipe) in states { #expect(throws: Never.self, Comment(rawValue: "\(role.rawValue) \(state.rawValue)")) { try recipe.validate() } }
        }
    }
}
