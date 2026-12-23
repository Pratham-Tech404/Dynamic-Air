import SwiftUI
import AppKit

@main
struct DynamicAirApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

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
        if let button = item.button {
            button.title = "◉"
            button.toolTip = "Dynamic Air"
            button.setAccessibilityLabel("Dynamic Air menu")
        }

        let menu = NSMenu()
        let toggle = NSMenuItem(
            title: "Show / Hide Dynamic Air",
            action: #selector(togglePanel),
            keyEquivalent: ""
        )
        toggle.target = self
        menu.addItem(toggle)

        let pin = NSMenuItem(
            title: "Pin / Unpin Panel",
            action: #selector(togglePin),
            keyEquivalent: ""
        )
        pin.target = self
        menu.addItem(pin)

        menu.addItem(.separator())

        let about = NSMenuItem(
            title: "About Dynamic Air",
            action: #selector(showAbout),
            keyEquivalent: ""
        )
        about.target = self
        menu.addItem(about)

        menu.addItem(.separator())

        let quit = NSMenuItem(
            title: "Quit Dynamic Air",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quit.target = self
        menu.addItem(quit)

        item.menu = menu
        statusItem = item
    }

    @objc private func togglePanel() {
        panelController?.toggleVisibility()
    }

    @objc private func togglePin() {
        panelController?.togglePin()
    }

    @objc private func showAbout() {
        let alert = NSAlert()
        alert.messageText = "Dynamic Air"
        alert.informativeText = "A native macOS top-screen utility by Pratham Tech. Built with SwiftUI and AppKit."
        alert.alertStyle = .informational
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
