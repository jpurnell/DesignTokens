import Foundation
import Testing
@testable import DesignTokens

/// The real glass bends what is behind its rim. CSS cannot, except in Chromium, where an SVG displacement filter is accepted as a
/// `backdrop-filter`. The demo is its own page, labelled, outside the theme's stylesheet, and it says what the spike found in each browser.
@Suite("Refraction demo")
struct RefractionDemoTests {
    private func demo() throws -> String {
        try #require(try GalleryEmitter.emit().first { $0.path == "gallery/refraction-demo.html" }, "the demo page").contents
    }

    @Test("the demo is a standalone page of the gallery, linked from it, and fetches nothing")
    func standalone() throws {
        let page = try demo()
        #expect(page.hasPrefix("<!doctype html>"))
        #expect(!page.contains("http://") || !page.contains("src=\"http"), "no network source")
        #expect(!page.contains("href=\"http") && !page.contains("<script"), "no script, no network link")
        let index = try #require(try GalleryEmitter.emit().first { $0.path == "gallery/index.html" }).contents
        #expect(index.contains("href=\"refraction-demo.html\""))
    }

    @Test("it is labelled as an experiment: Chromium only, not part of the theme, and the real glass does more")
    func labelled() throws {
        let page = try demo()
        #expect(page.contains("Chromium"))
        #expect(page.lowercased().contains("experiment"))
        #expect(page.contains("not part of the Liquid Glass theme"))
    }

    @Test("it draws the same glass beside a lens: a plain blur panel and a panel whose backdrop filter is an SVG displacement")
    func panels() throws {
        let page = try demo()
        #expect(page.contains("feDisplacementMap"))
        #expect(page.contains("backdrop-filter: url(#glass-lens)"))
        #expect(page.contains("backdrop-filter: blur(9px) saturate(1.8)"), "the theme's own filter, for comparison")
    }

    @Test("it sits over the detailed backdrop (a 4 px checker and diagonal stripes), the one that shows a lens")
    func backdrop() throws {
        let page = try demo()
        #expect(page.contains("repeating-conic-gradient") && page.contains("repeating-linear-gradient"))
    }

    @Test("it reports what the spike found, browser by browser, with the date")
    func findings() throws {
        let page = try demo()
        #expect(page.contains("2026-11-29"))
        #expect(page.contains("Chrome") && page.contains("Firefox") && page.contains("Safari"))
        #expect(page.contains("not tested"), "Safari could not be tested: the page says so")
    }

    @Test("the lens is guarded, so a browser that cannot use it falls back to the plain glass and not to nothing")
    func guarded() throws {
        let page = try demo()
        #expect(page.contains("@supports"))
    }
}
