import Foundation

struct TaskRowViewModel: Identifiable, Equatable, Hashable {
    let id: UUID
    let title: String
    let notes: String
    let dueText: String
    let dueDate: Date?
    let priority: Priority
    let priorityText: String
    let status: TaskStatus
    let isDone: Bool

    var hasDeadline: Bool {
        dueDate != nil
    }
}

enum TaskFilterOption: String, CaseIterable, Identifiable {
    case all = "Усі"
    case todo = "До виконання"
    case inProgress = "В процесі"
    case done = "Виконані"

    var id: String { rawValue }
}

extension Priority {
    var displayName: String {
        switch self {
        case .low: return "Низький"
        case .medium: return "Середній"
        case .high: return "Високий"
        }
    }
}