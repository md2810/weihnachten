import XCTest

/// Spielt einen Abend einmal durch und legt von jedem Bildschirm ein Bild ab.
@MainActor
final class ShotTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testEnglish() {
        launchArguments(language: "en", region: "en_US")
        play(.english, prefix: "en")
    }

    /// Deutsch hat die längeren Wörter und ist mit der größten Schrift der härteste Fall.
    func testGermanWithLargestText() {
        launchArguments(language: "de", region: "de_DE")
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        play(.german, prefix: "de-gross")
    }

    private func launchArguments(language: String, region: String) {
        app.launchArguments += ["-AppleLanguages", "(\(language))", "-AppleLocale", region]
    }

    private struct Texts {
        let empty, addPerson, name, number, add, draw, putBack, done, remove, finished: String
        let left: (Int) -> String

        static let english = Texts(
            empty: "Who’s Unwrapping?", addPerson: "Add Person", name: "Name", number: "Number of Presents",
            add: "Add", draw: "Draw a Present", putBack: "Put Back", done: "Done", remove: "Remove",
            finished: "All unwrapped", left: { $0 == 1 ? "1 present left" : "\($0) presents left" }
        )
        static let german = Texts(
            empty: "Wer packt aus?", addPerson: "Person hinzufügen", name: "Name", number: "Anzahl Geschenke",
            add: "Hinzufügen", draw: "Geschenk ziehen", putBack: "Zurücklegen", done: "Fertig", remove: "Entfernen",
            finished: "Alles ausgepackt", left: { $0 == 1 ? "Noch 1 Geschenk" : "Noch \($0) Geschenke" }
        )
    }

    private var texts = Texts.english

    private func play(_ language: Texts, prefix: String) {
        texts = language
        // Jeder Lauf beginnt mit einer frischen Installation, siehe Workflow.
        app.launch()
        removeEveryone()
        XCTAssertTrue(app.staticTexts[texts.empty].waitForExistence(timeout: 60))
        shot("\(prefix)-1-leer")

        add("Anna", gifts: "2", shotName: "\(prefix)-2-neu")
        add("Maximilian", gifts: "1")
        XCTAssertTrue(app.staticTexts[texts.left(3)].waitForExistence(timeout: 30))
        shot("\(prefix)-3-liste")

        app.steppers.firstMatch.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.staticTexts[texts.left(4)].waitForExistence(timeout: 30))

        // Zurücklegen darf nichts abziehen.
        app.buttons[texts.draw].tap()
        let putBack = app.buttons[texts.putBack]
        XCTAssertTrue(putBack.waitForExistence(timeout: 30))
        sleep(3)
        shot("\(prefix)-4-ziehung")
        putBack.tap()
        XCTAssertTrue(app.staticTexts[texts.left(4)].waitForExistence(timeout: 30))

        // Vier Ziehungen leeren den Lostopf genau.
        for left in [3, 2, 1, 0] {
            app.buttons[texts.draw].tap()
            let done = app.buttons[texts.done]
            XCTAssertTrue(done.waitForExistence(timeout: 30))
            done.tap()
            let summary = left == 0 ? texts.finished : texts.left(left)
            XCTAssertTrue(app.staticTexts[summary].firstMatch.waitForExistence(timeout: 30), "Es fehlt: \(summary)")
        }
        XCTAssertFalse(app.buttons[texts.draw].isEnabled)
        shot("\(prefix)-5-ausgepackt")

        // Die Runde übersteht einen Neustart.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts[texts.finished].firstMatch.waitForExistence(timeout: 60))
        removeEveryone()
    }

    private func add(_ name: String, gifts: String, shotName: String? = nil) {
        app.navigationBars.buttons[texts.addPerson].tap()
        let nameField = app.textFields[texts.name]
        XCTAssertTrue(nameField.waitForExistence(timeout: 30))
        nameField.tap()
        nameField.typeText(name)
        let giftsField = app.textFields[texts.number]
        giftsField.tap()
        giftsField.typeText(gifts)
        if let shotName { shot(shotName) }
        app.buttons[texts.add].tap()
        XCTAssertTrue(nameField.waitForNonExistence(timeout: 30))
    }

    private func removeEveryone() {
        while app.steppers.firstMatch.waitForExistence(timeout: 3) {
            let count = app.steppers.count
            app.cells.firstMatch.swipeLeft()
            app.buttons[texts.remove].firstMatch.tap()
            let gone = XCTNSPredicateExpectation(
                predicate: NSPredicate { [app] _, _ in app.steppers.count < count }, object: nil)
            wait(for: [gone], timeout: 30)
        }
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
