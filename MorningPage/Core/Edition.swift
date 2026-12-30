import Foundation

enum Section: String, Codable, CaseIterable {
    case ai, cricket, markets
    var label: String { self == .ai ? "AI" : rawValue.uppercased() }
}

struct Candidate: Equatable {
    var title: String
    var summary: String
    var link: String
    var date: Date?
}

struct Story: Codable, Equatable {
    var section: Section
    var headline: String
    var link: String
    /// The AI's line. Nil when it could not be reached or no key is set.
    var why: String?

    /// Goes through the app, which opens the story in the browser.
    var tapURL: URL? {
        var c = URLComponents()
        c.scheme = "morningpage"
        c.host = "open"
        c.queryItems = [URLQueryItem(name: "u", value: link)]
        return c.url
    }
}

struct Edition: Codable, Equatable {
    var printedAt: Date
    var stories: [Story]

    func story(_ s: Section) -> Story? { stories.first { $0.section == s } }
    var hasEveryReason: Bool { stories.allSatisfy { $0.why != nil } }
}

/// All the 6:00 AM arithmetic, in the phone's own time zone.
enum Schedule {
    static let hour = 6

    static func next(after date: Date, calendar: Calendar = .current) -> Date {
        calendar.nextDate(after: date, matching: DateComponents(hour: hour, minute: 0, second: 0),
                          matchingPolicy: .nextTime) ?? date.addingTimeInterval(86_400)
    }

    /// The most recent 6:00 AM at or before `date`.
    static func last(before date: Date, calendar: Calendar = .current) -> Date {
        let today = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: date) ?? date
        return today <= date ? today : (calendar.date(byAdding: .day, value: -1, to: today) ?? today)
    }

    static func isNight(_ date: Date, calendar: Calendar = .current) -> Bool {
        let h = calendar.component(.hour, from: date)
        return h >= 19 || h < hour
    }

    /// Before any edition exists, wait for the first 6:00 AM after the widget was added.
    static func isDue(edition: Edition?, addedAt: Date, now: Date, calendar: Calendar = .current) -> Bool {
        (edition?.printedAt ?? addedAt) < last(before: now, calendar: calendar)
    }

    /// iOS wakes widgets a little late. Within the hour it is still the 6:00 AM edition.
    static func stamp(now: Date, manual: Bool, calendar: Calendar = .current) -> Date {
        let six = last(before: now, calendar: calendar)
        return !manual && now.timeIntervalSince(six) < 3600 ? six : now
    }

    static func dateline(_ date: Date, middle: String = "AN EDITION OF ONE", timeZone: TimeZone = .current) -> String {
        "\(format(date, "EEE d MMM", timeZone)) · \(middle) · \(format(date, "h:mm a", timeZone))".uppercased()
    }

    private static func format(_ date: Date, _ pattern: String, _ zone: TimeZone) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = zone
        f.dateFormat = pattern
        return f.string(from: date)
    }
}
