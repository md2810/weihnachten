import Foundation
import Testing
@testable import GiftCore

struct SplitMix64: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

@Suite struct GiftRoundTests {
    let anna = Person(name: "Anna", gifts: 3)
    let ben = Person(name: "Ben", gifts: 1)
    let cleo = Person(name: "Cleo", gifts: 0)

    @Test func emptyOrFinishedRoundDrawsNothing() {
        var empty = GiftRound()
        let result1 = empty.draw()
        #expect(result1 == nil)
        // Hier ist die Flutter-Version abgestürzt: nextInt(0).
        var finished = GiftRound(people: [cleo])
        let result2 = finished.draw()
        #expect(result2 == nil)
        #expect(finished.totalGifts == 0)
    }

    @Test func chanceFollowsNumberOfGifts() {
        var generator = SplitMix64(state: 2412)
        let round = GiftRound(people: [cleo, anna, ben])
        var hits: [UUID: Int] = [:]
        for _ in 0..<20_000 {
            var copy = round
            hits[copy.draw(using: &generator)!.personID, default: 0] += 1
        }
        #expect(hits[cleo.id] == nil)
        #expect(abs(Double(hits[anna.id]!) / 20_000 - 0.75) < 0.02)
        #expect(abs(Double(hits[ben.id]!) / 20_000 - 0.25) < 0.02)
    }

    @Test func everyDrawUsesExactlyOneGiftUntilNoneAreLeft() {
        var round = GiftRound(people: [anna, ben, cleo])
        var drawn: [UUID: Int] = [:]
        for expected in stride(from: 3, through: 0, by: -1) {
            let draw = round.draw()!
            drawn[draw.personID, default: 0] += 1
            #expect(draw.giftsLeftInTotal == expected)
            #expect(round.totalGifts == expected)
            #expect(round.people.first { $0.id == draw.personID }?.gifts == draw.giftsLeftForPerson)
        }
        #expect(drawn == [anna.id: 3, ben.id: 1])
        let result3 = round.draw()
        #expect(result3 == nil)
    }

    @Test func puttingBackRestoresTheRound() {
        let original = GiftRound(people: [anna, ben])
        var round = original
        round.putBack(round.draw()!)
        #expect(round == original)

        let draw = round.draw()!
        round.remove(draw.personID)
        let afterRemoval = round
        round.putBack(draw)
        #expect(round == afterRemoval)
    }

    @Test func reelEndsOnTheWinnerWithoutRepeats() {
        var generator = SplitMix64(state: 7)
        for _ in 0..<200 {
            var round = GiftRound(people: [anna, ben, cleo])
            let draw = round.draw(using: &generator)!
            #expect(draw.reel.last == draw.name)
            #expect(!draw.reel.contains("Cleo"))
            #expect(zip(draw.reel, draw.reel.dropFirst()).allSatisfy { $0 != $1 })
        }
        var single = GiftRound(people: [anna])
        let result4 = single.draw()
        #expect(result4?.reel == ["Anna"])
        // Namensvettern dürfen den Durchlauf nicht blockieren.
        var twins = GiftRound(people: [anna, Person(name: "Anna", gifts: 2)])
        let result5 = twins.draw()
        #expect(result5?.reel == ["Anna"])
    }

    @Test func addingValidatesInput() {
        var round = GiftRound()
        let result6 = round.add(name: "  Oma Inge \n", gifts: 2)
        #expect(result6)
        #expect(round.people.first?.name == "Oma Inge")
        let result7 = round.add(name: "   ", gifts: 2)
        #expect(!result7)
        let result8 = round.add(name: "Opa", gifts: 0)
        #expect(!result8)
        let result9 = round.add(name: "Opa", gifts: 1_000)
        #expect(!result9)
        #expect(round.people.count == 1)
    }

    @Test func editingTargetsTheRightPersonDespiteEqualNames() {
        let other = Person(name: "Anna", gifts: 5)
        var round = GiftRound(people: [anna, other])
        let result10 = round.update(other.id, name: "Anna K.", gifts: 0)
        #expect(result10)
        #expect(round.people == [anna, Person(id: other.id, name: "Anna K.", gifts: 0)])
        let result11 = round.update(other.id, name: " ", gifts: 1)
        #expect(!result11)
        round.setGifts(-4, for: anna.id)
        #expect(round.people[0].gifts == 0)
        round.setGifts(5_000, for: anna.id)
        #expect(round.people[0].gifts == 999)
    }

    @Test func movingMatchesListSemantics() {
        var round = GiftRound(people: [anna, ben, cleo])
        round.move(from: IndexSet(integer: 0), to: 3)
        #expect(round.people.map(\.name) == ["Ben", "Cleo", "Anna"])
        round.move(from: IndexSet(integer: 2), to: 0)
        #expect(round.people.map(\.name) == ["Anna", "Ben", "Cleo"])
        round.move(from: IndexSet([0, 2]), to: 2)
        #expect(round.people.map(\.name) == ["Ben", "Anna", "Cleo"])
    }

    @Test func roundSurvivesSavingAndLoading() throws {
        let round = GiftRound(people: [anna, ben, cleo])
        let data = try JSONEncoder().encode(round)
        #expect(try JSONDecoder().decode(GiftRound.self, from: data) == round)
    }
}
