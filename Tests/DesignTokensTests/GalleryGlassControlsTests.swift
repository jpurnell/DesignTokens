import Foundation
import Testing
@testable import DesignTokens

/// Glass has to be judged over something detailed and coloured, and its solid fallback has to be looked at: a media query cannot be pinned
/// from a page, so the gallery sets an attribute that the theme's stylesheet also answers to.
@Suite("Gallery: backdrops and switches for glass")
struct GalleryGlassControlsTests {
    private func file(_ path: String) throws -> String {
        try #require(try GalleryEmitter.emit().first { $0.path == path }, Comment(rawValue: path)).contents
    }

    @Test("two more backdrops, a saturated colour field and a fine detailed scene, each a button with its own data-backdrop")
    func backdropButtons() throws {
        let html = try file("gallery/index.html")
        #expect(html.contains("data-backdrop=\"colour\"") && html.contains("data-backdrop=\"detail\""))
    }

    @Test("the new backdrops are drawn by the page's own CSS and fetch nothing: no url(), no image, no network")
    func backdropsAreGenerated() throws {
        let css = try file("gallery/gallery.css")
        for name in ["colour", "detail"] {
            let rule = try #require(css.range(of: ".stage[data-backdrop=\"\(name)\"] {"), Comment(rawValue: name))
            let body = css[rule.upperBound...].prefix(while: { $0 != "}" })
            #expect(body.contains("gradient("), Comment(rawValue: name))
            #expect(!body.contains("url("), Comment(rawValue: name))
        }
    }

    @Test("the detailed backdrop has something fine enough to be blurred away (a 4 px checker) and something to bend (diagonal stripes)")
    func detailContent() throws {
        let css = try file("gallery/gallery.css")
        let rule = try #require(css.range(of: ".stage[data-backdrop=\"detail\"] {"))
        let body = String(css[rule.upperBound...].prefix(while: { $0 != "}" }))
        #expect(body.contains("repeating-conic-gradient") && body.contains("repeating-linear-gradient"))
        #expect(body.contains("8px 8px"), "a checker of 4 px cells")
    }

    @Test("two switches, reduced transparency and raised contrast, are in the header")
    func switches() throws {
        let html = try file("gallery/index.html")
        #expect(html.contains("data-transparency"))
        #expect(html.contains("data-contrast-toggle"))
    }

    @Test("the script sets the attributes the theme's stylesheet answers to, and keeps them in the hash")
    func script() throws {
        let js = try file("gallery/gallery.js")
        #expect(js.contains("data-reduced-transparency"))
        #expect(js.contains("data-contrast"))
        #expect(js.contains("transparency=") || js.contains("rt="))
    }

    @Test("the attribute the gallery sets is the one the glass theme's stylesheet writes a rule for")
    func attributesMatch() throws {
        let css = try ThemeCSSEmitter.emit(Theme.liquidGlass)
        let js = try file("gallery/gallery.js")
        for attribute in ["data-reduced-transparency", "data-contrast"] {
            #expect(css.contains(attribute) && js.contains(attribute), Comment(rawValue: attribute))
        }
    }

    @Test("the gallery shows the glass skin's fidelity ledger under its scene")
    func ledgerShown() throws {
        let html = try file("gallery/index.html")
        #expect(html.contains("class=\"fidelity-ledger\""))
        #expect(html.contains("refraction"))
        #expect(html.contains("data-fidelity=\"notReproduced\""))
    }
}
