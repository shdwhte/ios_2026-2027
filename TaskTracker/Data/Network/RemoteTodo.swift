import Foundation

/// Модель відповіді JSONPlaceholder: GET /todos
/// Приклад: { "userId": 1, "id": 1, "title": "delectus aut autem", "completed": false }
struct RemoteTodo: Decodable, Equatable, Identifiable, Sendable {
    let userId: Int
    let id: Int
    let title: String
    let completed: Bool
}

extension RemoteTodo {
    /// Перетворення серверної моделі в доменну модель застосунку.
    func asTaskItem() -> TaskItem {
        let capitalized = title.prefix(1).uppercased() + String(title.dropFirst())
        return TaskItem(
            title: capitalized,
            notes: "Імпортовано з сервера (id \(id))",
            priority: .medium,
            status: completed ? .done : .todo,
            dueDate: nil
        )
    }
}