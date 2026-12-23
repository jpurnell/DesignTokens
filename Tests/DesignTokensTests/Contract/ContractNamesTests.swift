import Foundation
import Testing
import DesignTokens

/// The names a consumer writes against: CSS custom properties, `dt-` classes, JSON key paths and theme ids.
///
/// The compiler cannot see these, so a rename here breaks a stylesheet or a decoder without a build error. Each set the
/// emitters produce is compared with a checked-in list under `Contract/Golden/`:
///
/// - a name in the list that is no longer emitted fails ("removed": a major bump);
/// - a name emitted that is not in the list also fails ("added": a deliberate, reviewed edit and a minor bump), so an
///   addition is never an accident.
///
/// There is no exemption list: everything public is Stable. Values are deliberately not compared; a design system exists
/// to change them. This file imports `DesignTokens` without `@testable`, so it sees only what a package consumer sees.
///
/// To regenerate the lists after a reviewed change: `DT_UPDATE_GOLDEN=1 swift test --filter ContractNamesTests`.
@Suite("Contract: emitted names")
struct ContractNamesTests {
    // MARK: Extraction

    /// Custom properties *declared* (`--name:`), as `<file kind> <name>`.
    ///
    /// A theme file contributes only the names **every** theme declares: those are what a consumer's stylesheet can rely on
    /// whichever theme is active. A property only some skins declare (a window frame, a title-bar stripe) is part of that
    /// skin's look and is not listed. `tokens.css` and `components.css` contribute every name they declare.
    static func customProperties(_ files: [GeneratedFile]) -> Set<String> {
        var names: Set<String> = []
        var shared: Set<String>?
        for file in files where file.path.hasSuffix(".css") && isWebFile(file.path) {
            let declared = Set(matches(of: /(--[A-Za-z0-9-]+)\s*:/, in: file.contents))
            switch kindOf(file.path) {
            case "theme": shared = shared.map { $0.intersection(declared) } ?? declared
            case let kind: names.formUnion(declared.map { "\(kind) \($0)" })
            }
        }
        names.formUnion((shared ?? []).map { "theme \($0)" })
        return names
    }

    /// `dt-` class selectors in `components.css`.
    static func componentClasses(_ files: [GeneratedFile]) -> Set<String> {
        guard let components = files.first(where: { $0.path == "components.css" }) else { return [] }
        return Set(matches(of: /\.(dt-[A-Za-z0-9_-]+)/, in: components.contents))
    }

    /// The files `Generator` writes, with each theme's id replaced by `<id>`: `themes/<id>.css`, `themes/<id>.gtk.css`. A kind of
    /// file is what a consumer's build script names, so a kind that disappears, or a new one, is a contract change. A file that
    /// only some themes have (the icons of one skin, the Tumblr block of Swiss) is listed once.
    static func generatedFileKinds(_ files: [GeneratedFile]) -> Set<String> {
        let ids = Theme.all.map(\.id)
        return Set(files.map { file in
            for id in ids where file.path.hasPrefix("themes/\(id).") { return "themes/<id>." + file.path.dropFirst("themes/\(id).".count) }
            return file.path
        })
    }

    /// How many levels of a JSON key path are contract. The top of the model (`palette.accent`, `structure.type`,
    /// `surfaces.recipes`) is what a decoder is written against; the per-control recipe tree below it is skin data, which a
    /// minor release may change.
    static let jsonDepth = 2

    /// JSON key paths with values removed and array positions collapsed to `[]`, as `<file kind> a.b[].c`, down to ``jsonDepth`` levels.
    static func jsonKeyPaths(_ files: [GeneratedFile]) throws -> Set<String> {
        var paths: Set<String> = []
        for file in files where file.path.hasSuffix(".json") {
            let kind = kindOf(file.path)
            // A work list, not recursion: every element is visited once, and the list empties because each pop pushes only children.
            var pending: [(node: Any, prefix: String)] = [(try JSONSerialization.jsonObject(with: Data(file.contents.utf8)), "")]
            while let (node, prefix) = pending.popLast() {
                if let dict = node as? [String: Any] {
                    for (key, value) in dict {
                        let path = prefix.isEmpty ? key : "\(prefix).\(key)"
                        guard path.split(separator: ".").count <= Self.jsonDepth else { continue }
                        paths.insert("\(kind) \(path)")
                        pending.append((value, path))
                    }
                } else if let array = node as? [Any] {
                    for element in array { pending.append((element, prefix + "[]")) }
                }
            }
        }
        return paths
    }

    private static func isWebFile(_ path: String) -> Bool {
        path == "tokens.css" || path == "components.css" || (path.hasPrefix("themes/") && path.hasSuffix(".css")
            && !path.hasSuffix(".tumblr.css") && !path.contains(".gtk") && !path.contains(".netnewswire/"))
    }

    private static func kindOf(_ path: String) -> String {
        if path == "tokens.css" || path == "tokens.json" { return "tokens" }
        if path == "components.css" { return "components" }
        return "theme"
    }

    private static func matches(of regex: Regex<(Substring, Substring)>, in text: String) -> [String] {
        text.matches(of: regex).map { String($0.output.1) }
    }

    // MARK: Comparison

    /// How the emitted names differ from a checked-in list.
    struct Drift {
        /// In the list, no longer emitted: a major bump.
        var removed: [String]
        /// Emitted, not in the list: a reviewed edit and a minor bump.
        var added: [String]
        /// How many names the list holds, so an empty list cannot pass for a clean one.
        var listed: Int

        /// What to do about a removal.
        func removedNote(_ name: String) -> String {
            "removed from \(name) (a removal is a major bump): \(removed.prefix(20))"
        }
        /// What to do about an addition.
        func addedNote(_ name: String) -> String {
            "new in \(name): add to Contract/Golden/\(name) in a reviewed edit (a minor bump): \(added.prefix(20))"
        }
    }

    /// Compares `actual` with `Golden/<name>`; with `DT_UPDATE_GOLDEN=1` it rewrites the list first, so the run reports no drift.
    private func drift(_ actual: Set<String>, golden name: String) throws -> Drift {
        let url = ContractGolden.url(name)
        if ContractGolden.updating { try ContractGolden.write(actual, to: url) }
        let expected = try ContractGolden.read(url)
        return Drift(removed: expected.subtracting(actual).sorted(),
                     added: actual.subtracting(expected).sorted(),
                     listed: expected.count)
    }

    // MARK: Tests

    @Test("every CSS custom property a consumer's stylesheet reads is still declared, and no new one appears unreviewed")
    func customPropertyNames() throws {
        let result = try drift(Self.customProperties(try Generator.files()), golden: "custom-properties.txt")
        #expect(result.removed.isEmpty, "\(result.removedNote("custom-properties.txt"))")
        #expect(result.added.isEmpty, "\(result.addedNote("custom-properties.txt"))")
        #expect(result.listed >= 50, "custom-properties.txt lists \(result.listed) names: generate it with DT_UPDATE_GOLDEN=1")
    }

    @Test("every dt- class in components.css is still there, and no new one appears unreviewed")
    func componentClassNames() throws {
        let result = try drift(Self.componentClasses(try Generator.files()), golden: "dt-classes.txt")
        #expect(result.removed.isEmpty, "\(result.removedNote("dt-classes.txt"))")
        #expect(result.added.isEmpty, "\(result.addedNote("dt-classes.txt"))")
        #expect(result.listed >= 20, "dt-classes.txt lists \(result.listed) names: generate it with DT_UPDATE_GOLDEN=1")
    }

    @Test("every JSON key path is still emitted, and no new one appears unreviewed")
    func jsonKeys() throws {
        let result = try drift(try Self.jsonKeyPaths(try Generator.files()), golden: "json-keys.txt")
        #expect(result.removed.isEmpty, "\(result.removedNote("json-keys.txt"))")
        #expect(result.added.isEmpty, "\(result.addedNote("json-keys.txt"))")
        #expect(result.listed >= 20, "json-keys.txt lists \(result.listed) names: generate it with DT_UPDATE_GOLDEN=1")
    }

    @Test("every kind of file the generator writes is still written, and no new kind appears unreviewed")
    func generatedFiles() throws {
        let result = try drift(Self.generatedFileKinds(try Generator.files()), golden: "file-kinds.txt")
        #expect(result.removed.isEmpty, "\(result.removedNote("file-kinds.txt"))")
        #expect(result.added.isEmpty, "\(result.addedNote("file-kinds.txt"))")
        #expect(result.listed >= 15, "file-kinds.txt lists \(result.listed) names: generate it with DT_UPDATE_GOLDEN=1")
    }

    @Test("the registered theme ids are the contract: none removed, none added unreviewed")
    func themeIDs() throws {
        let result = try drift(Set(Theme.all.map(\.id)), golden: "theme-ids.txt")
        #expect(result.removed.isEmpty, "\(result.removedNote("theme-ids.txt"))")
        #expect(result.added.isEmpty, "\(result.addedNote("theme-ids.txt"))")
        #expect(result.listed >= 16, "theme-ids.txt lists \(result.listed) names: generate it with DT_UPDATE_GOLDEN=1")
    }

    @Test("the extraction itself finds what it should, so an empty list cannot pass for a clean one")
    func extractionFindsThings() throws {
        let files = try Generator.files()
        #expect(Self.customProperties(files).contains("tokens --accent"))
        #expect(Self.customProperties(files).count > 50)
        #expect(Self.componentClasses(files).contains("dt-chip"))
        #expect(try Self.jsonKeyPaths(files).contains { $0.hasPrefix("theme ") })
    }
}

/// Reading and (on request) rewriting the checked-in lists. They sit beside this file and are found by `#filePath`, so the
/// test target needs no resources.
enum ContractGolden {
    static var updating: Bool { ProcessInfo.processInfo.environment["DT_UPDATE_GOLDEN"] == "1" }

    static func url(_ name: String, file: StaticString = #filePath) -> URL {
        URL(fileURLWithPath: "\(file)").deletingLastPathComponent().appendingPathComponent("Golden").appendingPathComponent(name)
    }

    static func read(_ url: URL) throws -> Set<String> {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let text = try String(contentsOf: url, encoding: .utf8)
        return Set(text.split(whereSeparator: \.isNewline).map(String.init).filter { !$0.isEmpty && !$0.hasPrefix("#") })
    }

    static func write(_ names: Set<String>, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try (names.sorted().joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
    }
}
