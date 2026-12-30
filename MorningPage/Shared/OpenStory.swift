import AppIntents
import Foundation

/// A story button in the widget. iOS opens the app and runs this there, so the app knows which story was tapped.
/// (Links inside the widget are not used: iOS 27 opened the app without passing the link on.)
struct OpenStoryIntent: AppIntent {
    static var title: LocalizedStringResource = "Read the Story"
    static var isDiscoverable = false
    static var openAppWhenRun = true

    @Parameter(title: "Address")
    var link: String

    init() { link = "" }
    init(link: String) { self.link = link }

    @MainActor func perform() async throws -> some IntentResult {
        Reader.shared.open(link)
        return .result()
    }
}

/// The article the app is showing, if any.
@MainActor final class Reader: ObservableObject {
    static let shared = Reader()
    @Published var article: URL?

    func open(_ link: String) {
        guard let url = URL(string: link), ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return }
        article = url
    }

    /// morningpage://open?u=<web address>, used when the tap lands outside a story button.
    func open(widgetLink: URL) {
        let items = URLComponents(url: widgetLink, resolvingAgainstBaseURL: false)?.queryItems
        if let link = items?.first(where: { $0.name == "u" })?.value { open(link) }
    }
}
