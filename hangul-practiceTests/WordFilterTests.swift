import XCTest
@testable import hangul_practice

final class WordFilterTests: XCTestCase {
    func testFiltersHeaderEmptyUnderscoreAndNonHangul() {
        let input = "65460\n한글\n\nhello\n가_나\n123\n사과\r\n"
        XCTAssertEqual(WordFilter.filterWords(from: input), ["한글", "사과"])
    }

    func testRejectsProfanityAndExplicitTerms() {
        let blocked = ["씨발", "병신아", "섹스", "마약", "자살", "포르노"]
        for word in blocked {
            XCTAssertFalse(WordFilter.isAllowed(word), "Expected '\(word)' to be rejected")
        }

        let safe = ["안녕하세요", "한국어", "김치", "사과"]
        for word in safe {
            XCTAssertTrue(WordFilter.isAllowed(word), "Expected '\(word)' to be allowed")
        }
    }

    func testDeduplicatesWhilePreservingOrder() {
        let input = "사과\n바나나\n사과\n김치\n바나나"
        XCTAssertEqual(WordFilter.filterWords(from: input), ["사과", "바나나", "김치"])
    }

    func testKodictDatasetProducesCleanNonEmptyWordList() throws {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "kodict_entry", withExtension: "txt"),
            "kodict_entry.txt must be present in main bundle"
        )
        let contents = try String(contentsOf: url, encoding: .utf8)
        let filtered = WordFilter.filterWords(from: contents)

        XCTAssertGreaterThan(filtered.count, 50_000)
        XCTAssertTrue(filtered.allSatisfy(WordFilter.isPureHangul))
        XCTAssertFalse(
            filtered.contains { word in
                WordFilter.blockedSubstrings.contains { word.contains($0) }
            }
        )
    }
}
