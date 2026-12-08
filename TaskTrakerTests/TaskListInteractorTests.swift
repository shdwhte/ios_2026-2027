import XCTest
@testable import TaskTracker

final class TaskListInteractorTests: XCTestCase {

    private final class OutputSpy: TaskListInteractorOutputProtocol {
        var loaded: [TaskItem] = []
        var errors: [String] = []
        var removed = 0
        func didLoad(tasks: [TaskItem]) { loaded = tasks }
        func didFail(message: String) { errors.append(message) }
        func didRemoveCompleted(count: Int) { removed = count }
    }

    /// Фіксований «зараз», щоб тести не залежали від годинника.
    private let fixedNow = Date(timeIntervalSince1970: 1_800_000_000)

    private func makeSUT(repo: MockTaskRepository = MockTaskRepository(),
                         assistant: AIAssistantProtocol = MockAIAssistant(result: nil),
                         spy: OutputSpy) -> TaskListInteractor {
        let sut = TaskListInteractor(repository: repo,
                                     assistant: assistant,
                                     now: { [fixedNow] in fixedNow })
        sut.output = spy
        return sut
    }

    // MARK: - Наявні тести

    func testAddEmptyTitleFails() {
        let spy = OutputSpy()
        let sut = TaskListInteractor(repository: MockTaskRepository(),
                                     assistant: MockAIAssistant(result: nil))
        sut.output = spy
        sut.addTask(title: "   ", priority: .low, dueDate: nil)
        XCTAssertEqual(spy.errors.count, 1)
    }

    func testVoiceInputUsesAssistantResult() {
        let repo = MockTaskRepository()
        let spy = OutputSpy()
        let parsed = ParsedTask(title: "Молоко", priority: .high, dueDate: nil)
        let sut = TaskListInteractor(repository: repo,
                                     assistant: MockAIAssistant(result: parsed))
        sut.output = spy
        sut.addTask(fromVoiceInput: "будь-що")
        XCTAssertEqual(spy.loaded.first?.title, "Молоко")
        XCTAssertEqual(spy.loaded.first?.priority, .high)
    }

    func testSortByPriorityPutsHighFirst() {
        let repo = MockTaskRepository()
        repo.stored = [TaskItem(title: "A", priority: .low, dueDate: nil),
                       TaskItem(title: "B", priority: .high, dueDate: nil)]
        let spy = OutputSpy()
        let sut = TaskListInteractor(repository: repo, assistant: MockAIAssistant(result: nil),
                                     sortStrategy: SortByPriorityStrategy())
        sut.output = spy
        sut.loadTasks()
        XCTAssertEqual(spy.loaded.map(\.title), ["B", "A"])
    }

    // MARK: - Валідація: створення

    func testAddTooShortTitleFails() {
        let repo = MockTaskRepository()
        let spy = OutputSpy()
        let sut = makeSUT(repo: repo, spy: spy)
        sut.addTask(title: " а ", priority: .low, dueDate: nil)
        XCTAssertEqual(spy.errors.count, 1)
        XCTAssertTrue(repo.stored.isEmpty)
    }

    func testAddPastDueDateFails() {
        let repo = MockTaskRepository()
        let spy = OutputSpy()
        let sut = makeSUT(repo: repo, spy: spy)
        sut.addTask(title: "Здати лабу", priority: .high, dueDate: fixedNow.addingTimeInterval(-3600))
        XCTAssertEqual(spy.errors.count, 1)
        XCTAssertTrue(repo.stored.isEmpty)
    }

    func testAddFutureDueDateSucceeds() {
        let repo = MockTaskRepository()
        let spy = OutputSpy()
        let sut = makeSUT(repo: repo, spy: spy)
        sut.addTask(title: "Здати лабу", priority: .high, dueDate: fixedNow.addingTimeInterval(3600))
        XCTAssertTrue(spy.errors.isEmpty)
        XCTAssertEqual(repo.stored.count, 1)
    }

    func testAddDueDateJustNowIsAllowedByTolerance() {
        let repo = MockTaskRepository()
        let spy = OutputSpy()
        let sut = makeSUT(repo: repo, spy: spy)
        sut.addTask(title: "Здати лабу", priority: .low, dueDate: fixedNow.addingTimeInterval(-30))
        XCTAssertTrue(spy.errors.isEmpty)
    }

    // MARK: - Валідація: редагування

    func testUpdateTooShortTitleFails() {
        let repo = MockTaskRepository()
        let task = TaskItem(title: "Старе", priority: .low)
        repo.stored = [task]
        let spy = OutputSpy()
        let sut = makeSUT(repo: repo, spy: spy)
        sut.updateTask(id: task.id, title: "ab", notes: "", priority: .low, status: .todo, dueDate: nil)
        XCTAssertEqual(spy.errors.count, 1)
        XCTAssertEqual(repo.stored.first?.title, "Старе")
    }

    func testUpdateOverdueTaskWithoutChangingDateSucceeds() {
        let repo = MockTaskRepository()
        let overdue = fixedNow.addingTimeInterval(-86_400)
        let task = TaskItem(title: "Прострочене", priority: .medium, status: .todo, dueDate: overdue)
        repo.stored = [task]
        let spy = OutputSpy()
        let sut = makeSUT(repo: repo, spy: spy)
        sut.updateTask(id: task.id, title: "Прострочене", notes: "нотатка",
                       priority: .medium, status: .inProgress, dueDate: overdue)
        XCTAssertTrue(spy.errors.isEmpty)
        XCTAssertEqual(repo.stored.first?.status, .inProgress)
    }

    func testUpdateChangingDateToPastFails() {
        let repo = MockTaskRepository()
        let future = fixedNow.addingTimeInterval(86_400)
        let task = TaskItem(title: "Майбутнє", priority: .medium, status: .todo, dueDate: future)
        repo.stored = [task]
        let spy = OutputSpy()
        let sut = makeSUT(repo: repo, spy: spy)
        sut.updateTask(id: task.id, title: "Майбутнє", notes: "", priority: .medium,
                       status: .todo, dueDate: fixedNow.addingTimeInterval(-86_400))
        XCTAssertEqual(spy.errors.count, 1)
        XCTAssertEqual(repo.stored.first?.dueDate, future)
    }

    func testUpdateUnknownIdReportsError() {
        let spy = OutputSpy()
        let sut = makeSUT(spy: spy)
        sut.updateTask(id: UUID(), title: "Назва", notes: "", priority: .low, status: .todo, dueDate: nil)
        XCTAssertEqual(spy.errors, ["Не вдалося оновити завдання"])
    }
}