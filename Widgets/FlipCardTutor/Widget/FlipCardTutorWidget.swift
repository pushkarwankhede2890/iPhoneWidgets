import SwiftUI
import WidgetKit

@main
struct FlipCardTutorBundle: WidgetBundle {
    var body: some Widget { FlipCardTutorWidget() }
}

struct FlipCardTutorWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "FlipCardTutor", intent: TutorSettings.self, provider: Provider()) { WidgetRoot(entry: $0) }
            .configurationDisplayName("Flip Card Tutor")
            .description("Five new English words a day, with Hindi meanings.")
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
            .contentMarginsDisabled()
    }
}

struct WidgetRoot: View {
    @Environment(\.widgetFamily) private var family
    let entry: CardEntry

    var body: some View {
        CardView(size: family == .systemSmall ? .small : family == .systemMedium ? .medium : .large, entry: entry)
            .containerBackground(for: .widget) { Palette.desk }
    }
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CardEntry { .sample }

    func snapshot(for configuration: TutorSettings, in context: Context) async -> CardEntry {
        context.isPreview ? .sample : .current(at: Date())
    }

    func timeline(for configuration: TutorSettings, in context: Context) async -> Timeline<CardEntry> {
        let pasted = configuration.key?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !pasted.isEmpty, pasted != Store.key {
            Store.key = pasted
            Store.askedAt = .distantPast // a new key: ask for words now
        }

        await Classroom.shared.catchUp()

        let now = Date()
        let midnight = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)
            ?? now.addingTimeInterval(86_400)
        // The midnight entry offers new words and drops a broken streak even if iOS is slow to ask again.
        let entries = [now, midnight].map { CardEntry.current(at: $0) }
        let waiting = Store.key != nil && Store.tutor.wanted > 0
        return Timeline(entries: entries, policy: .after(waiting ? min(midnight, now.addingTimeInterval(Classroom.retry + 60)) : midnight))
    }
}
