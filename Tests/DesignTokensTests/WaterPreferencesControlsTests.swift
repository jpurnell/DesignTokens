import Foundation
import Testing
@testable import DesignTokens

/// Expected colours are the readings in `project/docs/technical/SkinMeasurements.md`, "the General Preferences controls": a 2x screenshot of a
/// live Mac OS X 10.3 General preferences window, one value per guest row down each control. Not the theme's output.
@Suite("Water theme: checkbox, popup button and slider")
struct WaterPreferencesControlsTests {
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
        for (a, w) in zip(actual, wanted) { #expect(a.0 == w.0 && abs(a.1 - w.1) < 1e-9, label) }
    }

    private func outline(_ recipe: SurfaceRecipe) throws -> [String] {
        let edges = try #require(recipe.edges)
        return try [edges.top, edges.leading, edges.bottom, edges.trailing].map { try hex($0[0].colour.source) }
    }

    /// The position of row `r` of a box `rows` guest pixels high (its centre).
    private func at(_ r: Int, of rows: Int) -> Double { (Double(r) + 0.5) / Double(rows) }

    @Test("an unchecked checkbox is 14 rows of the grey-button family: a #666666 top, a step at row 6 to #DADADA, a #343434 foot")
    func unchecked() throws {
        let box = try recipe(.checkbox)
        let step = 6.0 / 14
        expect(try stops(box), [("#F9F9F9", at(1, of: 14)), ("#F3F3F3", at(2, of: 14)), ("#EFEFEF", at(3, of: 14)), ("#ECECEC", at(4, of: 14)), ("#E9E9E9", at(5, of: 14)),
                                ("#E9E9E9", step), ("#DADADA", step), ("#DFDFDF", at(7, of: 14)), ("#E6E6E6", at(8, of: 14)), ("#EDEDED", at(9, of: 14)),
                                ("#F7F7F7", at(10, of: 14)), ("#FFFFFF", at(11, of: 14)), ("#FFFFFF", at(12, of: 14))], "the unchecked gel")
        #expect(try outline(box) == ["#666666", "#ABABAB", "#343434", "#A6A6A6"], "top, left, foot, right")
        try box.validate()
    }

    @Test("a checked checkbox is the blue gel of the default button in 14 rows: #000058 top, a step at row 6 to #5F93DC, a #353535 foot")
    func checked() throws {
        let box = try recipe(.checkboxChecked)
        let step = 6.0 / 14
        expect(try stops(box), [("#C9D5EC", at(1, of: 14)), ("#A4C1E3", at(2, of: 14)), ("#9AB9E0", at(3, of: 14)), ("#87ADDD", at(5, of: 14)),
                                ("#87ADDD", step), ("#5F93DC", step), ("#6EA3E9", at(7, of: 14)), ("#7EB2F8", at(8, of: 14)), ("#8EC1FA", at(9, of: 14)),
                                ("#9CD3FB", at(10, of: 14)), ("#B3EFFD", at(11, of: 14)), ("#C4FDFE", at(12, of: 14))], "the checked gel")
        let edges = try outline(box)
        #expect(edges[0] == "#000058" && edges[2] == "#353535", "navy top, grey foot")
        try box.validate()
    }

    @Test("a popup button is a 21 row grey button (#8B8B8B top, a step at row 9 to #E1E1E1, a #505050 foot) with a flat #7BAEF0 stepper cell 20 px wide at its right")
    func popup() throws {
        let popup = try recipe(.popupButton)
        let step = 9.0 / 21
        expect(try stops(popup), [("#FCFCFC", at(1, of: 21)), ("#F0F0F0", at(3, of: 21)), ("#EDEDED", at(5, of: 21)), ("#ECECEC", at(8, of: 21)),
                                  ("#ECECEC", step), ("#E1E1E1", step), ("#E6E6E6", at(10, of: 21)), ("#ECECEC", at(12, of: 21)), ("#F3F3F3", at(14, of: 21)),
                                  ("#F8F8F8", at(16, of: 21)), ("#FFFFFF", at(18, of: 21)), ("#FFFFFF", at(19, of: 21))], "the popup's grey gel")
        let edges = try outline(popup)
        #expect(edges[0] == "#8B8B8B" && edges[2] == "#505050", "top and foot")
        let cells = popup.layers.compactMap { layer -> (Insets, SurfaceLayerPaint)? in if case .inset(let by, _, _, let paint) = layer { return (by, paint) } else { return nil } }
        #expect(cells.count == 1, "one stepper cell")
        let cell = try #require(cells.first)
        let width = 120.0, cellWidth = 20.0
        #expect(abs(cell.0.leading - (width - 1 - cellWidth)) < 1e-9 && abs(cell.0.trailing - 1) < 1e-9, "20 px wide, inside the 1 px outline: leading \(cell.0.leading)")
        if case .fill(let colour) = cell.1 { #expect(try hex(colour.source) == "#7BAEF0") } else { Issue.record("the stepper is a flat fill") }
        try popup.validate()
    }

    @Test("a slider track is five rows thick, #565656 at the top lightening to #B0B0B0, with round ends")
    func sliderTrack() throws {
        let track = try recipe(.sliderTrack)
        expect(try stops(track), [("#565656", at(0, of: 5)), ("#767676", at(1, of: 5)), ("#929292", at(2, of: 5)), ("#A6A6A6", at(3, of: 5)), ("#B0B0B0", at(4, of: 5))], "the groove")
        #expect(track.radius == .capsule)
        try track.validate()
    }

    @Test("a slider thumb is a 19 row blue gel, #000061 top, a step at row 6 to #5386CE, a #7C7C7C foot and #4075C2 sides")
    func sliderThumb() throws {
        let thumb = try recipe(.sliderThumb)
        let s = try stops(thumb)
        #expect(s.count == 18 && s.first?.0 == "#CDD5EA" && s.last?.0 == "#E5FEFF")
        let step = try #require(s.enumerated().first { $0.offset > 0 && abs($0.element.1 - s[$0.offset - 1].1) < 1e-9 }, "a hard step")
        #expect(step.element.0 == "#5386CE", "the lower band begins at #5386CE")
        #expect(abs(step.element.1 - 6.0 / 19) < 1e-9)
        #expect(try outline(thumb) == ["#000061", "#4075C2", "#7C7C7C", "#4075C2"])
        try thumb.validate()
    }

    @Test("only Water has these roles; the other themes leave them out")
    func onlyWater() {
        let new: [SurfaceRole] = [.checkbox, .checkboxChecked, .popupButton, .sliderTrack, .sliderThumb]
        for theme in Theme.all where theme.id != "water" {
            for role in new { #expect(theme.surfaces?.recipes[role] == nil, Comment(rawValue: "\(theme.id) \(role.rawValue)")) }
        }
    }
}
