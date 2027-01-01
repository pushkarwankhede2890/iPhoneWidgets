import SafariServices
import SwiftUI

@main
struct MyWidgetsApp: App {
    var body: some Scene { WindowGroup { RootView() } }
}

/// Shows the tapped Morning Page article. Otherwise today's headlines, if the newspaper was tapped, and the setup steps.
/// Tapped stories arrive through Reader, in Widgets/MorningPage/Shared.
struct RootView: View {
    @ObservedObject private var reader = Reader.shared
    @Environment(\.scenePhase) private var phase
    /// False for a moment after opening, while iOS is still telling us what was tapped.
    @State private var settled = false

    var body: some View {
        ZStack {
            Color(uiColor: .systemBackground).ignoresSafeArea()
            if let url = reader.article {
                SafariPage(url: url) { reader.article = nil }.id(url).ignoresSafeArea()
            } else if settled {
                ScrollView {
                    VStack(alignment: .leading, spacing: 36) {
                        if !reader.headlines.isEmpty { FrontPage(headlines: reader.headlines) }
                        SetupView()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                }
            }
        }
        .onOpenURL { reader.open(widgetLink: $0) }
        .task(id: phase) {
            if phase == .active {
                try? await Task.sleep(for: .seconds(1.2))
                if !Task.isCancelled { settled = true }
            } else if phase == .background, reader.article == nil {
                settled = false
            }
        }
    }
}

struct FrontPage: View {
    let headlines: [Headline]

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("The Morning Page").font(.system(size: 34, weight: .bold, design: .serif))
            ForEach(headlines) { story in
                Button { Reader.shared.open(story.link) } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(story.label).font(.caption.bold()).tracking(1.2)
                            .foregroundStyle(Color(red: 0.784, green: 0.212, blue: 0.122))
                        Text(story.title).font(.system(.title3, design: .serif).bold()).multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct SetupView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 28) {
            Text("My Widgets").font(.largeTitle.bold())
            Text("Hold an empty spot on your Home Screen, tap Edit, then Add Widget, and choose My Widgets. Swipe sideways to see all three widgets and their sizes.")
            widget("Habit Garden", "leaf.fill", .green,
                   ["Each day you read 10 pages, tap Done today. Tap again the same day to undo it.",
                    "After 14 days your plant blooms. Miss 2 days in a row and it droops until you tap again."])
            widget("The Morning Page", "newspaper.fill", .orange,
                   ["Hold the widget, tap Edit Widget, and paste a Gemini, OpenAI or Claude API key.",
                    "Tap the refresh arrow for an edition now, or wait for 6:00 AM."])
            widget("Flip Card Tutor", "rectangle.on.rectangle.angled", .indigo,
                   ["Hold the widget, tap Edit Widget, and paste an API key here too. Without a key you get built-in starter words.",
                    "Think of the meaning, then tap Flip. Tap Got it if you knew the word, or Again to see it once more later.",
                    "Finish all 5 to keep your streak and move up a level. New words come after midnight."])
            Text("Your days and progress are stored only on this iPhone. Each key is sent only to the company that issued it. Flip Card Tutor also sends the words you have learned to the AI you chose, so it does not repeat them.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func widget(_ name: String, _ icon: String, _ color: Color, _ steps: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label { Text(name) } icon: { Image(systemName: icon).foregroundStyle(color) }
                .font(.title2.bold())
            ForEach(steps, id: \.self) { Text($0) }
        }
    }
}

/// Safari inside the app, with its usual reader, share and open-in-Safari buttons.
private struct SafariPage: UIViewControllerRepresentable {
    let url: URL
    let close: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(close: close) }
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let page = SFSafariViewController(url: url)
        page.delegate = context.coordinator
        return page
    }
    func updateUIViewController(_ page: SFSafariViewController, context: Context) {}

    final class Coordinator: NSObject, SFSafariViewControllerDelegate {
        let close: () -> Void
        init(close: @escaping () -> Void) { self.close = close }
        func safariViewControllerDidFinish(_ controller: SFSafariViewController) { close() }
    }
}
