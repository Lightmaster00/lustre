import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
    private var window: NSWindow?
    private let services: Services

    init(services: Services) {
        self.services = services
    }

    func show() {
        if window == nil {
            let host = NSHostingController(rootView: SettingsView(services: services))
            let w = NSWindow(contentViewController: host)
            w.title = S.settingsTitle
            w.styleMask = [.titled, .closable, .miniaturizable]
            w.isReleasedWhenClosed = false
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}

@MainActor
struct SettingsView: View {
    let services: Services

    var body: some View {
        TabView {
            GeneralTab()
                .tabItem { Label(S.tabGeneral, systemImage: "gearshape") }
            ItemsTab(services: services)
                .tabItem { Label(S.tabItems, systemImage: "menubar.rectangle") }
            AppearanceTab(moods: services.moods)
                .tabItem { Label(S.tabAppearance, systemImage: "paintpalette") }
            AboutTab()
                .tabItem { Label(S.tabAbout, systemImage: "info.circle") }
        }
        .frame(width: 660, height: 560)
    }
}

// MARK: - General

@MainActor
private struct GeneralTab: View {
    @ObservedObject private var prefs = Prefs.shared
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var accessibility = Permissions.accessibility
    @State private var screenRecording = Permissions.screenRecording
    private let poll = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section {
                Toggle(S.launchAtLogin, isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in LoginItem.set(on) }
                Picker(S.iconStyle, selection: $prefs.iconStyle) {
                    Label(S.iconSparkle, systemImage: "sparkle").tag(IconStyle.sparkle)
                    Label(S.iconChevron, systemImage: "chevron.left").tag(IconStyle.chevron)
                    Label(S.iconDot, systemImage: "circle.fill").tag(IconStyle.dot)
                }
            }
            Section(S.revealHeader) {
                Toggle(S.onClick, isOn: $prefs.showOnClick)
                Toggle(S.onHover, isOn: $prefs.showOnHover)
                Toggle(S.onScroll, isOn: $prefs.showOnScroll)
                Toggle(S.autoRehide, isOn: $prefs.autoRehide)
                if prefs.autoRehide {
                    LabeledContent(S.afterSeconds(Int(prefs.rehideDelay))) {
                        Slider(value: $prefs.rehideDelay, in: 2...30, step: 1).frame(width: 220)
                    }
                }
            }
            Section(S.floatingHeader) {
                Toggle(S.floatingEnable, isOn: $prefs.floatingBarEnabled)
                Text(S.floatingHelp).font(.callout).foregroundStyle(.secondary)
            }
            Section(S.shortcutsHeader) {
                Toggle(S.shortcutsEnable, isOn: $prefs.hotkeysEnabled)
                LabeledContent(S.scToggle) { Text("⌃⌥⌘H").monospaced() }
                LabeledContent(S.scFloating) { Text("⌃⌥⌘B").monospaced() }
                LabeledContent(S.scSearch) { Text("⌃⌥⌘F").monospaced() }
            }
            Section(S.permissionsHeader) {
                permissionRow(S.accessibility, S.accessibilityHelp, granted: accessibility) {
                    Permissions.requestAccessibility()
                }
                permissionRow(S.screenRecording, S.screenRecordingHelp, granted: screenRecording) {
                    Permissions.requestScreenRecording()
                }
            }
        }
        .formStyle(.grouped)
        .onReceive(poll) { _ in
            accessibility = Permissions.accessibility
            screenRecording = Permissions.screenRecording
        }
    }

    private func permissionRow(_ title: String, _ help: String, granted: Bool, action: @escaping () -> Void) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(help).font(.callout).foregroundStyle(.secondary)
            }
            Spacer()
            if granted {
                Label(S.granted, systemImage: "checkmark.circle.fill").foregroundStyle(.green)
            } else {
                Button(S.grant, action: action)
            }
        }
    }
}

// MARK: - Menu bar items

@MainActor
private final class ItemsModel: ObservableObject {
    @Published var items: [MenuBarItem] = []
    @Published var busy = false
    let services: Services

    init(services: Services) {
        self.services = services
    }

    func refresh() {
        items = MenuBarScanner.scan(sections: services.sections)
        let snapshot = items
        Task { await ItemIcons.shared.refresh(snapshot) }
    }

    func move(id: String, to zone: Zone) {
        guard !busy, let item = items.first(where: { $0.id == id }), item.section != zone else { return }
        busy = true
        Task {
            await services.actions.move(item, to: zone)
            refresh()
            busy = false
        }
    }
}

@MainActor
private struct ItemsTab: View {
    @StateObject private var model: ItemsModel
    @ObservedObject private var prefs = Prefs.shared
    @ObservedObject private var icons = ItemIcons.shared

    init(services: Services) {
        _model = StateObject(wrappedValue: ItemsModel(services: services))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(S.itemsHelp).font(.callout).foregroundStyle(.secondary)
                Spacer()
                if model.busy { ProgressView().controlSize(.small) }
                Button { model.refresh() } label: { Label(S.refresh, systemImage: "arrow.clockwise") }
            }
            if !Permissions.accessibility {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text(S.needsAccessibility)
                    Spacer()
                    Button(S.grant) { Permissions.requestAccessibility() }
                }
                .padding(10)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.orange.opacity(0.12)))
            }
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(Zone.allCases) { zone in
                        if zone != .floating || prefs.floatingBarEnabled {
                            zoneBox(zone)
                        }
                    }
                }
            }
            Toggle(S.realIcons, isOn: $prefs.realIcons)
                .onChange(of: prefs.realIcons) { _, on in
                    if on && !Permissions.screenRecording { Permissions.requestScreenRecording() }
                    model.refresh()
                }
        }
        .padding(20)
        .onAppear { model.refresh() }
    }

    private func zoneBox(_ zone: Zone) -> some View {
        let items = model.items.filter { $0.section == zone }
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(zone.title, systemImage: zone.symbol).font(.headline)
                Text("\(items.count)").foregroundStyle(.secondary)
                Spacer()
            }
            Text(zone.help).font(.caption).foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    if items.isEmpty {
                        Text(S.emptySection).font(.callout).foregroundStyle(.tertiary).frame(height: 34)
                    }
                    ForEach(items.reversed()) { item in
                        chip(item)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.05)))
        .dropDestination(for: String.self) { ids, _ in
            guard let id = ids.first else { return false }
            model.move(id: id, to: zone)
            return true
        }
    }

    private func chip(_ item: MenuBarItem) -> some View {
        let image = icons.image(for: item)
        return HStack(spacing: 6) {
            Image(nsImage: image)
                .renderingMode(image.isTemplate ? .template : .original)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 18, height: 16)
            Text(item.displayName).font(.system(size: 12)).lineLimit(1)
        }
        .padding(.horizontal, 9)
        .frame(height: 30)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color(nsColor: .controlBackgroundColor)))
        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color.primary.opacity(0.1)))
        .help(item.appName)
        .draggable(item.id)
        .contextMenu {
            ForEach(Zone.allCases) { zone in
                if zone != item.section && (zone != .floating || prefs.floatingBarEnabled) {
                    Button(S.moveTo(zone.title)) { model.move(id: item.id, to: zone) }
                }
            }
        }
    }
}

// MARK: - Appearance

@MainActor
private struct AppearanceTab: View {
    @ObservedObject private var prefs = Prefs.shared
    let moods: MoodController
    @State private var editingID: UUID = Prefs.shared.dayMoodID

    var body: some View {
        Form {
            Section(S.moodsHeader) {
                Picker(S.dayMood, selection: $prefs.dayMoodID) { moodOptions }
                Picker(S.nightMood, selection: $prefs.nightMoodID) { moodOptions }
                Picker(S.switchMode, selection: $prefs.moodSwitch) {
                    Text(S.switchOff).tag(MoodSwitch.off)
                    Text(S.switchAppearance).tag(MoodSwitch.appearance)
                    Text(S.switchSchedule).tag(MoodSwitch.schedule)
                }
                if prefs.moodSwitch == .schedule {
                    DatePicker(S.dayStarts, selection: minutes($prefs.dayStart), displayedComponents: .hourAndMinute)
                    DatePicker(S.nightStarts, selection: minutes($prefs.nightStart), displayedComponents: .hourAndMinute)
                }
            }
            Section(S.editMood) {
                HStack {
                    Picker(S.editMood, selection: $editingID) { moodOptions }.labelsHidden()
                    Button { newMood(duplicate: false) } label: { Image(systemName: "plus") }.help(S.newMood)
                    Button { newMood(duplicate: true) } label: { Image(systemName: "plus.square.on.square") }.help(S.duplicate)
                    Button { deleteMood() } label: { Image(systemName: "trash") }
                        .help(S.delete).disabled(prefs.moods.count <= 1)
                }
                HStack {
                    Spacer()
                    MoodPreview(mood: editing.wrappedValue)
                    Spacer()
                }
                TextField(S.moodName, text: editing.name)
                Picker(S.style, selection: editing.style) {
                    Text(S.styleNone).tag(Mood.Style.none)
                    Text(S.styleTint).tag(Mood.Style.tint)
                    Text(S.styleGradient).tag(Mood.Style.gradient)
                    Text(S.styleGlass).tag(Mood.Style.glass)
                }
                .pickerStyle(.segmented)
                if editing.wrappedValue.style != .none {
                    ColorPicker(S.color, selection: color(editing.color1), supportsOpacity: true)
                    if editing.wrappedValue.style != .tint {
                        ColorPicker(S.color2, selection: color(editing.color2), supportsOpacity: true)
                    }
                    slider(S.opacity, editing.opacity, 0.05...1)
                    Picker(S.shape, selection: editing.shape) {
                        Text(S.shapeFull).tag(Mood.Shape.full)
                        Text(S.shapeSplit).tag(Mood.Shape.split)
                    }
                    .pickerStyle(.segmented)
                    slider(S.cornerRadius, editing.cornerRadius, 0...14)
                    slider(S.inset, editing.inset, 0...6)
                    slider(S.border, editing.borderWidth, 0...3)
                    if editing.wrappedValue.borderWidth > 0 {
                        ColorPicker(S.borderColor, selection: color(editing.borderColor), supportsOpacity: true)
                    }
                    Toggle(S.shadow, isOn: editing.shadow)
                }
                Text(S.appearanceTip).font(.callout).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear { moods.previewMood = editing.wrappedValue }
        .onDisappear { moods.previewMood = nil }
        .onChange(of: editing.wrappedValue) { _, mood in moods.previewMood = mood }
    }

    @ViewBuilder private var moodOptions: some View {
        ForEach(prefs.moods) { mood in
            Text(mood.name).tag(mood.id)
        }
    }

    private var editing: Binding<Mood> {
        Binding(
            get: { prefs.mood(editingID) },
            set: { new in
                if let i = prefs.moods.firstIndex(where: { $0.id == new.id }) { prefs.moods[i] = new }
            }
        )
    }

    private func color(_ binding: Binding<RGBA>) -> Binding<Color> {
        Binding(get: { binding.wrappedValue.color }, set: { binding.wrappedValue = RGBA($0) })
    }

    private func minutes(_ binding: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { Calendar.current.startOfDay(for: Date()).addingTimeInterval(TimeInterval(binding.wrappedValue * 60)) },
            set: { binding.wrappedValue = MoodClock.minuteOfDay($0) }
        )
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>) -> some View {
        LabeledContent(title) {
            Slider(value: value, in: range).frame(width: 240)
        }
    }

    private func newMood(duplicate: Bool) {
        var mood = duplicate ? prefs.mood(editingID) : Mood(name: S.newMood, style: .tint,
                                                            color1: RGBA(0.4, 0.5, 1, 0.6), color2: RGBA(0.9, 0.4, 0.8, 0.6))
        mood.id = UUID()
        if duplicate { mood.name += " 2" }
        prefs.moods.append(mood)
        editingID = mood.id
    }

    private func deleteMood() {
        guard prefs.moods.count > 1 else { return }
        prefs.moods.removeAll { $0.id == editingID }
        let first = prefs.moods[0].id
        if !prefs.moods.contains(where: { $0.id == prefs.dayMoodID }) { prefs.dayMoodID = first }
        if !prefs.moods.contains(where: { $0.id == prefs.nightMoodID }) { prefs.nightMoodID = first }
        editingID = first
    }
}

// MARK: - About

@MainActor
private struct AboutTab: View {
    @ObservedObject private var prefs = Prefs.shared

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 112, height: 112)
            Text("Lustre").font(.system(size: 28, weight: .bold))
            Text(S.tagline).foregroundStyle(.secondary)
            Text(S.version(Updater.currentVersion)).font(.callout).foregroundStyle(.secondary)
            if Updater.isConfigured {
                Toggle(S.autoUpdates, isOn: $prefs.autoCheckUpdates).toggleStyle(.checkbox)
                Button(S.checkUpdates) { Updater.checkNow() }
            }
            Link(S.sourceCode, destination: URL(string: "https://github.com/Lightmaster00/lustre")!)
            Text(S.license).font(.caption).foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .padding()
    }
}
