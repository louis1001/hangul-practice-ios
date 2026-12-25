import Foundation
import XCTest

final class StoreKitConfigTests: XCTestCase {
    private struct StoreKitDocument: Decodable {
        let products: [ProductEntry]
        let settings: SettingsEntry
        let subscriptionGroups: [SubscriptionGroupEntry]
    }

    private struct SettingsEntry: Decodable {
        let applicationInternalID: String
        let developerTeamID: String

        enum CodingKeys: String, CodingKey {
            case applicationInternalID = "_applicationInternalID"
            case developerTeamID = "_developerTeamID"
        }
    }

    private struct ProductEntry: Decodable {
        let displayPrice: String
        let familyShareable: Bool
        let internalID: String
        let productID: String
        let referenceName: String
        let type: String
    }

    private struct SubscriptionGroupEntry: Decodable {
        let id: String
        let name: String
        let subscriptions: [SubscriptionEntry]
    }

    private struct SubscriptionEntry: Decodable {
        let displayPrice: String
        let familyShareable: Bool
        let groupNumber: Int
        let internalID: String
        let introductoryOffer: IntroductoryOfferEntry?
        let productID: String
        let recurringSubscriptionPeriod: String
        let referenceName: String
        let subscriptionGroupID: String
        let type: String
    }

    private struct IntroductoryOfferEntry: Decodable {
        let internalID: String
        let numberOfPeriods: Int
        let paymentMode: String
        let subscriptionPeriod: String
    }

    private func loadConfig() throws -> StoreKitDocument {
        let bundle = Bundle(for: StoreKitConfigTests.self)
        let url = try XCTUnwrap(
            bundle.url(forResource: "HangulPracticeInApp", withExtension: "storekit"),
            "HangulPracticeInApp.storekit must be bundled in hangul-practiceTests"
        )
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(StoreKitDocument.self, from: data)
    }

    func testAllFourProductsExistInStoreKitConfig() throws {
        let config = try loadConfig()

        XCTAssertEqual(config.settings.applicationInternalID, "6444682940")
        XCTAssertEqual(config.settings.developerTeamID, "UZ92ZC5M3A")

        let productIDs = Set(config.products.map(\.productID))
        let subscriptionIDs = Set(config.subscriptionGroups.flatMap(\.subscriptions).map(\.productID))
        let allIDs = productIDs.union(subscriptionIDs)

        XCTAssertEqual(
            allIDs,
            ["hangul_tipjar", "hangul_pro_lifetime", "hangul_pro_monthly", "hangul_pro_annual"]
        )
        XCTAssertEqual(config.products.count + config.subscriptionGroups.flatMap(\.subscriptions).count, 4)
    }

    func testMonthlySubscriptionMetadata() throws {
        let config = try loadConfig()
        let group = try XCTUnwrap(config.subscriptionGroups.first { $0.id == "22754122" })
        let monthly = try XCTUnwrap(group.subscriptions.first { $0.productID == "hangul_pro_monthly" })

        XCTAssertEqual(monthly.subscriptionGroupID, "22754122")
        XCTAssertEqual(monthly.type, "RecurringSubscription")
        XCTAssertEqual(monthly.displayPrice, "2.99")
        XCTAssertEqual(monthly.recurringSubscriptionPeriod, "P1M")
        XCTAssertNil(monthly.introductoryOffer)
    }

    func testAnnualSubscriptionHasThreeDayFreeTrial() throws {
        let config = try loadConfig()
        let group = try XCTUnwrap(config.subscriptionGroups.first { $0.id == "22754122" })
        let annual = try XCTUnwrap(group.subscriptions.first { $0.productID == "hangul_pro_annual" })
        let introOffer = try XCTUnwrap(annual.introductoryOffer)

        XCTAssertEqual(annual.subscriptionGroupID, "22754122")
        XCTAssertEqual(annual.type, "RecurringSubscription")
        XCTAssertEqual(annual.displayPrice, "14.99")
        XCTAssertEqual(annual.recurringSubscriptionPeriod, "P1Y")
        XCTAssertEqual(introOffer.paymentMode, "free")
        XCTAssertEqual(introOffer.subscriptionPeriod, "P3D")
        XCTAssertEqual(introOffer.numberOfPeriods, 1)
    }

    func testLifetimeAndTipJarTypesAndPrices() throws {
        let config = try loadConfig()
        let byID = Dictionary(uniqueKeysWithValues: config.products.map { ($0.productID, $0) })

        let lifetime = try XCTUnwrap(byID["hangul_pro_lifetime"])
        XCTAssertEqual(lifetime.type, "NonConsumable")
        XCTAssertEqual(lifetime.displayPrice, "24.99")
        XCTAssertEqual(lifetime.internalID, "6851907555")

        let tipJar = try XCTUnwrap(byID["hangul_tipjar"])
        XCTAssertEqual(tipJar.type, "Consumable")
        XCTAssertEqual(tipJar.displayPrice, "0.99")
        XCTAssertEqual(tipJar.internalID, "6444690450")
    }
}
