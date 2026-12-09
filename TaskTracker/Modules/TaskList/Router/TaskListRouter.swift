import SwiftUI
import Combine

final class TaskListRouter: ObservableObject, TaskListRouterProtocol {
    @Published var path: [TaskRoute] = []
    @Published var activeSheet: TaskSheetRoute?

    /// Фабрика презентера для екрана імпорту (налаштовується в TaskModuleBuilder).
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
        SheetAlertContainer(presenter: presenter) {
            switch sheet {
            case .createTask:
                AddTaskView(
                    mode: .create,
                    onSave: { [weak presenter, weak self] title, notes, priority, status, dueDate in
                        if presenter?.didSubmitNewTask(title: title, notes: notes, priority: priority, dueDate: dueDate) == true {
                            self?.dismissSheet()
                        }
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
                            let succeeded = presenter?.didSubmitEditedTask(
                                id: task.id,
                                title: title,
                                notes: notes,
                                priority: priority,
                                status: status,
                                dueDate: dueDate
                            ) == true
                            if succeeded {
                                self?.dismissSheet()
                            }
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
                        if presenter?.didSubmitVoiceInput(voiceText) == true {
                            self?.dismissSheet()
                        }
                    },
                    onCancel: { [weak self] in
                        self?.dismissSheet()
                    }
                )
            case .importTasks:
                if let makePresenter = importPresenterFactory {
                    ImportTasksView(
                        makePresenter: makePresenter,
                        onClose: { [weak self] in
                            self?.dismissSheet()
                        }
                    )
                } else {
                    Text("Імпорт недоступний")
                }
            }
        }
    }
}

private struct SheetAlertContainer<Content: View>: View {
    @ObservedObject var presenter: TaskListPresenter
    let content: Content

    init(presenter: TaskListPresenter, @ViewBuilder content: () -> Content) {
        self.presenter = presenter
        self.content = content()
    }

    var body: some View {
        content
            .alert("Помилка", isPresented: Binding<Bool>(
                get: { presenter.errorMessage != nil },
                set: { isPresented in
                    if !isPresented {
                        presenter.errorMessage = nil
                    }
                }
            )) {
                Button("Зрозуміло", role: .cancel) { }
            } message: {
                Text(presenter.errorMessage ?? "")
            }
    }
}