import Foundation
import Combine

final class TaskListPresenter: ObservableObject,
                               TaskListPresenterProtocol,
                               TaskListInteractorOutputProtocol {
    // sтан для View
    @Published private(set) var allRows: [TaskRowViewModel] = []
    @Published var selectedSort: SortOption = .date
    @Published var selectedFilter: TaskFilterOption = .all
    @Published var errorMessage: String?
    @Published var infoMessage: String?

    private let interactor: TaskListInteractorProtocol
    let router: TaskListRouter

    init(interactor: TaskListInteractorProtocol, router: TaskListRouter) {
        self.interactor = interactor
        self.router = router
    }

    var rows: [TaskRowViewModel] {
        switch selectedFilter {
        case .all:
            return allRows
        case .todo:
            return allRows.filter { $0.status == .todo }
        case .inProgress:
            return allRows.filter { $0.status == .inProgress }
        case .done:
            return allRows.filter { $0.status == .done }
        }
    }

    var totalCount: Int { allRows.count }
    var completedCount: Int { allRows.filter { $0.status == .done }.count }
    var inProgressCount: Int { allRows.filter { $0.status == .inProgress }.count }
    var todoCount: Int { allRows.filter { $0.status == .todo }.count }

    var completionProgress: Double {
        guard totalCount > 0 else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    var nearestDeadlineTask: TaskRowViewModel? {
        allRows
            .filter { $0.status != .done && $0.dueDate != nil }
            .min(by: { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) })
    }

    func task(withId id: UUID) -> TaskRowViewModel? {
        allRows.first { $0.id == id }
    }

    // MARK: View => Presenter

    func viewDidAppear() {
        interactor.loadTasks()
    }

    func didSelectSort(_ option: SortOption) {
        selectedSort = option
        interactor.setSortStrategy(option.strategy)
    }

    func didSelectFilter(_ filter: TaskFilterOption) {
        selectedFilter = filter
    }

    func didTapAdd() {
        router.presentSheet(.createTask)
    }

    func didTapAIAssistant() {
        router.presentSheet(.aiAssistant)
    }

    func didTapImport() {
        router.presentSheet(.importTasks)
    }

    func didTapTaskDetail(_ row: TaskRowViewModel) {
        router.navigateToDetail(taskId: row.id)
    }

    func didTapEditTask(_ row: TaskRowViewModel) {
        router.presentSheet(.editTask(taskId: row.id))
    }

    @discardableResult
    func didSubmitNewTask(title: String, notes: String, priority: Priority, dueDate: Date?) -> Bool {
        errorMessage = nil
        interactor.addTask(title: title, notes: notes, priority: priority, dueDate: dueDate)
        return errorMessage == nil
    }

    @discardableResult
    func didSubmitEditedTask(id: UUID, title: String, notes: String, priority: Priority, status: TaskStatus, dueDate: Date?) -> Bool {
        errorMessage = nil
        interactor.updateTask(id: id, title: title, notes: notes, priority: priority, status: status, dueDate: dueDate)
        return errorMessage == nil
    }

    @discardableResult
    func didSubmitVoiceInput(_ text: String) -> Bool {
        errorMessage = nil
        interactor.addTask(fromVoiceInput: text)
        return errorMessage == nil
    }

    func didTapComplete(_ row: TaskRowViewModel) {
        interactor.toggleTaskStatus(id: row.id)
    }

    func didChangeTaskStatus(id: UUID, status: TaskStatus) {
        interactor.updateTaskStatus(id: id, status: status)
    }

    func didTapDeleteTask(id: UUID) {
        interactor.deleteTask(id: id)
        router.navigateBack()
    }

    func didTapRemoveCompleted() {
        interactor.removeCompleted()
    }

    // MARK: Interactor => Presenter

    func didLoad(tasks: [TaskItem]) {
        allRows = tasks.map {
            TaskRowViewModel(
                id: $0.id,
                title: $0.title,
                notes: $0.notes,
                dueText: $0.formattedDate,
                dueDate: $0.dueDate,
                priority: $0.priority,
                priorityText: $0.priority.displayName,
                status: $0.status,
                isDone: $0.status == .done
            )
        }
    }

    func didFail(message: String) {
        errorMessage = message
    }

    func didRemoveCompleted(count: Int) {
        infoMessage = count > 0 ? "Очищено виконаних завдань: \(count)" : "Немає виконаних завдань для очищення"
    }
}
