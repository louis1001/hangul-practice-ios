import Foundation
import Observation

enum QuizMode: String, CaseIterable, Identifiable, Sendable {
    case listening
    case reading

    var id: String { rawValue }
}

struct QuizQuestion: Identifiable, Hashable, Sendable {
    let id: UUID
    let item: StudyItem
    let choices: [StudyItem]

    init(id: UUID = UUID(), item: StudyItem, choices: [StudyItem]) {
        self.id = id
        self.item = item
        self.choices = choices
    }
}

@MainActor
@Observable
final class QuizViewModel {
    private(set) var packID: String = ""
    private(set) var mode: QuizMode = .listening
    private(set) var questions: [QuizQuestion] = []
    private(set) var currentIndex: Int = 0
    private(set) var selectedChoiceID: String? = nil
    private(set) var correctCount: Int = 0
    private(set) var isCompleted: Bool = false
    private(set) var shouldPromptReview: Bool = false

    private let masteryStore: MasteryStore?

    var currentQuestion: QuizQuestion? {
        guard !isCompleted, questions.indices.contains(currentIndex) else {
            return nil
        }
        return questions[currentIndex]
    }

    var totalQuestions: Int {
        questions.count
    }

    var accuracy: Double {
        guard totalQuestions > 0 else { return 0 }
        return Double(correctCount) / Double(totalQuestions)
    }

    var isAnswered: Bool {
        selectedChoiceID != nil
    }

    init(masteryStore: MasteryStore? = nil) {
        self.masteryStore = masteryStore
    }

    func startQuiz(pack: StudyPack, mode: QuizMode = .listening, maxQuestions: Int = 10) {
        reset()
        packID = pack.id
        self.mode = mode
        questions = Self.buildQuestions(
            targets: pack.items.shuffled(),
            pool: pack.items,
            maxQuestions: maxQuestions
        )
    }

    @discardableResult
    func startWeakCharacterDrill(
        allPacks: [StudyPack],
        mode: QuizMode = .listening,
        maxQuestions: Int = 10
    ) throws -> Bool {
        let weakMasteries = try masteryStore?.weakCharacters() ?? []
        guard !weakMasteries.isEmpty else {
            return false
        }

        var itemsByHangul: [String: StudyItem] = [:]
        var deduplicatedPool: [StudyItem] = []
        for pack in allPacks {
            for item in pack.items where itemsByHangul[item.hangul] == nil {
                itemsByHangul[item.hangul] = item
                deduplicatedPool.append(item)
            }
        }

        let targets = weakMasteries.compactMap { itemsByHangul[$0.character] }
        guard !targets.isEmpty else {
            return false
        }

        reset()
        packID = "weak_characters"
        self.mode = mode
        questions = Self.buildQuestions(
            targets: targets,
            pool: deduplicatedPool,
            maxQuestions: maxQuestions
        )
        return true
    }

    func submitAnswer(_ choice: StudyItem) {
        guard !isAnswered, let question = currentQuestion else {
            return
        }

        selectedChoiceID = choice.id
        let isCorrect = choice.id == question.item.id
        if isCorrect {
            correctCount += 1
        }

        try? masteryStore?.recordAttempt(character: question.item.hangul, isCorrect: isCorrect)
    }

    func advance() {
        guard isAnswered, !isCompleted else {
            return
        }

        if currentIndex + 1 < questions.count {
            currentIndex += 1
            selectedChoiceID = nil
        } else {
            isCompleted = true
            selectedChoiceID = nil
            _ = try? masteryStore?.recordQuizSession(
                packID: packID,
                correctCount: correctCount,
                totalCount: totalQuestions
            )
            if (try? masteryStore?.shouldRequestReview()) == true {
                shouldPromptReview = true
            }
        }
    }

    func acknowledgeReviewPrompt() {
        shouldPromptReview = false
        masteryStore?.markReviewRequested()
    }

    func reset() {
        packID = ""
        questions = []
        currentIndex = 0
        selectedChoiceID = nil
        correctCount = 0
        isCompleted = false
        shouldPromptReview = false
    }

    private static func buildQuestions(
        targets: [StudyItem],
        pool: [StudyItem],
        maxQuestions: Int
    ) -> [QuizQuestion] {
        let cappedTargets = Array(targets.prefix(max(0, maxQuestions)))
        return cappedTargets.map { target in
            var seenHangul: Set<String> = [target.hangul]
            var uniqueDistractors: [StudyItem] = []
            for candidate in pool where candidate.id != target.id && candidate.hangul != target.hangul {
                if seenHangul.insert(candidate.hangul).inserted {
                    uniqueDistractors.append(candidate)
                }
            }

            let distractors = Array(uniqueDistractors.shuffled().prefix(3))
            let choices = (distractors + [target]).shuffled()
            return QuizQuestion(item: target, choices: choices)
        }
    }
}
