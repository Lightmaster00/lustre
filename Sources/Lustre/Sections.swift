import AppKit
import Combine

/// What's revealed right now.
enum RevealState {
    /// Only the always-visible icons.
    case hidden
    /// The hidden icons are shown in the menu bar.
    case shown
    /// Every icon, including the Floating Bar section.
    case all
}

/// Lustre's three status items: its icon, and two separators that push the icons on their left
/// out of the screen when they're very wide (the technique used by every menu bar manager).
///
///     [Floating Bar icons] ⋮ [hidden icons] | ✦ [always-visible icons] [system]
@MainActor
final class MenuBarSections: ObservableObject {
    // Starts revealed: nothing is hidden until the order of Lustre's items has been checked.
    @Published private(set) var state: RevealState = .shown

    /// Called when Lustre's items are in an order that would hide everything (✦ left of |).
    var onOrderProblem: (@MainActor () -> Void)?

    let main: NSStatusItem
    let hiddenSeparator: NSStatusItem
    let floatingSeparator: NSStatusItem

    /// While true (arranging icons), nothing hides automatically.
    var holdOpen = false
    /// While true (screen shared), hovering, clicking or scrolling the menu bar doesn't reveal the hidden icons.
    var revealBlocked = false

    static let collapsedLength: CGFloat = 10_000
    static let separatorLength: CGFloat = 14

    private let prefs = Prefs.shared
    private var lastActivity = Date()
    private var hoverSince: Date?
    private var lastScrollToggle = Date.distantPast
    private var timer: Timer?
    private var monitors: [Any] = []
    private var bag = Set<AnyCancellable>()

    init() {
        // Initial order, right to left: Lustre icon, hidden separator, Floating Bar separator.
        // macOS then remembers where the user drags them (autosaveName).
        let positions = ["Lustre.Main": 0, "Lustre.Hidden": 1, "Lustre.Floating": 2]
        for (name, position) in positions {
            let key = "NSStatusItem Preferred Position \(name)"
            if UserDefaults.standard.object(forKey: key) == nil {
                UserDefaults.standard.set(position, forKey: key)
            }
        }
        let bar = NSStatusBar.system
        main = bar.statusItem(withLength: NSStatusItem.variableLength)
        main.autosaveName = "Lustre.Main"
        hiddenSeparator = bar.statusItem(withLength: Self.separatorLength)
        hiddenSeparator.autosaveName = "Lustre.Hidden"
        floatingSeparator = bar.statusItem(withLength: Self.separatorLength)
        floatingSeparator.autosaveName = "Lustre.Floating"
        // The user can't remove them by accident (they are needed to sort icons).
        main.behavior = []
        hiddenSeparator.behavior = []
        floatingSeparator.behavior = []

        hiddenSeparator.button?.setAccessibilityLabel(S.sectionHidden)
        floatingSeparator.button?.setAccessibilityLabel(S.sectionFloating)
        main.button?.setAccessibilityLabel("Lustre")
        main.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        apply()
        prefs.$iconStyle.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.updateMainIcon() } }.store(in: &bag)
        prefs.$floatingBarEnabled.dropFirst().sink { [weak self] _ in DispatchQueue.main.async { self?.apply() } }.store(in: &bag)
    }

    func setMainAction(target: AnyObject, action: Selector) {
        main.button?.target = target
        main.button?.action = action
    }

    func start() {
        // Check the order once macOS has laid the items out, then hide.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self else { return }
            if self.orderIsSafe() {
                self.setState(.hidden)
            } else {
                self.onOrderProblem?()
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        if let m = NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDown, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.globalClick() }
        }) { monitors.append(m) }
        if let m = NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel, handler: { [weak self] event in
            let delta = event.scrollingDeltaY
            MainActor.assumeIsolated { self?.globalScroll(delta) }
        }) { monitors.append(m) }
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didActivateApplicationNotification)
            .sink { _ in MainActor.assumeIsolated { MenuBarGeometry.shared.invalidate() } }
            .store(in: &bag)
    }

    // MARK: State

    func setState(_ new: RevealState) {
        if new == .hidden && !orderIsSafe() {
            if state == .hidden { state = .shown; apply() }
            onOrderProblem?()
            return
        }
        if new == .all && !prefs.floatingBarEnabled {
            state = .shown
        } else {
            state = new
        }
        if state != .hidden { lastActivity = Date() }
        apply()
        MenuBarGeometry.shared.invalidate()
    }

    func toggle(_ target: RevealState) {
        setState(state == target ? .hidden : target)
    }

    /// Counts as activity: delays the automatic hiding.
    func noteActivity() { lastActivity = Date() }

    /// True when ✦ is right of the | separator (and ⋮ left of |), so collapsing can't hide ✦ itself.
    func orderIsSafe() -> Bool {
        guard let mainFrame = main.button?.window?.frame,
              let hiddenFrame = hiddenSeparator.button?.window?.frame else { return false }
        guard NSScreen.screens.contains(where: { $0.frame.intersects(mainFrame) }) else { return false }
        guard hiddenFrame.maxX <= mainFrame.minX + 2 else { return false }
        if prefs.floatingBarEnabled, let floatingFrame = floatingSeparator.button?.window?.frame {
            guard floatingFrame.maxX < hiddenFrame.maxX else { return false }
        }
        return true
    }

    /// After hiding, makes sure ✦ is still on screen; otherwise reveals everything again.
    private func watchdog() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, self.state == .hidden else { return }
            let onScreen = self.main.button?.window.map { w in
                NSScreen.screens.contains { $0.frame.intersects(w.frame) }
            } ?? false
            if !onScreen {
                self.state = .shown
                self.apply()
                self.onOrderProblem?()
            }
        }
    }

    private func apply() {
        let floating = prefs.floatingBarEnabled
        floatingSeparator.isVisible = floating

        switch state {
        case .hidden:
            hiddenSeparator.length = Self.collapsedLength
            floatingSeparator.length = Self.collapsedLength
        case .shown:
            hiddenSeparator.length = Self.separatorLength
            floatingSeparator.length = Self.collapsedLength
        case .all:
            hiddenSeparator.length = Self.separatorLength
            floatingSeparator.length = Self.separatorLength
        }
        hiddenSeparator.button?.image = state == .hidden ? nil : Self.separatorImage(dotted: false)
        floatingSeparator.button?.image = state == .all ? Self.separatorImage(dotted: true) : nil
        updateMainIcon()
        if state == .hidden { watchdog() }
    }

    private func updateMainIcon() {
        let name: String
        switch prefs.iconStyle {
        case .sparkle: name = state == .hidden ? "sparkle" : "sparkles"
        case .chevron: name = state == .hidden ? "chevron.left" : "chevron.right"
        case .dot: name = state == .hidden ? "circle.fill" : "circle"
        }
        let config = NSImage.SymbolConfiguration(pointSize: prefs.iconStyle == .dot ? 8 : 13, weight: .semibold)
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "Lustre")?.withSymbolConfiguration(config)
        image?.isTemplate = true
        main.button?.image = image
    }

    /// A thin vertical line (hidden section) or a column of dots (Floating Bar section).
    static func separatorImage(dotted: Bool) -> NSImage {
        let size = CGSize(width: 6, height: 16)
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            if dotted {
                for i in 0..<3 {
                    NSBezierPath(ovalIn: CGRect(x: rect.midX - 1.25, y: 2.5 + CGFloat(i) * 4.5, width: 2.5, height: 2.5)).fill()
                }
            } else {
                NSBezierPath(roundedRect: CGRect(x: rect.midX - 0.75, y: 1.5, width: 1.5, height: 13),
                             xRadius: 0.75, yRadius: 0.75).fill()
            }
            return true
        }
        image.isTemplate = true
        return image
    }

    // MARK: Geometry

    /// A separator's frame in Quartz coordinates, when it's on screen.
    func separatorFrame(_ zone: Zone) -> CGRect? {
        let item: NSStatusItem
        switch zone {
        case .visible: item = main
        case .hidden: item = hiddenSeparator
        case .floating:
            guard prefs.floatingBarEnabled else { return nil }
            item = floatingSeparator
        }
        guard let window = item.button?.window else { return nil }
        return Coords.flip(window.frame)
    }

    /// Left edges of the two separators (Quartz x, same as Cocoa x).
    func separatorEdges() -> (hidden: CGFloat?, floating: CGFloat?) {
        (separatorFrame(.hidden)?.minX, separatorFrame(.floating)?.minX)
    }

    var mainIconFrame: CGRect? { main.button?.window?.frame }

    // MARK: Triggers

    private func tick() {
        let mouse = NSEvent.mouseLocation
        let geometry = MenuBarGeometry.shared

        // Hover over the empty area of the menu bar.
        if state == .hidden && prefs.showOnHover && !revealBlocked {
            if geometry.isOverEmptyArea(mouse) {
                if let since = hoverSince {
                    if Date().timeIntervalSince(since) > 0.35 {
                        hoverSince = nil
                        setState(.shown)
                    }
                } else {
                    hoverSince = Date()
                }
            } else {
                hoverSince = nil
            }
        }

        // Hide again automatically.
        guard state != .hidden else { return }
        if geometry.isInMenuBar(mouse) || holdOpen {
            lastActivity = Date()
            return
        }
        guard prefs.autoRehide, Date().timeIntervalSince(lastActivity) > prefs.rehideDelay else { return }
        if WindowServer.isMenuOpen() {
            lastActivity = Date()
            return
        }
        setState(.hidden)
    }

    private func globalClick() {
        guard prefs.showOnClick, !revealBlocked else { return }
        let p = NSEvent.mouseLocation
        guard MenuBarGeometry.shared.isOverEmptyArea(p) else { return }
        toggle(.shown)
    }

    private func globalScroll(_ delta: CGFloat) {
        guard prefs.showOnScroll, !revealBlocked, abs(delta) > 1.5,
              MenuBarGeometry.shared.isInMenuBar(NSEvent.mouseLocation),
              Date().timeIntervalSince(lastScrollToggle) > 0.5 else { return }
        lastScrollToggle = Date()
        toggle(.shown)
    }
}
