import AppKit
import ApplicationServices
import Combine
import Foundation

struct MirroredNotification: Identifiable, Equatable {
    let id: String
    let appIdentifier: String
    let title: String
    let body: String
    let receivedAt: Date
}

/// Opt-in, best-effort reader for notification banners currently exposed
/// in Notification Center's accessibility tree. It does not read the
/// notification database or retrieve historical notifications.
@MainActor
final class NotificationMirrorActivity: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var statusMessage = "Off. Enable to mirror visible notification banners."
    @Published private(set) var notifications: [MirroredNotification] = []

    private let notificationCenterBundleID = "com.apple.notificationcenterui"
    private var timer: Timer?
    private var seenIDs = Set<String>()

    func toggle() {
        if isEnabled {
            stop()
            return
        }

        let options = [
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary

        guard AXIsProcessTrustedWithOptions(options) else {
            statusMessage = "Accessibility permission required. Enable Dynamic Air in System Settings, then tap again."
            return
        }

        isEnabled = true
        statusMessage = "Watching visible Notification Center banners only."
        scan()
        timer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.scan() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isEnabled = false
        statusMessage = "Off. No notifications are being monitored."
    }

    func clear() {
        notifications.removeAll()
        seenIDs.removeAll()
    }

    private func scan() {
        guard isEnabled else { return }
        guard AXIsProcessTrusted() else {
            stop()
            statusMessage = "Accessibility permission is no longer available."
            return
        }

        guard let process = NSRunningApplication.runningApplications(
            withBundleIdentifier: notificationCenterBundleID
        ).first else {
            statusMessage = "Notification Center is not currently exposing its UI."
            return
        }

        let appElement = AXUIElementCreateApplication(process.processIdentifier)
        var windowsValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            appElement,
            kAXWindowsAttribute as CFString,
            &windowsValue
        ) == .success,
        let windows = windowsValue as? [AXUIElement] else {
            statusMessage = "Notification Center accessibility tree is unavailable."
            return
        }

        for window in windows {
            collectVisibleBanners(from: window, depth: 0)
        }
    }

    private func collectVisibleBanners(from element: AXUIElement, depth: Int) {
        guard depth <= 10 else { return }

        let subrole = stringAttribute(element, "AXSubrole")
        if subrole == "AXNotificationCenterBanner" || subrole == "AXNotificationCenterAlert" {
            capture(element)
            return
        }

        var childrenValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            element,
            kAXChildrenAttribute as CFString,
            &childrenValue
        ) == .success,
        let children = childrenValue as? [AXUIElement] else { return }

        for child in children {
            collectVisibleBanners(from: child, depth: depth + 1)
        }
    }

    private func capture(_ element: AXUIElement) {
        let title = stringAttribute(element, "AXTitle")
            ?? stringAttribute(element, "AXLabel")
            ?? "Notification"
        let body = stringAttribute(element, "AXAttributedDescription")
            ?? stringAttribute(element, "AXDescription")
            ?? ""
        let appIdentifier = stringAttribute(element, "AXStackingIdentifier") ?? "Unknown app"

        let fingerprint = [appIdentifier, title, body].joined(separator: "|")
        guard !seenIDs.contains(fingerprint) else { return }
        seenIDs.insert(fingerprint)
        if seenIDs.count > 160 {
            seenIDs.removeAll(keepingCapacity: true)
            seenIDs.insert(fingerprint)
        }

        notifications.insert(
            MirroredNotification(
                id: fingerprint,
                appIdentifier: appIdentifier,
                title: title,
                body: body,
                receivedAt: .now
            ),
            at: 0
        )
        notifications = Array(notifications.prefix(8))
        statusMessage = "Mirroring visible banners. Captured \(notifications.count) recent item(s)."
    }

    private func stringAttribute(_ element: AXUIElement, _ name: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success,
              let value else { return nil }

        if let text = value as? String {
            return text.isEmpty ? nil : text
        }
        if let attributed = value as? NSAttributedString {
            let text = attributed.string.trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? nil : text
        }
        if let attributed = value as? CFAttributedString {
            let text = CFAttributedStringGetString(attributed) as String
            return text.isEmpty ? nil : text
        }
        return nil
    }
}
