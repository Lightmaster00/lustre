import AppKit
import ApplicationServices
import ScreenCaptureKit
import SwiftUI

/// The three places an icon can live.
enum Zone: String, CaseIterable, Codable, Identifiable {
    case visible, hidden, floating
    var id: String { rawValue }

    var title: String {
        switch self {
        case .visible: return S.sectionVisible
        case .hidden: return S.sectionHidden
        case .floating: return S.sectionFloating
        }
    }

    var shortTitle: String {
        switch self {
        case .visible: return S.zoneVisibleShort
        case .hidden: return S.zoneHiddenShort
        case .floating: return S.zoneRemovedShort
        }
    }

    var help: String {
        switch self {
        case .visible: return S.sectionVisibleHelp
        case .hidden: return S.sectionHiddenHelp
        case .floating: return S.sectionFloatingHelp
        }
    }

    var symbol: String {
        switch self {
        case .visible: return "eye"
        case .hidden: return "eye.slash"
        case .floating: return "minus.circle"
        }
    }
}

/// An icon in the menu bar, owned by another app.
struct MenuBarItem: Identifiable {
    let id: String
    let pid: pid_t
    let appName: String
    let bundleID: String?
    let title: String
    /// Quartz coordinates (origin top left of the primary screen).
    let frame: CGRect
    let section: Zone
    let element: AXUIElement

    var displayName: String {
        let t = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? appName : t
    }

    /// Classifies an icon by comparing its right edge with the separators' left edges.
    static func classify(itemMaxX: CGFloat, hiddenSeparatorMinX: CGFloat?, floatingSeparatorMinX: CGFloat?) -> Zone {
        if let f = floatingSeparatorMinX, itemMaxX <= f + 2 { return .floating }
        if let h = hiddenSeparatorMinX, itemMaxX <= h + 2 { return .hidden }
        return .visible
    }
}

// MARK: - Accessibility helpers

enum AX {
    static func value(_ element: AXUIElement, _ attribute: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value
    }

    static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        value(element, attribute) as? String
    }

    /// The first attribute with a non-empty text value, or "".
    static func firstNonEmpty(_ element: AXUIElement, _ attributes: [String]) -> String {
        for attribute in attributes {
            if let value = string(element, attribute), !value.isEmpty { return value }
        }
        return ""
    }

    static func element(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        guard let v = value(element, attribute), CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement)
    }

    static func children(_ element: AXUIElement) -> [AXUIElement] {
        (value(element, kAXChildrenAttribute) as? [AXUIElement]) ?? []
    }

    static func frame(_ element: AXUIElement) -> CGRect? {
        guard let p = value(element, kAXPositionAttribute), CFGetTypeID(p) == AXValueGetTypeID(),
              let s = value(element, kAXSizeAttribute), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(p as! AXValue, .cgPoint, &point)
        AXValueGetValue(s as! AXValue, .cgSize, &size)
        return CGRect(origin: point, size: size)
    }

    static func app(_ pid: pid_t) -> AXUIElement {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.3)
        return app
    }
}

// MARK: - Window server

enum WindowServer {
    static let statusLevel = Int(CGWindowLevelForKey(.statusWindow))
    static let popUpLevel = Int(CGWindowLevelForKey(.popUpMenuWindow))

    struct Info {
        let id: CGWindowID
        let pid: pid_t
        let layer: Int
        let bounds: CGRect
        let owner: String
    }

    static func windows(onScreenOnly: Bool) -> [Info] {
        let options: CGWindowListOption = onScreenOnly ? [.optionOnScreenOnly, .excludeDesktopElements] : [.optionAll]
        guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else { return [] }
        return list.compactMap { w in
            guard let id = w[kCGWindowNumber as String] as? CGWindowID,
                  let pid = w[kCGWindowOwnerPID as String] as? pid_t,
                  let layer = w[kCGWindowLayer as String] as? Int,
                  let dict = w[kCGWindowBounds as String] as? NSDictionary,
                  let bounds = CGRect(dictionaryRepresentation: dict as CFDictionary) else { return nil }
            return Info(id: id, pid: pid, layer: layer, bounds: bounds, owner: w[kCGWindowOwnerName as String] as? String ?? "")
        }
    }

    /// Is a menu (or a status item's popover) open right now?
    static func isMenuOpen() -> Bool {
        let barHeight = NSScreen.screens.map(\.menuBarHeight).max() ?? 24
        return windows(onScreenOnly: true).contains { w in
            if w.layer == popUpLevel { return true }
            // Popovers of menu bar apps live at the status level, but are taller than the bar.
            return w.layer == statusLevel && w.bounds.height > barHeight + 6 && w.pid != getpid()
        }
    }
}

// MARK: - Geometry of the menu bar (cached, cheap to query often)

@MainActor
final class MenuBarGeometry {
    static let shared = MenuBarGeometry()

    private var menusMaxX: CGFloat?
    private var itemsMinX: [CGDirectDisplayID: CGFloat] = [:]
    private var refreshed = Date.distantPast

    private func refreshIfNeeded() {
        guard Date().timeIntervalSince(refreshed) > 1 else { return }
        refreshed = Date()
        menusMaxX = Self.appMenusMaxX()
        itemsMinX = [:]
        let flippedScreens = NSScreen.screens.map { ($0.displayID, Coords.flip($0.menuBarFrame)) }
        for w in WindowServer.windows(onScreenOnly: true) where w.layer == WindowServer.statusLevel {
            // Expanded separators are thousands of points wide: they aren't icons.
            guard w.bounds.width < 400 else { continue }
            for (id, bar) in flippedScreens where bar.intersects(w.bounds) && w.bounds.height <= bar.height + 2 {
                itemsMinX[id] = min(itemsMinX[id] ?? .greatestFiniteMagnitude, w.bounds.minX)
            }
        }
    }

    func invalidate() { refreshed = .distantPast }

    /// Right edge of the frontmost app's menus (File, Edit…).
    func appMenusMaxX() -> CGFloat? {
        refreshIfNeeded()
        return menusMaxX
    }

    /// Left edge of the icons shown on this screen's menu bar.
    func statusItemsMinX(on screen: NSScreen) -> CGFloat? {
        refreshIfNeeded()
        return itemsMinX[screen.displayID]
    }

    /// Is this point (Cocoa coordinates) over the empty space between the app menus and the icons?
    func isOverEmptyArea(_ p: CGPoint) -> Bool {
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(p, $0.frame, false) }),
              screen.menuBarFrame.contains(p) else { return false }
        let menusEnd = appMenusMaxX() ?? screen.frame.midX
        let itemsStart = statusItemsMinX(on: screen) ?? screen.frame.maxX
        return p.x > menusEnd + 6 && p.x < itemsStart - 4
    }

    func isInMenuBar(_ p: CGPoint) -> Bool {
        NSScreen.screens.contains { $0.menuBarFrame.contains(p) }
    }

    private static func appMenusMaxX() -> CGFloat? {
        guard Permissions.accessibility, let front = NSWorkspace.shared.frontmostApplication else { return nil }
        let app = AX.app(front.processIdentifier)
        guard let bar = AX.element(app, kAXMenuBarAttribute) else { return nil }
        return AX.children(bar).compactMap { AX.frame($0)?.maxX }.max()
    }
}

// MARK: - Scanner

@MainActor
enum MenuBarScanner {
    /// Every icon of the other apps, from right to left.
    static func scan(sections: MenuBarSections) -> [MenuBarItem] {
        guard Permissions.accessibility else { return [] }
        let me = getpid()
        var pids: [pid_t] = []
        for w in WindowServer.windows(onScreenOnly: false)
        where w.layer == WindowServer.statusLevel && w.pid != me && !pids.contains(w.pid) {
            pids.append(w.pid)
        }
        let separators = sections.separatorEdges()
        var items: [MenuBarItem] = []
        for pid in pids {
            let app = AX.app(pid)
            guard let extras = AX.element(app, "AXExtrasMenuBar") else { continue }
            let running = NSRunningApplication(processIdentifier: pid)
            let appName = running?.localizedName ?? "App"
            var seen: [String: Int] = [:]
            for child in AX.children(extras) {
                guard let frame = AX.frame(child), frame.width > 0 else { continue }
                let title = AX.firstNonEmpty(child, [kAXTitleAttribute, kAXDescriptionAttribute,
                                                     kAXHelpAttribute, kAXIdentifierAttribute])
                let base = "\(running?.bundleIdentifier ?? appName)|\(title)"
                let n = seen[base, default: 0]
                seen[base] = n + 1
                let section = MenuBarItem.classify(itemMaxX: frame.maxX,
                                                   hiddenSeparatorMinX: separators.hidden,
                                                   floatingSeparatorMinX: separators.floating)
                items.append(MenuBarItem(id: "\(base)|\(n)", pid: pid, appName: appName,
                                         bundleID: running?.bundleIdentifier, title: title,
                                         frame: frame, section: section, element: child))
            }
        }
        return items.sorted { $0.frame.minX > $1.frame.minX }
    }

    static func press(_ item: MenuBarItem) {
        if AXUIElementPerformAction(item.element, kAXPressAction as CFString) == .success { return }
        if AXUIElementPerformAction(item.element, "AXShowMenu" as CFString) == .success { return }
        // Last resort: a real click on the icon.
        let current = AX.frame(item.element) ?? item.frame
        let p = CGPoint(x: current.midX, y: current.midY)
        Mouse.click(at: p)
    }
}

// MARK: - Synthetic mouse

enum Mouse {
    static func post(_ type: CGEventType, _ p: CGPoint, flags: CGEventFlags = []) {
        guard let e = CGEvent(mouseEventSource: CGEventSource(stateID: .hidSystemState),
                              mouseType: type, mouseCursorPosition: p, mouseButton: .left) else { return }
        e.flags = flags
        e.post(tap: .cghidEventTap)
    }

    static func click(at p: CGPoint) {
        post(.leftMouseDown, p)
        post(.leftMouseUp, p)
    }

    /// ⌘-drag, the way macOS lets you rearrange menu bar icons. Coordinates in Quartz space.
    static func commandDrag(from a: CGPoint, to b: CGPoint) async {
        let original = CGEvent(source: nil)?.location
        post(.mouseMoved, a)
        try? await Task.sleep(nanoseconds: 40_000_000)
        post(.leftMouseDown, a, flags: .maskCommand)
        try? await Task.sleep(nanoseconds: 120_000_000)
        let steps = 16
        for i in 1...steps {
            let t = CGFloat(i) / CGFloat(steps)
            post(.leftMouseDragged, CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t), flags: .maskCommand)
            try? await Task.sleep(nanoseconds: 14_000_000)
        }
        try? await Task.sleep(nanoseconds: 120_000_000)
        post(.leftMouseUp, b, flags: .maskCommand)
        try? await Task.sleep(nanoseconds: 60_000_000)
        if let original { CGWarpMouseCursorPosition(original) }
    }
}

// MARK: - Actions on icons

@MainActor
final class ItemActions {
    let sections: MenuBarSections

    init(sections: MenuBarSections) {
        self.sections = sections
    }

    /// Opens an icon's menu, revealing its section for the time it's in use.
    func open(_ item: MenuBarItem) {
        guard Permissions.accessibility else {
            Permissions.requestAccessibility()
            return
        }
        Task { @MainActor in
            switch item.section {
            case .visible:
                break
            case .hidden:
                if sections.state == .hidden { sections.setState(.shown) }
            case .floating:
                sections.setState(.all)
            }
            if item.section != .visible {
                try? await Task.sleep(nanoseconds: 300_000_000)
            }
            MenuBarScanner.press(item)
            sections.noteActivity()
        }
    }

    /// Turns the Removed section on with ⋮ left of every icon, so nothing gets removed by accident.
    func enableRemovedSection() async {
        let prefs = Prefs.shared
        if !prefs.floatingBarEnabled { prefs.floatingBarEnabled = true }
        guard Permissions.accessibility else { return }
        sections.holdOpen = true
        defer { sections.holdOpen = false; sections.noteActivity() }
        sections.setState(.all)
        try? await Task.sleep(nanoseconds: 450_000_000)
        guard let separator = sections.separatorFrame(.floating) else { return }
        let removed = MenuBarScanner.scan(sections: sections).filter { $0.frame.maxX <= separator.minX + 2 }
        guard let leftmost = removed.map(\.frame.minX).min() else { return }
        await Mouse.commandDrag(from: CGPoint(x: separator.midX, y: separator.midY),
                                to: CGPoint(x: leftmost + 2, y: separator.midY))
        try? await Task.sleep(nanoseconds: 300_000_000)
    }

    /// Moves an icon to another section with a ⌘-drag. Returns false if it couldn't be done.
    @discardableResult
    func move(_ item: MenuBarItem, to target: Zone) async -> Bool {
        guard item.section != target else { return true }
        guard Permissions.accessibility else {
            Permissions.requestAccessibility()
            return false
        }
        if target == .floating && !Prefs.shared.floatingBarEnabled { await enableRemovedSection() }
        sections.holdOpen = true
        defer { sections.holdOpen = false; sections.noteActivity() }
        sections.setState(.all)
        try? await Task.sleep(nanoseconds: 400_000_000)

        guard let fresh = MenuBarScanner.scan(sections: sections).first(where: { $0.id == item.id }),
              let hiddenSep = sections.separatorFrame(.hidden) else { return false }
        let y = fresh.frame.midY
        let destination: CGPoint
        switch target {
        case .visible:
            destination = CGPoint(x: hiddenSep.maxX + 3, y: y)
        case .hidden:
            destination = CGPoint(x: hiddenSep.minX + 2, y: y)
        case .floating:
            guard let floatingSep = sections.separatorFrame(.floating) else { return false }
            destination = CGPoint(x: floatingSep.minX + 2, y: y)
        }
        await Mouse.commandDrag(from: CGPoint(x: fresh.frame.midX, y: y), to: destination)
        try? await Task.sleep(nanoseconds: 300_000_000)
        return true
    }
}

// MARK: - Icons

@MainActor
final class ItemIcons: ObservableObject {
    static let shared = ItemIcons()

    @Published private(set) var captured: [String: NSImage] = [:]

    func image(for item: MenuBarItem) -> NSImage {
        if Prefs.shared.realIcons, let image = captured[item.id] { return image }
        return Self.fallback(for: item)
    }

    /// Captures the real icons (needs Screen Recording; otherwise keeps the fallbacks).
    func refresh(_ items: [MenuBarItem]) async {
        guard Prefs.shared.realIcons, Permissions.screenRecording, !items.isEmpty else { return }
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
            let windows = content.windows.filter { $0.windowLayer == WindowServer.statusLevel }
            let scale = NSScreen.main?.backingScaleFactor ?? 2
            for item in items {
                guard let w = windows.first(where: {
                    $0.owningApplication?.processID == item.pid
                        && abs($0.frame.midX - item.frame.midX) < 4 && abs($0.frame.width - item.frame.width) < 4
                }) else { continue }
                let config = SCStreamConfiguration()
                config.width = max(1, Int(w.frame.width * scale))
                config.height = max(1, Int(w.frame.height * scale))
                config.showsCursor = false
                config.ignoreShadowsSingleWindow = true
                let filter = SCContentFilter(desktopIndependentWindow: w)
                if let cg = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) {
                    captured[item.id] = NSImage(cgImage: cg, size: w.frame.size)
                }
            }
        } catch {
            NSLog("Lustre: icon capture failed: \(error)")
        }
    }

    static func fallback(for item: MenuBarItem) -> NSImage {
        let name = "\(item.title) \(item.appName)".lowercased()
        let table: [(String, String)] = [
            ("wi-fi", "wifi"), ("wifi", "wifi"), ("battery", "battery.75"), ("batterie", "battery.75"),
            ("bluetooth", "dot.radiowaves.left.and.right"), ("sound", "speaker.wave.2"), ("son", "speaker.wave.2"),
            ("volume", "speaker.wave.2"), ("clock", "clock"), ("horloge", "clock"), ("focus", "moon"),
            ("concentration", "moon"), ("control", "switch.2"), ("spotlight", "magnifyingglass"),
            ("siri", "mic"), ("display", "display"), ("écran", "display"), ("keyboard", "keyboard"),
            ("clavier", "keyboard"), ("now playing", "play.circle"), ("airdrop", "airplayaudio"),
        ]
        if item.bundleID == "com.apple.controlcenter" || item.bundleID == "com.apple.systemuiserver" {
            for (key, symbol) in table where name.contains(key) {
                if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: item.displayName) {
                    return image
                }
            }
        }
        if let app = NSRunningApplication(processIdentifier: item.pid), let icon = app.icon {
            return icon
        }
        return NSImage(systemSymbolName: "app.dashed", accessibilityDescription: nil) ?? NSImage()
    }
}

// MARK: - Search

enum ItemSearch {
    static func normalize(_ s: String) -> String {
        s.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    }

    /// Items whose name contains every word of the query; names starting with the query first.
    static func filter(_ items: [MenuBarItem], query: String) -> [MenuBarItem] {
        let q = normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        let order: [Zone] = [.visible, .hidden, .floating]
        guard !q.isEmpty else {
            return items.sorted {
                order.firstIndex(of: $0.section)! < order.firstIndex(of: $1.section)!
            }
        }
        let words = q.split(separator: " ").map(String.init)
        let matches = items.filter { item in
            let hay = normalize("\(item.displayName) \(item.appName)")
            return words.allSatisfy { hay.contains($0) }
        }
        return matches.sorted { a, b in
            let pa = normalize(a.displayName).hasPrefix(q) || normalize(a.appName).hasPrefix(q)
            let pb = normalize(b.displayName).hasPrefix(q) || normalize(b.appName).hasPrefix(q)
            if pa != pb { return pa }
            return a.displayName.localizedCaseInsensitiveCompare(b.displayName) == .orderedAscending
        }
    }
}
