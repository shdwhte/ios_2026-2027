import Foundation

/// Розбирає текст відповіді моделі (JSON) у `AIAssistantResult`. Чиста функція, легко тестується.
enum AssistantResponseParser {
    enum ParseError: Error { case noJSON, invalidJSON, emptyReply }

    private struct Payload: Decodable {
        let title: String?
        let priority: String?
        let due: String?
        let reply: String
    }

    static let maxReplySentences = 2

    static func parse(_ raw: String, calendar: Calendar = .current) throws -> AIAssistantResult {
        // Модель може обгорнути JSON у ```json … ```, тому беремо від першої "{" до останньої "}".
        guard let start = raw.firstIndex(of: "{"),
              let end = raw.lastIndex(of: "}"),
              start < end else { throw ParseError.noJSON }
        guard let data = String(raw[start...end]).data(using: .utf8),
              let payload = try? JSONDecoder().decode(Payload.self, from: data) else {
            throw ParseError.invalidJSON
        }

        let reply = limitSentences(payload.reply, max: maxReplySentences)
        guard !reply.isEmpty else { throw ParseError.emptyReply }

        var task: ParsedTask?
        if let title = payload.title?.trimmingCharacters(in: .whitespacesAndNewlines), !title.isEmpty {
            task = ParsedTask(
                title: title,
                priority: priority(from: payload.priority),
                dueDate: payload.due.flatMap { date(from: $0, calendar: calendar) }
            )
        }
        return AIAssistantResult(task: task, reply: reply)
    }

    /// Жорстке обмеження «1–2 речення»: промпт просить про це модель, а цей код гарантує.
    static func limitSentences(_ text: String, max: Int) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var sentences: [String] = []
        trimmed.enumerateSubstrings(in: trimmed.startIndex..., options: .bySentences) { sub, _, _, stop in
            if let sub {
                sentences.append(sub)
                if sentences.count >= max { stop = true }
            }
        }
        let joined = sentences.joined().trimmingCharacters(in: .whitespacesAndNewlines)
        return joined.isEmpty ? trimmed : joined
    }

    private static func priority(from value: String?) -> Priority {
        switch value?.lowercased() {
        case "high": return .high
        case "low": return .low
        default: return .medium
        }
    }

    private static func date(from value: String, calendar: Calendar) -> Date? {
        let formats: [(String, Bool)] = [("yyyy-MM-dd HH:mm", false),
                                         ("yyyy-MM-dd'T'HH:mm", false),
                                         ("yyyy-MM-dd", true)]
        for (format, dateOnly) in formats {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.calendar = calendar
            f.timeZone = calendar.timeZone
            f.dateFormat = format
            if let date = f.date(from: value.trimmingCharacters(in: .whitespaces)) {
                // Лише дата без часу: ставимо 18:00, як і в DeadlineExtractor.
                return dateOnly ? calendar.date(bySettingHour: 18, minute: 0, second: 0, of: date) : date
            }
        }
        return nil
    }
}