import SafariServices
import SwiftUI

@main
struct MorningPageApp: App {
    var body: some Scene { WindowGroup { SetupView() } }
}

struct SetupView: View {
    @State private var article: Article?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("The Morning Page")
                    .font(.system(size: 34, weight: .bold, design: .serif))
                step(1, "Hold an empty spot on your Home Screen, tap Edit, then Add Widget, and choose Morning Page.")
                step(2, "Hold the widget, tap Edit Widget, and paste a Gemini, OpenAI or Claude API key. You only need to do this on one widget.")
                step(3, "Tap the refresh arrow for an edition now, or wait for 6:00 AM.")
                Text("Your key is stored on this iPhone and sent only to the company that issued it.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        // Tapping a story in the widget lands here and goes straight to the article.
        .onOpenURL { url in
            guard let story = Article(widgetLink: url) else { return }
            var instantly = Transaction()
            instantly.disablesAnimations = true
            withTransaction(instantly) { article = story }
        }
        .fullScreenCover(item: $article) { SafariPage(url: $0.url).ignoresSafeArea() }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(n)").font(.system(.title2, design: .serif).bold())
            Text(text)
        }
    }
}

/// The source page carried by a widget link: morningpage://open?u=<web address>
struct Article: Identifiable {
    let url: URL
    var id: URL { url }

    init?(widgetLink: URL) {
        guard let raw = URLComponents(url: widgetLink, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "u" })?.value,
              let url = URL(string: raw), ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return nil }
        self.url = url
    }
}

/// Safari inside the app, with its usual reader, share and open-in-Safari buttons.
private struct SafariPage: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController { SFSafariViewController(url: url) }
    func updateUIViewController(_ page: SFSafariViewController, context: Context) {}
}
