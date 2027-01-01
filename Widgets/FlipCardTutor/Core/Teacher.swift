import Foundation

/// Which AI writes the words. The pasted key decides.
enum AIProvider: CaseIterable {
    case gemini, openAI, claude

    init(key: String) {
        if key.hasPrefix("sk-ant-") { self = .claude } else if key.hasPrefix("sk-") { self = .openAI } else { self = .gemini }
    }

    /// The first is used normally. Gemini counts its free limit per model, so a second one is a real backup.
    var models: [String] {
        switch self {
        case .gemini: return ["gemini-helium", "gemini-3.5-flash-lite"]
        case .openAI: return ["gpt-6-luna"]
        case .claude: return ["claude-opus-5-6"]
        }
    }

    var url: URL {
        switch self {
        case .gemini: return URL(string: "https://generativelanguage.googleapis.com/v1beta/interactions")!
        case .openAI: return URL(string: "https://api.openai.com/v1/responses")!
        case .claude: return URL(string: "https://api.anthropic.com/v1/messages")!
        }
    }

    func headers(key: String) -> [String: String] {
        switch self {
        case .gemini: return ["x-goog-api-key": key, "Api-Revision": "2026-05-20"]
        case .openAI: return ["Authorization": "Bearer \(key)"]
        case .claude: return ["x-api-key": key, "anthropic-version": "2026-10-21",
                              "anthropic-beta": "server-side-fallback-2026-07-01"]
        }
    }

    func body(model: String, system: String, request: String, schema: [String: Any]) -> [String: Any] {
        switch self {
        case .gemini:
            return ["model": model, "store": false, "system_instruction": system, "input": request,
                    "generation_config": ["thinking_level": "minimal"],
                    "response_format": ["type": "text", "mime_type": "application/json", "schema": schema]]
        case .openAI:
            return ["model": model, "store": false, "reasoning": ["effort": "low"],
                    "input": [["role": "system", "content": system], ["role": "user", "content": request]],
                    "text": ["format": ["type": "json_schema", "name": "words", "strict": true, "schema": schema]]]
        case .claude:
            return ["model": model, "max_tokens": 16000, "fallbacks": "default", "system": system,
                    "output_config": ["effort": "low", "format": ["type": "json_schema", "schema": schema]],
                    "messages": [["role": "user", "content": request]]]
        }
    }

    /// The text of a finished answer. Nil if it was refused or cut short.
    func answer(in reply: [String: Any]) -> String? {
        func texts(_ blocks: Any?, _ type: String) -> [String] {
            (blocks as? [[String: Any]] ?? []).filter { $0["type"] as? String == type }.compactMap { $0["text"] as? String }
        }
        switch self {
        case .gemini:
            guard reply["status"] as? String == "completed" else { return nil }
            let steps = (reply["steps"] as? [[String: Any]] ?? []).filter { $0["type"] as? String == "model_output" }
            return texts(steps.last?["content"], "text").joined()
        case .openAI:
            guard reply["status"] as? String == "completed" else { return nil }
            let messages = (reply["output"] as? [[String: Any]] ?? []).filter { $0["type"] as? String == "message" }
            return texts(messages.last?["content"], "output_text").joined()
        case .claude:
            guard reply["stop_reason"] as? String == "end_turn" else { return nil }
            return texts(reply["content"], "text").last
        }
    }
}

/// One request a day: the AI writes the new flashcards.
enum Teacher {
    struct Answer { var cards: [Card] = []; var problem: String? }

    /// Tries the backup model if the first is busy or over its limit. Widgets get about 30 seconds in all.
    static func write(_ count: Int, level: Int, avoiding used: [String], key: String) async -> Answer {
        let provider = AIProvider(key: key)
        let deadline = Date().addingTimeInterval(24)
        var problem: String?
        for model in provider.models {
            let left = deadline.timeIntervalSinceNow
            guard left > 3 else { break }
            var request = URLRequest(url: provider.url, timeoutInterval: model == provider.models.last ? left : min(left, 14))
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            for (name, value) in provider.headers(key: key) { request.setValue(value, forHTTPHeaderField: name) }
            request.httpBody = try? JSONSerialization.data(
                withJSONObject: body(count, level: level, avoiding: used, provider: provider, model: model))
            guard let (data, response) = try? await URLSession.shared.data(for: request) else {
                problem = "the AI took too long"
                continue
            }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 200 {
                let cards = parse(data, provider: provider)
                if !cards.isEmpty { return Answer(cards: cards) }
            }
            problem = explain(status, String(decoding: data, as: UTF8.self))
            if problem?.hasPrefix("AI key refused") == true { break } // another model would refuse it too
        }
        return Answer(problem: problem)
    }

    /// Follows "Starter word · " on the card.
    static func explain(_ status: Int, _ body: String) -> String {
        if status == 401 || status == 403 || body.contains("API_KEY_INVALID") { return "AI key refused (\(status))" }
        switch status {
        case 200: return "the AI’s reply was unusable"
        case 429: return "AI limit reached"
        case 500...: return "the AI is busy (\(status))"
        default:
            let json = try? JSONSerialization.jsonObject(with: Data(body.utf8))
            let reply = json as? [String: Any] ?? (json as? [[String: Any]])?.first // Gemini sends a list
            let message = (reply?["error"] as? [String: Any])?["message"] as? String ?? ""
            return "AI error \(status) \(message.prefix(60))".trimmingCharacters(in: .whitespaces)
        }
    }

    static func body(_ count: Int, level: Int, avoiding used: [String], provider: AIProvider, model: String) -> [String: Any] {
        let fields = ["word", "say", "meaning", "hindi", "example"]
        var properties: [String: Any] = Dictionary(uniqueKeysWithValues: fields.map { ($0, ["type": "string"]) })
        properties["synonyms"] = ["type": "array", "items": ["type": "string"]]
        let card: [String: Any] = ["type": "object", "properties": properties,
                                   "required": fields + ["synonyms"], "additionalProperties": false]
        let schema: [String: Any] = ["type": "object", "properties": ["cards": ["type": "array", "items": card]],
                                     "required": ["cards"], "additionalProperties": false]
        let system = """
            You write English vocabulary flashcards for one adult Hindi speaker in India who wants to speak English \
            confidently in everyday conversation and at work. The cards are shown on a small phone widget.
            Levels run from 1 to 10:
            1-3: medium, expressive words such as candid, mitigate, tenacious (CEFR B2 to C1).
            4-7: difficult, precise words such as corroborate, precarious, superfluous (C1).
            8-10: very difficult, sophisticated words such as equivocate, sagacious, intransigent (C2).
            The learner already speaks fair English and finds easy words a waste of time. Even at level 1, never use a word \
            most office workers in India already know, such as improve, polite, confident, efficient or priority.
            For each card:
            - word: one English word, or a common phrase of two or three words at most 18 characters long. Capitalise the first letter.
            - say: a simple respelling with the stressed part in capitals, like muh-TIK-yuh-luhs. No phonetic alphabet.
            - meaning: plain English, simpler than the word itself, at most 38 characters, no full stop.
            - hindi: the natural Hindi meaning in Devanagari, at most 28 characters.
            - example: something a person would really say, using the word in the same sense, at most 45 characters.
            - synonyms: two or three short ones that fit the same sense.
            Mix verbs, adjectives, nouns and phrases, on different topics. Choose challenging words that educated people still use in speech or serious writing, not obsolete ones.
            """
        // More than needed, in case some repeat or do not fit.
        var request = "Write \(count + 3) cards for level \(level)."
        if !used.isEmpty { request += "\nThe learner already has these, so do not use them or their other forms: \(used.joined(separator: ", "))" }
        return provider.body(model: model, system: system, request: request, schema: schema)
    }

    static func parse(_ data: Data, provider: AIProvider) -> [Card] {
        guard let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let text = provider.answer(in: reply),
              let json = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else { return [] }
        return (json["cards"] as? [[String: Any]] ?? []).compactMap(card)
    }

    /// Nil when something is missing or too long for the widget.
    private static func card(_ json: [String: Any]) -> Card? {
        func text(_ key: String, _ limit: Int) -> String? {
            guard let s = (json[key] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !s.isEmpty, s.count <= limit else { return nil }
            return s
        }
        guard let word = text("word", 20), let say = text("say", 32), let meaning = text("meaning", 60),
              let hindi = text("hindi", 45), hindi.unicodeScalars.contains(where: { (0x900...0x97F).contains($0.value) }),
              let example = text("example", 75) else { return nil }
        let synonyms = (json["synonyms"] as? [String] ?? []).filter { !$0.isEmpty && $0.count <= 20 }
        guard synonyms.count >= 2 else { return nil }
        return Card(word: word, say: say, meaning: meaning, hindi: hindi, example: example, synonyms: Array(synonyms.prefix(3)))
    }
}
