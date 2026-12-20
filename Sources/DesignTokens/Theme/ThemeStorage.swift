/// The thirteen values of a ``Theme``, together. A plain value: its `Hashable` is the compiler's, in declaration order, so a
/// theme hashes and compares exactly as it did when it held these fields itself.
struct ThemeFields: Sendable, Hashable {
    var id: String
    var name: String
    var structure: Structure
    var palette: ThemePalette
    var appearances: AppearanceSupport
    var conformance: Conformance
    var surfaces: SurfaceSet?
    var windowControls: WindowControls?
    var scrollBar: ScrollBarMetrics?
    var menus: MenuMetrics?
    var dock: DockMetrics?
    var icons: IconSet?
    var fidelityLedger: [FidelityEntry]?
}

/// What a ``Theme`` points at: one immutable copy of its values.
///
/// A final class of a single `let` is `Sendable` without an unchecked conformance, and because nothing mutates it, two themes
/// may share it freely. A change to a theme makes a new one.
final class ThemeStorage: Sendable {
    let fields: ThemeFields
    init(_ fields: ThemeFields) { self.fields = fields }
}
