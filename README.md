# Dynamic-Air

**A free, open-source macOS utility by Pratham Tech.**

Dynamic-Air recreates the expanding top-screen interface seen on modern laptops as a native macOS experience.

The project was previously called **PT Dynamic**. It was renamed to **Dynamic-Air**; it is the same project, not a separate successor.

## Goals

- Recreate the compact-to-expanded top-screen interaction with fluid animation.
- Work on both MacBook Air and MacBook Pro.
- Avoid depending on a physical display notch, so the experience is not limited to one Mac model.
- Ship as a standalone `Dynamic-Air.app`, rather than requiring a disk-image installer.
- Remain free and open source. Dynamic-Air is a community utility, not a commercial product.

## Platform and implementation

The project is being developed for macOS with native Apple technologies. The intended implementation uses SwiftUI for the interface and AppKit where lower-level window behavior is needed.

This is an independent recreation. It does not use or claim access to Apple's private implementation or internal APIs.

## Project status

**In development.** The repository is being established and implementation details will be documented as they become available. Features should not be considered complete until they are implemented and tested.

## Distribution

The intended deliverable is the standalone `Dynamic-Air.app`. A ZIP archive may be used to distribute the app. A DMG installer is not the project's target distribution format.

## Contributing

Contributions, testing, and thoughtful feedback are welcome. Please open an issue before making large or architectural changes.

## Project history

- **PT Dynamic** — original project name.
- **Dynamic-Air** — current name.

---

Made by **Pratham Tech**.
