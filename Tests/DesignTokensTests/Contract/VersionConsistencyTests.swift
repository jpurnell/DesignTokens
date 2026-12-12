import Foundation
import Testing
@testable import DesignTokens

/// The package version is written into every generated file's header, so a release that moves the CHANGELOG and not the
/// constant ships files that name the wrong version. This fails at that moment, and is the one place the version is pinned
/// (other tests read `DesignTokens.version`).
@Suite("Contract: version")
struct VersionConsistencyTests {
    /// The first released version a changelog names: the first `## [x.y.z]` heading that is not `Unreleased`.
    static func firstReleasedVersion(in changelog: String) -> String? {
        for line in changelog.split(whereSeparator: \.isNewline) {
            guard let match = line.firstMatch(of: /^## \[(\d+\.\d+\.\d+)\]/) else { continue }
            return String(match.output.1)
        }
        return nil
    }

    @Test("the first released heading is found, and Unreleased is skipped")
    func parserFindsTheHeading() {
        #expect(Self.firstReleasedVersion(in: "# Changelog\n\n## [Unreleased]\n\n## [1.0.0] - 2026-12-14\n\n## [0.29.2] - 2026-12-08\n") == "1.0.0")
        #expect(Self.firstReleasedVersion(in: "## [Unreleased]\n") == nil)
        #expect(Self.firstReleasedVersion(in: "## [0.9.1]\n## [0.10.0]\n") == "0.9.1")
    }

    @Test("DesignTokens.version is a three-part version")
    func versionShape() {
        let parts = DesignTokens.version.split(separator: ".").map { Int($0) }
        #expect(parts.count == 3, "\(DesignTokens.version)")
        #expect(parts.allSatisfy { $0 ?? -1 >= 0 }, "\(DesignTokens.version)")
    }

    @Test("DesignTokens.version equals the newest released heading in CHANGELOG.md")
    func versionMatchesChangelog() throws {
        var root = URL(fileURLWithPath: "\(#filePath)")
        for _ in 0..<4 { root.deleteLastPathComponent() }
        let changelog = try String(contentsOf: root.appendingPathComponent("CHANGELOG.md"), encoding: .utf8)
        let released = try #require(Self.firstReleasedVersion(in: changelog), "CHANGELOG.md has no released heading")
        #expect(DesignTokens.version == released, "the constant says \(DesignTokens.version), the changelog says \(released)")
    }
}
