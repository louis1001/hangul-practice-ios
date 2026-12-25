import Foundation
import XCTest
@testable import hangul_practice

@MainActor
final class PurchaseManagerTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "PurchaseManagerTests.\(UUID().uuidString)"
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

    func testVersionComparatorSemverRules() {
        XCTAssertTrue(VersionComparator.isVersion("1.0", lessThan: "2.0"))
        XCTAssertTrue(VersionComparator.isVersion("1.3", lessThan: "2.0"))
        XCTAssertTrue(VersionComparator.isVersion("1.9.9", lessThan: "2.0"))
        XCTAssertFalse(VersionComparator.isVersion("2.0", lessThan: "2.0"))
        XCTAssertFalse(VersionComparator.isVersion("2.0.0", lessThan: "2.0"))
        XCTAssertFalse(VersionComparator.isVersion("2.1", lessThan: "2.0"))
        XCTAssertFalse(VersionComparator.isVersion("", lessThan: "2.0"))
        XCTAssertFalse(VersionComparator.isVersion("abc", lessThan: "2.0"))
    }

    func testFreshV2UserHasNoProAccess() async {
        let mockRC = MockRevenueCatService(initialProEntitlement: false)
        let mockChecker = MockAppTransactionChecker(version: "2.0")
        let manager = PurchaseManager(
            rcService: mockRC,
            appTransactionChecker: mockChecker,
            userDefaults: defaults
        )

        await manager.start()
        defer {
            manager.stopObserving()
            mockRC.finishStream()
        }

        XCTAssertFalse(manager.hasRevenueCatPro)
        XCTAssertFalse(manager.isFoundingLearner)
        XCTAssertFalse(manager.hasProAccess)
        XCTAssertFalse(manager.shouldShowFoundingLearnerGift)
    }

    func testActiveRevenueCatProGrantsAccess() async {
        let mockRC = MockRevenueCatService(initialProEntitlement: true)
        let mockChecker = MockAppTransactionChecker(version: "2.0")
        let manager = PurchaseManager(
            rcService: mockRC,
            appTransactionChecker: mockChecker,
            userDefaults: defaults
        )

        await manager.start()
        defer {
            manager.stopObserving()
            mockRC.finishStream()
        }

        XCTAssertTrue(manager.hasRevenueCatPro)
        XCTAssertTrue(manager.hasProAccess)
        XCTAssertFalse(manager.isFoundingLearner)
    }

    func testReactiveStreamUpdatesEntitlementWithoutRestart() async {
        let mockRC = MockRevenueCatService(initialProEntitlement: false)
        let mockChecker = MockAppTransactionChecker(version: "2.0")
        let manager = PurchaseManager(
            rcService: mockRC,
            appTransactionChecker: mockChecker,
            userDefaults: defaults
        )

        await manager.start()
        defer {
            manager.stopObserving()
            mockRC.finishStream()
        }

        XCTAssertFalse(manager.hasProAccess)

        mockRC.yield(true)
        await waitUntil { manager.hasProAccess }
        XCTAssertTrue(manager.hasRevenueCatPro)
        XCTAssertTrue(manager.hasProAccess)

        mockRC.yield(false)
        await waitUntil { !manager.hasProAccess }
        XCTAssertFalse(manager.hasRevenueCatPro)
        XCTAssertFalse(manager.hasProAccess)
    }

    func testFoundingLearnerLegacyVersionUnlocksProAndShowsGiftOnce() async {
        let mockRC1 = MockRevenueCatService(initialProEntitlement: false)
        let mockChecker1 = MockAppTransactionChecker(version: "1.3")
        let manager1 = PurchaseManager(
            rcService: mockRC1,
            appTransactionChecker: mockChecker1,
            userDefaults: defaults
        )

        await manager1.start()
        XCTAssertTrue(manager1.isFoundingLearner)
        XCTAssertTrue(manager1.hasProAccess)
        XCTAssertTrue(manager1.shouldShowFoundingLearnerGift)

        manager1.dismissFoundingLearnerGift()
        XCTAssertFalse(manager1.shouldShowFoundingLearnerGift)

        manager1.stopObserving()
        mockRC1.finishStream()

        let mockRC2 = MockRevenueCatService(initialProEntitlement: false)
        let mockChecker2 = MockAppTransactionChecker(version: "1.3")
        let manager2 = PurchaseManager(
            rcService: mockRC2,
            appTransactionChecker: mockChecker2,
            userDefaults: defaults
        )

        await manager2.start()
        defer {
            manager2.stopObserving()
            mockRC2.finishStream()
        }

        XCTAssertTrue(manager2.isFoundingLearner)
        XCTAssertTrue(manager2.hasProAccess)
        XCTAssertFalse(manager2.shouldShowFoundingLearnerGift)
    }

    func testFoundingLearnerRemainsUnlockedOfflineWhenTransactionUnavailable() async {
        defaults.set(true, forKey: PurchaseManager.isFoundingLearnerKey)
        defaults.set(true, forKey: PurchaseManager.didShowFoundingLearnerGiftKey)

        let mockRC = MockRevenueCatService(initialProEntitlement: false)
        let mockChecker = MockAppTransactionChecker(version: nil)
        let manager = PurchaseManager(
            rcService: mockRC,
            appTransactionChecker: mockChecker,
            userDefaults: defaults
        )

        await manager.start()
        defer {
            manager.stopObserving()
            mockRC.finishStream()
        }

        XCTAssertTrue(manager.isFoundingLearner)
        XCTAssertTrue(manager.hasProAccess)
        XCTAssertFalse(manager.shouldShowFoundingLearnerGift)
    }

    func testRestorePurchasesUpdatesProAccess() async {
        let mockRC = MockRevenueCatService(
            initialProEntitlement: false,
            restoreResult: .success(true)
        )
        let mockChecker = MockAppTransactionChecker(version: "2.0")
        let manager = PurchaseManager(
            rcService: mockRC,
            appTransactionChecker: mockChecker,
            userDefaults: defaults
        )

        await manager.restorePurchases()

        XCTAssertTrue(manager.hasRevenueCatPro)
        XCTAssertTrue(manager.hasProAccess)
        XCTAssertFalse(manager.isRestoring)
        XCTAssertNil(manager.lastErrorMessage)
    }

    func testRestorePurchasesSurfacesErrorMessage() async {
        let mockRC = MockRevenueCatService(
            initialProEntitlement: false,
            restoreResult: .failure(MockRestoreError.failed)
        )
        let mockChecker = MockAppTransactionChecker(version: "2.0")
        let manager = PurchaseManager(
            rcService: mockRC,
            appTransactionChecker: mockChecker,
            userDefaults: defaults
        )

        await manager.restorePurchases()

        XCTAssertFalse(manager.hasRevenueCatPro)
        XCTAssertFalse(manager.hasProAccess)
        XCTAssertFalse(manager.isRestoring)
        XCTAssertNotNil(manager.lastErrorMessage)
    }

    private func waitUntil(
        timeoutNanoseconds: UInt64 = 1_000_000_000,
        condition: () -> Bool
    ) async {
        let step: UInt64 = 10_000_000
        var elapsed: UInt64 = 0
        while !condition() && elapsed < timeoutNanoseconds {
            try? await Task.sleep(nanoseconds: step)
            elapsed += step
        }
    }
}

private enum MockRestoreError: LocalizedError {
    case failed

    var errorDescription: String? {
        "Mock restore failed."
    }
}

private struct MockAppTransactionChecker: AppTransactionChecking {
    let version: String?

    func originalAppVersion() async -> String? {
        version
    }
}

private final class MockRevenueCatService: RevenueCatPurchasing, @unchecked Sendable {
    var initialProEntitlement: Bool
    var restoreResult: Result<Bool, Error>
    private let stream: AsyncStream<Bool>
    private let continuation: AsyncStream<Bool>.Continuation

    init(
        initialProEntitlement: Bool = false,
        restoreResult: Result<Bool, Error> = .success(false)
    ) {
        self.initialProEntitlement = initialProEntitlement
        self.restoreResult = restoreResult

        var capturedContinuation: AsyncStream<Bool>.Continuation?
        self.stream = AsyncStream<Bool> { continuation in
            capturedContinuation = continuation
        }
        self.continuation = capturedContinuation!
    }

    func hasActiveProEntitlement() async throws -> Bool {
        initialProEntitlement
    }

    func restoreProEntitlement() async throws -> Bool {
        try restoreResult.get()
    }

    func proEntitlementUpdates() -> AsyncStream<Bool> {
        stream
    }

    func yield(_ value: Bool) {
        continuation.yield(value)
    }

    func finishStream() {
        continuation.finish()
    }
}
