# Dynamic Air

**A native macOS top-screen utility by Pratham Tech.**

Dynamic Air is a lightweight, floating top-screen panel built with SwiftUI and AppKit. It expands on hover, can be pinned open, and gives you quick access to the date, clock, and Calendar.

## Features

- Native SwiftUI interface hosted in an AppKit floating panel.
- Compact top-centred pill with a live clock.
- Animated expansion and collapse.
- Hover-to-expand with a short delayed collapse.
- Click the pill or use the pin control to keep the panel open.
- Menu-bar controls to show or hide the panel, pin it, view app information, or quit.
- Live weekday, date, and local time.
- **Calendar** opens the macOS Calendar app.
- **Copy date** copies the current full date to the clipboard.
- Repositions when display configuration changes and opens on the display containing the pointer (or the primary display).

Dynamic Air does not pretend that decorative media controls are functional. It currently focuses on its top-panel, date, time, and quick-action features.

## Requirements

- macOS 13 Ventura or later
- Xcode 15 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Build from source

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

Select the **DynamicAir** scheme and build or run. Dynamic Air runs as a menu-bar utility and does not add a Dock icon.

You can also build from Terminal:

```sh
xcodebuild -project DynamicAir.xcodeproj -scheme DynamicAir -configuration Release -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO build
```

## Release builds

Pushing a version tag such as `v1.0.0` triggers the release workflow. GitHub Actions builds the app on a macOS runner, packages `Dynamic Air.app` as a ZIP, and attaches it to a GitHub Release.

The ZIP contains the app bundle. Because this project is not signed or notarized with a Developer ID certificate, macOS may show a security warning when opening a downloaded build. A public release should be signed and notarized before broad distribution.

## Project structure

```text
Dynamic-Air/
├── .github/
│   └── workflows/
│       ├── build.yml
│       └── release.yml
├── DynamicAir/
│   ├── DynamicAirApp.swift
│   ├── DynamicAirPanelController.swift
│   └── DynamicAirView.swift
├── project.yml
└── README.md
```

## Implementation notes

Dynamic Air is an independent recreation built with public SwiftUI and AppKit APIs. It does not access or reproduce Apple's private implementation.

The panel is positioned at the top centre of the selected display. macOS display layouts and menu-bar behaviour vary, so positioning should be tested on both notched and non-notched Macs, including multi-display setups.

## Contributing

Bug reports, compatibility testing, and focused pull requests are welcome. Please open an issue before proposing a major architectural change.

---

Made by **Pratham Tech**.
