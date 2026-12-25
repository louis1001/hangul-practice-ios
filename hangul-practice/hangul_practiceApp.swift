//
//  hangul_practiceApp.swift
//  hangul-practice
//
//  Created by Luis Gonzalez on 16/11/22.
//

import RevenueCat
import SwiftData
import SwiftUI

@main
struct hangul_practiceApp: App {
    @StateObject private var storeKitViewModel = StoreKitViewModel()
    @State private var storeKitTaskHandler: Task<Void, Error>?
    @State private var purchaseManager = PurchaseManager()

    private let screenshotConfig = ScreenshotConfig.current

    private var foundingLearnerSheetBinding: Binding<Bool> {
        Binding(
            get: { purchaseManager.shouldShowFoundingLearnerGift },
            set: { isPresented in
                if !isPresented {
                    purchaseManager.dismissFoundingLearnerGift()
                }
            }
        )
    }

    init() {
        #if DEBUG
        Purchases.logLevel = .debug
        #endif
        if !Purchases.isConfigured {
            Purchases.configure(withAPIKey: MonetizationConfig.revenueCatAPIKey)
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView(
                storeKitViewModel: storeKitViewModel,
                screenshotConfig: screenshotConfig
            )
            .environment(purchaseManager)
            .task {
                if screenshotConfig.isEnabled {
                    if screenshotConfig.unlockPro {
                        purchaseManager.applyEntitlementStatus(true)
                    }
                } else {
                    await purchaseManager.start()
                }
            }
                .sheet(isPresented: foundingLearnerSheetBinding) {
                    FoundingLearnerSheetView()
                        .environment(purchaseManager)
                }
                .onAppear {
                    Task {
                        try await storeKitViewModel.fetchProducts()
                        
                        storeKitTaskHandler = storeKitViewModel.listenForStoreKitUpdates()
                    }
                }
        }
        .modelContainer(for: [CharacterMastery.self, QuizSessionRecord.self])
    }
}
