import XCTest
@testable import TaskTracker

final class ImportTasksPresenterTests: XCTestCase {

    private let todo = RemoteTodo(userId: 1, id: 1, title: "купити каву", completed: false)

    private struct StubClient: TaskAPIClientProtocol {
        let result: Result<[RemoteTodo], Error>
        func fetchTodos(_ request: TodosRequest) async throws -> [RemoteTodo] { try result.get() }
    }

    /// Перший виклик падає, другий успішний: перевіряє «Повторити».
    private final class FlakyClient: TaskAPIClientProtocol {
        var calls = 0
        let todo: RemoteTodo
        init(todo: RemoteTodo) { self.todo = todo }
        func fetchTodos(_ request: TodosRequest) async throws -> [RemoteTodo] {
            calls += 1
            if calls == 1 { throw NetworkError.transport(.notConnectedToInternet) }
            return [todo]
        }
    }

    @MainActor
    func testLoadedState() async {
        let sut = ImportTasksPresenter(client: StubClient(result: .success([todo])), importer: { _ in 0 })
        await sut.load()
        XCTAssertEqual(sut.state, .loaded([todo]))
    }

    @MainActor
    func testEmptyState() async {
        let sut = ImportTasksPresenter(client: StubClient(result: .success([])), importer: { _ in 0 })
        await sut.load()
        XCTAssertEqual(sut.state, .empty)
    }

    @MainActor
    func testFailedStateShowsUserMessage() async {
        let error = NetworkError.httpStatus(404)
        let sut = ImportTasksPresenter(client: StubClient(result: .failure(error)), importer: { _ in 0 })
        await sut.load()
        XCTAssertEqual(sut.state, .failed(error.userMessage))
    }

    @MainActor
    func testRetryAfterFailureLoadsData() async {
        let client = FlakyClient(todo: todo)
        let sut = ImportTasksPresenter(client: client, importer: { _ in 0 })
        await sut.load()
        XCTAssertEqual(sut.state, .failed(NetworkError.transport(.notConnectedToInternet).userMessage))
        await sut.load()   // «Повторити»
        XCTAssertEqual(sut.state, .loaded([todo]))
        XCTAssertEqual(client.calls, 2)
    }

    @MainActor
    func testImportPassesMappedTasksToImporter() async {
        var received: [TaskItem] = []
        let sut = ImportTasksPresenter(client: StubClient(result: .success([todo])), importer: { tasks in
            received = tasks
            return tasks.count
        })
        await sut.load()
        XCTAssertEqual(sut.importLoaded(), 1)
        XCTAssertEqual(received.first?.title, "Купити каву")
        XCTAssertEqual(received.first?.status, .todo)
    }

    @MainActor
    func testImportWithNothingAddedShowsInfo() async {
        let sut = ImportTasksPresenter(client: StubClient(result: .success([todo])), importer: { _ in 0 })
        await sut.load()
        XCTAssertEqual(sut.importLoaded(), 0)
        XCTAssertNotNil(sut.infoMessage)
    }

    @MainActor
    func testImportWithoutLoadedDataDoesNothing() {
        let sut = ImportTasksPresenter(client: StubClient(result: .success([])), importer: { _ in 99 })
        XCTAssertEqual(sut.importLoaded(), 0)
    }

    // MARK: Interactor.importTasks (без дублікатів)

    func testInteractorImportSkipsDuplicateTitles() {
        let repo = MockTaskRepository()
        repo.stored = [TaskItem(title: "Купити каву")]
        let sut = TaskListInteractor(repository: repo, assistant: MockAIAssistant(result: nil))
        let added = sut.importTasks([TaskItem(title: "купити каву"), TaskItem(title: "Нове завдання")])
        XCTAssertEqual(added, 1)
        XCTAssertEqual(repo.stored.count, 2)
    }
}