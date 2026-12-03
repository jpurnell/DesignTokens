/// What each skin was built from, for the gallery to print under the skin.
///
/// A skin is a claim about an operating system, and the page should say how well the claim is grounded: what was read from a capture
/// or a running system, what was chosen, assumed or left unmeasured, and what is only general knowledge (the typefaces). The figures live
/// in `project/docs/technical/SkinMeasurements.md`; this is the short form of them. **Each item carries an `anchor`, a phrase that must
/// appear in that document**, and a test checks it, so the page cannot keep saying something the document no longer does. When a
/// measurement is made, update the document first, then the item.
enum SkinProvenance {
    /// How a claim is grounded.
    enum Kind: String, Sendable, Hashable {
        /// What the skin was built from.
        case reference
        /// Read from a capture or a running system.
        case measured
        /// Inferred from something that was measured.
        case assumed
        /// Picked by us; nothing was measured.
        case chosen
        /// Remembered, not read from anything (the typefaces).
        case generalKnowledge
        /// Known not to be measured.
        case notMeasured
    }

    /// One statement about a skin.
    struct Item: Sendable, Hashable {
        /// How it is grounded.
        let kind: Kind
        /// What is claimed.
        let text: String
        /// A phrase from `SkinMeasurements.md` that backs it.
        let anchor: String
    }

    /// The statements for a skin, or `nil` for a theme that is not a skin.
    static func items(for id: String) -> [Item]? {
        switch id {
        case "system7": system7
        case "platinum": platinum
        case "openstep": openstep
        case "water": water
        case "liquid-glass": liquidGlass
        default: nil
        }
    }

    /// The label the gallery prints for a kind.
    static func label(_ kind: Kind) -> String {
        switch kind {
        case .reference: "Built from"
        case .measured: "Measured"
        case .assumed: "Assumed"
        case .chosen: "Chosen, not measured"
        case .generalKnowledge: "General knowledge"
        case .notMeasured: "Not measured"
        }
    }

    private static let system7: [Item] = [
        Item(kind: .reference, text: "System 7.0 in 1-bit: GUIdebook screenshots, then pixels read from System 7.0 running in Infinite Mac. That session was 8-bit colour, so a colour System 7 would be its own theme.",
             anchor: "This machine runs 8-bit colour, not 1-bit."),
        Item(kind: .measured, text: "A 78 by 20 button with a 1 px black outline, no bevel, corners stepping in 2 px (radius 3); the default button's 3 px ring outside a 1 px white gap; the 2 by 2 checkerboard desktop; a pressed button solid black inside its outline with a white label.",
             anchor: "**Default button (Open):**"),
        Item(kind: .measured, text: "The menu bar: 19 white rows and a black one. A disabled label is #808080 with the outline kept black.",
             anchor: "System 7.0: 19 white rows and a black one"),
        Item(kind: .chosen, text: "Focus rings (two pixels outside the control, black), the disabled field and default button, and the inactive window.",
             anchor: "Chosen, not measured: focus rings"),
        Item(kind: .generalKnowledge, text: "Chicago for the system face, Geneva for lists, Monaco for fixed-pitch text.",
             anchor: "Chicago for the system face"),
        Item(kind: .notMeasured, text: "Scroll bars and the title bar of a 1-bit window, so the gallery shows this skin's menu bar and no windows.",
             anchor: "the title bar of a 1-bit window"),
    ]

    private static let platinum: [Item] = [
        Item(kind: .reference, text: "Mac OS 8.0: GUIdebook screenshots first, then re-baselined to values read from a live Mac OS 8.0 in Infinite Mac, because the screenshots were a 256-colour palette's nearest greys.",
             anchor: "Platinum was re-baselined to these live values"),
        Item(kind: .measured, text: "The button at rest and pressed, the title bar rows, the inactive window and its title bar, the window frame, the scroll bar parts at rest and pressed, the lavender thumb and grip, and an open File menu with its highlighted row and title, all read live.",
             anchor: "Pressed scroll bar parts, Platinum"),
        Item(kind: .assumed, text: "Platinum's vertical scroll bar is its horizontal bar turned about its diagonal.",
             anchor: "Assumed: Platinum's vertical bar is the horizontal one"),
        Item(kind: .chosen, text: "Focus rings (two pixels outside, in the accent), and the disabled field and default button.",
             anchor: "Chosen, not measured: focus rings"),
        Item(kind: .generalKnowledge, text: "Charcoal for the system face in 8.x, Geneva for lists, Monaco for fixed-pitch text.",
             anchor: "Charcoal for the system face in 8.x"),
        Item(kind: .notMeasured, text: "Not re-measured live: the inactive scroll bar's greys, the disabled button (tone-mapped by the same grey ramp), the chart colour ramp and the text colours.",
             anchor: "Not re-measured live"),
    ]

    private static let openstep: [Item] = [
        Item(kind: .reference, text: "OPENSTEP 4.2 standing in for NeXTSTEP 4.0 (the owner decided 4.2 is fine; 4.0 was not captured and has not been compared). From GUIdebook screenshots only: there is no live oracle for this skin.",
             anchor: "OPENSTEP 4.2 (standing in for NeXTSTEP 4.0)"),
        Item(kind: .measured, text: "A 72 by 27 button with a 1 px light edge and a 2 px dark one; the title bar and its miniaturize button; the desktop #555577; the vertical scroll bar; the menus (93 px wide, white on the left, the raised bevel's dark edge on the right); the 64 by 64 dock tile and its label strip; a disabled control keeping its bevel with #555555 text.",
             anchor: "A dock tile is"),
        Item(kind: .assumed, text: "OPENSTEP's horizontal scroll bar is its vertical bar turned about its diagonal.",
             anchor: "OPENSTEP's horizontal bar the vertical one turned"),
        Item(kind: .chosen, text: "The pressed states (a still frame cannot show them), focus rings (two pixels outside, black) and the inactive window. The text field is drawn at the control height, 27 px, where the capture's field is 21.",
             anchor: "so the field's height is **not** yet authentic"),
        Item(kind: .generalKnowledge, text: "Helvetica for the interface face; Ohlfs, then Courier, for fixed-pitch text.",
             anchor: "Font **(general knowledge)**: Helvetica."),
        Item(kind: .notMeasured, text: "The dock's icons: they are original drawings in the dock's look, not traced from NeXT's.",
             anchor: "Icons are not measured"),
    ]

    private static let water: [Item] = [
        Item(kind: .reference, text: "Mac OS X 10.0 (GUIdebook screenshots, 2026-11-17) for the pinstripe and the title bar's line, and a live Mac OS X 10.3 in Infinite Mac for the lights and the states. The emulator ignores a driven pointer, so the 10.3 readings were taken by keyboard.",
             anchor: "Read from a running Mac OS X 10.3 on infinitemac.org"),
        Item(kind: .measured, text: "The pinstripe's four rows, the window's outline and the title bar's foot line, the three lights' five-stop fills and their rims, and an inactive window's lights as one grey disc.",
             anchor: "Traffic lights: close fill runs"),
        Item(kind: .chosen, text: "The window's drop shadow, the desktop colour (Apple's wallpaper is not reproduced), square window corners (10.0 rounds the top two), the lights' hover glyphs, and the chart status colours, the two chart series and the ramps.",
             anchor: "Slice 2 choices"),
        Item(kind: .generalKnowledge, text: "Lucida Grande for the interface face, then Lucida Sans Unicode and the system sans; nothing is bundled.",
             anchor: "Font **(general knowledge)**: Lucida Grande."),
        Item(kind: .measured, text: "The push button at rest, held, disabled and focused (two grey bands with a step at 55% of the height, a #6D6D6D outline, the held blue, the #849CB5 glow), the text field's outline and inner lines, and the list selection blue.",
             anchor: "**Push button (Browse, 10.3).**"),
        Item(kind: .measured, text: "The default button: its blue gel at the darkest and palest frames of the pulse, the hard step at 45%, the navy top line, the blue sides, the grey foot, and a pulse of one cycle per second.",
             anchor: "**Default button and its pulse (10.3, 2026-12-02).**"),
        Item(kind: .chosen, text: "The stop positions between the readings, the disabled field, the one side row read for the default button's outline, and the soft shadow under its foot, which is not drawn.",
             anchor: "Slice 3 choices"),
        Item(kind: .measured, text: "The menu bar's gradient and foot line, and the sidebar's selection blue that a lit title or row borrows.",
             anchor: "**Menu bar (10.3).**"),
        Item(kind: .measured, text: "The open menu: its four-row blue-grey pinstripe, the single line along its top with no outline on the other sides, square corners, 19 px rows, 4 px of padding, the 12 px separator row (a dark line and a light line), and the 22 px bar.",
             anchor: "**Open menu (10.3, 2026-12-01).**"),
        Item(kind: .chosen, text: "The open menu's shadow (a fit to the three sides that show: black, 0.74 peak, 8 px down, 14 px blur), its width (the model's 160 is a minimum) and the text inset (18 in the model, about 21 in the Finder menu).",
             anchor: "*Shadow (fitted, not read):*"),
        Item(kind: .measured, text: "The scroll bar: 14 pt thick with both arrows together at the foot, the track's shading across its width, and the active and inactive thumb cylinders with their outlines.",
             anchor: "**Geometry.** The bar is about 14 pt wide"),
        Item(kind: .chosen, text: "The pressed thumb, the arrows' fill and their original triangle glyphs, the stops between the readings, the horizontal bar, and the thumb's faint pinstripe, which is not drawn.",
             anchor: "Slice 5 choices"),
        Item(kind: .chosen, text: "The pulse's curve between its two read ends (a straight crossfade). The gallery shows the two ends as still cells.",
             anchor: "Slice 6 choices"),
        Item(kind: .measured, text: "The checkbox (unchecked and checked), the popup button and the slider's track and thumb: their sizes, outlines, gel bands and steps, from a 2x screenshot of the General preferences.",
             anchor: "**Preferences controls (10.3, 2026-12-01).**"),
        Item(kind: .chosen, text: "The checkbox, popup and thumb corner radii, the checked box's and the popup's side outlines, the checked box's fourth row, and the popup stepper's flat fill (one row read). The tick, the thumb's pointed foot and the shadow rows under a foot are not drawn.",
             anchor: "**Not read.** The tick's exact shape"),
        Item(kind: .measured, text: "The sheet: its grey four-row pinstripe (two rows #ECECEC, two #F0F0F0), the three-row top edge, and that it has no outline at its sides, from a screenshot of the Customize Toolbar sheet.",
             anchor: "**Sheet (10.3, 2026-12-01).**"),
        Item(kind: .chosen, text: "The sheet's side shadow (a fit to seven values over white: black, 0.55 peak, 6 px blur, no offset), and that its three top rows belong to the sheet. The bottom bar, the shadow above and below, the width and the corners are not modelled.",
             anchor: "*Shadow (fitted, not read):* black, 0.55 peak"),
        Item(kind: .measured, text: "The dock shelf: a flat blue-grey slab with a darker line along its top.",
             anchor: "**Dock (10.3).**"),
        Item(kind: .chosen, text: "The dock's tile size and look, the magnification of a hovered tile, the shelf's padding, and its opacity (translucent in the original, opaque here).",
             anchor: "Slice 7 choices"),
        Item(kind: .chosen, text: "Ten original icons in the manner of the era (a folder, a document, an application, a disk, mail, a calendar, a clock, a terminal, preferences, a trash can): made for this package, not traced from or copied from any system's artwork.",
             anchor: "Slice 8 choices"),
        Item(kind: .notMeasured, text: "Several states were not read from the oracle: the pressed thumb, the tool-tab bar, and the pressed and disabled checkbox, popup and slider.",
             anchor: "the Aqua stripe pattern's phase and period"),
    ]

    private static let liquidGlass: [Item] = [
        Item(kind: .reference, text: "The real macOS 27.2.1 glass on the owner's machine, read on 2026-11-29 through a throwaway SwiftUI window over nine greys, nine colours and a striped checker, in light and dark. Nothing was copied from the system; only numbers were read.",
             anchor: "Liquid Glass, Phase 0 re-measure"),
        Item(kind: .measured, text: "Light regular glass is linear in the backdrop (52% of a #E2E2E2 tint, within a level over nine greys), light clear and dark clear glass are linear too, and the blur is about 9 pt.",
             anchor: "**Fits.**"),
        Item(kind: .assumed, text: "Dark regular glass is a curve that no tint fits (the real glass peaks near #888888 whatever is behind it): the best straight line is used and is wrong by up to 23 levels at the ends. The lift in colour is fitted to the greys exactly and to the nine colours roughly.",
             anchor: "**Colours.**"),
        Item(kind: .chosen, text: "The half-point edge line and the specular rim (a flat backdrop cannot show them), the tinted default button, the clear glass's blur, the corner radii and the other sizes.",
             anchor: "Liquid Glass, slice 3 choices"),
        Item(kind: .generalKnowledge, text: "The system sans, which is SF Pro on an Apple platform and an honest fallback elsewhere; nothing is bundled.",
             anchor: "Font **(general knowledge)** for Liquid Glass"),
        Item(kind: .notMeasured, text: "Refraction: the real glass bends what is behind its rim, which was seen in the probe and cannot be drawn in CSS. The menu bar, the Dock and window chrome were not read, and neither were Safari's and Firefox's handling of a refraction filter.",
             anchor: "**Lensing and detail.**"),
    ]
}
