import SwiftUI

enum TaskRoute: Hashable {
    case detail(taskId: UUID)
}

enum TaskSheetRoute: Identifiable, Equatable {
    case createTask
    case editTask(taskId: UUID)
    case aiAssistant
    case importTasks

    var id: String {
        switch self {
        case .createTask:
            return "createTask"
        case .editTask(let id):
            return "editTask-\(id.uuidString)"
        case .aiAssistant:
            return "aiAssistant"
        case .importTasks:
            return "importTasks"
        }
    }
}

// MARK: Interactor
protocol TaskListInteractorProtocol: AnyObject {
    var output: TaskListInteractorOutputProtocol? { get set }
    func loadTasks()
    func setSortStrategy(_ strategy: TaskSortStrategy)
    func addTask(title: String, notes: String, priority: Priority, dueDate: Date?)
    func addTask(fromVoiceInput text: String)
    func updateTask(id: UUID, title: String, notes: String, priority: Priority, status: TaskStatus, dueDate: Date?)
    func toggleTaskStatus(id: UUID)
    func updateTaskStatus(id: UUID, status: TaskStatus)
    func deleteTask(id: UUID)
    func completeTask(title: String)
    func removeCompleted()
    @discardableResult func importTasks(_ tasks: [TaskItem]) -> Int
}

protocol TaskListInteractorOutputProtocol: AnyObject {
    func didLoad(tasks: [TaskItem])
    func didFail(message: String)
    func didRemoveCompleted(count: Int)
}

// MARK: Presenter (команди від View)
protocol TaskListPresenterProtocol: AnyObject {
    func viewDidAppear()
    func didSelectSort(_ option: SortOption)
    func didSelectFilter(_ filter: TaskFilterOption)
    func didTapAdd()
    func didTapAIAssistant()
    func didTapTaskDetail(_ row: TaskRowViewModel)
    func didTapEditTask(_ row: TaskRowViewModel)
    @discardableResult
    func didSubmitNewTask(title: String, notes: String, priority: Priority, dueDate: Date?) -> Bool
    @discardableResult
    func didSubmitEditedTask(id: UUID, title: String, notes: String, priority: Priority, status: TaskStatus, dueDate: Date?) -> Bool
    @discardableResult
    func didSubmitVoiceInput(_ text: String) -> Bool
    func didTapComplete(_ row: TaskRowViewModel)
    func didChangeTaskStatus(id: UUID, status: TaskStatus)
    func didTapDeleteTask(id: UUID)
    func didTapRemoveCompleted()
}

// MARK: Router
protocol TaskListRouterProtocol: AnyObject {
    var path: [TaskRoute] { get set }
    var activeSheet: TaskSheetRoute? { get set }

    func navigateToDetail(taskId: UUID)
    func navigateBack()
    func navigateToRoot()
    func presentSheet(_ sheet: TaskSheetRoute)
    func dismissSheet()
}