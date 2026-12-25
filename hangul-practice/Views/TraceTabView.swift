import SwiftUI

struct TraceStroke: Identifiable, Sendable {
    let id = UUID()
    var points: [CGPoint]
}

struct TraceTabView: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @Environment(\.locale) private var locale

    private let packs: [StudyPack]
    var onShowInfo: () -> Void

    @State private var selectedPackIndex: Int = 0
    @State private var itemIndex: Int = 0
    @State private var strokes: [TraceStroke] = []
    @State private var activeStroke: [CGPoint] = []
    @State private var showGuide: Bool = true
    @State private var showingPaywall = false

    init(packs: [StudyPack]? = nil, onShowInfo: @escaping () -> Void = {}) {
        self.packs = packs ?? ((try? PackCatalog.loadPacks()) ?? [])
        self.onShowInfo = onShowInfo
    }

    private var currentPack: StudyPack? {
        guard packs.indices.contains(selectedPackIndex) else {
            return packs.first
        }
        return packs[selectedPackIndex]
    }

    private var currentItems: [StudyItem] {
        currentPack?.items ?? []
    }

    private var currentItem: StudyItem? {
        guard currentItems.indices.contains(itemIndex) else {
            return currentItems.first
        }
        return currentItems[itemIndex]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if !purchaseManager.hasProAccess {
                        proUnlockCard
                    } else {
                        tracingWorkspace
                    }
                }
                .padding()
                .frame(maxWidth: 700)
                .frame(maxWidth: .infinity)
            }
            .background(Color("BackgroundColor").ignoresSafeArea())
            .navigationTitle("Trace")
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

    private var proUnlockCard: some View {
        VStack(spacing: 16) {
            Image(systemName: "pencil.tip.crop.circle")
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)

            Text("Tracing Canvas & Slow Audio")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            Text("Practice writing every character stroke by stroke on an interactive canvas with toggleable guides and 0.5x slow pronunciation.")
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

    private var tracingWorkspace: some View {
        VStack(spacing: 18) {
            if !packs.isEmpty {
                HStack {
                    Text("Pack")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Spacer()

                    Picker("Pack", selection: $selectedPackIndex) {
                        ForEach(packs.indices, id: \.self) { index in
                            Text(packs[index].title.value(for: locale)).tag(index)
                        }
                    }
                    .pickerStyle(.menu)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .onChange(of: selectedPackIndex) { _, _ in
                    itemIndex = 0
                    clearStrokes()
                }
            }

            if let item = currentItem {
                itemHeaderAndStepper(for: item)
                canvasCard(for: item)
                controlsRow(for: item)
            }
        }
    }

    private func itemHeaderAndStepper(for item: StudyItem) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.pronunciationHint(for: locale))
                    .font(.title3.bold())
                    .foregroundStyle(.primary)

                Text(item.meaning.value(for: locale))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()

            HStack(spacing: 10) {
                Button("Previous", systemImage: "chevron.left") {
                    guard itemIndex > 0 else { return }
                    itemIndex -= 1
                    clearStrokes()
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .disabled(itemIndex <= 0)

                Text("\(min(itemIndex + 1, max(1, currentItems.count))) / \(currentItems.count)")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.secondary)

                Button("Next", systemImage: "chevron.right") {
                    guard itemIndex + 1 < currentItems.count else { return }
                    itemIndex += 1
                    clearStrokes()
                }
                .labelStyle(.iconOnly)
                .buttonStyle(.bordered)
                .disabled(itemIndex + 1 >= currentItems.count)
            }
        }
    }

    private func canvasCard(for item: StudyItem) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.secondary.opacity(0.08))

            crosshairGuides

            if showGuide {
                Text(item.hangul)
                    .font(.system(size: 220, weight: .regular))
                    .foregroundStyle(Color.primary.opacity(0.15))
                    .minimumScaleFactor(0.4)
                    .lineLimit(1)
                    .padding(24)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }

            Canvas { context, _ in
                let style = StrokeStyle(lineWidth: 10, lineCap: .round, lineJoin: .round)
                for stroke in strokes {
                    context.stroke(strokePath(for: stroke.points), with: .color(.primary), style: style)
                }
                if !activeStroke.isEmpty {
                    context.stroke(strokePath(for: activeStroke), with: .color(.primary), style: style)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        activeStroke.append(value.location)
                    }
                    .onEnded { _ in
                        if !activeStroke.isEmpty {
                            strokes.append(TraceStroke(points: activeStroke))
                            activeStroke = []
                        }
                    }
            )
        }
        .frame(maxWidth: 420)
        .aspectRatio(1, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.secondary.opacity(0.22), lineWidth: 1)
        )
    }

    private var crosshairGuides: some View {
        Canvas { context, size in
            var guidePath = Path()
            let midX = size.width / 2
            let midY = size.height / 2

            guidePath.move(to: CGPoint(x: midX, y: 0))
            guidePath.addLine(to: CGPoint(x: midX, y: size.height))
            guidePath.move(to: CGPoint(x: 0, y: midY))
            guidePath.addLine(to: CGPoint(x: size.width, y: midY))

            context.stroke(
                guidePath,
                with: .color(.secondary.opacity(0.25)),
                style: StrokeStyle(lineWidth: 1, dash: [6, 6])
            )
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func controlsRow(for item: StudyItem) -> some View {
        HStack(spacing: 10) {
            Button(
                showGuide ? "Hide Guide" : "Show Guide",
                systemImage: showGuide ? "eye" : "eye.slash"
            ) {
                showGuide.toggle()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.bordered)
            .accessibilityLabel(showGuide ? "Hide guide character" : "Show guide character")

            Button("Undo", systemImage: "arrow.uturn.backward") {
                guard !strokes.isEmpty else { return }
                strokes.removeLast()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.bordered)
            .disabled(strokes.isEmpty)

            Button("Clear", systemImage: "trash") {
                clearStrokes()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.bordered)
            .disabled(strokes.isEmpty && activeStroke.isEmpty)

            Spacer()

            Button("1.0x", systemImage: "speaker.wave.2.fill") {
                SpeechPlayer.shared.speak(item.hangul, speed: .normal)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel("Play \(item.hangul) at normal speed")

            Button("0.5x", systemImage: "tortoise.fill") {
                SpeechPlayer.shared.speak(item.hangul, speed: .slow)
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .font(.subheadline.weight(.semibold))
            .lineLimit(1)
            .fixedSize()
            .accessibilityLabel("Play \(item.hangul) at slow speed")
        }
    }

    private func clearStrokes() {
        strokes = []
        activeStroke = []
    }

    private func strokePath(for points: [CGPoint]) -> Path {
        var path = Path()
        guard let first = points.first else {
            return path
        }
        path.move(to: first)
        if points.count == 1 {
            path.addLine(to: first)
            return path
        }
        for index in 1..<points.count {
            let previous = points[index - 1]
            let current = points[index]
            let midpoint = CGPoint(
                x: (previous.x + current.x) / 2,
                y: (previous.y + current.y) / 2
            )
            path.addQuadCurve(to: midpoint, control: previous)
        }
        if let last = points.last {
            path.addLine(to: last)
        }
        return path
    }
}
