import Foundation
import Observation
import RevenueCat
import StoreKit

enum VersionComparator {
    static func isVersion(_ version: String, lessThan target: String) -> Bool {
        guard let lhs = parseComponents(version), let rhs = parseComponents(target) else {
            return false
        }

        let count = max(lhs.count, rhs.count)
        for index in 0..<count {
            let lhsPart = index < lhs.count ? lhs[index] : 0
            let rhsPart = index < rhs.count ? rhs[index] : 0
            if lhsPart < rhsPart {
                return true
            }
            if lhsPart > rhsPart {
                return false
            }
        }
        return false
    }

    private static func parseComponents(_ version: String) -> [Int]? {
        let trimmed = version.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let parts = trimmed.split(separator: ".", omittingEmptySubsequences: false)
        var components: [Int] = []
        components.reserveCapacity(parts.count)

        for part in parts {
            guard !part.isEmpty, let value = Int(part), value >= 0 else {
                return nil
            }
            components.append(value)
        }

        return components
    }
}

protocol RevenueCatPurchasing: Sendable {
    func hasActiveProEntitlement() async throws -> Bool
    func restoreProEntitlement() async throws -> Bool
    func proEntitlementUpdates() -> AsyncStream<Bool>
}

protocol AppTransactionChecking: Sendable {
    func originalAppVersion() async -> String?
}

struct LiveRevenueCatService: RevenueCatPurchasing {
    func hasActiveProEntitlement() async throws -> Bool {
        let info = try await Purchases.shared.customerInfo()
        return info.entitlements.active[MonetizationConfig.proEntitlementID] != nil
    }

    func restoreProEntitlement() async throws -> Bool {
        let info = try await Purchases.shared.restorePurchases()
        return info.entitlements.active[MonetizationConfig.proEntitlementID] != nil
    }

    func proEntitlementUpdates() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let task = Task {
                for await info in Purchases.shared.customerInfoStream {
                    if Task.isCancelled { break }
                    continuation.yield(info.entitlements.active[MonetizationConfig.proEntitlementID] != nil)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }
}

struct LiveAppTransactionChecker: AppTransactionChecking {
    func originalAppVersion() async -> String? {
        guard let result = try? await AppTransaction.shared else {
            return nil
        }

        switch result {
        case .verified(let transaction):
            return transaction.originalAppVersion
        case .unverified:
            return nil
        }
    }
}

@MainActor
@Observable
final class PurchaseManager {
    static let isFoundingLearnerKey = "hangul.pro.isFoundingLearner"
    static let didShowFoundingLearnerGiftKey = "hangul.pro.didShowFoundingLearnerGift"

    private(set) var hasRevenueCatPro: Bool = false
    private(set) var isFoundingLearner: Bool
    private(set) var shouldShowFoundingLearnerGift: Bool = false
    private(set) var isRestoring: Bool = false
    private(set) var lastErrorMessage: String? = nil

    var hasProAccess: Bool {
        hasRevenueCatPro || isFoundingLearner
    }

    private let rcService: any RevenueCatPurchasing
    private let appTransactionChecker: any AppTransactionChecking
    private let userDefaults: UserDefaults
    private var streamTask: Task<Void, Never>?

    init(
        rcService: any RevenueCatPurchasing = LiveRevenueCatService(),
        appTransactionChecker: any AppTransactionChecking = LiveAppTransactionChecker(),
        userDefaults: UserDefaults = .standard
    ) {
        self.rcService = rcService
        self.appTransactionChecker = appTransactionChecker
        self.userDefaults = userDefaults
        self.isFoundingLearner = userDefaults.bool(forKey: Self.isFoundingLearnerKey)
    }

    func start() async {
        await refreshFoundingLearnerStatus()

        if let isActive = try? await rcService.hasActiveProEntitlement() {
            hasRevenueCatPro = isActive
        }

        streamTask?.cancel()
        streamTask = Task { [weak self] in
            guard let self else { return }
            for await isActive in self.rcService.proEntitlementUpdates() {
                if Task.isCancelled { break }
                self.applyEntitlementStatus(isActive)
            }
        }
    }

    func stopObserving() {
        streamTask?.cancel()
        streamTask = nil
    }

    func refreshFoundingLearnerStatus() async {
        if userDefaults.bool(forKey: Self.isFoundingLearnerKey) {
            isFoundingLearner = true
            shouldShowFoundingLearnerGift = !userDefaults.bool(forKey: Self.didShowFoundingLearnerGiftKey)
            return
        }

        guard let version = await appTransactionChecker.originalAppVersion(),
              VersionComparator.isVersion(version, lessThan: MonetizationConfig.foundingLearnerCutoffVersion) else {
            return
        }

        isFoundingLearner = true
        userDefaults.set(true, forKey: Self.isFoundingLearnerKey)
        shouldShowFoundingLearnerGift = !userDefaults.bool(forKey: Self.didShowFoundingLearnerGiftKey)
    }

    func dismissFoundingLearnerGift() {
        shouldShowFoundingLearnerGift = false
        userDefaults.set(true, forKey: Self.didShowFoundingLearnerGiftKey)
    }

    func applyEntitlementStatus(_ isActive: Bool) {
        hasRevenueCatPro = isActive
    }

    func restorePurchases() async {
        isRestoring = true
        lastErrorMessage = nil
        defer { isRestoring = false }

        do {
            let isActive = try await rcService.restoreProEntitlement()
            hasRevenueCatPro = isActive
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }
}
