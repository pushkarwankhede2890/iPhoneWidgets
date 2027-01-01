import SwiftUI
import WidgetKit

@main
struct HabitGardenBundle: WidgetBundle {
    var body: some Widget { HabitGardenWidget() }
}

struct HabitGardenWidget: Widget {
    private var families: [WidgetFamily] {
        var all: [WidgetFamily] = [.systemSmall, .systemMedium, .systemLarge]
        if #available(iOS 27.0, *) { all.append(.systemExtraLargePortrait) }
        return all
    }

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "HabitGarden", provider: Provider()) { WidgetRoot(entry: $0) }
            .configurationDisplayName("Habit Garden")
            .description("A plant that grows every day you keep a habit.")
            .supportedFamilies(families)
            .contentMarginsDisabled()
    }
}

struct WidgetRoot: View {
    @Environment(\.widgetFamily) private var family
    let entry: GardenEntry

    private var size: GardenSize {
        if #available(iOS 27.0, *), family == .systemExtraLargePortrait { return .extraLarge }
        switch family {
        case .systemSmall: return .small
        case .systemMedium: return .medium
        default: return .large
        }
    }

    var body: some View {
        GardenView(size: size, entry: entry)
            .containerBackground(for: .widget) { Palette.panel }
    }
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> GardenEntry { .sample }

    func getSnapshot(in context: Context, completion: @escaping (GardenEntry) -> Void) {
        completion(context.isPreview ? .sample : GardenEntry(date: Date(), garden: Store.garden))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GardenEntry>) -> Void) {
        let now = Date()
        let garden = Store.garden
        // Four days ahead, so a neglected plant droops on time even if iOS is slow to ask again.
        let dates = [now] + Sky.redraws(after: now, days: 4)
        completion(Timeline(entries: dates.map { GardenEntry(date: $0, garden: garden) },
                            policy: .after(now.addingTimeInterval(86_400))))
    }
}
