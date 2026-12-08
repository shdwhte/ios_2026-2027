import XCTest
@testable import TaskTracker

final class AnthropicAssistantClientTests: XCTestCase {

    private let config = AnthropicConfig(apiKey: "test-key")

    private func response(status: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: AnthropicAssistantClient.endpoint, statusCode: status,
                        httpVersion: nil, headerFields: nil)!
    }

    private func body(withModelText text: String) -> Data {
        let object: [String: Any] = ["content": [["type": "text", "text": text]]]
        return try! JSONSerialization.data(withJSONObject: object)
    }

    func testRequestHasModelLimitHeadersAndUserText() throws {
        let client = AnthropicAssistantClient(config: config)
        let request = try client.makeRequest(for: "купити молоко")

        XCTAssertEqual(request.httpMethod, "POST")
        XCTAssertEqual(request.value(forHTTPHeaderField: "x-api-key"), "test-key")
        XCTAssertEqual(request.value(forHTTPHeaderField: "anthropic-version"), "2023-06-01")

        let json = try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: Any]
        XCTAssertEqual(json["model"] as? String, "claude-haiku-5-5")
        XCTAssertEqual(json["max_tokens"] as? Int, 500)   // вимога: максимум 500 токенів
        let messages = json["messages"] as! [[String: String]]
        XCTAssertEqual(messages.first?["content"], "купити молоко")
    }

    func testSystemPromptAsksForShortReply() {
        let prompt = AnthropicAssistantClient(config: config).systemPrompt()
        XCTAssertTrue(prompt.contains("at most 2 short sentences"))
    }

    func testSuccessfulResponseIsParsed() async throws {
        let modelText = #"{"title":"Молоко","priority":"low","due":null,"reply":"Додала."}"#
        let client = AnthropicAssistantClient(config: config, transport: { [self] _ in
            (body(withModelText: modelText), response(status: 200))
        })
        let result = try await client.respond(to: "молоко")
        XCTAssertEqual(result.task?.title, "Молоко")
        XCTAssertEqual(result.reply, "Додала.")
    }

    func testBadStatusThrows() async {
        let client = AnthropicAssistantClient(config: config, transport: { [self] _ in
            (Data(), response(status: 401))
        })
        do {
            _ = try await client.respond(to: "молоко")
            XCTFail("Очікувалась помилка")
        } catch {
            // очікувано
        }
    }

    func testConfigIgnoresUnresolvedPlaceholder() {
        // Якщо xcconfig не підключено, в Info.plist лишається "$(ANTHROPIC_API_KEY)": це не ключ.
        XCTAssertNil(AnthropicConfig.fromBundle(Bundle(for: AnthropicAssistantClientTests.self)))
    }
}