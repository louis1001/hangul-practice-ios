import XCTest
@testable import hangul_practice

final class JamoSmokeTests: XCTestCase {
    func testDecomposeHangulWordRemovesDuplicates() async {
        let result = await Jamo.shared.decompose("한글")
        XCTAssertEqual(result, ["ㅎ", "ㅏ", "ㄴ", "ㄱ", "ㅡ", "ㄹ"])
    }

    func testDecomposeRepeatedSyllablesDeduplicates() async {
        let result = await Jamo.shared.decompose("가가")
        XCTAssertEqual(result, ["ㄱ", "ㅏ"])
    }

    func testBundleContainsKodictDataset() {
        let url = Bundle.main.url(forResource: "kodict_entry", withExtension: "txt")
        XCTAssertNotNil(url)
    }
}
