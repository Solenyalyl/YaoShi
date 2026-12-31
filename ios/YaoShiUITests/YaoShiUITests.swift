import XCTest

final class YaoShiUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-uiTest", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
    }

    private func button(_ id: String) -> XCUIElement {
        let item = app.buttons[id].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 8), "Missing button \(id) in \(app.debugDescription)")
        return item
    }

    private func enter(_ text: String, id: String) {
        let field = app.textFields[id].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "Missing \(id)")
        field.tap()
        field.typeText(text)
    }

    func testReminderSettingsAndHistory() {
        button("settings").tap()
        button("closeSettings").tap()
        button("history").tap()
        button("closeHistory").tap()
        button("addReminder").tap()
        button("chooseTime").tap()
        button("acceptTime").tap()
        enter("A", id: "medicine")
        button("saveReminder").tap()
        button("tab-全部计划").tap()
        button("plan-A").tap()
        button("cancelPlan").tap()
        XCTAssertTrue(button("addReminder").exists)
    }

    func testCrossOnlyOnePillAndRestore() {
        button("tab-剩余药量").tap()
        button("addBoard").tap()
        button("quantity-12").tap()
        enter("P", id: "boardName")
        button("saveBoard").tap()
        let pill = button("pill-P-2")
        XCTAssertEqual(pill.value as? String, "未划掉")
        pill.tap()
        XCTAssertEqual(button("pill-P-2").value as? String, "已划掉")
        button("pill-P-2").tap()
        XCTAssertEqual(button("pill-P-2").value as? String, "未划掉")
        let start = button("pill-P-1").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        let finish = button("pill-P-3").coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.08, thenDragTo: finish)
        XCTAssertEqual(button("pill-P-1").value as? String, "已划掉")
        XCTAssertEqual(button("pill-P-2").value as? String, "未划掉")
        XCTAssertEqual(button("pill-P-3").value as? String, "未划掉")
        button("下一板").tap()
        button("pill-P-11").tap()
        XCTAssertEqual(button("pill-P-11").value as? String, "已划掉")
        button("上一板").tap()
        XCTAssertEqual(button("pill-P-1").value as? String, "已划掉")
    }

    func testRecordingDoesNotChangeStock() {
        app.terminate()
        app.launchArguments = ["-demo"]
        app.launch()
        let due = app.buttons["dose-药品 C"].firstMatch
        XCTAssertTrue(due.waitForExistence(timeout: 6))
        // The sample contains three due records. Pick the first one still awaiting confirmation.
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'dose-' AND label CONTAINS '待确认'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 4))
        row.tap()
        button("confirmDose").tap()
        button("tab-剩余药量").tap()
        XCTAssertEqual(button("pill-药品 A-1").value as? String, "已划掉")
        XCTAssertEqual(button("pill-药品 A-3").value as? String, "未划掉")
    }
}
