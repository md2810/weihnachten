import GiftCore
import SwiftUI

struct PersonEditor: View {
    enum Mode: Identifiable {
        case add
        case edit(Person)

        var id: String {
            switch self {
            case .add: "add"
            case .edit(let person): person.id.uuidString
            }
        }
    }

    private enum Field { case name, gifts }

    @Environment(GiftStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus: Field?
    @State private var name: String
    @State private var giftsText: String
    @State private var confirmsRemoval = false

    private let person: Person?

    init(mode: Mode) {
        switch mode {
        case .add:
            person = nil
            _name = State(initialValue: "")
            _giftsText = State(initialValue: "")
        case .edit(let person):
            self.person = person
            _name = State(initialValue: person.name)
            _giftsText = State(initialValue: String(person.gifts))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $name)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.next)
                        .focused($focus, equals: .name)
                        .onSubmit { focus = .gifts }

                    HStack(spacing: 12) {
                        TextField("Anzahl Geschenke", text: $giftsText)
                            .keyboardType(.numberPad)
                            .monospacedDigit()
                            .focused($focus, equals: .gifts)
                            .onChange(of: giftsText) { _, text in
                                let digits = String(text.filter { ("0"..."9").contains($0) }.prefix(3))
                                if digits != text { giftsText = digits }
                            }
                        Stepper("Anzahl Geschenke", onIncrement: increment, onDecrement: decrement)
                            .labelsHidden()
                            .accessibilityValue(giftCount(gifts ?? 0))
                    }
                } footer: {
                    Text("Je mehr Geschenke jemand hat, desto öfter fällt das Los auf diese Person.")
                }

                if let person {
                    Section {
                        Button("Person entfernen", role: .destructive) { confirmsRemoval = true }
                            .confirmationDialog(
                                "\(person.name) entfernen?",
                                isPresented: $confirmsRemoval,
                                titleVisibility: .visible
                            ) {
                                Button("Entfernen", role: .destructive) {
                                    store.remove(person.id)
                                    dismiss()
                                }
                                Button("Abbrechen", role: .cancel) {}
                            } message: {
                                Text("Die Geschenke dieser Person sind dann nicht mehr im Lostopf.")
                            }
                    }
                }
            }
            .navigationTitle(person == nil ? "Neue Person" : "Bearbeiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(person == nil ? "Hinzufügen" : "Sichern", systemImage: "checkmark", action: save)
                        .buttonStyle(.glassProminent)
                        .disabled(!isValid)
                }
            }
        }
        .onAppear { if person == nil { focus = .name } }
    }

    /// Neue Personen starten mit mindestens einem Geschenk, vorhandene dürfen auf 0 stehen.
    private var minimum: Int { person == nil ? 1 : 0 }
    private var gifts: Int? { Int(giftsText) }

    private var isValid: Bool {
        GiftRound.validName(name) != nil && (gifts ?? -1) >= minimum
    }

    /// `nil` deaktiviert die jeweilige Hälfte des Steppers.
    private var increment: (() -> Void)? {
        guard (gifts ?? 0) < GiftRound.maximumGifts else { return nil }
        // Aus einem leeren Feld führt + direkt zum kleinsten sinnvollen Wert.
        return { giftsText = String(max((gifts ?? 0) + 1, minimum)) }
    }

    private var decrement: (() -> Void)? {
        guard let gifts, gifts > minimum else { return nil }
        return { giftsText = String(gifts - 1) }
    }

    private func save() {
        guard isValid, let gifts else { return }
        withAnimation {
            if let person {
                store.update(person.id, name: name, gifts: gifts)
            } else {
                store.add(name: name, gifts: gifts)
            }
        }
        dismiss()
    }
}
