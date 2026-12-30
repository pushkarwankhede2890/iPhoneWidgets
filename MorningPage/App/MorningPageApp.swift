import SafariServices
import SwiftUI

@main
struct MorningPageApp: App {
    var body: some Scene { WindowGroup { RootView() } }
}

/// Shows the tapped article. Otherwise today's headlines, or the setup steps if the app was opened by its icon.
struct RootView: View {
    @ObservedObject private var reader = Reader.shared
    @Environment(\.scenePhase) private var phase
    /// False for a moment after opening, while iOS is still telling us what was tapped.
    @State private var settled = false

    var body: some View {
        ZStack {
            Color(red: 0.957, green: 0.937, blue: 0.886).ignoresSafeArea()
            if let url = reader.article {
                SafariPage(url: url) { reader.article = nil }.id(url).ignoresSafeArea()
            } else if settled {
                Group { if reader.headlines.isEmpty { SetupView() } else { FrontPage(headlines: reader.headlines) } }
                    .environment(\.colorScheme, .light)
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
        ScrollView {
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
            .padding(24)
        }
    }
}

struct SetupView: View {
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
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(n)").font(.system(.title2, design: .serif).bold())
            Text(text)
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
