#if canImport(FoundationEssentials)
import FoundationEssentials
#else
import Foundation
#endif

/// The scenes the skins gallery shows under a theme: one shared components scene, and for a skin a scene of its window, menus,
/// scroll bars and dock, built from what the theme defines.
///
/// A skin scene is generated from the model, not written by hand: a part appears only when the theme has it (a title bar when it places
/// window controls and has a title-bar recipe, scroll bars when it has ``ScrollBarMetrics``, menus when it has ``MenuMetrics``, a dock
/// when it has ``DockMetrics``). A theme that lacks a part simply does not show it, so a gap is visible rather than papered over. The
/// markup uses only classes the theme's stylesheet writes, which a test checks per theme.
enum GalleryScenes {
    /// The components scene: one of each shared component, built only from classes `components.css` documents.
/// The components scene: one of each shared component, built only from classes `components.css` documents.
static let sharedScene = """
    <div class="dt-page">
      <header class="dt-header">
        <div class="dt-header__title"><h2 class="dt-title">Components</h2></div>
        <div class="dt-header__aside"><span class="dt-caption">the same markup in every theme</span></div>
      </header>
      <section class="dt-section">
        <h3 class="dt-section__heading">Buttons and form</h3>
        <div class="dt-actions">
          <button type="button" class="dt-button dt-button--primary">Primary</button>
          <button type="button" class="dt-button">Default</button>
          <button type="button" class="dt-button dt-button--destructive">Destructive</button>
          <button type="button" class="dt-button" disabled>Disabled</button>
        </div>
        <div class="dt-form">
          <div class="dt-field">
            <label class="dt-field__label" for="g-name">Name</label>
            <input class="dt-input" id="g-name" type="text" value="Ada Lovelace">
          </div>
          <div class="dt-field">
            <label class="dt-field__label" for="g-kind">Kind</label>
            <select class="dt-select" id="g-kind"><option>Window</option><option>Menu</option></select>
          </div>
          <div class="dt-field">
            <label class="dt-field__label" for="g-note">Note</label>
            <textarea class="dt-textarea" id="g-note" rows="2">Text that wraps.</textarea>
          </div>
          <label class="dt-checkline"><input class="dt-check" type="checkbox" checked> Keep me signed in</label>
          <div class="dt-segmented" role="radiogroup" aria-label="View">
            <button type="button" class="dt-segmented__option" role="radio" aria-checked="true">List</button>
            <button type="button" class="dt-segmented__option" role="radio" aria-checked="false">Grid</button>
          </div>
        </div>
      </section>
      <section class="dt-section">
        <h3 class="dt-section__heading">Status</h3>
        <p>
          <span class="dt-chip dt-chip--success">Success</span>
          <span class="dt-chip dt-chip--caution">Caution</span>
          <span class="dt-chip dt-chip--warning">Warning</span>
          <span class="dt-chip dt-chip--destructive">Destructive</span>
          <span class="dt-chip dt-chip--neutral">Neutral</span>
        </p>
        <div class="dt-banner dt-banner--caution"><div class="dt-banner__head">A banner holds text and a <a class="dt-link" href="#">link</a>.</div></div>
        <div class="dt-meter dt-meter--success">
          <div class="dt-meter__track" role="meter" aria-valuenow="72" aria-valuemin="0" aria-valuemax="100" aria-label="Capacity">
            <div class="dt-meter__fill" style="inline-size: 72%"></div>
          </div>
          <span class="dt-meter__figure">72%</span>
        </div>
      </section>
      <section class="dt-section">
        <h3 class="dt-section__heading">Table and cards</h3>
        <table class="dt-table">
          <thead><tr><th>Item</th><th class="dt-num">Count</th></tr></thead>
          <tbody>
            <tr><td data-label="Item">Windows</td><td class="dt-num" data-label="Count">12</td></tr>
            <tr><td data-label="Item">Menus</td><td class="dt-num" data-label="Count">4</td></tr>
          </tbody>
        </table>
        <div class="dt-cards">
          <article class="dt-card">
            <div class="dt-card__header"><span class="dt-card__name">First card</span></div>
            <div class="dt-stats"><div class="dt-stat"><span class="dt-stat__label">Open</span><span class="dt-stat__figure">12</span></div></div>
            <div class="dt-card__footer">Footer</div>
          </article>
          <article class="dt-card">
            <div class="dt-card__header"><span class="dt-card__name">Second card</span></div>
            <div class="dt-stats"><div class="dt-stat"><span class="dt-stat__label">Closed</span><span class="dt-stat__figure">4</span></div></div>
            <div class="dt-card__footer">Footer</div>
          </article>
        </div>
      </section>
    </div>
    """

    /// A skin's scene, or `nil` for a theme without surfaces (it gets only the shared scene).
    ///
    /// A major part (window, menus, dock) is shown when the theme defines it; a sub-part (one window control, the separator, a scroll
    /// bar grip, a dock label) is shown only when the theme's own stylesheet styles its class, so a skin is never shown a part it does
    /// not draw.
    ///
    /// - Throws: ``ThemeEmitError`` when the theme's stylesheet cannot be emitted.
    static func skinScene(for theme: Theme) throws -> String? {
        guard theme.surfaces != nil else { return nil }
        let css = try ThemeCSSEmitter.emit(theme)
        let styled = Styled(css: css)
        var parts: [String] = []
        if let controls = theme.windowControls, controls.titleBar != nil, theme.surfaces?.recipes[.titleBar] != nil {
            parts.append(windows(theme, controls: controls, styled: styled))
        }
        if theme.menus != nil, styled.has("dt-menubar") || styled.hasBlock("dt-menu") { parts.append(menus(styled)) }
        if theme.dock != nil, styled.has("dt-dock__tile") { parts.append(dock(theme, styled)) }
        if let icons = icons(theme) { parts.append(icons) }
        if parts.isEmpty { parts.append("<p class=\"skin-scene__caption\">This theme defines no window, menu or dock parts to show.</p>") }
        if let provenance = provenance(for: theme) { parts.append(provenance) }
        if let ledger = fidelityLedger(for: theme) { parts.append(ledger) }
        if let matrix = matrix(for: theme, styled: styled) { parts.append(matrix) }
        return parts.joined(separator: "\n")
    }

    /// What a theme's stylesheet styles.
    struct Styled {
        let css: String
        func has(_ name: String) -> Bool { css.contains(".\(name)") }
        /// The block itself (`.dt-menu {`), not just a part inside it (`.dt-menu__item`).
        func hasBlock(_ name: String) -> Bool { css.contains(".\(name) {") || css.contains(".\(name),") }
    }

    private static func titleBar(controls: WindowControls, title: String, active: Bool, styled: Styled) -> String {
        let boxes = (controls.leading + controls.trailing).filter { styled.has("dt-titlebar__box--\($0.rawValue)") }.map {
            "<button type=\"button\" class=\"dt-titlebar__box dt-titlebar__box--\($0.rawValue)\" aria-label=\"\($0.rawValue)\"></button>"
        }.joined()
        let disabled = active ? "" : " aria-disabled=\"true\""
        return "<div class=\"dt-titlebar\"\(disabled)>\(boxes)<span class=\"dt-titlebar__stripes\"></span><span class=\"dt-titlebar__title\">\(title)</span><span class=\"dt-titlebar__stripes\"></span></div>"
    }

    private static func scrollBars(_ theme: Theme, active: Bool, styled: Styled) -> (vertical: String, horizontal: String) {
        guard theme.scrollBar != nil, styled.has("dt-scrollbar") else { return ("", "") }
        let disabled = active ? "" : " aria-disabled=\"true\""
        func arrow(_ end: String, _ label: String) -> String {
            styled.has("dt-scrollbar__arrow--\(end)")
                ? "<button type=\"button\" class=\"dt-scrollbar__arrow dt-scrollbar__arrow--\(end)\" aria-label=\"\(label)\"></button>" : ""
        }
        let grip = styled.has("dt-scrollbar__grip") ? "<span class=\"dt-scrollbar__grip\"></span>" : ""
        func bar(_ orientation: String, thumb: String) -> String {
            "<div class=\"dt-scrollbar\" data-orientation=\"\(orientation)\"\(disabled)>\(arrow("start", "Scroll back"))<div class=\"dt-scrollbar__track\"><div class=\"dt-scrollbar__thumb\" style=\"\(thumb)\">\(grip)</div></div>\(arrow("end", "Scroll forward"))</div>"
        }
        return (bar("vertical", thumb: "block-size: 40%; margin-block-start: 10%"), bar("horizontal", thumb: "inline-size: 45%; margin-inline-start: 15%"))
    }

    private static func window(_ theme: Theme, controls: WindowControls, title: String, active: Bool, styled: Styled) -> String {
        let bars = scrollBars(theme, active: active, styled: styled)
        let corner = bars.vertical.isEmpty ? "" : "<span class=\"skin-window__corner\"></span>"
        return """
            <div class="skin-window dt-page">
              \(titleBar(controls: controls, title: title, active: active, styled: styled))
              <div class="skin-window__body">
                <div class="skin-window__content"><p class="dt-body">Text in a window. The title bar is \(active ? "active" : "inactive").</p></div>\(bars.vertical)
                \(bars.horizontal)\(corner)
              </div>
            </div>
            """
    }

    private static func windows(_ theme: Theme, controls: WindowControls, styled: Styled) -> String {
        """
        <div class="skin-scene__row">
          <div><p class="skin-scene__caption">Window, active</p>
        \(window(theme, controls: controls, title: "Active", active: true, styled: styled))</div>
          <div><p class="skin-scene__caption">Window, inactive</p>
        \(window(theme, controls: controls, title: "Inactive", active: false, styled: styled))</div>
        </div>
        """
    }

    private static func menus(_ styled: Styled) -> String {
        let bar = styled.has("dt-menubar")
            ? "<div class=\"dt-menubar\" role=\"menubar\"><span class=\"dt-menubar__item\">File</span><span class=\"dt-menubar__item\" aria-selected=\"true\">Edit</span><span class=\"dt-menubar__item\" aria-disabled=\"true\">View</span></div>" : ""
        let separator = styled.has("dt-menu__separator") ? "\n      <div class=\"dt-menu__separator\"></div>" : ""
        let menu = styled.hasBlock("dt-menu") ? """
            <div class="dt-menu" role="menu">
              <div class="dt-menu__item">Undo</div>
              <div class="dt-menu__item" aria-selected="true">Cut</div>
              <div class="dt-menu__item" aria-disabled="true">Copy</div>\(separator)
              <div class="dt-menu__item">Select All</div>
            </div>
            """ : ""
        return """
        <div><p class="skin-scene__caption">Menus</p>
          <div class="skin-menus">
            \(bar)
            \(menu)
          </div>
        </div>
        """
    }

    private static func dock(_ theme: Theme, _ styled: Styled) -> String {
        // a skin with icons puts three of them on the dock's tiles, the ones a dock most often holds
        let have = Set(theme.icons?.icons.map(\.name) ?? [])
        let wanted = ["folder", "mail", "calendar"].filter { have.contains($0) }
        let picked = wanted.count == 3 ? wanted : Array((theme.icons?.icons.map(\.name) ?? []).prefix(3))
        func tile(_ name: String, _ icon: String?) -> String {
            let label = styled.has("dt-dock__label") ? "<span class=\"dt-dock__label\">\(name)</span>" : ""
            let art = icon.map { "<img class=\"skin-dock__icon\" src=\"../themes/\(theme.id).icons/\($0).svg\" alt=\"\">" } ?? ""
            return "<button type=\"button\" class=\"dt-dock__tile\">\(label)\(art)</button>"
        }
        let names = ["Files", "Mail", "Notes"]
        let tiles = names.enumerated().map { tile($0.element, picked.indices.contains($0.offset) ? picked[$0.offset] : nil) }.joined()
        return """
        <div><p class="skin-scene__caption">Dock</p>
          <div class="skin-dock\(styled.has("dt-dock") ? " dt-dock" : "")">\(tiles)</div>
        </div>
        """
    }

    /// Every icon of a skin that has them, at the size they are drawn on the dock and at twice that, from the generated files, so the page
    /// shows the same drawings a reader would download.
    private static func icons(_ theme: Theme) -> String? {
        guard let set = theme.icons?.icons, !set.isEmpty else { return nil }
        let images = set.map { "<img src=\"../themes/\(theme.id).icons/\($0.name).svg\" alt=\"\($0.name)\" title=\"\($0.name)\" width=\"56\" height=\"56\">" }.joined(separator: "\n")
        return """
        <div><p class="skin-scene__caption">Icons</p>
          <div class="skin-icons">
        \(images)
          </div>
        </div>
        """
    }

    // MARK: Provenance

    /// What the skin was built from, as a list: the page says how well the skin's claim is grounded.
    private static func provenance(for theme: Theme) -> String? {
        guard let items = SkinProvenance.items(for: theme.id) else { return nil }
        func escape(_ text: String) -> String {
            text.replacingAll("&", with: "&amp;").replacingAll("<", with: "&lt;").replacingAll(">", with: "&gt;")
        }
        let rows = items.map {
            "<li data-kind=\"\($0.kind.rawValue)\"><strong>\(SkinProvenance.label($0.kind)).</strong> \(escape($0.text))</li>"
        }.joined(separator: "\n")
        return """
        <div class="provenance__wrap"><p class="skin-scene__caption">What this skin is built from, and what it is not</p>
        <ul class="provenance">
        \(rows)
        </ul></div>
        """
    }

    /// A glass skin's fidelity ledger: each line says what is measured, approximated, assumed or not reproduced, and why.
    private static func fidelityLedger(for theme: Theme) -> String? {
        guard let entries = theme.fidelityLedger, !entries.isEmpty else { return nil }
        func escape(_ text: String) -> String {
            text.replacingAll("&", with: "&amp;").replacingAll("<", with: "&lt;").replacingAll(">", with: "&gt;")
        }
        func label(_ status: Fidelity) -> String {
            switch status {
            case .measured: "Measured"
            case .approximated: "Approximated"
            case .assumed: "Assumed"
            case .notReproduced: "Not reproduced"
            }
        }
        let rows = entries.map {
            "<li data-fidelity=\"\($0.status.rawValue)\"><strong>\(label($0.status)): \(escape($0.topic)).</strong> \(escape($0.note))</li>"
        }.joined(separator: "\n")
        return """
        <div class="provenance__wrap"><p class="skin-scene__caption">What this look cannot claim</p>
        <ul class="fidelity-ledger">
        \(rows)
        </ul></div>
        """
    }

    // MARK: The role x state matrix

    /// The states the stylesheet emitter writes CSS for (the others are in the model and not yet drawn on the web).
    private static let writtenStates: Set<ComponentState> = [.rest, .hover, .active, .focus, .disabled, .invalid]

    /// A table of every surface role the theme defines against every state it defines for any role.
    ///
    /// A cell for a pair the theme's recipes define is one live cell (`data-cell="role/state"`) holding a real element with the class the
    /// stylesheet writes for the role, held in the state by the forced class (or the attribute the stylesheet tests, for disabled, invalid
    /// and a menu's highlight). A pair it does not define is a visible gap (`data-gap`), so a missing recipe shows. A state in the model
    /// that the emitter writes no CSS for (`data-written="false"`) is a live cell saying so, not a picture of something that is not drawn.
    static func matrix(for theme: Theme, styled: Styled) -> String? {
        guard let recipes = theme.surfaces?.recipes else { return nil }
        let roles = SurfaceRole.allCases.filter { !(recipes[$0]?.isEmpty ?? true) }
        guard !roles.isEmpty else { return nil }
        let states = ComponentState.allCases.filter { state in recipes.values.contains { $0[state] != nil } }
        var rows: [String] = []
        for role in roles {
            var cells = ["<th scope=\"row\">\(role.rawValue)</th>"]
            for state in states {
                let id = "\(role.rawValue)/\(state.rawValue)"
                guard recipes[role]?[state] != nil else {
                    cells.append("<td class=\"matrix__gap\" data-gap=\"\(id)\">&mdash;</td>")
                    continue
                }
                let written = writtenStates.contains(state)
                let body = written ? (sample(role: role, state: state, theme: theme, styled: styled) ?? "<span class=\"matrix__note\">no web element</span>")
                                   : "<span class=\"matrix__note\">recipe defined, no CSS written</span>"
                cells.append("<td data-cell=\"\(id)\" data-written=\"\(written)\">\(body)</td>")
            }
            rows.append("<tr>\n\(cells.joined(separator: "\n"))\n</tr>")
        }
        let header = "<tr>\n<th scope=\"col\">role</th>\n" + states.map { "<th scope=\"col\">\($0.rawValue)</th>" }.joined(separator: "\n") + "\n</tr>"
        // a pulse is motion, and the stage is held still so the pictures are the same every time: show its two ends as two still cells
        var pulseCells = ""
        if let pulse = recipes[.buttonDefault]?[.rest]?.pulse, styled.has("dt-button--primary") {
            func literal(_ reference: ColourReference) -> String {
                let adaptive = ColorRole(rawValue: reference.source).map { theme.palette[$0] } ?? theme.palette.extras[reference.source]
                guard let value = adaptive?.light else { return "transparent" }
                return ColorValue(value.rgb, alpha: value.alpha * reference.opacity).hex
            }
            let peak = SurfaceCSS.gradient(pulse.alternate, resolve: literal)
            pulseCells = """
            <p class="skin-scene__caption">The default button pulses (\(SurfaceCSS.number(pulse.period)) s each way); the stage is held still, so its two ends are shown as two cells</p>
            <p class="matrix__pulse"><span data-pulse="rest"><button type="button" class="dt-button dt-button--primary">Default, rest</button></span> \
            <span data-pulse="peak"><button type="button" class="dt-button dt-button--primary" style="background-image: \(peak)">Default, pulse peak</button></span></p>
            """
        }
        return """
        <div class="matrix__wrap"><p class="skin-scene__caption">Roles by states: a dash is a state this skin does not define for that role</p>
        <table class="matrix" aria-label="Surface roles by component states">
        <thead>\(header)</thead>
        <tbody>
        \(rows.joined(separator: "\n"))
        </tbody>
        </table>
        \(pulseCells)</div>
        """
    }

    /// The class and attribute that hold an element in a state. Hover on a menu row is its selection, as the menu stylesheet draws it.
    private static func held(_ state: ComponentState, menu: Bool) -> (cls: String, attrs: String) {
        switch state {
        case .hover: (" dt-force-hover", menu ? " aria-selected=\"true\"" : "")
        case .active: (" dt-force-active", "")
        case .focus: (" dt-force-focus", "")
        case .disabled: (" dt-force-disabled", " aria-disabled=\"true\"")
        case .invalid: ("", " aria-invalid=\"true\"")
        default: ("", "")
        }
    }

    /// A real element for a role held in a state, or `nil` where the web has no element for the role or the theme does not style it.
    private static func sample(role: SurfaceRole, state: ComponentState, theme: Theme, styled: Styled) -> String? {
        let menu = [SurfaceRole.menuBarItem, .menuItem].contains(role)
        let h = held(state, menu: menu)
        func ok(_ name: String) -> Bool { styled.has(name) }
        let barAttrs = state == .disabled ? " aria-disabled=\"true\"" : ""
        // a title-bar part is held disabled through its bar, which the stylesheet marks, not through the part
        func bar(_ part: String, _ extra: String) -> String? {
            guard ok("dt-titlebar"), part.split(separator: " ").allSatisfy({ ok(String($0)) }) else { return nil }
            let own = state == .disabled ? "" : h.cls
            return "<div class=\"dt-titlebar\"\(barAttrs)><span class=\"\(part)\(own)\"\(extra)></span></div>"
        }
        func scroll(_ inner: (_ cls: String) -> String) -> String? {
            guard ok("dt-scrollbar") else { return nil }
            let own = state == .disabled ? "" : h.cls
            return "<div class=\"dt-scrollbar\" data-orientation=\"horizontal\"\(barAttrs)>\(inner(own))</div>"
        }
        switch role {
        case .desktop:
            guard state == .rest else { return "<span class=\"matrix__note\">same as rest: the stage itself</span>" }
            return "<div class=\"matrix__desktop\" data-theme-name=\"\(theme.id)\"><span>desktop</span></div>"
        case .window: return ok("dt-page") ? "<div class=\"dt-page\(h.cls)\"\(h.attrs)>Window</div>" : nil
        case .panel: return ok("dt-card") ? "<div class=\"dt-card\(h.cls)\"\(h.attrs)>Panel</div>" : nil
        case .button: return ok("dt-button") ? "<button type=\"button\" class=\"dt-button\(h.cls)\"\(h.attrs)>Button</button>" : nil
        case .buttonDefault:
            return ok("dt-button--primary") ? "<button type=\"button\" class=\"dt-button dt-button--primary\(h.cls)\"\(h.attrs)>Default</button>" : nil
        case .field: return ok("dt-input") ? "<input class=\"dt-input\(h.cls)\" value=\"Field\"\(h.attrs)>" : nil
        case .titleBar:
            return ok("dt-titlebar") ? "<div class=\"dt-titlebar\(h.cls)\"\(h.attrs)><span class=\"dt-titlebar__stripes\"></span><span class=\"dt-titlebar__title\">Title</span><span class=\"dt-titlebar__stripes\"></span></div>" : nil
        case .titleStripes: return bar("dt-titlebar__stripes", "")
        case .windowBox: return bar("dt-titlebar__box dt-titlebar__box--close", "")
        case .windowBoxZoom: return bar("dt-titlebar__box dt-titlebar__box--zoom", "")
        case .windowBoxMinimize: return bar("dt-titlebar__box dt-titlebar__box--minimize", "")
        case .selection: return nil
        // no web component draws these yet, so the page has no cell for them (the gallery app draws them)
        case .checkbox, .checkboxChecked, .popupButton, .sliderTrack, .sliderThumb, .sheet, .banner, .chip: return nil
        case .menuBar: return ok("dt-menubar") ? "<div class=\"dt-menubar\(h.cls)\"\(h.attrs)><span class=\"dt-menubar__item\">File</span></div>" : nil
        case .menuBarItem: return ok("dt-menubar") ? "<div class=\"dt-menubar\"><span class=\"dt-menubar__item\(h.cls)\"\(h.attrs)>File</span></div>" : nil
        case .menu: return styled.hasBlock("dt-menu") ? "<div class=\"dt-menu\(h.cls)\"\(h.attrs)><div class=\"dt-menu__item\">Item</div></div>" : nil
        case .menuItem: return styled.hasBlock("dt-menu") ? "<div class=\"dt-menu\"><div class=\"dt-menu__item\(h.cls)\"\(h.attrs)>Item</div></div>" : nil
        case .menuTitle: return ok("dt-menu__title") ? "<div class=\"dt-menu\"><div class=\"dt-menu__title\(h.cls)\"\(h.attrs)>Title</div></div>" : nil
        case .menuSeparator: return ok("dt-menu__separator") ? "<div class=\"dt-menu\"><div class=\"dt-menu__separator\(h.cls)\"\(h.attrs)></div></div>" : nil
        case .menuArrow: return nil
        case .scrollBar:
            guard ok("dt-scrollbar") else { return nil }
            return "<div class=\"dt-scrollbar\(h.cls)\" data-orientation=\"horizontal\"\(h.attrs)><div class=\"dt-scrollbar__track\"><div class=\"dt-scrollbar__thumb\" style=\"inline-size: 40%\"></div></div></div>"
        case .scrollTrack: return scroll { "<div class=\"dt-scrollbar__track\($0)\"><div class=\"dt-scrollbar__thumb\" style=\"inline-size: 40%\"></div></div>" }
        case .scrollThumb: return scroll { "<div class=\"dt-scrollbar__track\"><div class=\"dt-scrollbar__thumb\($0)\" style=\"inline-size: 40%\"></div></div>" }
        case .scrollGrip:
            return ok("dt-scrollbar__grip") ? scroll { "<div class=\"dt-scrollbar__track\"><div class=\"dt-scrollbar__thumb\" style=\"inline-size: 40%\"><span class=\"dt-scrollbar__grip\($0)\"></span></div></div>" } : nil
        case .scrollArrowStart:
            return ok("dt-scrollbar__arrow--start") ? scroll { "<button type=\"button\" class=\"dt-scrollbar__arrow dt-scrollbar__arrow--start\($0)\" aria-label=\"Back\"></button><div class=\"dt-scrollbar__track\"></div>" } : nil
        case .scrollArrowEnd:
            return ok("dt-scrollbar__arrow--end") ? scroll { "<div class=\"dt-scrollbar__track\"></div><button type=\"button\" class=\"dt-scrollbar__arrow dt-scrollbar__arrow--end\($0)\" aria-label=\"Forward\"></button>" } : nil
        case .dockShelf: return ok("dt-dock") ? "<div class=\"dt-dock\"><button type=\"button\" class=\"dt-dock__tile\"></button></div>" : nil
        case .dockTile: return ok("dt-dock__tile") ? "<button type=\"button\" class=\"dt-dock__tile\(h.cls)\"\(h.attrs)></button>" : nil
        case .dockLabel:
            return ok("dt-dock__label") ? "<button type=\"button\" class=\"dt-dock__tile\"><span class=\"dt-dock__label\(h.cls)\"\(h.attrs)>Label</span></button>" : nil
        }
    }
}
