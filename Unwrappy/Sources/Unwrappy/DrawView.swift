import GiftCore
import SwiftUI

/// Die Ziehung: Namen laufen über den Geschenkanhänger, bis er beim Gewinner auspendelt.
struct DrawView: View {
    @Environment(GiftStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @AccessibilityFocusState private var tagIsFocused: Bool

    let draw: Draw

    @State private var step = 0
    @State private var isRevealed = false
    @State private var swing = 0.0

    var body: some View {
        CenteredScrollView {
            VStack(spacing: 32) {
                GiftTag(name: isRevealed || !showsReel ? draw.name : draw.reel[step])
                    .rotationEffect(.degrees(swing), anchor: UnitPoint(x: 0.5, y: -1))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(isRevealed ? Text("\(draw.name) is next") : Text("Drawing a name"))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($tagIsFocused)

                Text(outcome)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .opacity(isRevealed ? 1 : 0)
                    .accessibilityHidden(!isRevealed)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 40)
        }
        .background { WrappingPaper().ignoresSafeArea() }
        .safeAreaBar(edge: .bottom) { actions }
        .contentShape(.rect)
        .onTapGesture { reveal() }
        .sensoryFeedback(.selection, trigger: step)
        .sensoryFeedback(.success, trigger: isRevealed) { _, revealed in revealed }
        .task { await run() }
    }

    /// Der Durchlauf ist reine Dramaturgie. Wer Bewegung reduziert oder VoiceOver nutzt,
    /// bekommt das Ergebnis direkt und sieht nie einen Namen, der nicht gezogen wurde.
    private var showsReel: Bool {
        draw.reel.count > 1 && !reduceMotion && !voiceOver
    }

    private var outcome: String {
        if draw.giftsLeftInTotal == 0 {
            return String(localized: "This is the very last present. Enjoy!")
        }
        return draw.giftsLeftForPerson == 0
            ? String(localized: "This is the last present for \(draw.name).")
            : String(localized: "\(draw.giftsLeftForPerson) more for \(draw.name) after this.")
    }

    private var actions: some View {
        let layout = verticalSizeClass == .compact
            ? AnyLayout(HStackLayout(spacing: 12))
            : AnyLayout(VStackLayout(spacing: 12))

        return layout {
            Button {
                store.putBack(draw)
                dismiss()
            } label: {
                Text("Put Back").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .accessibilityHint("Undoes the draw without counting the present")

            Button {
                dismiss()
            } label: {
                Text("Done").frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
        }
        .controlSize(.extraLarge)
        .frame(maxWidth: verticalSizeClass == .compact ? 560 : 480)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .opacity(isRevealed ? 1 : 0)
        .disabled(!isRevealed)
        .accessibilityHidden(!isRevealed)
    }

    // MARK: Ablauf

    private func run() async {
        guard !isRevealed else { return }
        guard showsReel else {
            try? await Task.sleep(for: .milliseconds(400))
            reveal()
            return
        }

        let last = draw.reel.count - 1
        for next in 1...last {
            // Von 70 auf rund 330 ms: der Durchlauf wird langsamer, insgesamt gut 2 Sekunden.
            let progress = Double(next) / Double(last)
            try? await Task.sleep(for: .milliseconds(70 + 260 * progress * progress))
            guard !Task.isCancelled, !isRevealed else { return }
            if next == last {
                reveal()
            } else {
                step = next
                withAnimation(.easeInOut(duration: 0.12)) { swing = next.isMultiple(of: 2) ? 1.5 : -1.5 }
            }
        }
    }

    private func reveal() {
        guard !isRevealed else { return }
        if reduceMotion {
            withAnimation(.easeInOut(duration: 0.25)) { isRevealed = true }
        } else {
            withAnimation(.easeOut(duration: 0.3)) { isRevealed = true }
            withAnimation(.easeOut(duration: 0.12)) {
                swing = 5
            } completion: {
                withAnimation(.interpolatingSpring(stiffness: 60, damping: 4)) { swing = 0 }
            }
        }
        tagIsFocused = true
    }
}
