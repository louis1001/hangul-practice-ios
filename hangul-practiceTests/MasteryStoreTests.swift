import Foundation
import SwiftData
import XCTest
@testable import hangul_practice

@MainActor
final class MasteryStoreTests: XCTestCase {
    private var container: ModelContainer!
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: MasteryStore!

    override func setUp() async throws {
        try await super.setUp()
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(
            for: CharacterMastery.self,
            QuizSessionRecord.self,
            configurations: configuration
        )
        suiteName = "MasteryStoreTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        store = MasteryStore(modelContext: container.mainContext, userDefaults: defaults)
    }

    override func tearDown() async throws {
        if let suiteName {
            defaults?.removePersistentDomain(forName: suiteName)
        }
        store = nil
        defaults = nil
        suiteName = nil
        container = nil
        try await super.tearDown()
    }

    func testRecordAttemptCreatesAndUpdatesMastery() throws {
        let t1 = Date(timeIntervalSince1970: 1_000)
        let t2 = Date(timeIntervalSince1970: 2_000)
        let t3 = Date(timeIntervalSince1970: 3_000)

        try store.recordAttempt(character: "ㄱ", isCorrect: false, at: t1)
        var all = try store.allMastery()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].character, "ㄱ")
        XCTAssertEqual(all[0].attemptCount, 1)
        XCTAssertEqual(all[0].correctCount, 0)
        XCTAssertEqual(all[0].lastPracticedAt, t1)
        XCTAssertEqual(all[0].accuracy, 0, accuracy: 0.0001)

        try store.recordAttempt(character: "ㄱ", isCorrect: true, at: t2)
        try store.recordAttempt(character: "ㄱ", isCorrect: true, at: t3)
        all = try store.allMastery()
        XCTAssertEqual(all.count, 1)
        XCTAssertEqual(all[0].attemptCount, 3)
        XCTAssertEqual(all[0].correctCount, 2)
        XCTAssertEqual(all[0].lastPracticedAt, t3)
        XCTAssertEqual(all[0].accuracy, 2.0 / 3.0, accuracy: 0.0001)
    }

    func testWeakCharactersFiltersAndSortsByLowestAccuracy() throws {
        let t1 = Date(timeIntervalSince1970: 1_000)
        let t2 = Date(timeIntervalSince1970: 2_000)
        let t3 = Date(timeIntervalSince1970: 3_000)

        // Single attempt wrong -> not weak (attemptCount < 2)
        try store.recordAttempt(character: "ㄱ", isCorrect: false, at: t1)

        // 3/4 = 0.75 -> not weak (boundary is strictly < 0.75)
        try store.recordAttempt(character: "ㄴ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄴ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄴ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄴ", isCorrect: false, at: t1)

        // 1/2 = 0.50 at t2 (older tie-break)
        try store.recordAttempt(character: "ㄷ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄷ", isCorrect: false, at: t2)

        // 1/2 = 0.50 at t3 (newer tie-break)
        try store.recordAttempt(character: "ㄹ", isCorrect: false, at: t1)
        try store.recordAttempt(character: "ㄹ", isCorrect: true, at: t3)

        // 0/2 = 0.00 (lowest accuracy)
        try store.recordAttempt(character: "ㅁ", isCorrect: false, at: t2)
        try store.recordAttempt(character: "ㅁ", isCorrect: false, at: t3)

        let weak = try store.weakCharacters()
        XCTAssertEqual(weak.map(\.character), ["ㅁ", "ㄷ", "ㄹ"])
    }

    func testWeakCharactersRespectsLimit() throws {
        let t1 = Date(timeIntervalSince1970: 1_000)
        let t2 = Date(timeIntervalSince1970: 2_000)

        // 0/2 = 0.0
        try store.recordAttempt(character: "ㅏ", isCorrect: false, at: t1)
        try store.recordAttempt(character: "ㅏ", isCorrect: false, at: t1)

        // 1/3 = 0.333
        try store.recordAttempt(character: "ㅓ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㅓ", isCorrect: false, at: t1)
        try store.recordAttempt(character: "ㅓ", isCorrect: false, at: t2)

        // 1/2 = 0.5
        try store.recordAttempt(character: "ㅗ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㅗ", isCorrect: false, at: t2)

        let limited = try store.weakCharacters(limit: 2)
        XCTAssertEqual(limited.map(\.character), ["ㅏ", "ㅓ"])

        let zeroLimited = try store.weakCharacters(limit: 0)
        XCTAssertTrue(zeroLimited.isEmpty)

        let unlimited = try store.weakCharacters()
        XCTAssertEqual(unlimited.map(\.character), ["ㅏ", "ㅓ", "ㅗ"])
    }

    func testRecordQuizSessionPersistsDescendingOrder() throws {
        let t1 = Date(timeIntervalSince1970: 1_000)
        let t2 = Date(timeIntervalSince1970: 2_000)
        let t3 = Date(timeIntervalSince1970: 3_000)

        try store.recordQuizSession(packID: "basic-vowels", correctCount: 6, totalCount: 10, completedAt: t1)
        try store.recordQuizSession(packID: "consonants", correctCount: 9, totalCount: 10, completedAt: t3)
        try store.recordQuizSession(packID: "numbers", correctCount: 8, totalCount: 10, completedAt: t2)

        let sessions = try store.allQuizSessions()
        XCTAssertEqual(sessions.map(\.packID), ["consonants", "numbers", "basic-vowels"])
        XCTAssertEqual(sessions.map(\.completedAt), [t3, t2, t1])
        XCTAssertEqual(sessions[0].accuracy, 0.9, accuracy: 0.0001)
    }

    func testShouldRequestReviewRequiresTwoQualifyingQuizzes() throws {
        let now = Date(timeIntervalSince1970: 10_000)

        XCTAssertFalse(try store.shouldRequestReview(now: now))

        // 1 qualifying quiz + 1 below threshold + 1 zero-total quiz -> still false
        try store.recordQuizSession(packID: "pack-1", correctCount: 8, totalCount: 10, completedAt: now)
        try store.recordQuizSession(packID: "pack-2", correctCount: 6, totalCount: 10, completedAt: now)
        try store.recordQuizSession(packID: "pack-3", correctCount: 0, totalCount: 0, completedAt: now)
        XCTAssertFalse(try store.shouldRequestReview(now: now))

        // 2nd qualifying quiz at exact 70% threshold -> true
        try store.recordQuizSession(packID: "pack-4", correctCount: 7, totalCount: 10, completedAt: now)
        XCTAssertTrue(try store.shouldRequestReview(now: now))
    }

    func testShouldRequestReviewRespectsNinetyDayCooldown() throws {
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        try store.recordQuizSession(packID: "pack-1", correctCount: 8, totalCount: 10, completedAt: t0)
        try store.recordQuizSession(packID: "pack-2", correctCount: 9, totalCount: 10, completedAt: t0)

        XCTAssertTrue(try store.shouldRequestReview(now: t0))

        store.markReviewRequested(at: t0)
        XCTAssertFalse(try store.shouldRequestReview(now: t0))

        let oneDayLater = t0.addingTimeInterval(24 * 60 * 60)
        XCTAssertFalse(try store.shouldRequestReview(now: oneDayLater))

        let justBeforeCooldownEnd = t0.addingTimeInterval(MasteryStore.reviewCooldownSeconds - 1)
        XCTAssertFalse(try store.shouldRequestReview(now: justBeforeCooldownEnd))

        let atCooldownEnd = t0.addingTimeInterval(MasteryStore.reviewCooldownSeconds)
        XCTAssertTrue(try store.shouldRequestReview(now: atCooldownEnd))
    }

    func testZeroAttemptsAndZeroTotalAccuracySafe() {
        let mastery = CharacterMastery(character: "ㄱ")
        XCTAssertEqual(mastery.accuracy, 0)
        XCTAssertFalse(mastery.isWeak)

        let session = QuizSessionRecord(packID: "basic", correctCount: 0, totalCount: 0)
        XCTAssertEqual(session.accuracy, 0)
    }
}
