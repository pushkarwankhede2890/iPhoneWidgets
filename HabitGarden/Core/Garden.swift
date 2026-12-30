import Foundation

/// The habit and its plant. Days are plain numbers, so time zones and clock changes cannot move a day already kept.
struct Garden: Codable, Equatable {
    static let habit = "Read 10 pages"
    static let goal = 14
    /// Missed days in a row before the plant droops.
    static let droopAfter = 2

    /// Every day the habit was kept, oldest first.
    private(set) var days: [Int] = []
    /// How many of those days belong to plants that already bloomed.
    private(set) var retired = 0

    init(days: [Int] = []) { self.days = days }

    /// The days that grew the plant now in the pot.
    var current: [Int] { Array(days.dropFirst(retired)) }
    var count: Int { days.count - retired }
    var bloomed: Bool { count >= Self.goal }

    /// Still true if the phone travels west and today comes round again.
    func isDone(on today: Int) -> Bool { days.last.map { $0 >= today } ?? false }

    /// Whole days missed since the last one kept. Today is not missed until it is over.
    func missed(on today: Int) -> Int {
        guard count > 0, !bloomed, let last = days.last else { return 0 }
        return max(0, today - last - 1)
    }
    func droops(on today: Int) -> Bool { missed(on: today) >= Self.droopAfter }

    /// Marks today done, or undoes it. Undoing a day whose plant was already replaced brings that plant back.
    mutating func toggle(on today: Int) {
        if isDone(on: today) {
            days.removeLast()
            if retired > days.count { retired -= Self.goal }
        } else if !bloomed {
            days.append(today)
        }
    }

    mutating func startNewPlant() {
        if bloomed { retired = days.count }
    }

    /// The date the plant reached a day, or will if no day is missed from now on.
    func date(ofDay n: Int, today: Int) -> Int {
        if n <= count { return current[n - 1] }
        let next = isDone(on: today) ? (days.last ?? today) + 1 : today
        return next + n - count - 1
    }
}

struct Milestone {
    let day: Int
    let name: String
    static let all = [Milestone(day: 1, name: "Sprout"), Milestone(day: 3, name: "First leaves"),
                      Milestone(day: 12, name: "Full leaf"), Milestone(day: 14, name: "Bloom")]
}

/// Turns dates into day numbers (days since 1 January 1970 on the local calendar) and back.
enum Day {
    private static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }()

    static func number(_ date: Date, timeZone: TimeZone = .current) -> Int {
        var local = Calendar(identifier: .gregorian)
        local.timeZone = timeZone
        let midnight = utc.date(from: local.dateComponents([.year, .month, .day], from: date)) ?? date
        return Int((midnight.timeIntervalSince1970 / 86_400).rounded(.down))
    }

    /// The seven days of the week holding `day`. `firstWeekday` is 1 for Sunday, as in Calendar.
    static func week(of day: Int, firstWeekday: Int = Calendar.current.firstWeekday) -> [Int] {
        let start = day - (weekday(day) - (firstWeekday - 1) + 7) % 7
        return Array(start..<start + 7)
    }

    /// 0 is Sunday. 1 January 1970 was a Thursday.
    static func weekday(_ day: Int) -> Int { ((day + 4) % 7 + 7) % 7 }

    static func letter(_ day: Int) -> String { Calendar.current.veryShortStandaloneWeekdaySymbols[weekday(day)] }

    static func label(_ day: Int) -> String {
        let f = DateFormatter()
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.setLocalizedDateFormatFromTemplate("MMMd")
        return f.string(from: Date(timeIntervalSince1970: Double(day) * 86_400))
    }
}

/// What the sky is doing at an hour.
enum Sky: String, CaseIterable {
    case morning, day, evening, night

    init(hour: Int) {
        switch hour {
        case 5..<9: self = .morning
        case 9..<17: self = .day
        case 17..<19: self = .evening
        default: self = .night
        }
    }

    /// Hours when the widget has to be redrawn: the sky changes, or a new day begins.
    static let changes = [0, 5, 9, 17, 19]

    static func redraws(after now: Date, days: Int, calendar: Calendar = .current) -> [Date] {
        let end = now.addingTimeInterval(Double(days) * 86_400)
        return changes.flatMap { hour -> [Date] in
            var found: [Date] = []
            var from = now
            while let next = calendar.nextDate(after: from, matching: DateComponents(hour: hour, minute: 0, second: 0),
                                               matchingPolicy: .nextTime), next <= end {
                found.append(next)
                from = next
            }
            return found
        }.sorted()
    }
}
