#if canImport(SwiftUI) && canImport(AppKit)
import DesignTokens
import DesignTokensSwiftUI
import SwiftUI

@available(macOS 14.0, *)
public extension RecipeBackdrop {
    /// A backdrop that draws one of the gallery's own ``GlassBackdropKind``s.
    @MainActor init(kind: GlassBackdropKind, stage: CGSize, origin: CGPoint) {
        self.init(content: AnyView(BackdropView(kind)), stage: stage, origin: origin)
    }
}
#endif
