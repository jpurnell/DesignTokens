#if canImport(SwiftUI)
import DesignTokens
import SwiftUI

/// A recipe drawn to fill whatever box it is the background of: the size is read from the layout, so a control sizes itself by its content
/// and the ornament follows. A recipe with a pulse pulses unless Reduce Motion is on.
@available(macOS 14.0, iOS 17.0, visionOS 1.0, tvOS 17.0, watchOS 10.0, *)
struct RecipeBackground: View {
    let recipe: SurfaceRecipe
    let theme: Theme
    let dark: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            if reduceMotion || recipe.pulse == nil {
                RecipeSurface(recipe: recipe, theme: theme, dark: dark, size: geometry.size)
            } else {
                PulsingSurface(recipe: recipe, theme: theme, dark: dark, size: geometry.size)
            }
        }
        .accessibilityHidden(true)
    }
}
#endif
