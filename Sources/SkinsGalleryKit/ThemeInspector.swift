#if canImport(SwiftUI) && canImport(AppKit)
import DesignTokens
import SwiftUI

/// A theme's palette, light and dark, and its fidelity ledger.
@available(macOS 14.0, *)
public struct ThemeInspector: View {
    let theme: Theme

    /// Creates the inspector.
    public init(theme: Theme) { self.theme = theme }

    private func swatch(_ value: ColorValue) -> some View {
        Color(.sRGB, red: Double(value.rgb.red) / 255, green: Double(value.rgb.green) / 255, blue: Double(value.rgb.blue) / 255, opacity: value.alpha)
            .frame(width: 28, height: 28)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.primary.opacity(0.25), lineWidth: 0.5))
    }

    /// The view's content.

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(theme.name).font(.title2.bold())
                Text(theme.appearances == .lightOnly ? "Light only" : theme.appearances == .fixedDark ? "Dark only" : "Light and dark").foregroundStyle(.secondary)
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
