# Design Proposal: the SwiftUI skins gallery app

**Status:** Approved by the owner 2026-11-29 ("let's build the Gallery App"), built (unreleased), 2026-11-29. Not done: a pixel check of the System half (`ImageRenderer` cannot draw it), a signed `.app`. **Master Plan Reference:** Skins; the Liquid Glass proposal's item 7 and the Skins Gallery proposal's "later companion".

## Problem
The web gallery judges the CSS approximation, offline and with generated backdrops only. It cannot show the **real** system material beside ours, and it cannot be judged over a real photograph (photographs are not bundled and cannot be). A macOS app can: `glassEffect` is the real thing, and the owner can pick any picture on their own disk.

## Scope (what it is)
A macOS SwiftUI app, `skins-gallery`, run with `swift run skins-gallery` (no Xcode project). One window, a sidebar and a stage.

1. **Glass compare** (the reason it exists): over a chosen backdrop, a panel, a capsule button and a field drawn twice, side by side: **System** (`glassEffect(.regular` / `.clear`, the real material) and **Ours** (the model's recipe drawn in SwiftUI: the backdrop blurred by `backdropBlur`, lifted by `backdropSaturation`, the tint laid over it, the edge line). Light and dark switch. The ledger's lines sit under the pair.
2. **Backdrops:** nine flat greys, the colour field and the detailed (checker and stripes) backdrop, all drawn; and **Choose a picture**, which opens a file the owner picks. The picture is read from where it is, held in memory only, never copied into the repo or the app, and not remembered between runs.
3. **Theme inspector:** any registered theme: its palette (light and dark) as swatches, and its fidelity ledger when it has one.

## Not in scope
Drawing every skin's controls in SwiftUI (the skins are web and GTK; a SwiftUI skin renderer is its own proposal). Bundling any photograph. A sandboxed, signed, distributable `.app`.

## Design
- **`GlassSpec`** in the core (pure, no UI, tested on any platform): resolves a theme's glass role into numbers for one appearance: tint (red, green, blue, alpha), blur radius, saturation, edge alpha, corner radius, and whether the recipe is glass at all. Both the app and any future emitter read it; the SwiftUI "Ours" view draws from it, so the app cannot drift from the model.
- **`GalleryBackdrop`** in the core (pure): the nine greys' values (0 to 255 in steps of 32, the last 31, as the web gallery), so the app and the page agree.
- **`SkinsGalleryKit`** (library, Apple platforms only, empty elsewhere): the views. **`skins-gallery`** (executable): `@main` app that sets the activation policy and opens the window.
- The compare view is a pure function of (`GlassSpec`, backdrop, appearance), so it renders in a test with `ImageRenderer` for "Ours" (the system material is not drawn by `ImageRenderer`, so the System half is not asserted by pixel).

## Error handling
No throwing API in the core: `GlassSpec.init?` returns nil for a theme or role without glass. The picture picker reports an unreadable or non-image file in the window and keeps the previous backdrop.

## Testing
Strict TDD. `GlassSpecTests`: expected numbers are the Phase 0 fits in `SkinMeasurements.md` (light regular alpha 0.52, tint #E2E2E2; light clear 0.33, #DADADA; blur 9; saturation 1.8), not the theme's output; a theme without glass gives nil; dark differs from light. `GalleryBackdropTests`: nine greys, the endpoints. `SkinsGalleryKit` tests: "Ours" draws (a non-uniform picture) over a striped backdrop, and the view builds for every registered theme without a trap. Gate 0/0.

## Honest limits to state in the app
"Ours" is the web recipe in SwiftUI, so it has no lens either; the real glass bends the backdrop at its rim and "Ours" does not. That difference is the point of the side-by-side, and the app says so.

## Addendum, 2026-11-29: the recipe renderer
The owner saw that the theme pages showed only colours and asked for the elements. `RecipeSurface` (in `SkinsGalleryKit`) draws any `SurfaceRecipe` in SwiftUI, and each theme's page now shows every role and state over a chosen backdrop. Limits: no pulse animation, no shadow spread, whole-pixel edges are as drawn at the display's scale. A pixel-level test per feature against the measured numbers is in `RecipeSurfaceTests`.

## Addendum, 2026-11-30: the pulse and the dock
Owner's look at the running app (Platinum's corners, the per-stripe shadow) is fixed and released in 0.21.0. Then `PulsingSurface` (the pulse breathes between the gel and its peak, still under reduced motion) and `DockView` (shelf, icons drawn from their SVG, the hovered tile magnified from its foot by the theme's number). Limits: no shadow spread; only the hovered tile magnifies (the web's behaviour, not the real Dock's neighbour falloff); the dock's icon size inside a framed OPENSTEP tile and its label size are chosen, not measured.

## Addendum, 2026-11-30: shadow spread
Outer shadows are drawn with spread, offset and blur and all of them (the focus rings were invisible before). The limit "no shadow spread" above no longer holds; inset shadows still ignore spread, no theme uses one.
