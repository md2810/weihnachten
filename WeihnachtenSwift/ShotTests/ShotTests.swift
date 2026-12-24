import XCTest

/// Spielt den Heiligabend einmal durch und legt von jedem Bildschirm ein Bild ab.
@MainActor
final class ShotTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws {
        continueAfterFailure = false
    }

    func testEvening() {
        play(prefix: "normal")
    }

    func testEveningWithLargestText() {
        app.launchArguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        play(prefix: "gross")
    }

    private func play(prefix: String) {
        // Jeder Lauf beginnt mit einer frischen Installation, siehe Workflow.
        app.launch()
        removeEveryone()
        XCTAssertTrue(app.staticTexts["Wer packt aus?"].waitForExistence(timeout: 20))
        shot("\(prefix)-1-leer")

        add("Anna", gifts: "2", shotName: "\(prefix)-2-neu")
        add("Maximilian", gifts: "1")
        XCTAssertTrue(app.staticTexts["Noch 3 Geschenke"].waitForExistence(timeout: 5))
        shot("\(prefix)-3-liste")

        app.steppers.firstMatch.buttons.element(boundBy: 1).tap()
        XCTAssertTrue(app.staticTexts["Noch 4 Geschenke"].waitForExistence(timeout: 5))

        // Zurücklegen darf nichts abziehen.
        app.buttons["Geschenk ziehen"].tap()
        let putBack = app.buttons["Zurücklegen"]
        XCTAssertTrue(putBack.waitForExistence(timeout: 10))
        sleep(3)
        shot("\(prefix)-4-ziehung")
        putBack.tap()
        XCTAssertTrue(app.staticTexts["Noch 4 Geschenke"].waitForExistence(timeout: 5))

        // Vier Ziehungen leeren den Lostopf genau.
        for left in [3, 2, 1, 0] {
            app.buttons["Geschenk ziehen"].tap()
            let done = app.buttons["Fertig"]
            XCTAssertTrue(done.waitForExistence(timeout: 10))
            done.tap()
            let summary = switch left {
            case 0: "Alles ausgepackt. Frohe Weihnachten!"
            case 1: "Noch 1 Geschenk"
            default: "Noch \(left) Geschenke"
            }
            XCTAssertTrue(app.staticTexts[summary].waitForExistence(timeout: 5), "Es fehlt: \(summary)")
        }
        XCTAssertFalse(app.buttons["Geschenk ziehen"].isEnabled)
        shot("\(prefix)-5-ausgepackt")

        // Die Runde übersteht einen Neustart.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.staticTexts["Alles ausgepackt. Frohe Weihnachten!"].waitForExistence(timeout: 20))
        removeEveryone()
    }

    private func add(_ name: String, gifts: String, shotName: String? = nil) {
        app.navigationBars.buttons["Person hinzufügen"].tap()
        let nameField = app.textFields["Name"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 5))
        nameField.tap()
        nameField.typeText(name)
        let giftsField = app.textFields["Anzahl Geschenke"]
        giftsField.tap()
        giftsField.typeText(gifts)
        if let shotName { shot(shotName) }
        app.buttons["Hinzufügen"].tap()
        XCTAssertTrue(nameField.waitForNonExistence(timeout: 5))
    }

    private func removeEveryone() {
        while app.steppers.firstMatch.waitForExistence(timeout: 3) {
            let count = app.steppers.count
            app.cells.firstMatch.swipeLeft()
            app.buttons["Entfernen"].firstMatch.tap()
            let gone = XCTNSPredicateExpectation(
                predicate: NSPredicate { [app] _, _ in app.steppers.count < count }, object: nil)
            wait(for: [gone], timeout: 5)
        }
    }

    private func shot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
