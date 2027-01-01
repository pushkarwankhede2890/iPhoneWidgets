import XCTest

/// Adds the real widget to the Home Screen and studies the cards.
final class FlipCardTutorUITests: HomeScreenCase {
    func testSmall() throws { try study("small", size: 0) }
    func testMedium() throws { try study("medium", size: 1) }
    func testLarge() throws { try study("large", size: 2) }

    /// The sizes share their cards, so the first test learns today's words and the others review them.
    private func study(_ sizeName: String, size: Int) throws {
        let name = "cards-\(sizeName)"
        try addWidget("Flip Card Tutor", name, size: size)
        if !buttons(["Flip"]).firstMatch.waitForExistence(timeout: 12) { try tap(["Review"], "\(name)-1-review") }
        try tap(["Flip"], "\(name)-2-front")
        try tap(["Again"], "\(name)-3-back")
        for n in 1...5 {
            try tap(["Flip"], "\(name)-4-front\(n)")
            try tap(["Got it"], "\(name)-4-back\(n)")
        }
        try need(buttons(["Review"]).firstMatch, "\(name)-5-done", "five Got its did not finish the cards")
        snap("\(name)-5-done")
    }
}
