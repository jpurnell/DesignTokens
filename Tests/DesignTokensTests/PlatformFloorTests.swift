import Foundation
import Testing

/// A dependency is built at its own floor, not its consumer's. With none declared, an older toolchain builds the core
/// at macOS 10.13, where `JSONEncoder.OutputFormatting.withoutEscapingSlashes` does not exist (0.16.0 to 0.25.0).
/// Newer toolchains raise the floor to 12 and hide this, so the manifest itself is what is checked.
@Suite("Platform floors")
struct PlatformFloorTests {
    @Test("The manifest declares the lowest versions the core compiles for", arguments: [
        ".macOS(.v10_15)", ".iOS(.v13)", ".tvOS(.v13)", ".watchOS(.v6)",
    ])
    func declared(floor: String) throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let manifest = try String(contentsOf: root.appendingPathComponent("Package.swift"), encoding: .utf8)
        let line = try #require(manifest.split(whereSeparator: \.isNewline).first {
            $0.trimmingCharacters(in: .whitespaces).hasPrefix("platforms: [")
                && $0.hasPrefix("    platforms")
        }, "no package-level platforms: entry")
        #expect(line.contains(floor))
    }
}
