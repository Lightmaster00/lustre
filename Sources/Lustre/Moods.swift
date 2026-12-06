import AppKit
import Combine
import SwiftUI

/// A color that can be saved (sRGB, 0…1).
struct RGBA: Codable, Equatable, Hashable {
    var r: Double
    var g: Double
    var b: Double
    var a: Double

    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    /// "#RRGGBB" or "#RRGGBBAA".
    init?(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespaces)
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6 || s.count == 8, let v = UInt64(s, radix: 16) else { return nil }
        if s.count == 6 {
            self.init(Double((v >> 16) & 0xFF) / 255, Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
        } else {
            self.init(Double((v >> 24) & 0xFF) / 255, Double((v >> 16) & 0xFF) / 255,
                      Double((v >> 8) & 0xFF) / 255, Double(v & 0xFF) / 255)
        }
    }

    var hex: String {
        func c(_ x: Double) -> Int { Int((min(max(x, 0), 1) * 255).rounded()) }
        let base = String(format: "#%02X%02X%02X", c(r), c(g), c(b))
        return a >= 0.999 ? base : base + String(format: "%02X", c(a))
    }

    var color: Color { Color(.sRGB, red: r, green: g, blue: b, opacity: a) }

    init(_ color: Color) {
        let ns = NSColor(color).usingColorSpace(.sRGB) ?? .black
        self.init(Double(ns.redComponent), Double(ns.greenComponent), Double(ns.blueComponent), Double(ns.alphaComponent))
    }
}

/// A saved look for the menu bar.
struct Mood: Codable, Identifiable, Equatable, Hashable {
    enum Style: String, Codable, CaseIterable { case none, tint, gradient, glass }
    enum Shape: String, Codable, CaseIterable { case full, split }

    var id = UUID()
    var name: String
    var style: Style = .glass
    var color1: RGBA = RGBA(1, 1, 1, 0.5)
    var color2: RGBA = RGBA(1, 1, 1, 0.2)
    var opacity: Double = 0.8
    var shape: Shape = .full
    var cornerRadius: Double = 9
    var inset: Double = 2
    var borderWidth: Double = 0
    var borderColor: RGBA = RGBA(1, 1, 1, 0.4)
    var shadow: Bool = false

    init(id: UUID = UUID(), name: String, style: Style = .glass, color1: RGBA, color2: RGBA,
         opacity: Double = 0.8, shape: Shape = .full, cornerRadius: Double = 9, inset: Double = 2,
         borderWidth: Double = 0, borderColor: RGBA = RGBA(1, 1, 1, 0.4), shadow: Bool = false) {
        self.id = id; self.name = name; self.style = style; self.color1 = color1; self.color2 = color2
        self.opacity = opacity; self.shape = shape; self.cornerRadius = cornerRadius; self.inset = inset
        self.borderWidth = borderWidth; self.borderColor = borderColor; self.shadow = shadow
    }

    // Tolerant decoding: moods saved by an older version keep working when fields are added.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Mood"
        style = try c.decodeIfPresent(Style.self, forKey: .style) ?? .glass
        color1 = try c.decodeIfPresent(RGBA.self, forKey: .color1) ?? RGBA(1, 1, 1, 0.5)
        color2 = try c.decodeIfPresent(RGBA.self, forKey: .color2) ?? RGBA(1, 1, 1, 0.2)
        opacity = try c.decodeIfPresent(Double.self, forKey: .opacity) ?? 0.8
        shape = try c.decodeIfPresent(Shape.self, forKey: .shape) ?? .full
        cornerRadius = try c.decodeIfPresent(Double.self, forKey: .cornerRadius) ?? 9
        inset = try c.decodeIfPresent(Double.self, forKey: .inset) ?? 2
        borderWidth = try c.decodeIfPresent(Double.self, forKey: .borderWidth) ?? 0
        borderColor = try c.decodeIfPresent(RGBA.self, forKey: .borderColor) ?? RGBA(1, 1, 1, 0.4)
        shadow = try c.decodeIfPresent(Bool.self, forKey: .shadow) ?? false
    }

    static let nativeID = UUID(uuidString: "6C0F2B1E-0000-4000-8000-000000000001")!
    static let frostID = UUID(uuidString: "6C0F2B1E-0000-4000-8000-000000000002")!
    static let sunsetID = UUID(uuidString: "6C0F2B1E-0000-4000-8000-000000000003")!
    static let oceanID = UUID(uuidString: "6C0F2B1E-0000-4000-8000-000000000004")!
    static let midnightID = UUID(uuidString: "6C0F2B1E-0000-4000-8000-000000000005")!
    static let auroraID = UUID(uuidString: "6C0F2B1E-0000-4000-8000-000000000006")!

    static let builtIn: [Mood] = [
        Mood(id: nativeID, name: "Native", style: .none, color1: RGBA(0, 0, 0, 0), color2: RGBA(0, 0, 0, 0)),
        Mood(id: frostID, name: "Frost", style: .glass, color1: RGBA(1, 1, 1, 0.55), color2: RGBA(0.85, 0.9, 1, 0.25),
             opacity: 0.9, shape: .split, cornerRadius: 9, inset: 2, borderWidth: 0.5),
        Mood(id: sunsetID, name: "Sunset", style: .gradient, color1: RGBA(hex: "#FF7A45")!, color2: RGBA(hex: "#E0457B")!,
             opacity: 0.55, shape: .full, cornerRadius: 0, inset: 0),
        Mood(id: oceanID, name: "Ocean", style: .gradient, color1: RGBA(hex: "#1D4ED8")!, color2: RGBA(hex: "#0EA5A4")!,
             opacity: 0.55, shape: .split, cornerRadius: 9, inset: 2),
        Mood(id: midnightID, name: "Midnight", style: .glass, color1: RGBA(hex: "#1E1B4B")!, color2: RGBA(hex: "#0B1020")!,
             opacity: 0.85, shape: .split, cornerRadius: 9, inset: 2, borderWidth: 0.5, borderColor: RGBA(1, 1, 1, 0.18)),
        Mood(id: auroraID, name: "Aurora", style: .gradient, color1: RGBA(hex: "#22C55E")!, color2: RGBA(hex: "#8B5CF6")!,
             opacity: 0.5, shape: .full, cornerRadius: 0, inset: 0),
    ]
}

/// Day or night, from a schedule in minutes after midnight.
enum MoodClock {
    static func isNight(minute: Int, dayStart: Int, nightStart: Int) -> Bool {
        if dayStart == nightStart { return false }
        if dayStart < nightStart {
            return !(minute >= dayStart && minute < nightStart)
        }
        // The day crosses midnight (e.g. day from 20:00 to 06:00).
        return minute >= nightStart && minute < dayStart
    }

    static func minuteOfDay(_ date: Date = Date(), calendar: Calendar = .current) -> Int {
        let c = calendar.dateComponents([.hour, .minute], from: date)
        return (c.hour ?? 0) * 60 + (c.minute ?? 0)
    }
}

/// Decides which mood is shown now.
@MainActor
final class MoodController: ObservableObject {
    @Published private(set) var activeMood: Mood
    @Published private(set) var isNight = false
    /// Mood being edited in Settings: shown live while the Appearance tab is open.
    @Published var previewMood: Mood? { didSet { recompute() } }

    private let prefs: Prefs
    private var bag = Set<AnyCancellable>()
    private var timer: Timer?

    init(prefs: Prefs = .shared) {
        self.prefs = prefs
        activeMood = prefs.mood(prefs.dayMoodID)
        recompute()
        prefs.objectWillChange
            .sink { [weak self] _ in DispatchQueue.main.async { self?.recompute() } }
            .store(in: &bag)
        DistributedNotificationCenter.default()
            .publisher(for: Notification.Name("AppleInterfaceThemeChangedNotification"))
            .sink { [weak self] _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self?.recompute() } }
            .store(in: &bag)
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.recompute() }
        }
    }

    static var systemIsDark: Bool {
        NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }

    func recompute() {
        let night: Bool
        switch prefs.moodSwitch {
        case .off: night = false
        case .appearance: night = Self.systemIsDark
        case .schedule:
            night = MoodClock.isNight(minute: MoodClock.minuteOfDay(), dayStart: prefs.dayStart, nightStart: prefs.nightStart)
        }
        if isNight != night { isNight = night }
        let mood = previewMood ?? prefs.mood(night ? prefs.nightMoodID : prefs.dayMoodID)
        if mood != activeMood { activeMood = mood }
    }

    /// Applies a mood to the current period (from the menu).
    func apply(_ id: UUID) {
        if isNight { prefs.nightMoodID = id } else { prefs.dayMoodID = id }
    }
}
