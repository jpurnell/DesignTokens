#if canImport(SwiftUI) && os(macOS)
import AppKit
import DesignTokens
import SwiftUI
import Testing
@testable import DesignTokensSwiftUI

/// `StatusBanner` and `OutlinedChip` in a skinned theme draw the skin's recipe; in any other theme they are drawn as before.
@MainActor
@Suite("Status banner and chip in skins")
struct StatusSkinTests {
    private func pixels<V: View>(_ view: V, _ theme: Theme, dark: Bool = false) throws -> [UInt8] {
        let content = view.padding(8).background(Color.white).environment(\.theme, theme).environment(\.colorScheme, dark ? .dark : .light)
        let renderer = ImageRenderer(content: content.chartTheme(theme))
        renderer.scale = 1
        let rep = NSBitmapImageRep(cgImage: try #require(renderer.cgImage, "no image"))
        guard let data = rep.bitmapData else { return [] }
        return Array(UnsafeBufferPointer(start: data, count: rep.bytesPerRow * rep.pixelsHigh))
    }

    @Test("a chip is drawn differently in each skinned theme and in an unskinned one")
    func chipDiffersByTheme() throws {
        _ = try pixels(OutlinedChip("Open", tone: .positive, glyph: "checkmark.circle"), .swiss)  // warm up the first text render
        let themes: [Theme] = [.swiss, .system7, .platinum, .openstep, .water, .liquidGlass]  // index 4 and 5 are the colour skins
        let renders = try themes.map { try pixels(OutlinedChip("Open", tone: .positive, glyph: "checkmark.circle"), $0) }
        // System 7, Platinum and OPENSTEP are all black on white here, so two of them may coincide; each differs from the unskinned Swiss, and the
        // two colour skins differ from every other theme
        for i in renders.indices.dropFirst() { #expect(renders[0] != renders[i], Comment(rawValue: "swiss vs \(themes[i].id)")) }
        for i in [4, 5] { for j in renders.indices where j != i { #expect(renders[i] != renders[j], Comment(rawValue: "\(themes[i].id) vs \(themes[j].id)")) } }
    }

    @Test("a banner is drawn differently in each skinned theme and in an unskinned one")
    func bannerDiffersByTheme() throws {
        _ = try pixels(StatusBanner(.positive, text: "Healthy"), .swiss)
        let themes: [Theme] = [.swiss, .system7, .platinum, .openstep, .water, .liquidGlass]  // index 4 and 5 are the colour skins
        let renders = try themes.map { try pixels(StatusBanner(.negative, text: "Failing"), $0) }
        // System 7, Platinum and OPENSTEP are all black on white here, so two of them may coincide; each differs from the unskinned Swiss, and the
        // two colour skins differ from every other theme
        for i in renders.indices.dropFirst() { #expect(renders[0] != renders[i], Comment(rawValue: "swiss vs \(themes[i].id)")) }
        for i in [4, 5] { for j in renders.indices where j != i { #expect(renders[i] != renders[j], Comment(rawValue: "\(themes[i].id) vs \(themes[j].id)")) } }
    }

    @Test("an unskinned theme's classic banner is the solid status fill, and a skinned one is not")
    func unskinnedBannerIsTheStatusFill() throws {
        func pixel<V: View>(_ view: V) throws -> (Int, Int, Int) {
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            let rep = NSBitmapImageRep(cgImage: try #require(renderer.cgImage, "no image"))
            let colour = try #require(rep.colorAt(x: 14, y: rep.pixelsHigh / 2)?.usingColorSpace(.sRGB), "no pixel")
            return (Int((colour.redComponent * 255).rounded()), Int((colour.greenComponent * 255).rounded()), Int((colour.blueComponent * 255).rounded()))
        }
        func banner(_ theme: Theme) -> some View { StatusBanner(.caution, text: "Slow", treatment: .classic).frame(width: 200).padding(8).chartTheme(theme) }
        // the same colour drawn flat goes through the same colour pipeline, so the comparison does not depend on it
        let fill = StatusBannerStyle.resolve(.caution, style: ChartStyle(theme: .swiss, appearance: .light)).fill.rgb
        let swatch = try pixel(Color(.sRGB, red: Double(fill.red) / 255, green: Double(fill.green) / 255, blue: Double(fill.blue) / 255).frame(width: 216, height: 60))
        let swiss = try pixel(banner(.swiss))
        #expect(abs(swiss.0 - swatch.0) <= 2 && abs(swiss.1 - swatch.1) <= 2 && abs(swiss.2 - swatch.2) <= 2, "Swiss draws the caution fill \(swatch), got \(swiss)")
        let system7 = try pixel(banner(.system7))
        #expect(system7.0 > 240 && system7.1 > 240 && system7.2 > 240, "System 7's banner is its white panel, not the status fill")
    }
}
#endif
