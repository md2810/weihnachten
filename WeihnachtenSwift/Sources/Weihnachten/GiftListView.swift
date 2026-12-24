import GiftCore
import SwiftUI

struct GiftListView: View {
    @Environment(GiftStore.self) private var store
    @State private var editor: PersonEditor.Mode?
    @State private var draw: Draw?

    var body: some View {
        NavigationStack {
            Group {
                if store.people.isEmpty { emptyState } else { list }
            }
            .navigationTitle("Geschenke")
            .navigationSubtitle(summary)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Person hinzufügen", systemImage: "plus") { editor = .add }
                }
            }
        }
        .sheet(item: $editor) { PersonEditor(mode: $0) }
        .fullScreenCover(item: $draw) { DrawView(draw: $0) }
    }

    private var list: some View {
        List {
            ForEach(store.people) { person in
                PersonRow(person: person) { editor = .edit(person) }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("Entfernen", systemImage: "trash", role: .destructive) {
                            withAnimation { store.remove(person.id) }
                        }
                        Button("Bearbeiten", systemImage: "pencil") { editor = .edit(person) }
                    }
            }
            .onMove { store.move(from: $0, to: $1) }
        }
        .safeAreaBar(edge: .bottom) { drawButton }
    }

    private var summary: String {
        if store.people.isEmpty { return "" }
        return store.totalGifts == 0 ? "Alles ausgepackt. Frohe Weihnachten!" : "Noch \(giftCount(store.totalGifts))"
    }

    private var emptyState: some View {
        CenteredScrollView {
            ContentUnavailableView {
                Label("Wer packt aus?", systemImage: "gift")
            } description: {
                Text("Füge alle hinzu, für die Geschenke unter dem Baum liegen. Danach entscheidet das Los, wer als Nächstes auspackt.")
            } actions: {
                Button("Person hinzufügen") { editor = .add }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var drawButton: some View {
        Button {
            // Ein zweiter Tipp während des Übergangs darf kein weiteres Geschenk abbuchen.
            guard draw == nil else { return }
            draw = store.draw()
        } label: {
            Label("Geschenk ziehen", systemImage: "gift.fill")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.extraLarge)
        .frame(maxWidth: 480)
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .disabled(store.totalGifts == 0)
    }
}

private struct PersonRow: View {
    @Environment(GiftStore.self) private var store
    @Environment(\.dynamicTypeSize) private var typeSize
    let person: Person
    let edit: () -> Void

    var body: some View {
        // Bei sehr großer Schrift braucht der Name die ganze Breite.
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            Button(action: edit) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(person.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(person.gifts == 0 ? "Alles ausgepackt" : giftCount(person.gifts))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(person.gifts)))
                }
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Öffnet die Bearbeitung")

            Stepper("Geschenke für \(person.name)", value: gifts, in: 0...GiftRound.maximumGifts)
                .labelsHidden()
                .accessibilityValue(giftCount(person.gifts))
        }
        .animation(.default, value: person.gifts)
    }

    private var gifts: Binding<Int> {
        Binding { person.gifts } set: { store.setGifts($0, for: person.id) }
    }
}
