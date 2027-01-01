import Foundation

enum Feeds {
    // Business Standard turns apps away from its own feeds, so its headlines come from Google News' public feed.
    static let business = ["https://news.google.com/rss/search?q=site:business-standard.com+(companies+OR+economy+OR+industry)+when:1d&hl=en-IN&gl=IN&ceid=IN:en",
                           "https://www.livemint.com/rss/companies"]
    static let markets = ["https://economictimes.indiatimes.com/markets/rssfeeds/1977021501.cms",
                          "https://www.livemint.com/rss/markets"]
    static let perSection = 8

    static func candidates(for section: Section, now: Date) async -> [Candidate] {
        switch section {
        case .ai: return await hackerNews(now: now)
        case .business: return await firstWorking(business, now: now)
        case .markets: return await firstWorking(markets, now: now)
        }
    }

    private static func firstWorking(_ urls: [String], now: Date) async -> [Candidate] {
        for url in urls {
            if let data = await get(url) {
                let found = shortlist(RSS.parse(data), now: now)
                if !found.isEmpty { return found }
            }
        }
        return []
    }

    private static func hackerNews(now: Date) async -> [Candidate] {
        let since = Int(now.timeIntervalSince1970) - 48 * 3600
        let base = "https://hn.algolia.com/api/v1/"
        async let search = get(base + "search_by_date?tags=story&query=AI&hitsPerPage=40&numericFilters=points%3E30,created_at_i%3E\(since)")
        async let front = get(base + "search?tags=front_page&hitsPerPage=50")
        let hits = [await search, await front].compactMap { $0 }.flatMap(parseHN)
        return pickHN(hits)
    }

    struct HNHit: Decodable {
        var objectID: String
        var title: String?
        var url: String?
        var points: Int?
    }

    static func parseHN(_ data: Data) -> [HNHit] {
        struct Page: Decodable { var hits: [HNHit] }
        return (try? JSONDecoder().decode(Page.self, from: data))?.hits ?? []
    }

    /// Only stories whose title is really about AI, most upvoted first.
    static func pickHN(_ hits: [HNHit]) -> [Candidate] {
        var seen = Set<String>()
        return hits
            .filter { isAboutAI($0.title ?? "") && seen.insert($0.objectID).inserted }
            .sorted { ($0.points ?? 0) > ($1.points ?? 0) }
            .prefix(perSection)
            .map { Candidate(title: $0.title ?? "", summary: "\($0.points ?? 0) points on Hacker News",
                             link: $0.url ?? "https://news.ycombinator.com/item?id=\($0.objectID)", date: nil) }
    }

    static func isAboutAI(_ title: String) -> Bool {
        title.range(of: #"\b(AI|A\.I\.|AGI|LLMs?|GPT[-\w.]*|ChatGPT|OpenAI|Anthropic|Claude|Gemini|DeepSeek|Mistral|Llama|machine learning|neural networks?|language models?)\b"#,
                    options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Keeps feed order and drops anything older than two days, unless that leaves nothing.
    static func shortlist(_ items: [Candidate], now: Date) -> [Candidate] {
        let fresh = items.filter { $0.date.map { now.timeIntervalSince($0) < 48 * 3600 } ?? true }
        return Array((fresh.isEmpty ? items : fresh).prefix(perSection))
    }

    private static func get(_ string: String) async -> Data? {
        guard let url = URL(string: string) else { return nil }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 5)
        request.setValue("MorningPage/1.0", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return data
    }
}

/// A small RSS reader: title, description, link and date for each item.
final class RSS: NSObject, XMLParserDelegate {
    private var items: [Candidate] = []
    private var fields: [String: String] = [:]
    private var text = ""
    private var inItem = false

    static func parse(_ data: Data) -> [Candidate] {
        let reader = RSS()
        let parser = XMLParser(data: data)
        parser.delegate = reader
        parser.parse()
        return reader.items
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String] = [:]) {
        if name == "item" { inItem = true; fields = [:] }
        text = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }
    func parser(_ parser: XMLParser, foundCDATA block: Data) { text += String(decoding: block, as: UTF8.self) }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        guard inItem else { return }
        if name == "item" {
            inItem = false
            var title = Self.clean(fields["title"] ?? "")
            var summary = String(Self.clean(fields["description"] ?? "").prefix(300))
            // Google News adds the paper's name to each headline and repeats the headline as the description.
            if let paper = fields["source"].map(Self.clean), !paper.isEmpty, title.hasSuffix(" - " + paper) {
                title = String(title.dropLast(paper.count + 3))
                summary = ""
            }
            let link = (fields["link"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty, link.hasPrefix("http") {
                items.append(Candidate(title: title, summary: summary,
                                       link: link, date: Self.date(fields["pubDate"] ?? "")))
            }
        } else if fields[name] == nil {
            fields[name] = text
        }
        text = ""
    }

    static func clean(_ raw: String) -> String {
        var s = raw.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        for (entity, plain) in [("&amp;", "&"), ("&nbsp;", " "), ("&quot;", "\""), ("&#39;", "'"), ("&#039;", "'"),
                                ("&apos;", "'"), ("&rsquo;", "’"), ("&lsquo;", "‘"), ("&lt;", "<"), ("&gt;", ">")] {
            s = s.replacingOccurrences(of: entity, with: plain)
        }
        return s.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    static func date(_ raw: String) -> Date? {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        for pattern in ["EEE, d MMM yyyy HH:mm:ss Z", "EEE, d MMM yyyy HH:mm:ss zzz", "yyyy-MM-dd'T'HH:mm:ssXXXXX"] {
            f.dateFormat = pattern
            if let d = f.date(from: raw.trimmingCharacters(in: .whitespacesAndNewlines)) { return d }
        }
        return nil
    }
}
