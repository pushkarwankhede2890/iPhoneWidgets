import Foundation
import Security

/// What the widget remembers between wake-ups. Every size shares it.
enum Store {
    private static let d = UserDefaults.standard

    static var edition: Edition? {
        get { d.data(forKey: "edition").flatMap { try? JSONDecoder().decode(Edition.self, from: $0) } }
        set { d.set(try? JSONEncoder().encode(newValue), forKey: "edition") }
    }
    static var page: Int {
        get { d.integer(forKey: "page") }
        set { d.set(newValue, forKey: "page") }
    }
    static var lastTryFailed: Bool {
        get { d.bool(forKey: "failed") }
        set { d.set(newValue, forKey: "failed") }
    }
    static var addedAt: Date {
        if let date = d.object(forKey: "addedAt") as? Date { return date }
        let now = Date()
        d.set(now, forKey: "addedAt")
        return now
    }

    // Readable while the phone is locked (after its first unlock), so 6:00 AM works.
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
                                                kSecAttrService: "MorningPage", kSecAttrAccount: "ai-key"]
}

/// Prints editions, one at a time: several widgets asking at 6:00 AM share one run.
actor Newsroom {
    static let shared = Newsroom()
    private var running: Task<Bool, Never>?

    func printIfDue(now: Date = Date()) async {
        let due = Schedule.isDue(edition: Store.edition, addedAt: Store.addedAt, now: now)
        if due { _ = await print(manual: false) }
    }

    @discardableResult
    func print(manual: Bool) async -> Bool {
        if let running { return await running.value }
        let task = Task { await Self.makeEdition(manual: manual) }
        running = task
        let ok = await task.value
        running = nil
        return ok
    }

    private static func makeEdition(manual: Bool) async -> Bool {
        let now = Date()
        async let ai = Feeds.candidates(for: .ai, now: now)
        async let cricket = Feeds.candidates(for: .cricket, now: now)
        async let markets = Feeds.candidates(for: .markets, now: now)
        let lists: [Section: [Candidate]] = [.ai: await ai, .cricket: await cricket, .markets: await markets]
        guard lists.values.contains(where: { !$0.isEmpty }) else {
            Store.lastTryFailed = true // keep yesterday's paper
            return false
        }
        var choices: [Section: Editor.Choice] = [:]
        if let key = Store.key { choices = await Editor.choose(from: lists, key: key) }
        Store.edition = assemble(lists, choices, printedAt: Schedule.stamp(now: now, manual: manual))
        Store.page = 0
        Store.lastTryFailed = false
        return true
    }

    static func assemble(_ lists: [Section: [Candidate]], _ choices: [Section: Editor.Choice], printedAt: Date) -> Edition {
        Edition(printedAt: printedAt, stories: Section.allCases.compactMap { s in
            guard let list = lists[s], let first = list.first else { return nil }
            let c = choices[s].map { list[$0.pick] } ?? first
            return Story(section: s, headline: c.title, link: c.link, why: choices[s]?.why)
        })
    }
}
