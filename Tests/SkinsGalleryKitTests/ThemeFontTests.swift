#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import SwiftUI
import Testing
@testable import DesignTokens
@testable import SkinsGalleryKit
import DesignTokensSwiftUI

@MainActor
@Suite("ThemeFont: a theme's named face first, the honest fallback after")
struct ThemeFontTests {
    private let chain = FontFamilyRef.named("Lucida Grande", fallback: .named("Lucida Sans Unicode", fallback: .sans))

    @Test("the first face of the chain that is installed is the one used")
    func firstInstalled() {
        #expect(ThemeFont.resolve(chain, installed: { _ in true }) == .face("Lucida Grande"))
        #expect(ThemeFont.resolve(chain, installed: { $0 == "Lucida Sans Unicode" }) == .face("Lucida Sans Unicode"))
        #expect(ThemeFont.resolve(chain, installed: { _ in false }) == .system)
    }

    @Test("the system families are the platform's, with no lookup")
    func systemFamilies() {
        #expect(ThemeFont.resolve(.sans, installed: { _ in true }) == .system)
        #expect(ThemeFont.resolve(.mono, installed: { _ in true }) == .monospaced)
        #expect(ThemeFont.resolve(.serifNewYork, installed: { _ in true }) == .serif)
        #expect(ThemeFont.resolve(.serifGaramond, installed: { _ in true }) == .serif)
    }

    @Test("the theme's own chain is what Water names: Lucida Grande, then Lucida Sans Unicode, then the system sans")
    func waterChain() {
        #expect(Theme.water.structure.type.label.family == chain)
    }

    /// The width of the dark ink in a rendered view, in pixels.
    private func inkWidth<V: View>(_ view: V) throws -> Int {
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let rep = NSBitmapImageRep(cgImage: try #require(renderer.cgImage))
        var low = rep.pixelsWide, high = -1
        for x in 0..<rep.pixelsWide {
            for y in 0..<rep.pixelsHigh where try #require(rep.colorAt(x: x, y: y)).redComponent < 0.6 { low = min(low, x); high = max(high, x) }
        }
        return high - low + 1
    }

    @Test("a Water button's title is set in Lucida Grande: its ink is as wide as the same words in Lucida Grande, not as wide as in the system font")
    func titleFace() throws {
        try #require(ThemeFont.isInstalled("Lucida Grande"), "Lucida Grande is not installed on this machine")
        let words = "Illinois Mimosa"
        let frame = CGSize(width: 140, height: 28)
        let plain = SurfaceRecipe(layers: [.fill(ColourReference(source: "surface"))], edges: nil, radius: .uniform(0), backdropBlur: nil,
                                  ink: ColourReference(source: "ink"), scale: .free)
        func reference(_ font: Font) -> some View {
            Text(words).font(font).foregroundStyle(Color.black).frame(width: frame.width, height: frame.height).background(Color.white)
        }
        let lucida = try inkWidth(reference(.custom("Lucida Grande", size: 12)))
        let system = try inkWidth(reference(.system(size: 12)))
        try #require(abs(lucida - system) >= 4, "the faces must differ for this test to tell them apart (\(lucida) and \(system) px)")
        let drawn = try inkWidth(RecipeSurface(recipe: plain, theme: .water, dark: false, size: frame, backdrop: nil, label: words))
        #expect(abs(drawn - lucida) <= 1, "drawn \(drawn) px, Lucida Grande \(lucida), system \(system)")
    }
}
#endif
