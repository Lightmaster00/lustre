import AppKit
import ApplicationServices
import Combine

/// A saved arrangement of the menu bar: which section each icon is in ("Work", "Presentation"…).
struct LayoutProfile: Codable, Equatable, Identifiable {
    var id = UUID()
    var name: String
    /// Icon identifier → section.
    var zones: [String: Zone]
}

enum ProfilePlanner {
    /// The moves that make the menu bar match `profile`: icons it knows whose section differs.
    /// Icons it doesn't know (installed since) stay where they are.
    static func moves(current: [(id: String, zone: Zone)], profile: LayoutProfile) -> [(id: String, zone: Zone)] {
        current.compactMap { item in
            guard let wanted = profile.zones[item.id], wanted != item.zone else { return nil }
            return (item.id, wanted)
        }
    }

    /// The profile after `current` in the list, going round; the first one when none is active.
    static func next(after current: UUID?, in profiles: [LayoutProfile]) -> LayoutProfile? {
        guard !profiles.isEmpty else { return nil }
        guard let current, let i = profiles.firstIndex(where: { $0.id == current }) else { return profiles[0] }
        return profiles[(i + 1) % profiles.count]
    }
}

/// Tells whether the screen is being shared or recorded, from the indicator macOS puts in the menu bar.
enum SharingDetector {
    /// What the indicator is called, in the languages of the system.
    static let markers = [
        "screen recording", "screen sharing", "sharing screen", "screen is being",
        "enregistrement de l'écran", "enregistrement de l’écran", "partage d'écran", "partage d’écran", "partage de l'écran", "partage de l’écran",
        "grabación de pantalla", "compartir pantalla", "pantalla compartida",
        "bildschirmaufnahme", "bildschirmfreigabe",
        "画面収録", "画面共有",
    ]

    static func isIndicator(title: String) -> Bool {
        let t = title.folding(options: [.caseInsensitive], locale: nil)
        return markers.contains { t.contains($0) }
    }

    /// Reads Control Center's menu bar items (needs Accessibility).
    @MainActor
    static func isSharing() -> Bool {
        guard Permissions.accessibility,
              let pid = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.controlcenter").first?.processIdentifier,
              let extras = AX.element(AX.app(pid), "AXExtrasMenuBar") else { return false }
        return AX.children(extras).contains { child in
            [kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute, kAXIdentifierAttribute]
                .compactMap { AX.string(child, $0) }
                .contains(where: isIndicator)
        }
    }
}

/// Applies profiles, and keeps the hidden icons hidden while the screen is shared.
@MainActor
final class ProfileController: ObservableObject {
    private let sections: MenuBarSections
    private let actions: ItemActions
    private let floatingBar: FloatingBarController
    private let prefs = Prefs.shared
    @Published private(set) var applying = false
    @Published private(set) var sharing = false
    private var timer: Timer?

    init(sections: MenuBarSections, actions: ItemActions, floatingBar: FloatingBarController) {
        self.sections = sections
        self.actions = actions
        self.floatingBar = floatingBar
        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkSharing() }
        }
    }

    // MARK: Profiles

    func saveCurrent(named name: String) {
        let trimmed = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        guard !trimmed.isEmpty else { return }
        let items = MenuBarScanner.scan(sections: sections)
        let zones = Dictionary(items.map { ($0.id, $0.section) }, uniquingKeysWith: { a, _ in a })
        if let i = prefs.profiles.firstIndex(where: { $0.name == trimmed }) {
            prefs.profiles[i].zones = zones
            prefs.activeProfileID = prefs.profiles[i].id
        } else {
            let profile = LayoutProfile(name: trimmed, zones: zones)
            prefs.profiles.append(profile)
            prefs.activeProfileID = profile.id
        }
    }

    func delete(_ profile: LayoutProfile) {
        prefs.profiles.removeAll { $0.id == profile.id }
        if prefs.activeProfileID == profile.id { prefs.activeProfileID = nil }
    }

    func applyNext() {
        if let next = ProfilePlanner.next(after: prefs.activeProfileID, in: prefs.profiles) { apply(next) }
    }

    /// Moves the icons one by one with ⌘-drags (the only way macOS allows), then hides again.
    func apply(_ profile: LayoutProfile) {
        guard !applying else { return }
        guard Permissions.accessibility else { return Permissions.requestAccessibility() }
        applying = true
        prefs.activeProfileID = profile.id
        Task { @MainActor [self] in
            defer { applying = false }
            let items = MenuBarScanner.scan(sections: sections)
            let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
            for move in ProfilePlanner.moves(current: items.map { ($0.id, $0.section) }, profile: profile) {
                guard let item = byID[move.id] else { continue }
                await actions.move(item, to: move.zone)
            }
            sections.setState(.hidden)
        }
    }

    // MARK: Screen sharing

    private func checkSharing() {
        let now = prefs.hideWhileSharing && SharingDetector.isSharing()
        guard now != sharing else { return }
        sharing = now
        sections.revealBlocked = now
        if now {
            floatingBar.close()
            sections.setState(.hidden)
        }
    }
}
