import Foundation

public struct Person: Identifiable, Codable, Hashable, Sendable {
    public let id: UUID
    public var name: String
    public var gifts: Int

    public init(id: UUID = UUID(), name: String, gifts: Int) {
        self.id = id
        self.name = name
        self.gifts = gifts
    }
}

/// Das Ergebnis einer Ziehung. Das Geschenk ist zu diesem Zeitpunkt bereits abgezogen.
public struct Draw: Identifiable, Hashable, Sendable {
    public let id: UUID
    public let personID: Person.ID
    public let name: String
    /// Wie viele Geschenke die gezogene Person danach noch hat.
    public let giftsLeftForPerson: Int
    /// Wie viele Geschenke insgesamt noch übrig sind.
    public let giftsLeftInTotal: Int
    /// Namen, die vor dem Ergebnis durchlaufen. Der letzte ist immer der gezogene.
    public let reel: [String]
}

/// Alle Personen mit ihren noch verpackten Geschenken.
public struct GiftRound: Codable, Hashable, Sendable {
    public static let maximumGifts = 999

    public private(set) var people: [Person]

    public init(people: [Person] = []) {
        self.people = people
    }

    public var totalGifts: Int {
        people.reduce(0) { $0 + $1.gifts }
    }

    // MARK: Personen

    /// Gibt den bereinigten Namen zurück oder `nil`, wenn nichts Lesbares übrig bleibt.
    public static func validName(_ name: String) -> String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    @discardableResult
    public mutating func add(name: String, gifts: Int) -> Bool {
        guard let name = Self.validName(name), (1...Self.maximumGifts).contains(gifts) else { return false }
        people.append(Person(name: name, gifts: gifts))
        return true
    }

    @discardableResult
    public mutating func update(_ id: Person.ID, name: String, gifts: Int) -> Bool {
        guard let index = index(of: id),
              let name = Self.validName(name),
              (0...Self.maximumGifts).contains(gifts)
        else { return false }
        people[index].name = name
        people[index].gifts = gifts
        return true
    }

    public mutating func setGifts(_ gifts: Int, for id: Person.ID) {
        guard let index = index(of: id) else { return }
        people[index].gifts = min(max(gifts, 0), Self.maximumGifts)
    }

    public mutating func remove(_ id: Person.ID) {
        people.removeAll { $0.id == id }
    }

    /// Gleiche Semantik wie `onMove` in SwiftUI: `destination` zählt vor dem Entfernen.
    public mutating func move(from source: IndexSet, to destination: Int) {
        let moved = source.map { people[$0] }
        let insertion = destination - source.count(in: 0..<destination)
        for index in source.reversed() { people.remove(at: index) }
        people.insert(contentsOf: moved, at: insertion)
    }

    // MARK: Ziehung

    /// Zieht ein Geschenk und bucht es sofort ab. Jedes Geschenk ist ein Los: Wer mehr hat,
    /// ist entsprechend wahrscheinlicher dran. `nil`, wenn nichts mehr verpackt ist.
    public mutating func draw(using generator: inout some RandomNumberGenerator) -> Draw? {
        let total = totalGifts
        guard total > 0 else { return nil }

        var ticket = Int.random(in: 0..<total, using: &generator)
        var winner = 0
        while ticket >= people[winner].gifts {
            ticket -= people[winner].gifts
            winner += 1
        }

        let candidates = people.filter { $0.gifts > 0 }.map(\.name)
        let reel = Self.reel(of: candidates, endingWith: people[winner].name, using: &generator)
        people[winner].gifts -= 1

        return Draw(
            id: UUID(),
            personID: people[winner].id,
            name: people[winner].name,
            giftsLeftForPerson: people[winner].gifts,
            giftsLeftInTotal: total - 1,
            reel: reel
        )
    }

    public mutating func draw() -> Draw? {
        var generator = SystemRandomNumberGenerator()
        return draw(using: &generator)
    }

    /// Legt das gezogene Geschenk zurück.
    public mutating func putBack(_ draw: Draw) {
        guard let index = index(of: draw.personID) else { return }
        setGifts(people[index].gifts + 1, for: draw.personID)
    }

    // MARK: Intern

    private func index(of id: Person.ID) -> Int? {
        people.firstIndex { $0.id == id }
    }

    /// Baut den Durchlauf so, dass nie zweimal hintereinander derselbe Name steht.
    static func reel(
        of candidates: [String],
        endingWith winner: String,
        length: Int = 14,
        using generator: inout some RandomNumberGenerator
    ) -> [String] {
        let names = Array(Set(candidates)).sorted()
        guard names.count > 1 else { return [winner] }

        var reversed = [winner]
        while reversed.count < length {
            let next = names.filter { $0 != reversed.last }.randomElement(using: &generator)!
            reversed.append(next)
        }
        return reversed.reversed()
    }
}
