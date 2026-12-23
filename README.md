# Dynamic Air

**A dynamic top-screen island for macOS. Built by Pratham Tech.**

Dynamic Air brings a compact, expandable activity island to the top of the Mac display. It is an independent SwiftUI and AppKit implementation inspired by the interaction model of Apple's Dynamic Island.

## Live activities

- **Music:** Reads the current track from Music.app or Spotify using macOS Apple Events automation. Provides play/pause, previous, next, and refresh controls. macOS asks permission before Dynamic Air can control another app.
- **Downloads:** Monitors a folder selected by the user, reports file names and sizes, and identifies common temporary download extensions and files whose sizes are changing. Choose the browser's download folder to monitor it.
- **Alerts:** Shows an in-app activity feed and can send macOS notifications for Dynamic Air events such as timer completion and detected download completion. Notification permission is optional.
- **Notification mirror (experimental):** When explicitly enabled, uses macOS Accessibility APIs to inspect notification banners currently exposed by Notification Center. Requires the user to grant Accessibility permission. It is best-effort, only sees banners while they are exposed, and does not read notification history or the private notification database.
- **Timer:** Focus timer with 1, 5, and 10 minute presets, start, pause, reset, and compact countdown.
- **Date:** Date display and a shortcut to macOS Calendar.

## Important macOS limitation

macOS does not provide a public API for arbitrary third-party notification access. Dynamic Air's experimental mirror reads only notification banner elements that Notification Center exposes through the Accessibility tree, after the user explicitly enables it and grants Accessibility permission. It is not a background notification feed: banners may be missed, accessibility attributes vary by macOS version, and older notifications are not recovered. Dynamic Air does **not** scrape the private notification database.

Download monitoring is limited to the folder the user selects. It cannot reliably inspect every app's private download state, and browser-specific temporary-file behaviour varies.

## Requirements

- macOS 13 Ventura or later
- Xcode 15 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Build

```sh
brew install xcodegen
git clone https://github.com/Pratham-Tech404/Dynamic-Air.git
cd Dynamic-Air
xcodegen generate
open DynamicAir.xcodeproj
```

Select the **DynamicAir** scheme and run. Dynamic Air runs as a menu-bar utility without a Dock icon.

Command-line build:

```sh
xcodebuild -project DynamicAir.xcodeproj -scheme DynamicAir -configuration Release -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

## Permissions

- **Automation:** macOS may ask permission for Dynamic Air to control Music.app or Spotify.
- **Folder access:** Choose the folder to monitor in the Files activity. If access is denied after restarting, choose it again.
- **Notifications:** Enable macOS alerts from the Alerts activity when desired.
- **Notification mirroring:** Select Enable in the Alerts activity and grant Dynamic Air Accessibility access in System Settings > Privacy & Security > Accessibility. Stop mirroring at any time with the Stop control. Captured text is held in memory only and limited to the latest eight visible banners.

## Releases

Pushing a tag such as `v2.1.0` triggers the macOS release workflow. The current workflow creates an unsigned, unnotarized build. A public production distribution should be Developer ID signed and notarized.

## Technical notes

Dynamic Air uses public SwiftUI, AppKit, Apple Events, UserNotifications, and Foundation APIs, plus an isolated experimental runtime bridge to the private MediaRemote framework for system-wide now-playing metadata. If the framework or symbol is unavailable, media metadata falls back to Music.app and Spotify automation. Playback controls remain on the user-authorized Apple Events path.

Notch positioning uses AppKit's screen safe-area and auxiliary top-area geometry instead of hardcoded Mac model dimensions. The private MediaRemote bridge is undocumented, may stop working across macOS releases, and has not been verified on every supported OS version. Reports indicate that macOS 15.4 and later enforce a private entitlement for MediaRemote access, so ordinary third-party clients may be denied even when the symbol exists. Dynamic Air falls back to the authorized Music.app and Spotify automation path; it does not disable SIP, inject code into system processes, or attempt to forge Apple entitlements. Dynamic Air does not use private notification APIs or claim arbitrary notification mirroring.

---

Made by **Pratham Tech**.
