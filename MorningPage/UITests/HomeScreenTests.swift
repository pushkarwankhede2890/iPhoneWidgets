import XCTest

/// Slow, so it runs only for commits marked [taps]. Does what a person does: adds the real widget to the Home Screen, prints an edition and taps the story.
final class HomeScreenTests: XCTestCase {
    private let home = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let app = XCUIApplication()

    override func setUp() { continueAfterFailure = true }

    func testSmall() throws { try tapStories("small", swipes: 0, height: 100...200, width: 100...200, ["story": CGVector(dx: 0.5, dy: 0.45)]) }
    func testMedium() throws { try tapStories("medium", swipes: 1, height: 100...200, width: 300...400, ["story": CGVector(dx: 0.5, dy: 0.5)]) }
    func testLarge() throws { try tapStories("large", swipes: 2, height: 300...450, width: 300...400, fullPage) }
    func testExtraLarge() throws { try tapStories("xl", swipes: 3, height: 451...700, width: 300...400, fullPage) }

    private let fullPage = ["lead": CGVector(dx: 0.4, dy: 0.28), "business": CGVector(dx: 0.25, dy: 0.6), "markets": CGVector(dx: 0.75, dy: 0.6)]

    private func tapStories(_ name: String, swipes: Int, height: ClosedRange<CGFloat>, width: ClosedRange<CGFloat>,
                            _ spots: [String: CGVector]) throws {
        app.launch() // iOS lists a widget once its app has been opened
        sleep(2)
        XCUIDevice.shared.press(.home)
        sleep(2)
        try addWidget(name, swipes: swipes)
        let refresh = home.buttons.matching(NSPredicate(format: "label IN {'New edition', 'Refresh failed. Try again'}"))
        try need(refresh.firstMatch, "\(name)-1-on-home", "the widget is not on the Home Screen")
        try XCTUnwrap(refresh.allElementsBoundByIndex.first { $0.isHittable }, "no refresh button on show").tap()
        sleep(30)
        snap("\(name)-2-edition")
        dump(home, "\(name)-2-edition")

        for (story, spot) in spots.sorted(by: { $0.key < $1.key }) {
            app.terminate()
            sleep(1)
            let widget = home.icons.allElementsBoundByIndex.first {
                height.contains($0.frame.height) && width.contains($0.frame.width) && $0.isHittable
            }
            try XCTUnwrap(widget, "\(name): no widget to tap").coordinate(withNormalizedOffset: spot).tap()
            let page = app.webViews.firstMatch.waitForExistence(timeout: 60)
            sleep(8)
            snap("\(name)-3-\(story)")
            dump(app, "\(name)-3-\(story)")
            XCTAssertTrue(page, "\(name) \(story): the article did not open")
            // Each section has its own publishers, so the address shows whether it is the right story.
            let sites = ["business": ["business-standard", "news.google", "livemint"], "markets": ["economictimes", "livemint"]]
            func showing(_ names: [String]) -> Bool {
                names.contains { n in
                    app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ OR value CONTAINS[c] %@", n, n)).firstMatch.exists
                }
            }
            if let own = sites[story] { XCTAssertTrue(showing(own), "\(name) \(story): opened a different story") }
            if story == "lead" { XCTAssertFalse(showing(["business-standard", "news.google", "economictimes", "livemint"]), "\(name) lead: opened a different story") }
            XCUIDevice.shared.press(.home)
            sleep(2)
        }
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
