import Foundation

enum Placement {
    static let topFraction = 0.22
    static let margin = 12.0
    static let iconGap = 6.0

    /// Centred, the top edge about 22% below the top of the screen, moved up if the panel would not fit.
    /// `frame` and `visible` are the screen's frame with and without menu bar and Dock.
    /// `offset` is how far the user has dragged it from there.
    static func origin(for size: CGSize, frame: CGRect, visible: CGRect, offset: CGVector = .zero) -> CGPoint {
        origin(for: size, home: home(for: size, frame: frame), visible: visible.insetBy(dx: margin, dy: margin), offset: offset)
    }

    /// Below the icon in the menu bar, closer to it than to the other edges of the screen.
    static func origin(for size: CGSize, below icon: CGRect, visible: CGRect, offset: CGVector = .zero) -> CGPoint {
        var usable = visible.insetBy(dx: margin, dy: margin)
        usable.size.height += margin - iconGap
        return origin(for: size, home: home(for: size, below: icon), visible: usable, offset: offset)
    }

    private static func origin(for size: CGSize, home: CGPoint, visible usable: CGRect, offset: CGVector) -> CGPoint {
        var x = home.x + offset.dx
        var y = home.y + offset.dy
        x = max(usable.minX, min(x, usable.maxX - size.width))
        // Bottom first, then top: if the panel is taller than the screen, its first rows stay visible.
        y = max(y, usable.minY)
        y = min(y, usable.maxY - size.height)
        return CGPoint(x: x.rounded(), y: y.rounded())
    }

    /// For a window that must stay readable while the panel is open: left of the panel's usual place,
    /// or at the lower edge if the screen is too narrow for both.
    static func beside(_ panel: CGSize, size: CGSize, frame: CGRect, visible: CGRect) -> CGPoint {
        let usable = visible.insetBy(dx: margin, dy: margin), home = home(for: panel, frame: frame)
        let left = home.x - 2 * margin - size.width
        guard left >= usable.minX else { return CGPoint(x: (frame.midX - size.width / 2).rounded(), y: usable.minY) }
        let y = max(usable.minY, min(home.y + panel.height - size.height, usable.maxY - size.height))
        return CGPoint(x: left.rounded(), y: y.rounded())
    }

    static func home(for size: CGSize, frame: CGRect) -> CGPoint {
        CGPoint(x: frame.midX - size.width / 2, y: frame.maxY - frame.height * topFraction - size.height)
    }

    static func home(for size: CGSize, below icon: CGRect) -> CGPoint {
        CGPoint(x: icon.midX - size.width / 2, y: icon.minY - iconGap - size.height)
    }

    /// Every screen shows the icon, but macOS may tell the place of another one than was clicked.
    /// Then it is where the pointer is, at the top of that screen.
    static func icon(_ icon: CGRect, clickedAt pointer: CGPoint, on screen: CGRect) -> CGRect {
        guard !screen.intersects(icon) else { return icon }
        return CGRect(x: pointer.x - icon.width / 2, y: screen.maxY - icon.height, width: icon.width, height: icon.height)
    }
}
