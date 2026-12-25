import SwiftData
import SwiftUI
import UIKit
import XCTest
@testable import hangul_practice

@MainActor
final class QuizAndTraceViewsTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() async throws {
        try await super.setUp()
        suiteName = "QuizAndTraceViewsTests.\(UUID().uuidString)"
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

    func testMasteryHeatLevelClassification() {
        XCTAssertEqual(MasteryHeatLevel.level(for: 0.85), .strong)
        XCTAssertEqual(MasteryHeatLevel.level(for: 0.80), .strong)
        XCTAssertEqual(MasteryHeatLevel.level(for: 0.65), .developing)
        XCTAssertEqual(MasteryHeatLevel.level(for: 0.50), .developing)
        XCTAssertEqual(MasteryHeatLevel.level(for: 0.49), .weak)
        XCTAssertEqual(MasteryHeatLevel.level(for: 0.0), .weak)
    }

    func testQuizTabViewInstantiatesLockedAndUnlocked() throws {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(
            for: CharacterMastery.self,
            QuizSessionRecord.self,
            configurations: configuration
        )
        let packs = [makeSamplePack()]

        let lockedManager = makePurchaseManager(isPro: false)
        XCTAssertFalse(lockedManager.hasProAccess)
        let lockedController = UIHostingController(
            rootView: QuizTabView(packs: packs)
                .environment(lockedManager)
                .modelContainer(container)
        )
        lockedController.loadViewIfNeeded()
        XCTAssertNotNil(lockedController.view)

        let unlockedManager = makePurchaseManager(isPro: true)
        XCTAssertTrue(unlockedManager.hasProAccess)
        let unlockedController = UIHostingController(
            rootView: QuizTabView(packs: packs, pendingPack: .constant(packs.first))
                .environment(unlockedManager)
                .modelContainer(container)
        )
        unlockedController.loadViewIfNeeded()
        XCTAssertNotNil(unlockedController.view)
    }

    func testTraceTabViewInstantiatesLockedAndUnlocked() {
        let packs = [makeSamplePack()]

        let lockedManager = makePurchaseManager(isPro: false)
        XCTAssertFalse(lockedManager.hasProAccess)
        let lockedController = UIHostingController(
            rootView: TraceTabView(packs: packs)
                .environment(lockedManager)
        )
        lockedController.loadViewIfNeeded()
        XCTAssertNotNil(lockedController.view)

        let unlockedManager = makePurchaseManager(isPro: true)
        XCTAssertTrue(unlockedManager.hasProAccess)
        let unlockedController = UIHostingController(
            rootView: TraceTabView(packs: packs)
                .environment(unlockedManager)
        )
        unlockedController.loadViewIfNeeded()
        XCTAssertNotNil(unlockedController.view)
    }

    // MARK: - Helpers

    private func makePurchaseManager(isPro: Bool) -> PurchaseManager {
        let manager = PurchaseManager(
            rcService: StubRevenueCatService(),
            appTransactionChecker: StubAppTransactionChecker(),
            userDefaults: defaults
        )
        manager.applyEntitlementStatus(isPro)
        return manager
    }

    private func makeSamplePack() -> StudyPack {
        let title = LocalizedText(
            en: "Core Consonants",
            ja: "基本子音",
            es: "Consonantes",
            de: "Konsonanten",
            fr: "Consonnes"
        )
        let subtitle = LocalizedText(
            en: "Basic Hangul consonants",
            ja: "基本的なハングル子音",
            es: "Consonantes básicas",
            de: "Grundlegende Konsonanten",
            fr: "Consonnes de base"
        )
        let items = [
            StudyItem(
                id: "g",
                hangul: "ㄱ",
                romanization: "g / k",
                katakana: "ク / カ",
                meaning: LocalizedText(en: "g/k sound", ja: "g/k音", es: "sonido g/k", de: "g/k-Laut", fr: "son g/k"),
                note: nil
            ),
            StudyItem(
                id: "n",
                hangul: "ㄴ",
                romanization: "n",
                katakana: "ン / ナ",
                meaning: LocalizedText(en: "n sound", ja: "n音", es: "sonido n", de: "n-Laut", fr: "son n"),
                note: nil
            )
        ]
        return StudyPack(
            id: "core_consonants",
            icon: "character.book.closed",
            isPro: false,
            title: title,
            subtitle: subtitle,
            items: items
        )
    }
}

private struct StubRevenueCatService: RevenueCatPurchasing {
    func hasActiveProEntitlement() async throws -> Bool { false }
    func restoreProEntitlement() async throws -> Bool { false }
    func proEntitlementUpdates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }
}

private struct StubAppTransactionChecker: AppTransactionChecking {
    func originalAppVersion() async -> String? { "2.0" }
}
