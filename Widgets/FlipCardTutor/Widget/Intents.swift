import AppIntents
import WidgetKit

struct TutorSettings: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Flip Card Tutor"
    static var description = IntentDescription("Paste a Claude, Gemini or OpenAI API key once. Every Flip Card Tutor widget uses it.")

    @Parameter(title: "AI key (Claude, Gemini or OpenAI)")
    var key: String?
}

struct FlipIntent: AppIntent {
    static var title: LocalizedStringResource = "Flip"
    static var isDiscoverable = false
    @Parameter(title: "Word") var word: String

    init() {}
    init(word: String) { self.word = word }

    @MainActor func perform() async throws -> some IntentResult {
        Store.update { $0.flip(word) }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct AgainIntent: AppIntent {
    static var title: LocalizedStringResource = "Again"
    static var isDiscoverable = false
    @Parameter(title: "Word") var word: String

    init() {}
    init(word: String) { self.word = word }

    @MainActor func perform() async throws -> some IntentResult {
        Store.update { $0.again(word) }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct GotItIntent: AppIntent {
    static var title: LocalizedStringResource = "Got It"
    static var isDiscoverable = false
    @Parameter(title: "Word") var word: String

    init() {}
    init(word: String) { self.word = word }

    @MainActor func perform() async throws -> some IntentResult {
        Store.update { $0.gotIt(word, on: Day.number(Date())) }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct ReviewIntent: AppIntent {
    static var title: LocalizedStringResource = "Review"
    static var isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        Store.update { $0.startReview() }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// For the minutes after midnight, before iOS has fetched the new words by itself.
struct NewWordsIntent: AppIntent {
    static var title: LocalizedStringResource = "Get New Words"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        await Classroom.shared.catchUp()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
