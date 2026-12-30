import Foundation
import WidgetKit

struct PageEntry: TimelineEntry {
    var date: Date
    var edition: Edition?
    var page = 0
    var hasKey = true
    var aiProblem: String?
    var lastTryFailed = false

    static func current(at date: Date) -> PageEntry {
        PageEntry(date: date, edition: Store.edition, page: Store.page, hasKey: Store.key != nil, aiProblem: Store.aiProblem,
                  lastTryFailed: Store.lastTryFailed)
    }

    static func wrap(_ page: Int, count: Int) -> Int { count > 0 ? ((page % count) + count) % count : 0 }

    /// What stands in for a missing reason.
    var note: String { hasKey ? aiProblem ?? "No reason yet. Tap refresh." : "Hold, Edit Widget, add your AI key." }

    /// The story showing in small and medium.
    var story: Story? {
        guard let stories = edition?.stories, !stories.isEmpty else { return nil }
        return stories[Self.wrap(page, count: stories.count)]
    }

    /// Shown only in the widget gallery, and plainly generic.
    static let sample = PageEntry(date: Date(), edition: Edition(printedAt: Schedule.last(before: Date()), stories: [
        Story(section: .ai, headline: "The day’s top AI story from Hacker News goes here", link: "https://news.ycombinator.com",
              why: "One sentence explains what it changes for you."),
        Story(section: .business, headline: "The business story worth knowing", link: "https://www.business-standard.com",
              why: "One short line on why."),
        Story(section: .markets, headline: "The market move of the morning", link: "https://economictimes.indiatimes.com",
              why: "One short line on why."),
    ]))
}
