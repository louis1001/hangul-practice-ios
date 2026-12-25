import Foundation
import XCTest
@testable import hangul_practice

final class PackCatalogTests: XCTestCase {
    func testLoadsEightPacksWithExpectedFreeAndProSplit() throws {
        let packs = try PackCatalog.loadPacks()
        let freePacks = PackCatalog.freePacks(from: packs)
        let proPacks = PackCatalog.proPacks(from: packs)
        let totalItems = packs.reduce(0) { $0 + $1.items.count }

        XCTAssertEqual(packs.count, 8)
        XCTAssertEqual(freePacks.map(\.id), ["core_consonants", "core_vowels"])
        XCTAssertEqual(proPacks.count, 6)
        XCTAssertEqual(totalItems, 85)
    }

    func testCoreConsonantsAndVowelsCounts() throws {
        let packs = try PackCatalog.loadPacks()

        let consonants = try XCTUnwrap(PackCatalog.pack(id: "core_consonants", in: packs))
        let vowels = try XCTUnwrap(PackCatalog.pack(id: "core_vowels", in: packs))
        let compoundVowels = try XCTUnwrap(PackCatalog.pack(id: "compound_vowels", in: packs))

        XCTAssertEqual(consonants.items.count, 14)
        XCTAssertEqual(vowels.items.count, 10)
        XCTAssertEqual(compoundVowels.items.count, 11)
    }

    func testEveryPackAndItemHasCompleteFiveLanguageStringsAndKatakana() throws {
        let packs = try PackCatalog.loadPacks()
        let packIDs = packs.map(\.id)
        XCTAssertEqual(Set(packIDs).count, packs.count, "Pack IDs must be unique")

        for pack in packs {
            XCTAssertFalse(pack.icon.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            for titleValue in pack.title.allValues {
                XCTAssertFalse(titleValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty title in \(pack.id)")
            }
            for subtitleValue in pack.subtitle.allValues {
                XCTAssertFalse(subtitleValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty subtitle in \(pack.id)")
            }

            let itemIDs = pack.items.map(\.id)
            XCTAssertEqual(Set(itemIDs).count, pack.items.count, "Item IDs must be unique in \(pack.id)")

            for item in pack.items {
                XCTAssertFalse(item.hangul.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty hangul in \(item.id)")
                XCTAssertFalse(item.romanization.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty romanization in \(item.id)")
                XCTAssertFalse(item.katakana.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty katakana in \(item.id)")

                for meaningValue in item.meaning.allValues {
                    XCTAssertFalse(meaningValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty meaning in \(item.id)")
                }

                if let note = item.note {
                    for noteValue in note.allValues {
                        XCTAssertFalse(noteValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty note in \(item.id)")
                    }
                }
            }
        }
    }

    func testBatchimPackIncludesRuleNotesForEveryItem() throws {
        let packs = try PackCatalog.loadPacks()
        let batchimPack = try XCTUnwrap(PackCatalog.pack(id: "batchim_rules", in: packs))

        XCTAssertEqual(batchimPack.items.count, 10)
        for item in batchimPack.items {
            let note = try XCTUnwrap(item.note, "Missing note on batchim item \(item.id)")
            for noteValue in note.allValues {
                XCTAssertFalse(noteValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty batchim note in \(item.id)")
            }
        }
    }

    func testPronunciationHintAndLocalizedTextResolution() {
        let sampleText = LocalizedText(
            en: "English",
            ja: "Japanese",
            es: "Spanish",
            de: "German",
            fr: "French"
        )
        let sampleItem = StudyItem(
            id: "sample",
            hangul: "사랑",
            romanization: "sarang",
            katakana: "サラン",
            meaning: sampleText,
            note: nil
        )

        XCTAssertEqual(sampleItem.pronunciationHint(for: Locale(identifier: "ja")), "サラン")
        XCTAssertEqual(sampleItem.pronunciationHint(for: Locale(identifier: "ja-JP")), "サラン")
        XCTAssertEqual(sampleItem.pronunciationHint(for: Locale(identifier: "en")), "sarang")
        XCTAssertEqual(sampleItem.pronunciationHint(for: Locale(identifier: "es")), "sarang")
        XCTAssertEqual(sampleItem.pronunciationHint(for: Locale(identifier: "de")), "sarang")
        XCTAssertEqual(sampleItem.pronunciationHint(for: Locale(identifier: "fr")), "sarang")

        XCTAssertEqual(sampleText.value(for: Locale(identifier: "ja")), "Japanese")
        XCTAssertEqual(sampleText.value(for: Locale(identifier: "es-MX")), "Spanish")
        XCTAssertEqual(sampleText.value(for: Locale(identifier: "es-ES")), "Spanish")
        XCTAssertEqual(sampleText.value(for: Locale(identifier: "de-DE")), "German")
        XCTAssertEqual(sampleText.value(for: Locale(identifier: "fr-FR")), "French")
        XCTAssertEqual(sampleText.value(for: Locale(identifier: "ko-KR")), "English")
    }

    func testUnlockGatingAndZeroEmDashesInJSON() throws {
        let packs = try PackCatalog.loadPacks()
        let freePack = try XCTUnwrap(PackCatalog.pack(id: "core_consonants", in: packs))
        let proPack = try XCTUnwrap(PackCatalog.pack(id: "batchim_rules", in: packs))

        XCTAssertTrue(PackCatalog.isUnlocked(freePack, hasProAccess: false))
        XCTAssertTrue(PackCatalog.isUnlocked(freePack, hasProAccess: true))
        XCTAssertFalse(PackCatalog.isUnlocked(proPack, hasProAccess: false))
        XCTAssertTrue(PackCatalog.isUnlocked(proPack, hasProAccess: true))

        let url = try XCTUnwrap(Bundle.main.url(forResource: "Packs", withExtension: "json"))
        let rawJSON = try String(contentsOf: url, encoding: .utf8)
        XCTAssertFalse(rawJSON.contains("\u{2014}"), "Packs.json must not contain em-dashes")
    }
}
