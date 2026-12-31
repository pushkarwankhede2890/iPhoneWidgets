import SwiftUI

@main
struct FlipCardTutorApp: App {
    var body: some Scene { WindowGroup { SetupView() } }
}

struct SetupView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Flip Card Tutor").font(.largeTitle.bold())
                step(1, "Hold an empty spot on your Home Screen, tap Edit, then Add Widget, and choose Flip Card Tutor.")
                step(2, "Hold the widget, tap Edit Widget and paste a Claude, Gemini or OpenAI API key. Without a key you get built-in starter words.")
                step(3, "Think of the meaning, then tap Flip. Tap Got it if you knew the word, or Again to see it once more later.")
                step(4, "Finish all 5 to keep your streak and move up a level. New words come after midnight.")
                Text("Your progress is stored only on this iPhone. The words you have learned are sent to the AI you chose, so it does not repeat them.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(n)").font(.title2.bold())
            Text(text)
        }
    }
}
