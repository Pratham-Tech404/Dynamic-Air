# Dynamic Air

**A dynamic top-screen island for macOS. Built by Pratham Tech.**

Dynamic Air brings a compact, expandable activity island to the top of the Mac display. It is an independent SwiftUI and AppKit implementation inspired by the interaction model of Apple's Dynamic Island.

## Live activities

- **Music:** Uses the bundled MediaRemote Adapter helper for system-wide Now Playing metadata, including artwork and live updates. The helper runs through Apple's system Perl interpreter rather than loading MediaRemote directly inside Dynamic Air. Music.app and Spotify Apple Events automation remain as fallbacks. Playback controls use the existing user-authorized Music/Spotify automation path.
- **Downloads:** Monitors a folder selected by the user, reports file names and sizes, and identifies common temporary download extensions and files whose sizes are changing. Choose the browser's download folder to monitor it.
- **Alerts:** Shows an in-app activity feed and can send macOS notifications for Dynamic Air events such as timer completion and detected download completion. Notification permission is optional.
- **Notification mirror (experimental):** When explicitly enabled, uses macOS Accessibility APIs to inspect notification banners currently exposed by Notification Center. Requires the user to grant Accessibility permission. It is best-effort, only sees banners while they are exposed, and does not read notification history or the private notification database.
- **Timer:** Focus timer with 1, 5, and 10 minute presets, start, pause, reset, and compact countdown.
- **Date:** Date display and a shortcut to macOS Calendar.

## MediaRemote helper

Dynamic Air bundles the [MediaRemote Adapter](https://github.com/ungive/mediaremote-adapter) by Jonas van den Berg (BSD 3-Clause License). The helper is built for Apple Silicon and Intel Macs, then launched through `/usr/bin/perl`. Its JSON stream supplies system-wide track metadata and artwork on supported macOS versions. The app falls back to Music.app and Spotify automation if the helper is absent, exits, or returns no active media.

MediaRemote is a private, undocumented Apple framework. Apple may change or close this workaround in a future macOS release. The helper does not make the API public or guarantee that every media player publishes metadata. The adapter's own test mode can briefly create a synthetic media entry, so Dynamic Air does not run that test automatically at startup.

To prepare the bundled helper, install CMake and run:

```sh
brew install cmake
bash Scripts/prepare-mediaremote-adapter.sh
```

The script downloads a pinned upstream revision, builds a universal framework and test client, and copies the helper resources into `Vendor/MediaRemoteAdapter`. The upstream source and its BSD 3-Clause license are kept separate from Dynamic Air's own code.

## Important macOS limitations

macOS does not provide a public API for arbitrary third-party notification access. Dynamic Air's experimental mirror reads only notification banner elements that Notification Center exposes through the Accessibility tree, after the user explicitly enables it and grants Accessibility permission. It is not a background notification feed: banners may be missed, accessibility attributes vary by macOS version, and older notifications are not recovered. Dynamic Air does **not** scrape the private notification database.

Download monitoring is limited to the folder the user selects. It cannot reliably inspect every app's private download state, and browser-specific temporary-file behaviour varies.

## Requirements

- macOS 13 Ventura or later
- Xcode 15 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)
- CMake 3.15 or later (for building the MediaRemote helper)

## Build

```sh
brew install xcodegen cmake
git clone https://github.com/Pratham-Tech404/Dynamic-Air.git
cd Dynamic-Air
bash Scripts/prepare-mediaremote-adapter.sh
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
- **Folder access:** Choose the folder to monitor in the Files activity. If access is denied after restarting, choose the folder again.
- **Notifications:** Enable macOS alerts from the Alerts activity when desired.
- **Notification mirroring:** Select Enable in the Alerts activity and grant Dynamic Air Accessibility access in System Settings > Privacy & Security > Accessibility. Stop mirroring at any time with the Stop control. Captured text is held in memory only and limited to the latest eight visible banners.

## Releases

Pushing a tag such as `v2.4.0` triggers the macOS release workflow. The current workflow creates an unsigned, unnotarized build. A public production distribution should be Developer ID signed and notarized.

---

Made by **Pratham Tech**.
