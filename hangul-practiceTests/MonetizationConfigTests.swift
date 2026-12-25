import XCTest
import RevenueCat
@testable import hangul_practice

final class MonetizationConfigTests: XCTestCase {
    func testProductionAppleAPIKeyIsConfigured() {
        XCTAssertTrue(MonetizationConfig.revenueCatAPIKey.hasPrefix("appl_"))
        XCTAssertFalse(MonetizationConfig.revenueCatAPIKey.contains("test_"))
    }

    func testEntitlementOfferingAndLegalURLs() {
        XCTAssertEqual(MonetizationConfig.proEntitlementID, "pro")
        XCTAssertEqual(MonetizationConfig.defaultOfferingID, "default")
        XCTAssertEqual(MonetizationConfig.foundingLearnerCutoffVersion, "2.0")
        XCTAssertEqual(MonetizationConfig.termsURL.absoluteString, "https://sofuer.artesanal.dev/terms")
        XCTAssertEqual(MonetizationConfig.privacyURL.absoluteString, "https://sofuer.artesanal.dev/privacy")
    }

    func testPurchasesSDKIsConfiguredAtAppLaunch() {
        XCTAssertTrue(Purchases.isConfigured)
    }
}
