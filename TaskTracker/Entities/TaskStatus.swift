import Foundation

enum TaskStatus: String, CaseIterable, Equatable {
    case todo
    case inProgress
    case done

    var displayName: String {
        switch self {
        case .todo: return "До виконання"
        case .inProgress: return "В процесі"
        case .done: return "Виконано"
        }
    }
}