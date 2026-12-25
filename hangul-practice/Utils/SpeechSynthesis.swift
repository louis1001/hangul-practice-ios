//
//  SpeechSynthesis.swift
//  hangul-practice
//
//  Created by Luis Gonzalez on 23/11/22.
//

import AVFoundation

enum SpeechSpeed: Double, CaseIterable, Sendable {
    case slow = 0.5
    case normal = 1.0

    var utteranceRate: Float {
        SpeechPlayer.clampedRate(forMultiplier: rawValue)
    }
}

@MainActor
final class SpeechPlayer {
    static let shared = SpeechPlayer()

    private let synthesizer = AVSpeechSynthesizer()

    private init() {}

    nonisolated static func clampedRate(forMultiplier multiplier: Double) -> Float {
        let rawRate = Float(multiplier) * AVSpeechUtteranceDefaultSpeechRate
        return min(
            max(rawRate, AVSpeechUtteranceMinimumSpeechRate),
            AVSpeechUtteranceMaximumSpeechRate
        )
    }

    nonisolated static func isKoreanVoiceAvailable() -> Bool {
        AVSpeechSynthesisVoice(language: "ko-KR") != nil
    }

    func speak(_ text: String, speed: SpeechSpeed = .normal) {
        speak(text, speedMultiplier: speed.rawValue)
    }

    func speak(_ text: String, speedMultiplier: Double) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }

        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setCategory(.playback, mode: .spokenAudio, options: .mixWithOthers)
        } catch {
            print("Failed to set audio session category")
        }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = AVSpeechSynthesisVoice(language: "ko-KR")
        utterance.rate = Self.clampedRate(forMultiplier: speedMultiplier)

        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
}

func playAsAudio(word: String, speed: Double = 1.0) {
    Task { @MainActor in
        SpeechPlayer.shared.speak(word, speedMultiplier: speed)
    }
}
