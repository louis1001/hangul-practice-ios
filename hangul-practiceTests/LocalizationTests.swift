import Foundation
import XCTest
@testable import hangul_practice

final class LocalizationTests: XCTestCase {
    private let targetLocales = ["en", "ja", "es", "es-MX", "de", "fr"]

    func testBundleSupportsAllSixTargetLocalizations() {
        let localizations = Set(Bundle.main.localizations)
        for localeID in targetLocales {
            XCTAssertTrue(
                localizations.contains(localeID),
                "Bundle.main.localizations missing \(localeID): \(localizations)"
            )
        }
    }

    func testKeyStringsResolveInAllSixCompiledBundles() throws {
        let requiredKeys = [
            "Read",
            "Packs",
            "Quiz",
            "Trace",
            "Upgrade to Pro",
            "Restore Purchases",
            "Thank You, Founding Learner!",
            "Active Recall Audio Quiz",
            "Tracing Canvas & Slow Audio",
            "Mastery Heat Map"
        ]
        let mustDifferFromEnglish = [
            "Upgrade to Pro",
            "Restore Purchases",
            "Thank You, Founding Learner!"
        ]

        var englishValues: [String: String] = [:]
        let enBundle = try lprojBundle(for: "en")
        for key in requiredKeys {
            let value = enBundle.localizedString(forKey: key, value: "__MISSING__", table: "Localizable")
            XCTAssertNotEqual(value, "__MISSING__", "Missing English key: \(key)")
            XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            englishValues[key] = value
        }

        for localeID in targetLocales where localeID != "en" {
            let bundle = try lprojBundle(for: localeID)
            for key in requiredKeys {
                let value = bundle.localizedString(forKey: key, value: "__MISSING__", table: "Localizable")
                XCTAssertNotEqual(value, "__MISSING__", "Missing \(localeID) key: \(key)")
                XCTAssertFalse(
                    value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    "Empty \(localeID) value for key: \(key)"
                )
            }
            for key in mustDifferFromEnglish {
                let value = bundle.localizedString(forKey: key, value: "__MISSING__", table: "Localizable")
                XCTAssertNotEqual(
                    value,
                    englishValues[key],
                    "Expected \(localeID) translation for '\(key)' to differ from English"
                )
            }
        }
    }

    func testCompiledLocalizationsContainZeroEmDashes() throws {
        for localeID in targetLocales {
            let bundle = try lprojBundle(for: localeID)
            let stringsPath = try XCTUnwrap(
                bundle.path(forResource: "Localizable", ofType: "strings"),
                "Missing compiled Localizable.strings for \(localeID)"
            )
            let dict = try XCTUnwrap(
                NSDictionary(contentsOfFile: stringsPath) as? [String: String],
                "Failed to load Localizable.strings dictionary for \(localeID)"
            )
            XCTAssertFalse(dict.isEmpty, "Localizable.strings is empty for \(localeID)")
            for (key, value) in dict {
                XCTAssertFalse(
                    key.contains("\u{2014}"),
                    "Key '\(key)' contains em-dash in \(localeID)"
                )
                XCTAssertFalse(
                    value.contains("\u{2014}"),
                    "Translation for '\(key)' in \(localeID) contains em-dash: \(value)"
                )
            }
        }
    }

    private func lprojBundle(for localeID: String) throws -> Bundle {
        let path = try XCTUnwrap(
            Bundle.main.path(forResource: localeID, ofType: "lproj"),
            "Missing .lproj bundle for \(localeID)"
        )
        return try XCTUnwrap(
            Bundle(path: path),
            "Failed to open Bundle at \(path)"
        )
    }
}
