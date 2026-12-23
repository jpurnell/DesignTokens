import Testing
import DesignTokens

/// A theme's face has to reach the page, not only the charts. `components.css` and the SwiftUI controls read the six UI roles
/// (`label`, `caption`, `body`, `heading`, `uiTitle`, `display`); the nine chart roles are read by charts. Until 1.1.0 FT and Economist
/// set only the chart roles, so a visitor with `Econ Sans Cnd` installed still saw the system sans on every control.
///
/// This file imports `DesignTokens` without `@testable`.
@Suite("UI roles carry the theme's own face (1.1.0)")
struct UITypefaceTests {
    private func uiRoles(_ type: TypeRoles) -> [(String, FontFamilyRef)] {
        [("label", type.label.family), ("caption", type.caption.family), ("body", type.body.family),
         ("heading", type.heading.family), ("uiTitle", type.uiTitle.family), ("display", type.display.family)]
    }

    private func chartRoles(_ type: TypeRoles) -> [FontFamilyRef] {
        [type.title, type.subtitle, type.axisTitle, type.axisLabel, type.seriesLabel, type.annotation, type.source, type.note, type.tag].map(\.family)
    }

    private func namedFaces(_ families: [FontFamilyRef]) -> Set<String> {
        Set(families.compactMap { if case .named(let name, _) = $0 { name } else { nil } })
    }

    @Test("no theme names a face for its charts and leaves every UI role on the plain system sans")
    func chartFaceReachesTheUI() {
        for theme in Theme.all {
            let type = theme.structure.type
            guard !namedFaces(chartRoles(type)).isEmpty else { continue }
            let plain = uiRoles(type).filter { $0.1 == .sans }.map(\.0)
            #expect(plain.isEmpty, "\(theme.id) names a face for its charts but its UI roles \(plain) are the plain system sans")
        }
    }

    @Test("Economist's UI headlines and body text are Economist Serif, then Equity A, Equity B and the system serif; its labels, captions and charts are condensed")
    func economist() {
        let type = Theme.economist.structure.type
        let condensed = FontFamilyRef.named("Econ Sans Cnd", fallback: .sans)
        let headline = FontFamilyRef.named("Economist Serif", fallback: .named("Equity A", fallback: .named("Equity B", fallback: .serifNewYork)))
        #expect(type.uiTitle.family == headline)
        #expect(type.heading.family == headline)
        #expect(type.display.family == headline)
        #expect(type.body.family == headline, "article text is the serif, as economist.com sets it")
        #expect(type.label.family == condensed)
        #expect(type.caption.family == condensed)
        #expect(type.title.family == condensed, "the chart headline stays condensed")
        for family in chartRoles(type) { #expect(family == condensed) }
    }

    @Test("FT's headings are the real headline face then the system serif, and its text the real text face then the system sans")
    func ft() {
        let type = Theme.ft.structure.type
        let serif = FontFamilyRef.named("Financier Display", fallback: .serifNewYork)
        let sans = FontFamilyRef.named("Metric", fallback: .sans)
        #expect(type.display.family == serif)
        #expect(type.heading.family == serif)
        #expect(type.uiTitle.family == serif)
        #expect(type.body.family == sans)
        #expect(type.label.family == sans)
        #expect(type.caption.family == sans)
    }

    @Test("the fallback behind each UI face is what the same theme already uses for its charts")
    func fallbackIsTheChartRole() {
        let ft = Theme.ft.structure.type
        #expect(ft.display.family == .named("Financier Display", fallback: ft.title.family), "headings fall back to the chart title's family")
        let economist = Theme.economist.structure.type
        #expect(economist.label.family == economist.axisLabel.family)
    }

    @Test("the emitted stylesheet carries the faces, so the page can use them")
    func emittedCSS() throws {
        let economist = try ThemeCSSEmitter.emit(.economist)
        #expect(economist.contains(#"--type-body-family: "Economist Serif", "Equity A", "#))
        #expect(economist.contains(#"--type-display-family: "Economist Serif", "Equity A", "Equity B", ui-serif, "New York""#))
        let ft = try ThemeCSSEmitter.emit(.ft)
        #expect(ft.contains(#"--type-display-family: "Financier Display", ui-serif, "New York""#))
        #expect(ft.contains(#"--type-body-family: "Metric", -apple-system"#))
        #expect(ComponentsCSSEmitter.emit().contains("font-family: var(--type-body-family)"), "and components.css is what reads them")
    }

    @Test("themes that never named a face keep the system sans, so Swiss and its kin are unchanged")
    func othersUnchanged() {
        for id in ["swiss", "house", "princeton", "legacy-default", "legacy-dark", "legacy-financial", "legacy-accessible", "liquid-glass"] {
            let theme = Theme.named(id)
            #expect(theme.map { uiRoles($0.structure.type).allSatisfy { $0.1 == .sans } } == true, "\(id)")
        }
    }
}
