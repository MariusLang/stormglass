import AppKit
import SwiftUI

/// Lies under the glass and takes the mouse there: dragging, hovering, double-clicking.
final class HandleView: NSView {
    var onDrag: ((CGVector) -> Void)?
    var onDrop: (() -> Void)?
    var onDoubleClick: (() -> Void)?
    var onHover: ((Bool) -> Void)?
    var onSettings: (() -> Void)?
    private var last: NSPoint?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func isAccessibilityElement() -> Bool { false }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        // It follows the view by itself. A new one would not know that the pointer was inside and never report its exit.
        guard trackingAreas.isEmpty else { return }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { onHover?(true) }
    override func mouseExited(with event: NSEvent) { onHover?(false) }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 { onDoubleClick?() } else { last = NSEvent.mouseLocation }
    }
    override func mouseDragged(with event: NSEvent) {
        // Screen coordinates: those of the window move along with it.
        let now = NSEvent.mouseLocation
        if let last { onDrag?(CGVector(dx: now.x - last.x, dy: now.y - last.y)) }
        last = now
    }
    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        menu.addItem(withTitle: "Settings…", action: #selector(openSettings), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Stormglass", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "").target = NSApp
        return menu
    }
    @objc private func openSettings() { onSettings?() }

    override func mouseUp(with event: NSEvent) {
        if last != nil { onDrop?() }
        last = nil
    }
}

@MainActor @Observable
final class ControlsModel {
    var isPinned = false
    var isExpanded = false
    /// Not below the menu bar icon: a click on the icon closes the panel there, and so does one elsewhere unless it is kept open.
    var showsClose = true
    /// Set after the buttons are drawn, and not observed: views must look them up at the click, not keep a copy.
    @ObservationIgnored var onExpand: () -> Void = {}
    @ObservationIgnored var onPin: () -> Void = {}
    @ObservationIgnored var onSettings: () -> Void = {}
    @ObservationIgnored var onClose: () -> Void = {}
    @ObservationIgnored var onHover: (Bool) -> Void = { _ in }
}

/// Small buttons on the panel's edge, there only while the pointer is on the panel.
struct ControlsView: View {
    static func size(showsClose: Bool) -> CGSize { CGSize(width: showsClose ? 126 : 96, height: 30) }
    let model: ControlsModel

    var body: some View {
        HStack(spacing: 2) {
            button(model.isExpanded ? "Show less" : "Show the top 3 (⇧)",
                   model.isExpanded ? "chevron.up" : "chevron.down") { model.onExpand() }
            button(model.isPinned ? "Do not keep open (⌥)" : "Keep open (⌥)", model.isPinned ? "pin.fill" : "pin") { model.onPin() }
            button("Settings", "gearshape") { model.onSettings() }
            if model.showsClose { button("Close", "xmark") { model.onClose() } }
        }
        .frame(width: size.width, height: size.height)
        .glassEffect(.regular, in: .capsule)
        .onHover { model.onHover($0) }
    }

    private var size: CGSize { Self.size(showsClose: model.showsClose) }

    private func button(_ title: String, _ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12, weight: .semibold))
                .frame(width: 28, height: 26).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .help(title)
        .accessibilityLabel(title)
    }
}

/// The panel never becomes key, so without this the first click would be swallowed.
final class ClickThroughHost<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
