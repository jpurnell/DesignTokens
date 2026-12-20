import Foundation
import Testing
@testable import DesignTokens

/// BoxedTheme (2026-12-20_BoxedTheme.md): a `Theme` is one reference, so copying it costs a retain and not 3.5 KB.
/// The behaviour of a value must not change: copies are independent, equality is by value, the wire format is the same.
@Suite("A Theme is cheap to copy and still a value")
struct BoxedThemeTests {
    @Test("a Theme is at most 16 bytes, so an app that holds one in a view's frame does not stack 3.5 KB per copy")
    func layout() {
        #expect(MemoryLayout<Theme>.size <= 16, "Theme was 3,520 bytes before BoxedTheme")
    }

    @Test("a copy is independent: changing the copy leaves the original, and the reverse")
    func copyIsIndependent() {
        let original = Theme.swiss
        var copy = original
        copy.id = "changed"
        copy.palette.accent = Theme.house.palette.accent
        #expect(original.id == "swiss")
        #expect(original.palette.accent == Theme.swiss.palette.accent)
        #expect(copy.id == "changed")

        var again = original
        again.structure = Theme.house.structure
        #expect(original.structure == Theme.swiss.structure)
        #expect(again.structure == Theme.house.structure)
    }

    @Test("an in-place change through a nested property reaches only that value")
    func nestedMutation() {
        let a = Theme.swiss
        var b = a
        b.palette.series = Theme.house.palette.series
        #expect(a.palette.series == Theme.swiss.palette.series)
        #expect(b.palette.series == Theme.house.palette.series)
    }

    @Test("equality is by value and the hash agrees: a theme and its JSON round trip are equal")
    func equalityByValue() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]  // dictionary keys are unordered otherwise, so bytes could differ run to run
        for theme in Theme.all {
            let data = try encoder.encode(theme)
            let back = try JSONDecoder().decode(Theme.self, from: data)
            #expect(back == theme, "\(theme.id) differs after a round trip")
            #expect(back.hashValue == theme.hashValue, "\(theme.id) hashes differently after a round trip")
            #expect(try encoder.encode(back) == data, "\(theme.id) encodes differently after a round trip")
        }
    }

    @Test("every one of the 13 fields takes part in equality")
    func everyFieldCounts() {
        let base = Theme.swiss
        func differs(_ name: String, _ change: (inout Theme, Theme) -> Void, donorHas: (Theme) -> Bool) {
            guard let donor = Theme.all.first(where: { $0.id != base.id && donorHas($0) }) else {
                Issue.record("no registered theme differs from swiss in \(name)")
                return
            }
            var changed = base
            change(&changed, donor)
            #expect(changed != base, "\(name) does not take part in ==")
            #expect(base != changed, "\(name) does not take part in ==")
        }
        differs("id", { t, _ in t.id = "other" }, donorHas: { _ in true })
        differs("name", { t, _ in t.name = "Other" }, donorHas: { _ in true })
        differs("structure", { t, d in t.structure = d.structure }, donorHas: { $0.structure != base.structure })
        differs("palette", { t, d in t.palette = d.palette }, donorHas: { $0.palette != base.palette })
        differs("appearances", { t, d in t.appearances = d.appearances }, donorHas: { $0.appearances != base.appearances })
        differs("conformance", { t, d in t.conformance = d.conformance }, donorHas: { $0.conformance != base.conformance })
        differs("surfaces", { t, d in t.surfaces = d.surfaces }, donorHas: { $0.surfaces != base.surfaces })
        differs("windowControls", { t, d in t.windowControls = d.windowControls }, donorHas: { $0.windowControls != base.windowControls })
        differs("scrollBar", { t, d in t.scrollBar = d.scrollBar }, donorHas: { $0.scrollBar != base.scrollBar })
        differs("menus", { t, d in t.menus = d.menus }, donorHas: { $0.menus != base.menus })
        differs("dock", { t, d in t.dock = d.dock }, donorHas: { $0.dock != base.dock })
        differs("icons", { t, d in t.icons = d.icons }, donorHas: { $0.icons != base.icons })
        differs("fidelityLedger", { t, d in t.fidelityLedger = d.fidelityLedger }, donorHas: { $0.fidelityLedger != base.fidelityLedger })
    }

    @Test("two themes built separately from the same values are equal, and a copy hashes the same")
    func separateConstructionIsEqual() {
        let a = Theme.swiss
        let b = Theme(id: a.id, name: a.name, structure: a.structure, palette: a.palette, appearances: a.appearances,
                      conformance: a.conformance, surfaces: a.surfaces, windowControls: a.windowControls, scrollBar: a.scrollBar,
                      menus: a.menus, dock: a.dock, icons: a.icons, fidelityLedger: a.fidelityLedger)
        #expect(a == b)
        #expect(a.hashValue == b.hashValue)
        var set: Set<Theme> = [a]
        set.insert(b)
        #expect(set.count == 1)
    }

    @Test("a Theme crosses an actor boundary under strict concurrency")
    func sendable() async {
        let theme = Theme.swiss
        let id = await Task.detached { theme.id }.value
        #expect(id == "swiss")
    }

    @Test("the properties read back what the initialiser was given")
    func initialiserRoundTrip() {
        let t = Theme.liquidGlass
        let u = Theme(id: t.id, name: t.name, structure: t.structure, palette: t.palette, appearances: t.appearances,
                      conformance: t.conformance, surfaces: t.surfaces, windowControls: t.windowControls, scrollBar: t.scrollBar,
                      menus: t.menus, dock: t.dock, icons: t.icons, fidelityLedger: t.fidelityLedger)
        #expect(u.id == t.id && u.name == t.name && u.structure == t.structure && u.palette == t.palette)
        #expect(u.appearances == t.appearances && u.conformance == t.conformance && u.surfaces == t.surfaces)
        #expect(u.windowControls == t.windowControls && u.scrollBar == t.scrollBar && u.menus == t.menus)
        #expect(u.dock == t.dock && u.icons == t.icons && u.fidelityLedger == t.fidelityLedger)
    }
}
