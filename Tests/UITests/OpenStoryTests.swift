import XCTest

final class OpenStoryTests: XCTestCase {
    /// Opens stories the way a widget tap does: once with the app closed, once with it already showing a story.
    func testTappingAStoryOpensItsSource() throws {
        let app = XCUIApplication()
        app.launch() // the first start after installing is slow on the test machine
        app.terminate()
        app.open(URL(string: "morningpage://open?u=https://www.iana.org/help/example-domains?a%3D1%26b%3D2")!)
        try check(app, shows: "Example Domains", "story-app-closed")
        app.open(URL(string: "morningpage://open?u=https://example.com/")!)
        try check(app, shows: "documentation examples", "story-app-open")
    }

    private func check(_ app: XCUIApplication, shows text: String, _ name: String) throws {
        let found = app.webViews.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch.waitForExistence(timeout: 40)
        if let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"] {
            try XCUIScreen.main.screenshot().pngRepresentation
                .write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(name).png"))
        }
        XCTAssertTrue(found, "\(name): the article did not appear")
    }
}
