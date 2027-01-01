import AppIntents
import Foundation
import Security
import WidgetKit

/// Kept by the widget itself. Every Flip Card Tutor widget on the phone shows the same cards.
enum Store {
    private static let d = UserDefaults.standard
    /// A file, because the list of learned words grows every day.
    private static let file = URL.applicationSupportDirectory.appending(path: "tutor.json")

    /// Nil only when progress exists but cannot be read, so it is never overwritten by an empty start.
    private static func load() -> Tutor? {
        guard FileManager.default.fileExists(atPath: file.path) else { return Tutor() }
        return (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Tutor.self, from: $0) }
    }

    static var tutor: Tutor { load() ?? Tutor() }

    /// One change at a time: a tap can land while new words are arriving.
    @MainActor static func update(_ change: (inout Tutor) -> Void) {
        guard var tutor = load() else { return }
        change(&tutor)
        try? FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        try? JSONEncoder().encode(tutor).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    /// Why the last request for words failed, in words for the reader.
    static var problem: String? {
        get { d.string(forKey: "problem") }
        set { d.set(newValue, forKey: "problem") }
    }
    static var askedAt: Date {
        get { d.object(forKey: "askedAt") as? Date ?? .distantPast }
        set { d.set(newValue, forKey: "askedAt") }
    }

    // Readable while the phone is locked (after its first unlock), so new words can arrive at midnight.
    static var key: String? {
        get {
            var result: CFTypeRef?
            let query = item.merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { $1 }
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                  let data = result as? Data else { return nil }
            return String(data: data, encoding: .utf8)
        }
        set {
            SecItemDelete(item as CFDictionary)
            guard let newValue else { return }
            let new = item.merging([kSecValueData: Data(newValue.utf8),
                                    kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]) { $1 }
            SecItemAdd(new as CFDictionary, nil)
        }
    }
    private static let item: [CFString: Any] = [kSecClass: kSecClassGenericPassword,
                                                kSecAttrService: "FlipCardTutor", kSecAttrAccount: "ai-key"]
}

/// Deals each day's words, one request at a time: several widgets asking at midnight share one.
actor Classroom {
    static let shared = Classroom()
    static let retry: TimeInterval = 25 * 60
    private var running: (task: Task<Void, Never>, since: Date)?

    func catchUp(now: Date = Date()) async {
        let today = Day.number(now)
        // Built-in words go down first, so a slow AI never leaves an empty card.
        await Store.update {
            if $0.refreshWords(from: Starters.levels) { Store.askedAt = .distantPast }
            guard $0.needsDeal(on: today) else { return }
            $0.deal(on: today, from: Starters.levels)
            Store.askedAt = .distantPast
        }
        guard Store.tutor.wanted > 0, let key = Store.key else { return }
        // iOS can freeze a widget mid-request, so never wait on an old one.
        if let running, now.timeIntervalSince(running.since) < 40 { return await running.task.value }
        guard now.timeIntervalSince(Store.askedAt) > Self.retry else { return }
        let task = Task { await Self.ask(key: key) }
        running = (task, now)
        await task.value
        if running?.since == now { running = nil }
    }

    private static func ask(key: String) async {
        Store.askedAt = Date()
        Store.problem = "the AI took too long" // stands if iOS cuts us off
        let tutor = Store.tutor
        let used = tutor.learned + tutor.queue.filter { !$0.filler }
        let answer = await Teacher.write(tutor.wanted, level: tutor.level, avoiding: used.map(\.word), key: key)
        Store.problem = answer.problem
        await Store.update { $0.fill(with: answer.cards) }
    }
}
