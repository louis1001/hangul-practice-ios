import Foundation
import SwiftData

@MainActor
final class MasteryStore {
    static let lastReviewPromptDateKey = "hangul.review.lastPromptDate"
    static let reviewCooldownSeconds: TimeInterval = 90 * 24 * 60 * 60
    static let minimumQualifyingQuizzes = 2
    static let minimumQualifyingAccuracy = 0.70

    let modelContext: ModelContext
    private let userDefaults: UserDefaults

    init(modelContext: ModelContext, userDefaults: UserDefaults = .standard) {
        self.modelContext = modelContext
        self.userDefaults = userDefaults
    }

    func recordAttempt(character: String, isCorrect: Bool, at date: Date = Date()) throws {
        var descriptor = FetchDescriptor<CharacterMastery>(
            predicate: #Predicate { $0.character == character }
        )
        descriptor.fetchLimit = 1

        if let existing = try modelContext.fetch(descriptor).first {
            existing.attemptCount += 1
            if isCorrect {
                existing.correctCount += 1
            }
            existing.lastPracticedAt = date
        } else {
            let entry = CharacterMastery(
                character: character,
                attemptCount: 1,
                correctCount: isCorrect ? 1 : 0,
                lastPracticedAt: date
            )
            modelContext.insert(entry)
        }

        try modelContext.save()
    }

    func allMastery() throws -> [CharacterMastery] {
        let descriptor = FetchDescriptor<CharacterMastery>(
            sortBy: [SortDescriptor(\.character)]
        )
        return try modelContext.fetch(descriptor)
    }

    func weakCharacters(limit: Int? = nil) throws -> [CharacterMastery] {
        let sorted = try allMastery()
            .filter(\.isWeak)
            .sorted { lhs, rhs in
                if lhs.accuracy != rhs.accuracy {
                    return lhs.accuracy < rhs.accuracy
                }
                return lhs.lastPracticedAt < rhs.lastPracticedAt
            }

        if let limit {
            return Array(sorted.prefix(max(0, limit)))
        }
        return sorted
    }

    @discardableResult
    func recordQuizSession(
        packID: String,
        correctCount: Int,
        totalCount: Int,
        completedAt: Date = Date()
    ) throws -> QuizSessionRecord {
        let record = QuizSessionRecord(
            packID: packID,
            correctCount: correctCount,
            totalCount: totalCount,
            completedAt: completedAt
        )
        modelContext.insert(record)
        try modelContext.save()
        return record
    }

    func allQuizSessions() throws -> [QuizSessionRecord] {
        let descriptor = FetchDescriptor<QuizSessionRecord>(
            sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    func shouldRequestReview(now: Date = Date()) throws -> Bool {
        if let lastPromptDate = userDefaults.object(forKey: Self.lastReviewPromptDateKey) as? Date,
           now.timeIntervalSince(lastPromptDate) < Self.reviewCooldownSeconds {
            return false
        }

        let sessions = try allQuizSessions()
        let qualifyingCount = sessions.filter {
            $0.totalCount > 0 && $0.accuracy >= Self.minimumQualifyingAccuracy
        }.count

        return qualifyingCount >= Self.minimumQualifyingQuizzes
    }

    func markReviewRequested(at date: Date = Date()) {
        userDefaults.set(date, forKey: Self.lastReviewPromptDateKey)
    }
}
