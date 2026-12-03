import Foundation
import Testing
@testable import DesignTokens

/// Expected values are what the live reunions.princeton2000.org defines today, read from the `[data-bs-theme="princeton-light-light"]` and
/// `"princeton-dark-dark"` blocks of its `ignite-core.min.css` (2026-12-03), plus the Bootstrap defaults under them. Not the theme's output.
/// The link colour is the one deliberate departure: the site's orange links are 2.7:1 on white, so the theme's `link` is a darker orange that
/// reads as text, and the brand orange stays as `accent`.
@Suite("Princeton 2000 theme")
struct Princeton2000ThemeTests {
    private var theme: Theme { Theme.princeton2000 }

    private func light(_ role: ColorRole) -> String { theme.palette[role].light.hex }
    private func dark(_ role: ColorRole) throws -> String { try #require(theme.palette[role].dark, "no dark \(role.rawValue)").hex }
    private func extra(_ name: String) throws -> Adaptive { try #require(theme.palette.extras[name], "no extra \(name)") }

    @Test("it is registered after Princeton, with both appearances")
    func registered() throws {
        #expect(theme.id == "princeton2000" && theme.name == "Princeton 2000")
        #expect(theme.appearances == .both)
        #expect(Theme.named("princeton2000") == theme)
        let ids = Theme.all.map(\.id)
        let before = try #require(ids.firstIndex(of: "princeton"), "princeton is registered")
        #expect(ids.firstIndex(of: "princeton2000") == before + 1)
    }

    @Test("the light neutrals are the site's: #212529 ink, white page, #F8F9FA surface, #DEE2E6 rule")
    func lightNeutrals() {
        #expect(light(.ink) == "#212529" && light(.background) == "#FFFFFF" && light(.surface) == "#F8F9FA" && light(.rule) == "#DEE2E6")
    }

    @Test("the dark neutrals are the site's: #DEE2E6 ink, #212529 page, #2B3035 surface, #495057 rule")
    func darkNeutrals() throws {
        #expect(try dark(.ink) == "#DEE2E6" && dark(.background) == "#212529" && dark(.surface) == "#2B3035" && dark(.rule) == "#495057")
    }

    @Test("the accent is the brand orange the logo needs, #EE7F2D, and #FF9F4D in dark")
    func accent() throws {
        #expect(light(.accent) == "#EE7F2D")
        #expect(try dark(.accent) == "#FF9F4D")
    }

    @Test("the site's hover orange and its near-black are kept as extras: accentHover #CC6B26 / #FFBF7D, secondary #2D2C2F / #4D4C4F")
    func extras() throws {
        let hover = try extra("accentHover"), secondary = try extra("secondary")
        #expect(hover.light.hex == "#CC6B26" && hover.dark?.hex == "#FFBF7D")
        #expect(secondary.light.hex == "#2D2C2F" && secondary.dark?.hex == "#4D4C4F")
    }

    @Test("the logo's orange is an extra, #EE7F2D in both appearances: the site hard-codes it for links, the nav and the site name, light and dark")
    func brand() throws {
        let brand = try extra("brand")
        #expect(brand.light.hex == "#EE7F2D" && brand.dark?.hex == "#EE7F2D")
        #expect(brand.light.hex == light(.accent), "it is the light accent")
        #expect(try brand.dark?.hex != dark(.accent), "the dark accent is the brighter #FF9F4D; the brand does not follow it")
    }

    @Test("link text is at least 4.5:1 on the page and the surface in both appearances, and its hover is darker (lighter in dark)")
    func linkContrast() throws {
        let link = theme.palette.link, hover = try extra("linkHover")
        let lightLink = link.light.rgb, darkLink = try #require(link.dark).rgb
        for (name, bg) in [("background", theme.palette.background), ("surface", theme.palette.surface)] {
            #expect(lightLink.contrastRatio(with: bg.light.rgb) >= 4.5, Comment(rawValue: "light link on \(name)"))
            #expect(darkLink.contrastRatio(with: try #require(bg.dark).rgb) >= 4.5, Comment(rawValue: "dark link on \(name)"))
        }
        let white = theme.palette.background.light.rgb
        #expect(hover.light.rgb.contrastRatio(with: white) > lightLink.contrastRatio(with: white), "light hover is darker")
        let page = try #require(theme.palette.background.dark).rgb
        #expect(try #require(hover.dark).rgb.contrastRatio(with: page) > darkLink.contrastRatio(with: page), "dark hover is lighter")
    }

    @Test("body ink reads on the page and the surface at 4.5:1 or more in both appearances")
    func inkContrast() throws {
        for appearance in [false, true] {
            let ink = appearance ? try #require(theme.palette.ink.dark) : theme.palette.ink.light
            for bg in [theme.palette.background, theme.palette.surface] {
                let ground = appearance ? try #require(bg.dark) : bg.light
                #expect(ink.rgb.contrastRatio(with: ground.rgb) >= 4.5, "ink, dark \(appearance)")
            }
        }
    }

    @Test("the first series is the brand orange, and there are eight with a dark value each")
    func series() throws {
        let first = try #require(theme.palette.series.first)
        #expect(first.name == "orange" && first.color.light.hex == "#EE7F2D" && first.color.dark?.hex == "#FF9F4D")
        #expect(theme.palette.series.count == 8)
        #expect(theme.palette.series.allSatisfy { $0.color.dark != nil }, "dark series")
    }

    @Test("the type is the site's: text in Libre Franklin at 16 px and a 1.15 line, headings and display in TAY Lennon, each with the system sans behind it")
    func type() {
        let roles = theme.structure.type
        #expect(roles.body.family == .named("Libre Franklin", fallback: .sans))
        #expect(abs(roles.body.size - 16) < 1e-9 && abs(roles.body.lineHeight - 1.15) < 1e-9, "the site's body is 1rem/1.15")
        for role in [roles.heading, roles.uiTitle, roles.display] { #expect(role.family == .named("TAYLennonRegular", fallback: .sans)) }
    }

    @Test("it validates and round-trips like every registered theme")
    func validates() throws {
        #expect(theme.appearanceIssues.isEmpty)
        #expect(ThemeValidator.deviations(of: theme) == [])
        #expect(try ThemeCodec.decode(try ThemeCodec.encode(theme)) == theme)
    }
}
