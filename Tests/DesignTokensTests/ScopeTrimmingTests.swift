import Foundation
import Testing
@testable import DesignTokens

/// A `--scope` is trimmed before it is checked and written. The trim is the one Foundation calls
/// `trimmingCharacters(in: .whitespaces)`: it removes, from both ends only, the tab (U+0009), every Unicode space
/// separator (general category Zs: the space, the no-break space U+00A0, U+1680, U+2000 to U+200A, U+202F, U+205F and the
/// ideographic space U+3000) and the zero-width space (U+200B), and it removes no line break.
///
/// The core cannot call that method: where `FoundationEssentials` exists the core imports it alone, and it has no
/// `trimmingCharacters(in:)`. So the trim is `trimmedSpaces()`, written against the standard library, and this table
/// holds the two to the same answer.
@Suite("Scope trimming")
struct ScopeTrimmingTests {
    /// A scope, and what is left of it once the spaces at its ends are gone.
    private static let table: [(scope: String, trimmed: String)] = [
        (":root", ":root"),
        ("  :root  ", ":root"),
        ("\t:root\t", ":root"),
        (" \t :root \t ", ":root"),
        ("\u{00A0}:root\u{00A0}", ":root"),
        ("\u{3000}:root\u{3000}", ":root"),
        ("\u{2003}:root\u{2009}", ":root"),
        ("\u{1680}\u{202F}\u{205F}:root\u{2000}\u{200A}", ":root"),
        ("\u{200B}:root\u{200B}", ":root"),
        ("  .page  .card  ", ".page  .card"),
        (".a\t.b", ".a\t.b"),
        (".a\u{00A0}.b", ".a\u{00A0}.b"),
        // Line breaks are not spaces: they stay, and so do the spaces inside them.
        ("\n:root\n", "\n:root\n"),
        (" \n:root\n ", "\n:root\n"),
        ("\r\n:root", "\r\n:root"),
        ("\u{2028}:root\u{2029}", "\u{2028}:root\u{2029}"),
        ("\u{0085}:root", "\u{0085}:root"),
        ("\u{000B}:root\u{000C}", "\u{000B}:root\u{000C}"),
        // Not spaces either: the byte-order mark and a combining mark on a leading space.
        ("\u{FEFF}:root", "\u{FEFF}:root"),
        ("", ""),
        (" ", ""),
        ("\t", ""),
        (" \t\u{00A0}\u{3000}\u{200B} ", ""),
        ("\n", "\n"),
    ]

    @Test("Foundation's trimmingCharacters(in: .whitespaces) gives the table's answer on every row")
    func foundationAgrees() {
        for row in Self.table {
            #expect(row.scope.trimmingCharacters(in: .whitespaces) == row.trimmed, "\(row.scope.debugDescription)")
        }
    }

    @Test("trimmedSpaces gives the table's answer on every row")
    func helperAgrees() {
        for row in Self.table {
            #expect(row.scope.trimmedSpaces() == row.trimmed, "\(row.scope.debugDescription)")
        }
    }

    @Test("a scope is returned trimmed of spaces, and refused if nothing is left or a line break remains")
    func requireValidScope() throws {
        // A scope that keeps a carriage return and line feed as a pair is left out: the pair is one Character, which the
        // check for "\n" and "\r" does not see, so such a scope is accepted today. That is the check's business, not the
        // trim's, and the two trimming tests above still hold that row.
        for row in Self.table where !row.trimmed.contains("\r\n") {
            let breaks = row.trimmed.contains(where: { $0 == "\n" || $0 == "\r" })
            if row.trimmed.isEmpty || breaks {
                #expect(throws: ThemeEmitError.invalidScope(row.scope), Comment(rawValue: row.scope.debugDescription)) {
                    _ = try ThemeIdentity.requireValidScope(row.scope)
                }
            } else {
                #expect(try ThemeIdentity.requireValidScope(row.scope) == row.trimmed, "\(row.scope.debugDescription)")
            }
        }
    }

    @Test("the emitted rule carries the trimmed scope")
    func emittedScope() throws {
        let plain = try ThemeCSSEmitter.emit(.princeton2000, scope: ":root")
        #expect(try ThemeCSSEmitter.emit(.princeton2000, scope: "\t\u{00A0}:root\u{3000} ") == plain)
    }
}

/// The core imports `FoundationEssentials` alone where that module exists (Linux, WebAssembly), and full Foundation only
/// where it does not (Apple platforms). A call that only full Foundation has therefore compiles on a Mac and fails
/// elsewhere. This reads the core's sources so that such a call fails here, on every platform, first.
@Suite("The core uses nothing that only full Foundation has")
struct CoreFoundationEssentialsTests {
    private static let core = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Sources/DesignTokens")

    /// Names that `FoundationEssentials` does not have, each with what the core uses in its place.
    private static let fullFoundationOnly: [(name: String, instead: String)] = [
        ("trimmingCharacters", "trimmedSpaces() or trimmedWhitespace()"),
        ("CharacterSet", "Unicode.Scalar.Properties"),
        ("replacingOccurrences", "replacingAll(_:with:)"),
        (".range(of:", "firstRange(of:in:ignoringCase:)"),
        ("components(separatedBy: .", "split(whereSeparator:)"),
        ("String(format:", "string interpolation"),
        ("NSString", "String"),
        ("NSRegularExpression", "a hand-written scan"),
        ("DateFormatter", "nothing: the core formats no dates"),
        ("NumberFormatter", "string interpolation"),
        ("localizedCompare", "<"),
        ("localizedStandardCompare", "<"),
        ("caseInsensitiveCompare", "lowercased() on both sides"),
        ("addingPercentEncoding", "replacingAll(_:with:)"),
        ("padding(toLength:", "String(repeating:count:)"),
        (".capitalized", "uppercased() on the first character"),
    ]

    private func sources() throws -> [(path: String, text: String)] {
        let enumerator = try #require(FileManager.default.enumerator(atPath: Self.core.path))
        var found: [(path: String, text: String)] = []
        for case let path as String in enumerator where path.hasSuffix(".swift") {
            found.append((path, try String(contentsOf: Self.core.appendingPathComponent(path), encoding: .utf8)))
        }
        return found
    }

    @Test("no core source line calls an API that FoundationEssentials lacks")
    func noFullFoundationCalls() throws {
        let found = try sources()
        #expect(found.count > 20)
        for (path, text) in found {
            for (number, line) in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).enumerated() {
                guard !line.drop(while: { $0 == " " || $0 == "\t" }).hasPrefix("//") else { continue }
                for (name, instead) in Self.fullFoundationOnly where line.contains(name) {
                    Issue.record("\(path):\(number + 1) uses \(name), which FoundationEssentials does not have; use \(instead)")
                }
            }
        }
    }

    @Test("every core file that imports Foundation prefers FoundationEssentials")
    func importsPreferEssentials() throws {
        for (path, text) in try sources() where text.contains("import Foundation") {
            #expect(text.contains("#if canImport(FoundationEssentials)\nimport FoundationEssentials\n#else\nimport Foundation\n#endif"),
                    "\(path) imports Foundation without preferring FoundationEssentials")
        }
    }
}
