import XCTest
@testable import Lustre

final class ProfileTests: XCTestCase {
    func testOnlyKnownIconsInTheWrongSectionMove() {
        let profile = LayoutProfile(name: "Présentation", zones: ["slack|Slack|0": .floating, "wifi|Wi-Fi|0": .visible, "dropbox||0": .hidden])
        let current: [(id: String, zone: Zone)] = [("slack|Slack|0", .visible), ("wifi|Wi-Fi|0", .visible), ("new|App|0", .visible), ("dropbox||0", .visible)]
        let moves = ProfilePlanner.moves(current: current, profile: profile)
        XCTAssertEqual(moves.map(\.id), ["slack|Slack|0", "dropbox||0"])
        XCTAssertEqual(moves.map(\.zone), [.floating, .hidden])
    }

    func testNextProfileGoesRound() {
        let a = LayoutProfile(name: "Travail", zones: [:]), b = LayoutProfile(name: "Présentation", zones: [:])
        XCTAssertEqual(ProfilePlanner.next(after: nil, in: [a, b])?.id, a.id)
        XCTAssertEqual(ProfilePlanner.next(after: a.id, in: [a, b])?.id, b.id)
        XCTAssertEqual(ProfilePlanner.next(after: b.id, in: [a, b])?.id, a.id)
        XCTAssertEqual(ProfilePlanner.next(after: UUID(), in: [a, b])?.id, a.id)
        XCTAssertNil(ProfilePlanner.next(after: nil, in: []))
    }

    func testProfilesAreSaved() throws {
        let profiles = [LayoutProfile(name: "Travail", zones: ["x|y|0": .hidden])]
        XCTAssertEqual(try JSONDecoder().decode([LayoutProfile].self, from: JSONEncoder().encode(profiles)), profiles)
    }

    func testRecognizesTheSharingIndicatorInEveryLanguage() {
        for title in ["Screen Recording", "Enregistrement de l’écran", "Partage d'écran", "Bildschirmaufnahme", "Compartir pantalla", "画面収録"] {
            XCTAssertTrue(SharingDetector.isIndicator(title: title), title)
        }
        for title in ["Wi-Fi", "Battery", "Focus", "Écran", "Display", "Bildschirm"] {
            XCTAssertFalse(SharingDetector.isIndicator(title: title), title)
        }
    }
}
