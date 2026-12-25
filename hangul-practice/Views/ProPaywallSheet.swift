import RevenueCat
import RevenueCatUI
import SwiftUI

struct ProPaywallSheet: View {
    @Environment(PurchaseManager.self) private var purchaseManager

    var body: some View {
        PaywallView(displayCloseButton: true)
            .onPurchaseCompleted { customerInfo in
                purchaseManager.applyEntitlementStatus(
                    customerInfo.entitlements.active[MonetizationConfig.proEntitlementID] != nil
                )
            }
            .onRestoreCompleted { customerInfo in
                purchaseManager.applyEntitlementStatus(
                    customerInfo.entitlements.active[MonetizationConfig.proEntitlementID] != nil
                )
            }
    }
}
