import Foundation
@testable import TaskTracker

final class MockTaskRepository: TaskRepositoryProtocol {
    var stored: [TaskItem] = []

    func allTasks() -> [TaskItem] { stored }

    func task(withId id: UUID) -> TaskItem? {
        stored.first { $0.id == id }
    }

    func add(_ task: TaskItem) { stored.append(task) }

    func update(_ task: TaskItem) -> Bool {
        guard let i = stored.firstIndex(where: { $0.id == task.id }) else { return false }
        stored[i] = task
        return true
    }

    func toggleStatus(id: UUID) -> Bool {
        guard let i = stored.firstIndex(where: { $0.id == id }) else { return false }
        stored[i].status = (stored[i].status == .done) ? .todo : .done
        return true
    }

    func updateStatus(id: UUID, status: TaskStatus) -> Bool {
        guard let i = stored.firstIndex(where: { $0.id == id }) else { return false }
        stored[i].status = status
        return true
    }

    func remove(id: UUID) -> Bool {
        guard let i = stored.firstIndex(where: { $0.id == id }) else { return false }
        stored.remove(at: i)
        return true
    }

    func complete(title: String) -> Bool {
        guard let i = stored.firstIndex(where: { $0.title == title }) else { return false }
        stored[i].markDone()
        return true
    }

    func removeCompleted() -> Int {
        let before = stored.count
        stored.removeAll { $0.status == .done }
        return before - stored.count
    }
}