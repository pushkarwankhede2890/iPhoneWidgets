import Foundation

struct Card: Codable, Equatable {
    var word: String
    var say: String
    var meaning: String
    var hindi: String
    var example: String
    var synonyms: [String]
    /// A built-in word nobody has touched yet. An AI word may still take its place.
    var filler = false

    var id: String { Self.id(word) }
    static func id(_ word: String) -> String {
        word.trimmingCharacters(in: .whitespacesAndNewlines).folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}

/// Everything the widget remembers, and the rules for learning. Days are plain numbers, so clock changes cannot break a streak.
struct Tutor: Codable, Equatable {
    static let perDay = 5
    static let topLevel = 10

    /// Goes up when the words themselves change, as when they were made harder.
    static let currentWordSet = 2

    private(set) var level = 1
    /// Nil in progress saved before word sets had numbers. Must stay optional, or that progress could not be read.
    private(set) var wordSet: Int?
    /// Every word ever learned. The one reviewed longest ago comes first.
    private(set) var learned: [Card] = []
    private(set) var streakCount = 0
    private(set) var lastFinished: Int?

    /// The day today's words were dealt, the ones already learned, and the ones still to do.
    private(set) var day: Int?
    private(set) var done: [Card] = []
    private(set) var queue: [Card] = []
    private(set) var flipped = false

    private(set) var review: [Card] = []
    private(set) var reviewed = 0

    var isReviewing: Bool { !review.isEmpty }
    var current: Card? { review.first ?? queue.first }
    var isFinished: Bool { queue.isEmpty && !done.isEmpty }
    /// Cards behind you and cards in all, for "1 OF 5".
    var progress: (done: Int, total: Int) {
        isReviewing ? (reviewed, reviewed + review.count) : (done.count, done.count + queue.count)
    }

    func streak(on today: Int) -> Int { (lastFinished ?? .min) >= today - 1 ? streakCount : 0 }

    // MARK: Dealing

    /// A set dealt "tomorrow" is still today's: the phone may have travelled west.
    func needsDeal(on today: Int) -> Bool { day.map { $0 < today || $0 > today + 1 } ?? true }

    /// Starts a day. Words not learned yet come first, then built-in ones make it up to five until the AI answers.
    mutating func deal(on today: Int, from starters: [[Card]]) {
        guard needsDeal(on: today) else { return }
        day = today
        done = []
        review = []
        reviewed = 0
        flipped = false
        // This level first, then the nearest ones, harder before easier.
        let order = starters.indices.sorted { a, b in
            let x = abs(a + 1 - level), y = abs(b + 1 - level)
            return x == y ? a > b : x < y
        }
        for var card in unused(order.flatMap { starters[$0] }).prefix(max(0, Self.perDay - queue.count)) {
            card.filler = true
            queue.append(card)
        }
    }

    /// After an update with new words: swaps the ones still to learn. Level, streak and learned words stay. True if any were swapped.
    mutating func refreshWords(from starters: [[Card]]) -> Bool {
        guard wordSet != Self.currentWordSet else { return false }
        wordSet = Self.currentWordSet
        guard let today = day, !queue.isEmpty else { return false }
        let finished = done
        queue = []
        day = nil
        deal(on: today, from: starters)
        queue = Array(queue.prefix(Self.perDay - finished.count))
        done = finished
        return true
    }

    /// How many words the AI should still write for today.
    var wanted: Int {
        isFinished ? 0 : queue.filter(\.filler).count + max(0, Self.perDay - done.count - queue.count)
    }

    /// Puts AI words in place of untouched built-in ones, then in any empty places.
    mutating func fill(with cards: [Card]) {
        guard wanted > 0 else { return }
        var fresh = unused(cards)[...]
        for i in queue.indices where queue[i].filler {
            guard let card = fresh.popFirst() else { return }
            queue[i] = card
        }
        while done.count + queue.count < Self.perDay, let card = fresh.popFirst() { queue.append(card) }
    }

    /// Drops words already learned, already in today's set, or listed twice.
    private func unused(_ cards: [Card]) -> [Card] {
        var seen = Set((learned + queue).map(\.id))
        return cards.filter { seen.insert($0.id).inserted }
    }

    // MARK: Buttons. Each names the word it was drawn with, so a double tap cannot act on the next card.

    mutating func flip(_ word: String) {
        guard current?.word == word else { return }
        flipped = true
        if !isReviewing { queue[0].filler = false }
    }

    mutating func again(_ word: String) {
        guard current?.word == word else { return }
        flipped = false
        if isReviewing {
            review.append(review.removeFirst())
        } else {
            var card = queue.removeFirst()
            card.filler = false
            queue.append(card)
        }
    }

    mutating func gotIt(_ word: String, on today: Int) {
        guard current?.word == word else { return }
        flipped = false
        if isReviewing {
            let card = review.removeFirst()
            reviewed = review.isEmpty ? 0 : reviewed + 1
            if let i = learned.firstIndex(where: { $0.id == card.id }) { learned.append(learned.remove(at: i)) }
            return
        }
        var card = queue.removeFirst()
        card.filler = false
        done.append(card)
        learned.append(card)
        guard queue.isEmpty else { return }
        level = min(level + 1, Self.topLevel)
        let last = lastFinished ?? .min
        if last < today { streakCount = last == today - 1 ? streakCount + 1 : 1 }
        lastFinished = max(last, today)
        day = max(day ?? today, today) // yesterday's set finished after midnight counts for today
    }

    /// Five learned words, starting with those not seen for longest.
    mutating func startReview() {
        guard isFinished, !isReviewing else { return }
        review = Array(learned.prefix(Self.perDay))
        reviewed = 0
        flipped = false
    }
}

enum Day {
    /// Days since 1 January 1970 on the local calendar.
    static func number(_ date: Date, timeZone: TimeZone = .current) -> Int {
        var local = Calendar(identifier: .gregorian), utc = local
        local.timeZone = timeZone
        utc.timeZone = TimeZone(secondsFromGMT: 0)!
        let midnight = utc.date(from: local.dateComponents([.year, .month, .day], from: date)) ?? date
        return Int((midnight.timeIntervalSince1970 / 86_400).rounded(.down))
    }
}
