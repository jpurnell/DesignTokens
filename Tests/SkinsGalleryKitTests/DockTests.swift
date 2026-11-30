#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import SwiftUI
import Testing
@testable import DesignTokens
@testable import SkinsGalleryKit

@MainActor
@Suite("Dock: icons and magnification drawn from a theme's metrics")
struct DockTests {
    private func render<V: View>(_ view: V, scale: CGFloat = 1) throws -> NSBitmapImageRep {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        return NSBitmapImageRep(cgImage: try #require(renderer.cgImage, "no image"))
    }

    @Test("every icon of Water and OPENSTEP draws: something opaque in the middle, and not a flat fill")
    func iconsDraw() throws {
        for theme in [Theme.water, Theme.openstep] {
            let icons = try #require(theme.icons?.icons, "\(theme.name) has no icons")
            for icon in icons {
                let rep = try render(IconView(icon: icon, side: 56))
                #expect(rep.pixelsWide == 56 && rep.pixelsHigh == 56, "\(theme.name) \(icon.name) is 56 by 56")
                var opaque = 0
                for y in stride(from: 14, to: 43, by: 2) {
                    for x in stride(from: 14, to: 43, by: 2) where try #require(rep.colorAt(x: x, y: y)).alphaComponent > 0.5 { opaque += 1 }
                }
                #expect(opaque > 20, "\(theme.name) \(icon.name) has a body in the middle (\(opaque) of 225 samples opaque)")
                var distinct = Set<String>()
                for y in stride(from: 4, to: 52, by: 6) {
                    for x in stride(from: 4, to: 52, by: 6) {
                        let c = try #require(rep.colorAt(x: x, y: y))
                        distinct.insert("\(Int(c.redComponent * 15)).\(Int(c.greenComponent * 15)).\(Int(c.blueComponent * 15)).\(Int(c.alphaComponent * 3))")
                    }
                }
                #expect(distinct.count > 3, "\(theme.name) \(icon.name) is drawn, not a flat fill")
            }
        }
    }

    // MARK: geometry (closed forms from the model: padding tile/6, gap tile/12, scale = magnification)

    @Test("a hovered tile grows by the theme's magnification; a tile at rest, or in a dock that does not magnify, stays 1")
    func scale() {
        #expect(abs(DockGeometry.scale(hovered: true, magnification: 1.5) - 1.5) < 1e-12)
        #expect(abs(DockGeometry.scale(hovered: false, magnification: 1.5) - 1) < 1e-12)
        #expect(abs(DockGeometry.scale(hovered: true, magnification: nil) - 1) < 1e-12)
        #expect(abs(DockGeometry.scale(hovered: true, magnification: 1) - 1) < 1e-12)
        #expect(abs(DockGeometry.scale(hovered: true, magnification: 0.5) - 1) < 1e-12)
        #expect(abs(DockGeometry.scale(hovered: true, magnification: .nan) - 1) < 1e-12)
        #expect(abs(DockGeometry.scale(hovered: true, magnification: .infinity) - 1) < 1e-12)
    }

    @Test("Water's shelf for six 48 pt tiles is 6*48 + 5*4 + 2*8 = 324 wide and 48 + 2*8 = 64 tall, with 24 pt of headroom for a tile grown by half")
    func shelfSize() {
        let metrics = DockMetrics(tileSize: 48, magnification: 1.5)
        let g = DockGeometry(metrics: metrics, tiles: 6)
        #expect(abs(g.padding - 8) < 1e-12 && abs(g.gap - 4) < 1e-12)
        #expect(abs(g.shelf.width - 324) < 1e-9 && abs(g.shelf.height - 64) < 1e-9)
        #expect(abs(g.headroom - 24) < 1e-12)
        #expect(abs(g.total.width - 324) < 1e-9 && abs(g.total.height - 88) < 1e-9)
    }

    @Test("a dock that does not magnify has no headroom, and an empty dock is just its padding")
    func noHeadroom() {
        let g = DockGeometry(metrics: DockMetrics(tileSize: 64), tiles: 0)
        #expect(abs(g.headroom) < 1e-12)
        #expect(abs(g.shelf.width - 128.0 / 6) < 1e-9 && abs(g.shelf.height - (64 + 128.0 / 6)) < 1e-9)
    }

    // MARK: drawing

    @Test("over a Water dock the shelf is its #7582A3 slab, and a hovered tile rises above the shelf where an unhovered one does not")
    func hoverRises() throws {
        let rest = try render(DockView(theme: .water))
        let held = try render(DockView(theme: .water, hovered: 2))
        let g = DockGeometry(metrics: try #require(Theme.water.dock), tiles: try #require(Theme.water.icons).icons.count)
        #expect(rest.pixelsWide == Int(g.total.width) && rest.pixelsHigh == Int(g.total.height))
        let shelfPixel = try #require(rest.colorAt(x: 2, y: Int(g.total.height) - 4))
        #expect(abs(shelfPixel.redComponent * 255 - 0x75) < 3 && abs(shelfPixel.blueComponent * 255 - 0xA3) < 3, "the shelf slab")
        func opaqueAboveShelf(_ rep: NSBitmapImageRep) throws -> Int {
            var count = 0
            for y in 0..<Int(g.headroom) { for x in 0..<rep.pixelsWide where try #require(rep.colorAt(x: x, y: y)).alphaComponent > 0.5 { count += 1 } }
            return count
        }
        #expect(try opaqueAboveShelf(rest) == 0, "nothing above the shelf at rest")
        #expect(try opaqueAboveShelf(held) > 100, "the hovered tile reaches above the shelf")
    }
}
#endif
