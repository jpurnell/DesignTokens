import Foundation
import Testing
@testable import DesignTokens

/// A theme's CSS is scoped to `[data-theme-name="<id>"]` by default. A site that cannot put an attribute on its own `<html>` (Ignite exposes
/// none) asks for another scope, such as `:root`, and gets the same declarations under it.
@Suite("Theme CSS scope")
struct ThemeCSSScopeTests {
    private let attribute = "[data-theme-name=\"princeton2000\"]"

    @Test("with no scope the output is what it always was, scoped to the theme's attribute")
    func defaultScope() throws {
        let css = try ThemeCSSEmitter.emit(.princeton2000)
        #expect(css.contains("\n\(attribute) {\n  color-scheme: light;"))
        #expect(try ThemeCSSEmitter.emit(.princeton2000, scope: nil) == css)
    }

    @Test("a :root scope writes the same stylesheet with :root where the attribute was, including the dark and contrast blocks")
    func rootScope() throws {
        let attributed = try ThemeCSSEmitter.emit(.princeton2000)
        let root = try ThemeCSSEmitter.emit(.princeton2000, scope: ":root")
        #expect(root == attributed.replacingOccurrences(of: attribute, with: ":root"))
        #expect(root.contains("\n:root {\n  color-scheme: light;"))
        #expect(!root.contains("data-theme-name"))
        #expect(root.contains("@media (prefers-color-scheme: dark) {\n  :root"), "the OS dark block is scoped too")
    }

    @Test("the scope reaches a theme's surface rules, not only its custom properties")
    func scopeReachesSurfaceRules() throws {
        let attributed = try ThemeCSSEmitter.emit(.water)
        let root = try ThemeCSSEmitter.emit(.water, scope: ":root")
        #expect(attributed.contains("[data-theme-name=\"water\"] "), "Water has surface rules under the attribute")
        #expect(root == attributed.replacingOccurrences(of: "[data-theme-name=\"water\"]", with: ":root"))
    }

    @Test("a scope that is empty or could break out of the rule is refused")
    func badScopes() {
        for scope in ["", "  ", "a { b", "a}", "a, b", "/* x */", "a\nb", "a;b"] {
            #expect(throws: ThemeEmitError.invalidScope(scope), Comment(rawValue: "scope \(scope.debugDescription)")) {
                _ = try ThemeCSSEmitter.emit(.princeton2000, scope: scope)
            }
        }
    }

    @Test("the command line takes --scope with --theme and writes the scoped file")
    func commandLineScope() throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("scope-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let written = try Generator.run(arguments: ["emit", "--theme", "princeton2000", "--format", "css", "--scope", ":root", directory.path])
        #expect(written == ["themes/princeton2000.css"])
        let css = try String(contentsOf: directory.appendingPathComponent("themes/princeton2000.css"), encoding: .utf8)
        #expect(css == (try ThemeCSSEmitter.emit(.princeton2000, scope: ":root")))
    }

    @Test("--scope needs a value, and needs --theme: it would otherwise rewrite every theme's file")
    func commandLineRefusals() {
        #expect(throws: GeneratorError.missingValue("--scope")) { _ = try Generator.run(arguments: ["emit", "--theme", "ft", "--scope"]) }
        #expect(throws: GeneratorError.scopeNeedsTheme) { _ = try Generator.run(arguments: ["emit", "--scope", ":root", "somewhere"]) }
    }
}
