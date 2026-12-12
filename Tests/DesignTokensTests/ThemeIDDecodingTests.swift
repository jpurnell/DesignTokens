import Foundation
import Testing
import DesignTokens

/// A theme can arrive from outside (DesignTokensWeb takes custom JSON), and its `id` ends up in a selector, a stamp, a
/// comment and a file name. The emitters have always refused an id that is not a slug; since 1.0.0 the decoder refuses
/// it too, so a theme that decodes is one every emitter will write. A theme built in code is not checked until it is
/// emitted (`ThemeEmitError.invalidID`), because a program can fix an id it made itself.
///
/// This file imports `DesignTokens` without `@testable`.
@Suite("Contract: a theme's id is a slug when it is decoded")
struct ThemeIDDecodingTests {
    /// One id for each way the rule (1 to 64 ASCII lower-case letters, digits, '-', '_' or '+'; first a letter or digit;
    /// no '--') can be broken.
    private static let notSlugs: [(String, String)] = [
        ("", "empty"),
        ("Swiss", "upper case"),
        ("a b", "a space"),
        ("-swiss", "starts with a hyphen"),
        ("_swiss", "starts with an underscore"),
        ("a--b", "a double hyphen"),
        ("a/b", "a slash"),
        ("a\"b", "a quote"),
        ("a]b", "a bracket"),
        ("caf\u{E9}", "non-ASCII"),
        ("a\nb", "a line break"),
        ("</style>", "markup"),
        (String(repeating: "a", count: 65), "65 characters"),
    ]

    @Test("an id that is not a slug is refused, whichever way it is wrong")
    func refusesEveryKindOfBadID() throws {
        for (id, why) in Self.notSlugs {
            var theme = Theme.swiss
            theme.id = id
            let data = try ThemeCodec.encode(theme)
            #expect(throws: DecodingError.self, "\(why): ThemeCodec.decode") { try ThemeCodec.decode(data) }
            #expect(throws: DecodingError.self, "\(why): JSONDecoder") { try JSONDecoder().decode(Theme.self, from: data) }
        }
    }

    @Test("the refusal names the id and says what an id may be")
    func refusalSaysWhy() throws {
        var theme = Theme.swiss
        theme.id = "Not A Slug"
        let data = try ThemeCodec.encode(theme)
        do {
            _ = try ThemeCodec.decode(data)
            Issue.record("a non-slug id decoded")
        } catch let DecodingError.dataCorrupted(context) {
            #expect(context.debugDescription.contains("slug"), "\(context.debugDescription)")
            #expect(context.debugDescription.contains("Not A Slug"), "\(context.debugDescription)")
            #expect(context.codingPath.map(\.stringValue) == ["id"], "\(context.codingPath)")
        } catch {
            Issue.record("expected DecodingError.dataCorrupted, got \(error)")
        }
    }

    @Test("every registered id, a composed id and the longest allowed id still decode")
    func slugsStillDecode() throws {
        for theme in Theme.all { #expect(try ThemeCodec.decode(ThemeCodec.encode(theme)).id == theme.id) }
        for id in ["swiss+princeton", "a", "0", "a_b-c+d", String(repeating: "a", count: 64)] {
            var theme = Theme.swiss
            theme.id = id
            #expect(try ThemeCodec.decode(ThemeCodec.encode(theme)).id == id, "\(id)")
        }
    }

    @Test("a theme built in code with a bad id is still refused by the emitters, not at construction")
    func emittersStillRefuse() {
        var theme = Theme.swiss
        theme.id = "Not A Slug"
        #expect(throws: ThemeEmitError.invalidID("Not A Slug")) { try ThemeCSSEmitter.emit(theme) }
    }
}
