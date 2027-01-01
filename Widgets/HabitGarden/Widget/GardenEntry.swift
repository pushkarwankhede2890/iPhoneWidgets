import Foundation
import WidgetKit

struct GardenEntry: TimelineEntry {
    var date: Date
    var garden: Garden

    var today: Int { Day.number(date) }
    var sky: Sky { Sky(hour: Calendar.current.component(.hour, from: date)) }
    var isDone: Bool { garden.isDone(on: today) }
    var missed: Int { garden.missed(on: today) }
    var droops: Bool { garden.droops(on: today) }
    var progress: String { "Day \(garden.count) of \(Garden.goal)" }

    /// Shown only in the widget gallery.
    static var sample: GardenEntry {
        let noon = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date()) ?? Date()
        let today = Day.number(noon)
        return GardenEntry(date: noon, garden: Garden(days: Array(today - 6..<today)))
    }
}
