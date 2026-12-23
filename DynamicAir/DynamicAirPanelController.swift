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
    private let music = MusicActivity()
    private let downloads = DownloadActivity()
    private let alerts = AlertActivity()
    private let notificationMirror = NotificationMirrorActivity()
    private let compactSize = NSSize(width: 178, height: 38)
    private let expandedSize = NSSize(width: 410, height: 270)
    private var collapseWorkItem: DispatchWorkItem?
    private var isHovering = false
    private var screenObserver: NSObjectProtocol?
    private var timerMonitor: Timer?

    init() {
        panel = DynamicAirPanel(
            contentRect: NSRect(origin: .zero, size: NSSize(width: 178, height: 38)),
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
        panel.isMovableByWindowBackground = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        downloads.restoreFolder()
        timerMonitor = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.state.isTimerRunning else { return }
                let wasRunning = self.state.isTimerRunning
                self.state.synchroniseTimer(at: .now)
                if wasRunning && !self.state.isTimerRunning {
                    self.alerts.add("Timer complete", detail: "Your Dynamic Air focus timer has finished.")
                }
            }
        }
        panel.contentView = NSHostingView(
            rootView: DynamicAirView(
                state: state,
                music: music,
                downloads: downloads,
                alerts: alerts,
                notificationMirror: notificationMirror,
                onHoverChanged: { [weak self] in self?.handleHover($0) },
                onExpansionToggle: { [weak self] in self?.toggleExpanded() },
                onPinToggle: { [weak self] in self?.togglePin() }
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
                self.positionPanel(size: self.state.isExpanded ? self.expandedSize : self.compactSize)
            }
        }
    }

    deinit {
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
    }

    func show() {
        state.isVisible = true
        panel.orderFrontRegardless()
    }

    func hide() {
        state.isVisible = false
        panel.orderOut(nil)
    }

    func toggleVisibility() { state.isVisible ? hide() : show() }

    func toggleExpanded() {
        cancelCollapse()
        setExpanded(!state.isExpanded)
        panel.orderFrontRegardless()
    }

    func togglePin() {
        state.isPinned.toggle()
        if state.isPinned {
            cancelCollapse()
            show()
            setExpanded(true)
        } else if !isHovering {
            scheduleCollapse()
        }
    }

    private func handleHover(_ hovering: Bool) {
        isHovering = hovering
        if hovering {
            cancelCollapse()
            if !state.isExpanded { setExpanded(true) }
        } else {
            scheduleCollapse()
        }
    }

    private func scheduleCollapse() {
        cancelCollapse()
        guard !state.isPinned, !isHovering else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self, !self.state.isPinned, !self.isHovering else { return }
            self.setExpanded(false)
        }
        collapseWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.65, execute: work)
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
            context.duration = 0.30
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
        guard let screen else {
            return NSRect(x: 631, y: 860, width: size.width, height: size.height)
        }
        let anchor = DynamicAirDisplayGeometry.anchor(for: screen)
        return NSRect(
            x: anchor.centerX - size.width / 2,
            y: anchor.topY - size.height - 2,
            width: size.width,
            height: size.height
        )
    }
}

@MainActor
final class DynamicAirState: ObservableObject {
    enum Activity: String, CaseIterable, Identifiable {
        case timer = "Timer"
        case calendar = "Date"
        case music = "Music"
        case downloads = "Files"
        case alerts = "Alerts"
        var id: String { rawValue }
        var symbol: String {
            switch self {
            case .timer: return "timer"
            case .calendar: return "calendar"
            case .music: return "waveform"
            case .downloads: return "arrow.down.circle"
            case .alerts: return "bell"
            }
        }
    }

    @Published var isExpanded = false
    @Published var isPinned = false
    @Published var isVisible = true
    @Published var selectedActivity: Activity = .timer
    @Published var timerEndDate: Date?
    @Published var pausedTimerRemaining: TimeInterval = 300
    @Published var isTimerRunning = false

    func remainingTime(at date: Date = .now) -> TimeInterval {
        guard isTimerRunning, let timerEndDate else { return pausedTimerRemaining }
        return max(0, timerEndDate.timeIntervalSince(date))
    }

    func startTimer() {
        guard pausedTimerRemaining > 0 else { return }
        timerEndDate = Date.now.addingTimeInterval(pausedTimerRemaining)
        isTimerRunning = true
    }

    func pauseTimer() {
        pausedTimerRemaining = remainingTime()
        timerEndDate = nil
        isTimerRunning = false
    }

    func resetTimer(to seconds: TimeInterval = 300) {
        timerEndDate = nil
        pausedTimerRemaining = seconds
        isTimerRunning = false
    }

    func synchroniseTimer(at date: Date) {
        guard isTimerRunning, remainingTime(at: date) <= 0 else { return }
        timerEndDate = nil
        pausedTimerRemaining = 0
        isTimerRunning = false
    }
}
