import Foundation
import SwiftUI
import XCTest
@testable import hangul_practice

@MainActor
final class PaywallWiringTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "PaywallWiringTests.\(UUID().uuidString)"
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

    func testApplyEntitlementStatusUpdatesProAccess() {
        let manager = makeManager()

        XCTAssertFalse(manager.hasProAccess)

        manager.applyEntitlementStatus(true)
        XCTAssertTrue(manager.hasProAccess)

        manager.applyEntitlementStatus(false)
        XCTAssertFalse(manager.hasProAccess)
    }

    func testProPaywallSheetAndFoundingLearnerSheetInstantiate() {
        let manager = makeManager()
        let paywallSheet: AnyView? = AnyView(ProPaywallSheet().environment(manager))
        let foundingSheet: AnyView? = AnyView(FoundingLearnerSheetView().environment(manager))

        XCTAssertNotNil(paywallSheet)
        XCTAssertNotNil(foundingSheet)
    }

    func testFoundingLearnerDismissClearsSheetState() async {
        let manager = makeManager(originalAppVersion: "1.3")

        await manager.refreshFoundingLearnerStatus()
        XCTAssertTrue(manager.shouldShowFoundingLearnerGift)

        manager.dismissFoundingLearnerGift()
        XCTAssertFalse(manager.shouldShowFoundingLearnerGift)
        XCTAssertTrue(manager.hasProAccess)
    }

    private func makeManager(originalAppVersion: String? = "2.0") -> PurchaseManager {
        PurchaseManager(
            rcService: MockPaywallRevenueCatService(),
            appTransactionChecker: MockPaywallAppTransactionChecker(version: originalAppVersion),
            userDefaults: defaults
        )
    }
}

private struct MockPaywallAppTransactionChecker: AppTransactionChecking {
    let version: String?

    func originalAppVersion() async -> String? {
        version
    }
}

private struct MockPaywallRevenueCatService: RevenueCatPurchasing {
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
