import Testing
#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
#if os(macOS) || os(Linux)
@testable import DesignTokens

/// Drives `scripts/gallery-shot.sh` with a stand-in browser that writes a chosen byte string where Chrome would write a PNG, so the
/// comparison logic is tested without Chrome. Chrome itself is run by hand (`scripts/gallery-shot.sh`), as the proposal says.
@Suite("scripts/gallery-shot.sh: baseline, compare, accept")
struct GalleryShotScriptTests {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private struct Workspace {
        let directory: URL
        var out: URL { directory.appendingPathComponent("out") }
        var fake: URL { directory.appendingPathComponent("fake-chrome.sh") }

        init() throws {
            directory = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("gallery-shot-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            // writes $FAKE_CONTENT where the real browser would write its --screenshot=PATH
            let script = """
            #!/usr/bin/env bash
            for argument in "$@"; do
              case "$argument" in --screenshot=*) printf '%s' "$FAKE_CONTENT" > "${argument#--screenshot=}" ;; esac
            done
            """
            try script.write(to: fake, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fake.path)
        }
    }

    /// Runs the script through the repository's bounded `ProcessRunner`, with the settings given to it as environment variables set by
    /// `env`, and returns its exit code and its output (standard error merged into standard output).
    private func run(_ workspace: Workspace, content: String, arguments: [String] = [], chrome: String? = nil) throws -> (code: Int32, output: String) {
        let script = Self.root.appendingPathComponent("scripts/gallery-shot.sh").path
        let settings = [
            "CHROME=\(chrome ?? workspace.fake.path)",
            "GALLERY_SHOT_OUT=\(workspace.out.path)",
            "GALLERY_SHOT_THEMES=swiss platinum legacy-dark",
            "FAKE_CONTENT=\(content)",
        ]
        let result = try #require(
            ProcessRunner.run("/usr/bin/env", arguments: settings + ["bash", "-c", "exec bash \"$0\" \"$@\" 2>&1", script] + arguments, timeout: 120),
            "the script did not finish in time")
        return (result.exitCode, String(decoding: result.stdout, as: UTF8.self))
    }

    private func baselineFiles(_ workspace: Workspace) throws -> [String] {
        let directory = workspace.out.appendingPathComponent("baseline")
        return try FileManager.default.contentsOfDirectory(atPath: directory.path).sorted()
    }

    @Test("the script exists, is executable and fails on any error")
    func scriptExists() throws {
        let path = Self.root.appendingPathComponent("scripts/gallery-shot.sh").path
        #expect(FileManager.default.isExecutableFile(atPath: path))
        #expect(try String(contentsOfFile: path, encoding: .utf8).contains("set -euo pipefail"))
    }

    @Test("a first run takes the baseline: one image per theme and appearance the theme has, nothing for an appearance it lacks")
    func firstRun() throws {
        let workspace = try Workspace()
        let result = try run(workspace, content: "one")
        #expect(result.code == 0, "\(result.output)")
        // swiss has both appearances, platinum is light only, legacy-dark is dark only
        #expect(try baselineFiles(workspace) == ["legacy-dark-dark-1x.png", "platinum-light-1x.png", "swiss-dark-1x.png", "swiss-light-1x.png"])
        #expect(result.output.contains("baseline"))
    }

    @Test("a second run that draws the same pictures reports them the same and exits 0")
    func unchanged() throws {
        let workspace = try Workspace()
        _ = try run(workspace, content: "one")
        let second = try run(workspace, content: "one")
        #expect(second.code == 0, "\(second.output)")
        #expect(second.output.contains("same"))
        #expect(!second.output.contains("changed"))
    }

    @Test("a run that draws something different names every changed picture, exits 1 and leaves the baseline alone")
    func changed() throws {
        let workspace = try Workspace()
        _ = try run(workspace, content: "one")
        let second = try run(workspace, content: "two")
        #expect(second.code == 1, "\(second.output)")
        for name in ["swiss-light-1x", "swiss-dark-1x", "platinum-light-1x", "legacy-dark-dark-1x"] {
            #expect(second.output.contains("changed  \(name)"), "\(name): \(second.output)")
        }
        let kept = try String(contentsOf: workspace.out.appendingPathComponent("baseline/swiss-light-1x.png"), encoding: .utf8)
        #expect(kept == "one", "an unaccepted change does not replace the baseline")
    }

    @Test("--accept takes the new pictures as the baseline, so the next run is the same")
    func accept() throws {
        let workspace = try Workspace()
        _ = try run(workspace, content: "one")
        let accepted = try run(workspace, content: "two", arguments: ["--accept"])
        #expect(accepted.code == 0, "\(accepted.output)")
        #expect(try String(contentsOf: workspace.out.appendingPathComponent("baseline/swiss-light-1x.png"), encoding: .utf8) == "two")
        #expect(try run(workspace, content: "two").code == 0)
    }

    @Test("a missing browser is a clear refusal with exit 2, not a run of empty pictures")
    func noBrowser() throws {
        let workspace = try Workspace()
        let result = try run(workspace, content: "one", chrome: "/nonexistent/chrome")
        #expect(result.code == 2, "\(result.output)")
        #expect(result.output.contains("CHROME"))
    }

    @Test("a scale argument is part of each picture's name")
    func scaleInName() throws {
        let workspace = try Workspace()
        let result = try run(workspace, content: "one", arguments: ["--scale", "2"])
        #expect(result.code == 0, "\(result.output)")
        #expect(try baselineFiles(workspace).allSatisfy { $0.hasSuffix("-2x.png") })
    }
}
#endif
