import Foundation
import Combine

/// Стани екрана імпорту (вимога лаби 4, п. 5).
enum ImportState: Equatable {
    case idle
    case loading
    case loaded([RemoteTodo])
    case empty
    case failed(String)
}

/// Режими для демонстрації станів на РЕАЛЬНОМУ API (без mock):
/// кожен режим робить справжній запит, який керовано закінчується потрібним результатом.
enum DemoScenario: String, CaseIterable, Identifiable {
    case realData = "Реальні дані"
    case empty = "Порожня відповідь"
    case httpError = "HTTP-помилка 404"
    case decodingError = "Помилка декодування"
    case transportError = "Немає з'єднання"

    var id: String { rawValue }

    var request: TodosRequest {
        switch self {
        case .realData:
            return TodosRequest()                                    // /todos?userId=1
        case .empty:
            return TodosRequest(userId: 999)                         // /todos?userId=999 -> []
        case .httpError:
            return TodosRequest(path: "/todoz", userId: nil)         // неіснуючий endpoint -> 404
        case .decodingError:
            return TodosRequest(path: "/users", userId: nil)         // інший формат JSON -> помилка декодування
        case .transportError:
            return TodosRequest(baseURL: URL(string: "https://invalid.invalid")!, userId: nil)   // хост не існує
        }
    }
}

final class ImportTasksPresenter: ObservableObject {
    @Published private(set) var state: ImportState = .idle
    @Published var scenario: DemoScenario = .realData
    @Published private(set) var infoMessage: String?

    private let client: TaskAPIClientProtocol
    private let importer: ([TaskItem]) -> Int
    private var loadTask: Task<Void, Never>?

    /// `importer` додає завдання у список і повертає, скільки реально додано (без дублікатів).
    init(client: TaskAPIClientProtocol, importer: @escaping ([TaskItem]) -> Int) {
        self.client = client
        self.importer = importer
    }

    /// Запуск (і повторний запуск) завантаження. Попередній запит скасовується.
    @MainActor
    func reload() {
        loadTask?.cancel()
        loadTask = Task { [weak self] in
            await self?.load()
        }
    }

    @MainActor
    func cancel() {
        loadTask?.cancel()
    }

    /// Асинхронне завантаження. Оновлення стану виконується на головному акторі.
    @MainActor
    func load() async {
        state = .loading
        infoMessage = nil
        do {
            let todos = try await client.fetchTodos(scenario.request)
            if Task.isCancelled { return }
            state = todos.isEmpty ? .empty : .loaded(todos)
        } catch is CancellationError {
            // Скасований запит не є помилкою для користувача
        } catch let error as NetworkError {
            state = .failed(error.userMessage)
        } catch {
            state = .failed(NetworkError.transport(.unknown).userMessage)
        }
    }

    /// Додає завантажені завдання у список. Повертає кількість доданих.
    @MainActor
    @discardableResult
    func importLoaded() -> Int {
        guard case .loaded(let todos) = state else { return 0 }
        let added = importer(todos.map { $0.asTaskItem() })
        if added == 0 {
            infoMessage = "Усі ці завдання вже є у вашому списку."
        }
        return added
    }
}