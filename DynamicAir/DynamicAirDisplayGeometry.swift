import AppKit

/// Display geometry for positioning Dynamic Air without relying on model names.
/// NSScreen's safe-area and auxiliary-area values are public AppKit APIs.
enum DynamicAirDisplayGeometry {
    static func anchor(for screen: NSScreen) -> (centerX: CGFloat, topY: CGFloat, hasCameraHousing: Bool) {
        let bounds = screen.frame
        let left = screen.auxiliaryTopLeftArea
        let right = screen.auxiliaryTopRightArea
        let hasCameraHousing = screen.safeAreaInsets.top > 0

        let centerX: CGFloat
        if hasCameraHousing, let left, let right, right.minX > left.maxX {
            centerX = (left.maxX + right.minX) / 2
        } else {
            centerX = bounds.midX
        }

        return (centerX, bounds.maxY, hasCameraHousing)
    }
}
