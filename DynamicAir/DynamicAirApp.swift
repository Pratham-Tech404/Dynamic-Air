import SwiftUI
import AppKit

@main
struct DynamicAirApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings { EmptyView() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var panelController: DynamicAirPanelController?
    private var statusItem: NSStatusItem?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        let controller = DynamicAirPanelController()
        panelController = controller
        controller.show()
        configureStatusItem()
    }

    private func configureStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.title = "◉"
        item.button?.toolTip = "Dynamic Air"

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Show / Hide Island", action: #selector(togglePanel), keyEquivalent: ""))
        menu.items.last?.target = self
        menu.addItem(NSMenuItem(title: "Expand / Collapse", action: #selector(toggleExpanded), keyEquivalent: ""))
        menu.items.last?.target = self
        menu.addItem(NSMenuItem(title: "Pin / Unpin", action: #selector(togglePin), keyEquivalent: ""))
        menu.items.last?.target = self
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "About Dynamic Air", action: #selector(showAbout), keyEquivalent: ""))
        menu.items.last?.target = self
        menu.addItem(NSMenuItem(title: "Quit Dynamic Air", action: #selector(quitApp), keyEquivalent: "q"))
        menu.items.last?.target = self
        item.menu = menu
        statusItem = item
    }

    @objc private func togglePanel() { panelController?.toggleVisibility() }
    @objc private func toggleExpanded() { panelController?.toggleExpanded() }
    @objc private func togglePin() { panelController?.togglePin() }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Dynamic Air"
        alert.informativeText = "A dynamic top-screen island for macOS, made by Pratham Tech."
        alert.alertStyle = .informational
        alert.runModal()
    }

    @objc private func quitApp() { NSApp.terminate(nil) }
}
