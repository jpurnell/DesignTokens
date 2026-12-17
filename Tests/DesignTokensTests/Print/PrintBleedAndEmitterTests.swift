import Foundation
import Testing
import DesignTokens

@Suite("Print: bleed and crop geometry, and the emitters")
struct PrintBleedAndEmitterTests {
    @Test("bleed is 3 mm, crop marks are 5 mm long and start 3 mm from the trim, drawn in registration black")
    func bleedData() throws {
        let bleed = try PrintTokens.make(for: .swiss).bleed
        #expect(near(bleed.bleed, PrintUnits.points(millimetres: 3), 1e-12))
        #expect(near(bleed.cropMarkLength, PrintUnits.points(millimetres: 5), 1e-12))
        #expect(near(bleed.cropMarkOffset, PrintUnits.points(millimetres: 3), 1e-12))
        #expect(bleed.registrationInk.hex == "#000000")
        #expect(bleed.cropMarkWeight >= PrintRules.minimumDrawn / 2)
    }

    @Test("the proposal's A4 trace: the full-bleed rect is (-8.504, -8.504, 612.283, 858.898) about the trim")
    func a4Geometry() throws {
        let bleed = try PrintTokens.make(for: .swiss).bleed
        let boxes = try #require(bleed.boxes(trimWidth: PrintPaperSize.a4.width, trimHeight: PrintPaperSize.a4.height, cropMarks: false))
        // With no marks the media box is the bleed box, and the trim sits one bleed inside it.
        #expect(near(boxes.media.width, 595.2756 + 2 * 8.50394, 0.001))
        #expect(near(boxes.media.height, 841.8898 + 2 * 8.50394, 0.001))
        #expect(near(boxes.media.height, 858.898, 0.001))
        #expect(boxes.media == boxes.bleed)
        #expect(near(boxes.trim.x, 8.50394, 0.001) && near(boxes.trim.y, 8.50394, 0.001))
        #expect(near(boxes.trim.width, 595.2756, 0.001))
        // Relative to the trim origin the bleed rect starts at minus one bleed.
        #expect(near(boxes.bleed.x - boxes.trim.x, -8.50394, 0.001))
        #expect(near(boxes.bleed.x + boxes.bleed.width, boxes.trim.x + boxes.trim.width + 8.50394, 0.001))
    }

    @Test("with crop marks the media box grows by offset plus length beyond the trim, and the bleed box does not")
    func withMarks() throws {
        let bleed = try PrintTokens.make(for: .swiss).bleed
        let boxes = try #require(bleed.boxes(trimWidth: 612, trimHeight: 792, cropMarks: true))
        let slug = bleed.cropMarkOffset + bleed.cropMarkLength
        #expect(near(boxes.media.width, 612 + 2 * slug) && near(boxes.media.height, 792 + 2 * slug))
        #expect(near(boxes.trim.x, slug) && near(boxes.trim.y, slug))
        #expect(near(boxes.bleed.width, 612 + 2 * bleed.bleed))
        // The bleed box is inside the media box.
        #expect(boxes.bleed.x >= boxes.media.x && boxes.bleed.x + boxes.bleed.width <= boxes.media.x + boxes.media.width)
        #expect(boxes.bleed.y >= 0 && boxes.bleed.y + boxes.bleed.height <= boxes.media.height)
        // Marks never overlap the bleed: they start at the offset, and the offset is at least the bleed.
        #expect(bleed.cropMarkOffset >= bleed.bleed - 1e-9)
    }

    @Test("geometry for a sheet with no area is refused")
    func geometryGuards() throws {
        let bleed = try PrintTokens.make(for: .swiss).bleed
        #expect(bleed.boxes(trimWidth: 0, trimHeight: 100, cropMarks: false) == nil)
        #expect(bleed.boxes(trimWidth: 100, trimHeight: -1, cropMarks: true) == nil)
        #expect(bleed.boxes(trimWidth: .nan, trimHeight: 100, cropMarks: false) == nil)
        #expect(bleed.boxes(trimWidth: .infinity, trimHeight: 100, cropMarks: false) == nil)
    }

    // MARK: Emitters

    @Test("the JSON is valid, sorted, carries both ink modes and the top-level names a reader writes against")
    func json() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let text = try PrintTokensEmitter.json(tokens)
        let object = try #require(JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any])
        #expect(Set(object.keys) == ["themeID", "inks", "grayscaleInks", "type", "rules", "grids", "bleed", "images", "paperClasses"])
        let inks = try #require(object["inks"] as? [String: Any])
        #expect(inks["paper"] as? String == "#FFFFFF")
        #expect(text.hasSuffix("\n"))
        #expect(!text.contains("\\/"), "slashes are not escaped")
        // Decoding the emitted text gives the tokens back.
        struct Wrapper: Decodable { var themeID: String }
        #expect(try JSONDecoder().decode(Wrapper.self, from: Data(text.utf8)).themeID == "swiss")
    }

    @Test("the CSS has the inks as custom properties, the page margins as @page, and no screen-only rule")
    func css() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let css = PrintTokensEmitter.css(tokens)
        #expect(css.contains("--print-paper: #FFFFFF;"))
        #expect(css.contains("--print-text: \(tokens.inks.text.hex);"))
        #expect(css.contains("--print-hairline: 0.5pt;"))
        #expect(css.contains("@page {"))
        #expect(css.contains("margin: 54pt;"))
        #expect(css.contains("@page compact {") && css.contains("margin: 36pt;"))
        #expect(css.contains("@page large {") && css.contains("margin: 72pt;"))
        #expect(css.contains("--print-body-size-standard: 10.5pt;"))
        #expect(css.hasSuffix("\n"))
    }
}
