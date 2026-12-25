import SwiftUI
import XCTest
@testable import hangul_practice

@MainActor
final class ReadAndPacksViewsTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "ReadAndPacksViewsTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() async throws {
        if let suiteName {
            defaults?.removePersistentDomain(forName: suiteName)
        }
        defaults = nil
        suiteName = nil
        try await super.tearDown()
    }

    func testReadTabViewInstantiatesWithPurchaseManager() {
        let manager = makeManager()

        let lockedView: AnyView? = AnyView(
            ReadTabView(onShowInfo: {})
                .environment(manager)
        )
        XCTAssertNotNil(lockedView)

        manager.applyEntitlementStatus(true)
        let proView: AnyView? = AnyView(
            ReadTabView(onShowInfo: {})
                .environment(manager)
        )
        XCTAssertNotNil(proView)
    }

    func testPacksViewInstantiatesWithLoadedCatalog() throws {
        let manager = makeManager()
        let packs = try PackCatalog.loadPacks()
        XCTAssertEqual(packs.count, 8)

        let injectedView: AnyView? = AnyView(
            PacksView(packs: packs, onShowInfo: {}, onStartQuiz: { _ in })
                .environment(manager)
        )
        XCTAssertNotNil(injectedView)

        let defaultCatalogView: AnyView? = AnyView(
            PacksView()
                .environment(manager)
        )
        XCTAssertNotNil(defaultCatalogView)
    }

    func testPackDetailViewInstantiatesForFreeAndProPacks() throws {
        let manager = makeManager()
        let packs = try PackCatalog.loadPacks()

        let freePack = try XCTUnwrap(PackCatalog.freePacks(from: packs).first)
        let proPack = try XCTUnwrap(PackCatalog.pack(id: "batchim_rules", in: packs))

        let freeDetailView: AnyView? = AnyView(
            PackDetailView(pack: freePack, onStartQuiz: { _ in })
                .environment(manager)
        )
        XCTAssertNotNil(freeDetailView)

        manager.applyEntitlementStatus(true)
        let proDetailView: AnyView? = AnyView(
            PackDetailView(pack: proPack, onStartQuiz: { _ in })
                .environment(manager)
                .environment(\.locale, Locale(identifier: "ja"))
        )
        XCTAssertNotNil(proDetailView)
    }

    private func makeManager() -> PurchaseManager {
        PurchaseManager(
            rcService: MockReadPacksRevenueCatService(),
            appTransactionChecker: MockReadPacksAppTransactionChecker(),
            userDefaults: defaults
        )
    }
}

private struct MockReadPacksAppTransactionChecker: AppTransactionChecking {
    func originalAppVersion() async -> String? {
        "2.0"
    }
}

private struct MockReadPacksRevenueCatService: RevenueCatPurchasing {
    func hasActiveProEntitlement() async throws -> Bool {
        false
    }

    func restoreProEntitlement() async throws -> Bool {
        false
    }

    func proEntitlementUpdates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }
}
