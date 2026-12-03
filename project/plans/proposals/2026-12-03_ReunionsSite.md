# Design Proposal: the Princeton 2000 reunions site on DesignTokens

**Status:** Approved by the owner 2026-12-03 with the decisions below. Step 1 done: the `princeton2000` theme is in the package (unreleased). Nothing in the site has been changed yet. **Master Plan Reference:** Phase 2, "Ignite site adopts it" (the first site to do so was justinpurnell.com; this is the second, and the first one many people other than the owner will see).

## Problem
`reunions.princeton2000.org` will be read by the whole class for several years. Its look lives in three unrelated places, none of them the design system, and it sits on top of a framework the owner may leave:

- **Ignite's Swift `Theme` structs** (`Sources/Themes/PrincetonTheme.swift`) hold the accent, the link and hover colours, light and dark.
- **`Sources/Themes/Colors.swift`** holds `princetonOrange` and `princetonBlack`.
- **`Assets/css/theme.css`** (1.4 KB) overrides Bootstrap by hand: `#EE7F2D` nine times, a dark-mode image invert list, and commented-out experiments. **`layout.css`** (1 KB) holds the body font and a `fadeIn` animation written out five times with vendor prefixes. `fonts.css` (13 KB) is the `@font-face` set.
- Under all of it sit `bootstrap.min.css` (232 KB), `ignite-core.min.css` (29 KB) and `bootstrap-icons.min.css` (87 KB).

Found while reading it: the orange is **`#EE7F2D`** on the site, **`#E77500`** in DesignTokens' `Theme.princeton`, and the dark theme adds `#FF9F4D`, `#FFBF7D` and `#CC6B26`, so there are five oranges and no record of which is Princeton's. And the link colour is **2.7 : 1 on white** (`#EE7F2D`; `#E77500` is 3.0 : 1), below the 4.5 : 1 that WCAG AA asks of body-size text. It is 7.6 : 1 on the dark page, so only the light page is at issue.

The owner may move the site to **Ghost** in time. Ghost has its own CMS, Handlebars templates and a theme folder with plain CSS; Ignite is only usable by Swift programmers. So the stylesheet must outlive Ignite: easy to read for someone who is not a Swift programmer, and not welded to Ignite's or Bootstrap's class names.

## What is already there (not rebuilt)
- `Theme.princeton`: Swiss structure with Princeton's accent and eight-colour series, light only. `ThemeCSSEmitter` and `CSSEmitter` already emit custom properties for a theme.
- The justinpurnell.com pattern, which this copies: a generated `tokens.css` (checked in, guarded by a test that it equals a fresh emit), a hand-written `main.css` of about 700 lines that refers only to `var(--…)`, and tests that fail on any colour literal, any undefined variable, any font name, or any literal in the Swift sources.
- The `Tumblr` emitter: precedent for an emitter that produces a *platform's* theme files. A Ghost one would be the same kind of thing.

## Proposal
Two files carry the whole look, and a short document says what the markup must look like.

1. **`tokens.css`, generated, never edited.** From `Theme.princeton`: colours (light, and dark if authored), type roles and scale, spacing, radii. Produced by `swift run design-tokens emit`, checked in, equal to a fresh emit by test.
2. **`site.css`, hand-written, about 250 lines, replacing `theme.css` and `layout.css`.** Sections in a fixed order under a table of contents at the top: *base*, *links and type*, *page and layout*, *navigation*, *banner*, *cards and lists*, *library*, *footer*, *print*, *bridge*. Each rule uses only `var(--…)`. Every non-obvious rule says why in one line. (The two files it replaces total about 130 lines, much of it commented-out experiments and the repeated `fadeIn`; the 250 is an estimate, since it also takes over what Bootstrap overrides are scattered through the page.)
3. **A bridge section at the end of `site.css`** that points Bootstrap's own variables at the tokens (`--bs-body-bg`, `--bs-body-color`, `--bs-link-color`, `--bs-link-hover-color`, `--bs-border-color`, the accordion and dropdown variables). Bootstrap 5.3 is built on these, so Ignite's markup follows the tokens without forking or rebuilding Bootstrap. The bridge is the one part that dies when Bootstrap does, and it is labelled so.
4. **Ignite's Swift `Theme` structs read the tokens.** `PrincetonLightTheme` and `PrincetonDarkTheme` take their accent and link colours from `Theme.princeton` at build time (the site's package depends on `DesignTokens`, as justinpurnell.com's does); `Colors.swift` goes. A test fails on a colour literal in `Sources/`.
5. **`STYLE.md`, one page: the class vocabulary.** Semantic names, e.g. `.site-nav`, `.reunion-banner`, `.page`, `.card`, `.library-entry`. In Ignite the pages carry them with `.class("…")`; in Ghost a template carries the same names. `site.css` styles those names and, where it cannot avoid it, Bootstrap's; it never styles an `ignite-*` class. That list is the contract that makes the CSS portable.

### Ghost
No Ghost work is built now, but nothing here blocks it:
- A Ghost theme's `assets/css/` is the same two files. Ghost's `accent_color` setting arrives as `--ghost-accent-color`; `site.css` can accept it with one line (`--accent: var(--ghost-accent-color, var(--accent))`) so editors can change the accent without touching code.
- Ghost's own components (`kg-` cards, the portal) need a short *ghost* section added to `site.css` at that time.
- **Open question, later:** a `design-tokens emit ghost` target that writes `package.json` (with the custom settings), `default.hbs` and `partials/`, the way the Tumblr emitter writes a Tumblr theme. Worth doing when the migration is decided, not before.
- Content is separate: the library, leadership, events and crew are JSON in `Resources/` and the pages are Swift, so moving them to Ghost is a content migration (Ghost imports JSON and Markdown) that this proposal does not touch.

## Phases (each shippable, each leaves the site working)
| | What | Visible change | Gate |
|---|---|---|---|
| A | Add `tokens.css`; add `site.css` with the bridge; Swift `Theme` reads tokens; remove `theme.css`, `layout.css`, `Colors.swift`. | **None**, by a screenshot comparison of every page before and after (see Testing). The orange is whichever the owner picks in decision 1; if it changes, the change is shown first. | Tests below, screenshot diff, quality gate. |
| B | Fix the link contrast: a text-safe orange as the `link` role, the brighter orange kept for fills and rules. | **Yes, deliberately**: links get darker on the light page. Shown to the owner before it ships. | Contrast test at AA for every text and background pair. |
| C | Dark values: author Princeton's dark palette (open item in the master plan) from the site's own `#FF9F4D` family, measured for contrast, or keep light-only. | Depends on decision 4. | Validator, contrast. |
| D | Drop Bootstrap and the bridge when the site leaves it (the Ghost move, or earlier if wanted). | Needs its own review. | Not scheduled. |

## Error handling
- A stale `tokens.css`, a colour literal, a font name or an undefined variable **fails a test**; there is no runtime error path in a static site.
- `deploy.sh` runs the token check before it builds, and refuses to deploy on failure. (Not yet checked: what `deploy.sh` already refuses on; read it in full before adding to it.)
- The generated file is the only one the emitter writes, so it cannot overwrite `site.css`.

## Testing
Strict TDD, in the site's test target, mirroring justinpurnell.com's `DesignTokensTests`:
- `tokens.css` equals `CSSEmitter` output for `Theme.princeton`.
- `site.css` has no colour literal (`#…`, `rgb(`, `hsl(`), no font family name outside a `var(--font-…)`, no `@font-face`, and uses only variables that `tokens.css` or Bootstrap defines.
- `site.css` has no `ignite-` selector (the portability rule) and no vendor-prefixed `@keyframes` (the five copies of `fadeIn` become one).
- Swift sources hold no colour literals.
- **Screenshot comparison, Phase A:** build the site before and after, render the home page, the library, the leadership page, a letter and the registration page at 390, 820 and 1280 px, light and dark, in headless Chrome, and compare pixel for pixel (tolerance stated, differences listed). The "before" build is made first and kept outside the repo.
- Contrast: every text-on-background pair the stylesheet uses, computed from the tokens, at least 4.5 : 1 (3 : 1 for large text) in each appearance.
- Mutation checks as in the rest of the project: change a token, a rule, a selector; the tests must fail.

## Performance
Replacing `theme.css` and `layout.css` with `tokens.css` plus `site.css` adds the tokens (justinpurnell.com's is 199 lines) and removes about 2.4 KB; both are cached and the difference is small either way. Bootstrap's 350 KB stays until Phase D, which is where the real saving is (the page needs a small part of it). The fonts are unchanged.

## Not in scope
Changing the site's content or structure; replacing Bootstrap before Phase D; building the Ghost theme or the Ghost emitter; bundling or changing any font; the deploy flow beyond the one added check.

## Decisions (owner, 2026-12-03)
1. **Orange:** `#EE7F2D` stays: the logo graphic needs the lighter orange to be seen. This is not `Theme.princeton`: it is a **new theme, `princeton2000`**, which may rework colours slightly (accessibility mistakes only, for now) and is the class's theme for charts and other digital work as well as the site.
2. **Link contrast:** fixed in Phase B. (The theme carries the text-safe `link` now; Phase A keeps the brand orange for links through the `accent` and `accentHover` tokens so the site looks as it does.)
3. **Where the CSS lives:** the site's `Assets/css/`, the Ignite convention.
4. **Dark mode:** wanted, authored in the theme (done: the site's own dark values, and dark series and ramps authored for its `#212529` page).
5. **Staging first:** yes, `staging.princeton2000.org` through `deploy.sh --stage-only`.
6. **Fidelity:** for now the site must look as it does today, using the theme approach. Phase A is judged by the before and after screenshots.

## Step 1 as built (2026-12-03)
`Theme.princeton2000` (registered after `princeton`): the site's light and dark neutrals read from its live `[data-bs-theme]` blocks (ink `#212529` / `#DEE2E6`, page `#FFFFFF` / `#212529`, surface `#F8F9FA` / `#2B3035`, rule `#DEE2E6` / `#495057`), the accent `#EE7F2D` / `#FF9F4D`, extras `accentHover`, `linkHover` and `secondary`, a text-safe `link` (`#B1530E`, 5.11:1; dark `#FF9F4D`), eight series with authored dark values, grey-to-orange ramps with dark versions for the site's page, and the site's type (Libre Franklin 16 px at 1.15 for text, TAY Lennon for headings and display). The ledger holds the 18 findings the validator makes (the site's own light marks under 3:1, inherited ramp end, the dark orange outside the band, two colour-vision pairs). Tests: `Princeton2000ThemeTests`.
