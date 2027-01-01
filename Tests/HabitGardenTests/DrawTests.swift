import SwiftUI
import XCTest

final class DrawTests: XCTestCase {
    /// Draws every size, light and dark, to PNG files that the build uploads.
    @MainActor func testDrawGarden() async throws {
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
        let screens: [(String, [GardenSize: CGSize])] = [
            ("", [.small: .init(width: 158, height: 158), .medium: .init(width: 338, height: 158),
                  .large: .init(width: 338, height: 354), .extraLarge: .init(width: 338, height: 550)]),
            ("compact-", [.small: .init(width: 148, height: 148), .medium: .init(width: 321, height: 148),
                          .large: .init(width: 321, height: 324)])]
        func entry(_ hour: Int, _ count: Int, ago: Int) -> GardenEntry {
            let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date())!
            let last = Day.number(date) - ago
            return GardenEntry(date: date, garden: Garden(days: Array(last - count + 1..<last + 1)))
        }
        let states = [("0-seed", entry(7, 0, ago: 1)), ("1-sprout", entry(12, 1, ago: 0)), ("2-day6", entry(12, 6, ago: 1)),
                      ("3-evening", entry(18, 9, ago: 0)), ("4-missed", entry(12, 10, ago: 3)), ("5-night", entry(22, 12, ago: 0)),
                      ("6-bloom", entry(12, 14, ago: 0)), ("7-bloom-later", entry(12, 14, ago: 2))]
        var drawn = Set<Data>()
        for style in [UIUserInterfaceStyle.light, .dark] {
            for (prefix, sizes) in screens {
                for size in GardenSize.allCases where sizes[size] != nil {
                    for (name, entry) in states {
                        let host = UIHostingController(rootView: GardenView(size: size, entry: entry).background(Palette.panel))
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
