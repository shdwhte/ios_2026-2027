import Foundation

final class InMemoryTaskRepository: TaskRepositoryProtocol {
    private let list: TaskList

    init(list: TaskList = TaskList(name: "Мої завдання")) {
        self.list = list
    }

    func allTasks() -> [TaskItem] { list.tasks }
    func task(withId id: UUID) -> TaskItem? { list.task(withId: id) }
    func add(_ task: TaskItem) { list.add(task) }
    func update(_ task: TaskItem) -> Bool { list.update(task) }
    func toggleStatus(id: UUID) -> Bool { list.toggleStatus(id: id) }
    func updateStatus(id: UUID, status: TaskStatus) -> Bool { list.updateStatus(id: id, status: status) }
    func remove(id: UUID) -> Bool { list.remove(id: id) }
    func complete(title: String) -> Bool { list.complete(title: title) }
    func removeCompleted() -> Int { list.removeCompleted() }

    /// Демонстраційні дані для запуску застосунку.
    static func demo() -> InMemoryTaskRepository {
        let repo = InMemoryTaskRepository()
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date())
        let inThreeDays = Calendar.current.date(byAdding: .day, value: 3, to: Date())
        repo.add(TaskItem(
            title: "Захистити лабораторну з навігації iOS",
            notes: "Показати 3 екрани (Список, Деталі, Форма створення/редагування), роботу Router та кастомні анімації.",
            priority: .high,
            status: .inProgress,
            dueDate: tomorrow
        ))
        repo.add(TaskItem(
            title: "Підготувати карту переходів у README",
            notes: "Додати Mermaid-діаграму маршрутів та скриншоти з двох симуляторів.",
            priority: .medium,
            status: .todo,
            dueDate: inThreeDays
        ))
        repo.add(TaskItem(
            title: "Купити каву перед парою",
            notes: "Флет-вайт або капучино з корицею.",
            priority: .low,
            status: .done,
            dueDate: nil
        ))
        return repo
    }
}