import SwiftUI

struct ReadTabView: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @Environment(\.locale) private var locale
    @StateObject private var container = WordViewModel()

    @State private var isIpad = false
    @State private var showingPaywall = false

    var screenshotConfig: ScreenshotConfig = .current
    var onShowInfo: () -> Void = {}

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    IpadCheck(isIpad: $isIpad)

                    JamoListSection(jamo: container.decomposition)
                        .frame(maxWidth: 900)

                    KoreanWordSection(word: container.randomWord)

                    ActionButtonsSection(container: container)
                        .frame(maxWidth: 600)
                        .padding(.horizontal, 35)

                    slowAudioButton

                    DetailsSection(container: container)
                        .frame(maxWidth: 600)
                        .padding(.horizontal, 35)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical)
            }
            .background(Color("BackgroundColor").ignoresSafeArea())
            .navigationTitle("Read")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Info", systemImage: "info.circle", action: onShowInfo)
                }
            }
            .sheet(isPresented: $showingPaywall) {
                ProPaywallSheet()
                    .environment(purchaseManager)
            }
            .onAppear {
                if screenshotConfig.isEnabled {
                    container.applySampleWord(
                        ScreenshotConfig.sampleWord,
                        decomposition: ScreenshotConfig.sampleDecomposition,
                        translation: ScreenshotConfig.sampleTranslation(for: locale)
                    )
                } else if container.words == nil {
                    try? container.fetchWords()
                }
            }
        }
    }

    private var slowAudioButton: some View {
        Button {
            if purchaseManager.hasProAccess {
                SpeechPlayer.shared.speak(container.randomWord, speed: .slow)
            } else {
                showingPaywall = true
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "tortoise.fill")
                Text("0.5x Slow")
                if !purchaseManager.hasProAccess {
                    Image(systemName: "lock.fill")
                        .font(.caption2)
                }
            }
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.capsule)
        .accessibilityLabel("Play at 0.5x slow speed")
    }
}
