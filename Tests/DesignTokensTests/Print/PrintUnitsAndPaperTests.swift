import Foundation
import Testing
import DesignTokens

@Suite("Print: units, paper classes and the grid in points")
struct PrintUnitsAndPaperTests {
    @Test("1 in is 72 pt and 25.4 mm is 72 pt, both ways")
    func units() {
        #expect(PrintUnits.points(inches: 1) == 72)
        #expect(near(PrintUnits.points(millimetres: 25.4), 72, 1e-9))
        #expect(near(PrintUnits.points(millimetres: 3), 8.503937, 1e-5))
        #expect(near(PrintUnits.millimetres(points: 72), 25.4, 1e-9))
        #expect(near(PrintUnits.inches(points: 108), 1.5, 1e-12))
        #expect(PrintUnits.points(millimetres: 0) == 0)
    }

    @Test("the shipped papers are the ISO 216 and US sizes in points")
    func papers() {
        #expect(near(PrintPaperSize.a4.width, 595.2756, 0.001))
        #expect(near(PrintPaperSize.a4.height, 841.8898, 0.001))
        #expect(near(PrintPaperSize.a5.width, 419.5276, 0.001))
        #expect(near(PrintPaperSize.a3.height, 1190.5512, 0.001))
        #expect(PrintPaperSize.letter.width == 612 && PrintPaperSize.letter.height == 792)
        #expect(PrintPaperSize.legal.height == 1008)
        #expect(PrintPaperSize.tabloid.width == 792 && PrintPaperSize.tabloid.height == 1224)
        // ISO A series: height / width is the square root of two, to the rounding of the sheet to whole millimetres.
        for paper in [PrintPaperSize.a3, .a4, .a5] {
            #expect(near(paper.height / paper.width, 2.0.squareRoot(), 0.006), "\(paper.name)")
        }
    }

    @Test("three paper classes, decided by the short edge: A5 compact; Letter, A4, Legal standard; A3, Tabloid large")
    func classes() {
        #expect(PaperClassName.allCases == [.compact, .standard, .large])
        #expect(PrintPaperSize.a5.paperClass == .compact)
        #expect(PrintPaperSize.a4.paperClass == .standard)
        #expect(PrintPaperSize.letter.paperClass == .standard)
        #expect(PrintPaperSize.legal.paperClass == .standard)
        #expect(PrintPaperSize.a3.paperClass == .large)
        #expect(PrintPaperSize.tabloid.paperClass == .large)
        // The edges of the buckets.
        #expect(PaperClassName.forShortEdge(503.99) == .compact)
        #expect(PaperClassName.forShortEdge(504) == .standard)
        #expect(PaperClassName.forShortEdge(719.99) == .standard)
        #expect(PaperClassName.forShortEdge(720) == .large)
        // Nothing to classify.
        #expect(PaperClassName.forShortEdge(0) == nil)
        #expect(PaperClassName.forShortEdge(-5) == nil)
        #expect(PaperClassName.forShortEdge(.nan) == nil)
        #expect(PaperClassName.forShortEdge(.infinity) == nil)
    }

    @Test("a column span in points, per paper class, against the independent formula")
    func spans() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        // Half the content width is (content - gutter) / 2 on any grid with an even column count.
        // A4 standard: 12 columns, 54 pt margins, 16 pt gutter.
        let a4 = tokens.grid(for: .a4)
        #expect(a4.columns == 12 && a4.gutter == 16 && a4.margins.leading == 54)
        let a4Content = PrintPaperSize.a4.width - 108
        #expect(near(a4.contentWidth(on: PrintPaperSize.a4.width), a4Content))
        #expect(near(a4.columnWidth(on: PrintPaperSize.a4.width), (a4Content - 11 * 16) / 12))
        #expect(near(try #require(a4.span(6, on: PrintPaperSize.a4.width)), (a4Content - 16) / 2))
        #expect(near(try #require(a4.span(4, on: PrintPaperSize.a4.width)), (a4Content - 2 * 16) / 3))
        #expect(near(try #require(a4.span(12, on: PrintPaperSize.a4.width)), a4Content))
        // The proposal's worked figure: six of twelve on A4 is 235.65 pt, 3.273 in.
        #expect(near(try #require(a4.span(6, on: PrintPaperSize.a4.width)), 235.6378, 0.01))

        // A5 compact: 6 columns, 36 pt margins.
        let a5 = tokens.grid(for: .a5)
        #expect(a5.columns == 6 && a5.margins.leading == 36)
        let a5Content = PrintPaperSize.a5.width - 72
        #expect(near(try #require(a5.span(3, on: PrintPaperSize.a5.width)), (a5Content - 16) / 2))
        #expect(near(try #require(a5.span(2, on: PrintPaperSize.a5.width)), (a5Content - 2 * 16) / 3))

        // Tabloid large: 12 columns, 72 pt margins; half is exactly 316 pt.
        let tabloid = tokens.grid(for: .tabloid)
        #expect(tabloid.margins.leading == 72)
        #expect(near(try #require(tabloid.span(6, on: 792)), 316))
        #expect(near(try #require(tabloid.span(12, on: 792)), 648))
    }

    @Test("column positions: column 1 starts at the margin and the last column ends at the right margin")
    func columnPositions() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        let grid = tokens.grid(for: .letter)
        #expect(near(try #require(grid.columnX(1, on: 612)), 54))
        let last = try #require(grid.columnX(12, on: 612))
        #expect(near(last + grid.columnWidth(on: 612), 612 - 54))
        #expect(grid.columnX(0, on: 612) == nil)
        #expect(grid.columnX(13, on: 612) == nil)
    }

    @Test("a span outside the grid, or on a page with no content width, has no width")
    func spansInvalid() throws {
        let grid = try PrintTokens.make(for: .swiss).grid(for: .a4)
        #expect(grid.span(0, on: 595) == nil)
        #expect(grid.span(13, on: 595) == nil)
        #expect(grid.span(-1, on: 595) == nil)
        #expect(grid.span(6, on: 100) == nil, "margins alone are 108 pt")
        #expect(grid.span(6, on: .nan) == nil)
        #expect(grid.columnWidth(on: 100) == 0)
    }

    @Test("the baseline unit is the body leading, rounded to half a point, per class")
    func baseline() throws {
        let tokens = try PrintTokens.make(for: .swiss)
        for name in PaperClassName.allCases {
            let leading = tokens.type.style(.body, for: name).leading
            #expect(tokens.grids[name].baseline == leading, "\(name)")
            #expect((leading * 2).rounded() == leading * 2, "leading is a multiple of 0.5 pt: \(leading)")
        }
    }
}
