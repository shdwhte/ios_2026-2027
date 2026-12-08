import XCTest
@testable import TaskTracker

final class AssistantFlowTests: XCTestCase {

    private final class Spy: TaskListInteractorOutputProtocol {
        var loaded: [TaskItem] = []
        var errors: [String] = []
        var replies: [String] = []
        func didLoad(tasks: [TaskItem]) { loaded = tasks }
        func didFail(message: String) { errors.append(message) }
        func didRemoveCompleted(count: Int) {}
        func didReceiveAssistantReply(_ reply: String) { replies.append(reply) }
    }

    private struct StubResponder: AIResponding {
        var result: AIAssistantResult?
        var error: Error?
        func respond(to text: String) async throws -> AIAssistantResult {
            if let error { throw error }
            return result!
        }
    }

    private struct FailingRemote: AIResponding {
        func respond(to text: String) async throws -> AIAssistantResult { throw URLError(.notConnectedToInternet) }
    }

    private let fixedNow = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeSUT(responder: AIResponding, repo: MockTaskRepository = MockTaskRepository(), spy: Spy) -> TaskListInteractor {
        let sut = TaskListInteractor(repository: repo,
                                     assistant: MockAIAssistant(result: nil),
                                     now: { [fixedNow] in fixedNow },
                                     responder: responder)
        sut.output = spy
        return sut
    }

    // MARK: Interactor + ШІ

    func testAssistantAddsTaskAndReplies() async {
        let repo = MockTaskRepository(), spy = Spy()
        let parsed = ParsedTask(title: "Молоко", priority: .high, dueDate: fixedNow.addingTimeInterval(3600))
        let sut = makeSUT(responder: StubResponder(result: AIAssistantResult(task: parsed, reply: "Додала.")), repo: repo, spy: spy)
        await sut.processAssistantInput("молоко")
        XCTAssertEqual(repo.stored.map(\.title), ["Молоко"])
        XCTAssertEqual(spy.replies, ["Додала."])
        XCTAssertTrue(spy.errors.isEmpty)
    }

    func testAssistantWithoutTaskOnlyReplies() async {
        let repo = MockTaskRepository(), spy = Spy()
        let sut = makeSUT(responder: StubResponder(result: AIAssistantResult(task: nil, reply: "Це не завдання.")), repo: repo, spy: spy)
        await sut.processAssistantInput("привіт")
        XCTAssertTrue(repo.stored.isEmpty)
        XCTAssertEqual(spy.replies, ["Це не завдання."])
    }

    func testAssistantPastDateIsRejectedWithoutFalseReply() async {
        let repo = MockTaskRepository(), spy = Spy()
        let parsed = ParsedTask(title: "Молоко", priority: .low, dueDate: fixedNow.addingTimeInterval(-86_400))
        let sut = makeSUT(responder: StubResponder(result: AIAssistantResult(task: parsed, reply: "Додала.")), repo: repo, spy: spy)
        await sut.processAssistantInput("молоко вчора")
        XCTAssertTrue(repo.stored.isEmpty)
        XCTAssertEqual(spy.errors.count, 1)
        XCTAssertTrue(spy.replies.isEmpty)
    }

    func testResponderErrorReportsFailure() async {
        let spy = Spy()
        let sut = makeSUT(responder: StubResponder(result: nil, error: URLError(.timedOut)), spy: spy)
        await sut.processAssistantInput("молоко")
        XCTAssertEqual(spy.errors.count, 1)
    }

    // MARK: Запасний варіант

    func testFallbackUsedWhenRemoteFails() async throws {
        let sut = FallbackAIResponder(remote: FailingRemote(), fallback: AIAssistantFacade())
        let result = try await sut.respond(to: "Купити молоко завтра терміново")
        XCTAssertEqual(result.task?.title, "Купити молоко")
        XCTAssertEqual(result.task?.priority, .high)
    }

    func testFallbackUsedWhenNoRemote() async throws {
        let sut = FallbackAIResponder(remote: nil, fallback: AIAssistantFacade())
        let result = try await sut.respond(to: "Купити хліб")
        XCTAssertEqual(result.task?.title, "Купити хліб")
    }

    func testFallbackUnrecognizedGivesReplyWithoutTask() async throws {
        let sut = FallbackAIResponder(remote: nil, fallback: MockAIAssistant(result: nil))
        let result = try await sut.respond(to: "???")
        XCTAssertNil(result.task)
        XCTAssertFalse(result.reply.isEmpty)
    }
}