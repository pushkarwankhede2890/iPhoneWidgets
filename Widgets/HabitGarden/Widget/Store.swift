import AppIntents
import Foundation
import WidgetKit

/// Kept by the widget itself. Every Habit Garden widget on the phone shows the same plant.
enum Store {
    private static let key = "garden"

    static var garden: Garden {
        get {
            UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Garden.self, from: $0) } ?? Garden()
        }
        set { UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: key) }
    }
}

struct ToggleDoneIntent: AppIntent {
    static var title: LocalizedStringResource = "Done Today"
    static var isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        Store.garden.toggle(on: Day.number(Date()))
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

struct NewPlantIntent: AppIntent {
    static var title: LocalizedStringResource = "New Plant"
    static var isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        Store.garden.startNewPlant()
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}
