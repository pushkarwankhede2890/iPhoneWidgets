import AppIntents
import WidgetKit

struct PaperSettings: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = "Morning Page"
    static var description = IntentDescription("Paste a Gemini, OpenAI or Claude API key once. Every Morning Page widget uses it.")

    @Parameter(title: "AI key (Gemini, OpenAI or Claude)")
    var key: String?
}

struct RefreshIntent: AppIntent {
    static var title: LocalizedStringResource = "Print a New Edition"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        await Newsroom.shared.print(manual: true)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct TurnPageIntent: AppIntent {
    static var title: LocalizedStringResource = "Turn the Page"
    static var isDiscoverable = false

    @Parameter(title: "Step")
    var step: Int

    init() { step = 1 }
    init(step: Int) { self.step = step }

    func perform() async throws -> some IntentResult {
        Store.page = PageEntry.wrap(Store.page + step, count: Store.edition?.stories.count ?? 0)
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
