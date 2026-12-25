import Foundation

enum WordFilter {
    static let blockedSubstrings: [String] = [
        "씨발", "시발", "병신", "개새끼", "새끼", "미친놈", "미친년", "지랄", "존나", "좆",
        "보지", "자지", "창녀", "매춘", "강간", "성교", "자위", "야동", "포르노", "섹스",
        "음란", "변태", "살인", "자살", "마약", "필로폰", "코카인", "헤로인", "대마초",
        "쌍년", "쌍놈", "꺼져", "닥쳐", "썅", "호로", "후레", "느금마", "엿먹", "걸레"
    ]

    static func isPureHangul(_ word: String) -> Bool {
        guard !word.isEmpty else { return false }
        return word.unicodeScalars.allSatisfy { (0xAC00...0xD7A3).contains($0.value) }
    }

    static func isAllowed(_ word: String) -> Bool {
        let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !trimmed.contains("_"),
              isPureHangul(trimmed),
              !blockedSubstrings.contains(where: { trimmed.contains($0) }) else {
            return false
        }
        return true
    }

    static func filterWords(from rawContents: String) -> [String] {
        var seen = Set<String>()
        var result: [String] = []
        for line in rawContents.components(separatedBy: .newlines) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard isAllowed(trimmed), seen.insert(trimmed).inserted else {
                continue
            }
            result.append(trimmed)
        }
        return result
    }
}
