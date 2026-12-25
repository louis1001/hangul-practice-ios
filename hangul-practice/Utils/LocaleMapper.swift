//
//  LocaleMapper.swift
//  hangul-practice
//

import Foundation

enum LocaleMapper {
    static func translationTarget(for locale: Locale = .current) -> String {
        switch locale.language.languageCode?.identifier ?? "" {
        case "ja":
            return "ja"
        case "es":
            return "es"
        case "de":
            return "de"
        case "fr":
            return "fr"
        default:
            return "en"
        }
    }
}
