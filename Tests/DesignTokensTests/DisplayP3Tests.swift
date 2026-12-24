import Foundation
import Testing
@testable import DesignTokens

/// Wide-gamut colours (1.5.0). The expected sRGB values are the ones a host application declares beside its Display P3
/// asset colours, written down before this code existed; the P3 components are that asset catalog's, to its three decimals.
@Suite("Display P3")
struct DisplayP3Tests {
    private func p3(_ red: Double, _ green: Double, _ blue: Double) throws -> DisplayP3 {
        try #require(DisplayP3(red: red, green: green, blue: blue))
    }

    @Test("a component outside 0 to 1, or not finite, is refused")
    func refusesOutOfRange() throws {
        #expect(DisplayP3(red: -0.01, green: 0, blue: 0) == nil)
        #expect(DisplayP3(red: 0, green: 1.01, blue: 0) == nil)
        #expect(DisplayP3(red: 0, green: 0, blue: .nan) == nil)
        #expect(DisplayP3(red: .infinity, green: 0, blue: 0) == nil)
        // stored as given, not computed: the boundaries are kept exactly
        let edges = try #require(DisplayP3(red: 0, green: 0.5, blue: 1))
        #expect(edges.red.isEqual(to: 0) && edges.green.isEqual(to: 0.5) && edges.blue.isEqual(to: 1))
    }

    @Test("the sRGB a P3 colour clamps to is the one the asset's owner declared",
          arguments: [
            (0.498, 0.000, 0.090, "#8B0010"), // red wine, light: outside sRGB
            (0.732, 0.097, 0.218, "#CC0032"), // red wine, dark: outside sRGB
            (0.890, 0.503, 0.435, "#F27A69"), // rosé
            (0.645, 0.804, 0.565, "#99CF89"), // sparkling
            (0.920, 0.906, 0.325, "#EBE722"), // light white
            (0.970, 0.835, 0.325, "#FED32B"), // full white
            (0.925, 0.656, 0.337, "#F8A442"), // aromatic white
            (0.723, 0.478, 0.282, "#C3763D"), // dessert
            (1.0, 1.0, 1.0, "#FFFFFF"),
            (0.0, 0.0, 0.0, "#000000"),
          ])
    func clampsToDeclaredSRGB(red: Double, green: Double, blue: Double, hex: String) throws {
        #expect(try p3(red, green, blue).srgb.hex == hex)
    }

    @Test("P3 values that clamp to the stored sRGB are accepted, and drawn only at standard contrast")
    func acceptsMatching() throws {
        let base = Adaptive(light: 0x8B0010, dark: 0xCC0032, lightIncreased: 0x6E000C, darkIncreased: 0xFF8A94)
        let wide = try base.withDisplayP3(light: p3(0.498, 0, 0.090), dark: p3(0.732, 0.097, 0.218))
        #expect(try wide.displayP3(in: .light, increasedContrast: false) == p3(0.498, 0, 0.090))
        #expect(try wide.displayP3(in: .dark, increasedContrast: false) == p3(0.732, 0.097, 0.218))
        #expect(wide.displayP3(in: .light, increasedContrast: true) == nil)
        #expect(wide.displayP3(in: .dark, increasedContrast: true) == nil)
        // the measured values are untouched
        #expect(wide.value(in: .light, increasedContrast: false) == base.value(in: .light, increasedContrast: false))
        #expect(base.displayP3 == nil)
    }

    @Test("an appearance without a P3 value draws its sRGB value")
    func partial() throws {
        // a host application's accent: P3 in light, plain sRGB in dark
        let accent = try Adaptive(light: 0x8B0010, dark: 0xF54458).withDisplayP3(light: p3(0.498, 0, 0.090), dark: nil)
        #expect(accent.displayP3(in: .dark, increasedContrast: false) == nil)
        #expect(try accent.displayP3(in: .light, increasedContrast: false) == p3(0.498, 0, 0.090))
    }

    @Test("a P3 value whose sRGB clamp is not the stored value is refused, naming the appearance")
    func refusesMismatch() throws {
        let off = Adaptive(light: 0x8B0011, dark: 0xCC0032)
        #expect(throws: WideGamutError.mismatch(appearance: "light", declared: "#8B0011", converted: "#8B0010")) {
            try off.withDisplayP3(light: p3(0.498, 0, 0.090), dark: nil)
        }
        #expect(throws: WideGamutError.mismatch(appearance: "dark", declared: "#CC0032", converted: "#8B0010")) {
            try Adaptive(light: 0x8B0010, dark: 0xCC0032).withDisplayP3(light: nil, dark: p3(0.498, 0, 0.090))
        }
    }

    @Test("a dark P3 value on a colour with no dark value is refused")
    func refusesDarkWithoutDark() throws {
        #expect(throws: WideGamutError.darkWithoutDark) {
            try Adaptive(light: 0x8B0010).withDisplayP3(light: nil, dark: p3(0.498, 0, 0.090))
        }
    }

    @Test("a light-only copy drops the dark P3 value with the dark value")
    func strippingDark() throws {
        let wide = try Adaptive(light: 0x8B0010, dark: 0xCC0032).withDisplayP3(light: p3(0.498, 0, 0.090), dark: p3(0.732, 0.097, 0.218))
        let light = wide.strippingDark()
        #expect(light.dark == nil)
        #expect(try light.displayP3(in: .light, increasedContrast: false) == p3(0.498, 0, 0.090))
        #expect(light.displayP3?.dark == nil)
    }

    @Test("a colour without P3 encodes exactly as it did before 1.5.0")
    func encodingUnchanged() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let plain = Adaptive(light: 0x8B0010, dark: 0xCC0032)
        let json = try #require(String(data: encoder.encode(plain), encoding: .utf8))
        #expect(json == ##"{"dark":"#CC0032","light":"#8B0010"}"##)
    }

    @Test("a colour with P3 round-trips, and a file whose P3 does not match its sRGB is refused")
    func codable() throws {
        let wide = try Adaptive(light: 0x8B0010, dark: 0xCC0032).withDisplayP3(light: p3(0.498, 0, 0.090), dark: p3(0.732, 0.097, 0.218))
        let data = try JSONEncoder().encode(wide)
        #expect(try JSONDecoder().decode(Adaptive.self, from: data) == wide)

        let tampered = ##"{"light":"#8B0011","displayP3":{"light":{"red":0.498,"green":0,"blue":0.09}}}"##
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Adaptive.self, from: Data(tampered.utf8))
        }
        let outOfRange = ##"{"light":"#8B0010","displayP3":{"light":{"red":1.5,"green":0,"blue":0.09}}}"##
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Adaptive.self, from: Data(outOfRange.utf8))
        }
    }

    @Test("no theme before the wine themes carries a P3 value, so their files are unchanged")
    func existingThemesUnchanged() throws {
        for theme in Theme.all where !theme.id.hasPrefix("wine-") {
            let json = try #require(String(data: ThemeCodec.encode(theme), encoding: .utf8))
            #expect(!json.contains("displayP3"), "\(theme.id)")
        }
    }
}
