import AppKit
import Combine
import SwiftUI

/// Where the shapes go, in the overlay's own coordinates (origin top left).
enum BackdropLayout {
    static let splitPadding: CGFloat = 8

    static func rects(shape: Mood.Shape, size: CGSize, inset: CGFloat,
                      leftExtent: CGFloat, rightStart: CGFloat) -> [CGRect] {
        let h = max(0, size.height - inset * 2)
        let full = CGRect(x: inset, y: inset, width: max(0, size.width - inset * 2), height: h)
        guard shape == .split else { return [full] }
        let leftEnd = leftExtent > 0 ? leftExtent + splitPadding : 0
        let rightBegin = rightStart < size.width ? rightStart - splitPadding : size.width
        // Not enough room between the two groups: a single bar looks better.
        guard rightBegin - leftEnd > splitPadding * 2 else { return [full] }
        var rects: [CGRect] = []
        if leftEnd > inset {
            rects.append(CGRect(x: inset, y: inset, width: leftEnd - inset, height: h))
        }
        if rightBegin < size.width - inset {
            rects.append(CGRect(x: rightBegin, y: inset, width: size.width - inset - rightBegin, height: h))
        }
        return rects
    }
}

final class OverlayModel: ObservableObject {
    @Published var mood: Mood
    @Published var barHeight: CGFloat
    @Published var leftExtent: CGFloat = 0
    @Published var rightStart: CGFloat = .greatestFiniteMagnitude

    init(mood: Mood, barHeight: CGFloat) {
        self.mood = mood
        self.barHeight = barHeight
    }
}

/// One shape of the backdrop (tint, gradient or glass).
struct BackdropPiece: View {
    let mood: Mood

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: mood.cornerRadius, style: .continuous)
        ZStack {
            switch mood.style {
            case .none:
                Color.clear
            case .tint:
                shape.fill(mood.color1.color)
            case .gradient:
                shape.fill(LinearGradient(colors: [mood.color1.color, mood.color2.color],
                                          startPoint: .leading, endPoint: .trailing))
            case .glass:
                shape.fill(LinearGradient(colors: [mood.color1.color, mood.color2.color],
                                          startPoint: .top, endPoint: .bottom))
                // Specular highlight along the top edge, like a sheet of glass.
                shape.fill(LinearGradient(stops: [
                    .init(color: .white.opacity(0.45), location: 0),
                    .init(color: .white.opacity(0.08), location: 0.45),
                    .init(color: .clear, location: 1),
                ], startPoint: .top, endPoint: .bottom))
                shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.05)],
                                                  startPoint: .top, endPoint: .bottom), lineWidth: 0.75)
            }
            if mood.borderWidth > 0 && mood.style != .none {
                shape.strokeBorder(mood.borderColor.color, lineWidth: mood.borderWidth)
            }
        }
        .compositingGroup()
        .shadow(color: .black.opacity(mood.shadow && mood.style != .none ? 0.35 : 0), radius: 4, y: 2)
    }
}

/// Draws a mood across a bar of the given size.
struct BackdropView: View {
    @ObservedObject var model: OverlayModel

    var body: some View {
        GeometryReader { geo in
            let size = CGSize(width: geo.size.width, height: model.barHeight)
            let rects = BackdropLayout.rects(shape: model.mood.shape, size: size, inset: model.mood.inset,
                                             leftExtent: model.leftExtent, rightStart: model.rightStart)
            ZStack(alignment: .topLeading) {
                ForEach(Array(rects.enumerated()), id: \.offset) { _, r in
                    BackdropPiece(mood: model.mood)
                        .frame(width: r.width, height: r.height)
                        .offset(x: r.minX, y: r.minY)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .opacity(model.mood.opacity)
            .animation(.easeInOut(duration: 0.35), value: model.mood)
            .animation(.easeInOut(duration: 0.2), value: model.leftExtent)
            .animation(.easeInOut(duration: 0.2), value: model.rightStart)
        }
    }
}

/// Draws the current mood behind the menu bar of every screen.
///
/// The overlay sits just below the menu bar window, so it can never cover a menu or an icon:
/// it shows through the menu bar's translucency.
@MainActor
final class MenuBarOverlay {
    private struct Entry {
        let panel: NSPanel
        let model: OverlayModel
    }

    private var entries: [CGDirectDisplayID: Entry] = [:]
    private let moods: MoodController
    private var bag = Set<AnyCancellable>()
    private var timer: Timer?

    /// Extra room under the bar for the shadow.
    static let shadowRoom: CGFloat = 10

    init(moods: MoodController) {
        self.moods = moods
        rebuild()
        moods.$activeMood
            .sink { [weak self] mood in DispatchQueue.main.async { self?.applyMood(mood) } }
            .store(in: &bag)
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .sink { [weak self] _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self?.rebuild() } }
            .store(in: &bag)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.activeSpaceDidChangeNotification)
            .sink { [weak self] _ in DispatchQueue.main.async { self?.reorder() } }
            .store(in: &bag)
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didActivateApplicationNotification)
            .sink { [weak self] _ in DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { self?.refreshExtents() } }
            .store(in: &bag)
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshExtents() }
        }
    }

    private static var level: NSWindow.Level {
        NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.mainMenuWindow)) - 1)
    }

    func rebuild() {
        for entry in entries.values { entry.panel.orderOut(nil) }
        entries = [:]
        for screen in NSScreen.screens {
            let bar = screen.menuBarFrame
            let frame = CGRect(x: bar.minX, y: bar.minY - Self.shadowRoom, width: bar.width, height: bar.height + Self.shadowRoom)
            let model = OverlayModel(mood: moods.activeMood, barHeight: bar.height)
            let panel = BackdropPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.level = Self.level
            panel.backgroundColor = .clear
            panel.isOpaque = false
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.isReleasedWhenClosed = false
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenNone]
            panel.title = "Lustre Backdrop"
            let host = NSHostingView(rootView: BackdropView(model: model))
            host.frame = CGRect(origin: .zero, size: frame.size)
            panel.contentView = host
            panel.setFrame(frame, display: true)
            entries[screen.displayID] = Entry(panel: panel, model: model)
        }
        applyMood(moods.activeMood)
        refreshExtents()
    }

    private func applyMood(_ mood: Mood) {
        for entry in entries.values {
            entry.model.mood = mood
            if mood.style == .none {
                entry.panel.orderOut(nil)
            } else {
                entry.panel.orderFrontRegardless()
            }
        }
    }

    private func reorder() {
        guard moods.activeMood.style != .none else { return }
        for entry in entries.values { entry.panel.orderFrontRegardless() }
    }

    /// Updates where the app menus end and where the icons begin (for the Split shape).
    func refreshExtents() {
        guard moods.activeMood.style != .none, moods.activeMood.shape == .split else { return }
        let geometry = MenuBarGeometry.shared
        let menus = geometry.appMenusMaxX()
        for screen in NSScreen.screens {
            guard let entry = entries[screen.displayID] else { continue }
            let left = menus.map { max(0, $0 - screen.frame.minX) } ?? 0
            let right = geometry.statusItemsMinX(on: screen).map { $0 - screen.frame.minX } ?? .greatestFiniteMagnitude
            if abs(entry.model.leftExtent - left) > 0.5 { entry.model.leftExtent = left }
            if abs(entry.model.rightStart - right) > 0.5 { entry.model.rightStart = right }
        }
    }
}

/// A fake menu bar to preview a mood in Settings.
struct MoodPreview: View {
    let mood: Mood

    var body: some View {
        let model = OverlayModel(mood: mood, barHeight: 26)
        model.leftExtent = 190
        model.rightStart = 360
        return ZStack(alignment: .top) {
            LinearGradient(colors: [Color(red: 0.95, green: 0.62, blue: 0.35), Color(red: 0.36, green: 0.30, blue: 0.62)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            BackdropView(model: model)
                .frame(height: 26)
            HStack(spacing: 14) {
                Image(systemName: "apple.logo").font(.system(size: 12, weight: .semibold))
                Text("Finder").fontWeight(.bold)
                Text("File")
                Text("Edit")
                Text("View")
                Spacer()
                Image(systemName: "sparkle")
                Image(systemName: "battery.75")
                Image(systemName: "wifi")
                Image(systemName: "switch.2")
                Text("Sun 9:41")
            }
            .font(.system(size: 12.5))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .frame(height: 26)
        }
        .frame(width: 520, height: 70)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

/// macOS moves ordinary windows out from under the menu bar: this one must stay exactly there.
final class BackdropPanel: NSPanel {
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
