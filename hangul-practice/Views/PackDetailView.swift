import SwiftUI

struct PackDetailView: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @Environment(\.locale) private var locale

    @State private var showingPaywall = false

    let pack: StudyPack
    var onStartQuiz: ((StudyPack) -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(pack.subtitle.value(for: locale))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if let onStartQuiz {
                    Button("Quiz This Pack", systemImage: "headphones") {
                        onStartQuiz(pack)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                }

                ForEach(pack.items) { item in
                    itemCard(for: item)
                }
            }
            .padding()
            .frame(maxWidth: 700, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(Color("BackgroundColor").ignoresSafeArea())
        .navigationTitle(pack.title.value(for: locale))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingPaywall) {
            ProPaywallSheet()
                .environment(purchaseManager)
        }
    }

    private func itemCard(for item: StudyItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.hangul)
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(.primary)

                    Text(item.pronunciationHint(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text(item.meaning.value(for: locale))
                        .font(.body)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                HStack(spacing: 8) {
                    Button {
                        SpeechPlayer.shared.speak(item.hangul, speed: .normal)
                    } label: {
                        Label("1.0x", systemImage: "speaker.wave.2.fill")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityLabel("Play \(item.hangul) at normal speed")

                    Button {
                        if purchaseManager.hasProAccess {
                            SpeechPlayer.shared.speak(item.hangul, speed: .slow)
                        } else {
                            showingPaywall = true
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "tortoise.fill")
                            Text("0.5x")
                            if !purchaseManager.hasProAccess {
                                Image(systemName: "lock.fill")
                                    .font(.caption2)
                            }
                        }
                        .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityLabel("Play \(item.hangul) at slow speed")
                }
            }

            if let note = item.note {
                Text(note.value(for: locale))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.15), lineWidth: 1)
        )
    }
}
