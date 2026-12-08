import Foundation

/// Результат роботи ШІ: завдання (якщо воно розпізнане) і відповідь користувачу.
struct AIAssistantResult: Equatable {
    let task: ParsedTask?
    let reply: String
}

/// Асинхронний ШІ-помічник (мережева модель). Окремо від синхронного `AIAssistantProtocol`,
/// який лишається простим локальним парсером.
protocol AIResponding {
    func respond(to text: String) async throws -> AIAssistantResult
}