//
//  InformationView.swift
//  hangul-practice
//
//  Created by Luis Gonzalez on 23/11/22.
//

import SwiftUI

struct InformationView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(PurchaseManager.self) private var purchaseManager

    @ObservedObject var storeKitViewModel: StoreKitViewModel
    @State private var showingPaywall = false

    private var darkerBackground: Color {
        colorScheme == .dark
        ? Color.black.opacity(0.1)
        : Color.black.opacity(0.04)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Hangul Practice")
                    .font(.largeTitle)
                    .bold()

                VStack(alignment: .leading) {
                    Text("Remember!").bold()
                        .padding(.bottom, 5)
                    Text("The pronunciation suggested here **may be wrong**. This is Siri's attempt at Korean. You should look up other resources about pronunciation, or ask someone who _speaks the language_.")
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(darkerBackground)
                .clipShape(RoundedRectangle(cornerRadius: 10))

                proSection

                VStack(spacing: 32) {
                    if storeKitViewModel.productsAvailable || storeKitViewModel.paymentSucceeded {
                        VStack(alignment: .trailing) {
                            Text("Enjoying the app?")
                                .font(.headline)

                            if storeKitViewModel.paymentSucceeded {
                                Text("Thank You! ♥︎")
                                    .bold()
                                    .padding(5)
                            } else {
                                Text("Leave a tip!")
                                    .bold()
                                    .padding(5)
                                    .asButton {
                                        storeKitViewModel.purchaseTip()
                                    }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }

                    VStack(alignment: .leading) {
                        Text("App developed by")
                            .font(.headline)
                        (
                            Text("louis1001") +
                            Text(Image(systemName: "link"))
                        )
                        .bold()
                        .asButton {
                            UIApplication.shared.open(URL(string: "https://louis1001.dev")!)
                        }
                        .padding(.vertical, 5)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.top, 8)
            }
            .padding()
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
        }
        .background(Color("BackgroundColor").ignoresSafeArea())
        .sheet(isPresented: $showingPaywall) {
            ProPaywallSheet()
                .environment(purchaseManager)
        }
    }

    private var proSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Hangul Practice Pro")
                .font(.headline)

            if purchaseManager.isFoundingLearner {
                Label("Founding Learner Pro (Lifetime)", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
            } else if purchaseManager.hasProAccess {
                Label("Pro Active", systemImage: "checkmark.seal.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.accentColor)
            } else {
                Button {
                    showingPaywall = true
                } label: {
                    Text("Upgrade to Pro")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            Button {
                Task {
                    await purchaseManager.restorePurchases()
                }
            } label: {
                HStack(spacing: 8) {
                    if purchaseManager.isRestoring {
                        ProgressView()
                            .controlSize(.small)
                    }
                    Text("Restore Purchases")
                }
            }
            .disabled(purchaseManager.isRestoring)
            .font(.subheadline)

            if let errorMessage = purchaseManager.lastErrorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) {
                    legalLinks
                }
                VStack(alignment: .leading, spacing: 8) {
                    legalLinks
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(darkerBackground)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    @ViewBuilder
    private var legalLinks: some View {
        Link("Terms of Use", destination: MonetizationConfig.termsURL)
        Link("Privacy Policy", destination: MonetizationConfig.privacyURL)
        Link("Support", destination: MonetizationConfig.supportURL)
    }
}
