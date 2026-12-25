//
//  hangul_practiceApp.swift
//  hangul-practice
//
//  Created by Luis Gonzalez on 16/11/22.
//

import RevenueCat
import SwiftUI

@main
struct hangul_practiceApp: App {
    @StateObject private var storeKitViewModel = StoreKitViewModel()
    @State private var storeKitTaskHandler: Task<Void, Error>?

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
            ContentView(storeKitViewModel: storeKitViewModel)
                .onAppear {
                    Task {
                        try await storeKitViewModel.fetchProducts()
                        
                        storeKitTaskHandler = storeKitViewModel.listenForStoreKitUpdates()
                    }
                }
        }
    }
}
