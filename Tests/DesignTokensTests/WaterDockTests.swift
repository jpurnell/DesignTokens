import Foundation
import Testing
@testable import DesignTokens

/// The 10.3 dock is a flat translucent blue-grey slab, `#7582A3` right through its height, with a `#1B3068` line along its top edge (read from a
/// live Mac OS X 10.3 and recorded in `project/docs/technical/SkinMeasurements.md`). The tiles and the magnification are chosen there.
@Suite("Water theme: the dock")
struct WaterDockTests {
    private var water: Theme { Theme.water }

    private func hex(_ name: String) throws -> String {
        let reference = ColourReference(source: name)
        let adaptive = try #require(ColorRole(rawValue: reference.source).map { water.palette[$0] } ?? water.palette.extras[reference.source], "no colour \(name)")
        return adaptive.light.hex.uppercased()
    }

    @Test("the shelf is the flat blue-grey slab #7582A3 with a #1B3068 line along its top")
    func shelf() throws {
        let shelf = try #require(water.surfaces?.recipes[.dockShelf]?[.rest])
        guard case .fill(let fill)? = shelf.layers.first else { Issue.record("a flat fill"); return }
        #expect(try hex(fill.source) == "#7582A3")
        let edges = try #require(shelf.edges)
        #expect(try edges.top.map { try hex($0.colour.source) } == ["#1B3068"])
        #expect(edges.leading.isEmpty && edges.bottom.isEmpty && edges.trailing.isEmpty)
        #expect(shelf.scale == .free)
    }

    @Test("a tile is 48 px and grows by a half again under the pointer")
    func metrics() throws {
        let dock = try #require(water.dock)
        #expect(abs(dock.tileSize - 48) < 1e-12)
        let magnification = try #require(dock.magnification)
        #expect(abs(magnification - 1.5) < 1e-12)
        _ = try #require(water.surfaces?.recipes[.dockTile]?[.rest], "a tile recipe")
    }

    @Test("a dock with no magnification writes no magnification key, so the older themes' files stay as they were")
    func absent() throws {
        let plain = DockMetrics(tileSize: 64, labelHeight: 11, labelInset: 1)
        #expect(plain.magnification == nil)
        let json = try #require(String(data: JSONEncoder().encode(plain), encoding: .utf8))
        #expect(!json.contains("magnification"))
        let back = try JSONDecoder().decode(DockMetrics.self, from: JSONEncoder().encode(DockMetrics(tileSize: 48, magnification: 1.5)))
        #expect(abs(try #require(back.magnification) - 1.5) < 1e-12)
    }

    @Test("the stylesheet draws the shelf, and magnifies a hovered tile from its foot, with a transition only for a reader who allows motion")
    func stylesheet() throws {
        let css = try ThemeCSSEmitter.emit(water)
        let scope = "[data-theme-name=\"water\"]"
        #expect(css.contains("\(scope) .dt-dock {"))
        #expect(css.lowercased().contains("#7582a3"))
        let hover = try #require(css.range(of: "\(scope) .dt-dock__tile:hover {"))
        let body = css[hover.upperBound...].prefix(while: { $0 != "}" })
        #expect(body.contains("transform: scale(1.5)"), "\(body)")
        let tile = try #require(css.range(of: "\(scope) .dt-dock__tile {"))
        #expect(css[tile.upperBound...].prefix(while: { $0 != "}" }).contains("transform-origin: 50% 100%"))
        let media = try #require(css.range(of: "@media (prefers-reduced-motion: no-preference) {\n  \(scope) .dt-dock__tile {"))
        #expect(css[media.upperBound...].prefix(while: { $0 != "}" }).contains("transition: transform"))
        #expect(!css[..<media.lowerBound].contains("transition:"), "no transition outside the media query")
    }

    @Test("no other theme writes a shelf or a magnification")
    func others() throws {
        for theme in Theme.all where theme.id != "water" {
            let css = try ThemeCSSEmitter.emit(theme)
            #expect(!css.contains(".dt-dock {") && !css.contains("transform: scale("), Comment(rawValue: theme.id))
        }
    }

    @Test("the gallery's dock sits on the shelf for a theme that has one")
    func gallery() throws {
        let files = try GalleryEmitter.emit()
        let html = try #require(files.first { $0.path == "gallery/index.html" }).contents
        #expect(html.contains("class=\"skin-dock dt-dock\""))
    }

    @Test("the whole theme stays consistent and every recipe validates")
    func whole() throws {
        #expect(water.consistencyProblems.isEmpty, "\(water.consistencyProblems)")
        for (role, states) in try #require(water.surfaces).recipes {
            for (state, recipe) in states { #expect(throws: Never.self, Comment(rawValue: "\(role.rawValue) \(state.rawValue)")) { try recipe.validate() } }
        }
    }
}
