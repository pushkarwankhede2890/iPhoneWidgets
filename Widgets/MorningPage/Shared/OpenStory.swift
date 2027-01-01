import AppIntents
import Foundation

/// A story button in the widget. iOS opens the app and runs this there, so the app knows which story was tapped.
/// (Links inside the widget are not used: iOS 27 opened the app without passing the link on.)
struct OpenStoryIntent: AppIntent {
    static var title: LocalizedStringResource = "Read the Story"
    static var isDiscoverable = false
    static var openAppWhenRun: Bool { true } // before iOS 26
    @available(iOS 26.0, *) static var supportedModes: IntentModes { .foreground }

    @Parameter(title: "Address")
    var link: String

    init() { link = "" }
    init(link: String) { self.link = link }

    @MainActor func perform() async throws -> some IntentResult {
        Reader.shared.open(link)
        return .result()
    }
}

/// A headline on the app's own front page.
struct Headline: Equatable, Identifiable {
    var label: String
    var title: String
    var link: String
    var id: String { label }
}

/// The link behind the whole widget, for taps that iOS does not pin to one story.
/// It carries all the headlines, so the app can offer them instead of guessing.
enum WidgetLink {
    static func story(_ link: String) -> URL? { url("open", [URLQueryItem(name: "u", value: link)]) }

    static func page(_ headlines: [Headline]) -> URL? {
        url("page", headlines.flatMap {
            [URLQueryItem(name: "l", value: $0.label), URLQueryItem(name: "t", value: $0.title), URLQueryItem(name: "u", value: $0.link)]
        })
    }

    static func headlines(in url: URL) -> [Headline] {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        func all(_ name: String) -> [String] { items.filter { $0.name == name }.map { $0.value ?? "" } }
        return zip(all("l"), zip(all("t"), all("u"))).map { Headline(label: $0, title: $1.0, link: $1.1) }
    }

    private static func url(_ host: String, _ items: [URLQueryItem]) -> URL? {
        var c = URLComponents()
        c.scheme = "morningpage"
        c.host = host
        c.queryItems = items
        return c.url
    }
}

/// What the app is showing. A tapped story always wins, in whatever order iOS delivers things.
@MainActor final class Reader: ObservableObject {
    static let shared = Reader()
    @Published var article: URL?
    @Published private(set) var headlines: [Headline] = []
    private var tappedAt = Date.distantPast

    func open(_ link: String, now: Date = Date()) {
        guard let url = URL(string: link), ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return }
        tappedAt = now
        article = url
    }

    func open(widgetLink url: URL, now: Date = Date()) {
        if url.host == "page" {
            headlines = WidgetLink.headlines(in: url)
            if now.timeIntervalSince(tappedAt) > 5 { article = nil } // not part of the same tap
        } else if let link = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "u" })?.value {
            open(link, now: now)
        }
    }
}
