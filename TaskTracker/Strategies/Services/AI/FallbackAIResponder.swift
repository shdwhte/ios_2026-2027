import Foundation

/// Спершу пробує мережеву модель, а за будь-якої помилки (немає ключа, мережі, невалідна відповідь)
/// переходить на локальний парсер `AIAssistantProtocol`.
struct FallbackAIResponder: AIResponding {
    let remote: AIResponding?
    let fallback: AIAssistantProtocol

    func respond(to text: String) async throws -> AIAssistantResult {
        if let remote, let result = try? await remote.respond(to: text) {
            return result
        }
        if let parsed = fallback.processVoiceInput(text) {
            return AIAssistantResult(
                task: parsed,
                reply: "Додано завдання «\(parsed.title)». ШІ зараз недоступний, тому використано простий розбір."
            )
        }
        return AIAssistantResult(task: nil, reply: "Не вдалося розпізнати завдання. Спробуйте сказати інакше.")
    }
}