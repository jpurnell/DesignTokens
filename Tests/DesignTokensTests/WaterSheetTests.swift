import Foundation
import Testing
@testable import DesignTokens

/// Expected values are the readings in `project/docs/technical/SkinMeasurements.md`, "the Customize Toolbar sheet": a 2x screenshot of a live
/// Mac OS X 10.3 Finder sheet, one value per guest pixel (4 file px). Not the theme's output.
@Suite("Water theme: the sheet")
struct WaterSheetTests {
    private var water: Theme { Theme.water }

    private func hex(_ name: String) throws -> String {
        let reference = ColourReference(source: name)
        let adaptive = try #require(ColorRole(rawValue: reference.source).map { water.palette[$0] } ?? water.palette.extras[reference.source], "no colour \(name)")
        return adaptive.light.hex.uppercased()
    }

    private func sheet() throws -> SurfaceRecipe {
        try #require(water.surfaces?.recipes[.sheet]?[.rest], "no sheet recipe")
    }

    @Test("the body is a four-row pinstripe, two rows of #ECECEC and two of #F0F0F0")
    func body() throws {
        let recipe = try sheet()
        guard case .pattern(let stripe)? = recipe.layers.first(where: { if case .pattern = $0 { true } else { false } }) else {
            Issue.record("no pattern layer"); return
        }
        #expect(stripe.width == 1 && stripe.height == 4, "a 1 by 4 tile")
        #expect(try stripe.cells.map { try hex($0.source) } == ["#ECECEC", "#ECECEC", "#F0F0F0", "#F0F0F0"], "EC EC F0 F0 down the tile")
        try recipe.validate()
    }

    @Test("the top edge is three rows, #E7E7E7 then #CACACA then #989898; no other side has a line")
    func topEdge() throws {
        let edges = try #require(try sheet().edges)
        #expect(try edges.top.map { try hex($0.colour.source) } == ["#E7E7E7", "#CACACA", "#989898"], "three rows")
        #expect(edges.top.allSatisfy { abs($0.width - 1) < 1e-9 }, "a pixel each")
        #expect(edges.leading.isEmpty && edges.trailing.isEmpty && edges.bottom.isEmpty, "no side lines")
    }

    @Test("the sides cast a shadow over white that darkens to 0.24 at the edge and is gone 7 px out: a fit, black, 0.55, no offset, blur 6")
    func shadow() throws {
        let recipe = try sheet()
        guard case .shadow(let layer)? = recipe.layers.first(where: { if case .shadow = $0 { true } else { false } }) else {
            Issue.record("no shadow layer"); return
        }
        let shadow = layer.shadow
        #expect(abs(shadow.radius - 6) < 1e-9, "blur")
        #expect(abs(shadow.x) < 1e-9 && abs(shadow.y) < 1e-9, "no offset: both sides read the same")
        #expect(abs(shadow.colour.opacity - 0.55) < 1e-9, "peak")
    }

    @Test("only Water has a sheet")
    func onlyWater() {
        for theme in Theme.all where theme.id != "water" {
            #expect(theme.surfaces?.recipes[.sheet] == nil, Comment(rawValue: theme.id))
        }
    }
}
