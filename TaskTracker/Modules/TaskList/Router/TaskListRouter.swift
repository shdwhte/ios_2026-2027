import SwiftUI
import Combine

final class TaskListRouter: ObservableObject, TaskListRouterProtocol {
    @Published var path: [TaskRoute] = []
    @Published var activeSheet: TaskSheetRoute?    
    var importPresenterFactory: (() -> ImportTasksPresenter)?

    func navigateToDetail(taskId: UUID) {
        path.append(.detail(taskId: taskId))
    }

    func navigateBack() {
        guard !path.isEmpty else { return }
        path.removeLast()
    }

    func navigateToRoot() {
        path.removeAll()
    }

    func presentSheet(_ sheet: TaskSheetRoute) {
        activeSheet = sheet
    }

    func dismissSheet() {
        activeSheet = nil
    }

    @ViewBuilder
    func destinationView(for route: TaskRoute, presenter: TaskListPresenter) -> some View {
        switch route {
        case .detail(let taskId):
            TaskDetailView(taskId: taskId, presenter: presenter)
        }
    }

    @ViewBuilder
    func sheetView(for sheet: TaskSheetRoute, presenter: TaskListPresenter) -> some View {
        switch sheet {
        case .createTask:
            AddTaskView(
                mode: .create,
                onSave: { [weak presenter, weak self] title, notes, priority, status, dueDate in
                    presenter?.didSubmitNewTask(title: title, notes: notes, priority: priority, dueDate: dueDate)
                    self?.dismissSheet()
                },
                onCancel: { [weak self] in
                    self?.dismissSheet()
                }
            )
        case .editTask(let taskId):
            if let task = presenter.task(withId: taskId) {
                AddTaskView(
                    mode: .edit(task),
                    onSave: { [weak presenter, weak self] title, notes, priority, status, dueDate in
                        presenter?.didSubmitEditedTask(
                            id: task.id,
                            title: title,
                            notes: notes,
                            priority: priority,
                            status: status,
                            dueDate: dueDate
                        )
                        self?.dismissSheet()
                    },
                    onCancel: { [weak self] in
                        self?.dismissSheet()
                    }
                )
            } else {
                Text("Завдання не знайдено")
            }
        case .aiAssistant:
            AIAssistantSheetView(
                onSubmit: { [weak presenter, weak self] voiceText in
                    presenter?.didSubmitVoiceInput(voiceText)
                    self?.dismissSheet()
                },
                onCancel: { [weak self] in
                    self?.dismissSheet()
                }
            )
        case .importTasks:
            if let makePresenter = importPresenterFactory {
                ImportTasksView(
                    makePresenter: makePresenter,
                    onClose: { [weak self] in self?.dismissSheet() }
                )
            } else {
                Text("Імпорт недоступний")
            }
        }
    }
}