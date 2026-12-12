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

    @Test("the emitters for surfaces other than the web are callable with the arguments a consumer passes")
    func nonWebEmittersAreCallable() throws {
        let swiss = Theme.swiss
        let slot = try #require(ThemeSlot.slots(for: swiss).first)
        #expect(try GTKEmitter.emit(swiss, slot: slot).contains("@define-color"))
        _ = GTKEmitter.settings(swiss)
        #expect(try ANSIEmitter.emit(swiss).isEmpty == false)
        #expect(try SlidesEmitter.emitList(swiss).isEmpty == false)
        #expect(try SlidesEmitter.emitColourScheme(swiss, slot: slot).isEmpty == false)
        #expect(try SlidesEmitter.emitFontScheme(swiss).isEmpty == false)
        #expect(GlassEmitter.hasGlass(Theme.liquidGlass))
        #expect(try GlassEmitter.emit(Theme.liquidGlass).isEmpty == false)
        #expect(try GalleryEmitter.emit(themes: [swiss]).isEmpty == false)

        let stamp = try TumblrEmitter.stamp(for: swiss)
        #expect(BlogStamp.parse(stamp.text) == stamp)
        #expect(try TumblrEmitter.emit(swiss).isEmpty == false)
        let document = try TumblrThemeEmitter.emit(swiss, parameters: .placeholders)
        #expect(BlogChecker.compare(html: document, expected: stamp) == .current(stamp))
    }
}
