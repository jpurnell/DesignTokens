import Foundation
import Testing
@testable import DesignTokens

/// Expected colours are the numbers in `project/docs/technical/SkinMeasurements.md`: the menu bar and the sidebar selection gradient read from
/// a live Mac OS X 10.3. The open menu's box and separator are chosen there, so those tests pin the choice, not a reading.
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

    @Test("the open menu is white, translucent, outlined in #ACACAC and shadowed")
    func menuBox() throws {
        let menu = try recipe(.menu)
        guard case .fill(let fill)? = menu.layers.first else { Issue.record("no fill"); return }
        #expect(try hex(fill.source) == "#FFFFFF")
        #expect(fill.opacity < 1 && fill.opacity > 0.8, "translucent, not see-through")
        let edges = try #require(menu.edges)
        for side in [edges.top, edges.leading, edges.bottom, edges.trailing] { #expect(try hex(side[0].colour.source) == "#ACACAC") }
        #expect(menu.layers.contains { if case .shadow(let s) = $0 { return !s.inset } else { return false } })
    }

    @Test("a separator is a one-pixel line in a nine-pixel row")
    func separator() throws {
        let sep = try recipe(.menuSeparator)
        guard case .gradient(let spec)? = sep.layers.first else { Issue.record("no gradient"); return }
        let solid = spec.stops.filter { $0.colour.opacity > 0.99 }
        #expect(solid.count == 2)
        #expect(abs(solid[1].position - solid[0].position - 1.0 / 9) < 1e-9, "one pixel of nine")
        #expect(try solid.allSatisfy { try hex($0.colour.source) == "#C8C8C8" })
    }

    @Test("the menu geometry: a 22 px bar, 19 px rows with room for a check mark, a 9 px separator")
    func metrics() throws {
        let menus = try #require(water.menus)
        #expect(menus.barHeight == 22 && menus.itemHeight == 19 && menus.separatorHeight == 9)
        #expect(abs(menus.barInset.bottom - 1) < 1e-12, "the bar's foot line")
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
