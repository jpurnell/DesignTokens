import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif
import Testing
@testable import DesignTokens

/// Water's icons are original drawings in the manner of the era (a glossy gel body, a highlight across the top, a soft shadow beneath), as
/// vectors on a 56-unit grid. They are not traced from Apple's artwork, and none of them draws a logo or a face of an Apple product.
@Suite("Water theme: icons")
struct WaterIconTests {
    private static let names = ["application", "calendar", "clock", "console", "disk", "document", "folder", "mail", "preferences", "trash"]

    private var set: IconSet? { Theme.water.icons }

    private func parses(_ svg: String) -> Bool { XMLParser(data: Data(svg.utf8)).parse() }

    @Test("Water carries ten icons, each a 56 x 56 drawing with a unique kebab-case name")
    func theSet() throws {
        let set = try #require(set)
        #expect(set.icons.map(\.name).sorted() == Self.names)
        #expect(Set(set.icons.map(\.name)).count == set.icons.count)
        #expect(set.icons.allSatisfy { $0.viewBox == "0 0 56 56" })
    }

    @Test("every icon is well-formed SVG that uses only drawing elements")
    func wellFormed() throws {
        for icon in try #require(set).icons {
            let svg = IconEmitter.emit(icon)
            #expect(parses(svg), Comment(rawValue: "\(icon.name) is not well-formed"))
            for tag in ["script", "foreignObject", "image", "style", "a ", "text", "filter"] { #expect(!svg.contains("<" + tag), Comment(rawValue: "\(icon.name) uses <\(tag)")) }
        }
    }

    @Test("every icon is glossy and grounded: a gradient body, a translucent highlight, and a soft shadow under it")
    func glossy() throws {
        for icon in try #require(set).icons {
            #expect(icon.body.contains("Gradient id="), Comment(rawValue: "\(icon.name) has no gradient"))
            #expect(icon.body.contains("stop-opacity"), Comment(rawValue: "\(icon.name) has no translucent highlight or shadow"))
            #expect(icon.body.contains("radialGradient"), Comment(rawValue: "\(icon.name) has no soft shadow"))
        }
    }

    @Test("ids are unique inside an icon and prefixed by it, so two icons on one page cannot capture each other's gradients")
    func ids() throws {
        var seen: Set<String> = []
        for icon in try #require(set).icons {
            let ids = Self.matches(#"id="([^"]+)""#, in: icon.body)
            #expect(Set(ids).count == ids.count, Comment(rawValue: icon.name))
            #expect(seen.isDisjoint(with: ids), Comment(rawValue: "\(icon.name) reuses an id"))
            seen.formUnion(ids)
        }
    }

    private static func matches(_ pattern: String, in text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        return regex.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { Range($0.range(at: 1), in: text).map { String(text[$0]) } }
    }

    @Test("the generator writes one file per icon under themes/water.icons")
    func generated() throws {
        let files = try Generator.files(for: [.water], includeDefaults: false, formats: [.icons])
        #expect(files.map(\.path).sorted() == Self.names.map { "themes/water.icons/\($0).svg" })
    }

    @Test("the gallery shows each icon of a skin that has them, from the generated files")
    func gallery() throws {
        let files = try GalleryEmitter.emit()
        let html = try #require(files.first { $0.path == "gallery/index.html" }).contents
        for name in Self.names { #expect(html.contains("../themes/water.icons/\(name).svg"), Comment(rawValue: name)) }
        #expect(html.contains("class=\"skin-icons\""))
    }

    @Test("the dock puts icons on its tiles")
    func dockIcons() throws {
        let files = try GalleryEmitter.emit()
        let html = try #require(files.first { $0.path == "gallery/index.html" }).contents
        #expect(html.contains("class=\"skin-dock__icon\""))
    }
}

@Suite("Water theme: a bare dock tile")
struct WaterBareTileTests {
    @Test("a tile with no layers takes its button's ground off, so only the icon shows")
    func bare() throws {
        let css = try ThemeCSSEmitter.emit(Theme.water)
        let scope = "[data-theme-name=\"water\"]"
        let rule = try #require(css.range(of: "\(scope) .dt-dock__tile {"))
        #expect(css[rule.upperBound...].prefix(while: { $0 != "}" }).contains("background: none;"))
        let others = try ThemeCSSEmitter.emit(Theme.openstep)
        let tile = try #require(others.range(of: "[data-theme-name=\"openstep\"] .dt-dock__tile {"))
        #expect(!others[tile.upperBound...].prefix(while: { $0 != "}" }).contains("background: none;"), "OPENSTEP's tile has a ground")
    }
}
