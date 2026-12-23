import AppKit
import SwiftUI
import QuartzCore

final class DynamicAirPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

@MainActor
final class DynamicAirPanelController {
    private let panel: DynamicAirPanel
    private let state = DynamicAirState()
    private let compactSize = NSSize(width: 196, height: 46)
    private let expandedSize = NSSize(width: 352, height: 166)
    private var collapseWorkItem: DispatchWorkItem?
    private var isHovering = false
    private var screenObserver: NSObjectProtocol?

    init() {
        panel = DynamicAirPanel(
            contentRect: NSRect(origin: .zero, size: NSSize(width: 196, height: 46)),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.isMovableByWindowBackground = false
        panel.animationBehavior = .utilityWindow
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        panel.contentView = NSHostingView(
            rootView: DynamicAirView(
                state: state,
                onHoverChanged: { [weak self] hovering in
                    self?.handleHover(hovering)
                },
                onPinToggle: { [weak self] in
                    self?.togglePin()
                }
            )
        )

        positionPanel(size: compactSize)

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                let size = self.state.isExpanded ? self.expandedSize : self.compactSize
                self.positionPanel(size: size)
            }
        }
    }

    deinit {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
    }

    func show() {
        state.isVisible = true
        panel.orderFrontRegardless()
    }

    func hide() {
        state.isVisible = false
        panel.orderOut(nil)
    }

    func toggleVisibility() {
        state.isVisible ? hide() : show()
    }

    func toggle() {
        if state.isExpanded {
            setExpanded(false)
        } else {
            setExpanded(true)
        }
        panel.orderFrontRegardless()
    }

    func togglePin() {
        state.isPinned.toggle()
        if state.isPinned {
            cancelCollapse()
            show()
            setExpanded(true)
        } else {
            scheduleCollapse()
        }
    }

    private func handleHover(_ hovering: Bool) {
        isHovering = hovering
        if hovering {
            cancelCollapse()
            if !state.isExpanded {
                setExpanded(true)
            }
        } else {
            scheduleCollapse()
        }
    }

    private func scheduleCollapse() {
        cancelCollapse()
        guard !state.isPinned, !isHovering else { return }

        let work = DispatchWorkItem { [weak self] in
            guard let self, !self.state.isPinned else { return }
            self.setExpanded(false)
        }
        collapseWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: work)
    }

    private func cancelCollapse() {
        collapseWorkItem?.cancel()
        collapseWorkItem = nil
    }

    private func setExpanded(_ expanded: Bool) {
        guard state.isExpanded != expanded else { return }
        state.isExpanded = expanded

        let size = expanded ? expandedSize : compactSize
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.24
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(frame(for: size), display: true)
        }
    }

    private func positionPanel(size: NSSize) {
        panel.setFrame(frame(for: size), display: false)
    }

    private func frame(for size: NSSize) -> NSRect {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first(where: { $0.frame.contains(pointer) })
            ?? NSScreen.main
            ?? NSScreen.screens.first
        let screenFrame = screen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let x = screenFrame.midX - size.width / 2
        let y = screenFrame.maxY - size.height - 7
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }
}

@MainActor
final class DynamicAirState: ObservableObject {
    @Published var isExpanded = false
    @Published var isPinned = false
    @Published var isVisible = true
}
