import AppKit
import Carbon
import Combine

/// Lustre's controllers, shared with Settings.
@MainActor
final class Services {
    let sections: MenuBarSections
    let moods: MoodController
    let overlay: MenuBarOverlay
    let actions: ItemActions
    let floatingBar: FloatingBarController
    let search: SearchController

    init() {
        sections = MenuBarSections()
        moods = MoodController(prefs: .shared)
        overlay = MenuBarOverlay(moods: moods)
        actions = ItemActions(sections: sections)
        floatingBar = FloatingBarController(sections: sections, actions: actions)
        search = SearchController(sections: sections, actions: actions)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let prefs = Prefs.shared
    private var services: Services!
    private var settings: SettingsWindowController!
    private var hotKeys: [UInt32?] = []
    private var bag = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        services = Services()
        settings = SettingsWindowController(services: services)
        services.sections.setMainAction(target: self, action: #selector(mainIconClicked(_:)))
        services.sections.onOrderProblem = { [weak self] in self?.orderProblem() }
        services.sections.start()

        registerHotKeys()
        prefs.$hotkeysEnabled.dropFirst()
            .sink { [weak self] _ in DispatchQueue.main.async { self?.registerHotKeys() } }
            .store(in: &bag)

        Updater.startAutomaticChecks()

        if !prefs.onboarded {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.welcome() }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settings.show()
        return false
    }

    // MARK: Lustre icon

    @objc private func mainIconClicked(_ sender: Any?) {
        let event = NSApp.currentEvent
        let flags = event?.modifierFlags ?? []
        if event?.type == .rightMouseUp || flags.contains(.control) {
            showMenu()
        } else if flags.contains(.option) {
            if prefs.floatingBarEnabled {
                services.floatingBar.toggle()
            } else {
                services.sections.toggle(.all)
            }
        } else {
            services.floatingBar.close()
            services.sections.toggle(.shown)
        }
    }

    private func showMenu() {
        let sections = services.sections
        let menu = NSMenu()
        menu.delegate = self

        let reveal = NSMenuItem(title: sections.state == .hidden ? S.showHidden : S.hideHidden,
                                action: #selector(toggleHidden), keyEquivalent: "")
        menu.addItem(reveal)
        if prefs.floatingBarEnabled {
            menu.addItem(NSMenuItem(title: S.floatingBarMenu, action: #selector(toggleFloatingBar), keyEquivalent: ""))
        } else {
            menu.addItem(NSMenuItem(title: S.showAll, action: #selector(showAll), keyEquivalent: ""))
        }
        menu.addItem(NSMenuItem(title: S.findItem, action: #selector(openSearch), keyEquivalent: ""))
        menu.addItem(.separator())

        let moodItem = NSMenuItem(title: S.moodMenu, action: nil, keyEquivalent: "")
        let moodMenu = NSMenu()
        let active = services.moods.activeMood.id
        for mood in prefs.moods {
            let item = NSMenuItem(title: mood.name, action: #selector(applyMood(_:)), keyEquivalent: "")
            item.representedObject = mood.id
            item.state = mood.id == active ? .on : .off
            item.target = self
            moodMenu.addItem(item)
        }
        moodItem.submenu = moodMenu
        menu.addItem(moodItem)
        menu.addItem(.separator())

        menu.addItem(NSMenuItem(title: S.settingsMenu, action: #selector(openSettings), keyEquivalent: ","))
        if Updater.isConfigured {
            menu.addItem(NSMenuItem(title: S.checkUpdates, action: #selector(checkUpdates), keyEquivalent: ""))
        }
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: S.quit, action: #selector(quit), keyEquivalent: "q"))
        for item in menu.items where item.action != nil && item.target == nil { item.target = self }

        sections.main.menu = menu
        sections.main.button?.performClick(nil)
    }

    nonisolated func menuDidClose(_ menu: NSMenu) {
        DispatchQueue.main.async { [weak self] in self?.services.sections.main.menu = nil }
    }

    @objc private func toggleHidden() { services.sections.toggle(.shown) }
    @objc private func showAll() { services.sections.toggle(.all) }
    @objc private func toggleFloatingBar() { services.floatingBar.toggle() }
    @objc private func openSearch() { services.search.show() }
    @objc private func openSettings() { settings.show() }
    @objc private func checkUpdates() { Updater.checkNow() }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func applyMood(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID else { return }
        services.moods.apply(id)
    }

    // MARK: Shortcuts

    private func registerHotKeys() {
        for id in hotKeys { HotKeyCenter.shared.unregister(id) }
        hotKeys = []
        guard prefs.hotkeysEnabled else { return }
        let mods = controlKey | optionKey | cmdKey
        hotKeys.append(HotKeyCenter.shared.register(keyCode: kVK_ANSI_H, modifiers: mods) { [weak self] in
            self?.services.sections.toggle(.shown)
        })
        hotKeys.append(HotKeyCenter.shared.register(keyCode: kVK_ANSI_B, modifiers: mods) { [weak self] in
            self?.services.floatingBar.toggle()
        })
        hotKeys.append(HotKeyCenter.shared.register(keyCode: kVK_ANSI_F, modifiers: mods) { [weak self] in
            self?.services.search.toggle()
        })
    }

    private var orderAlertShown = false

    private func orderProblem() {
        guard !orderAlertShown else { return }
        orderAlertShown = true
        let alert = NSAlert()
        alert.messageText = S.orderTitle
        alert.informativeText = S.orderText
        alert.icon = NSApp.applicationIconImage
        alert.addButton(withTitle: S.ok)
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
        orderAlertShown = false
    }

    // MARK: First launch

    private func welcome() {
        prefs.onboarded = true
        let alert = NSAlert()
        alert.messageText = S.welcomeTitle
        alert.informativeText = S.welcomeText
        alert.icon = NSApp.applicationIconImage
        alert.addButton(withTitle: Permissions.accessibility ? S.ok : S.welcomeGrant)
        if !Permissions.accessibility { alert.addButton(withTitle: S.welcomeLater) }
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn && !Permissions.accessibility {
            Permissions.requestAccessibility()
        }
    }
}
