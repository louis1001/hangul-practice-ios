import StoreKit
import SwiftData
import SwiftUI

enum MasteryHeatLevel: Equatable {
    case strong
    case developing
    case weak

    static func level(for accuracy: Double) -> MasteryHeatLevel {
        if accuracy >= 0.80 { return .strong }
        if accuracy >= 0.50 { return .developing }
        return .weak
    }

    var tintColor: Color {
        switch self {
        case .strong:
            return .green
        case .developing:
            return .orange
        case .weak:
            return .red
        }
    }
}

struct QuizTabView: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @Environment(\.modelContext) private var modelContext
    @Environment(\.locale) private var locale
    @Environment(\.requestReview) private var requestReview
    @Query(sort: \CharacterMastery.character) private var masteryItems: [CharacterMastery]

    private let packs: [StudyPack]
    private let screenshotConfig: ScreenshotConfig
    @Binding private var pendingPack: StudyPack?
    var onShowInfo: () -> Void

    @State private var viewModel: QuizViewModel? = nil
    @State private var selectedMode: QuizMode = .listening
    @State private var lastPack: StudyPack? = nil
    @State private var showingPaywall = false

    private let choiceColumns = [
        GridItem(.adaptive(minimum: 150), spacing: 12)
    ]

    private let heatMapColumns = [
        GridItem(.adaptive(minimum: 64), spacing: 10)
    ]

    init(
        packs: [StudyPack]? = nil,
        pendingPack: Binding<StudyPack?> = .constant(nil),
        screenshotConfig: ScreenshotConfig = .current,
        onShowInfo: @escaping () -> Void = {}
    ) {
        self.packs = packs ?? ((try? PackCatalog.loadPacks()) ?? [])
        self._pendingPack = pendingPack
        self.screenshotConfig = screenshotConfig
        self.onShowInfo = onShowInfo
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if !purchaseManager.hasProAccess {
                        proUnlockCard
                    } else if let vm = viewModel, vm.isCompleted {
                        completedSummaryView(vm: vm)
                    } else if let vm = viewModel, let question = vm.currentQuestion {
                        activeQuestionView(vm: vm, question: question)
                    } else {
                        launcherView
                    }
                }
                .padding()
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .background(Color("BackgroundColor").ignoresSafeArea())
            .navigationTitle("Quiz")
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
            .task {
                _ = ensureViewModel()
                seedScreenshotMasteryIfNeeded()
                startPendingPackIfNeeded()
            }
            .onChange(of: pendingPack) { _, newPack in
                guard newPack != nil else { return }
                startPendingPackIfNeeded()
            }
            .onChange(of: viewModel?.shouldPromptReview ?? false) { _, shouldPrompt in
                guard shouldPrompt else { return }
                requestReview()
                viewModel?.acknowledgeReviewPrompt()
            }
            .sheet(isPresented: $showingPaywall) {
                ProPaywallSheet()
                    .environment(purchaseManager)
            }
        }
    }

    private var proUnlockCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "headphones")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            Text("Active Recall Audio Quiz")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text("Test your ear with listening drills, focus on weak characters, and track your accuracy across every Hangul character in the mastery heat map.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Unlock Pro") {
                showingPaywall = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.18), lineWidth: 1)
        )
    }

    private func completedSummaryView(vm: QuizViewModel) -> some View {
        let percentage = Int((vm.accuracy * 100).rounded())

        return VStack(spacing: 18) {
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 48))
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            Text("Quiz Complete")
                .font(.title2.bold())

            Text("\(vm.correctCount) / \(vm.totalQuestions)")
                .font(.system(size: 40, weight: .bold, design: .rounded))

            Text("\(percentage)% accuracy")
                .font(.headline)
                .foregroundStyle(.secondary)

            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) {
                    completionActionButtons(vm: vm)
                }

                VStack(spacing: 10) {
                    completionActionButtons(vm: vm)
                }
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.18), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func completionActionButtons(vm: QuizViewModel) -> some View {
        Button("Practice Again") {
            if let lastPack {
                vm.startQuiz(pack: lastPack, mode: selectedMode)
            } else {
                let started = (try? vm.startWeakCharacterDrill(allPacks: packs, mode: selectedMode)) ?? false
                if !started {
                    vm.reset()
                }
            }
        }
        .buttonStyle(.borderedProminent)

        Button("Choose Another Pack") {
            vm.reset()
        }
        .buttonStyle(.bordered)
    }

    private func activeQuestionView(vm: QuizViewModel, question: QuizQuestion) -> some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Question \(vm.currentIndex + 1) of \(vm.totalQuestions)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)

                ProgressView(
                    value: Double(vm.currentIndex + 1),
                    total: Double(max(1, vm.totalQuestions))
                )
            }

            promptCard(mode: vm.mode, question: question)

            LazyVGrid(columns: choiceColumns, spacing: 12) {
                ForEach(question.choices) { choice in
                    choiceButton(vm: vm, question: question, choice: choice)
                }
            }

            if vm.isAnswered {
                Button(vm.currentIndex + 1 < vm.totalQuestions ? "Next" : "Finish") {
                    vm.advance()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
            }
        }
        .task(id: question.id) {
            if vm.mode == .listening {
                SpeechPlayer.shared.speak(question.item.hangul, speed: .normal)
            }
        }
    }

    private func promptCard(mode: QuizMode, question: QuizQuestion) -> some View {
        VStack(spacing: 14) {
            if mode == .listening {
                Image(systemName: "headphones")
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)

                Text("Listen and choose the matching Hangul")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    Button("Play Audio", systemImage: "speaker.wave.2.fill") {
                        SpeechPlayer.shared.speak(question.item.hangul, speed: .normal)
                    }
                    .buttonStyle(.borderedProminent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                    Button("0.5x Slow", systemImage: "tortoise.fill") {
                        SpeechPlayer.shared.speak(question.item.hangul, speed: .slow)
                    }
                    .buttonStyle(.bordered)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                }
            } else {
                Text(question.item.hangul)
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(.primary)

                Button("Play Audio", systemImage: "speaker.wave.2.fill") {
                    SpeechPlayer.shared.speak(question.item.hangul, speed: .normal)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .font(.subheadline.weight(.semibold))
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.18), lineWidth: 1)
        )
    }

    private func choiceButton(vm: QuizViewModel, question: QuizQuestion, choice: StudyItem) -> some View {
        let state = choiceVisualState(vm: vm, question: question, choice: choice)

        return Button {
            vm.submitAnswer(choice)
        } label: {
            VStack(spacing: 6) {
                if vm.mode == .listening {
                    Text(choice.hangul)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(.primary)
                } else {
                    Text(choice.pronunciationHint(for: locale))
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)

                    Text(choice.meaning.value(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .minimumScaleFactor(0.8)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 84)
            .background(state.backgroundColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(state.borderColor, lineWidth: state.borderWidth)
            )
        }
        .buttonStyle(.plain)
        .disabled(vm.isAnswered)
    }

    private func choiceVisualState(
        vm: QuizViewModel,
        question: QuizQuestion,
        choice: StudyItem
    ) -> (backgroundColor: Color, borderColor: Color, borderWidth: CGFloat) {
        guard vm.isAnswered else {
            return (Color.secondary.opacity(0.1), Color.secondary.opacity(0.18), 1)
        }
        if choice.id == question.item.id {
            return (Color.green.opacity(0.22), Color.green, 2)
        }
        if vm.selectedChoiceID == choice.id {
            return (Color.red.opacity(0.22), Color.red, 2)
        }
        return (Color.secondary.opacity(0.08), Color.secondary.opacity(0.15), 1)
    }

    private var launcherView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Picker("Mode", selection: $selectedMode) {
                Text("Listening").tag(QuizMode.listening)
                Text("Reading").tag(QuizMode.reading)
            }
            .pickerStyle(.segmented)

            if masteryItems.contains(where: \.isWeak) {
                weakDrillCard
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Study Packs")
                    .font(.title3.bold())

                ForEach(packs) { pack in
                    Button {
                        let activeViewModel = ensureViewModel()
                        activeViewModel.startQuiz(pack: pack, mode: selectedMode)
                        lastPack = pack
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: pack.icon)
                                .font(.title3)
                                .foregroundStyle(Color.accentColor)
                                .frame(width: 32)
                                .accessibilityHidden(true)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(pack.title.value(for: locale))
                                    .font(.headline)
                                    .foregroundStyle(.primary)

                                Text("\(pack.items.count) items")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.secondary.opacity(0.18), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if !masteryItems.isEmpty {
                masteryHeatMapSection
            }
        }
    }

    private var weakDrillCard: some View {
        Button {
            let activeViewModel = ensureViewModel()
            lastPack = nil
            _ = try? activeViewModel.startWeakCharacterDrill(allPacks: packs, mode: selectedMode)
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "flame.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Drill Weak Characters")
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Focus on characters below 75% accuracy")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: "play.fill")
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.orange.opacity(0.4), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private var masteryHeatMapSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mastery Heat Map")
                .font(.title3.bold())

            LazyVGrid(columns: heatMapColumns, spacing: 10) {
                ForEach(masteryItems) { item in
                    let level = MasteryHeatLevel.level(for: item.accuracy)
                    let percentage = Int((item.accuracy * 100).rounded())

                    VStack(spacing: 4) {
                        Text(item.character)
                            .font(.title2.bold())
                            .foregroundStyle(.primary)

                        Text("\(percentage)%")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .padding(6)
                    .background(level.tintColor.opacity(0.2), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(level.tintColor.opacity(0.55), lineWidth: 1)
                    )
                }
            }
        }
    }

    private func ensureViewModel() -> QuizViewModel {
        if let viewModel {
            return viewModel
        }
        let created = QuizViewModel(masteryStore: MasteryStore(modelContext: modelContext))
        viewModel = created
        return created
    }

    private func seedScreenshotMasteryIfNeeded() {
        guard screenshotConfig.isEnabled, masteryItems.isEmpty else {
            return
        }
        let samples: [(String, Int, Int)] = [
            ("ㄱ", 10, 9),
            ("ㅏ", 8, 8),
            ("ㄴ", 6, 4),
            ("ㅓ", 5, 3),
            ("ㄹ", 4, 1),
            ("ㅅ", 10, 8)
        ]
        let now = Date()
        for (character, attempts, correct) in samples {
            modelContext.insert(
                CharacterMastery(
                    character: character,
                    attemptCount: attempts,
                    correctCount: correct,
                    lastPracticedAt: now
                )
            )
        }
        try? modelContext.save()
    }

    private func startPendingPackIfNeeded() {
        guard purchaseManager.hasProAccess, let pack = pendingPack else {
            return
        }
        let activeViewModel = ensureViewModel()
        activeViewModel.startQuiz(pack: pack, mode: selectedMode)
        lastPack = pack
        pendingPack = nil
    }
}
