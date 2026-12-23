import AppKit
import SwiftUI

final class DynamicAirPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class DynamicAirPanelController {
    private let panel: DynamicAirPanel
    private let compactSize = NSSize(width: 190, height: 44)
    private let expandedSize = NSSize(width: 360, height: 154)
    private var isExpanded = false

    init() {
        panel = DynamicAirPanel(
            contentRect: NSRect(origin: .zero, size: NSSize(width: 190, height: 44)),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.contentView = NSHostingView(
            rootView: DynamicAirView { [weak self] expanded in
                self?.setExpanded(expanded)
            }
        )

        positionPanel(size: compactSize)
    }

    func show() {
        panel.orderFrontRegardless()
    }

    func toggle() {
        setExpanded(!isExpanded)
        panel.orderFrontRegardless()
    }

    private func setExpanded(_ expanded: Bool) {
        guard isExpanded != expanded else { return }
        isExpanded = expanded
        let size = expanded ? expandedSize : compactSize
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.22
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(frame(for: size), display: true)
        }
    }

    private func positionPanel(size: NSSize) {
        panel.setFrame(frame(for: size), display: false)
    }

    private func frame(for size: NSSize) -> NSRect {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let screenFrame = screen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let x = screenFrame.midX - size.width / 2
        let y = screenFrame.maxY - size.height - 7
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }
}
