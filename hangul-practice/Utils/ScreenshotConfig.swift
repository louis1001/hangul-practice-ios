import Foundation

enum ScreenshotScreen: String, Sendable {
    case read
    case packs
    case quiz
    case trace
    case paywall
}

struct ScreenshotConfig: Equatable, Sendable {
    let isEnabled: Bool
    let unlockPro: Bool
    let initialScreen: ScreenshotScreen

    static let sampleWord = "한국어"
    static let sampleDecomposition = ["ㅎ", "ㅏ", "ㄴ", "ㄱ", "ㅜ", "ㅓ"]

    static let disabled = ScreenshotConfig(
        isEnabled: false,
        unlockPro: false,
        initialScreen: .read
    )

    static var current: ScreenshotConfig {
        parse(arguments: ProcessInfo.processInfo.arguments)
    }

    static func parse(arguments: [String]) -> ScreenshotConfig {
        guard arguments.contains("-screenshotMode") else {
            return .disabled
        }
        let unlockPro = arguments.contains("-screenshotPro")
        var screen: ScreenshotScreen = .read
        if let flagIndex = arguments.firstIndex(of: "-screenshotScreen"),
           arguments.indices.contains(flagIndex + 1),
           let parsed = ScreenshotScreen(rawValue: arguments[flagIndex + 1].lowercased()) {
            screen = parsed
        }
        return ScreenshotConfig(
            isEnabled: true,
            unlockPro: unlockPro,
            initialScreen: screen
        )
    }

    static func sampleTranslation(for locale: Locale = .current) -> String {
        switch locale.language.languageCode?.identifier ?? "" {
        case "ja":
            return "韓国語"
        case "es":
            return "idioma coreano"
        case "de":
            return "Koreanische Sprache"
        case "fr":
            return "langue coréenne"
        default:
            return "Korean language"
        }
    }
}
