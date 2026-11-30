#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import SwiftUI
import Testing
@testable import DesignTokens
@testable import SkinsGalleryKit

/// "Ours" is the model's glass drawn in SwiftUI. The expected numbers are derived from the recipe's arithmetic (a tint of alpha a over a
/// backdrop value b gives a*t + (1-a)*b), with b made uniform so the blur and lift cannot change it.
@MainActor
@Suite("SkinsGalleryKit: the model's glass drawn in SwiftUI")
struct OursGlassTests {
    private func render(_ backdrop: GlassBackdropKind, dark: Bool) throws -> NSBitmapImageRep {
        let view = GlassScene(side: .ours, backdrop: backdrop)
            .environment(\.colorScheme, dark ? .dark : .light)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        let image = try #require(renderer.cgImage, "no image")
        return NSBitmapImageRep(cgImage: image)
    }

    /// The pixel as the bitmap stores it (no colour-space conversion: Generic RGB to sRGB would shift mid greys).
    private func grey(_ rep: NSBitmapImageRep, x: Int, y: Int) throws -> Double {
        let colour = try #require(rep.colorAt(x: x, y: y), "no pixel")
        return Double(colour.redComponent) * 255
    }

    @Test("over a flat grey 128, light regular glass reads 0.52*226 + 0.48*128 = 179 inside the panel")
    func panelOverGrey() throws {
        let rep = try render(.grey(128), dark: false)
        let r = GlassScene.panelRect
        let value = try grey(rep, x: Int(r.midX), y: Int(r.minY + 12))
        // the saturation lift leaves a grey a grey; the rim's highlight is a pixel high
        #expect(abs(value - (0.52 * 226 + 0.48 * 128)) <= 3, "got \(value) at \(r) size \(rep.pixelsWide)x\(rep.pixelsHigh)")
    }

    @Test("outside the panel the backdrop is untouched")
    func outside() throws {
        let rep = try render(.grey(128), dark: false)
        #expect(try abs(grey(rep, x: 12, y: 12) - 128) <= 1)
    }

    @Test("over the striped backdrop the panel is blurred: it varies far less than the backdrop beside it")
    func blurs() throws {
        let rep = try render(.detail, dark: false)
        let r = GlassScene.panelRect
        func spread(_ xs: ClosedRange<Int>, _ y: Int) throws -> Double {
            let values = try xs.map { try grey(rep, x: $0, y: y) }
            return (values.max() ?? 0) - (values.min() ?? 0)
        }
        let inside = try spread(Int(r.minX) + 40...Int(r.minX) + 80, Int(r.minY) + 14)
        let outside = try spread(12...52, 12)
        #expect(outside > 40, "the detail backdrop must vary: \(outside)")
        #expect(inside < outside / 2, "inside \(inside) outside \(outside)")
    }

    @Test("dark glass over the same grey is darker than light glass")
    func dark() throws {
        let r = GlassScene.panelRect
        let light = try grey(render(.grey(128), dark: false), x: Int(r.midX), y: Int(r.minY + 12))
        let dark = try grey(render(.grey(128), dark: true), x: Int(r.midX), y: Int(r.minY + 12))
        #expect(dark < light - 20)
    }

    @Test("every registered theme's inspector builds")
    func inspectors() throws {
        for theme in Theme.all {
            let renderer = ImageRenderer(content: ThemeInspector(theme: theme).frame(width: 600, height: 600))
            renderer.scale = 1
            let image = try #require(renderer.cgImage, Comment(rawValue: theme.id))
            #expect(image.width == 600 && image.height == 600, Comment(rawValue: theme.id))
        }
    }
}
#endif
