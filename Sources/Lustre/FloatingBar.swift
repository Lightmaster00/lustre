import AppKit
import SwiftUI

/// The bar that opens below the menu bar with the icons of the Floating Bar section.
@MainActor
final class FloatingBarController {
    private let sections: MenuBarSections
    private let actions: ItemActions
    private var panel: FloatingPanel?
    private var monitors: [Any] = []

    init(sections: MenuBarSections, actions: ItemActions) {
        self.sections = sections
        self.actions = actions
    }

    var isOpen: Bool { panel != nil }

    func toggle() {
        isOpen ? close() : open()
    }

    func open() {
        close()
        guard Permissions.accessibility else {
            Permissions.requestAccessibility()
            return
        }
        let zone: Zone = Prefs.shared.floatingBarEnabled ? .floating : .hidden
        let items = MenuBarScanner.scan(sections: sections).filter { $0.section == zone }
        Task { await ItemIcons.shared.refresh(items) }

        let view = FloatingBarView(items: items, icons: ItemIcons.shared) { [weak self] item in
            self?.close()
            self?.actions.open(item)
        }
        let host = FirstMouseHostingView(rootView: view)
        let size = host.fittingSize
        host.frame = CGRect(origin: .zero, size: size)
        let p = FloatingPanel(size: size)
        p.contentView = host

        let screen = NSScreen.screens.first { s in
            sections.mainIconFrame.map { s.frame.intersects($0) } ?? false
        } ?? NSScreen.underMouse
        let anchorX = sections.mainIconFrame?.midX ?? NSEvent.mouseLocation.x
        var x = anchorX - size.width / 2
        x = min(max(x, screen.frame.minX + 6), screen.frame.maxX - size.width - 6)
        let y = screen.menuBarFrame.minY - size.height - 2
        p.setFrameOrigin(CGPoint(x: x, y: y))
        p.alphaValue = 0
        p.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.15
            p.animator().alphaValue = 1
        }
        panel = p

        for mask: NSEvent.EventTypeMask in [.leftMouseDown, .rightMouseDown] {
            if let m = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
                MainActor.assumeIsolated { self?.close() }
            }) { monitors.append(m) }
        }
        if let m = NSEvent.addGlobalMonitorForEvents(matching: .keyDown, handler: { [weak self] event in
            let escape = event.keyCode == 53
            MainActor.assumeIsolated { if escape { self?.close() } }
        }) { monitors.append(m) }
    }

    func close() {
        for m in monitors { NSEvent.removeMonitor(m) }
        monitors = []
        panel?.orderOut(nil)
        panel = nil
    }
}

struct FloatingBarView: View {
    let items: [MenuBarItem]
    @ObservedObject var icons: ItemIcons
    let onPick: (MenuBarItem) -> Void

    var body: some View {
        HStack(spacing: 2) {
            if items.isEmpty {
                Text(S.floatingEmpty)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
            } else {
                ForEach(items.reversed()) { item in
                    FloatingBarButton(item: item, image: icons.image(for: item)) { onPick(item) }
                }
            }
        }
        .padding(6)
        .hudBackground(cornerRadius: 13)
        .padding(12)
    }
}

private struct FloatingBarButton: View {
    let item: MenuBarItem
    let image: NSImage
    let action: () -> Void
    @State private var hover = false

    var body: some View {
        Button(action: action) {
            Image(nsImage: image)
                .renderingMode(image.isTemplate ? .template : .original)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: max(18, min(60, item.frame.width - 8)), height: 18)
                .padding(.horizontal, 6)
                .frame(height: 28)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(hover ? 0.12 : 0)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hover = $0 }
        .help(item.displayName)
    }
}
