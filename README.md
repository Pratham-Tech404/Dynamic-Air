# Dynamic Air

**A free, open-source native macOS utility.**

Dynamic Air recreates an expanding top-screen interface as a lightweight macOS experience, using SwiftUI for its interface and AppKit for its floating panel.

## Current implementation

- Native SwiftUI interface hosted in an AppKit `NSPanel`.
- Compact top-centred pill with a live clock.
- Animated expansion and collapse.
- Hover and click interactions.
- Menu-bar item to toggle the panel.
- Designed to work independently of a physical display notch.

The expanded media controls are currently a UI prototype. The play/pause button changes its visual state only; it is not connected to a music player yet.

## Requirements

- macOS 13 Ventura or later
- Xcode 15 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Build

Install XcodeGen if it is not already installed:

```sh
brew install xcodegen
```

Generate and open the Xcode project:

```sh
xcodegen generate
open DynamicAir.xcodeproj
```

Select the **DynamicAir** scheme and run it. The app runs as a menu-bar utility, without a Dock icon.

## Project structure

```text
Dynamic-Air/
├── DynamicAir/
│   ├── DynamicAirApp.swift
│   ├── DynamicAirPanelController.swift
│   └── DynamicAirView.swift
├── project.yml
└── README.md
```

## Design and implementation notes

Dynamic Air is an independent recreation. It does not use or claim access to Apple's private implementation or internal APIs. The app uses public SwiftUI and AppKit APIs.

The current panel is positioned relative to the primary screen. Multi-display placement, notch-aware positioning, accessibility settings, media-session integration, and polished lifecycle behavior remain future work.

## Distribution

The intended deliverable is a standalone `Dynamic Air.app`. A ZIP archive may be used to distribute the app. A DMG installer is not the project's target distribution format.

## Contributing

Contributions, testing, and thoughtful feedback are welcome. Please open an issue before making large or architectural changes.

---

Made by **Pratham Tech**.
