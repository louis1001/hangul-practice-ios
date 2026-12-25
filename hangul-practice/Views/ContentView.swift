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

    @State private var selectedTab: AppTab = .read
    @State private var pendingQuizPack: StudyPack? = nil
    @State private var showingInfo = false

    init(storeKitViewModel: StoreKitViewModel, packs: [StudyPack]? = nil) {
        self.storeKitViewModel = storeKitViewModel
        self.packs = packs ?? ((try? PackCatalog.loadPacks()) ?? [])
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            ReadTabView(onShowInfo: { showingInfo = true })
                .tabItem {
                    Label("Read", systemImage: "book.fill")
                }
                .tag(AppTab.read)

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

            QuizTabView(
                packs: packs,
                pendingPack: $pendingQuizPack,
                onShowInfo: { showingInfo = true }
            )
            .tabItem {
                Label("Quiz", systemImage: "headphones")
            }
            .tag(AppTab.quiz)

            TraceTabView(
                packs: packs,
                onShowInfo: { showingInfo = true }
            )
            .tabItem {
                Label("Trace", systemImage: "pencil.tip.crop.circle")
            }
            .tag(AppTab.trace)
        }
        .sheet(isPresented: $showingInfo) {
            InformationView(storeKitViewModel: storeKitViewModel)
                .environment(purchaseManager)
        }
    }
}
