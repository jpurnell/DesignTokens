import Foundation
import Testing
@testable import DesignTokens

@Suite("The backing behind a chart annotation")
struct AnnotationBackingTests {

    @Test("Every built-in theme lets three quarters of the background through to the annotation's backing")
    func builtIns() {
        for theme in [Theme.swiss, .house, .ft, .economist, .princeton] {
            #expect(theme.structure.marks.annotationBackingOpacity.isEqual(to: 0.75), "\(theme.id)")
        }
    }

    private func marks(_ change: (inout [String: Any]) -> Void) throws -> Data {
        var object = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(Theme.swiss.structure.marks))
            as? [String: Any])
        change(&object)
        return try JSONSerialization.data(withJSONObject: object)
    }

    @Test("It is written to JSON, and JSON from before it was added takes the default")
    func decoding() throws {
        let written = try marks { #expect(($0["annotationBackingOpacity"] as? Double)?.isEqual(to: 0.75) == true) }
        #expect(try JSONDecoder().decode(MarkSpec.self, from: written).annotationBackingOpacity.isEqual(to: 0.75))
        let older = try marks { $0["annotationBackingOpacity"] = nil }
        #expect(try JSONDecoder().decode(MarkSpec.self, from: older).annotationBackingOpacity
            .isEqual(to: MarkSpec.defaultAnnotationBackingOpacity))
    }

    @Test("A theme can choose its own")
    func chosen() {
        let spec = MarkSpec(lineWidth: 2, pointSize: 24, bandOpacity: 0.1, selectedLineWidth: 3, barFill: .flat,
                            barWidthRatio: 0.7, barCornerRadius: 0, lineEnd: .dot, annotationBackingOpacity: 0.5)
        #expect(spec.annotationBackingOpacity.isEqual(to: 0.5))
    }
}
