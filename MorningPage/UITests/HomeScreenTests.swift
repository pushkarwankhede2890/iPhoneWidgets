import XCTest

/// Does what a person does: adds the real widget to the Home Screen, prints an edition and taps the story.
final class HomeScreenTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    func testSmall() throws { try tapStory("small", swipes: 0, at: CGVector(dx: 0.5, dy: 0.5)) }
    func testMedium() throws { try tapStory("medium", swipes: 1, at: CGVector(dx: 0.5, dy: 0.5)) }
    func testLargeLead() throws { try tapStory("large", swipes: 2, at: CGVector(dx: 0.5, dy: 0.35)) }

    private func tapStory(_ name: String, swipes: Int, at spot: CGVector) throws {
        app.launch() // iOS lists a widget once its app has been opened
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        try addWidget(name, swipes: swipes)

        let refresh = home.buttons.matching(NSPredicate(format: "label IN {'New edition', 'Refresh failed. Try again'}")).firstMatch
        try need(refresh, "\(name)-1-on-home", "the widget is not on the Home Screen")
        refresh.tap()
        sleep(25)
        snap("\(name)-2-edition")

        let widget = home.icons.matching(NSPredicate(format: "label CONTAINS 'Morning Page' AND value != ''")).allElementsBoundByIndex
            .max { $0.frame.height < $1.frame.height }
        let target = try XCTUnwrap(widget, "no widget to tap")
        target.coordinate(withNormalizedOffset: spot).tap()
        let opened = app.wait(for: .runningForeground, timeout: 20)
        let page = app.webViews.firstMatch.waitForExistence(timeout: 20)
        sleep(3)
        snap("\(name)-3-after-tap")
        dump(app, "\(name)-3-after-tap")
        XCTAssertTrue(opened, "\(name): the app did not open")
        XCTAssertTrue(page, "\(name): the app opened without the article")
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
        search.typeText("Morning Page")
        sleep(2)
        let result = home.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Morning Page'"))
            .allElementsBoundByIndex.last { $0.isHittable && $0.frame.minY > search.frame.maxY }
        snap("\(name)-0-search")
        dump(home, "\(name)-0-search")
        try XCTUnwrap(result, "Morning Page is not in the gallery").tap()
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
