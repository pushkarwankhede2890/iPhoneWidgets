import SwiftUI
import XCTest

final class MorningPageTests: XCTestCase {
    private var india: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        return c
    }
    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        india.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    func testSixOClock() {
        XCTAssertEqual(Schedule.next(after: at(15, 5, 59), calendar: india), at(15, 6))
        XCTAssertEqual(Schedule.next(after: at(15, 6), calendar: india), at(16, 6))
        XCTAssertEqual(Schedule.last(before: at(15, 5, 59), calendar: india), at(14, 6))
        XCTAssertEqual(Schedule.last(before: at(15, 6), calendar: india), at(15, 6))
        XCTAssertTrue(Schedule.isNight(at(15, 5), calendar: india))
        XCTAssertFalse(Schedule.isNight(at(15, 6), calendar: india))
        XCTAssertTrue(Schedule.isNight(at(15, 19), calendar: india))
    }

    func testWhenAnEditionIsDue() {
        XCTAssertFalse(Schedule.isDue(edition: nil, addedAt: at(15, 15), now: at(15, 16), calendar: india), "quiet until 6")
        XCTAssertTrue(Schedule.isDue(edition: nil, addedAt: at(15, 15), now: at(16, 6), calendar: india))
        let old = Edition(printedAt: at(15, 6), stories: [])
        XCTAssertFalse(Schedule.isDue(edition: old, addedAt: at(1, 1), now: at(16, 5, 59), calendar: india))
        XCTAssertTrue(Schedule.isDue(edition: old, addedAt: at(1, 1), now: at(16, 6), calendar: india))
    }

    func testStampAndDateline() {
        XCTAssertEqual(Schedule.stamp(now: at(15, 6, 12), manual: false, calendar: india), at(15, 6))
        XCTAssertEqual(Schedule.stamp(now: at(15, 6, 12), manual: true, calendar: india), at(15, 6, 12))
        XCTAssertEqual(Schedule.stamp(now: at(15, 9), manual: false, calendar: india), at(15, 9))
        XCTAssertEqual(Schedule.dateline(at(15, 6), timeZone: india.timeZone), "TUE 15 DEC · AN EDITION OF ONE · 6:00 AM")
    }

    func testRSS() {
        let xml = """
        <rss xmlns:media="http://search.yahoo.com/mrss/"><channel><title>Feed</title>
        <item><title><![CDATA[Runs &amp; <b>rain</b>]]> </title><description>It&apos;s wet</description>
        <link>https://example.com/a?x=1&amp;y=2</link><pubDate>Wed, 30 Dec 2026 16:44:27 +0530</pubDate></item>
        <item><title>No link</title></item></channel></rss>
        """
        let items = RSS.parse(Data(xml.utf8))
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].title, "Runs & rain")
        XCTAssertEqual(items[0].summary, "It's wet")
        XCTAssertEqual(items[0].link, "https://example.com/a?x=1&y=2")
        XCTAssertNotNil(items[0].date)
        XCTAssertNotNil(RSS.date("Tue, 29 Dec 2026 19:13:29 GMT"))
    }

    func testAITitles() {
        XCTAssertTrue(Feeds.isAboutAI("Show HN: Running LLMs on a watch"))
        XCTAssertTrue(Feeds.isAboutAI("AI artist crash"))
        XCTAssertFalse(Feeds.isAboutAI("Airbus said to repaint a plane"))
    }

    func testKeyPicksProvider() {
        XCTAssertEqual(AIProvider(key: "sk-ant-abc"), .claude)
        XCTAssertEqual(AIProvider(key: "sk-proj-abc"), .openAI)
        XCTAssertEqual(AIProvider(key: "anything-else"), .gemini)
    }

    func testReplies() throws {
        let list = [Candidate(title: "A", summary: "", link: "https://a", date: nil),
                    Candidate(title: "B", summary: "", link: "https://b", date: nil)]
        let lists: [Section: [Candidate]] = [.ai: list, .cricket: list, .markets: []]
        let text = #"{"ai":{"pick":1,"why":"It matters."},"cricket":{"pick":9,"why":"Out of range."}}"#
        func reply(_ p: AIProvider, _ ok: Bool) throws -> Data {
            let json: [String: Any]
            switch p {
            case .gemini: json = ["status": ok ? "completed" : "incomplete", "steps": [
                ["type": "thought"], ["type": "model_output", "content": [["type": "text", "text": text]]]]]
            case .openAI: json = ["status": ok ? "completed" : "incomplete", "output": [
                ["type": "reasoning"], ["type": "message", "content": [["type": "output_text", "text": text]]]]]
            case .claude: json = ["stop_reason": ok ? "end_turn" : "refusal", "content": [
                ["type": "thinking", "thinking": ""], ["type": "text", "text": text]]]
            }
            return try JSONSerialization.data(withJSONObject: json)
        }
        for p in AIProvider.allCases {
            XCTAssertTrue(JSONSerialization.isValidJSONObject(Editor.body(for: lists, provider: p)))
            XCTAssertEqual(Editor.parse(try reply(p, true), lists: lists, provider: p), [.ai: .init(pick: 1, why: "It matters.")])
            XCTAssertTrue(Editor.parse(try reply(p, false), lists: lists, provider: p).isEmpty)
        }
        let edition = Newsroom.assemble(lists, [.ai: .init(pick: 1, why: "It matters.")], printedAt: Date())
        XCTAssertEqual(edition.stories.map(\.headline), ["B", "A"])
        XCTAssertNil(edition.story(.cricket)?.why)
        XCTAssertNil(edition.story(.markets))
    }

    func testLiveFeeds() async {
        for section in Section.allCases {
            let found = await Feeds.candidates(for: section, now: Date())
            XCTAssertFalse(found.isEmpty, "\(section) feed is empty")
        }
    }

    func testPagesWrap() {
        XCTAssertEqual(PageEntry.wrap(3, count: 3), 0)
        XCTAssertEqual(PageEntry.wrap(-1, count: 3), 2)
        XCTAssertEqual(PageEntry.wrap(1, count: 0), 0)
    }

    /// Draws every size, light and dark, to PNG files that the build uploads.
    @MainActor func testDrawPages() throws {
        guard let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"] else { throw XCTSkip("No SHOTS_DIR") }
        let sizes: [PageSize: CGSize] = [.small: .init(width: 158, height: 158), .medium: .init(width: 338, height: 158),
                                         .large: .init(width: 338, height: 354), .extraLarge: .init(width: 338, height: 550)]
        let night = Calendar.current.date(bySettingHour: 22, minute: 0, second: 0, of: Date())!
        let edition = Edition(printedAt: Schedule.last(before: night), stories: [
            Story(section: .ai, headline: "AI artist crash: Spotify biggest AI acts lost 68% of their listeners in 6 months", link: "https://a",
                  why: "Sample reason: listeners may be cooling on machine-made music, which changes what platforms promote."),
            Story(section: .cricket, headline: "Rain denies NZ chance of victory against Australia", link: "https://a",
                  why: "Sample reason: the series stays open into the final Test."),
            Story(section: .markets, headline: "Rupee lingers near one-month low as dollar climbs, oil firms step up bids", link: "https://a",
                  why: "Sample reason: a weak rupee makes imported fuel cost more."),
        ])
        for style in [UIUserInterfaceStyle.light, .dark] {
            for size in PageSize.allCases {
                for (name, entry) in [("page", PageEntry(date: night, edition: edition)), ("quiet", PageEntry(date: night))] {
                    let host = UIHostingController(rootView: PageView(size: size, entry: entry).background(Palette.paper).ignoresSafeArea())
                    let window = UIWindow(frame: CGRect(origin: .zero, size: sizes[size]!))
                    window.overrideUserInterfaceStyle = style
                    window.rootViewController = host
                    window.isHidden = false
                    window.layoutIfNeeded()
                    RunLoop.main.run(until: Date().addingTimeInterval(0.2))
                    let png = UIGraphicsImageRenderer(bounds: window.bounds).pngData { _ in
                        _ = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
                    }
                    try png.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(size.rawValue)-\(name)-\(style == .dark ? "dark" : "light").png"))
                }
            }
        }
    }
}
