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

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.title = "◉"
            button.toolTip = "Toggle Dynamic Air"
            button.target = self
            button.action = #selector(togglePanel)
        }
        statusItem = item
    }

    @objc private func togglePanel() {
        panelController?.toggle()
    }
}
