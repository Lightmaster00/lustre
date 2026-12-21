import Foundation

enum PrefKey {
    static let skippedVersion = "skippedVersion"
}

enum IconStyle: String, CaseIterable, Codable {
    case sparkle, chevron, dot
}

/// When Lustre switches between the day mood and the night mood.
enum MoodSwitch: String, CaseIterable, Codable {
    case off, appearance, schedule
}

/// Every setting, saved in UserDefaults as soon as it changes.
@MainActor
final class Prefs: ObservableObject {
    static let shared = Prefs()

    private let d = UserDefaults.standard

    @Published var iconStyle: IconStyle { didSet { d.set(iconStyle.rawValue, forKey: "iconStyle") } }
    @Published var showOnHover: Bool { didSet { d.set(showOnHover, forKey: "showOnHover") } }
    @Published var showOnClick: Bool { didSet { d.set(showOnClick, forKey: "showOnClick") } }
    @Published var showOnScroll: Bool { didSet { d.set(showOnScroll, forKey: "showOnScroll") } }
    @Published var autoRehide: Bool { didSet { d.set(autoRehide, forKey: "autoRehide") } }
    @Published var rehideDelay: Double { didSet { d.set(rehideDelay, forKey: "rehideDelay") } }
    @Published var floatingBarEnabled: Bool { didSet { d.set(floatingBarEnabled, forKey: "floatingBarEnabled") } }
    @Published var hotkeysEnabled: Bool { didSet { d.set(hotkeysEnabled, forKey: "hotkeysEnabled") } }
    @Published var autoCheckUpdates: Bool { didSet { d.set(autoCheckUpdates, forKey: "autoCheckUpdates") } }
    @Published var realIcons: Bool { didSet { d.set(realIcons, forKey: "realIcons") } }
    @Published var onboarded: Bool { didSet { d.set(onboarded, forKey: "onboarded") } }
    /// While the screen is shared or recorded, the hidden icons don't show by themselves.
    @Published var hideWhileSharing: Bool { didSet { d.set(hideWhileSharing, forKey: "hideWhileSharing") } }
    @Published var profiles: [LayoutProfile] {
        didSet { if let data = try? JSONEncoder().encode(profiles) { d.set(data, forKey: "profiles") } }
    }
    @Published var activeProfileID: UUID? { didSet { d.set(activeProfileID?.uuidString, forKey: "activeProfile") } }

    @Published var moods: [Mood] {
        didSet {
            if let data = try? JSONEncoder().encode(moods) { d.set(data, forKey: "moods") }
        }
    }
    @Published var dayMoodID: UUID { didSet { d.set(dayMoodID.uuidString, forKey: "dayMood") } }
    @Published var nightMoodID: UUID { didSet { d.set(nightMoodID.uuidString, forKey: "nightMood") } }
    @Published var moodSwitch: MoodSwitch { didSet { d.set(moodSwitch.rawValue, forKey: "moodSwitch") } }
    /// Minutes after midnight.
    @Published var dayStart: Int { didSet { d.set(dayStart, forKey: "dayStart") } }
    @Published var nightStart: Int { didSet { d.set(nightStart, forKey: "nightStart") } }

    private init() {
        let d = UserDefaults.standard
        func bool(_ key: String, _ fallback: Bool) -> Bool { d.object(forKey: key) as? Bool ?? fallback }

        iconStyle = IconStyle(rawValue: d.string(forKey: "iconStyle") ?? "") ?? .sparkle
        showOnHover = bool("showOnHover", false)
        showOnClick = bool("showOnClick", true)
        showOnScroll = bool("showOnScroll", true)
        autoRehide = bool("autoRehide", true)
        rehideDelay = d.object(forKey: "rehideDelay") as? Double ?? 8
        floatingBarEnabled = bool("floatingBarEnabled", false)
        hotkeysEnabled = bool("hotkeysEnabled", true)
        autoCheckUpdates = bool("autoCheckUpdates", true)
        realIcons = bool("realIcons", false)
        onboarded = bool("onboarded", false)
        hideWhileSharing = bool("hideWhileSharing", true)
        profiles = d.data(forKey: "profiles").flatMap { try? JSONDecoder().decode([LayoutProfile].self, from: $0) } ?? []
        activeProfileID = UUID(uuidString: d.string(forKey: "activeProfile") ?? "")

        var loaded = Mood.builtIn
        if let data = d.data(forKey: "moods"),
           let saved = try? JSONDecoder().decode([Mood].self, from: data), !saved.isEmpty {
            loaded = saved
        }
        moods = loaded
        dayMoodID = UUID(uuidString: d.string(forKey: "dayMood") ?? "") ?? Mood.nativeID
        nightMoodID = UUID(uuidString: d.string(forKey: "nightMood") ?? "") ?? Mood.nativeID
        moodSwitch = MoodSwitch(rawValue: d.string(forKey: "moodSwitch") ?? "") ?? .appearance
        dayStart = d.object(forKey: "dayStart") as? Int ?? 7 * 60
        nightStart = d.object(forKey: "nightStart") as? Int ?? 20 * 60
    }

    func mood(_ id: UUID) -> Mood {
        moods.first { $0.id == id } ?? moods.first ?? Mood.builtIn[0]
    }
}
