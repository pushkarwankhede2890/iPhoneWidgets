import XCTest

final class TutorTests: XCTestCase {
    private func cards(_ words: String...) -> [Card] {
        words.map { Card(word: $0, say: "x", meaning: "x", hindi: "अ", example: "x", synonyms: ["a", "b"]) }
    }
    private func finish(_ t: inout Tutor, on day: Int) {
        while !t.queue.isEmpty { t.gotIt(t.current!.word, on: day) }
    }

    func testButtons() {
        var t = Tutor()
        t.deal(on: 100, from: [cards("a", "b", "c", "d", "e")])
        XCTAssertEqual(t.queue.map(\.word), ["a", "b", "c", "d", "e"])
        t.flip("a")
        XCTAssertTrue(t.flipped)
        t.again("a")
        XCTAssertFalse(t.flipped)
        XCTAssertEqual(t.queue.map(\.word), ["b", "c", "d", "e", "a"])
        XCTAssertEqual(t.progress.done, 0)
        t.gotIt("b", on: 100)
        t.gotIt("b", on: 100)
        XCTAssertEqual(t.learned.map(\.word), ["b"], "a double tap does not mark the next card")
        XCTAssertEqual(t.current?.word, "c")
        XCTAssertEqual(t.level, 1)
        finish(&t, on: 100)
        XCTAssertTrue(t.isFinished)
        XCTAssertEqual(t.level, 2)
        XCTAssertEqual(t.streak(on: 100), 1)
    }

    func testDays() {
        var t = Tutor()
        t.deal(on: 100, from: Starters.levels)
        t.gotIt(t.current!.word, on: 100)
        let left = t.queue
        t.deal(on: 100, from: Starters.levels)
        XCTAssertEqual(t.queue, left, "one deal a day")
        XCTAssertFalse(t.needsDeal(on: 99), "travelling west")
        t.deal(on: 101, from: Starters.levels)
        XCTAssertEqual(Array(t.queue.prefix(4)), left, "unlearned words come back first")
        XCTAssertEqual(t.queue.count, 5)
        XCTAssertTrue(t.done.isEmpty)
        finish(&t, on: 102)
        XCTAssertFalse(t.needsDeal(on: 102), "finishing after midnight counts for the new day")
        XCTAssertTrue(t.needsDeal(on: 103))
    }

    func testStreak() {
        var t = Tutor()
        for day in 100...102 { t.deal(on: day, from: Starters.levels); finish(&t, on: day) }
        XCTAssertEqual(t.streak(on: 102), 3)
        XCTAssertEqual(t.streak(on: 103), 3, "today is not missed until it is over")
        XCTAssertEqual(t.streak(on: 104), 0)
        t.deal(on: 104, from: Starters.levels)
        finish(&t, on: 104)
        XCTAssertEqual(t.streak(on: 104), 1)
    }

    func testNeverRepeatsAndLevelStopsAtTen() {
        var t = Tutor()
        for day in 100..<110 {
            t.deal(on: day, from: Starters.levels)
            XCTAssertEqual(t.queue.map(\.word), Starters.levels[day - 100].map(\.word), "words follow the level")
            finish(&t, on: day)
        }
        XCTAssertEqual(t.level, 10)
        XCTAssertEqual(Set(t.learned.map(\.id)).count, 50)
        t.deal(on: 110, from: Starters.levels)
        XCTAssertTrue(t.queue.isEmpty)
        XCTAssertFalse(t.isFinished)
        XCTAssertEqual(t.wanted, 5)
        t.fill(with: cards("Borrow", "METICULOUS ", "New", "new"))
        XCTAssertEqual(t.queue.map(\.word), ["Borrow", "New"], "learned words and doubles are dropped")
    }

    func testAIWordsReplaceOnlyUntouchedStarters() {
        var t = Tutor()
        t.deal(on: 100, from: [cards("a", "b", "c", "d", "e")])
        XCTAssertEqual(t.wanted, 5)
        t.gotIt("a", on: 100)
        t.flip("b")
        XCTAssertEqual(t.wanted, 3)
        t.fill(with: cards("A", "v", "w", "x", "y", "z"))
        XCTAssertEqual(t.queue.map(\.word), ["b", "v", "w", "x"])
        XCTAssertEqual(t.wanted, 0)
        XCTAssertTrue(t.flipped)
        finish(&t, on: 100)
        t.fill(with: cards("late"))
        XCTAssertTrue(t.isFinished, "a late answer does not reopen a finished day")
    }

    func testReview() {
        var t = Tutor()
        for day in 100...101 { t.deal(on: day, from: Starters.levels); finish(&t, on: day) }
        t.startReview()
        XCTAssertEqual(t.review.map(\.word), Starters.levels[0].map(\.word), "oldest first")
        t.flip(t.current!.word)
        t.again(t.current!.word)
        XCTAssertEqual(t.review.last?.word, Starters.levels[0][0].word)
        for _ in 0..<5 { t.gotIt(t.current!.word, on: 101) }
        XCTAssertFalse(t.isReviewing)
        XCTAssertTrue(t.isFinished)
        XCTAssertEqual(t.level, 3, "a review does not raise the level")
        XCTAssertEqual(t.streak(on: 101), 2)
        XCTAssertEqual(t.learned.count, 10)
        t.startReview()
        XCTAssertEqual(t.review.map(\.word), Starters.levels[1].map(\.word), "then the next ones")
        t.deal(on: 102, from: Starters.levels)
        XCTAssertFalse(t.isReviewing, "a new day comes before a review")
    }

    func testSavingKeepsEverything() throws {
        var t = Tutor()
        t.deal(on: 100, from: Starters.levels)
        t.flip(t.current!.word)
        XCTAssertEqual(try JSONDecoder().decode(Tutor.self, from: JSONEncoder().encode(t)), t)
    }

    func testHarderWordsReplaceEasyOnesAfterAnUpdate() throws {
        var t = Tutor()
        t.deal(on: 100, from: [cards("a", "b", "c", "d", "e")])
        t.gotIt("a", on: 100)
        t.flip("b")
        XCTAssertNil(try JSONDecoder().decode(Tutor.self, from: JSONEncoder().encode(t)).wordSet, "old progress can be read")
        XCTAssertTrue(t.refreshWords(from: Starters.levels))
        XCTAssertEqual(t.queue.map(\.word), Starters.levels[0].prefix(4).map(\.word))
        XCTAssertEqual(t.learned.map(\.word), ["a"])
        XCTAssertEqual(t.wanted, 4, "the AI may still replace them")
        XCTAssertFalse(t.flipped)
        XCTAssertFalse(t.needsDeal(on: 100))
        let after = t
        XCTAssertFalse(t.refreshWords(from: Starters.levels), "only once")
        XCTAssertEqual(t, after)
        var done = Tutor()
        done.deal(on: 100, from: [cards("a", "b", "c", "d", "e")])
        finish(&done, on: 100)
        XCTAssertFalse(done.refreshWords(from: Starters.levels))
        XCTAssertTrue(done.isFinished, "a finished day stays finished")
    }

    func testStarters() {
        XCTAssertEqual(Starters.levels.map(\.count), Array(repeating: 5, count: 10))
        let all = Starters.levels.flatMap { $0 }
        XCTAssertEqual(Set(all.map(\.id)).count, 50)
        for c in all {
            XCTAssertLessThanOrEqual(c.meaning.count, 38, c.word)
            XCTAssertLessThanOrEqual(c.hindi.count, 28, c.word)
            XCTAssertLessThanOrEqual(c.example.count, 46, c.word)
            XCTAssertTrue((2...3).contains(c.synonyms.count), c.word)
        }
    }

    func testReplies() throws {
        XCTAssertEqual(AIProvider(key: "sk-ant-abc"), .claude)
        XCTAssertEqual(AIProvider(key: "sk-proj-abc"), .openAI)
        XCTAssertEqual(AIProvider(key: "anything-else"), .gemini)
        let good: [String: Any] = ["word": "Candid", "say": "KAN-did", "meaning": "Honest", "hindi": "बेबाक",
                                   "example": "Be candid.", "synonyms": ["frank", "open", "honest", "direct"]]
        let noHindi = good.merging(["hindi": "bebaak"]) { $1 }
        let tooLong = good.merging(["example": String(repeating: "x", count: 200)]) { $1 }
        let text = String(decoding: try JSONSerialization.data(withJSONObject: ["cards": [good, noHindi, tooLong]]), as: UTF8.self)
        func reply(_ p: AIProvider, _ ok: Bool) throws -> Data {
            let said: [String: Any] = ["type": p == .openAI ? "output_text" : "text", "text": text]
            let json: [String: Any]
            switch p {
            case .gemini:
                let steps: [[String: Any]] = [["type": "thought"], ["type": "model_output", "content": [said]]]
                json = ["status": ok ? "completed" : "incomplete", "steps": steps]
            case .openAI:
                let output: [[String: Any]] = [["type": "reasoning"], ["type": "message", "content": [said]]]
                json = ["status": ok ? "completed" : "incomplete", "output": output]
            case .claude:
                let content: [[String: Any]] = [["type": "thinking", "thinking": ""], said]
                json = ["stop_reason": ok ? "end_turn" : "refusal", "content": content]
            }
            return try JSONSerialization.data(withJSONObject: json)
        }
        for p in AIProvider.allCases {
            let body = Teacher.body(5, level: 3, avoiding: ["Borrow"], provider: p, model: p.models[0])
            XCTAssertTrue(JSONSerialization.isValidJSONObject(body))
            let cards = Teacher.parse(try reply(p, true), provider: p)
            XCTAssertEqual(cards.map(\.word), ["Candid"])
            XCTAssertEqual(cards.first?.synonyms, ["frank", "open", "honest"])
            XCTAssertTrue(Teacher.parse(try reply(p, false), provider: p).isEmpty)
        }
    }

    func testProblemsAreExplained() {
        XCTAssertTrue(Teacher.explain(400, "reason: API_KEY_INVALID").contains("key refused"))
        XCTAssertTrue(Teacher.explain(429, "").contains("limit"))
        XCTAssertTrue(Teacher.explain(503, "").contains("busy"))
        XCTAssertEqual(Teacher.explain(400, #"[{"error":{"message":"Bad field"}}]"#), "AI error 400 Bad field")
    }

    func testDayNumbers() {
        let india = TimeZone(identifier: "Asia/Kolkata")!
        // Midnight in India is 18:30 UTC.
        XCTAssertEqual(Day.number(Date(timeIntervalSince1970: 86_400 * 9 + 66_599), timeZone: india), 9)
        XCTAssertEqual(Day.number(Date(timeIntervalSince1970: 86_400 * 9 + 66_600), timeZone: india), 10)
    }
}
