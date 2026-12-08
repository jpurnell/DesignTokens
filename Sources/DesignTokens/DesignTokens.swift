/// The design system's values, held once as typed Swift.
///
/// `DesignTokens` defines the colour roles, the chart palette (validated for adjacency and colour-vision separation), rule weights, grid and radii
/// that every surface of the portfolio shares, and emits them as CSS and JSON for the surfaces that
/// cannot import Swift. Apple platforms keep deferring to the system's own colours; the values here
/// are a labelled snapshot for the places the system cannot reach (web, SVG, slides, spreadsheets).
///
/// The package is Foundation-only (`FoundationEssentials` where that module exists): a guard against SwiftUI imports in
/// the core rather than a commitment to a Linux GUI. It is built and tested on macOS, and by hand on Linux. It holds data, not
/// `Color` values: a resolver on each surface maps the data to that surface's native type.
public enum DesignTokens {}

public extension DesignTokens {
    /// The package version, written into every generated file's header. It moves with the CHANGELOG.
    static let version = "0.29.2"
}
