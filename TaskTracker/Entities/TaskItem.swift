import Foundation

struct TaskItem: Describable, Identifiable, Equatable {
    let id: UUID
    var title: String
    var notes: String
    var priority: Priority
    var status: TaskStatus
    var dueDate: Date?

    init(id: UUID = UUID(),
         title: String,
         notes: String = "",
         priority: Priority = .medium,
         status: TaskStatus = .todo,
         dueDate: Date? = nil) {
        self.id = id
        self.title = title
        self.notes = notes
        self.priority = priority
        self.status = status
        self.dueDate = dueDate
    }

    var formattedDate: String {
        guard let dueDate else { return "без дедлайну" }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy HH:mm"
        return formatter.string(from: dueDate)
    }

    var summary: String {
        "\(title) [\(priority)] — \(status), \(formattedDate)"
    }

    mutating func markDone() {
        status = .done
    }
}