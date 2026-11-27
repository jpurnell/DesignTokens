import Testing
#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif
@testable import DesignTokens

@Suite("Skin provenance: what each skin was built from, shown under it in the gallery")
struct SkinProvenanceTests {
    private static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private func measurements() throws -> String {
        try String(contentsOf: Self.root.appendingPathComponent("project/docs/technical/SkinMeasurements.md"), encoding: .utf8)
    }

    @Test("every skin has provenance, and no other theme does")
    func coverage() {
        for theme in Theme.all {
            let items = SkinProvenance.items(for: theme.id)
            #expect((theme.surfaces != nil) == (items != nil), "\(theme.id)")
        }
    }

    @Test("every claim is anchored to a phrase that is in SkinMeasurements.md, so the page cannot say what the document does not")
    func anchorsExist() throws {
        let document = try measurements()
        for theme in Theme.all where theme.surfaces != nil {
            for item in try #require(SkinProvenance.items(for: theme.id), "\(theme.id)") {
                #expect(document.contains(item.anchor), "\(theme.id): the anchor \"\(item.anchor)\" is not in SkinMeasurements.md")
            }
        }
    }

    @Test("every skin says what it was built from, what was measured, and what was only chosen, assumed or left unmeasured")
    func honestEveryTime() throws {
        for theme in Theme.all where theme.surfaces != nil {
            let kinds = Set(try #require(SkinProvenance.items(for: theme.id), "\(theme.id)").map(\.kind))
            #expect(kinds.contains(.reference), "\(theme.id): what it was built from")
            #expect(kinds.contains(.measured), "\(theme.id): what was measured")
            #expect(kinds.contains(.notMeasured) || kinds.contains(.chosen) || kinds.contains(.assumed), "\(theme.id): what was not")
            #expect(kinds.contains(.generalKnowledge), "\(theme.id): the typeface is general knowledge and says so")
        }
    }

    @Test("the gallery prints each skin's provenance in its scene, before the matrix, with the kind on each line and the text escaped")
    func shownInTheGallery() throws {
        for theme in Theme.all where theme.surfaces != nil {
            let scene = try #require(try GalleryScenes.skinScene(for: theme), "\(theme.id)")
            let provenance = try #require(scene.firstRange(of: "class=\"provenance\"", in: scene.startIndex..<scene.endIndex), "\(theme.id)")
            let matrix = try #require(scene.firstRange(of: "<table class=\"matrix\"", in: scene.startIndex..<scene.endIndex), "\(theme.id)")
            #expect(provenance.lowerBound < matrix.lowerBound, "\(theme.id)")
            for item in try #require(SkinProvenance.items(for: theme.id), "\(theme.id)") {
                #expect(scene.contains("data-kind=\"\(item.kind.rawValue)\""), "\(theme.id) \(item.kind.rawValue)")
                let escaped = item.text.replacingAll("&", with: "&amp;").replacingAll("<", with: "&lt;").replacingAll(">", with: "&gt;")
                #expect(scene.contains(escaped), "\(theme.id): \(item.text)")
            }
        }
    }

    @Test("the facts that matter most are on the page: OPENSTEP is 4.2 standing in for 4.0, and Platinum is Mac OS 8.0 re-baselined to a live system")
    func keyFacts() throws {
        let openstep = try #require(SkinProvenance.items(for: "openstep")).map(\.text).joined(separator: " ")
        #expect(openstep.contains("4.2") && openstep.contains("4.0"))
        let platinum = try #require(SkinProvenance.items(for: "platinum")).map(\.text).joined(separator: " ")
        #expect(platinum.contains("Mac OS 8.0") && platinum.contains("live"))
        let system7 = try #require(SkinProvenance.items(for: "system7")).map(\.text).joined(separator: " ")
        #expect(system7.contains("1-bit"))
    }
}
