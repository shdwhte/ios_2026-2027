import Foundation

final class TaskListInteractor: TaskListInteractorProtocol {
    weak var output: TaskListInteractorOutputProtocol?   // weak, щоб не було циклу з Presenter

    private let repository: TaskRepositoryProtocol
    private let assistant: AIAssistantProtocol
    private var sortStrategy: TaskSortStrategy

    init(repository: TaskRepositoryProtocol,
         assistant: AIAssistantProtocol,
         sortStrategy: TaskSortStrategy = SortByDateStrategy()) {
        self.repository = repository
        self.assistant = assistant
        self.sortStrategy = sortStrategy
    }

    func loadTasks() {
        output?.didLoad(tasks: sortStrategy.sorted(repository.allTasks()))
    }

    func setSortStrategy(_ strategy: TaskSortStrategy) {
        sortStrategy = strategy
        loadTasks()
    }

    func addTask(title: String, notes: String = "", priority: Priority, dueDate: Date?) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            output?.didFail(message: "Назва завдання не може бути порожньою")
            return
        }
        let cleanedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        repository.add(TaskItem(title: trimmed, notes: cleanedNotes, priority: priority, dueDate: dueDate))
        loadTasks()
    }

    func addTask(fromVoiceInput text: String) {
        guard let parsed = assistant.processVoiceInput(text) else {
            output?.didFail(message: "Не вдалося розпізнати завдання")
            return
        }
        addTask(
            title: parsed.title,
            notes: "Створено за допомогою голосового ШІ-асистента («\(text)»)",
            priority: parsed.priority,
            dueDate: parsed.dueDate
        )
    }

    func updateTask(id: UUID, title: String, notes: String, priority: Priority, status: TaskStatus, dueDate: Date?) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            output?.didFail(message: "Назва завдання не може бути порожньою")
            return
        }
        let updated = TaskItem(
            id: id,
            title: trimmed,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            priority: priority,
            status: status,
            dueDate: dueDate
        )
        if !repository.update(updated) {
            output?.didFail(message: "Не вдалося оновити завдання")
        }
        loadTasks()
    }

    func toggleTaskStatus(id: UUID) {
        if !repository.toggleStatus(id: id) {
            output?.didFail(message: "Завдання не знайдено")
        }
        loadTasks()
    }

    func updateTaskStatus(id: UUID, status: TaskStatus) {
        if !repository.updateStatus(id: id, status: status) {
            output?.didFail(message: "Не вдалося змінити статус завдання")
        }
        loadTasks()
    }

    func deleteTask(id: UUID) {
        if !repository.remove(id: id) {
            output?.didFail(message: "Не вдалося видалити завдання")
        }
        loadTasks()
    }

    func completeTask(title: String) {
        if !repository.complete(title: title) {
            output?.didFail(message: "Завдання «\(title)» не знайдено")
        }
        loadTasks()
    }

    func removeCompleted() {
        let count = repository.removeCompleted()
        output?.didRemoveCompleted(count: count)
        loadTasks()
    }
}