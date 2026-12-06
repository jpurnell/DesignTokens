import Testing
@testable import DesignTokens

/// The `banner` and `chip` surface roles (0.28.0). No system drew either, so each skin's recipe is chosen, not measured: the ledger says so
/// (`Fidelity.assumed`), and the tests pin what the choice must keep: every skinned theme has both, a chip does not look like its button, and a
/// theme with no surfaces is untouched.
@Suite("Banner and chip surface roles")
struct ThemeBannerChipTests {
    private static let skins: [Theme] = [.system7, .platinum, .openstep, .water, .liquidGlass]

    @Test("the two roles exist, spelled as the CSS and the JSON write them")
    func roles() {
        #expect(SurfaceRole(rawValue: "banner") == .banner)
        #expect(SurfaceRole(rawValue: "chip") == .chip)
        #expect(SurfaceRole.allCases.contains(.banner) && SurfaceRole.allCases.contains(.chip))
    }

    @Test("every skinned theme defines a banner and a chip at rest, and says they are assumed, not measured")
    func everySkinHasBoth() throws {
        for theme in Self.skins {
            let surfaces = try #require(theme.surfaces, Comment(rawValue: theme.id))
            for role in [SurfaceRole.banner, .chip] {
                let recipe = try #require(surfaces.recipes[role]?[.rest], Comment(rawValue: "\(theme.id) \(role.rawValue)"))
                #expect(recipe.fidelity == .assumed, Comment(rawValue: "\(theme.id) \(role.rawValue)"))
            }
            #expect(surfaces.recipes[.chip]?.count == 1, Comment(rawValue: "\(theme.id): a chip is not pressed, so only rest"))
        }
    }

    @Test("a chip is not drawn as its theme's button, so it does not look pressable")
    func chipIsNotAButton() throws {
        for theme in Self.skins {
            let surfaces = try #require(theme.surfaces)
            let chip = try #require(surfaces.recipes[.chip]?[.rest])
            let button = try #require(surfaces.recipes[.button]?[.rest])
            #expect(chip != button, Comment(rawValue: theme.id))
        }
    }

    @Test("every colour a banner or chip recipe names resolves in its theme, so nothing draws clear")
    func coloursResolve() throws {
        for theme in Self.skins {
            let surfaces = try #require(theme.surfaces)
            for role in [SurfaceRole.banner, .chip] {
                let recipe = try #require(surfaces.recipes[role]?[.rest])
                let name = recipe.ink.source
                let ink = try #require(ColorRole(rawValue: name).map { theme.palette[$0] } ?? theme.palette.extras[name],
                                       Comment(rawValue: "\(theme.id) \(role.rawValue) ink \(name)"))
                #expect(ink.light.alpha > 0, Comment(rawValue: "\(theme.id) \(role.rawValue): the words are drawn, not clear"))
            }
        }
    }

    @Test("a theme with no surfaces has no banner or chip recipe, so its banners and chips look as they always did")
    func unskinnedThemesAreUntouched() {
        for theme in [Theme.swiss, .house, .princeton, .princeton2000, .ft, .economist, .console] {
            #expect(theme.surfaces == nil, Comment(rawValue: theme.id))
        }
    }
}
