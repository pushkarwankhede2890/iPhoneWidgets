import XCTest

/// What the Home Screen tests share: adding a widget from the gallery, tapping it and taking pictures.
class HomeScreenCase: XCTestCase {
    let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func buttons(_ labels: [String]) -> XCUIElementQuery { home.buttons.matching(NSPredicate(format: "label IN %@", labels)) }

    func tap(_ labels: [String], _ step: String) throws {
        try need(buttons(labels).firstMatch, step, "no \(labels[0]) button")
        sleep(2)
        snap(step)
        try XCTUnwrap(buttons(labels).allElementsBoundByIndex.first { $0.isHittable }, "\(step): \(labels[0]) is not on show").tap()
    }

    func addWidget(_ widget: String, _ name: String, size: Int) throws {
        app.launch() // iOS lists a widget once its app has been opened
        sleep(3)
        snap("\(name)-0-app")
        XCUIDevice.shared.press(.home)
        sleep(2)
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
        search.typeText("My Widgets")
        sleep(2)
        let result = home.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'My Widgets'"))
            .allElementsBoundByIndex.last { $0.isHittable && $0.frame.minY > search.frame.maxY }
        snap("\(name)-0-search")
        dump(home, "\(name)-0-search")
        try XCTUnwrap(result, "My Widgets is not in the gallery").tap()
        sleep(2)
        // iOS decides the order of the three. The first page with the right title is the small size, and the larger ones follow.
        let width = home.frame.width
        func onShow() -> Bool {
            home.staticTexts.matching(NSPredicate(format: "label == %@", widget)).allElementsBoundByIndex
                .contains { $0.frame.width > 0 && $0.frame.minX >= 0 && $0.frame.maxX <= width }
        }
        for _ in 0..<12 where !onShow() { home.swipeLeft(); sleep(1) }
        dump(home, "\(name)-0-first-size")
        XCTAssertTrue(onShow(), "\(widget) is not among the widgets of My Widgets")
        for _ in 0..<size { home.swipeLeft(); sleep(1) }
        snap("\(name)-0-size")
        let place = home.buttons.matching(NSPredicate(format: "label CONTAINS 'Add Widget'")).firstMatch
        try need(place, "\(name)-0-place", "no Add Widget button")
        place.tap()
        sleep(2)
        if home.buttons["Done"].firstMatch.exists { home.buttons["Done"].firstMatch.tap() } else { XCUIDevice.shared.press(.home) }
        sleep(4)
    }

    func need(_ element: XCUIElement, _ step: String, _ message: String) throws {
        if element.waitForExistence(timeout: 12) { return }
        snap(step)
        dump(home, step)
        XCTFail("\(step): \(message)")
        throw XCTSkip(message)
    }

    private var folder: URL? { ProcessInfo.processInfo.environment["SHOTS_DIR"].map { URL(fileURLWithPath: $0) } }
    func snap(_ name: String) {
        guard let folder else { return }
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: folder.appendingPathComponent("home-\(name).png"))
    }
    func dump(_ a: XCUIApplication, _ name: String) {
        guard let folder else { return }
        try? a.debugDescription.write(to: folder.appendingPathComponent("home-\(name).txt"), atomically: true, encoding: .utf8)
    }
}
