import Foundation
import SwiftData

@Model
final class CharacterMastery {
    @Attribute(.unique) var character: String
    var attemptCount: Int
    var correctCount: Int
    var lastPracticedAt: Date

    var accuracy: Double {
        guard attemptCount > 0 else { return 0 }
        return Double(correctCount) / Double(attemptCount)
    }

    var isWeak: Bool {
        attemptCount >= 2 && accuracy < 0.75
    }

    init(
        character: String,
        attemptCount: Int = 0,
        correctCount: Int = 0,
        lastPracticedAt: Date = Date()
    ) {
        self.character = character
        self.attemptCount = attemptCount
        self.correctCount = correctCount
        self.lastPracticedAt = lastPracticedAt
    }
}

@Model
final class QuizSessionRecord {
    var id: UUID
    var packID: String
    var correctCount: Int
    var totalCount: Int
    var completedAt: Date

    var accuracy: Double {
        guard totalCount > 0 else { return 0 }
        return Double(correctCount) / Double(totalCount)
    }

    init(
        id: UUID = UUID(),
        packID: String,
        correctCount: Int,
        totalCount: Int,
        completedAt: Date = Date()
    ) {
        self.id = id
        self.packID = packID
        self.correctCount = correctCount
        self.totalCount = totalCount
        self.completedAt = completedAt
    }
}
