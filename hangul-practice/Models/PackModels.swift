import Foundation

struct LocalizedText: Codable, Hashable, Sendable {
    let en: String
    let ja: String
    let es: String
    let de: String
    let fr: String

    func value(for locale: Locale = .current) -> String {
        switch locale.language.languageCode?.identifier ?? "" {
        case "ja":
            return ja
        case "es":
            return es
        case "de":
            return de
        case "fr":
            return fr
        default:
            return en
        }
    }

    var allValues: [String] {
        [en, ja, es, de, fr]
    }
}

struct StudyItem: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let hangul: String
    let romanization: String
    let katakana: String
    let meaning: LocalizedText
    let note: LocalizedText?

    func pronunciationHint(for locale: Locale = .current) -> String {
        if locale.language.languageCode?.identifier == "ja" {
            return katakana
        }
        return romanization
    }
}

struct StudyPack: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let icon: String
    let isPro: Bool
    let title: LocalizedText
    let subtitle: LocalizedText
    let items: [StudyItem]
}

struct PackBundle: Codable, Sendable {
    let version: Int
    let packs: [StudyPack]
}
