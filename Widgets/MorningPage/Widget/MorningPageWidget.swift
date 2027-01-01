import SwiftUI
import WidgetKit

@main
struct MorningPageBundle: WidgetBundle {
    var body: some Widget { MorningPageWidget() }
}

struct MorningPageWidget: Widget {
    private var families: [WidgetFamily] {
        var all: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        if #available(iOS 27.0, *) { all.append(.systemExtraLargePortrait) }
        return all
    }

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "MorningPage", intent: PaperSettings.self, provider: Provider()) { entry in
            WidgetRoot(entry: entry)
        }
        .configurationDisplayName("The Morning Page")
        .description("Three stories and why they matter, every day at 6:00 AM.")
        .supportedFamilies(families)
        .contentMarginsDisabled()
    }
}

struct WidgetRoot: View {
    @Environment(\.widgetFamily) private var family
    let entry: PageEntry

    private var size: PageSize {
        if #available(iOS 27.0, *), family == .systemExtraLargePortrait { return .extraLarge }
        switch family {
        case .systemSmall: return .small
        case .systemMedium: return .medium
        default: return .large
        }
    }

    var body: some View {
        PageView(size: size, entry: entry)
            .containerBackground(for: .widget) { Palette.paper }
            // A tap beside the story buttons: the story on show, or in the full page all of today's headlines.
            .widgetURL(size == .small || size == .medium ? entry.story?.tapURL : entry.edition?.tapURL)
    }
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> PageEntry { .sample }

    func snapshot(for configuration: PaperSettings, in context: Context) async -> PageEntry {
        context.isPreview ? .sample : .current(at: Date())
    }

    func timeline(for configuration: PaperSettings, in context: Context) async -> Timeline<PageEntry> {
        let pasted = configuration.key?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !pasted.isEmpty, pasted != Store.key {
            Store.key = pasted
            Store.askedAt = .distantPast // a new key: ask for reasons now
        }

        await Newsroom.shared.catchUp()

        let now = Date()
        let six = Schedule.next(after: now)
        // Redraw at nightfall for the moon, and at 6:00 AM so the countdown restarts even if iOS is late.
        var dates = [now, six]
        if let dusk = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 19, minute: 0),
                                                matchingPolicy: .nextTime), dusk < six {
            dates.insert(dusk, at: 1)
        }
        let stillDue = Schedule.isDue(edition: Store.edition, addedAt: Store.addedAt, now: now)
        let noReasons = Store.key != nil && Store.edition?.stories.contains { $0.why == nil } == true
        let retry = stillDue ? now.addingTimeInterval(15 * 60) : noReasons ? now.addingTimeInterval(30 * 60) : six
        return Timeline(entries: dates.map { .current(at: $0) }, policy: .after(min(retry, six)))
    }
}
