import SwiftUI

struct PacksView: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @Environment(\.locale) private var locale

    @State private var showingPaywall = false
    @State private var selectedPack: StudyPack? = nil

    private let packs: [StudyPack]
    var onShowInfo: () -> Void
    var onStartQuiz: ((StudyPack) -> Void)?

    private let gridColumns = [
        GridItem(.adaptive(minimum: 160, maximum: 280), spacing: 14)
    ]

    init(
        packs: [StudyPack]? = nil,
        onShowInfo: @escaping () -> Void = {},
        onStartQuiz: ((StudyPack) -> Void)? = nil
    ) {
        self.packs = packs ?? ((try? PackCatalog.loadPacks()) ?? [])
        self.onShowInfo = onShowInfo
        self.onStartQuiz = onStartQuiz
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    packSection(title: "Free Core", packs: PackCatalog.freePacks(from: packs))
                    packSection(title: "Pro Mastery", packs: PackCatalog.proPacks(from: packs))
                }
                .padding()
                .frame(maxWidth: 900, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(Color("BackgroundColor").ignoresSafeArea())
            .navigationTitle("Packs")
            .navigationDestination(item: $selectedPack) { pack in
                PackDetailView(pack: pack, onStartQuiz: onStartQuiz)
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Info", systemImage: "info.circle", action: onShowInfo)
                }
                if !purchaseManager.hasProAccess {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Pro") {
                            showingPaywall = true
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
            .sheet(isPresented: $showingPaywall) {
                ProPaywallSheet()
                    .environment(purchaseManager)
            }
        }
    }

    @ViewBuilder
    private func packSection(title: LocalizedStringKey, packs sectionPacks: [StudyPack]) -> some View {
        if !sectionPacks.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)

                LazyVGrid(columns: gridColumns, spacing: 14) {
                    ForEach(sectionPacks) { pack in
                        packCard(for: pack)
                    }
                }
            }
        }
    }

    private func packCard(for pack: StudyPack) -> some View {
        let unlocked = PackCatalog.isUnlocked(pack, hasProAccess: purchaseManager.hasProAccess)

        return Button {
            if unlocked {
                selectedPack = pack
            } else {
                showingPaywall = true
            }
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    Image(systemName: pack.icon)
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                        .accessibilityHidden(true)

                    Spacer(minLength: 8)

                    if !unlocked {
                        Label("PRO", systemImage: "lock.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.secondary.opacity(0.15), in: Capsule())
                            .fixedSize()
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(pack.title.value(for: locale))
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                        .multilineTextAlignment(.leading)

                    Text(pack.subtitle.value(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 0)

                Text("\(pack.items.count) items")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 145, alignment: .topLeading)
            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.secondary.opacity(0.18), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}
