#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// Copies of a stylesheet's state rules with a class in place of each state pseudo-class, for the gallery.
///
/// A real `:active` cannot be on two buttons at once, so the gallery holds a control in a state with a class instead. The class and
/// the pseudo-class have the same specificity, so a copy wins exactly where the real state would when its file is linked after the
/// original. Used by ``ThemeCSSEmitter/emitForcingStates(_:)`` for a skin's own rules and ``ComponentsCSSEmitter/emitForcingStates()``
/// for the shared components.
enum ForcedStates {
    /// The pseudo-class each forced class stands for.
    static let pairs: [(pseudo: String, forced: String)] = [
        (":hover", ".dt-force-hover"), (":active", ".dt-force-active"),
        (":focus-visible", ".dt-force-focus"), (":disabled", ".dt-force-disabled"),
    ]

    /// The forced copies of every rule in `css`, as text: one rule per element, only the selectors that named a state, the body
    /// unchanged. Top-level rules are copied; of the `@media` blocks only those whose condition is in `flatten` are entered, and
    /// their rules are copied without the wrapper (a forced class needs no `(hover: hover)`). Any other block is skipped.
    static func copies(of css: String, flattening flatten: Set<String> = []) -> [String] {
        var out: [String] = []
        scan(Array(css.unicodeScalars)[...], flatten: flatten, into: &out)
        return out
    }

    private static func scan(_ text: ArraySlice<Unicode.Scalar>, flatten: Set<String>, into out: inout [String]) {
        var index = text.startIndex
        while index < text.endIndex {
            // a comment
            if text[index] == "/", index + 1 < text.endIndex, text[index + 1] == "*" {
                index += 2
                while index + 1 < text.endIndex, !(text[index] == "*" && text[index + 1] == "/") { index += 1 }
                index = min(index + 2, text.endIndex)
                continue
            }
            // the prelude up to the block's opening brace
            var prelude = String.UnicodeScalarView()
            while index < text.endIndex, text[index] != "{" {
                if text[index] == "/", index + 1 < text.endIndex, text[index + 1] == "*" {
                    index += 2
                    while index + 1 < text.endIndex, !(text[index] == "*" && text[index + 1] == "/") { index += 1 }
                    index = min(index + 2, text.endIndex)
                    continue
                }
                prelude.append(text[index])
                index += 1
            }
            guard index < text.endIndex else { return }
            let start = index + 1
            var depth = 1
            index += 1
            while index < text.endIndex, depth > 0 {
                if text[index] == "{" { depth += 1 } else if text[index] == "}" { depth -= 1 }
                index += 1
            }
            let body = text[start..<(index - 1)]
            let head = String(prelude).trimmedWhitespace()
            if head.hasPrefix("@") {
                guard head.hasPrefix("@media") else { continue }
                let condition = String(head.dropFirst("@media".count)).trimmedWhitespace()
                if flatten.contains(condition) { scan(body, flatten: flatten, into: &out) }
                continue
            }
            let selectors = splitSelectors(head).compactMap { forcing($0) }
            guard !selectors.isEmpty else { continue }
            let bodyText = String(String.UnicodeScalarView(body)).trimmedNewlines()
            out.append(selectors.joined(separator: ",\n") + " {\n" + bodyText + "\n}")
        }
    }

    /// The selectors of a rule, split at top-level commas and trimmed.
    private static func splitSelectors(_ head: String) -> [String] {
        var selectors: [String] = []
        var current = ""
        var depth = 0
        for character in head {
            switch character {
            case "(", "[": depth += 1; current.append(character)
            case ")", "]": depth -= 1; current.append(character)
            case "," where depth == 0:
                selectors.append(current.trimmedWhitespace()); current = ""
            default: current.append(character)
            }
        }
        selectors.append(current.trimmedWhitespace())
        return selectors.filter { !$0.isEmpty }
    }

    /// The selector with its state pseudo-classes swapped for classes, or `nil` when it names none. `:not(:disabled)`, which a hover
    /// rule uses to leave a disabled control alone, is kept as written.
    private static func forcing(_ selector: String) -> String? {
        let kept = "\u{1}"
        var text = selector.replacingAll(":not(:disabled)", with: kept)
        var changed = false
        for pair in pairs where text.contains(pair.pseudo) {
            text = text.replacingAll(pair.pseudo, with: pair.forced)
            changed = true
        }
        return changed ? text.replacingAll(kept, with: ":not(:disabled)") : nil
    }
}

private extension String {
    /// The text without leading line breaks and without trailing line breaks and spaces (the indentation of the first line is kept).
    func trimmedNewlines() -> String {
        var scalars = Substring(self)
        while let first = scalars.first, first.isNewline { scalars = scalars.dropFirst() }
        while let last = scalars.last, last.isNewline || last == " " || last == "\t" { scalars = scalars.dropLast() }
        return String(scalars)
    }
}
