import Foundation

final class TaskList: Describable {
    let name: String
    private(set) var tasks: [TaskItem] = []

    init(name: String) {
        self.name = name
    }

    var summary: String {
        "Список «\(name)»: завдань — \(tasks.count)"
    }

    func add(_ task: TaskItem) {
        tasks.append(task)
    }

    func tasks(with status: TaskStatus) -> [TaskItem] {
        tasks.filter { $0.status == status }
    }

    @discardableResult
    func complete(title: String) -> Bool {
        guard let index = tasks.firstIndex(where: { $0.title == title && $0.status != .done }) else {
            return false
        }
        tasks[index].markDone()
        return true
    }

    func nearestDeadline() -> Date? {
        tasks
            .filter { $0.status != .done }
            .compactMap { $0.dueDate }
            .min()
    }

    @discardableResult
    func removeCompleted() -> Int {
        let before = tasks.count
        tasks.removeAll { $0.status == .done }
        return before - tasks.count
    }

    func task(withId id: UUID) -> TaskItem? {
        tasks.first { $0.id == id }
    }

    @discardableResult
    func update(_ updatedTask: TaskItem) -> Bool {
        guard let index = tasks.firstIndex(where: { $0.id == updatedTask.id }) else {
            return false
        }
        tasks[index] = updatedTask
        return true
    }

    @discardableResult
    func toggleStatus(id: UUID) -> Bool {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else {
            return false
        }
        tasks[index].status = (tasks[index].status == .done) ? .todo : .done
        return true
    }

    @discardableResult
    func updateStatus(id: UUID, status: TaskStatus) -> Bool {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else {
            return false
        }
        tasks[index].status = status
        return true
    }

    @discardableResult
    func remove(id: UUID) -> Bool {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else {
            return false
        }
        tasks.remove(at: index)
        return true
    }
}