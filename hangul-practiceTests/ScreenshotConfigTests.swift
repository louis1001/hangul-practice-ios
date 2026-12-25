import Foundation
import XCTest
@testable import hangul_practice

final class ScreenshotConfigTests: XCTestCase {
    func testNormalLaunchDisablesScreenshotMode() {
        let config = ScreenshotConfig.parse(arguments: ["app"])
        XCTAssertEqual(config, .disabled)
    }

    func testScreenshotModeParsesFlagsAndInitialScreen() {
        let config = ScreenshotConfig.parse(
            arguments: ["app", "-screenshotMode", "-screenshotPro", "-screenshotScreen", "paywall"]
        )
        XCTAssertTrue(config.isEnabled)
        XCTAssertTrue(config.unlockPro)
        XCTAssertEqual(config.initialScreen, .paywall)
    }

    func testFlagsIgnoredWithoutScreenshotMode() {
        let config = ScreenshotConfig.parse(
            arguments: ["app", "-screenshotPro", "-screenshotScreen", "quiz"]
        )
        XCTAssertEqual(config, .disabled)
    }

    func testSampleTranslationLocalizedAcrossAllFiveLanguages() {
        let english = ScreenshotConfig.sampleTranslation(for: Locale(identifier: "en-US"))
        XCTAssertFalse(english.isEmpty)

        for identifier in ["ja", "es-MX", "de-DE", "fr-FR"] {
            let localized = ScreenshotConfig.sampleTranslation(for: Locale(identifier: identifier))
            XCTAssertFalse(localized.isEmpty)
            XCTAssertNotEqual(localized, english)
        }
    }
}
