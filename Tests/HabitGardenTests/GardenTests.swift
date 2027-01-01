import XCTest

final class GardenTests: XCTestCase {
    private func kept(_ days: Range<Int>) -> Garden { Garden(days: Array(days)) }

    func testTapAndUndo() {
        var g = Garden()
        g.toggle(on: 100)
        XCTAssertEqual(g.count, 1)
        XCTAssertTrue(g.isDone(on: 100))
        XCTAssertFalse(g.isDone(on: 101))
        g.toggle(on: 100)
        XCTAssertEqual(g, Garden())
    }

    func testDroopsAfterTwoMissedDaysAndRecovers() {
        var g = kept(100..<110)
        XCTAssertEqual(g.missed(on: 110), 0, "today is not missed yet")
        XCTAssertEqual(g.missed(on: 111), 1)
        XCTAssertFalse(g.droops(on: 111))
        XCTAssertEqual(g.missed(on: 112), 2)
        XCTAssertTrue(g.droops(on: 112))
        g.toggle(on: 112)
        XCTAssertFalse(g.droops(on: 112))
        XCTAssertEqual(g.count, 11, "missed days do not cost growth")
        g.toggle(on: 112)
        XCTAssertTrue(g.droops(on: 112), "undoing brings the droop back")
        XCTAssertFalse(Garden().droops(on: 500), "a seed cannot droop")
    }

    func testBloomAndNewPlant() {
        var g = kept(100..<113)
        g.startNewPlant()
        XCTAssertEqual(g.count, 13, "no new plant before the bloom")
        g.toggle(on: 113)
        XCTAssertTrue(g.bloomed)
        XCTAssertFalse(g.droops(on: 200), "a bloom waits for you")
        var next = g
        next.toggle(on: 120)
        XCTAssertEqual(next, g, "a full-grown plant grows no further")

        g.startNewPlant()
        XCTAssertEqual(g.count, 0)
        XCTAssertTrue(g.isDone(on: 113), "today already counted for the last plant")
        XCTAssertTrue(g.days.contains(112), "the week row keeps its squares")
        XCTAssertEqual(g.missed(on: 130), 0)
        var undone = g
        undone.toggle(on: 113)
        XCTAssertEqual(undone, kept(100..<113), "undo brings the old plant back")
        g.toggle(on: 114)
        XCTAssertEqual(g.current, [114])
    }

    func testMilestoneDates() {
        var g = kept(100..<106)
        XCTAssertEqual(g.date(ofDay: 3, today: 106), 102)
        XCTAssertEqual(g.date(ofDay: 14, today: 106), 113)
        g.toggle(on: 106)
        XCTAssertEqual(g.date(ofDay: 14, today: 106), 113)
        XCTAssertEqual(g.date(ofDay: 14, today: 108), 114)
    }

    func testDayNumbers() {
        let india = TimeZone(identifier: "Asia/Kolkata")!
        let newYork = TimeZone(identifier: "America/New_York")!
        XCTAssertEqual(Day.number(Date(timeIntervalSince1970: 0), timeZone: india), 0)
        XCTAssertEqual(Day.number(Date(timeIntervalSince1970: 0), timeZone: newYork), -1)
        // Midnight in India is 18:30 UTC.
        XCTAssertEqual(Day.number(Date(timeIntervalSince1970: 86_400 * 9 + 66_599), timeZone: india), 9)
        XCTAssertEqual(Day.number(Date(timeIntervalSince1970: 86_400 * 9 + 66_600), timeZone: india), 10)
        // 30 December 2026 is a Wednesday.
        let day = Day.number(Date(timeIntervalSince1970: 1_798_588_800), timeZone: TimeZone(secondsFromGMT: 0)!)
        XCTAssertEqual(Day.weekday(day), 3)
        XCTAssertEqual(Day.week(of: day, firstWeekday: 1), Array(day - 3...day + 3))
        XCTAssertEqual(Day.week(of: day, firstWeekday: 2), Array(day - 2...day + 4))
        XCTAssertEqual(Day.week(of: day, firstWeekday: 5), Array(day - 6...day))
    }

    func testTravellingWestDoesNotAddADayTwice() {
        var g = kept(100..<106)
        XCTAssertTrue(g.isDone(on: 104))
        g.toggle(on: 104)
        XCTAssertEqual(g.days, Array(100..<105))
    }

    func testSky() {
        XCTAssertEqual([4, 5, 8, 9, 16, 17, 18, 19, 0].map(Sky.init(hour:)),
                       [.night, .morning, .morning, .day, .day, .evening, .evening, .night, .night])
        var india = Calendar(identifier: .gregorian)
        india.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        let now = india.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 18, minute: 20))!
        let next = Sky.redraws(after: now, days: 4, calendar: india)
        XCTAssertEqual(next.count, 20)
        XCTAssertEqual(next, next.sorted())
        XCTAssertEqual(next.prefix(3).map { india.component(.hour, from: $0) }, [19, 0, 5])
    }

    func testStateSurvivesSaving() throws {
        var g = kept(100..<114)
        g.startNewPlant()
        XCTAssertEqual(try JSONDecoder().decode(Garden.self, from: JSONEncoder().encode(g)), g)
    }
}
