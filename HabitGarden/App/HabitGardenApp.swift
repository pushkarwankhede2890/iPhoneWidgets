import SwiftUI

@main
struct HabitGardenApp: App {
    var body: some Scene { WindowGroup { SetupView() } }
}

struct SetupView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Habit Garden").font(.largeTitle.bold())
                step(1, "Hold an empty spot on your Home Screen, tap Edit, then Add Widget, and choose Habit Garden.")
                step(2, "Each day you read 10 pages, tap Done today. Tap again the same day to undo it.")
                step(3, "After 14 days your plant blooms. Miss 2 days in a row and it droops until you tap again.")
                Text("Your days are stored only on this iPhone.").font(.footnote).foregroundStyle(.secondary)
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
