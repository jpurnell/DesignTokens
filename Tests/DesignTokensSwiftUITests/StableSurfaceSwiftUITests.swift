#if canImport(SwiftUI) && os(macOS)
import DesignTokens
import DesignTokensSwiftUI
import SwiftUI
import Testing

/// What a package consumer writes against `DesignTokensSwiftUI`, imported without `@testable`: the status banner and chip,
/// the themed button style and the environment's theme. Compiling this file is the check; the assertions only make sure the
/// calls were real. A removed initialiser (as the 0.28.0 and 0.29.0 additions once did to `StatusBanner.init(_:text:)`) fails
/// the build here before it reaches a consumer.
@Suite("Contract: the SwiftUI surface consumers call")
@MainActor
struct StableSurfaceSwiftUITests {
    @Test("StatusBanner and OutlinedChip build with the shortest call, and with every defaulted argument spelled out")
    func statusViewsAreCallable() {
        _ = AnyView(StatusBanner(.positive, text: "All checks passed"))
        _ = AnyView(StatusBanner(.warning, text: "Needs attention", treatment: .ruled))
        _ = AnyView(OutlinedChip("Ready"))
        _ = AnyView(OutlinedChip("Ready", tone: .neutral, glyph: nil, shape: .container, treatment: .ruled))
        #expect(StatusKind.allCases.isEmpty == false)
    }

    @Test("the themed button style is reachable by its three spellings")
    func buttonStyleIsCallable() {
        _ = AnyView(Button("Done") {}.buttonStyle(.themed))
        _ = AnyView(Button("Done") {}.buttonStyle(.themed(isDefault: true)))
        _ = AnyView(Button("Done") {}.buttonStyle(.themed(theme: .swiss, dark: false)))
        #expect(Theme.all.contains(.swiss))
    }
}
#endif
