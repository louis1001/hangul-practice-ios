import SwiftData
import SwiftUI
import UIKit
import XCTest
@testable import hangul_practice

@MainActor
final class ContentViewTabsTests: XCTestCase {
    func testAppTabHasAllFourExpectedTabs() {
        XCTAssertEqual(AppTab.allCases, [.read, .packs, .quiz, .trace])
    }

    func testContentViewInstantiatesWithEnvironmentAndModelContainer() throws {
        let packs = (try? PackCatalog.loadPacks()) ?? []
        let schema = Schema([CharacterMastery.self, QuizSessionRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let purchaseManager = PurchaseManager()

        let rootView = ContentView(storeKitViewModel: StoreKitViewModel(), packs: packs)
            .environment(purchaseManager)
            .modelContainer(container)

        let hostingController = UIHostingController(rootView: rootView)
        hostingController.loadViewIfNeeded()

        XCTAssertNotNil(hostingController.view)
    }
}
