import Foundation
import Testing
import DesignTokens

/// The test the proposal asks for: one walk over every token pair, for every shipped theme and both ink modes, measured here
/// with the reference arithmetic in `PrintReference` and not with the package's own contrast function.
@Suite("Print: every token pair, every theme, both ink modes")
struct PrintContrastTests {
    @Test("every pair of every theme meets its required ratio in colour and in grayscale")
    func everyPairEveryTheme() throws {
        var walked = 0
        for theme in Theme.all {
            let tokens = try PrintTokens.make(for: theme)
            for mode in PrintInkMode.allCases {
                let pairs = tokens.pairs(in: mode)
                #expect(pairs.count >= 24, "\(theme.id) \(mode): only \(pairs.count) pairs")
                for pair in pairs {
                    walked += 1
                    let fg = PrintReference.opaque(pair.foreground)
                    let bg = PrintReference.opaque(pair.background)
                    switch pair.kind {
                    case .totalInk:
                        let ink = PrintReference.totalInk(fg)
                        #expect(ink <= pair.required, "\(theme.id) \(mode) \(pair.name): total ink \(ink) over \(pair.required)")
                    default:
                        let ratio = PrintReference.contrast(fg, bg)
                        #expect(ratio >= pair.required,
                                "\(theme.id) \(mode) \(pair.name): \(fg) on \(bg) is \(ratio), needs \(pair.required)")
                    }
                }
            }
        }
        #expect(walked > 16 * 2 * 24)
    }

    @Test("the required ratios are the proposal's: 7 body, 4.5 secondary and over a fill, 3 for a rule or a mark")
    func requiredRatios() throws {
        let pairs = try PrintTokens.make(for: .swiss).pairs
        func required(_ name: String) -> Double? { pairs.first { $0.name == name }?.required }
        #expect(required("text on paper") == 7)
        #expect(required("secondaryText on paper") == 4.5)
        #expect(required("text on fill") == 4.5)
        #expect(required("secondaryText on fill") == 4.5)
        #expect(required("rule on paper") == 3)
        #expect(required("series 1 on paper") == 3)
        #expect(required("emphasis on paper") == 4.5)
        #expect(required("onScrim on scrim") == 4.5)
        #expect(pairs.contains { $0.kind == .grayscaleSeparation })
        #expect(pairs.contains { $0.kind == .totalInk && $0.required == 2.4 })
        // Names are unique, so a failing pair is identified by its name alone.
        #expect(Set(pairs.map(\.name)).count == pairs.count)
    }

    @Test("black on white is 21:1, and the reference agrees with the package")
    func reference() {
        #expect(near(PrintReference.contrast("#000000", "#FFFFFF"), 21, 1e-9))
        #expect(near(PrintReference.contrast("#777777", "#FFFFFF"), 4.478, 0.002))
        // The package's measure and the reference agree to better than a thousandth over a spread of colours.
        for hex in ["#000000", "#336699", "#FF8D28", "#A16A00", "#767676", "#E8E8E8", "#FFFFFF"] {
            let ours = try? #require(RGB(hex: hex)).contrastRatio(with: RGB(rgb: 0xFFFFFF))
            #expect(near(ours ?? -1, PrintReference.contrast(hex, "#FFFFFF"), 1e-3), "\(hex)")
        }
    }

    @Test("grayscale mode is the Rec. 709 luminance of each colour ink: grey, with the same luminance")
    func grayscale() throws {
        for theme in Theme.all {
            let tokens = try PrintTokens.make(for: theme)
            let colour = tokens.inks(for: .colour)
            let gray = tokens.inks(for: .grayscale)
            #expect(colour == tokens.inks)
            for (c, g) in [(colour.text, gray.text), (colour.secondaryText, gray.secondaryText), (colour.rule, gray.rule),
                           (colour.fill, gray.fill), (colour.emphasis, gray.emphasis)] {
                let rgb = g.rgb
                #expect(rgb.red == rgb.green && rgb.green == rgb.blue, "\(theme.id): \(g.hex) is not grey")
                let want = PrintReference.luminance(PrintReference.opaque(c))
                let got = PrintReference.luminance(PrintReference.opaque(g))
                // One byte step of grey is at most 0.0035 in luminance near mid grey; rounding is half of it.
                #expect(abs(want - got) < 0.002, "\(theme.id): \(c.hex) -> \(g.hex), \(want) vs \(got)")
            }
            #expect(gray.series.count == colour.series.count)
        }
    }

    @Test("adjacent series stay separable in grayscale: at least 1.5:1 between neighbours, in every theme")
    func seriesSeparation() throws {
        for theme in Theme.all {
            let tokens = try PrintTokens.make(for: theme)
            let series = tokens.inks(for: .grayscale).series
            #expect(series.count >= 2, "\(theme.id)")
            for index in series.indices.dropLast() {
                let ratio = PrintReference.contrast(PrintReference.opaque(series[index]),
                                                    PrintReference.opaque(series[index + 1]))
                #expect(ratio >= 1.5, "\(theme.id) series \(index + 1) and \(index + 2): \(ratio)")
            }
        }
    }

    @Test("the validator reports no findings for any shipped theme, and names a failing pair when one is forced")
    func validator() throws {
        for theme in Theme.all {
            #expect(PrintTokenValidator.check(try PrintTokens.make(for: theme)).isEmpty, "\(theme.id)")
        }
        var tokens = try PrintTokens.make(for: .swiss)
        tokens.inks.text = ColorValue(RGB(rgb: 0x999999))
        let findings = PrintTokenValidator.check(tokens)
        let names = findings.map(\.name)
        #expect(names.contains("text on paper"), "\(names)")
        #expect(findings.allSatisfy { $0.measured < $0.required || $0.kind == .totalInk })
        // Both modes are checked: the finding says which.
        #expect(Set(findings.filter { $0.name == "text on paper" }.map(\.mode)) == [.colour, .grayscale])
    }

    @Test("total ink: fills stay under 240% by the naive formula, and a saturated fill is caught")
    func totalInk() throws {
        #expect(near(PrintInks.totalInk(of: ColorValue(RGB(rgb: 0x000000))), 1, 1e-12))
        #expect(near(PrintInks.totalInk(of: ColorValue(RGB(rgb: 0xFFFFFF))), 0, 1e-12))
        #expect(near(PrintInks.totalInk(of: ColorValue(RGB(rgb: 0x0000FF))), 2, 1e-12), "pure blue is C 1, M 1")
        #expect(near(PrintInks.totalInk(of: ColorValue(RGB(rgb: 0x123456))), PrintReference.totalInk("#123456"), 1e-9))
        var tokens = try PrintTokens.make(for: .swiss)
        tokens.inks.fill = ColorValue(RGB(rgb: 0x0000A0))
        #expect(PrintTokenValidator.check(tokens).contains { $0.kind == .totalInk })
    }
}
