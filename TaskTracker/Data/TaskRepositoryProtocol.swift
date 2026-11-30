import Foundation

/// Абстракція доступу до даних. Interactor знає лише про неї.
protocol TaskRepositoryProtocol {
    func allTasks() -> [TaskItem]
    func task(withId id: UUID) -> TaskItem?
    func add(_ task: TaskItem)
    @discardableResult func update(_ task: TaskItem) -> Bool
    @discardableResult func toggleStatus(id: UUID) -> Bool
    @discardableResult func updateStatus(id: UUID, status: TaskStatus) -> Bool
    @discardableResult func remove(id: UUID) -> Bool
    @discardableResult func complete(title: String) -> Bool
    @discardableResult func removeCompleted() -> Int
}