import Foundation
import GiftCore
import Observation
import os

/// Hält die laufende Runde und sichert jede Änderung sofort auf dem iPhone.
@MainActor
@Observable
final class GiftStore {
    private(set) var round: GiftRound {
        didSet { if round != oldValue { save() } }
    }

    @ObservationIgnored private let file: URL
    @ObservationIgnored private let logger = Logger(subsystem: "com.md.weihnachten", category: "store")

    init(file: URL = .applicationSupportDirectory.appending(path: "runde.json")) {
        self.file = file
        self.round = GiftRound()
        self.round = load()
    }

    var people: [Person] { round.people }
    var totalGifts: Int { round.totalGifts }

    func add(name: String, gifts: Int) { round.add(name: name, gifts: gifts) }
    func update(_ id: Person.ID, name: String, gifts: Int) { round.update(id, name: name, gifts: gifts) }
    func setGifts(_ gifts: Int, for id: Person.ID) { round.setGifts(gifts, for: id) }
    func remove(_ id: Person.ID) { round.remove(id) }
    func move(from source: IndexSet, to destination: Int) { round.move(from: source, to: destination) }
    func draw() -> Draw? { round.draw() }
    func putBack(_ draw: Draw) { round.putBack(draw) }

    private func load() -> GiftRound {
        guard FileManager.default.fileExists(atPath: file.path()) else { return GiftRound() }
        do {
            return try JSONDecoder().decode(GiftRound.self, from: Data(contentsOf: file))
        } catch {
            logger.error("Runde nicht lesbar: \(error.localizedDescription)")
            // Unlesbare Daten beiseitelegen, statt sie beim nächsten Speichern zu überschreiben.
            let backup = file.appendingPathExtension("defekt")
            try? FileManager.default.removeItem(at: backup)
            try? FileManager.default.moveItem(at: file, to: backup)
            return GiftRound()
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(
                at: file.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try JSONEncoder().encode(round).write(to: file, options: .atomic)
        } catch {
            logger.error("Runde nicht gesichert: \(error.localizedDescription)")
        }
    }
}
