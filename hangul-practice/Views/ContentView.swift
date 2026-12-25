//
//  ContentView.swift
//  hangul-practice
//
//  Created by Luis Gonzalez on 16/11/22.
//

import SwiftUI

enum AppTab: String, CaseIterable, Hashable {
    case read
    case packs
    case quiz
    case trace
}

struct ContentView: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @ObservedObject var storeKitViewModel: StoreKitViewModel

    private let packs: [StudyPack]
    private let screenshotConfig: ScreenshotConfig

    @State private var selectedTab: AppTab
    @State private var pendingQuizPack: StudyPack? = nil
    @State private var showingInfo = false
    @State private var showingScreenshotPaywall = false

    init(
        storeKitViewModel: StoreKitViewModel,
        packs: [StudyPack]? = nil,
        screenshotConfig: ScreenshotConfig = .current
    ) {
        self.storeKitViewModel = storeKitViewModel
        self.packs = packs ?? ((try? PackCatalog.loadPacks()) ?? [])
        self.screenshotConfig = screenshotConfig

        let initialTab: AppTab
        switch screenshotConfig.initialScreen {
        case .read, .paywall:
            initialTab = .read
        case .packs:
            initialTab = .packs
        case .quiz:
            initialTab = .quiz
        case .trace:
            initialTab = .trace
        }
        _selectedTab = State(initialValue: initialTab)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            ReadTabView(
                screenshotConfig: screenshotConfig,
                onShowInfo: { showingInfo = true }
            )
            .tabItem {
                Label("Read", systemImage: "book.fill")
            }
            .tag(AppTab.read)
            .accessibilityIdentifier("tab.read")

            PacksView(
                packs: packs,
                onShowInfo: { showingInfo = true },
                onStartQuiz: { pack in
                    pendingQuizPack = pack
                    selectedTab = .quiz
                }
            )
            .tabItem {
                Label("Packs", systemImage: "square.grid.2x2.fill")
            }
            .tag(AppTab.packs)
            .accessibilityIdentifier("tab.packs")

            QuizTabView(
                packs: packs,
                pendingPack: $pendingQuizPack,
                screenshotConfig: screenshotConfig,
                onShowInfo: { showingInfo = true }
            )
            .tabItem {
                Label("Quiz", systemImage: "headphones")
            }
            .tag(AppTab.quiz)
            .accessibilityIdentifier("tab.quiz")

            TraceTabView(
                packs: packs,
                onShowInfo: { showingInfo = true }
            )
            .tabItem {
                Label("Trace", systemImage: "pencil.tip.crop.circle")
            }
            .tag(AppTab.trace)
            .accessibilityIdentifier("tab.trace")
        }
        .sheet(isPresented: $showingInfo) {
            InformationView(storeKitViewModel: storeKitViewModel)
                .environment(purchaseManager)
        }
        .sheet(isPresented: $showingScreenshotPaywall) {
            ProPaywallSheet()
                .environment(purchaseManager)
        }
        .onAppear {
            if screenshotConfig.isEnabled && screenshotConfig.initialScreen == .paywall {
                showingScreenshotPaywall = true
            }
        }
    }
}
