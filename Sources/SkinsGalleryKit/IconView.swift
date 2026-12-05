#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import DesignTokens
import DesignTokensSwiftUI
import SwiftUI

/// One of a theme's icons, drawn from its SVG at a given side. An icon whose markup the system cannot read draws as an empty square.
@available(macOS 14.0, *)
public struct IconView: View {
    let icon: Icon
    let side: CGFloat

    /// Creates the view.
    public init(icon: Icon, side: CGFloat) {
        self.icon = icon
        self.side = side
    }

    /// The icon as a standalone SVG document.
    static func document(_ icon: Icon) -> String {
        "<svg xmlns=\"http://www.w3.org/2000/svg\" viewBox=\"\(icon.viewBox)\">\(icon.body)</svg>"
    }

    /// The view's content.
    public var body: some View {
        Group {
            if let image = NSImage(data: Data(Self.document(icon).utf8)) {
                Image(nsImage: image).resizable().interpolation(.high)
            } else {
                Color.clear
            }
        }
        .frame(width: side, height: side)
    }
}
#endif
