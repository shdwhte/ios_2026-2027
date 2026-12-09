import XCTest
@testable import TaskTracker

final class TaskAPIClientTests: XCTestCase {

    private let url = URL(string: "https://jsonplaceholder.typicode.com/todos")!

    private func http(_ status: Int) -> HTTPURLResponse {
        HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
    }

    private func json(_ text: String) -> Data { Data(text.utf8) }

    private func assertFails(_ expected: NetworkError,
                             transport: @escaping TaskAPIClient.Transport,
                             file: StaticString = #filePath, line: UInt = #line) async {
        do {
            _ = try await TaskAPIClient(transport: transport).fetchTodos(TodosRequest())
            XCTFail("Очікувалась помилка", file: file, line: line)
        } catch let error as NetworkError {
            XCTAssertEqual(error, expected, file: file, line: line)
        } catch {
            XCTFail("Неочікувана помилка: \(error)", file: file, line: line)
        }
    }

    // MARK: Успіх і порожня відповідь

    func testSuccessDecodesTodos() async throws {
        let body = json(#"[{"userId":1,"id":1,"title":"delectus aut autem","completed":false}]"#)
        let client = TaskAPIClient(transport: { [self] _ in (body, http(200)) })
        let todos = try await client.fetchTodos(TodosRequest())
        XCTAssertEqual(todos, [RemoteTodo(userId: 1, id: 1, title: "delectus aut autem", completed: false)])
    }

    func testEmptyArrayIsSuccess() async throws {
        let client = TaskAPIClient(transport: { [self] _ in (json("[]"), http(200)) })
        let todos = try await client.fetchTodos(TodosRequest())
        XCTAssertTrue(todos.isEmpty)
    }

    // MARK: Три види помилок

    func testTransportErrorIsReported() async {
        await assertFails(.transport(.notConnectedToInternet)) { _ in
            throw URLError(.notConnectedToInternet)
        }
    }

    func testHttpStatusErrorIsReported() async {
        await assertFails(.httpStatus(404)) { [self] _ in (json("{}"), http(404)) }
    }

    func testStatusIsCheckedBeforeDecoding() async {
        // Валідний JSON, але статус 500: це має бути HTTP-помилка, а не успіх
        await assertFails(.httpStatus(500)) { [self] _ in (json("[]"), http(500)) }
    }

    func testMalformedJSONIsDecodingError() async {
        await assertFails(.decoding) { [self] _ in (json("не json"), http(200)) }
    }

    func testWrongShapeIsDecodingError() async {
        // Формат /users: немає полів title і completed
        await assertFails(.decoding) { [self] _ in (json(#"[{"id":1,"name":"Leanne"}]"#), http(200)) }
    }

    func testCancelledRequestBecomesCancellationError() async {
        do {
            _ = try await TaskAPIClient(transport: { _ in throw URLError(.cancelled) }).fetchTodos(TodosRequest())
            XCTFail("Очікувалась помилка")
        } catch is CancellationError {
            // очікувано
        } catch {
            XCTFail("Неочікувана помилка: \(error)")
        }
    }

    // MARK: Параметри запиту

    func testRequestHasUserIdQueryAndHeaders() async throws {
        final class Box { var request: URLRequest? }
        let box = Box()
        let client = TaskAPIClient(transport: { [self] request in
            box.request = request
            return (json("[]"), http(200))
        })
        _ = try await client.fetchTodos(TodosRequest(userId: 7))
        XCTAssertEqual(box.request?.url?.absoluteString, "https://jsonplaceholder.typicode.com/todos?userId=7")
        XCTAssertEqual(box.request?.httpMethod, "GET")
        XCTAssertEqual(box.request?.value(forHTTPHeaderField: "Accept"), "application/json")
    }

    func testRequestWithoutUserIdHasNoQuery() async throws {
        final class Box { var request: URLRequest? }
        let box = Box()
        let client = TaskAPIClient(transport: { [self] request in
            box.request = request
            return (json("[]"), http(200))
        })
        _ = try await client.fetchTodos(TodosRequest(path: "/users", userId: nil))
        XCTAssertEqual(box.request?.url?.absoluteString, "https://jsonplaceholder.typicode.com/users")
    }

    // MARK: Повідомлення

    func testEachErrorHasUserMessage() {
        XCTAssertFalse(NetworkError.transport(.timedOut).userMessage.isEmpty)
        XCTAssertTrue(NetworkError.httpStatus(404).userMessage.contains("404"))
        XCTAssertFalse(NetworkError.decoding.userMessage.isEmpty)
    }
}