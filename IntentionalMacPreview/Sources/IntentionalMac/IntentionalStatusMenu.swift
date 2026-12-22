import SwiftUI
import AppKit

final class IntentionalAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}

struct IntentionalStatusIcon: View {
    @AppStorage("intentional.statusIconCircular") private var circular = true
    var body: some View {
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            Image(nsImage: circular ? circularIcon(icon) : sizedIcon(icon))
                .renderingMode(.original)
                .accessibilityLabel("Intentional")
        } else {
            Image(systemName: "calendar.day.timeline.left")
                .accessibilityLabel("Intentional")
        }
    }

    private func circularIcon(_ icon: NSImage) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(ovalIn: rect).addClip()
            // Trim the native icon's exterior padding so the four-color mark
            // fills the circle without a tiny square border at menu bar scale.
            icon.draw(in: rect.insetBy(dx: -1.5, dy: -1.5), from: .zero,
                      operation: .sourceOver, fraction: 1)
            NSGraphicsContext.restoreGraphicsState()
            return true
        }
        image.isTemplate = false
        return image
    }

    private func sizedIcon(_ icon: NSImage) -> NSImage {
        icon.size = NSSize(width: 18, height: 18)
        icon.isTemplate = false
        return icon
    }
}

struct IntentionalStatusMenu: View {
    @ObservedObject var store: JournalStore
    @Environment(\.openWindow) private var openWindow
    @AppStorage("intentional.statusIconCircular") private var circular = true

    var body: some View {
        Button("Open Intentional") {
            if let window = NSApp.windows.first(where: { $0.title == "Intentional" && $0.canBecomeMain && $0.isVisible }) {
                window.deminiaturize(nil)
                window.makeKeyAndOrderFront(nil)
            } else {
                openWindow(id: "journal")
            }
            NSApp.activate(ignoringOtherApps: true)
        }
        Button("Refresh Activity") { Task { await store.refresh() } }
        Toggle("Circular Icon", isOn: $circular)
        Divider()
        Button("Quit Intentional") { NSApp.terminate(nil) }
    }
}
