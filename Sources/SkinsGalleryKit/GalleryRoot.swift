#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import DesignTokens
import DesignTokensSwiftUI
import SwiftUI
import UniformTypeIdentifiers

/// The app's window: a sidebar of views and a stage.
@available(macOS 14.0, *)
public struct GalleryRoot: View {
    private enum Page: Hashable {
        case compare
        case theme(String)
    }

    @State private var page: Page? = .compare

    /// Creates the window's content.
    public init() {}

    /// The view's content.
    public var body: some View {
        NavigationSplitView {
            List(selection: $page) {
                Section("Glass") { Label("Compare with the system", systemImage: "square.on.square").tag(Page.compare) }
                Section("Themes") { ForEach(Theme.all, id: \.id) { Text($0.name).tag(Page.theme($0.id)) } }
            }
            .navigationSplitViewColumnWidth(min: 200, ideal: 240)
        } detail: {
            Group {
                switch page {
                case .theme(let id): if let theme = Theme.named(id) { ThemeInspector(theme: theme) }
                default: GlassCompareView()
                }
            }
            // sized here, not on the split view, which clips its own sidebar when the root is given a minimum
            .frame(minWidth: 520, minHeight: 480)
        }
    }
}

/// The system's glass beside the model's, over a backdrop the owner chooses.
@available(macOS 14.0, *)
public struct GlassCompareView: View {
    @State private var backdrop: GlassBackdropKind = .detail
    @State private var dark = false
    @State private var choosing = false
    @State private var problem: String?

    /// Creates the view.
    public init() {}

    private var ledger: [FidelityEntry] { Theme.liquidGlass.fidelityLedger ?? [] }

    /// The view's content.
    private var systemScene: some View {
        VStack(alignment: .leading) { Text("System (the real material)").font(.headline); GlassScene(side: .system, backdrop: backdrop) }
    }

    private var oursScene: some View {
        VStack(alignment: .leading) { Text("Ours (the model's recipe)").font(.headline); GlassScene(side: .ours, backdrop: backdrop) }
    }

    /// The view's content.
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    Picker("Backdrop", selection: Binding(get: { Self.tag(backdrop) }, set: { if let kind = Self.kind($0) { backdrop = kind } })) {
                        ForEach(GalleryBackdrop.greys, id: \.self) { Text("Grey \($0)").tag("grey\($0)") }
                        Text("Colour").tag("colour")
                        Text("Detail").tag("detail")
                        if case .picture = backdrop { Text("Your picture").tag("picture") }
                    }
                    .frame(maxWidth: 220)
                    Button("Choose a picture…") { choosing = true }
                    Picker("Appearance", selection: $dark) { Text("Light").tag(false); Text("Dark").tag(true) }
                        .pickerStyle(.segmented).frame(maxWidth: 180)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: 24) { systemScene; oursScene }
                    VStack(alignment: .leading, spacing: 24) { systemScene; oursScene }
                }
                .environment(\.colorScheme, dark ? .dark : .light)
                if let problem { Text(problem).foregroundStyle(.red) }
                Text("Ours is the web recipe drawn in SwiftUI, so it has no lens: the real glass bends what is behind its rim and ours does not. That difference is what this view is for. A picture you choose is read from where it is, kept in memory only and forgotten when the app closes.")
                    .foregroundStyle(.secondary)
                Text("Fidelity ledger").font(.headline)
                ForEach(ledger, id: \.topic) { entry in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(entry.topic) (\(entry.status.rawValue))").bold()
                        Text(entry.note).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: [.image]) { result in
            switch result {
            case .success(let url):
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                if let image = NSImage(contentsOf: url) { backdrop = .picture(image); problem = nil } else { problem = "That file could not be read as a picture; the backdrop is unchanged." }
            case .failure(let error): problem = "Could not open the file: \(error.localizedDescription)"
            }
        }
    }

    private static func tag(_ kind: GlassBackdropKind) -> String {
        switch kind {
        case .grey(let level): "grey\(level)"
        case .colour: "colour"
        case .detail: "detail"
        case .picture: "picture"
        }
    }

    private static func kind(_ tag: String) -> GlassBackdropKind? {
        if tag == "colour" { return .colour }
        if tag == "detail" { return .detail }
        if tag.hasPrefix("grey"), let level = Int(tag.dropFirst(4)) { return .grey(level) }
        return nil
    }
}
#endif
