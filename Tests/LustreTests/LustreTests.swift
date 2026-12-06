import ApplicationServices
import XCTest
@testable import Lustre

final class MoodTests: XCTestCase {
    func testHexRoundTrip() {
        let c = RGBA(hex: "#FF7A45")!
        XCTAssertEqual(c.hex, "#FF7A45")
        XCTAssertEqual(RGBA(hex: "1E1B4B80")!.hex, "#1E1B4B80")
        XCTAssertNil(RGBA(hex: "#12345"))
        XCTAssertNil(RGBA(hex: "nothex"))
    }

    func testCodableRoundTrip() throws {
        let moods = Mood.builtIn
        let data = try JSONEncoder().encode(moods)
        XCTAssertEqual(try JSONDecoder().decode([Mood].self, from: data), moods)
    }

    func testOldMoodsStillDecode() throws {
        let json = #"[{"name":"Old","style":"tint"}]"#.data(using: .utf8)!
        let moods = try JSONDecoder().decode([Mood].self, from: json)
        XCTAssertEqual(moods.first?.name, "Old")
        XCTAssertEqual(moods.first?.style, .tint)
        XCTAssertEqual(moods.first?.shape, .full)
    }

    func testBuiltInIDsAreUnique() {
        XCTAssertEqual(Set(Mood.builtIn.map(\.id)).count, Mood.builtIn.count)
    }
}

final class MoodClockTests: XCTestCase {
    func testDayThenNight() {
        // Day 07:00 → 20:00
        XCTAssertTrue(MoodClock.isNight(minute: 6 * 60 + 59, dayStart: 420, nightStart: 1200))
        XCTAssertFalse(MoodClock.isNight(minute: 7 * 60, dayStart: 420, nightStart: 1200))
        XCTAssertFalse(MoodClock.isNight(minute: 19 * 60 + 59, dayStart: 420, nightStart: 1200))
        XCTAssertTrue(MoodClock.isNight(minute: 20 * 60, dayStart: 420, nightStart: 1200))
        XCTAssertTrue(MoodClock.isNight(minute: 23 * 60, dayStart: 420, nightStart: 1200))
    }

    func testDayAcrossMidnight() {
        // Day 22:00 → 06:00 (night workers)
        XCTAssertFalse(MoodClock.isNight(minute: 23 * 60, dayStart: 1320, nightStart: 360))
        XCTAssertFalse(MoodClock.isNight(minute: 2 * 60, dayStart: 1320, nightStart: 360))
        XCTAssertTrue(MoodClock.isNight(minute: 12 * 60, dayStart: 1320, nightStart: 360))
    }

    func testSameTimeMeansAlwaysDay() {
        XCTAssertFalse(MoodClock.isNight(minute: 0, dayStart: 600, nightStart: 600))
    }
}

final class LayoutTests: XCTestCase {
    let size = CGSize(width: 1512, height: 33)

    func testFullBar() {
        let r = BackdropLayout.rects(shape: .full, size: size, inset: 2, leftExtent: 300, rightStart: 1100)
        XCTAssertEqual(r, [CGRect(x: 2, y: 2, width: 1508, height: 29)])
    }

    func testSplitMakesTwoPills() {
        let r = BackdropLayout.rects(shape: .split, size: size, inset: 2, leftExtent: 300, rightStart: 1100)
        XCTAssertEqual(r.count, 2)
        XCTAssertEqual(r[0].minX, 2)
        XCTAssertEqual(r[0].maxX, 308)
        XCTAssertEqual(r[1].minX, 1092)
        XCTAssertEqual(r[1].maxX, 1510)
    }

    func testSplitFallsBackToFullWhenCrowded() {
        let r = BackdropLayout.rects(shape: .split, size: size, inset: 2, leftExtent: 1000, rightStart: 1020)
        XCTAssertEqual(r.count, 1)
    }

    func testSplitWithoutMenus() {
        let r = BackdropLayout.rects(shape: .split, size: size, inset: 2, leftExtent: 0, rightStart: 1100)
        XCTAssertEqual(r.count, 1)
        XCTAssertEqual(r[0].minX, 1092)
    }
}

final class ItemTests: XCTestCase {
    func testClassification() {
        // Floating separator at x 100, hidden separator at x 400.
        XCTAssertEqual(MenuBarItem.classify(itemMaxX: 90, hiddenSeparatorMinX: 400, floatingSeparatorMinX: 100), .floating)
        XCTAssertEqual(MenuBarItem.classify(itemMaxX: 300, hiddenSeparatorMinX: 400, floatingSeparatorMinX: 100), .hidden)
        XCTAssertEqual(MenuBarItem.classify(itemMaxX: 500, hiddenSeparatorMinX: 400, floatingSeparatorMinX: 100), .visible)
        XCTAssertEqual(MenuBarItem.classify(itemMaxX: 90, hiddenSeparatorMinX: 400, floatingSeparatorMinX: nil), .hidden)
        XCTAssertEqual(MenuBarItem.classify(itemMaxX: 90, hiddenSeparatorMinX: nil, floatingSeparatorMinX: nil), .visible)
    }

    private func item(_ title: String, app: String, zone: Zone) -> MenuBarItem {
        MenuBarItem(id: "\(app)|\(title)", pid: 1, appName: app, bundleID: nil, title: title,
                    frame: .zero, section: zone, element: AXUIElementCreateApplication(1))
    }

    func testSearch() {
        let items = [
            item("Wi‑Fi", app: "Control Center", zone: .visible),
            item("Battery", app: "Control Center", zone: .hidden),
            item("", app: "Dropbox", zone: .floating),
            item("Écran", app: "Control Center", zone: .hidden),
        ]
        XCTAssertEqual(ItemSearch.filter(items, query: "drop").map(\.appName), ["Dropbox"])
        XCTAssertEqual(ItemSearch.filter(items, query: "ecran").map(\.title), ["Écran"])
        XCTAssertEqual(ItemSearch.filter(items, query: "control bat").map(\.title), ["Battery"])
        XCTAssertEqual(ItemSearch.filter(items, query: "").first?.section, .visible)
        XCTAssertEqual(ItemSearch.filter(items, query: "").last?.section, .floating)
        XCTAssertEqual(items[2].displayName, "Dropbox")
    }
}

@MainActor
final class UpdaterTests: XCTestCase {
    func testVersionComparison() {
        XCTAssertTrue(Updater.isNewer("1.0.1", than: "1.0.0"))
        XCTAssertTrue(Updater.isNewer("1.10.0", than: "1.9.9"))
        XCTAssertFalse(Updater.isNewer("1.0.0", than: "1.0.0"))
        XCTAssertFalse(Updater.isNewer("0.9.9", than: "1.0.0"))
    }
}
