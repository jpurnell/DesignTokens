# Print tokens

Design for paper: physical units, inks that stay legible on white paper and in grayscale, a type scale in points, a page grid,
bleed, and the numbers an image needs.

## Overview

``PrintTokens`` is derived from a ``Theme``, not stored in one. `Theme`'s wire format is strict and every generated file is
compared byte for byte, so print adds no field to ``Theme`` or ``Structure``: ``PrintTokens/make(for:overrides:)`` reads the
theme's face, weights, accent, status colours and series, and a ``PrintOverrides`` table pins anything a house style must set
differently. The same input gives the same tokens.

```swift
let tokens = try PrintTokens.make(for: .swiss)
let grid = tokens.grid(for: .a4)                                  // 12 columns, 54 pt margins, 16 pt gutter
let width = tokens.images.sizes["half"]?.width(on: .a4, grid: grid, bleed: tokens.bleed.bleed, bleedOn: false)   // 235.64 pt, 3.273 in
let dpi = tokens.images.effectiveDPI(pixels: 1200, widthPoints: width ?? 0)               // 366.7
```

The package holds data and guarantees; the print kit holds the mechanism (paper, pagination, templates) and maps these values to
its own types in an adapter. The kit does not depend on this package.

## Units and paper classes

The point is the unit throughout. ``PrintUnits`` converts exactly: 1 in is 72 pt and 1 mm is 72 / 25.4 pt.

Three paper classes, decided by a sheet's short edge, choose the type scale, the grid and the hairline: ``PaperClassName/compact``
(under 7 in: A5), ``PaperClassName/standard`` (7 in up to 10 in: Letter, A4, Legal) and ``PaperClassName/large`` (10 in and over:
A3, Tabloid). ``PerClass`` holds one value for each; ``PrintPaperSize`` has the usual sheets in points.

| Class | Columns | Margins | Body | Caption | Hairline |
|---|---|---|---|---|---|
| compact | 6 | 36 pt | 10 pt | 8 pt | 1 pt |
| standard | 12 | 54 pt | 10.5 pt | 8.5 pt | 0.5 pt |
| large | 12 | 72 pt | 12 pt | 10 pt | 1 pt |

The gutter is the screen grid's 16 pt. A column is `(content - (columns - 1) * gutter) / columns`, and ``PrintPageGridTokens/span(_:on:)``
is `n * column + (n - 1) * gutter`: on A4, six of twelve columns is 235.64 pt. The baseline unit is the body leading of the class,
rounded to half a point. Nothing is set under 8 pt (``PrintTypeScale/minimumSize``) and no rule is drawn under 0.5 pt
(``PrintRules/minimumDrawn``), below which a laser printer drops the line.

## Inks and contrast

``PrintInks`` holds paper-safe inks: white paper, and text, secondary text, rule, fill, accent, status and series colours that are
derived from the theme and then moved, in linear light so the hue stays, until their pairs hold:

| Pair | Needs |
|---|---|
| text on paper | 7:1 |
| secondary text on paper, text and secondary text on a fill, accent on paper and fill, status on paper and on its tint, caption on the scrim | 4.5:1 |
| rule on paper, each series on paper | 3:1 |
| each series and the next | 1.5:1, so two neighbours stay two in grayscale |
| a fill's total ink (naive CMYK) | at most 240% |

``PrintTokens/pairs`` lists every one (``ContrastPair``), and ``PrintTokens/pairs(in:)`` measures them on either ink mode. In
``PrintInkMode/grayscale`` each ink is replaced by the grey with the same Rec. 709 luminance, and the same pairs must hold:
a hue that carried a distinction is gone, so a status is never colour alone, and a series further than a neighbour apart is told
apart by a direct label. ``PrintTokenValidator/check(_:)`` returns every pair that falls short, in both modes, and
`PrintTokens.make` throws ``PrintTokenError`` rather than return tokens that do.

Colour is sRGB. There is no CMYK conversion or PDF/X; the inks avoid saturated fills so a naive conversion stays sane.

## Images

``ImageTokens`` holds what a figure needs, as plain numbers:

- **Aspect ratios**, width over height: `square` 1:1, `standard` 4:3, `photo` 3:2, `wide` 16:9, `banner` 2:1, `portrait` 3:4,
  `portraitPhoto` 2:3, `paper` 1:root two (the A series), `paperLandscape` and `letter`.
- **Sizes in grid columns**, never in points, so one token serves A5 and Tabloid: `thumbnail` 2 of 12, `inline` 4, `half` 6,
  `twoThirds` 8, `full` 12 (at most 60% of the content height), `fullBleed` (the page and the bleed) and `hero` (the page and
  the bleed when bleed is on, at most 45% of the page height). On the 6 column compact grid the same token is half as many columns.
- **Positions** `leading`, `trailing`, `top`, `bottom`, `centred`, `fullBleed` and `margin`, which needs a 1.5 in margin and falls
  back to `trailing` otherwise.
- **Fit and crop**: `fill` crops to the slot around a focal point, `fit` shows the whole image, never a stretch. A `fill` may remove
  at most 35% of the image area (``ImageTokens/cropFraction(imageAspect:slotAspect:)``); beyond that the mode is
  ``ImageFitDecision/fitInsteadOfFill``, and ``ImageTokens/cropWindow(imageAspect:slotAspect:focal:)`` never discards the focal
  point.
- **Resolution**: downsample to 300 dpi, accept down to 150, and below that act as ``MinimumDPIAction`` says (`draw` by default).
- **Captions**: below, beside or overlay; an overlay needs the scrim; nothing under 8 pt.

A 6000 pixel image in a `half` slot on A4 is 1833 dpi and is downsampled to 982 pixels; 1200 pixels is 367 dpi and is drawn as
it is; 600 pixels is 183 dpi, a note; 400 pixels is 122 dpi, under the minimum.

## Bleed

``PrintBleedTokens`` is geometry: a 3 mm bleed, 5 mm crop marks starting 3 mm from the trim, drawn in black. ``PrintBleedTokens/boxes(trimWidth:trimHeight:cropMarks:)``
gives the media, bleed and trim boxes of a sheet.

## Output

``PrintTokensEmitter`` writes the tokens as JSON (with the grayscale inks beside the colour ones) and as CSS custom properties
with `@page` margins. ``Generator`` does not run it, so no file in `Generated/` changes.

## Topics

### Tokens

- ``PrintTokens``
- ``PrintOverrides``
- ``PrintInks``
- ``PrintTypeScale``
- ``PrintPageGridTokens``
- ``ImageTokens``

### Checking

- ``ContrastPair``
- ``PrintTokenValidator``
- ``PrintTokenError``
