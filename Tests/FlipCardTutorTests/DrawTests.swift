import SwiftUI
import XCTest

final class DrawTests: XCTestCase {
    /// Draws every size, light and dark, to PNG files that the build uploads.
    @MainActor func testDrawCards() async throws {
        guard let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"] else { throw XCTSkip("No SHOTS_DIR") }
        // Views only draw inside the test app's on-screen window, so wait for it.
        var found: UIView?
        for _ in 0..<50 where found == nil {
            found = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                .flatMap(\.windows).first { $0.rootViewController != nil }
            if found == nil { try await Task.sleep(for: .milliseconds(100)) }
        }
        let screen = try XCTUnwrap(found, "The test app never showed a window")
        // The usual iPhone sizes, then the smallest ones.
        let screens: [(String, [CardSize: CGSize])] = [
            ("", [.small: .init(width: 158, height: 158), .medium: .init(width: 338, height: 158), .large: .init(width: 338, height: 354)]),
            ("compact-", [.small: .init(width: 148, height: 148), .medium: .init(width: 321, height: 148), .large: .init(width: 321, height: 324)])]

        let now = Date(), today = Day.number(now)
        func study(_ level: Int, _ steps: (inout Tutor) -> Void = { _ in }) -> Tutor {
            var t = Tutor()
            t.deal(on: today, from: [])
            t.fill(with: Starters.levels[level - 1])
            steps(&t)
            return t
        }
        let gotIt: (inout Tutor) -> Void = { $0.gotIt($0.current!.word, on: today) }
        var starter = Tutor()
        starter.deal(on: today, from: Starters.levels)
        let finished = study(6) { t in for _ in 0..<5 { gotIt(&t) } }
        var review = finished
        review.startReview()
        let states: [(String, CardEntry)] = [
            ("0-front", CardEntry(date: now, tutor: study(6))),
            ("1-back", CardEntry(date: now, tutor: study(6) { $0.flip("Meticulous") })),
            ("2-third", CardEntry(date: now, tutor: study(8) { gotIt(&$0); gotIt(&$0) })),
            ("3-long-back", CardEntry(date: now, tutor: study(10) { t in for _ in 0..<4 { gotIt(&t) }; t.flip("Quintessential") })),
            ("4-starter", CardEntry(date: now, tutor: starter, hasKey: false)),
            ("5-problem", CardEntry(date: now, tutor: starter, problem: "AI key refused (401)")),
            ("6-done", CardEntry(date: now, tutor: finished)),
            ("7-review", CardEntry(date: now, tutor: review)),
            ("8-new-words", CardEntry(date: now.addingTimeInterval(86_400), tutor: finished)),
        ]
        var drawn = Set<Data>()
        for style in [UIUserInterfaceStyle.light, .dark] {
            for (prefix, sizes) in screens {
                for size in CardSize.allCases {
                    for (name, entry) in states where !(size == .small && name == "5-problem") { // small has no room for the note
                        let host = UIHostingController(rootView: CardView(size: size, entry: entry).background(Palette.desk))
                        host.safeAreaRegions = []
                        host.overrideUserInterfaceStyle = style
                        host.view.frame = CGRect(origin: .zero, size: sizes[size]!)
                        screen.addSubview(host.view)
                        host.view.layoutIfNeeded()
                        try await Task.sleep(for: .milliseconds(200))
                        let png = UIGraphicsImageRenderer(bounds: host.view.bounds).pngData { _ in
                            XCTAssertTrue(host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true))
                        }
                        host.view.removeFromSuperview()
                        XCTAssertTrue(drawn.insert(png).inserted, "\(size) \(name) looks the same as another state, so it is probably blank")
                        try png.write(to: URL(fileURLWithPath: dir)
                            .appendingPathComponent("\(prefix)\(size.rawValue)-\(name)-\(style == .dark ? "dark" : "light").png"))
                    }
                }
            }
        }
    }
}
