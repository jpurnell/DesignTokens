import Foundation
import Testing
@testable import DesignTokens

/// Glass is a function of what is behind it, so a glass recipe says how well each number is grounded (measured, approximated, assumed or not
/// reproduced), carries the solid fill a reader gets when transparency is reduced, and may lift the backdrop's saturation.
@Suite("Fidelity: the glass model")
struct FidelityModelTests {
    private let ink = ColourReference(source: "ink")

    private func recipe(blur: Double? = nil, saturation: Double? = nil, fallback: ColourReference? = nil, fidelity: Fidelity? = nil,
                        scale: ScalePolicy = .free, edge: Double = 1) -> SurfaceRecipe {
        var r = SurfaceRecipe(layers: [.fill(ColourReference(source: "surface", opacity: 0.5))],
                              edges: Edges(top: [EdgeStep(literal: ink, edge)], leading: [], bottom: [], trailing: []),
                              radius: .uniform(8), backdropBlur: blur, ink: ink, scale: scale)
        r.backdropSaturation = saturation
        r.opaqueFallback = fallback
        r.fidelity = fidelity
        return r
    }

    @Test("a recipe with none of the glass fields writes none of their keys, so every existing theme file stays as it was")
    func absent() throws {
        let json = try #require(String(data: JSONEncoder().encode(recipe()), encoding: .utf8))
        for key in ["backdropSaturation", "opaqueFallback", "fidelity"] { #expect(!json.contains(key), Comment(rawValue: key)) }
    }

    @Test("the glass fields survive the codec")
    func roundTrip() throws {
        let glass = recipe(blur: 8, saturation: 1.8, fallback: ColourReference(source: "surface"), fidelity: .approximated)
        let back = try JSONDecoder().decode(SurfaceRecipe.self, from: JSONEncoder().encode(glass))
        #expect(back == glass)
        #expect(back.fidelity == .approximated)
    }

    @Test("a recipe that says nothing about its fidelity is measured")
    func defaultIsMeasured() {
        #expect(recipe().effectiveFidelity == .measured)
        #expect(recipe(fidelity: .assumed).effectiveFidelity == .assumed)
    }

    @Test("there are four fidelities, from best grounded to not reproduced at all")
    func cases() {
        #expect(Fidelity.allCases == [.measured, .approximated, .assumed, .notReproduced])
    }

    @Test("a saturation that is negative or not a number is refused; zero is greyscale and valid")
    func saturation() throws {
        #expect(throws: SurfaceError.saturation(-0.1)) { try recipe(saturation: -0.1).validate() }
        // NaN is never equal to itself, so it is held to the kind of error rather than the value
        for bad in [Double.nan, .infinity] {
            #expect(throws: SurfaceError.self, Comment(rawValue: "\(bad)")) { try recipe(saturation: bad).validate() }
        }
        try recipe(saturation: 0).validate()
        try recipe(saturation: 1.8).validate()
    }

    @Test("a blur that is negative or not a number is refused")
    func blur() throws {
        #expect(throws: SurfaceError.blur(-1)) { try recipe(blur: -1).validate() }
        for bad in [Double.nan, .infinity] {
            #expect(throws: SurfaceError.self, Comment(rawValue: "\(bad)")) { try recipe(blur: bad).validate() }
        }
        try recipe(blur: 0).validate()
    }

    // MARK: Whole-width rule

    @Test("a whole-scale (integer) skin keeps whole-pixel edges; a free-scale skin may draw a half pixel")
    func wholeWidths() throws {
        #expect(throws: SurfaceError.fractionalWidth(0.5)) { try recipe(scale: .integer, edge: 0.5).validate() }
        try recipe(scale: .free, edge: 0.5).validate()
        try recipe(scale: .integer, edge: 1).validate()
    }

    @Test("every shipped whole-scale skin keeps whole-pixel edges")
    func shippedSkins() throws {
        for theme in Theme.all {
            for (role, states) in theme.surfaces?.recipes ?? [:] {
                for (state, r) in states where r.scale == .integer {
                    #expect(throws: Never.self, Comment(rawValue: "\(theme.id) \(role.rawValue) \(state.rawValue)")) { try r.validate() }
                }
            }
        }
    }

    // MARK: Theme-level consistency

    private func theme(with r: SurfaceRecipe, ledger: [FidelityEntry]? = nil) -> Theme {
        var t = Theme.swiss
        t.surfaces = SurfaceSet(recipes: [.panel: [.rest: r]])
        t.fidelityLedger = ledger
        return t
    }

    @Test("a recipe that blurs or lifts its backdrop needs an opaque fallback, or the theme is inconsistent")
    func fallbackRequired() {
        let bare = theme(with: recipe(blur: 8))
        #expect(bare.consistencyProblems.contains { $0.contains("opaque fallback") }, "\(bare.consistencyProblems)")
        let saturated = theme(with: recipe(saturation: 1.5))
        #expect(saturated.consistencyProblems.contains { $0.contains("opaque fallback") })
        let safe = theme(with: recipe(blur: 8, fallback: ColourReference(source: "surface")))
        #expect(!safe.consistencyProblems.contains { $0.contains("opaque fallback") })
    }

    @Test("a recipe that is not measured needs a ledger entry of that status, or the theme is inconsistent")
    func ledgerRequired() {
        let unlisted = theme(with: recipe(fidelity: .approximated))
        #expect(unlisted.consistencyProblems.contains { $0.contains("fidelity ledger") }, "\(unlisted.consistencyProblems)")
        let listed = theme(with: recipe(fidelity: .approximated), ledger: [FidelityEntry(topic: "dark regular glass", status: .approximated, note: "a straight line through a curve")])
        #expect(!listed.consistencyProblems.contains { $0.contains("fidelity ledger") })
        let wrong = theme(with: recipe(fidelity: .assumed), ledger: [FidelityEntry(topic: "x", status: .approximated, note: "")])
        #expect(wrong.consistencyProblems.contains { $0.contains("fidelity ledger") })
    }

    @Test("a theme with a ledger survives the codec, and one without writes no ledger key")
    func ledgerCodec() throws {
        let entry = FidelityEntry(topic: "refraction", status: .notReproduced, note: "CSS has no lens")
        let with = theme(with: recipe(), ledger: [entry])
        #expect(try ThemeCodec.decode(ThemeCodec.encode(with)).fidelityLedger == [entry])
        let json = try #require(String(data: ThemeCodec.encode(theme(with: recipe())), encoding: .utf8))
        #expect(!json.contains("fidelityLedger"))
    }
}
