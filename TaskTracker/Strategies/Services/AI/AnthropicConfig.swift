import Foundation

struct AnthropicConfig: Equatable {
    static let defaultModel = "claude-haiku-5-5"
    static let maxTokens = 500

    let apiKey: String
    let model: String
    let maxTokens: Int

    init(apiKey: String, model: String = AnthropicConfig.defaultModel, maxTokens: Int = AnthropicConfig.maxTokens) {
        self.apiKey = apiKey
        self.model = model
        self.maxTokens = maxTokens
    }

    /// Ключ береться з Info.plist (`ANTHROPIC_API_KEY` = `$(ANTHROPIC_API_KEY)` із Secrets.xcconfig).
    /// Якщо ключа немає, повертає nil, і застосунок працює на локальному парсері.
    static func fromBundle(_ bundle: Bundle = .main) -> AnthropicConfig? {
        guard let key = bundle.object(forInfoDictionaryKey: "ANTHROPIC_API_KEY") as? String else { return nil }
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        // Якщо xcconfig не підключено, у plist лишається буквальне "$(ANTHROPIC_API_KEY)".
        guard !trimmed.isEmpty, !trimmed.hasPrefix("$(") else { return nil }
        return AnthropicConfig(apiKey: trimmed)
    }
}