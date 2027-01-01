import XCTest

/// Adds the real widget to the Home Screen, prints an edition and taps the stories.
final class MorningPageUITests: HomeScreenCase {
    func testSmall() throws { try tapStories("small", size: 0, ["story": CGVector(dx: 0.5, dy: 0.45)]) }
    func testMedium() throws { try tapStories("medium", size: 1, ["story": CGVector(dx: 0.5, dy: 0.5)]) }
    func testLarge() throws { try tapStories("large", size: 2, fullPage) }
    func testExtraLarge() throws { try tapStories("xl", size: 3, fullPage) }

    private let fullPage = ["lead": CGVector(dx: 0.4, dy: 0.28), "business": CGVector(dx: 0.25, dy: 0.6), "markets": CGVector(dx: 0.75, dy: 0.6)]
    private let arrow = ["New edition", "Refresh failed. Try again"]

    private func tapStories(_ sizeName: String, size: Int, _ spots: [String: CGVector]) throws {
        continueAfterFailure = true
        let name = "paper-\(sizeName)"
        try addWidget("The Morning Page", name, size: size)
        try tap(arrow, "\(name)-1-on-home")
        sleep(30)
        snap("\(name)-2-edition")
        dump(home, "\(name)-2-edition")

        for (story, spot) in spots.sorted(by: { $0.key < $1.key }) {
            app.terminate()
            sleep(1)
            try widgetOnShow(name).coordinate(withNormalizedOffset: spot).tap()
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

    /// Other widgets can be on show too, so this finds the one around the refresh arrow.
    private func widgetOnShow(_ name: String) throws -> XCUIElement {
        let spot = try XCTUnwrap(buttons(arrow).allElementsBoundByIndex.first { $0.isHittable }, "\(name): no refresh button on show").frame
        let widget = home.icons.allElementsBoundByIndex.first {
            $0.frame.height > 100 && $0.frame.contains(CGPoint(x: spot.midX, y: spot.midY))
        }
        return try XCTUnwrap(widget, "\(name): no widget to tap")
    }
}
