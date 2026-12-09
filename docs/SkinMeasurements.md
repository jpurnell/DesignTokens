# Skin measurements: System 7, Platinum, OPENSTEP, Aqua 10.0

**Measured 2026-11-17.** Step 1 of `DesignTokens-project/plans/proposals/2026-11-17_SkinsSpike.md`. Pixel values were read with Python Pillow from period screenshots; nothing here is from memory except where marked **(general knowledge)**. Liquid Glass was captured from this machine in both appearances (its own section).

## Sources

Screenshots from the GUIdebook gallery (https://guidebookgallery.org), fetched 2026-11-17 into the session scratchpad. They are **not committed**: they are someone else's captures of Apple and NeXT software and are used here only to read numbers. Each file is a PNG of 1 to 120 KB.

| Look | Screenshot set | Image used (path under `/pics/gui/`) | Size |
|---|---|---|---|
| System 7.0 | `screenshots/macos70` | `interface/dialogs/openfile/macos70.png`, `desktop/empty/macos70.png` | 360 x 246, 640 x 480 |
| Platinum, Mac OS 8.0 | `screenshots/macos80` | `interface/dialogs/openfile/macos80.png`, `desktop/empty/macos80.png` | 460 x 194, 640 x 480 |
| OPENSTEP **4.2** | `screenshots/openstep42` | `interface/dialogs/openfile/openstep42.png` | 297 x 339 |
| Aqua, Mac OS X 10.0 | `screenshots/macosx100` | `interface/dialogs/openfile/macosx100.png` | 486 x 397 |

**Gap: the NeXTSTEP reference is 4.2, not 4.0.** GUIdebook's page for OPENSTEP 4.0 (`screenshots/openstep4`) returned 404 and I did not look further. I have not verified that 4.0 and 4.2 draw controls identically; treat the NeXT numbers as 4.2 until a 4.0 capture is compared.

## Method

For each look, a vertical and a horizontal line of pixels was read through the centre of the **Cancel** button, and run-length encoded (`colour x count`). Everything below is a quotation of those runs, then an interpretation.

## System 7.0 (1-bit)

Raw, vertical through Cancel: `FFFFFF x6, 000000 x1, FFFFFF x7, 000000 x6 (the text), FFFFFF x5, 000000 x1, FFFFFF x6`.

- The only two colours are `#000000` and `#FFFFFF`. No greys anywhere in the sampled lines.
- A button is a **1 px black outline on white**; there is **no bevel**, no inner highlight, no shadow.
- The default button (Open) has an extra black ring around it (visible in the capture; its width was not sampled).
- The desktop is a **50% checkerboard**: rows alternate `000000 FFFFFF …` and `FFFFFF 000000 …`, period 2 px each way.
- Therefore: contrast is exactly 21:1 for text; there is **no dark appearance**; the "palette" is two colours plus a dither pattern. Corner radius is visibly small (a few px); not sampled.
- Fonts **(general knowledge, not measured)**: Chicago for the system face, Geneva for lists.

## Platinum (Mac OS 8.0)

Vertical through Cancel: `000000 x1, DDDDDD x1, FFFFFF x1, DDDDDD x14, AAAAAA x1, 777777 x1, 000000 x1`.
Horizontal: `000000 x1, DDDDDD x1, FFFFFF x1, DDDDDD x17 … DDDDDD x17, AAAAAA x1, 777777 x1, 000000 x1`.

Read from the outside in:

| Side | Steps (outer to inner) |
|---|---|
| Top and left | `#000000` outline, `#DDDDDD` (one pixel of body colour), `#FFFFFF` highlight, then the body |
| Bottom and right | the body, then `#AAAAAA`, `#777777`, `#000000` outline |

- Body fill `#DDDDDD`, flat (no gradient across the 14 body rows sampled).
- The bevel is **asymmetric**: light side has a gap pixel between outline and highlight; dark side has **two** shadow steps and no gap.
- The desktop and window background greys read `#DDDDDD`; the empty-desktop sample at the centre reads `#9C9CCE` (the default blue-grey pattern, shown flat).
- Square-ish: corner radius not sampled.
- Fonts **(general knowledge)**: Charcoal for the system face in 8.x, Geneva for lists.

### Platinum, further readings (Mac OS 8.0 captures, 2026-11-18)

Read from `macos80/…openfile…png` (Cancel) and `…colourselector…png` (OK, the default button, and a text field).

- **Button:** 80 x 20 px (outline rows 110 to 129, columns 361 to 440). The corner steps in 3 px: the top outline starts 3 px in, the left outline 3 px down, with one anti-aliased pixel at each end.
- **Default button:** a second three-pixel frame around the 20 px button, so the whole is 26 px high. Outside in, top and left `#000000 #DDDDDD #AAAAAA`, bottom and right `#000000 #777777 #AAAAAA`; the ordinary bevel is inside it. The frame's corner steps in 4 to 5 px. The ring is **outside** the measured button, so the web and GTK emitters grow the default button's box by the ring (`SurfaceSet.defaultRingExtra`).
- **Colours:** window body `#DDDDDD` (a list's body `#EEEEEE`, a pane `#FFFFFF`); the progress bar's rows are `#333399 #6666CC #9999FF #CCCCFF #FFFFFF #CCCCFF #9999FF #6666CC #333399 #000055` with a `#000000` base; a selected row is `#CCCCFF`; the empty desktop reads `#9C9CCE`.
- **Text field (colour picker):** a 1 px black outline on white, no bevel. The Appearance Manager's sunken field was not sampled.
- **Title bar (measured from the Appearance window of `macos80/…desktop_full…png`, 2026-11-18):** rows 106 to 127. Top: `#000000` then `#FFFFFF`; bottom: `#999999` then `#000000`; left: `#000000` then `#FFFFFF`; right: `#999999` then two `#000000` columns. Bar body `#CCCCCC`. Close box 13 x 13 at 2 px inside the frame (columns 233 to 245): `#888888` top and left, `#FFFFFF` bottom and right, a `#222222` frame, and a diagonal bevel inside (`#999999 #AAAAAA #BBBBBB #CCCCCC #DDDDDD #EEEEEE #FFFFFF` in two-pixel bands from top left to bottom right), pixel for pixel in the `windowBox` tile. Stripes: 12 rows from the box's top, `#FFFFFF` then `#777777` alternately, the grey row one pixel to the right of the white row; 4 px of bar between a box and the stripes, the title between two stripe runs 4 px from each. Close box at the left, zoom and windowshade boxes at the right. The generated CSS, rendered in headless Chrome at 1x, matches the capture except: the title text and the right box's glyph (not drawn), the one-pixel offset between white and grey stripe rows at the stripe ends, and a few pixels at the frame corners. The windowshade box (right, columns 608 to 620) is the close box's bevel with two full-width `#222222` lines at rows 5 and 7, and matches exactly; the zoom box (About window, `macos80/…aboutgui…png`, column 445) is the same bevel with one `#222222` line at row 5, and the two right-hand boxes sit 3 px apart (columns 445 and 461); both exact.
- **Verification:** Chrome rendering of the generated `platinum.css` at 1x, button 80 px wide, column read with PIL: `000000 x1, DDDDDD x1, FFFFFF x1, DDDDDD x14, AAAAAA x1, 777777 x1, 000000 x1` (the capture's own run), the same horizontally with a 74 px body, and the default button's 26 rows `000 DDD AAA 000 DDD FFF, DDD x14, AAA 777 000 AAA 777 000`. Exact matches.
- **Not measured:** pressed and disabled states (chosen: the bevel inverted over `#AAAAAA`), focus, scroll bars, menus, the typeface.

## OPENSTEP 4.2 (standing in for NeXTSTEP 4.0)

Vertical through Cancel: `FFFFFF x1, AAAAAA x…, 000000 x6 (text), AAAAAA x8, 555555 x1, 000000 x1, AAAAAA x4`.
Horizontal: `… FFFFFF x1, AAAAAA x15 …, AAAAAA x16, 555555 x1, 000000 x1, AAAAAA x8, FFFFFF x1`.

| Side | Steps |
|---|---|
| Top and left | `#FFFFFF`, **one** pixel |
| Bottom and right | `#555555` then `#000000`, **two** pixels |

- Body `#AAAAAA`, flat. Window background `#AAAAAA`. Title bar `#000000`. A text field is white with a `#555555` two-pixel top edge (inset) above it: `AAAAAA x8, 555555 x2, FFFFFF …`.
- Radius 0. The bevel widths are 1 light, 2 dark, which is not the same as Platinum's.
- Font **(general knowledge)**: Helvetica.

### OPENSTEP 4.2, further readings (captures of 2026-11-18)

- **Button (Open panel's Cancel):** 72 x 27 px (columns 137 to 208, rows 297 to 323). Reading inward, the right edge is `#000000` then `#555555`, the bottom the same, the top and left one `#FFFFFF` pixel. At the top-right and bottom-left corners the dark edge owns the pixel (`EdgeStacking.bottomTrailingFirst`). Generated CSS in headless Chrome matches every pixel outside the label.
- **Text field (Name):** 21 px high in the capture, `#555555` twice at the top and left, `#FFFFFF` then `#AAAAAA` at the bottom and right (outside in: white outermost). The theme draws fields at the control height (27 px), so the field's height is **not** yet authentic.
- **Title bar (Font Panel, 299 px wide):** rows 0 to 22. Top `#000000 #AAAAAA`, left the same, right `#000000 #555555` (outermost black), bottom `#000000 #555555`; body `#000000`; title text white and bold. **Miniaturize** button at the left, 15 x 15 (columns 4 to 18, rows 4 to 18): a raised bevel (white top and left, `#555555` bottom and right, with one `#555555` pixel beyond each of two corners) around a black 10 px frame holding a smaller `#AAAAAA` window. **Close** button at the right, 14 x 14 (columns 280 to 293): the same bevel around a black X with `#555555` anti-aliasing. Both are pixel for pixel in their tiles; headless Chrome matches the capture's bar except the title text.
- **Colours:** desktop `#555577`; body `#AAAAAA`; selection white; text black.
- **Not measured:** pressed, disabled, focus, scroll bars, menus, the typeface.

## Aqua (Mac OS X 10.0)

Pinstripe, vertical at x=20: `F1F1F1, FFFFFF, F1F1F1, EAEAEA` repeating, **period 4 px**. (Horizontally the stripe is flat away from the window edge: `F1F1F1 x4` at x=18 to 21.)

Cancel button, vertical (excluding the text rows): outer line `#7D7D7C` at the top and `#7E7E7E` at the bottom; the fill runs `B6B6B4, D1D1D1, DCDCDC, E1E1E1, E5E5E5` downward in the upper half, then `E1E1E1, E9E9E9, F5F5F5, FDFDFD, F9F9F9` in the lower half; below the bottom outline a **drop shadow** `959595, B4B4B4, D9D9D9`, three pixels.

Blue scroll thumb (a default-button-coloured control), vertical: `ABABAB` outline, `0039B3` (a dark blue top edge), then `77A3DE, 92BBE6, 8EBAE7, 84B4E9` (upper band, lightening then settling), a **hard step** to `4A91E3`, then `5EA2EE, 6FB2FD, 81C4FF, 90D4FF, 9AE0FF, 93D5FF` (lower band, lightening), then `5C5C5C` and `ABABAB`.

- So Aqua's gel is **two bands with a discontinuity at about the midpoint**, each its own gradient: a gradient with a hard stop, not one smooth ramp.
- The title bar is also pinstriped, with dark `111111`/`191919` rows that are text and window-control outlines, and a `7E7E7E` bottom line.
- Pill buttons: the Cancel and Add to Favorites buttons are capsule-shaped in the capture (radius equal to half the height).
- Font **(general knowledge)**: Lucida Grande.

## Liquid Glass (macOS 27.2, captured 2026-11-17 on a development machine)

**Method.** A throwaway SwiftUI window (not in this repo): 640 x 420 pt, three vertical thirds of `#000000`, `#808080` and `#FFFFFF`, holding a 420 x 120 pt `.glassEffect(.regular, in: .rect(cornerRadius: 24))` panel across all three, a `.buttonStyle(.glass)` button and a `.glassEffect(.clear, in: .capsule)` label over the grey. The probe captured **only its own window** through CoreGraphics at 2x, so none of the user's screen was captured. (`screencapture -l` failed, and `NSView.cacheDisplay` omits the glass because the window server composites it.) Both appearances were set on the window explicitly. An earlier run happened while the display was idle and returned fully transparent images; `caffeinate -u` then `caffeinate -d` fixed that.

**Regular glass, pixel at the panel's centre row (grey level, red channel):**

| Background | Dark appearance | Light appearance |
|---|---|---|
| `#000000` | `#151515` | `#757575` |
| `#808080` | `#727272` | `#B3B3B3` |
| `#FFFFFF` | `#808080` | `#EEEEEE` |
| Linear prediction for the grey from the black and white | 75 | 178 |
| Measured grey | **114** | 179 |

- **Light appearance is linear** (prediction 178, measured 179), so it fits `out = (1-a)*bg + a*tint` with **a = 0.525 and tint about `#DEDEDE`**.
- **Dark appearance is not linear**: over the grey the glass is 114, where the black and white ends predict 75; over white it is only `#808080`. So the dark material **adapts to what is behind it** (it compresses and lifts), and a single tint alpha is wrong. The two-point fit from black and white (alpha 0.58, tint `#242424`) holds only at those two points.
- **Clear glass over the grey:** dark `#747474`, light `#9E9E9E` (regular over the same grey: `#727272` and `#B3B3B3`).
- **Blur:** the edge between two backgrounds under the panel rises over about **16 to 20 pt** between 10% and 90% (a Gaussian sigma of about **6 to 8 pt**), in both appearances. Sampled every 4 px at 2x.
- **An edge line exists**, one device pixel (0.5 pt) wide, darker than both sides where the background is mid-grey: top edge over the grey reads `80 80 80 80 80 | 58 | 72 …` in dark and `80 … | 60 | B3 …` in light. Over black and over white it is not distinguishable from antialiasing. Consistent with a thin low-alpha dark stroke; its alpha and colour cannot be separated from these samples.
- The glass button over the grey reads `#7F7F7F` (dark, almost the background) and `#B3B3B3` (light, as the panel).
- Radius is what the code specifies (24 pt reads as about 48 px at 2x). No outer shadow was detected on any background.

**Limits.**
- Flat black, grey and white cannot show lensing or a specular highlight; either may appear over detailed or coloured content. Not tested.
- Dark appearance needs a fit with more than three backgrounds before it can be expressed as numbers; with three points the only safe statement is "non-linear".
- This is a moving target (the owner noted Liquid Glass is "still in flux"): these numbers are for **macOS 27.2 on 2026-11-17** and need re-measuring with the OS.

**What it means for the model.** A web approximation in light appearance is a backdrop blur of about 7 px under a tint layer at about 0.5 alpha with a 0.5 px dark edge line. That is expressible as `SurfaceRecipe` (blur, a translucent fill, an `Edges` line). **Dark appearance cannot be a fixed alpha**: a theme may give the dark glass its own measured fill, and its ledger should say it does not adapt. Refraction is not expressible in CSS and stays recorded as a limit.

## What the measurements change in the spike note

1. **Bevel is per-side ordered pixel steps, not one light and one dark colour.** Platinum: top `[000, DDD, FFF]`, bottom `[AAA, 777, 000]`; NeXT: top `[FFF]` (1 px), bottom `[555, 000]` (2 px). `BevelSpec(width, light, dark)` in the spike note cannot say either. Replace it with `Edges` whose sides are **ordered lists of (colour, width)**, which also covers a plain 1 px outline.
2. **System 7 needs a 1-bit pattern layer** (a 2 x 2 checkerboard, period 2 px). `PatternSpec` must be able to express a small repeating cell of two colours; the guide must treat the theme as **light-only with two colours**.
3. **Aqua needs a gradient with a hard stop** (two stops at the same position), and a **repeating** vertical pinstripe of period 4 px with four colours. CSS can express both; our `GradientSpec` must allow duplicate positions and a `repeating` flag.
4. **Drop shadows here are 3 px, tight**: they fit `ShadowSpec` (outer, one) already; the Aqua button also needs the outline, so it needs a *list* of layers, which `SurfaceLayer` provides.
5. **Pixel-exact metrics.** Every edge above is 1 or 2 px with no anti-aliasing. Our spacing is on a 4 pt base unit and our hairline is a fraction of it. A skin needs **device-pixel-snapped** widths (CSS `1px`, not `rem`), which the current emitters do not promise.
6. **Contrast needs care for System 7 and Platinum disabled states.** Not measured here (Eject was disabled in the captures: its colours were not sampled). It is a Step 2 item.

## Scroll bars (2026-11-19)

Platinum, from the live horizontal bar of the Mac OS 8.0 Appearance window (`pics_gui_desktop_full_macos80`, x 327 to 601, y 243 to 258): 16 px thick,
a 16 x 16 arrow button at each end (black outline, white top and left, #BBBBBB bottom and right, #DDDDDD body, a black triangle 4 px wide and 8 tall
whose base is on the outer side), a sunken track (rows #777777 #888888 ten of #AAAAAA #BBBBBB #CCCCCC between black lines) that starts again
just past the thumb with its own #777777 #888888 left edge, and a 17 px thumb: 1 px bevel #CCCCFF over #6666CC on #9999FF, with an 8 x 8 grip of
two-pixel grooves (#CCCCFF beside #333399). OPENSTEP 4.2, from the file viewer's vertical scroller (x 236 to 255 from y 394): 20 px wide, a black
outline, 1 px of #AAAAAA, a 16 px column, 1 px, the outline; the thumb is the button's raised bevel; a one-pixel checkerboard of #AAAAAA and
#555555 is the track; two 16 x 16 raised arrow buttons sit together at the bottom, 1 px apart. Assumed: Platinum's vertical bar is the horizontal one
turned about its diagonal, and OPENSTEP's horizontal bar the vertical one turned.

## Menus (2026-11-19)

Platinum menu bar (Mac OS 8.0 desktop capture): 20 rows (white, 17 of #DDDDDD, #999999, black), a white column at the left and a #999999 one at the
right; titles at x 43, 78 and 115 (8 px of padding each side). System 7.0: 19 white rows and a black one, same title positions. OPENSTEP 4.2 (Workspace
and Tools menus, x 0 to 92): 93 px wide; the title is 22 rows (white, 19 black, #555555, black), every row 20 (white, 17 of #AAAAAA, #555555, black) with
white on the left and #555555 then black on the right, which is the button's raised bevel; the highlighted row is white throughout; text starts 6 px in.
Assumed: the inverted highlight of the Macintosh titles (no open menu is in the captures). OPENSTEP's submenu arrow is a 7 x 7 triangle at x 80 to 86
(black down the left, #555555 on the upper diagonal, white on the lower; on the lit row the lower diagonal is #AAAAAA and the inside white), 6 px from the
row's end and 6 down. A disabled control (the Revert button, Application Inspector) keeps the raised bevel and draws its text in #555555. A dock tile is
64 x 64 and the tiles are contiguous: two white rows (top) and columns (leading), then the icon on a diagonal slate ground that fits
172 - 0.695 (x + y) in red and green and 185 - 0.669 (x + y) in blue (about #ACACB9 to #555565 corner to corner), and at the bottom and right a dark shade
row (#56575E to #3B3C44 over the ground; drawn as black at 40%) and a black line. The label strip (Preferences tile, y 705 to 715): black, 11 rows, its first row black at about 76% over the ground, white text 7 rows tall; the
labelled tile shows no white highlight under it. Icons are not measured: the set is original drawings in the dock's look, not traced.

## Disabled and inactive states (2026-11-19)

From the Open dialogs. Mac OS 8.0 (Eject and Create): a disabled button is flat #DDDDDD with a one-pixel #888888 outline (the same stepped corner as an
enabled one) and #888888 text; no white highlight and no shade. An inactive vertical scroll bar (x 326 to 341, y 35 to 162): the black outline stays,
the track and both arrows are flat #EEEEEE, an arrow's triangle is #888888 (the same 20 pixels as the live one), and the arrow's row facing the track is
#555555 between two black end pixels. System 7.0 (Eject): the outline stays black and the label is #808080. Chosen, not measured: focus rings (two
pixels outside the control: black on System 7 and OPENSTEP, the accent on Platinum), the disabled field and default button, the pressed states, and the
inactive window. The captures are still frames, so pressed states need a live session.

## Live measurements (Infinite Mac, 2026-11-19)

A button held down on a running System 7.0 and Mac OS 8.0 (synthetic pointer events on the emulator's canvas, pixels read with `getImageData`).
**System 7.0:** the pressed button is solid black inside the unchanged outline and stepped corner, with a white label; the default button keeps its
3 px black ring and the white gap, and fills black inside. **Mac OS 8.0 (24-bit):** at rest a button is a black outline, then `#E7E7E7`, a white
highlight row and column, an `#E7E7E7` fill, and `#C0C0C0`, `#969696` and black at the bottom and right; pressed, the same box is a black outline, `#666666`
and `#777777` inside the top and left, a `#878787` fill, `#969696` and `#A5A5A5` inside the bottom and right, and white text. The default button's
two outer rings (black, `#E7E7E7`, `#C0C0C0`) are unchanged. An open File menu: a black outline, a white top and left highlight, an `#E7E7E7` fill, a
`#B3B3B3` right edge, disabled rows grey; the highlighted row (16 px) is a `#8787DA` top row and left column over a `#5454B3` fill, and the highlighted
menu-bar title is `#5454B3` with a `#8787DA` top row, white text and a `#0000A5` row under it.

**Platinum was re-baselined to these live values (same day).** The earlier Platinum numbers were a 256-colour screenshot's nearest 8-bit colours. Read off
the Appearance control panel of a live Mac OS 8.0 and aligned tile by tile with the theme's (the close box, the thumb and its grip, an arrow, the
track, the title bar's rows, a button's bevel), the greys are a consistent ramp: `#3F3F3F` (was `#222222`), `#666666`, `#777777`, `#878787`, `#969696`
(`#777777`), `#A5A5A5` (`#888888`), `#B3B3B3` (`#999999`), `#C0C0C0` (`#AAAAAA`), `#CDCDCD` (`#BBBBBB`), `#DADADA` (`#CCCCCC`), `#E7E7E7` (`#DDDDDD`),
`#F3F3F3` (`#EEEEEE`). The lavender thumb: highlight `#DADAFF`, body `#B3B3FF`, shade `#8787DA`, grip dark `#5454B3`, grip light `#F3F3F3`. The title bar:
outline, white row, `#DADADA` bar, stripes white and `#969696` (12 rows), `#DADADA` below, `#B3B3B3`, black. The desktop here is a flat `#B3B3DA`. A panel's
content area is flat `#E7E7E7` with an etched separator (`#A5A5A5` over white); a window's frame area is a fine dither of `#DADADA`, `#E7E7E7`
and `#F3F3F3` that the theme draws flat. Not re-measured live: the inactive scroll bar's greys and the disabled button (tone-mapped by the same ramp,
`#A5A5A5` and `#F3F3F3`), the sequential chart ramp, and text colours.

## Inactive window, Platinum (live Mac OS 8.0, 2026-11-19)

Read from Infinite HD with another window in front. The title bar column (22 rows): `#777777` line, 20 rows of flat `#E7E7E7`, `#777777` line; no white row, no `#B3B3B3` row, no stripes, no close or zoom boxes. The title text is `#878787`. The frame is `#777777` on every side (two columns at the right and two rows at the bottom, as the shadow), and a scroll bar's outline is `#777777` where an active window's is black. A scroll bar with nothing to scroll in an *active* window is different: it keeps the black outline over `#F3F3F3` (already modelled as the inactive track). Modelled as the `disabled` state of the bar, its stripes and boxes, and the frame; the inactive scroll bar's grey outline is not yet.

## Pressed scroll bar parts, Platinum (live Mac OS 8.0, 2026-11-19)

Held with synthetic pointer events on a resized Infinite HD window (read with `getImageData`; the emulator draws its cursor into the canvas, so cells under it were skipped). **Down arrow**, 16 x 16 at rest: black outline, white top and leading, `#CDCDCD` bottom and trailing, `#E7E7E7` fill. Pressed: black outline, `#777777` on the whole top row and leading column, `#969696` fill, `#B3B3B3` bottom row and trailing column, with `#969696` at the two corners where the lines meet; the black triangle is unchanged. The tile reads the same turned about its diagonal, so one tile serves both directions. **Thumb**: every tone moves one step darker, so highlight `#DADAFF` becomes `#B3B3FF`, fill `#B3B3FF` becomes `#8787DA`, shade `#8787DA` becomes `#5454B3`; in the grip `#F3F3F3`, `#DADAFF`, `#B3B3FF` and `#5454B3` become `#DADAFF`, `#B3B3FF`, `#8787DA` and `#000077`.

## Platinum dropdown menu (live Mac OS 8.0, 2026-11-19)

File held open (synthetic pointer events, released off the menu so nothing ran). Outer box x 33 to 182 (150 px) and from the bar's black line down: black outline, white inside the top and leading, `#E7E7E7` fill, `#B3B3B3` inside the bottom and trailing, a 1 px `#3F3F3F` shadow right and below. Rows are 16 px, the first starting directly under the bar's black line; text starts 19 px in and ends 13 px short of the right edge; disabled text `#A5A5A5`. The lit row covers the edge columns: top row and leading column `#8787DA`, fill `#5454B3`, trailing column `#0000A5` (nothing at the bottom). Separator: 6 px, rows 3 and 4 are `#A5A5A5` and white across the whole inner width (edge columns included), the other four rows leave the menu's own edges. Not measured: the bottom-left corner pixel (it is `#E7E7E7` where the leading white column would be, one pixel off the model), check marks, submenu arrows, key-equivalent glyphs.

## Window frame and inactive scroll bar, Platinum (live Mac OS 8.0, 2026-11-20)

The "fine dither" the 256-colour screenshots suggested is **not on the live system**: the frame is flat. Active window, outside in on the leading side: black, white, two `#DADADA`, `#B3B3B3`, then the content's own black edge; on the bottom and trailing sides the light reverses (black, `#B3B3B3`, two `#DADADA`, white) with a 1 px black shadow below and right; the top is the title bar's black and white. Inactive: `#777777`, then four `#E7E7E7`, with a `#777777` shadow. An inactive scroll track is the same `#F3F3F3` with `#777777` outlines. Not measured: the inactive frame's bottom and trailing sides directly (assumed to mirror the leading), a disabled button (no dialog was reachable in the session), and the text and chart colours, which no Mac OS 8 surface shows as such (the chart ramp is a design choice, not an OS colour).

## Not measured yet

- **Fixed-pitch type** (all three skins): Monaco 9 on the Macintosh, Ohlfs then Courier on NeXT are general knowledge and chosen, not read from a capture. A terminal or code window in a capture would settle the size and line.
- Corner radii of System 7, Platinum and Aqua buttons; Platinum and System 7 title bars (stripes); default-button rings and the Aqua default button's blue; menus; scrollbars. All present in the captured sets; deferred to Step 2.
- **Liquid Glass:** lensing and highlights over detailed or coloured content, a fit for dark appearance with more backgrounds, and button states.
- **NeXTSTEP 4.0** proper: **not needed** (owner, 2026-11-17: 4.2 is fine).

## System 7.0 on a running oracle (Infinite Mac, 2026-11-18)

**Method.** Infinite Mac (https://infinitemac.org, `System 7.0`) was opened in Chrome and its screen canvas (a 2D canvas, 832 x 624, one canvas pixel per CSS pixel) was read with `getImageData`: exact pixel values, no screenshot scaling. Light, read-only use of the public site; its terms say nothing about the system images or automated use (the repository is Apache 2.0), so nothing was downloaded. The numbers are about borders and sizes. Quoted from the **Open dialog** shown by SimpleText.

- **This machine runs 8-bit colour, not 1-bit.** The canvas holds greys (`#EEEEEE`, `#CCCCCC`, `#777777`, `#333333`, `#888888`), and a window title bar has a shaded frame. The 1-bit GUIdebook shots above are a different depth. `Theme.system7` remains the 1-bit look; a colour System 7 would be its own theme.
- **Desktop:** `000000 FFFFFF` alternating per pixel, each row offset by one from the last. Confirms the 2 x 2 checkerboard.
- **Cancel button:** 78 x 20 px at x 493 to 570, y 235 to 254. 1 px black outline, white fill, no bevel, no shadow. The top line runs x 495 to 568; row 2 has two black pixels at each end and row 3 one: the corner steps in two pixels, **radius 3**.
- **Default button (Open):** the same 78 x 20 button with a **3 px ring** outside it, **1 px of white**, then the 1 px black outline. In this 8-bit session the ring reads `#888888`; the 1-bit shots have it black. Its outer corner steps in about 6 px (radius about 7). The ring is **outside** the 78 x 20 box, so on the web a default button needs 4 px more room on each side or the ring overlaps its neighbours.
- **Not measured:** the pressed state (needs a held mouse), the disabled state, scroll bars, the title bar of a 1-bit window.

## Water (live Mac OS X 10.3, Infinite Mac, 2026-11-28)

Read from a running Mac OS X 10.3 on infinitemac.org, driven from Safari Technology Preview over WebDriver. Numbers only; no screenshots or pixels are kept in the repository. The emulator ignores WebDriver pointer events, so input went by keyboard: Cmd+K opened Connect To Server, Ctrl+F7 turned on Full Keyboard Access, Tab moved focus, and holding Space (key down, no key up) held a push button pressed. **That is the way to hold a state on 10.3: keyboard, not mouse.** Values are sRGB from a 2x screenshot, sampled down a column or along a row, so they are a gradient read at roughly 2-px steps rather than a fit.

**Push button (Browse, 10.3).** Rest, top to bottom inside the outline: #f0f0f0 outer, #f3f3f3 to #ececec across the upper half (about 0.55 of the height), a step down to #dadada, then rising through #e6e6e6, #eaeaea, #f3f3f3 to #ffffff at the lower edge, then #ececec. Outline #6d6d6d. So the 10.3 push button is a flat light grey upper half over a slightly darker lower half that lightens to white at the bottom, not the glossy blue-white 10.0 pill. Disabled (Connect): the same shape with the whole gradient pulled toward the background (upper #ebebeb to #ededed, step to #e4e4e4, lower rise to #f7f7f7) and the outline lightened to #acacac; the label is grey.

**Focus ring (button).** A blue glow outside the outline, about 3 px wide at 1x, fading outward from #849cb5 at the outline; the fill is unchanged from rest. On the text field the ring is the same blue, tight to the outline, with the caret visible.

**Pressed (held Space on Browse).** The fill becomes blue: outline #758dc3 to #8098b1; upper half #8fa1d0, #bdcce6, #b3c7e5, #a9c3e3, #a6c1e3, #a1bee2, #9dbde4; a step to #76a5e3, then rising #80aeeb, #8bb7f1, #93c0fa, #9bc8fa, #a2d0fb, #a8d8fb to #b2e2fc at the lower edge. Sideways at mid-height the fill is #85b3ef. The same two-band structure as rest (a step near 55% of the height), recoloured blue, with the glow of the focus ring still on.

**Window title bar (Connect To Server).** Brushed-metal-free 10.3 document-window grey: #f9f9f9 top highlight, #e8e8e8 at the top edge of the fill, falling steadily to #cacaca at the bottom, then a #8c8c8c hairline. Body #f0f0f0 with a faint #ececec line pattern. Traffic lights: close fill runs #b86861, #c6675b, #e99288, #eeaba2, #d5a199 top to bottom; minimise #d8a95d, #ebb455, #f7da7b, #fefa94, #e5e48d; zoom (inactive here, no zoom available) is grey #d4d4d4 to #efefef. Each has a dark outline (#131313 to #646464) and a #cacaca line under the row.

**Menu bar (10.3).** #fafafa at the top easing to #eaeaea by two-thirds down and #e8e8e8 near the bottom, a #acacac bottom line. **Text field.** Outline #7c7c7c, inner edge #c3c3c3, fill #ffffff, bottom edge #dddddd.

**Dock (10.3).** A flat translucent blue-grey slab over the desktop: #7582a3 through its height (no gradient), a darker #1b3068 at the very top edge where it meets the desktop. The dock is a full-width rectangle in this build, not the rounded glass shelf of 10.5.

**Chosen, not measured:** disabled and focus values for controls other than the push button and text field; label colours; dock magnification. Still to read on 10.3: scroll bar (vertical, with arrows), the Aqua stripe pattern and its pulse, menu dropdown, selection colour, sheet. Same method: open the window by keyboard, hold the state with a key.

### Water, Finder window and selection (live Mac OS X 10.3, 2026-11-28)

Same method and caveats as above. 10.3's Finder window is **brushed metal**, so a Water window frame is a metal texture, not the flat grey of the dialog.

**Selection.** A list row (column view, active column) is a flat #4873d0, with no gradient. A sidebar selection (Network) is a vertical blue gradient: #5a98dd at the top, #4988d8, #3d7ed4, #3375cd, #2d6acb, #285ec6, ending #265bc5 at the bottom. The two are different recipes: the list uses the flat fill, the sidebar the gradient.

**Brushed-metal frame.** Mean grey about #b9b9b9 with a fine horizontal line texture varying #b1b1b1 to #c1c1c1 at 1x scale. The status bar at the foot reads #b8b8b8 to #c3c3c3 on the same texture: one light, no vertical gradient.

**Toolbar button (back/forward).** Rest: #e6e6e6 at the top rising to #f0f0f0 at the mid-line, a step to #d7d7d7 to #dadada, then #e2e1e2 rising to #ededed, outline #535353. The same two-band shape as the push button. **Segmented control**, unselected segment: #eaeaea to #e8e8e8 upper, step to #d1d1d1, #c2c2c2 at the lower middle, back up to #f1f0f1; selected segment: #8fb2df, #93b7e2 upper, lower #75a8c8, #83bada, #97d4f2, #9bd9f5, outline #666666. **Search field:** outline #777777 top, inner #c7c7c7, white fill, a fully rounded capsule.

**Column view.** White column background; the divider between columns is a soft 8-px light gradient (#d4d4d4 at the left edge to #fdfdfd). Column-resize grips are two short vertical lines at the foot of each column.

**Not reached:** the vertical scroll bar. Keyboard focus will not move into the Finder's columns, and the Network window has too few items to scroll. The only scroll bar seen so far is the disabled one in the Connect To Server list (a plain track with no thumb).

### Water, scroll bar (live Mac OS X 10.3, 2026-11-28)

Read from the Finder's Applications column (25 items, overflowing), reached by Cmd+Shift+U. Sampled at 2x, so lengths below are halved to points where marked.

**Geometry.** The bar is about 14 pt wide (28 px outline to outline) and sits flush against the right edge of the column, with a #ababab outline on the track's left. **Both arrows sit together at the foot of the bar** (`ScrollArrowPlacement.together`), each about 14 pt square and about 14 pt apart, stacked directly under the track, with a #9e9e9e hairline between them. The up arrow is above the down arrow; the arrow glyphs are solid dark triangles (#434343).

**Track.** A horizontal gradient across the width, not vertical: #b8b8b8 at the left edge, #c0c0c0, #c8c8c8, #d3d3d3, #dbdbdb, #e4e4e4, #ebebeb, #f1f1f1, #f6f6f6, #fafafa and #fcfcfc at about two-thirds across, easing to #efefef at the right edge. A rounded cap in the track shows above the thumb (an end of a recessed groove: #cacaca to #e1e1e1 then #a8a8a8 outline, then the light #f1f1f1 floor).

**Thumb (active window).** A capsule with fully round ends, the same width as the track. Outline: #1538ac at the left edge (a deep blue, darker than the fill), #5c5c5c at the right. Across the width at mid-length: #80a5db, #a0bfe5, #9ebee6, #96b9e6, then #6495e0 (the cylinder's darkest band), rising #76a6ea, #87b7f9, #99cbfa, #a6d7fb to #b1e5fc, #a9d9fb: a light-left, dark-centre, bright-right cylinder. Along the length, the top cap runs #2655b2, #2d5fbd, #3468c5, #3c71cd, #4a80d7, #558adc, #5f94e3, #6699e5, #6b9de8, #71a2ea; the bottom cap mirrors it: #4c81d5, #477bce, #4174c9, #396dc6, #3163bf, #2756b0, then a #676767 outline. Between the caps the body oscillates between #6095e4 and #7aa9ed with a period of about 28 px (14 pt): the pinstripe, a soft sinusoid, not hard stripes. The cap length is about 12 pt.

**Not measured:** pressed thumb, inactive window (grey thumb), disabled bar with no overflow beyond the empty-track case already recorded, a horizontal bar. Menu dropdown and sheet: Ctrl+F2 focus of the menu bar did not work, and no sheet has been opened.

### Water, inactive window (live Mac OS X 10.3, 2026-11-28)

Read with the Finder window behind an open Connect To Server dialog, so the Finder window is inactive. Same method; values at 2x.

**Scroll thumb, inactive.** The blue disappears: the capsule keeps its shape and width, and becomes white-grey. Top cap #adadad outline, then #bfbfbf, #d0d0d0, #d4d4d4, #dedede, #e1e1e1, #e3e3e3, settling to a flat #e6e6e6 to #e7e7e7 body. Across the width: #8c8c8c outline, then #e1e1e1, #f6f6f6 (the light band), #dadada, #e7e7e7, #eeeeee, #f7f7f7, with a #5c5c5c right outline. The cylinder shading is kept but desaturated. The track is unchanged.

**Traffic lights, inactive.** All three go grey and lose their colour: the same outline (#494949 top), then #a4a4a4, #cccccc, #bebebe, #c6c6c6, #cfcfcf, #dedede, #dddddd, #cccccc, #989898 at the foot. The fills are identical across close, minimise and zoom (a glassy grey disc, no hue).

**Title bar, inactive.** The gradient flattens and lightens a little: #cfcfcf at the top edge, then #bbbbbb to #c1c1c1 (the brushed-metal texture continues). The title text goes grey. **Toolbar button and segmented control** keep their rest values; the selected segment loses its blue and becomes grey (#d1d1d1 upper, #dcdcdc lower). **Sidebar selection, inactive:** a grey vertical gradient from #979797 at the top, #949393, #8f8f90, #888989, #838384, #7c7c7c, #767776, #717071, #6b6b6b, ending #686868. The list-row selection in an inactive window was not captured.

**Note on the method.** Keyboard input to the emulator is intermittent: the guest's screen saver starts after about 30 s of real time (the guest clock runs fast) and swallows the first keystroke, and launching an application (Cmd+O on TextEdit) stalls the WebDriver session for minutes. Cmd+K, Cmd+Shift+U (Utilities) and held Space on a focused button were reliable; Cmd+J, Cmd+Shift+G, Cmd+F and Cmd+W did nothing.

### Water, the open menu and the horizontal scroll bar (live Mac OS X 10.3, 2026-12-01)

Read from 2x screenshots of the Infinite Mac 10.3 Finder, taken by the owner in their own Chrome (this session's driven pointer still did not reach the guest, and Ctrl+F2 and Cmd+K did nothing). Numbers only; the screenshots are not kept in the repository. A guest pixel is two screenshot pixels; values are sRGB, sampled down a column or along a row.

**Open menu (10.3, 2026-12-01).** The Finder menu, open under its title. *Fill:* an opaque blue-grey pinstripe, four guest rows repeating top to bottom, `#EAEDEF #E9ECEF #E5E8EB #E6E9EB`. *Edges:* a single `#838383` line along the top (the row where the menu bar's own foot line is `#ABABAB`, which agrees with the bar reading above); **no outline** on the left, right or bottom, and square corners. *Rows:* 19 px, with 4 px of padding above the first and below the last. *Separator:* a 12 px row (not 9), a `#CDD0D2` line at pixel 5 with a `#EEF0F2` line at pixel 6 under it, the rest of the row showing the pinstripe. *Bar:* 22 px from its `#FAFAFA` top row to its `#ABABAB` foot line, which confirms the 22 that had been chosen. *Shadow (fitted, not read):* darkness against the unshadowed backdrop falls from about 0.65 at the foot of the menu to nothing 20 px below, from 0.39 at the right edge to nothing 14 px out, and from 0.35 at the left edge to nothing about 12 px out. A black Gaussian shadow with a 0.74 peak, no sideways offset, 8 px down and a 14 px blur (sigma 7) matches all three profiles to within a few percent of the backdrop; the numbers are a fit to those profiles, and a different pair of offset and blur would fit nearly as well. *Not reconciled:* the text of "About Finder" begins about 21 px in from the menu's left edge, and the model's row inset is 18 (read from another menu); the menu's width follows its widest row (190 px here), so the model's 160 is a minimum, not a measurement.

**Horizontal scroll bar (10.3, 2026-12-01).** A Finder list view's bar, thumb at rest. It agrees with the vertical bar already recorded: the thumb's top outline is `#1538AC` and its foot `#5C5C5C` (both exactly the recorded values), the groove line `#ABABAB`, and the track runs `#B8B8B8` at the top to `#FCFCFC` about four fifths down and `#EFEFEF` at the foot, over a bar 15 rows deep counting the groove line. The thumb's eleven bands run `#7FA1D7 #9CBBE3 #97B9E2 #92B5E3 #5C8EDB #6EA0E8 #80B2F9 #8FC0FA #9DD1FB #A8DDFC #A2D4FB`, within about nine levels of the eight stops in the recipe, so the recipe is unchanged. The track's groove stop positions differ from this reading by up to a row (the groove's `#D3D3D3` is at 0.21 of the depth here, 0.3 in the recipe), which has not been changed. The arrows sit together at the right end, as modelled. Not read here: the pressed thumb (the screenshot shows the pointer on an arrow, but the arrow is not drawn pressed), and a bar with a disabled thumb.

**Also in the screenshots, not yet read:** the General preferences window (a panel with a toolbar of tab icons, checkboxes, a popup and a slider) and a list view's selected column header. The window's drop shadow is visible and has not been fitted.

### Water, what is measured and what is chosen (closing Phase 0, 2026-11-28)

A real pointer click was not possible: the automation window runs unfocused (`document.hasFocus()` stays false), WebDriver pointer actions never reach the emulated cursor, and clicking in that window threatens to cancel the session. Phase 0 therefore closes on the readings above, taken by keyboard from a live Mac OS X 10.3.

**Measured on 10.3:** push button (rest, focus, pressed, disabled); text field outline and focus ring; document-window title bar and traffic lights (rest and inactive); menu bar; dock slab; brushed-metal Finder frame; list and sidebar selection (active; sidebar inactive); toolbar button; segmented control; search field; column view; scroll bar (track, active thumb, inactive thumb, arrows together at the foot).

**Chosen, not measured** (each is labelled `chosen` in the fidelity ledger, with the nearest measured part as its source): the open menu dropdown and its selected row (derived from the menu bar gradient and the sidebar selection blue); a sheet and its drop shadow; the pulsing default button, whose two-state pulse takes the pressed fill and the rest fill as its extremes with a 1 s ease; a pressed scroll thumb (the active thumb darkened by one band); checkbox, radio, popup, progress bar, disclosure triangle (built from the push button's two-band recipe, 10.3 proportions from memory of the artwork, original shapes); horizontal scroll bar (the vertical one turned 90 degrees); the Aqua stripe pattern's phase and period; Dock labels. None of these is claimed as a reading. They can be replaced by readings later without changing the model.

### Water, slice 2 choices (2026-11-28)

The window layer is built from the readings above. **Slice 2 choices**, not read from any oracle: the window's drop shadow (0 8 px 20 px at 40% black); the desktop colour (a flat #5B87B8; the stock wallpaper is Apple's artwork); square window corners, where 10.0 rounds the top two to about 5 px (the model's corner radius is uniform); the lights' hover glyphs (x, minus, plus), which are drawn in a later slice; the title text, which the shared title-bar rules set bold and centre by markup; the light rims' tints, taken from the measured bottom rim of each disc; the chart status colours (positive #2E7D32, negative #B3261E, warning #8A5A00) and the two chart series and the ramps. The accent is the measured 10.3 list selection #4873D0, used here for the focus ring and the default button's blue until the button slice reads its own.

### Water, slice 3 choices (2026-11-28)

Buttons, the default button, fields and selection are built from the 10.3 readings above. **Slice 3 choices**, not read from any oracle: the **default button at rest** is the Mac OS X 10.0 blue gel (upper band #77A3DE to #84B4E9, a hard step to #4A91E3, lower band #5EA2EE to #93D5FF) with a #0039B3 outline, because 10.3's own resting default button was not read (only the held button was); the **gloss** over its top half (white at 60% fading to 15%, one pixel in at the top and four at the sides) is likewise chosen. A **held default button** takes the held grey button's blue (measured). **Stop positions** along each button: the step sits at 0.55 as measured; the other stops are spread evenly over the bands read at 2-px steps. The **focus glow** is #849CB5 with a 3 px blur and a 1 px spread (the reading was 3 px wide fading outward from #849CB5). A **disabled field** keeps the outline and dims the label (#6B6B6B); its fill is unchanged. The grey button has no drop shadow (the 3 px shadow belongs to the 10.0 button). The selected row is the flat list blue #4873D0; the sidebar's gradient selection is not drawn yet.

### Water, slice 4 choices (2026-11-28)

The menu bar is the 10.3 reading (#FAFAFA easing to #EAEAEA two thirds down, #E8E8E8 at the foot, a #ACACAC line under it); a lit title or row borrows the sidebar's selection gradient (#5A98DD to #265BC5) under white text. **Slice 4 choices**, not read from any oracle (the emulator would not open a menu: Ctrl+F2 did nothing and no pointer reaches it): the bar's height of 22 px; the open menu's box (white at 96% opacity, a #ACACAC outline, square corners, a 0 4 px 10 px shadow at 35% black, no backdrop blur); row height 19 px with 18 px before the text for a check mark and 12 px after; a menu 160 px wide with 4 px above and below its rows; a separator as a 1 px #C8C8C8 line in a 9 px row; and the dimmed label (#6B6B6B). Menu bar items other than the lit and dimmed states are not drawn.

### Water, slice 5 choices (2026-11-28)

The scroll bar is built from the 10.3 readings above: 14 pt thick, both arrows together at the foot and 14 pt long, the track's cross-bar gradient (five stops chosen from the eleven read: #B8B8B8, #D3D3D3, #EBEBEB, #FCFCFC, #EFEFEF) with its #ABABAB outline on the leading side, the active thumb's cylinder (eight stops from the readings across the width, outlines #1538AC and #5C5C5C along the sides and #2655B2 and #676767 at the caps), and the inactive thumb's grey cylinder (six stops, #8C8C8C and #5C5C5C sides). Recipes are written for a horizontal bar and turned for a vertical one, which now turns a gradient's angle as well (`270 - angle`), so the vertical bar shades across its width as read. **Slice 5 choices**, not read: the pressed thumb (each active band darkened by about 15%); the grey inactive thumb's foot cap (#8C8C8C); the arrows' fill (the grey push button's two bands) and the **arrow glyphs**, original solid triangles (#434343, a 6 px base, tile 14 by 14) drawn here rather than copied from the 10.3 artwork; the stop positions between the readings; and the horizontal bar, which is the vertical one turned 90 degrees. The thumb's period-14 pinstripe body oscillation (about 28 px) is not drawn.

### Water, slice 6 choices (2026-11-28)

**Slice 6 choices.** ~~The default button's pulse is chosen, not measured.~~ Superseded 2026-12-02: the pulse and the gel were read from a live recording (see the Log Out section). What follows is the history. The emulator could not show 10.3's pulse in a way that could be sampled (no pointer, a running screen saver, and a guest clock that runs fast), so the numbers here are design choices: the button crossfades between its blue gel and a paler gel (each of the gel's eleven stops taken 30% of the way to white), one second each way with ease-in-out, alternating. The crossfade is the alternate gradient on the control's `::after`, behind the gloss and inside the outline, with its opacity animated; it is written only for a reader who has not asked for reduced motion, and not for a control that is pressed, focused, hovered or disabled. The gallery holds its stage motionless and shows the two ends as two still cells.

### Water, slice 7 choices (2026-11-28)

The dock shelf is the 10.3 reading: a flat #7582A3 slab with a #1B3068 line along its top edge. **Slice 7 choices**, not read: the tile size (48 px), the tile's look (a pale rounded square, a ground for the icons of the next slice), the magnification (1.5 times, from the tile's foot, 0.15 s ease-out, only for a reader who has not asked for reduced motion), the padding and gap of the shelf (a sixth and a twelfth of a tile), and the dock labels, which are not drawn. The shelf is the full-width flat slab of this build, not the rounded glass shelf of later releases; it is translucent in the original and drawn opaque here.

### Water, slice 8 choices (2026-11-29)

**Slice 8 choices.** Water's ten icons (a folder, a document, an application, a disk, mail, a calendar, a clock, a terminal, preferences and a trash can) are original drawings made for this package, in the manner of the era: a glossy gel body, a white highlight across the top, a soft round shadow beneath, on a 56-unit grid. Nothing was traced from, or copied from, any system's artwork, and none draws a logo or the face of an Apple product, so the real dock's Finder, Safari and other applications are not pictured. The colours and shapes are chosen, not read. The dock's tile is bare: the icon is the tile.

### Water, the default button and its pulse (live Mac OS X 10.3, 2026-12-02)

**Default button and its pulse (10.3, 2026-12-02).** Read from a 3.2 s screen recording the owner took of the 10.3 Log Out dialog (Cmd+Shift+Q in Infinite Mac), 950 by 586 px, 2 video px per guest px, 145 frames. The dialog holds a plain button (Cancel) and the default one (Log Out, pulsing). The recording is kept in the scratchpad only, not committed. Frames were split with `ffmpeg` and sampled with PIL; the button is 40 video rows (20 guest px) high.

- **Pulse.** The lower half's red level swings between 99 and 140 and back nine times in 3.2 s of video: minima every 0.364 s (0.350 to 0.383). The dialog's own countdown ("automatically in 70 seconds") ticked at the same 0.364 s, so a full cycle is one guest second and the model's `period` (one way) is 0.5 s. The top half barely moves; the lower half carries the pulse.
- **Darkest frame (the resting gel), a column of 8 px read at x 660 to 668, one value per guest row from the top:** outline `#24248E`; then `#B7BDE0 #B2BFE3 #A3B7DE #8EAFDE #7BA9DA #72A5DA #72A6DE #6CA4E0`; the hard step at 45% of the height to `#3C87DA`; then `#4591E3 #4B98EB #54A0F4 #5AA7FC #60AFFE #64B6FD #6ABDFE #6EC3FE #71CBFD #70CDF7`; the foot `#555557`, then `#AAA9AA` and `#DCDBDC` under it.
- **Palest frame (the pulse's peak):** `#BCC6E6 #B4C9E8 #A7C4E6 #98BDE0 #90BAE2 #8CB6E0 #8AB7E4 #8AB6E8`, the step to `#61A1EA`, then `#68AAEF #74B0F7 #7BBBFC #81C1FE #87C9FB #8FD1FE #92D8FE #97DEFB #9DE8FC #9BEEF9`. Outline and foot do not change.
- **Sides.** Read on one row (y 367): a grey outer pixel `#5D5D62`, then blue `#115EC8` on the left. The right side's reading differs by a sub-pixel (`#2F76D1`), so `#115EC8` is one row, not a fit.
- **What the model takes.** Twelve stops per frame (rows 1, 3, 4, 6, 8, the step, rows 10, 12, 14, 16, 18, 19), positions at (row + 0.5) / 20 and a pair at 0.45; the top, side and foot outlines as read. No separate gloss is laid over it, because the highlight is already in the readings.
- **Not drawn.** The two soft shadow rows under the foot, and the grey outer pixel beside the blue side.
- **The plain button (Cancel), frame 1:** `#888888` top line, `#A7A7A7` under it, a flat `#E8E8E8` upper half, a step at 45% to `#CECECE` rising to `#FCFCFC`, then `#B0B0B0` and `#727272` at the foot. Not yet compared with the recipe (`btn0...5`, outline `#6D6D6D` read earlier); a different video scale and compression, so left alone.
- **Title.** Plain `#000000`, centred, no emboss (read from the Customize Toolbar sheet on 2026-12-01).

### Water, the General Preferences controls (live Mac OS X 10.3, 2026-12-01 screenshot, read 2026-12-02)

**Preferences controls (10.3, 2026-12-01).** Read from the owner's 2x screenshot of the Finder's General preferences (2692 by 2116, 2 file px per guest px; the file is in the scratchpad only, not committed). Values are columns sampled down a control at an x clear of its glyph, one value per guest row from the top. Since 2026-12-02 the checkbox (`checkbox`, `checkboxChecked`), popup button and slider (`sliderTrack`, `sliderThumb`) are roles with Water recipes built from these numbers; the tool-tab bar is not (it needs a better read). A checkbox is 14 guest rows with its step at row 6; the checked box's row 4 is under the tick, so it takes row 5's value; the slider thumb's lower band begins at `#5386CE`, the darkest row of the step. Not drawn by a recipe: the tick, the thumb's pointed foot, the soft rows under a foot, the stepper's left edge line.

- **Checked checkbox (13 guest px square).** Outline `#000058`; then `#C9D5EC #A4C1E3 #9AB9E0 #87ADDD`; the hard step at 46% to `#5F93DC`; then `#6EA3E9 #7EB2F8 #8EC1FA #9CD3FB #B3EFFD #C4FDFE`; the foot `#353535`, then `#BDBDBD` and `#E9E9E9` under it. The same blue-gel family as the default button (step at 45%), with a black tick drawn over it.
- **Unchecked checkbox.** Outline `#666666` top, `#ABABAB` left and `#A6A6A6` right; then `#F9F9F9 #F3F3F3 #EFEFEF #ECECEC #E9E9E9`; the step at 46% to `#DADADA`; then `#DFDFDF #E6E6E6 #EDEDED #F7F7F7 #FFFFFF #FFFFFF`; the foot `#343434`, then `#BABABA`. The grey-button family.
- **Popup button ("Home").** A grey button body: top `#8B8B8B`; then `#FCFCFC #F6F6F6 #F0F0F0 #EEEEEE #EDEDED #EDEDED #ECECEC #ECECEC`; the step at 45% to `#E1E1E1`; then `#E6E6E6 #E9E9E9 #ECECEC #EFEFEF #F3F3F3 #F6F6F6 #F8F8F8 #FCFCFC #FFFFFF #FFFFFF`; the foot `#505050`, then `#C5C5C5`. At its right a blue stepper cell: `#4685DF` left edge, flat `#7BAEF0` fill at mid-height (one row read, so a vertical gradient is not known), `#3065C3` right edge.
- **Slider track.** About 5 guest rows thick: `#565656 #767676 #929292 #A6A6A6 #B0B0B0` from the top, a groove dark at the top, round caps. Seven tick marks below it, evenly spaced.
- **Slider thumb (a pointer, 16 guest px wide, pointing down).** Outline `#000061`; then `#CDD5EA #9DBADE #82A7D6 #7BA3D3 #719BD3`; a step to `#5386CE`; then `#6295DA #75A7E8 #85B5F7 #93C4FA #A4D5FB #B4E4FC #BDF0FD #C8F9FE #D0FDFE #D9FEFE #E5FEFF` narrowing to a point; `#7C7C7C` and a soft shadow `#9F9F9F #B0B0B0 #B2B2B2 #B4B4B4` beneath. Left outline `#727272`, fill `#6295DA` at its widest row.
- **Tool-tab bar (General, Labels, Sidebar, Advanced).** Pinstripe behind the selected item: `#DDDDDD`, `#DBDBDB` in bands of two guest rows; the unselected bar is the lighter `#F7F7F7`, `#F4F4F4`. A `#8C8C8C` line along the top of the bar. The selected item's own outline and the icons were not isolated (the sampled columns crossed icons), so only the stripe values are given.
- **Not read.** The tick's exact shape, the popup's stepper gradient, a pressed or disabled checkbox, popup and slider, the slider's focus ring, the tab bar's selected-item outline.

### Water, the sheet (live Mac OS X 10.3, 2026-12-01 screenshot, read 2026-12-02)

**Sheet (10.3, 2026-12-01).** Read from the owner's screenshot of the Finder's Customize Toolbar sheet (2692 by 2116; the emulator is shown at 4 file px per guest px here, unlike the General preferences screenshot's 2; the file is in the scratchpad only, not committed). Values are columns sampled at x clear of any icon or text, one value per guest row. *Body:* a grey pinstripe of period 4 guest rows, `#ECECEC #ECECEC #F0F0F0 #F0F0F0`, flat across. Near the top the stripes are broken up (`#EB`, `#EF`) where the window behind shows through or the sheet was still moving; the clean stripe is read lower down. *Top edge:* below the toolbar's own black foot line (`#2F2F2F #4A4A4A #808080`, which belongs to the window, not the sheet), three rows `#E7E7E7 #CACACA #989898`, then the body. Whether those three rows are the sheet's edge or the window's shadow on it is not separable from one screenshot; the model draws them as the sheet's top edge. *Sides:* no outline; a shadow over the white list behind, left and right the same (so no sideways offset): `#C1C1C1 #D3D3D3 #E1E1E1 #EDEDED #F6F6F6 #FCFCFC #FFFFFF` moving out one guest pixel at a time from the edge, a darkness of 0.24 at the edge falling to nothing at 7 px. *Shadow (fitted, not read):* black, 0.55 peak, no offset, a 6 px blur (sigma 3) matches those seven values to about 0.01. *Bottom bar:* a `#818182` line one guest pixel thick, then a bluer stripe (`#E4E5E6 #E4E5E6 #DFE0E1 #DFE0E1` shifting towards `#E4E6E9 #E0E1E4` over 48 rows). The screenshot cuts the sheet off below that, so its height and the bar's end are unknown. **Not modelled:** the bottom bar, the shadow below and above (the top is under the toolbar and the bottom is off screen), and the sheet's width and corners (square at the top).

### Liquid Glass, Phase 0 re-measure (macOS 27.2.1, 2026-11-29, this machine)

**Method.** The same kind of throwaway SwiftUI window as 2026-11-17 (not in this repo): a borderless 900 x 420 pt window over nine vertical strips, a 800 x 100 pt `.glassEffect(.regular, in: .rect(cornerRadius: 24))` panel, a `.glassEffect(.clear, ...)` panel under it and a `.buttonStyle(.glass)` button, the window's appearance set explicitly. The window was captured by itself at 2x with `CGWindowListCreateImage` (looked up with `dlsym`, since the symbol is unavailable to Swift on this SDK; only the probe's own window is captured). Samples are the red channel (grey) or the three channels at the centre row of each panel, with the backdrop read just above the panel in the same capture, so the numbers do not depend on how the system renders its own colours. Three backdrops: nine greys (`#000000` to `#FFFFFF` in steps of 32), nine saturated colours, and a fine 4 pt black and white checker with diagonal red and blue stripes. Photographs were not used (no photographs were put on screen).

**Nine greys, regular glass** (backdrop, then dark, then light): `#000000` `#151515` `#757575`; `#202020` `#333333` `#848484`; `#404040` `#4E4E4E` `#949494`; `#606060` `#636363` `#A4A4A4`; `#808080` `#737373` `#B3B3B3`; `#9F9F9F` `#7F7F7F` `#C2C2C2`; `#BFBFBF` `#868686` `#D1D1D1`; `#DFDFDF` `#888888` `#E0E0E0`; `#FFFFFF` `#858585` `#EEEEEE`.

**Nine greys, clear glass** (dark, light): `#000000` `#1A1A1A` `#484848`; `#202020` `#303030` `#5D5D5D`; `#404040` `#474747` `#737373`; `#606060` `#5D5D5D` `#888888`; `#808080` `#747474` `#9E9E9E`; `#9F9F9F` `#8A8A8A` `#B3B3B3`; `#BFBFBF` `#A1A1A1` `#C8C8C8`; `#DFDFDF` `#B8B8B8` `#DEDEDE`; `#FFFFFF` `#CDCECD` `#F3F3F3`.

**Fits.**
- **Light regular is linear in the backdrop:** `out = (1 - a) * bg + a * tint`, **a = 0.52, tint about #E2E2E2** (RMS error 0.8 levels; the 2026-11-17 fit, 0.525 and #DEDEDE, agrees). **Light clear:** a = 0.33, tint about #DADADA (RMS 0.35).
- **Dark clear is linear:** `out = 0.706 * bg + 25.7` (a = 0.29, tint about #57; worst error 0.8 level).
- **Dark regular is not linear, and nine points confirm it:** the curve climbs steeply near black (0 to 21, 32 to 51, 64 to 78), flattens (96 to 99, 128 to 115) and then **falls** (159 to 127 is the last rise, then 191 to 134, 223 to 136, 255 to 133): a compression that saturates near `#888888`. The best straight line is `out = 0.441 * bg + 43` (a = 0.56, tint about #4D) and is wrong by up to **22.6 levels** (at both ends), RMS 14. So dark regular glass is **approximated**, as the proposal predicted; the nine-grey fit it asked for is this table, and it says no fixed alpha fits.

**Colours.** Light regular glass **raises saturation** and lifts the backdrop: red `#EB4C46` becomes `#FF887F`, blue `#3B86F7` becomes `#6BBBFF`, brown `#774323` becomes `#CC9076`. A tint blend with a saturate step fits the greys to 0.8 level but the colours poorly (best RMS 7.4 with saturate at the search limit of 2, alpha 0.46, tint 240), so over colour the web approximation is **approximated**, not measured; clear glass over colour fits better (saturate 1.3, alpha 0.31, tint 228, RMS 3.2). Dark glass over colour, raw: red `#EA4D47`, orange `#C5742D`, yellow `#A38A1C`, green `#449D43`, cyan `#4295B7`, blue `#307FE6`, purple `#CD3FEF`, magenta `#F12FFF`, brown `#884C2A` (backdrops in the capture: `#EB534E`, `#F09748`, `#F8D849`, `#68CE67`, `#6DD0F9`, `#3F8FF7`, `#CA43EA`, `#EA33F7`, `#774323`): dark glass keeps the hue and compresses brightness, as over the greys.

**Blur.** The step between two grey backdrops under the regular panel (light, red channel, sampled every 4 pt) rises from 117 to 132 and takes about 24 pt between 10% and 90%, a Gaussian sigma of about **9 pt** (2026-11-17: 6 to 8). The panel also refracts there, so the figure includes the lens.

**Lensing and detail.** Over the checker and stripes, regular glass **blurs the 4 pt checker away completely** and **bends the stripes sharply near the panel's top and bottom edges** (a lens at the rim, about the outer 20 pt: stripes shift sideways and bunch at the edge), which flat greys could not show. Clear glass blurs less and bends less. The bending is the refraction the proposal lists as not reproducible in CSS; its magnitude was not measured here (it needs a displacement map, not pixel levels). Specular rim and edge line: not separable from these samples; unchanged from 2026-11-17 (a 0.5 pt dark line over mid grey). Not measured: the menu bar, the Dock, window chrome and sidebars, a coloured backdrop's edge line, and the Safari, Chromium and Firefox refraction spike.

### Liquid Glass, slice 3 choices (2026-11-29)

**Slice 3 choices.** `Theme.liquidGlass` is built from the Phase 0 fits above: a tint that carries its own alpha in each appearance (light regular 0.52 over #E2E2E2, dark regular 0.56 over #4D4D4D, light clear 0.33 over #DADADA, dark clear 0.29 over #575757), a 9 pt blur and a saturation lift of 1.8 for regular glass (1.3 and 6 pt for clear). **Chosen, not read:** the half-point edge line (black at 25% in light and 35% in dark, the line was seen but its colour cannot be separated from a flat backdrop); the specular rim (a 1 px white inner line along the top, 55% in light and 25% in dark); the tinted default button (the accent at 80%; only the plain glass button was measured); the clear glass's 6 pt blur; the corner radii (window 26, panel 20, menu 12, a field concentric at 6 pt inside a panel, buttons capsules); the solid fallbacks (#EDEDF1 and #2A2A2E, so ink is provable at 4.5:1); the accent (a system-blue depth that white and near-black text sit on) and the chart series (a blue and an orange). **Dark regular glass is approximated** by the best straight line through nine readings of a curve, and the theme's fidelity ledger says so, along with the refraction it cannot draw. Font **(general knowledge)** for Liquid Glass: the system sans, which is SF Pro on an Apple platform; nothing is bundled.

### Liquid Glass, refraction spike (2026-11-29)

An SVG displacement filter used as a `backdrop-filter` (the proposal's decision 1), tried over the detailed backdrop (a 4 px checker and diagonal stripes) with four panels: the theme's blur and saturation, a bare `url(#lens)`, `url(#lens)` with a blur, and a blur with contrast. **Chrome (headless, current):** accepted; a bare lens bends the stripes and leaves the checker sharp, a lens followed by a larger blur shows only the blur, and a lens followed by a 2 px blur bends the stripes near the panel's top and bottom edges as the real glass does, with a moir&eacute; where the real glass blurs the checker away. The displacement field is a hand-made edge ramp; the real lens was not measured. **Firefox 161 (headless):** none of the four backdrop filters drew, including the plain blur; this may be the headless software renderer and is not conclusive. **Safari Technology Preview 27.0: not tested**, because `safaridriver` could not start a Safari session on 2026-11-29 (it timed out finding or launching Safari); Safari is documented not to take an SVG filter as a backdrop filter, so a Safari path would be the theme as it is (blur, saturation, rim lines) with no displacement. The result is the labelled page `gallery/refraction-demo.html`, outside the theme's stylesheet.
