import SwiftData
import SwiftUI
import UIKit
import XCTest
@testable import hangul_practice

@MainActor
final class MultiLocaleLayoutTests: XCTestCase {
    private let stressLocales = ["de", "fr", "ja"]
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "MultiLocaleLayoutTests.\(UUID().uuidString)"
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

    func testAllKeyViewsRenderAtCompactIPhoneSizeAcrossStressLocales() throws {
        try assertKeyViewsRender(at: CGSize(width: 375, height: 667))
    }

    func testAllKeyViewsRenderAtIPadSizeAcrossStressLocales() throws {
        try assertKeyViewsRender(at: CGSize(width: 1024, height: 1366))
    }

    // MARK: - Helpers

    private func assertKeyViewsRender(at size: CGSize) throws {
        let packs = try PackCatalog.loadPacks()
        let schema = Schema([CharacterMastery.self, QuizSessionRecord.self])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let storeKitViewModel = StoreKitViewModel()
        let lockedManager = makePurchaseManager(isPro: false)
        let proManager = makePurchaseManager(isPro: true)

        for localeIdentifier in stressLocales {
            let locale = Locale(identifier: localeIdentifier)

            renderAndAssert(
                ContentView(storeKitViewModel: storeKitViewModel, packs: packs)
                    .environment(proManager)
                    .modelContainer(container)
                    .environment(\.locale, locale),
                at: size
            )

            renderAndAssert(
                PacksView(packs: packs)
                    .environment(lockedManager)
                    .environment(\.locale, locale),
                at: size
            )

            renderAndAssert(
                QuizTabView(packs: packs)
                    .environment(proManager)
                    .modelContainer(container)
                    .environment(\.locale, locale),
                at: size
            )

            renderAndAssert(
                TraceTabView(packs: packs)
                    .environment(proManager)
                    .environment(\.locale, locale),
                at: size
            )

            renderAndAssert(
                InformationView(storeKitViewModel: storeKitViewModel)
                    .environment(lockedManager)
                    .environment(\.locale, locale),
                at: size
            )
        }
    }

    private func renderAndAssert<V: View>(_ view: V, at size: CGSize) {
        let controller = UIHostingController(rootView: view)
        controller.view.frame = CGRect(origin: .zero, size: size)
        controller.view.layoutIfNeeded()

        XCTAssertNotNil(controller.view)
        XCTAssertEqual(controller.view.frame.width, size.width)
    }

    private func makePurchaseManager(isPro: Bool) -> PurchaseManager {
        let manager = PurchaseManager(
            rcService: StubMultiLocaleRevenueCatService(),
            appTransactionChecker: StubMultiLocaleAppTransactionChecker(),
            userDefaults: defaults
        )
        manager.applyEntitlementStatus(isPro)
        return manager
    }
}

private struct StubMultiLocaleRevenueCatService: RevenueCatPurchasing {
    func hasActiveProEntitlement() async throws -> Bool { false }
    func restoreProEntitlement() async throws -> Bool { false }
    func proEntitlementUpdates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }
}

private struct StubMultiLocaleAppTransactionChecker: AppTransactionChecking {
    func originalAppVersion() async -> String? { "2.0" }
}
