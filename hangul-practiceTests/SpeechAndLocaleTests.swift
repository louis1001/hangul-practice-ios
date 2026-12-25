//
//  SpeechAndLocaleTests.swift
//  hangul-practiceTests
//

import AVFoundation
import XCTest
@testable import hangul_practice

final class SpeechAndLocaleTests: XCTestCase {
    func testLocaleMapperMapsSupportedLocales() {
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "ja")), "ja")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "ja-JP")), "ja")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "es")), "es")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "es-MX")), "es")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "es-ES")), "es")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "de-DE")), "de")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "fr-FR")), "fr")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "en-US")), "en")
        XCTAssertEqual(LocaleMapper.translationTarget(for: Locale(identifier: "ko-KR")), "en")
    }

    func testWordViewModelUsesLocaleTargetLanguage() {
        XCTAssertEqual(WordViewModel(locale: Locale(identifier: "ja-JP")).translationTargetLanguage, "ja")
        XCTAssertEqual(WordViewModel(locale: Locale(identifier: "es-MX")).translationTargetLanguage, "es")
        XCTAssertEqual(WordViewModel(locale: Locale(identifier: "de-DE")).translationTargetLanguage, "de")
        XCTAssertEqual(WordViewModel(locale: Locale(identifier: "fr-FR")).translationTargetLanguage, "fr")
        XCTAssertEqual(WordViewModel(locale: Locale(identifier: "en-US")).translationTargetLanguage, "en")
    }

    func testSpeechSpeedClampedRateWithinAVBounds() {
        let bounds = AVSpeechUtteranceMinimumSpeechRate...AVSpeechUtteranceMaximumSpeechRate
        let multipliers = [-1.0, 0.0, 0.2, 0.5, 1.0, 10.0]

        for multiplier in multipliers {
            let rate = SpeechPlayer.clampedRate(forMultiplier: multiplier)
            XCTAssertTrue(bounds.contains(rate), "Rate \(rate) for multiplier \(multiplier) out of bounds \(bounds)")
        }

        XCTAssertLessThan(
            SpeechPlayer.clampedRate(forMultiplier: 0.5),
            SpeechPlayer.clampedRate(forMultiplier: 1.0)
        )
    }

    func testSpeechSpeedEnumValues() {
        XCTAssertEqual(SpeechSpeed.slow.rawValue, 0.5)
        XCTAssertEqual(SpeechSpeed.normal.rawValue, 1.0)
        XCTAssertLessThan(SpeechSpeed.slow.utteranceRate, SpeechSpeed.normal.utteranceRate)
    }

    @MainActor
    func testSpeechPlayerIgnoresEmptyTextSafely() {
        SpeechPlayer.shared.speak("   \n ", speed: .slow)
        SpeechPlayer.shared.stop()
    }
}
