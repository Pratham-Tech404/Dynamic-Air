# Dynamic Air

**A dynamic top-screen island for macOS. Built by Pratham Tech.**

Dynamic Air brings a compact, expandable activity island to the top of the Mac display. It is an independent SwiftUI and AppKit implementation inspired by the interaction model of Apple's Dynamic Island.

## Version 2.0 direction

Dynamic Air is no longer a floating clock widget. The interface is designed around an island that starts compact and expands into live activity controls.

### Included in this build

- Compact black island with animated expansion and collapse.
- Hover-to-expand and click-to-expand interactions.
- Pinning to keep the expanded island open.
- Menu-bar controls for visibility, expansion, pinning, About, and Quit.
- Live clock in the island.
- Focus timer with 1, 5, and 10 minute presets.
- Start, pause, and reset controls.
- Compact timer countdown while the island is collapsed.
- Calendar activity with a shortcut to macOS Calendar.
- Repositioning when display configuration changes.

### Not included yet

- System-wide Now Playing integration.
- Real-time notification mirroring.
- Download progress from arbitrary apps.
- Automatic discovery and exact geometry matching of every MacBook notch.
- Apple-private Dynamic Island APIs or implementation details.

These require separate integrations and testing. The interface does not display pretend playback controls.

## Requirements

- macOS 13 Ventura or later
- Xcode 15 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Build

Install XcodeGen:

```sh
brew install xcodegen
```

Generate and open the Xcode project:

```sh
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

## Releases

Pushing a tag such as `v2.0.0` triggers the macOS release workflow. It builds the app, packages `Dynamic Air.app` into a ZIP, and attaches the ZIP to a GitHub Release.

The current workflow creates an unsigned, unnotarized build. A public production distribution should be Developer ID signed and notarized.

## Project structure

```text
Dynamic-Air/
├── .github/workflows/
│   ├── build.yml
│   └── release.yml
├── DynamicAir/
│   ├── DynamicAirApp.swift
│   ├── DynamicAirPanelController.swift
│   └── DynamicAirView.swift
├── project.yml
└── README.md
```

## Technical notes

Dynamic Air uses public SwiftUI and AppKit APIs. It is an independent recreation, not Apple's private implementation. Positioning is currently centred at the top of the active display; notch-specific geometry and multi-display edge cases still need real-device validation.

---

Made by **Pratham Tech**.
