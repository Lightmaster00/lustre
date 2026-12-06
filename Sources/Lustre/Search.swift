import AppKit
import SwiftUI

final class SearchModel: ObservableObject {
    let items: [MenuBarItem]
    @Published var query = "" { didSet { selection = 0 } }
    @Published var selection = 0

    init(items: [MenuBarItem]) {
        self.items = items
    }

    var results: [MenuBarItem] { ItemSearch.filter(items, query: query) }
}

/// "Find any menu bar item by name": a Spotlight-like field, then Return opens the icon's menu.
@MainActor
final class SearchController: NSObject, NSWindowDelegate {
    private let sections: MenuBarSections
    private let actions: ItemActions
    private var panel: KeyPanel?
    private var model: SearchModel?
    private var keyMonitor: Any?

    init(sections: MenuBarSections, actions: ItemActions) {
        self.sections = sections
        self.actions = actions
    }

    func toggle() {
        panel == nil ? show() : close()
    }

    func show() {
        close()
        guard Permissions.accessibility else {
            Permissions.requestAccessibility()
            return
        }
        let items = MenuBarScanner.scan(sections: sections)
        Task { await ItemIcons.shared.refresh(items) }
        let model = SearchModel(items: items)
        self.model = model

        let size = CGSize(width: 560, height: 380)
        let p = KeyPanel(size: size)
        p.delegate = self
        let host = NSHostingView(rootView: SearchView(model: model, icons: ItemIcons.shared) { [weak self] item in
            self?.pick(item)
        })
        host.frame = CGRect(origin: .zero, size: size)
        p.contentView = host
        let vf = NSScreen.underMouse.visibleFrame
        p.setFrameOrigin(CGPoint(x: vf.midX - size.width / 2, y: vf.maxY - size.height - vf.height * 0.12))
        p.makeKeyAndOrderFront(nil)
        panel = p

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let model = self.model, event.window === self.panel else { return event }
            let count = model.results.count
            switch event.keyCode {
            case 125: // ↓
                if count > 0 { model.selection = min(model.selection + 1, count - 1) }
                return nil
            case 126: // ↑
                model.selection = max(model.selection - 1, 0)
                return nil
            case 36, 76: // Return
                let results = model.results
                if results.indices.contains(model.selection) { self.pick(results[model.selection]) }
                return nil
            case 53: // Escape
                self.close()
                return nil
            default:
                return event
            }
        }
    }

    private func pick(_ item: MenuBarItem) {
        close()
        actions.open(item)
    }

    func close() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        panel?.delegate = nil
        panel?.orderOut(nil)
        panel = nil
        model = nil
    }

    nonisolated func windowDidResignKey(_ notification: Notification) {
        MainActor.assumeIsolated { close() }
    }
}

struct SearchView: View {
    @ObservedObject var model: SearchModel
    @ObservedObject var icons: ItemIcons
    let onPick: (MenuBarItem) -> Void
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.secondary)
                TextField(S.searchPlaceholder, text: $model.query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 20))
                    .focused($focused)
            }
            .padding(.horizontal, 18)
            .frame(height: 54)
            Divider()
            let results = model.results
            if results.isEmpty {
                Text(S.searchEmpty)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 2) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, item in
                                row(item, selected: index == model.selection)
                                    .id(item.id)
                                    .onTapGesture { onPick(item) }
                            }
                        }
                        .padding(6)
                    }
                    .onChange(of: model.selection) { _, new in
                        if results.indices.contains(new) { proxy.scrollTo(results[new].id) }
                    }
                }
            }
        }
        .frame(width: 520, height: 340)
        .hudBackground(cornerRadius: 18)
        .padding(20)
        .onAppear { focused = true }
    }

    private func row(_ item: MenuBarItem, selected: Bool) -> some View {
        let image = icons.image(for: item)
        return HStack(spacing: 12) {
            Image(nsImage: image)
                .renderingMode(image.isTemplate ? .template : .original)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 22, height: 18)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.displayName).font(.system(size: 13.5, weight: .medium)).lineLimit(1)
                if item.displayName != item.appName {
                    Text(item.appName).font(.system(size: 11)).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer()
            Label(item.section.title, systemImage: item.section.symbol)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
            .fill(selected ? Color.accentColor.opacity(0.85) : Color.clear))
        .foregroundStyle(selected ? Color.white : Color.primary)
        .contentShape(Rectangle())
    }
}
