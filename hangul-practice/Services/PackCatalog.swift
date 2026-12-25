import Foundation

enum PackCatalogError: Error {
    case missingResource
}

enum PackCatalog {
    static func loadPacks(from bundle: Bundle = .main) throws -> [StudyPack] {
        guard let url = bundle.url(forResource: "Packs", withExtension: "json") else {
            throw PackCatalogError.missingResource
        }

        let data = try Data(contentsOf: url)
        let bundleData = try JSONDecoder().decode(PackBundle.self, from: data)
        return bundleData.packs
    }

    static func isUnlocked(_ pack: StudyPack, hasProAccess: Bool) -> Bool {
        !pack.isPro || hasProAccess
    }

    static func freePacks(from packs: [StudyPack]) -> [StudyPack] {
        packs.filter { !$0.isPro }
    }

    static func proPacks(from packs: [StudyPack]) -> [StudyPack] {
        packs.filter { $0.isPro }
    }

    static func pack(id: String, in packs: [StudyPack]) -> StudyPack? {
        packs.first { $0.id == id }
    }
}
