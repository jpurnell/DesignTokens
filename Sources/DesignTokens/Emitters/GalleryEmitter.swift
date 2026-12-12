#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The skins gallery: one static page that shows every theme, generated from ``Theme/all`` so it cannot drift from them.
///
/// This is the first slice: the page's shell. It links every theme's stylesheet and `components.css`, lets you switch theme (the choice
/// is kept in the URL hash, so a link names a view), and shows one components scene under the selected theme. The role-by-state
/// matrix, the forced states, the composed skin scenes, backdrops, scale and appearance controls are later slices.
///
/// The page's own chrome is neutral (`gallery.css` never names a theme); the only themed element is the stage, which carries
/// `data-theme-name`, so the page exercises the same scoping contract a consumer uses. All links are relative and the script is plain
/// ES2020 with no modules, so the page opens from `file://` and from any static path. It loads nothing from the network.
///
/// ```swift
/// let files = try GalleryEmitter.emit()   // gallery/index.html, gallery/gallery.css, gallery/gallery.js
/// ```
public enum GalleryEmitter {
    /// The gallery's three files, as paths relative to the output directory.
    ///
    /// The switcher lists the themes that define surfaces (the skins) first, then the rest in the order given.
    ///
    /// - Parameter themes: The themes to show; their stylesheets are linked as `../themes/<id>.css`, so they must be written beside it.
    /// - Throws: ``ThemeEmitError/invalidID(_:)`` for a theme whose id is not a slug.
    public static func emit(themes: [Theme] = Theme.all) throws -> [GeneratedFile] {
        for theme in themes { try ThemeIdentity.requireValidID(of: theme) }
        let ordered = themes.filter { $0.surfaces != nil } + themes.filter { $0.surfaces == nil }
        var files = [
            GeneratedFile(path: "gallery/index.html", contents: try page(ordered)),
            GeneratedFile(path: "gallery/gallery.css", contents: stylesheet),
            GeneratedFile(path: "gallery/gallery.js", contents: script),
            GeneratedFile(path: "gallery/refraction-demo.html", contents: GlassRefractionDemo.page()),
        ]
        files.append(GeneratedFile(path: "gallery/states/components.css", contents: ComponentsCSSEmitter.emitForcingStates()))
        for theme in ordered where theme.surfaces != nil {
            files.append(GeneratedFile(path: "gallery/states/\(theme.id).css", contents: try ThemeCSSEmitter.emitForcingStates(theme)))
        }
        return files
    }

    // MARK: The page

    private static func page(_ themes: [Theme]) throws -> String {
        let first = themes.first?.id ?? ""
        let skinScenes = try themes.compactMap { theme -> String? in
            guard let scene = try GalleryScenes.skinScene(for: theme) else { return nil }
            return "<section class=\"skin-scene\" data-skin-scene=\"\(theme.id)\"\(theme.id == first ? "" : " hidden")>\n\(scene)\n</section>"
        }.joined(separator: "\n")
        let links = themes.map { theme in
            var link = "<link rel=\"stylesheet\" href=\"../themes/\(theme.id).css\">"
            // the forced copy loads after the theme's own, so it wins ties at equal specificity
            if theme.surfaces != nil { link += "\n<link rel=\"stylesheet\" href=\"states/\(theme.id).css\">" }
            return link
        }.joined(separator: "\n")
        let states = [("rest", "Rest"), ("hover", "Hover"), ("active", "Pressed"), ("focus", "Focus"), ("disabled", "Disabled")].map {
            "<button type=\"button\" class=\"switch__option\" data-state=\"\($0.0)\" aria-pressed=\"\($0.0 == "rest" ? "true" : "false")\">\($0.1)</button>"
        }.joined(separator: "\n      ")
        let buttons = themes.map { theme in
            // a skin whose recipes are drawn at any scale (Water) says so, so the scale note does not tell its reader the skins are drawn for whole scales
            let free = theme.surfaces?.recipes.values.contains { $0.values.contains { $0.scale == .free } } == true
            let policy = free ? " data-scale-policy=\"free\"" : ""
            return "<button type=\"button\" class=\"switch__option\" data-theme=\"\(theme.id)\" data-appearances=\"\(theme.appearances.rawValue)\"\(policy) aria-pressed=\"false\">\(escape(ThemeIdentity.displayText(theme.name)))</button>"
        }.joined(separator: "\n      ")
        let scales = [("1", "1x"), ("1.5", "1.5x"), ("2", "2x"), ("3", "3x")].map { value, label in
            let title = value == "1.5"
                ? " title=\"A fractional scale: a one-pixel edge lands between device pixels and blurs. This is why the pixel skins are drawn for whole scales; a free-scale skin such as Water is not affected.\""
                : ""
            return "<button type=\"button\" class=\"switch__option\" data-scale=\"\(value)\" aria-pressed=\"\(value == "1" ? "true" : "false")\"\(title)>\(label)</button>"
        }.joined(separator: "\n      ")
        let appearances = [("system", "System"), ("light", "Light"), ("dark", "Dark")].map {
            "<button type=\"button\" class=\"switch__option\" data-appearance=\"\($0.0)\" aria-pressed=\"\($0.0 == "system" ? "true" : "false")\">\($0.1)</button>"
        }.joined(separator: "\n      ")
        let greys = (0..<9).map { index -> String in
            let hex = greyHex(index)
            return "<button type=\"button\" class=\"switch__option switch__swatch\" data-backdrop=\"grey\(index)\" aria-pressed=\"false\" title=\"Grey \(index + 1) of 9: #\(hex)\(hex)\(hex)\" style=\"--swatch: #\(hex)\(hex)\(hex)\"><span class=\"visually-hidden\">Grey \(index + 1)</span></button>"
        }.joined(separator: "\n      ")
        let backdrops = "<button type=\"button\" class=\"switch__option\" data-backdrop=\"own\" aria-pressed=\"true\">Own desktop</button>\n      \(greys)\n      "
            + "<button type=\"button\" class=\"switch__option\" data-backdrop=\"gradient\" aria-pressed=\"false\">Gradient</button>\n      "
            + "<button type=\"button\" class=\"switch__option\" data-backdrop=\"pattern\" aria-pressed=\"false\">Pattern</button>\n      "
            + "<button type=\"button\" class=\"switch__option\" data-backdrop=\"colour\" aria-pressed=\"false\" title=\"Nine saturated colours, side by side\">Colour</button>\n      "
            + "<button type=\"button\" class=\"switch__option\" data-backdrop=\"detail\" aria-pressed=\"false\" title=\"A fine checker and diagonal stripes: what glass blurs and bends\">Detail</button>"
        return """
        <!doctype html>
        <html lang="en">
        <head>
        <meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>Skins gallery</title>
        <!-- Generated by design-tokens. Do not edit. DesignTokens \(DesignTokens.version) -->
        <link rel="stylesheet" href="gallery.css">
        <link rel="stylesheet" href="../components.css">
        <link rel="stylesheet" href="states/components.css">
        \(links)
        </head>
        <body>
        <header class="frame">
          <h1 class="frame__title">Skins gallery</h1>
          <a class="frame__link" href="refraction-demo.html" title="An experiment for Chromium: glass with a lens">Refraction demo (Chromium only)</a>
          <nav class="switch" aria-label="Theme">
              \(buttons)
          </nav>
          <nav class="switch" aria-label="Hold every control in a state">
              \(states)
          </nav>
          <nav class="switch" aria-label="Backdrop behind the stage">
              \(backdrops)
          </nav>
          <nav class="switch" aria-label="Scale">
              \(scales)
          </nav>
          <nav class="switch" aria-label="Appearance of the stage">
              \(appearances)
          </nav>
          <nav class="switch" aria-label="What the reader asks of translucency and contrast">
              <button type="button" class="switch__option" data-transparency aria-pressed="false" title="Reduce transparency: a glass skin shows its solid fallback">Reduce transparency</button>
              <button type="button" class="switch__option" data-contrast-toggle aria-pressed="false" title="Increase contrast: a glass skin draws a whole-pixel line">More contrast</button>
          </nav>
          <p class="frame__note" data-scale-note aria-live="polite"></p>
          <p class="frame__note" data-appearance-note aria-live="polite"></p>
          <p class="frame__note" data-font-note>Typefaces are the ones your browser can use: Chrome uses the fonts installed on your device, Safari only the ones that come with the system. Each theme names its own face first and the system face behind it. The gallery itself bundles no font; a site that hosts it may serve some.</p>
        </header>
        <main>
          <div class="stage" data-theme-name="\(first)">
        \(GalleryScenes.sharedScene)
        \(skinScenes)
          </div>
        </main>
        <script src="gallery.js"></script>
        </body>
        </html>

        """
    }

    // MARK: The script and the page's own stylesheet

    private static let script = """
        /* Generated by design-tokens. Do not edit. */
        (function () {
          'use strict';
          var stage = document.querySelector('.stage');
          var themeOptions = Array.prototype.slice.call(document.querySelectorAll('[data-theme]'));
          var stateOptions = Array.prototype.slice.call(document.querySelectorAll('[data-state]'));
          var FORCED = { hover: 'dt-force-hover', active: 'dt-force-active', focus: 'dt-force-focus', disabled: 'dt-force-disabled' };
          var CONTROLS = 'button, input, select, textarea, a, summary, th';
          var backdropOptions = Array.prototype.slice.call(document.querySelectorAll('[data-backdrop]'));
          var scaleOptions = Array.prototype.slice.call(document.querySelectorAll('[data-scale]'));
          var appearanceOptions = Array.prototype.slice.call(document.querySelectorAll('[data-appearance]'));
          var scaleNote = document.querySelector('[data-scale-note]');
          var appearanceNote = document.querySelector('[data-appearance-note]');
          var zoomSupported = 'zoom' in document.documentElement.style;
          var transparencyOption = document.querySelector('[data-transparency]');
          var contrastOption = document.querySelector('[data-contrast-toggle]');
          var current = { theme: '', state: 'rest', backdrop: 'own', scale: '1', appearance: 'system', transparency: false, contrast: false };
          function known(options, attribute, value) {
            return options.some(function (option) { return option.getAttribute(attribute) === value; });
          }
          function mark(options, attribute, value) {
            options.forEach(function (option) {
              option.setAttribute('aria-pressed', option.getAttribute(attribute) === value ? 'true' : 'false');
            });
          }
          function selectTheme(id) {
            if (!known(themeOptions, 'data-theme', id)) { id = themeOptions.length ? themeOptions[0].getAttribute('data-theme') : ''; }
            current.theme = id;
            stage.setAttribute('data-theme-name', id);
            Array.prototype.forEach.call(document.querySelectorAll('[data-skin-scene]'), function (scene) {
              scene.hidden = scene.getAttribute('data-skin-scene') !== id;
            });
            mark(themeOptions, 'data-theme', id);
            if (typeof describeAppearance === 'function') { describeAppearance(); }
            if (typeof describeScale === 'function') { describeScale(); }
          }
          function selectState(state) {
            if (!known(stateOptions, 'data-state', state)) { state = 'rest'; }
            current.state = state;
            Array.prototype.forEach.call(stage.querySelectorAll(CONTROLS), function (control) {
              Object.keys(FORCED).forEach(function (name) { control.classList.remove(FORCED[name]); });
              if (FORCED[state]) { control.classList.add(FORCED[state]); }
            });
            mark(stateOptions, 'data-state', state);
          }
          function selectBackdrop(backdrop) {
            if (!known(backdropOptions, 'data-backdrop', backdrop)) { backdrop = 'own'; }
            current.backdrop = backdrop;
            if (backdrop === 'own') { stage.removeAttribute('data-backdrop'); } else { stage.setAttribute('data-backdrop', backdrop); }
            mark(backdropOptions, 'data-backdrop', backdrop);
          }
          function describeScale() {
            var factor = parseFloat(current.scale) * (window.devicePixelRatio || 1);
            var whole = Math.abs(factor - Math.round(factor)) < 0.001;
            if (!zoomSupported && current.scale !== '1') {
              scaleNote.textContent = 'This browser has no CSS zoom, so the scale control does nothing here.';
              return;
            }
            var themeButton = document.querySelector('[data-theme="' + current.theme + '"]');
            if (themeButton && themeButton.getAttribute('data-scale-policy') === 'free' && !whole) {
              scaleNote.textContent = 'This skin scales freely: its stripes and edges are filtered, so a fractional scale is a smooth zoom, not a blur.';
              return;
            }
            scaleNote.textContent = current.scale === '1' && whole && (window.devicePixelRatio || 1) === 1 ? '' :
              'One skin pixel covers ' + (Math.round(factor * 100) / 100) + ' device pixels' +
              (whole ? ': a whole number, so edges stay sharp.' : ': not a whole number, so one-pixel edges blur.');
          }
          function selectScale(scale) {
            if (!known(scaleOptions, 'data-scale', scale)) { scale = '1'; }
            current.scale = scale;
            if (scale === '1') { stage.removeAttribute('data-scale'); } else { stage.setAttribute('data-scale', scale); }
            mark(scaleOptions, 'data-scale', scale);
            describeScale();
          }
          function describeAppearance() {
            var button = document.querySelector('[data-theme="' + current.theme + '"]');
            var has = button ? button.getAttribute('data-appearances') : 'both';
            appearanceNote.textContent = has === 'both' || current.appearance === 'system' ? '' :
              (has === 'lightOnly' ? 'This theme has only a light appearance, so Light and Dark look the same.' :
                'This theme has only a dark appearance, so Light and Dark look the same.');
          }
          function selectAppearance(appearance) {
            if (!known(appearanceOptions, 'data-appearance', appearance)) { appearance = 'system'; }
            current.appearance = appearance;
            if (appearance === 'system') { stage.removeAttribute('data-theme'); } else { stage.setAttribute('data-theme', appearance); }
            mark(appearanceOptions, 'data-appearance', appearance);
            describeAppearance();
          }
          // a media query cannot be pinned from a page, so a glass skin's stylesheet also answers to these two attributes on the stage
          function selectTransparency(on) {
            current.transparency = on;
            if (on) { stage.setAttribute('data-reduced-transparency', ''); } else { stage.removeAttribute('data-reduced-transparency'); }
            transparencyOption.setAttribute('aria-pressed', on ? 'true' : 'false');
          }
          function selectContrast(on) {
            current.contrast = on;
            if (on) { stage.setAttribute('data-contrast', 'more'); } else { stage.removeAttribute('data-contrast'); }
            contrastOption.setAttribute('aria-pressed', on ? 'true' : 'false');
          }
          function fromHash() {
            var theme = /(?:^|[#&])theme=([a-z0-9_+-]+)/.exec(location.hash);
            var state = /(?:^|[#&])state=([a-z]+)/.exec(location.hash);
            selectTheme(theme ? theme[1] : stage.getAttribute('data-theme-name'));
            var backdrop = /(?:^|[#&])backdrop=([a-z0-9]+)/.exec(location.hash);
            selectState(state ? state[1] : 'rest');
            selectBackdrop(backdrop ? backdrop[1] : 'own');
            var scale = /(?:^|[#&])scale=([0-9.]+)/.exec(location.hash);
            var appearance = /(?:^|[#&])appearance=([a-z]+)/.exec(location.hash);
            selectScale(scale ? scale[1] : '1');
            selectAppearance(appearance ? appearance[1] : 'system');
            selectTransparency(/(?:^|[#&])transparency=reduced/.test(location.hash));
            selectContrast(/(?:^|[#&])contrast=more/.test(location.hash));
          }
          function toHash() {
            location.hash = 'theme=' + current.theme + (current.state === 'rest' ? '' : '&state=' + current.state)
              + (current.backdrop === 'own' ? '' : '&backdrop=' + current.backdrop)
              + (current.scale === '1' ? '' : '&scale=' + current.scale)
              + (current.appearance === 'system' ? '' : '&appearance=' + current.appearance)
              + (current.transparency ? '&transparency=reduced' : '') + (current.contrast ? '&contrast=more' : '');
          }
          themeOptions.forEach(function (option) {
            option.addEventListener('click', function () { selectTheme(option.getAttribute('data-theme')); toHash(); });
          });
          stateOptions.forEach(function (option) {
            option.addEventListener('click', function () { selectState(option.getAttribute('data-state')); toHash(); });
          });
          backdropOptions.forEach(function (option) {
            option.addEventListener('click', function () { selectBackdrop(option.getAttribute('data-backdrop')); toHash(); });
          });
          scaleOptions.forEach(function (option) {
            option.addEventListener('click', function () { selectScale(option.getAttribute('data-scale')); toHash(); });
          });
          appearanceOptions.forEach(function (option) {
            option.addEventListener('click', function () { selectAppearance(option.getAttribute('data-appearance')); toHash(); });
          });
          transparencyOption.addEventListener('click', function () { selectTransparency(!current.transparency); toHash(); });
          contrastOption.addEventListener('click', function () { selectContrast(!current.contrast); toHash(); });
          window.addEventListener('hashchange', fromHash);
          fromHash();
        })();

        """

    private static let stylesheet = """
        /* Generated by design-tokens. Do not edit. The gallery's own chrome: neutral, never themed. */
        :root { color-scheme: light dark; --g-ink: CanvasText; --g-paper: Canvas; --g-rule: GrayText; }
        * { box-sizing: border-box; }
        body { margin: 0; font: 14px/1.4 system-ui, sans-serif; color: var(--g-ink); background: var(--g-paper); }
        .frame { display: flex; flex-wrap: wrap; align-items: baseline; gap: 12px 24px; padding: 12px 16px; border-bottom: 1px solid var(--g-rule); }
        .frame__title { margin: 0; font-size: 16px; font-weight: 600; }
        .switch { display: flex; flex-wrap: wrap; gap: 6px; }
        .switch__option { font: inherit; color: inherit; background: transparent; border: 1px solid var(--g-rule); border-radius: 6px; padding: 4px 10px; cursor: pointer; }
        .switch__option[aria-pressed="true"] { background: Highlight; color: HighlightText; border-color: Highlight; }
        .switch__option:focus-visible { outline: 2px solid Highlight; outline-offset: 2px; }
        main { padding: 16px; }
        .stage { padding: 16px; border: 1px solid var(--g-rule); border-radius: 8px; overflow: auto; }
        .stage .dt-table + .dt-cards { margin-block-start: var(--card-gap, 16px); }
        .switch__swatch { inline-size: 26px; block-size: 26px; padding: 0; background: var(--swatch); }
        .switch__swatch[aria-pressed="true"] { outline: 3px solid Highlight; outline-offset: 2px; }
        .visually-hidden { position: absolute; inline-size: 1px; block-size: 1px; overflow: hidden; clip-path: inset(50%); white-space: nowrap; }
        .stage, .stage * { transition: none !important; animation: none !important; }
        .frame__note { margin: 0; font-size: 12px; opacity: 0.85; flex-basis: 100%; }
        .frame__note:empty { display: none; }
        .stage[data-scale="1.5"] { zoom: 1.5; }
        .stage[data-scale="2"] { zoom: 2; }
        .stage[data-scale="3"] { zoom: 3; }
        .stage[data-backdrop="grey0"] { background: #000000; }
        .stage[data-backdrop="grey1"] { background: #202020; }
        .stage[data-backdrop="grey2"] { background: #404040; }
        .stage[data-backdrop="grey3"] { background: #606060; }
        .stage[data-backdrop="grey4"] { background: #808080; }
        .stage[data-backdrop="grey5"] { background: #A0A0A0; }
        .stage[data-backdrop="grey6"] { background: #C0C0C0; }
        .stage[data-backdrop="grey7"] { background: #E0E0E0; }
        .stage[data-backdrop="grey8"] { background: #FFFFFF; }
        .stage[data-backdrop="gradient"] { background: linear-gradient(135deg, #ff5f6d 0%, #ffc371 30%, #47c1bf 65%, #3a6ea5 100%); }
        .stage[data-backdrop="pattern"] { background: radial-gradient(circle at 18% 28%, #f6d365 0, transparent 38%), radial-gradient(circle at 78% 22%, #84fab0 0, transparent 42%), radial-gradient(circle at 58% 82%, #fa709a 0, transparent 46%), repeating-conic-gradient(#2b2b33 0 25%, #3c3c47 0 50%) 0 0 / 28px 28px; }
        .stage[data-backdrop="colour"] { background: linear-gradient(90deg, #eb4c46 0 11.1%, #f09343 0 22.2%, #f7ce46 0 33.3%, #65c466 0 44.4%, #56bde4 0 55.5%, #3b86f7 0 66.6%, #bb3ed9 0 77.7%, #ea33f7 0 88.8%, #774323 0); }
        .stage[data-backdrop="detail"] { background: repeating-linear-gradient(110deg, #e8453c 0 12px, transparent 12px 80px, #2f6bf2 80px 92px, transparent 92px 160px), repeating-conic-gradient(#000 0 25%, #fff 0 50%) 0 0 / 8px 8px; }
        .skin-scene { margin-block-start: 24px; display: grid; gap: 24px; }
        .skin-scene__row { display: flex; flex-wrap: wrap; gap: 24px; align-items: flex-start; }
        .skin-scene__caption { display: inline-block; margin: 0 0 6px; padding: 2px 6px; border-radius: 4px; font: 12px/1.3 system-ui, sans-serif; background: Canvas; color: CanvasText; }
        .skin-window { inline-size: 320px; display: flex; flex-direction: column; }
        .skin-window__body { display: grid; grid-template-columns: 1fr auto; grid-template-rows: 1fr auto; block-size: 150px; }
        .skin-window__content { padding: 8px; overflow: hidden; }
        .skin-window__corner { }
        .skin-menus { display: flex; flex-direction: column; align-items: flex-start; gap: 0; inline-size: 320px; }
        .skin-dock { display: flex; gap: 8px; align-items: flex-end; }
        .skin-icons { display: flex; flex-wrap: wrap; gap: 12px; }
        .skin-dock__icon { display: block; inline-size: 100%; block-size: 100%; }
        .provenance__wrap { max-inline-size: 70ch; }
        .provenance { margin: 0; padding: 8px 12px 8px 28px; background: Canvas; color: CanvasText; border-radius: 6px; font: 12px/1.45 system-ui, sans-serif; }
        .provenance li { margin: 4px 0; }
        .fidelity-ledger { margin: 0; padding: 8px 12px 8px 28px; background: Canvas; color: CanvasText; border-radius: 6px; font: 12px/1.45 system-ui, sans-serif; max-inline-size: 70ch; }
        .fidelity-ledger li { margin: 4px 0; }
        .matrix__wrap { overflow-x: auto; max-inline-size: 100%; }
        .matrix { border-collapse: separate; border-spacing: 6px; }
        .matrix th, .matrix td { padding: 4px 6px; vertical-align: middle; text-align: start; font: 12px/1.3 system-ui, sans-serif; background: Canvas; color: CanvasText; border-radius: 4px; }
        .matrix td { min-inline-size: 90px; }
        .matrix__gap { opacity: 0.5; text-align: center; }
        .matrix__note { font-style: italic; opacity: 0.8; }
        .matrix__desktop { inline-size: 90px; min-block-size: 36px; padding: 4px; }
        .matrix .dt-page, .matrix .dt-card { inline-size: 110px; min-block-size: 36px; padding: 4px; }
        .matrix .dt-titlebar { inline-size: 140px; }
        .matrix .dt-scrollbar { inline-size: 120px; }
        .matrix .dt-menubar, .matrix .dt-menu { inline-size: 110px; }

        """

    /// Grey `index` of nine, as two hex digits: 00, 20, 40, 60, 80, A0, C0, E0, then FF (the last step is 31 where the others are 32,
    /// because 255 does not divide by 8).
    private static func greyHex(_ index: Int) -> String {
        let value = index == 8 ? 255 : index * 32
        let digits = Array("0123456789ABCDEF")
        return String([digits[value / 16], digits[value % 16]])
    }

    private static func escape(_ text: String) -> String {
        text.replacingAll("&", with: "&amp;").replacingAll("<", with: "&lt;")
            .replacingAll(">", with: "&gt;").replacingAll("\"", with: "&quot;")
    }
}
