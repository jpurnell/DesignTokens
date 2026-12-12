import Foundation
import Testing
import DesignTokens

/// Compiling this file is the cheapest API check there is: it *uses*, as a package consumer does and without `@testable`,
/// the symbols the portfolio's packages call today (the theme registry, the three emitters, the generator, the codec, the
/// validator and the app-palette protocol). A rename or a removed argument fails the build before any assertion runs.
/// It is a smoke net under `swift package diagnose-api-breaking-changes`, not a replacement for it.
@Suite("Contract: the surface consumers call")
struct StableSurfaceTests {
    /// A consumer's own palette: the shape `AppPaletteSource` asks for.
    private enum ConsumerPalette: AppPaletteSource {
        static var palette: AppPalette { AppPalette(id: "consumer") }
    }

    @Test("the registry, the emitters and the generator are callable with the arguments consumers pass")
    func emittersAreCallable() throws {
        let swiss = try #require(Theme.named("swiss"))
        #expect(Theme.all.contains(swiss))

        let css = try ThemeCSSEmitter.emit(swiss)
        #expect(css.contains("--accent"))
        let scoped = try ThemeCSSEmitter.emit(swiss, scope: ".dt-scope")
        #expect(scoped.contains(".dt-scope"))
        #expect(ComponentsCSSEmitter.emit().contains(".dt-chip"))

        let all = try Generator.files(for: Theme.all, includeDefaults: true, formats: nil, scope: nil)
        let css2 = try Generator.files(for: [swiss], includeDefaults: false, formats: [.css])
        #expect(all.count > css2.count)
        #expect(css2.map(\.path) == ["themes/swiss.css"])
    }

    @Test("the codec and the validator are callable, and a theme survives the codec")
    func codecAndValidator() throws {
        let swiss = Theme.swiss
        let data = try ThemeCodec.encode(swiss)
        #expect(try ThemeCodec.decode(data) == swiss)
        let fingerprint = try ThemeCodec.fingerprint(of: swiss)
        #expect(fingerprint.count == 16 && fingerprint.allSatisfy(\.isHexDigit), "\(fingerprint)")
        #expect(fingerprint == Fingerprint.fnv1a64(data))
        // FNV-1a of no bytes is the published 64-bit offset basis.
        #expect(Fingerprint.fnv1a64(Data()) == "cbf29ce484222325")
        _ = ThemeValidator.validate(swiss)
        #expect(ConsumerPalette.validate().paletteID == "consumer")
    }
}
