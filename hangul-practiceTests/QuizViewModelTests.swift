import Foundation
import SwiftData
import XCTest
@testable import hangul_practice

@MainActor
final class QuizViewModelTests: XCTestCase {
    private var container: ModelContainer!
    private var suiteName: String!
    private var defaults: UserDefaults!
    private var store: MasteryStore!
    private var viewModel: QuizViewModel!

    override func setUp() async throws {
        try await super.setUp()
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try ModelContainer(
            for: CharacterMastery.self,
            QuizSessionRecord.self,
            configurations: configuration
        )
        suiteName = "QuizViewModelTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        store = MasteryStore(modelContext: container.mainContext, userDefaults: defaults)
        viewModel = QuizViewModel(masteryStore: store)
    }

    override func tearDown() async throws {
        if let suiteName {
            defaults?.removePersistentDomain(forName: suiteName)
        }
        viewModel = nil
        store = nil
        defaults = nil
        suiteName = nil
        container = nil
        try await super.tearDown()
    }

    func testStartQuizBuildsUpToMaxQuestionsWithFourUniqueChoicesContainingAnswer() {
        let largePack = makePack(
            id: "consonants",
            items: [
                makeItem(id: "c1", hangul: "ㄱ", romanization: "g"),
                makeItem(id: "c2", hangul: "ㄴ", romanization: "n"),
                makeItem(id: "c3", hangul: "ㄷ", romanization: "d"),
                makeItem(id: "c4", hangul: "ㄹ", romanization: "r"),
                makeItem(id: "c5", hangul: "ㅁ", romanization: "m"),
                makeItem(id: "c6", hangul: "ㅂ", romanization: "b")
            ]
        )

        viewModel.startQuiz(pack: largePack, mode: .reading, maxQuestions: 4)

        XCTAssertEqual(viewModel.packID, "consonants")
        XCTAssertEqual(viewModel.mode, .reading)
        XCTAssertEqual(viewModel.totalQuestions, 4)
        XCTAssertEqual(viewModel.currentIndex, 0)
        XCTAssertFalse(viewModel.isCompleted)
        XCTAssertFalse(viewModel.isAnswered)
        XCTAssertEqual(viewModel.accuracy, 0)

        for question in viewModel.questions {
            XCTAssertEqual(question.choices.count, 4)
            XCTAssertEqual(Set(question.choices.map(\.id)).count, 4)
            XCTAssertEqual(Set(question.choices.map(\.hangul)).count, 4)
            XCTAssertTrue(question.choices.contains(question.item))
        }

        let smallPack = makePack(
            id: "pair",
            items: [
                makeItem(id: "p1", hangul: "ㅏ", romanization: "a"),
                makeItem(id: "p2", hangul: "ㅓ", romanization: "eo")
            ]
        )
        viewModel.startQuiz(pack: smallPack, mode: .listening, maxQuestions: 10)

        XCTAssertEqual(viewModel.totalQuestions, 2)
        for question in viewModel.questions {
            XCTAssertEqual(question.choices.count, 2)
            XCTAssertTrue(question.choices.contains(question.item))
        }
    }

    func testSubmitAnswerRecordsCorrectAndIncorrectAttemptsInMasteryStore() throws {
        let pack = makePack(
            id: "vowels",
            items: [
                makeItem(id: "v1", hangul: "ㅏ", romanization: "a"),
                makeItem(id: "v2", hangul: "ㅓ", romanization: "eo"),
                makeItem(id: "v3", hangul: "ㅗ", romanization: "o"),
                makeItem(id: "v4", hangul: "ㅜ", romanization: "u")
            ]
        )

        viewModel.startQuiz(pack: pack, maxQuestions: 2)

        let firstQuestion = try XCTUnwrap(viewModel.currentQuestion)
        viewModel.submitAnswer(firstQuestion.item)
        XCTAssertTrue(viewModel.isAnswered)
        XCTAssertEqual(viewModel.selectedChoiceID, firstQuestion.item.id)
        XCTAssertEqual(viewModel.correctCount, 1)

        viewModel.advance()
        XCTAssertEqual(viewModel.currentIndex, 1)
        XCTAssertFalse(viewModel.isAnswered)
        XCTAssertNil(viewModel.selectedChoiceID)

        let secondQuestion = try XCTUnwrap(viewModel.currentQuestion)
        let wrongChoice = try XCTUnwrap(secondQuestion.choices.first { $0.id != secondQuestion.item.id })
        viewModel.submitAnswer(wrongChoice)
        XCTAssertTrue(viewModel.isAnswered)
        XCTAssertEqual(viewModel.selectedChoiceID, wrongChoice.id)
        XCTAssertEqual(viewModel.correctCount, 1)

        let masteryByChar = Dictionary(
            uniqueKeysWithValues: try store.allMastery().map { ($0.character, $0) }
        )
        XCTAssertEqual(masteryByChar[firstQuestion.item.hangul]?.attemptCount, 1)
        XCTAssertEqual(masteryByChar[firstQuestion.item.hangul]?.correctCount, 1)
        XCTAssertEqual(masteryByChar[secondQuestion.item.hangul]?.attemptCount, 1)
        XCTAssertEqual(masteryByChar[secondQuestion.item.hangul]?.correctCount, 0)
    }

    func testAdvanceCompletesQuizAndPersistsSessionRecord() throws {
        let pack = makePack(
            id: "basic_vowels",
            items: [
                makeItem(id: "v1", hangul: "ㅏ", romanization: "a"),
                makeItem(id: "v2", hangul: "ㅓ", romanization: "eo"),
                makeItem(id: "v3", hangul: "ㅗ", romanization: "o"),
                makeItem(id: "v4", hangul: "ㅜ", romanization: "u")
            ]
        )

        viewModel.startQuiz(pack: pack, maxQuestions: 3)

        // Question 1: correct
        let q1 = try XCTUnwrap(viewModel.currentQuestion)
        viewModel.submitAnswer(q1.item)
        viewModel.advance()

        // Question 2: incorrect
        let q2 = try XCTUnwrap(viewModel.currentQuestion)
        let wrong2 = try XCTUnwrap(q2.choices.first { $0.id != q2.item.id })
        viewModel.submitAnswer(wrong2)
        viewModel.advance()

        // Question 3: correct -> completes quiz
        let q3 = try XCTUnwrap(viewModel.currentQuestion)
        viewModel.submitAnswer(q3.item)
        viewModel.advance()

        XCTAssertTrue(viewModel.isCompleted)
        XCTAssertNil(viewModel.currentQuestion)
        XCTAssertNil(viewModel.selectedChoiceID)
        XCTAssertEqual(viewModel.correctCount, 2)
        XCTAssertEqual(viewModel.totalQuestions, 3)
        XCTAssertEqual(viewModel.accuracy, 2.0 / 3.0, accuracy: 0.0001)

        // Extra advance after completion should be a no-op
        viewModel.advance()

        let sessions = try store.allQuizSessions()
        XCTAssertEqual(sessions.count, 1)
        XCTAssertEqual(sessions[0].packID, "basic_vowels")
        XCTAssertEqual(sessions[0].correctCount, 2)
        XCTAssertEqual(sessions[0].totalCount, 3)
    }

    func testTriggersReviewPromptAfterSecondQualifyingQuizAndAcknowledges() throws {
        let pack = makePack(
            id: "consonants",
            items: [
                makeItem(id: "c1", hangul: "ㄱ", romanization: "g"),
                makeItem(id: "c2", hangul: "ㄴ", romanization: "n"),
                makeItem(id: "c3", hangul: "ㄷ", romanization: "d"),
                makeItem(id: "c4", hangul: "ㄹ", romanization: "r")
            ]
        )

        // 1st qualifying quiz (4/4 = 100%)
        try completeQuiz(pack: pack, questionCount: 4, correctTarget: 4)
        XCTAssertFalse(viewModel.shouldPromptReview)

        // Non-qualifying quiz (1/4 = 25%)
        try completeQuiz(pack: pack, questionCount: 4, correctTarget: 1)
        XCTAssertFalse(viewModel.shouldPromptReview)

        // 2nd qualifying quiz (3/4 = 75% >= 70%)
        try completeQuiz(pack: pack, questionCount: 4, correctTarget: 3)
        XCTAssertTrue(viewModel.shouldPromptReview)

        viewModel.acknowledgeReviewPrompt()
        XCTAssertFalse(viewModel.shouldPromptReview)
        XCTAssertNotNil(defaults.object(forKey: MasteryStore.lastReviewPromptDateKey))
        XCTAssertFalse(try store.shouldRequestReview())

        // 3rd qualifying quiz during 90-day cooldown does not re-trigger
        try completeQuiz(pack: pack, questionCount: 4, correctTarget: 4)
        XCTAssertFalse(viewModel.shouldPromptReview)
    }

    func testWeakCharacterDrillBuildsQuizFromWeakMasteryItems() throws {
        let pack1 = makePack(
            id: "pack_1",
            items: [
                makeItem(id: "p1_g", hangul: "ㄱ", romanization: "g"),
                makeItem(id: "p1_n", hangul: "ㄴ", romanization: "n"),
                makeItem(id: "p1_d", hangul: "ㄷ", romanization: "d")
            ]
        )
        let pack2 = makePack(
            id: "pack_2",
            items: [
                makeItem(id: "p2_g_dup", hangul: "ㄱ", romanization: "g-dup"),
                makeItem(id: "p2_r", hangul: "ㄹ", romanization: "r"),
                makeItem(id: "p2_m", hangul: "ㅁ", romanization: "m")
            ]
        )

        // No weak characters yet -> leaves active state untouched
        viewModel.startQuiz(pack: pack1, mode: .reading, maxQuestions: 2)
        XCTAssertFalse(try viewModel.startWeakCharacterDrill(allPacks: [pack1, pack2], mode: .listening))
        XCTAssertEqual(viewModel.packID, "pack_1")
        XCTAssertEqual(viewModel.mode, .reading)
        XCTAssertEqual(viewModel.totalQuestions, 2)

        let t1 = Date(timeIntervalSince1970: 1_000)
        let t2 = Date(timeIntervalSince1970: 2_000)

        // "ㄴ": 0/2 = 0.00 (weakest)
        try store.recordAttempt(character: "ㄴ", isCorrect: false, at: t1)
        try store.recordAttempt(character: "ㄴ", isCorrect: false, at: t2)

        // "ㄱ": 1/2 = 0.50 (second weakest)
        try store.recordAttempt(character: "ㄱ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄱ", isCorrect: false, at: t2)

        // "ㄷ": 3/4 = 0.75 (not weak)
        try store.recordAttempt(character: "ㄷ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄷ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄷ", isCorrect: true, at: t1)
        try store.recordAttempt(character: "ㄷ", isCorrect: false, at: t2)

        let started = try viewModel.startWeakCharacterDrill(
            allPacks: [pack1, pack2],
            mode: .listening,
            maxQuestions: 10
        )

        XCTAssertTrue(started)
        XCTAssertEqual(viewModel.packID, "weak_characters")
        XCTAssertEqual(viewModel.mode, .listening)
        XCTAssertEqual(viewModel.questions.map(\.item.hangul), ["ㄴ", "ㄱ"])
        // First match across packs is preserved for duplicate hangul ("ㄱ" comes from pack_1)
        XCTAssertEqual(viewModel.questions[1].item.id, "p1_g")

        for question in viewModel.questions {
            XCTAssertEqual(question.choices.count, 4)
            XCTAssertEqual(Set(question.choices.map(\.hangul)).count, 4)
            XCTAssertTrue(question.choices.contains(question.item))
        }
    }

    func testDuplicateAnswerSubmissionIsIgnored() throws {
        let pack = makePack(
            id: "vowels",
            items: [
                makeItem(id: "v1", hangul: "ㅏ", romanization: "a"),
                makeItem(id: "v2", hangul: "ㅓ", romanization: "eo"),
                makeItem(id: "v3", hangul: "ㅗ", romanization: "o"),
                makeItem(id: "v4", hangul: "ㅜ", romanization: "u")
            ]
        )

        viewModel.startQuiz(pack: pack, maxQuestions: 2)

        // Advancing before answering should do nothing
        viewModel.advance()
        XCTAssertEqual(viewModel.currentIndex, 0)
        XCTAssertFalse(viewModel.isCompleted)

        let question = try XCTUnwrap(viewModel.currentQuestion)
        let wrongChoice = try XCTUnwrap(question.choices.first { $0.id != question.item.id })

        viewModel.submitAnswer(wrongChoice)
        viewModel.submitAnswer(question.item)

        XCTAssertEqual(viewModel.selectedChoiceID, wrongChoice.id)
        XCTAssertEqual(viewModel.correctCount, 0)

        let mastery = try store.allMastery()
        XCTAssertEqual(mastery.count, 1)
        XCTAssertEqual(mastery[0].attemptCount, 1)
        XCTAssertEqual(mastery[0].correctCount, 0)
    }

    // MARK: - Helpers

    private func completeQuiz(pack: StudyPack, questionCount: Int, correctTarget: Int) throws {
        viewModel.startQuiz(pack: pack, maxQuestions: questionCount)
        for index in 0..<questionCount {
            let question = try XCTUnwrap(viewModel.currentQuestion)
            if index < correctTarget {
                viewModel.submitAnswer(question.item)
            } else {
                let wrongChoice = try XCTUnwrap(question.choices.first { $0.id != question.item.id })
                viewModel.submitAnswer(wrongChoice)
            }
            viewModel.advance()
        }
    }

    private func makePack(id: String, items: [StudyItem]) -> StudyPack {
        let text = LocalizedText(en: id, ja: id, es: id, de: id, fr: id)
        return StudyPack(
            id: id,
            icon: "character.book.closed",
            isPro: false,
            title: text,
            subtitle: text,
            items: items
        )
    }

    private func makeItem(id: String, hangul: String, romanization: String) -> StudyItem {
        let text = LocalizedText(en: romanization, ja: romanization, es: romanization, de: romanization, fr: romanization)
        return StudyItem(
            id: id,
            hangul: hangul,
            romanization: romanization,
            katakana: romanization,
            meaning: text,
            note: nil
        )
    }
}
