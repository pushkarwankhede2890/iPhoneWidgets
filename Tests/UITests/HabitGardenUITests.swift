import XCTest

/// Adds the real widget to the Home Screen, taps Done, then undoes it.
final class HabitGardenUITests: HomeScreenCase {
    func testSmall() throws { try tapDone("small", size: 0) }
    func testMedium() throws { try tapDone("medium", size: 1) }
    func testLarge() throws { try tapDone("large", size: 2) }
    func testExtraLarge() throws { try tapDone("xl", size: 3) }

    /// Ends as it began, with today not done, so each size starts from a seed.
    private func tapDone(_ sizeName: String, size: Int) throws {
        let name = "garden-\(sizeName)"
        try addWidget("Habit Garden", name, size: size)
        try tap(["Done today"], "\(name)-1-on-home")
        try tap(["Done for today"], "\(name)-2-done")
        try need(buttons(["Done today"]).firstMatch, "\(name)-3-undone", "the second tap did not undo the first")
        snap("\(name)-3-undone")
    }
}
