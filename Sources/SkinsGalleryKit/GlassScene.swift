#if canImport(SwiftUI) && canImport(AppKit)
import DesignTokens
import DesignTokensSwiftUI
import SwiftUI

/// Which glass a scene draws.
public enum GlassSide: Sendable {
    /// The real system material (`glassEffect` on macOS 26 and later, a thin material before).
    case system
    /// The model's recipe drawn in SwiftUI: the backdrop blurred and lifted, the tint over it, the edge line.
    case ours
}

/// A panel, a capsule button and a field over a backdrop, drawn as the system draws them or as the model says.
@available(macOS 14.0, *)
public struct GlassScene: View {
    /// The scene's size.
    public static let stage = CGSize(width: 360, height: 260)
    /// The panel's frame in the stage.
    public static let panelRect = CGRect(x: 30, y: 30, width: 300, height: 130)
    /// The button's frame in the stage.
    public static let buttonRect = CGRect(x: 30, y: 184, width: 130, height: 44)
    /// The field's frame in the stage; its corner is concentric with the panel's.
    public static let fieldRect = CGRect(x: 180, y: 184, width: 150, height: 44)

    let side: GlassSide
    let backdrop: GlassBackdropKind
    @Environment(\.colorScheme) private var scheme

    /// Creates the scene.
    public init(side: GlassSide, backdrop: GlassBackdropKind) {
        self.side = side
        self.backdrop = backdrop
    }

    private func spec(_ role: SurfaceRole) -> GlassSpec? { GlassSpec(theme: .liquidGlass, role: role, dark: scheme == .dark) }

    private func shape(_ spec: GlassSpec) -> AnyShape {
        switch spec.radius {
        case .capsule: AnyShape(Capsule())
        case .uniform(let value): AnyShape(RoundedRectangle(cornerRadius: value, style: .continuous))
        case .concentric(let inset): AnyShape(RoundedRectangle(cornerRadius: max(0, 20 - inset), style: .continuous))
        }
    }

    @ViewBuilder
    private func item(_ role: SurfaceRole, _ rect: CGRect, _ label: String, clear: Bool) -> some View {
        if let spec = spec(role) {
            let outline = shape(spec)
            Group {
                switch side {
                case .ours:
                    ZStack(alignment: .topLeading) {
                        BackdropView(backdrop).frame(width: Self.stage.width, height: Self.stage.height).clipped()
                            .offset(x: -rect.minX, y: -rect.minY)
                            .blur(radius: spec.blur).saturation(spec.saturation)
                        Color(.sRGB, red: Double(spec.red) / 255, green: Double(spec.green) / 255, blue: Double(spec.blue) / 255, opacity: spec.tintAlpha)
                    }
                    .frame(width: rect.width, height: rect.height, alignment: .topLeading)
                    .clipShape(outline)
                    .overlay(outline.stroke(Color.black.opacity(spec.edgeAlpha), lineWidth: 0.5))
                case .system:
                    Color.clear
                        .frame(width: rect.width, height: rect.height)
                        .modifier(SystemGlass(clear: clear, shape: outline))
                }
            }
            .overlay(Text(label).font(.system(size: 13)).foregroundStyle(.primary))
            .frame(width: rect.width, height: rect.height)
            .position(x: rect.midX, y: rect.midY)
        }
    }

    /// The view's content.
    public var body: some View {
        ZStack {
            BackdropView(backdrop).frame(width: Self.stage.width, height: Self.stage.height).clipped()
            item(.panel, Self.panelRect, "Panel", clear: false)
            item(.button, Self.buttonRect, "Button", clear: false)
            item(.field, Self.fieldRect, "Field", clear: true)
        }
        .frame(width: Self.stage.width, height: Self.stage.height)
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}

/// The real glass on macOS 26 and later; before that, a thin material with a half-point line, as the SwiftUI emitter writes.
@available(macOS 14.0, *)
private struct SystemGlass: ViewModifier {
    let clear: Bool
    let shape: AnyShape

    func body(content: Content) -> some View {
        if #available(macOS 26.0, *) {
            content.glassEffect(clear ? .clear : .regular, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape).overlay(shape.stroke(Color.black.opacity(0.25), lineWidth: 0.5))
        }
    }
}
#endif
