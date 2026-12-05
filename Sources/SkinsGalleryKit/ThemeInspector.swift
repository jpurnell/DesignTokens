#if canImport(SwiftUI) && canImport(AppKit)
import DesignTokens
import DesignTokensSwiftUI
import SwiftUI

/// A theme's palette, light and dark, and its fidelity ledger.
@available(macOS 14.0, *)
public struct ThemeInspector: View {
    let theme: Theme
    @State private var backdrop: GlassBackdropKind = .grey(192)
    @State private var dark = false

    /// Creates the inspector.
    public init(theme: Theme) { self.theme = theme }

    private func swatch(_ value: ColorValue) -> some View {
        Color(.sRGB, red: Double(value.rgb.red) / 255, green: Double(value.rgb.green) / 255, blue: Double(value.rgb.blue) / 255, opacity: value.alpha)
            .frame(width: 28, height: 28)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.primary.opacity(0.25), lineWidth: 0.5))
    }

    private var roles: [SurfaceRole] {
        let present = theme.surfaces?.recipes ?? [:]
        return SurfaceRole.allCases.filter { present[$0] != nil }
    }

    @ViewBuilder
    private var surfaces: some View {
        if theme.surfaces != nil {
            HStack(spacing: 16) {
                Text("Surfaces").font(.headline)
                Picker("Backdrop", selection: Binding(get: { Self.tag(backdrop) }, set: { backdrop = Self.kind($0) })) {
                    Text("Light grey").tag("grey192"); Text("Mid grey").tag("grey128"); Text("Dark grey").tag("grey64")
                    Text("White").tag("grey255"); Text("Colour").tag("colour"); Text("Detail").tag("detail")
                }
                .frame(maxWidth: 220)
                if theme.appearances == .both {
                    Picker("Appearance", selection: $dark) { Text("Light").tag(false); Text("Dark").tag(true) }.pickerStyle(.segmented).frame(maxWidth: 160)
                }
            }
            Text("Every role and state, drawn from the recipes. A pulsing surface breathes (not with reduced motion); translucent surfaces blur the backdrop behind them.")
                .foregroundStyle(.secondary)
            dock
            ForEach(roles, id: \.rawValue) { role in
                VStack(alignment: .leading, spacing: 6) {
                    Text(role.rawValue).bold()
                    let states = ComponentState.allCases.filter { theme.surfaces?.recipes[role]?[$0] != nil }
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: RecipeSurface.defaultSize(for: role).width + 40), alignment: .topLeading)], alignment: .leading, spacing: 12) {
                        ForEach(states, id: \.rawValue) { state in
                            if let recipe = theme.surfaces?.recipes[role]?[state] {
                                cell(recipe, role: role, state: state)
                            }
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var dock: some View {
        if theme.dock != nil, theme.icons?.icons.isEmpty == false {
            VStack(alignment: .leading, spacing: 6) {
                Text("Dock").bold()
                ScrollView(.horizontal) { DockView(theme: theme).padding(.vertical, 4) }
                Text(theme.dock?.magnification == nil ? "Each tile is a generic original icon." : "Hover a tile: it grows from its foot by the theme's magnification. Each tile is a generic original icon.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func cell(_ recipe: SurfaceRecipe, role: SurfaceRole, state: ComponentState) -> some View {
        let size = RecipeSurface.defaultSize(for: role)
        let pad: CGFloat = 20
        let stage = CGSize(width: size.width + 2 * pad, height: size.height + 2 * pad)
        return VStack(alignment: .leading, spacing: 2) {
            ZStack(alignment: .topLeading) {
                BackdropView(backdrop).frame(width: stage.width, height: stage.height).clipped()
                PulsingSurface(recipe: recipe, theme: theme, dark: dark, size: size,
                              backdrop: RecipeBackdrop(kind: backdrop, stage: stage, origin: CGPoint(x: pad, y: pad)),
                              label: size.height >= 18 && size.width >= 60 ? RecipeSurface.sampleTitle(for: role) : nil)
                    .offset(x: pad, y: pad)
            }
            .frame(width: stage.width, height: stage.height)
            Text(state.rawValue).font(.caption).foregroundStyle(.secondary)
        }
    }

    private static func tag(_ kind: GlassBackdropKind) -> String {
        switch kind {
        case .grey(let level): "grey\(level)"
        case .colour: "colour"
        default: "detail"
        }
    }

    private static func kind(_ tag: String) -> GlassBackdropKind {
        if tag == "colour" { return .colour }
        if tag == "detail" { return .detail }
        return .grey(Int(tag.dropFirst(4)) ?? 192)
    }

    /// The view's content.
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(theme.name).font(.title2.bold())
                Text(theme.appearances == .lightOnly ? "Light only" : theme.appearances == .fixedDark ? "Dark only" : "Light and dark").foregroundStyle(.secondary)
                surfaces
                Text("Palette").font(.headline)
                ForEach(ColorRole.allCases, id: \.rawValue) { role in
                    let adaptive = theme.palette[role]
                    HStack {
                        swatch(adaptive.light)
                        if let dark = adaptive.dark { swatch(dark) }
                        Text(role.rawValue)
                        Spacer()
                        Text(adaptive.light.hex.uppercased()).font(.system(.caption, design: .monospaced)).foregroundStyle(.secondary)
                    }
                }
                if let ledger = theme.fidelityLedger, !ledger.isEmpty {
                    Text("Fidelity ledger").font(.headline)
                    ForEach(ledger, id: \.topic) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(entry.topic) (\(entry.status.rawValue))").bold()
                            Text(entry.note).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
#endif
