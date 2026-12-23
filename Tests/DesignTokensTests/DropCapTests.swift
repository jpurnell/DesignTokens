import Foundation
import Testing
@testable import DesignTokens

/// The drop cap: an optional part of a theme's structure, the number of lines an article's first letter sinks. Economist has one
/// (economist.com sinks the first letter two lines, read from an article on 2026-12-23); a theme without one encodes as it always did.
@Suite("Drop cap")
struct DropCapTests {
    @Test("Economist sinks its first letter two lines; Swiss and FT have no drop cap")
    func registered() {
        #expect(Theme.economist.structure.dropCap == DropCap(lines: 2))
        #expect(Theme.swiss.structure.dropCap == nil)
        #expect(Theme.ft.structure.dropCap == nil)
    }

    @Test("lines from 2 to 6 are consistent; 1, 7 and 0 are not", arguments: [(2, true), (6, true), (1, false), (7, false), (0, false)])
    func range(lines: Int, consistent: Bool) {
        var theme = Theme.economist
        theme.structure.dropCap = DropCap(lines: lines)
        let flagged = theme.consistencyProblems.contains { $0.contains("structure.dropCap.lines") }
        #expect(flagged == !consistent, "\(theme.consistencyProblems)")
    }

    @Test("the JSON carries dropCap.lines for Economist, and no dropCap key for a theme without one; both round-trip")
    func json() throws {
        let economist = try ThemeCodec.encode(.economist)
        let object = try #require(try JSONSerialization.jsonObject(with: economist) as? [String: Any])
        let structure = try #require(object["structure"] as? [String: Any])
        #expect((structure["dropCap"] as? [String: Any])?["lines"] as? Int == 2)
        #expect(try ThemeCodec.decode(economist) == .economist)
        let swiss = try ThemeCodec.encode(.swiss)
        let swissStructure = try #require((try JSONSerialization.jsonObject(with: swiss) as? [String: Any])?["structure"] as? [String: Any])
        #expect(swissStructure["dropCap"] == nil)
        #expect(try ThemeCodec.decode(swiss) == .swiss)
    }

    private func stylesheet(_ theme: Theme) throws -> String {
        let path = "\(NetNewsWireEmitter.bundleName(theme)).nnwtheme/stylesheet.css"
        return try #require(try NetNewsWireEmitter.emit(theme).first { $0.path == path }).contents
    }

    @Test("NetNewsWire: the first paragraph's first letter, direct or inside one wrapper, sinks the theme's lines in body ink")
    func netNewsWire() throws {
        let css = try stylesheet(.economist)
        #expect(css.contains("""
            .articleBody > p:first-of-type::first-letter,
            .articleBody > div:first-child > p:first-of-type::first-letter {
              -webkit-initial-letter: 2;
              initial-letter: 2;
              color: var(--text);
              font-weight: \(Theme.economist.structure.type.body.weight);
              margin-right: 0.08em;
            }
            """))
        for theme in [Theme.swiss, .ft, .legacyAccessible] {
            #expect(!(try stylesheet(theme)).contains("initial-letter"), "\(theme.id)")
        }
    }
}
