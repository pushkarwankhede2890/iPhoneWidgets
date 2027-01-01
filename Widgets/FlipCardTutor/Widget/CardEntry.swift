import Foundation
import WidgetKit

struct CardEntry: TimelineEntry {
    enum Face { case front(Card), back(Card), done, newWords, empty }

    var date: Date
    var tutor: Tutor
    var hasKey = true
    var problem: String?

    static func current(at date: Date) -> CardEntry {
        CardEntry(date: date, tutor: Store.tutor, hasKey: Store.key != nil, problem: Store.problem)
    }

    var today: Int { Day.number(date) }
    var streak: Int { tutor.streak(on: today) }

    var face: Face {
        if let card = tutor.current { return tutor.flipped ? .back(card) : .front(card) }
        if tutor.needsDeal(on: today) { return .newWords }
        return tutor.isFinished ? .done : .empty
    }

    /// "1 OF 5"
    var count: String {
        let p = tutor.progress
        return "\(min(p.done + 1, max(p.total, 1))) OF \(max(p.total, 1))"
    }

    /// Says when a card is a built-in one, and why.
    var note: String? {
        guard !tutor.isReviewing, tutor.current?.filler == true else { return nil }
        guard hasKey else { return "Starter word · add your AI key in Edit Widget" }
        return "Starter word" + (problem.map { " · \($0)" } ?? "")
    }

    var refreshStatus: String {
        switch face {
        case .newWords: return "New words ready"
        case .done: return "New at midnight"
        case .empty: return "No new words"
        case .front, .back:
            if tutor.isReviewing { return "Reviewing" }
            return tutor.needsDeal(on: today) ? "New words soon" : "Updated today"
        }
    }

    /// Shown only in the widget gallery.
    static var sample: CardEntry {
        var tutor = Tutor()
        tutor.deal(on: Day.number(Date()), from: [])
        tutor.fill(with: Starters.levels[5])
        return CardEntry(date: Date(), tutor: tutor)
    }
}
