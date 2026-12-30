import SafariServices
import SwiftUI

@main
struct MorningPageApp: App {
    var body: some Scene { WindowGroup { RootView() } }
}

/// Shows the tapped article, or the setup steps when there is none.
struct RootView: View {
    @ObservedObject private var reader = Reader.shared

    var body: some View {
        Group {
            if let url = reader.article {
                SafariPage(url: url) { reader.article = nil }.id(url).ignoresSafeArea()
            } else {
                SetupView()
            }
        }
        .onOpenURL {
            taps.notice("TAP url arrived \($0.absoluteString, privacy: .public)")
            reader.open(widgetLink: $0)
        }
        .onContinueUserActivity("MorningPage") { taps.notice("TAP activity \($0.activityType, privacy: .public) \(String(describing: $0.webpageURL), privacy: .public)") }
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
