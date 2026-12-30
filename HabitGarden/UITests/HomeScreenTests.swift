import XCTest

/// Does what a person does: adds the real widget to the Home Screen, taps Done, then undoes it.
final class HomeScreenTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func testSmall() throws { try tapDone("small", swipes: 0) }
    func testMedium() throws { try tapDone("medium", swipes: 1) }
    func testLarge() throws { try tapDone("large", swipes: 2) }
    func testExtraLarge() throws { try tapDone("xl", swipes: 3) }

    /// Ends as it began, with today not done, so each size starts from a seed.
    private func tapDone(_ name: String, swipes: Int) throws {
        app.launch() // iOS lists a widget once its app has been opened
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        try addWidget(name, swipes: swipes)
        try tap("Done today", "\(name)-1-on-home")
        try tap("Done for today", "\(name)-2-done")
        try need(home.buttons["Done today"].firstMatch, "\(name)-3-undone", "the second tap did not undo the first")
        snap("\(name)-3-undone")
    }

    private func tap(_ label: String, _ step: String) throws {
        let buttons = home.buttons.matching(NSPredicate(format: "label == %@", label))
        try need(buttons.firstMatch, step, "no \(label) button")
        sleep(2)
        snap(step)
        try XCTUnwrap(buttons.allElementsBoundByIndex.first { $0.isHittable }, "\(step): \(label) is not on show").tap()
    }

    private func addWidget(_ name: String, swipes: Int) throws {
        home.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        let edit = home.buttons["Edit"].firstMatch
        try need(edit, "\(name)-0-edit", "no Edit button")
        edit.tap()
        let add = home.buttons["Add Widget"].firstMatch
        try need(add, "\(name)-0-menu", "no Add Widget choice")
        add.tap()
        let search = home.searchFields.firstMatch
        try need(search, "\(name)-0-gallery", "no widget gallery")
        search.tap()
        search.typeText("Habit Garden")
        sleep(2)
        let result = home.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Habit Garden'"))
            .allElementsBoundByIndex.last { $0.isHittable && $0.frame.minY > search.frame.maxY }
        snap("\(name)-0-search")
        dump(home, "\(name)-0-search")
        try XCTUnwrap(result, "Habit Garden is not in the gallery").tap()
        sleep(2)
        for _ in 0..<swipes { home.swipeLeft(); sleep(1) }
        let place = home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        try need(place, "\(name)-0-size", "no Add Widget button")
        snap("\(name)-0-size")
        place.tap()
        sleep(2)
        if home.buttons["Done"].firstMatch.exists { home.buttons["Done"].firstMatch.tap() } else { XCUIDevice.shared.press(.home) }
        sleep(4)
    }

    private func need(_ element: XCUIElement, _ step: String, _ message: String) throws {
        if element.waitForExistence(timeout: 12) { return }
        snap(step)
        dump(home, step)
        XCTFail("\(step): \(message)")
        throw XCTSkip(message)
    }

    private var folder: URL? { ProcessInfo.processInfo.environment["SHOTS_DIR"].map { URL(fileURLWithPath: $0) } }
    private func snap(_ name: String) {
        guard let folder else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("home-\(name).png"))
    }
    private func dump(_ a: XCUIApplication, _ name: String) {
        guard let folder else { return }
        try? a.debugDescription.write(to: folder.appendingPathComponent("home-\(name).txt"), atomically: true, encoding: .utf8)
    }
}
