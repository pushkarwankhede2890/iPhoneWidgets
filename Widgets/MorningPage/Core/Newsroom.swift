import Foundation
import Security

/// What the widget remembers between wake-ups. Every size shares it.
enum Store {
    private static let d = UserDefaults.standard

    static var edition: Edition? {
        get { d.data(forKey: "edition").flatMap { try? JSONDecoder().decode(Edition.self, from: $0) } }
        set { d.set(try? JSONEncoder().encode(newValue), forKey: "edition") }
    }
    /// True when the saved paper is from an older version of the widget, with different sections.
    static var editionIsOutdated: Bool { d.data(forKey: "edition") != nil && edition == nil }

    /// Why the last request for reasons failed, in words for the reader.
    static var aiProblem: String? {
        get { d.string(forKey: "aiProblem") }
        set { d.set(newValue, forKey: "aiProblem") }
    }
    static var askedAt: Date {
        get { d.object(forKey: "askedAt") as? Date ?? .distantPast }
        set { d.set(newValue, forKey: "askedAt") }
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
    private var running: (task: Task<Bool, Never>, since: Date, printing: Bool)?

    /// Prints the 6:00 AM paper, or fills in reasons that are still missing.
    func catchUp(now: Date = Date()) async {
        if Store.editionIsOutdated || Schedule.isDue(edition: Store.edition, addedAt: Store.addedAt, now: now) {
            await print(manual: false)
        } else if Self.shouldAskAgain(now: now) {
            await run(printing: false) { await Self.addReasons() }
        }
    }

    @discardableResult
    func print(manual: Bool) async -> Bool { await run(printing: true) { await Self.makeEdition(manual: manual) } }

    @discardableResult
    private func run(printing: Bool, _ work: @escaping @Sendable () async -> Bool) async -> Bool {
        // iOS can freeze a widget mid-request, so never wait on an old run. A refresh doesn't wait for reasons either.
        if let running, running.printing || !printing, Date().timeIntervalSince(running.since) < 40 { return await running.task.value }
        let since = Date()
        let task = Task { await work() }
        running = (task, since, printing)
        let ok = await task.value
        if running?.since == since { running = nil }
        return ok
    }

    static func shouldAskAgain(now: Date) -> Bool {
        guard Store.key != nil, let edition = Store.edition, edition.stories.contains(where: { $0.why == nil }) else { return false }
        return now.timeIntervalSince(Store.askedAt) > 25 * 60
    }

    private static func makeEdition(manual: Bool) async -> Bool {
        let now = Date()
        async let ai = Feeds.candidates(for: .ai, now: now)
        async let business = Feeds.candidates(for: .business, now: now)
        async let markets = Feeds.candidates(for: .markets, now: now)
        var lists: [Section: [Candidate]] = [.ai: await ai, .business: await business, .markets: await markets]
        guard lists.values.contains(where: { !$0.isEmpty }) else {
            Store.lastTryFailed = true // keep the paper we have
            return false
        }
        if manual, let old = Store.edition { lists = withoutRepeats(lists, of: old) }
        // Save the headlines first, so a slow AI never costs you the new edition.
        let printedAt = Schedule.stamp(now: now, manual: manual)
        Store.edition = assemble(lists, [:], printedAt: printedAt)
        Store.page = 0
        Store.lastTryFailed = false
        let answer = await ask(lists)
        // A newer edition may have been printed while the AI was thinking.
        if !answer.choices.isEmpty, let saved = Store.edition, abs(saved.printedAt.timeIntervalSince(printedAt)) < 1 {
            Store.edition = assemble(lists, answer.choices, printedAt: printedAt)
        }
        return true
    }

    /// Reasons for the stories already on the page.
    private static func addReasons() async -> Bool {
        let missing = (Store.edition?.stories ?? []).filter { $0.why == nil }
        let lists = Dictionary(uniqueKeysWithValues: missing.map {
            ($0.section, [Candidate(title: $0.headline, summary: $0.summary ?? "", link: $0.link, date: nil)])
        })
        let choices = await ask(lists).choices
        guard var edition = Store.edition else { return false } // read again: it may have changed meanwhile
        for story in missing {
            if let i = edition.stories.firstIndex(where: { $0.link == story.link && $0.section == story.section }), let c = choices[story.section] {
                edition.stories[i].why = c.why
            }
        }
        Store.edition = edition
        return !choices.isEmpty
    }

    private static func ask(_ lists: [Section: [Candidate]]) async -> Editor.Answer {
        guard let key = Store.key else { return Editor.Answer() }
        Store.askedAt = Date()
        Store.aiProblem = "The AI took too long. Tap refresh." // stands if iOS cuts us off
        let answer = await Editor.choose(from: lists, key: key)
        Store.aiProblem = answer.problem
        return answer
    }

    /// A refresh by hand should bring different stories, as long as the feed has any.
    static func withoutRepeats(_ lists: [Section: [Candidate]], of old: Edition) -> [Section: [Candidate]] {
        var out = lists
        for (section, list) in lists {
            let fresh = list.filter { $0.link != old.story(section)?.link }
            if !fresh.isEmpty { out[section] = fresh }
        }
        return out
    }

    static func assemble(_ lists: [Section: [Candidate]], _ choices: [Section: Editor.Choice], printedAt: Date) -> Edition {
        Edition(printedAt: printedAt, stories: Section.allCases.compactMap { s in
            guard let list = lists[s], let first = list.first else { return nil }
            let c = choices[s].map { list[$0.pick] } ?? first
            return Story(section: s, headline: c.title, link: c.link, why: choices[s]?.why, summary: c.summary)
        })
    }
}
