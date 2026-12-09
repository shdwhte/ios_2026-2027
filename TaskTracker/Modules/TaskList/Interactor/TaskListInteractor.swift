import Foundation

final class TaskListInteractor: TaskListInteractorProtocol {
    weak var output: TaskListInteractorOutputProtocol?   // weak, щоб не було циклу з Presenter

    /// Мінімальна довжина назви після обрізання пробілів.
    static let minTitleLength = 3
    /// Допуск для дедлайну в секундах: DatePicker за замовчуванням показує «зараз»,
    /// і поки користувач вводить назву, ця дата вже встигає стати «минулою».
    static let pastTolerance: TimeInterval = 5 * 60

    private let repository: TaskRepositoryProtocol
    private let assistant: AIAssistantProtocol
    private var sortStrategy: TaskSortStrategy
    private let calendar: Calendar
    private let now: () -> Date

    init(repository: TaskRepositoryProtocol,
         assistant: AIAssistantProtocol,
         sortStrategy: TaskSortStrategy = SortByDateStrategy(),
         calendar: Calendar = .current,
         now: @escaping () -> Date = Date.init) {
        self.repository = repository
        self.assistant = assistant
        self.sortStrategy = sortStrategy
        self.calendar = calendar
        self.now = now
    }

    func loadTasks() {
        output?.didLoad(tasks: sortStrategy.sorted(repository.allTasks()))
    }

    func setSortStrategy(_ strategy: TaskSortStrategy) {
        sortStrategy = strategy
        loadTasks()
    }

    // MARK: - Створення

    func addTask(title: String, notes: String = "", priority: Priority, dueDate: Date?) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if let message = titleError(for: trimmed) {
            output?.didFail(message: message)
            return
        }
        if let dueDate, isInPast(dueDate) {
            output?.didFail(message: "Дедлайн не може бути в минулому")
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

    // MARK: - Редаг

    func updateTask(id: UUID, title: String, notes: String, priority: Priority, status: TaskStatus, dueDate: Date?) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if let message = titleError(for: trimmed) {
            output?.didFail(message: message)
            return
        }

        let existingDate = repository.task(withId: id)?.dueDate
        if let dueDate, !isSameMinute(dueDate, existingDate), isInPast(dueDate) {
            output?.didFail(message: "Дедлайн не може бути в минулому")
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

    // MARK: - Імпорт із сервера

    /// Додає завдання, яких ще немає в списку (порівняння назв без урахування регістру).
    @discardableResult
    func importTasks(_ tasks: [TaskItem]) -> Int {
        var knownTitles = Set(repository.allTasks().map { $0.title.lowercased() })
        var added = 0
        for task in tasks where !knownTitles.contains(task.title.lowercased()) {
            repository.add(task)
            knownTitles.insert(task.title.lowercased())
            added += 1
        }
        if added > 0 { loadTasks() }
        return added
    }

    // MARK: - Валідація

    private func titleError(for trimmedTitle: String) -> String? {
        if trimmedTitle.isEmpty {
            return "Назва завдання не може бути порожньою"
        }
        if trimmedTitle.count < Self.minTitleLength {
            return "Назва має містити щонайменше \(Self.minTitleLength) символи"
        }
        return nil
    }

    private func isInPast(_ date: Date) -> Bool {
        date < now().addingTimeInterval(-Self.pastTolerance)
    }

    private func isSameMinute(_ lhs: Date, _ rhs: Date?) -> Bool {
        guard let rhs else { return false }
        return calendar.isDate(lhs, equalTo: rhs, toGranularity: .minute)
    }
}