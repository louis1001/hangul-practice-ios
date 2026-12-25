import StoreKit
import SwiftUI

struct FoundingLearnerSheetView: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)

            Image(systemName: "gift.fill")
                .font(.system(size: 56))
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            VStack(spacing: 12) {
                Text("Thank You, Founding Learner!")
                    .font(.title.bold())
                    .multilineTextAlignment(.center)

                Text("Because you downloaded Hangul Practice before 2.0, you have automatically unlocked Lifetime Pro for free. Enjoy all Mastery Packs, Audio Quizzes, Tracing Canvas, and 0.5x Slow Audio as our thank you.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                purchaseManager.dismissFoundingLearnerGift()
                requestReview()
            } label: {
                Text("Start Exploring Pro")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)

            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color("BackgroundColor").ignoresSafeArea())
        .interactiveDismissDisabled(false)
    }
}
