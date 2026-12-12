import Foundation
import Testing
import DesignTokens

/// The theme JSON is a wire format: `DesignTokensWeb` takes it from outside, and the generators write it for tools that cannot
/// import Swift. Two promises: what the emitter writes decodes and re-encodes to the same bytes, and a file written by 1.0.0
/// still decodes in every 1.x.
///
/// This file imports `DesignTokens` without `@testable`.
@Suite("Contract: theme JSON")
struct JSONRoundTripTests {
    @Test("every registered theme's JSON decodes, and encoding the result gives the same bytes")
    func everyThemeRoundTrips() throws {
        #expect(Theme.all.count == 16)
        for theme in Theme.all {
            let emitted = try ThemeJSONEmitter.emit(theme)
            let decoded = try ThemeCodec.decode(Data(emitted.utf8))
            #expect(decoded == theme, "\(theme.id): decoding the emitted JSON gives back a different theme")
            #expect(String(decoding: try ThemeCodec.encode(decoded), as: UTF8.self) == emitted, "\(theme.id): re-encoding changed the bytes")
        }
    }

    /// `Golden/swiss-1.0.0.json` is the Swiss theme as 1.0.0 wrote it. It is never regenerated: that is what makes "a 1.0.0 file
    /// decodes in every 1.x" a check and not a hope. Its values are not compared with today's Swiss, which may change in a minor.
    @Test("the theme JSON written by 1.0.0 still decodes, and round-trips through the current codec")
    func frozenFixtureDecodes() throws {
        let fixture = try Data(contentsOf: ContractGolden.url("swiss-1.0.0.json"))
        let theme = try ThemeCodec.decode(fixture)
        #expect(theme.id == "swiss")
        #expect(theme.name == "Swiss")
        let again = try ThemeCodec.decode(try ThemeCodec.encode(theme))
        #expect(again == theme)
    }

    @Test("input that is not a theme is refused, so a passing decode means something")
    func garbageIsRefused() {
        #expect(throws: (any Error).self) { try ThemeCodec.decode(Data("{}".utf8)) }
        #expect(throws: (any Error).self) { try ThemeCodec.decode(Data("not json".utf8)) }
    }
}
