//
//  WordViewModel.swift
//  hangul-practice
//
//  Created by Luis Gonzalez on 18/11/22.
//

import SwiftUI
import SwiftyTranslate

class WordViewModel: ObservableObject {
    @Published private(set) var words: [String]! = nil
    
    @Published private(set) var randomWord = ""
    
    @Published private(set) var decomposition: [String] = []
    
    private let locale: Locale

    init(locale: Locale = .current) {
        self.locale = locale
    }

    var translationTargetLanguage: String {
        LocaleMapper.translationTarget(for: locale)
    }

    @Published var translation: String = ""

    func applySampleWord(_ word: String, decomposition: [String], translation: String) {
        self.randomWord = word
        self.decomposition = decomposition
        self.translation = translation
    }

    func fetchWords() throws {
        guard let path = Bundle.main.url(forResource: "kodict_entry", withExtension: "txt") else {
            return
        }
        
        let contents = try String(contentsOf: path)

        self.words = WordFilter.filterWords(from: contents)
        self.pickRandom()
    }
    
    func getTranslation(for word: String) async {
        do {
            
            let result = try await SwiftyTranslate.translate(text: word, from: "ko", to: translationTargetLanguage)
            
            guard word == randomWord else {
                return
            }

            await MainActor.run {
                translation = result.translated
            }
        } catch let e {
            print("TranslationError: ", e.localizedDescription)
        }
    }
    
    func pickRandom() {
        DispatchQueue.main.async {
            self.translation = ""
            self.decomposition = []
        }
        guard let words, !words.isEmpty else {
            randomWord = ""
            return
        }
        let random = Int.random(in: 0..<words.count)

        let pickedWord = words[random]
        
        Task {
            let decomposed = await Jamo.shared.decompose(pickedWord) ?? []
            
            await MainActor.run {
                self.decomposition = decomposed
                self.randomWord = pickedWord
            }
            
            await getTranslation(for: pickedWord)
        }
    }
}
