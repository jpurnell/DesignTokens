import Foundation
import Testing
@testable import DesignTokens

/// Glass nests: a button inside a panel inside a window take radii that shrink by the padding between them, so the curves stay parallel.
@Suite("Concentric corner radii")
struct ConcentricRadiusTests {
    private let ink = ColourReference(source: "ink")

    private func theme(parent: CornerRadius, child: CornerRadius) -> Theme {
        func recipe(_ radius: CornerRadius) -> SurfaceRecipe {
            SurfaceRecipe(layers: [.fill(ColourReference(source: "surface"))], edges: nil, radius: radius, backdropBlur: nil, ink: ink, scale: .free)
        }
        var t = Theme.swiss
        t.surfaces = SurfaceSet(recipes: [.panel: [.rest: recipe(parent)], .button: [.rest: recipe(child)]])
        return t
    }

    @Test("a concentric radius survives the codec, and a recipe says what it is")
    func roundTrip() throws {
        let radius = CornerRadius.concentric(inset: 4)
        #expect(try JSONDecoder().decode(CornerRadius.self, from: JSONEncoder().encode(radius)) == radius)
        #expect(radius != .uniform(4))
    }

    @Test("an inset that is negative or not a number is refused")
    func invalid() throws {
        func recipe(_ inset: Double) -> SurfaceRecipe {
            SurfaceRecipe(layers: [], edges: nil, radius: .concentric(inset: inset), backdropBlur: nil, ink: ink, scale: .free)
        }
        #expect(throws: SurfaceError.concentric(-1)) { try recipe(-1).validate() }
        for bad in [Double.nan, .infinity] { #expect(throws: SurfaceError.self, Comment(rawValue: "\(bad)")) { try recipe(bad).validate() } }
        try recipe(0).validate()
        try recipe(6).validate()
    }

    @Test("the stylesheet writes a concentric radius as the parent's radius less the inset, never below zero")
    func css() throws {
        let css = try ThemeCSSEmitter.emit(theme(parent: .uniform(16), child: .concentric(inset: 4)))
        #expect(css.contains("border-radius: max(0px, calc(var(--dt-parent-radius, 0px) - 4px));"))
    }

    @Test("a uniform recipe sets the parent radius its children read, but only in a theme that has a concentric one")
    func parent() throws {
        let nested = try ThemeCSSEmitter.emit(theme(parent: .uniform(16), child: .concentric(inset: 4)))
        #expect(nested.contains("--dt-parent-radius: 16px;"))
        for plain in Theme.all where plain.id != "liquid-glass" {
            let css = try ThemeCSSEmitter.emit(plain)
            #expect(!css.contains("--dt-parent-radius"), Comment(rawValue: plain.id))
        }
        let flat = try ThemeCSSEmitter.emit(theme(parent: .uniform(16), child: .uniform(8)))
        #expect(!flat.contains("--dt-parent-radius"))
    }

    @Test("a round control may not be a concentric corner: the capsule rule still holds")
    func circleStillCapsule() {
        #expect(CornerRadius.capsule != .concentric(inset: 0))
    }
}
