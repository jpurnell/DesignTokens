import Foundation

#if canImport(SwiftUI) && canImport(AppKit)
import AppKit
import SkinsGalleryKit
import SwiftUI

if #available(macOS 14.0, *) {
    @MainActor
    struct SkinsGalleryApp: App {
        var body: some Scene { WindowGroup("Skins gallery") { GalleryRoot() }.defaultSize(width: 1180, height: 780) }
    }
    MainActor.assumeIsolated {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)
    }
    SkinsGalleryApp.main()
} else {
    FileHandle.standardError.write(Data("skins-gallery needs macOS 14 or later.\n".utf8))
    exit(1)
}
#else
FileHandle.standardOutput.write(Data("skins-gallery is a macOS app.\n".utf8))
#endif
