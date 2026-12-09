import Foundation

/// Параметри запиту до списку завдань. Дефолт: GET /todos?userId=1
struct TodosRequest: Equatable {
    var baseURL = URL(string: "https://jsonplaceholder.typicode.com")!
    var path = "/todos"
    var userId: Int? = 1
}

/// Абстракція мережевого сервісу: Interactor і Presenter знають лише про неї,
/// тому в тестах її легко замінити на stub без залежності від зовнішнього API.
protocol TaskAPIClientProtocol {
    func fetchTodos(_ request: TodosRequest) async throws -> [RemoteTodo]
}

/// Єдине місце, де виконуються мережеві виклики.
struct TaskAPIClient: TaskAPIClientProtocol {
    typealias Transport = (URLRequest) async throws -> (Data, URLResponse)

    private let transport: Transport
    private let decoder = JSONDecoder()

    init(transport: @escaping Transport = { try await URLSession.shared.data(for: $0) }) {
        self.transport = transport
    }

    func fetchTodos(_ request: TodosRequest) async throws -> [RemoteTodo] {
        var urlRequest = URLRequest(url: try makeURL(for: request))
        urlRequest.httpMethod = "GET"
        urlRequest.timeoutInterval = 15
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        // 1. Транспорт
        let result: (Data, URLResponse)
        do {
            result = try await transport(urlRequest)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as URLError {
            throw NetworkError.transport(error.code)
        } catch {
            throw NetworkError.transport(.unknown)
        }

        // 2. HTTP-статус перевіряється ДО розбору даних
        guard let http = result.1 as? HTTPURLResponse else {
            throw NetworkError.transport(.badServerResponse)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw NetworkError.httpStatus(http.statusCode)
        }

        // 3. Декодування
        do {
            return try decoder.decode([RemoteTodo].self, from: result.0)
        } catch {
            throw NetworkError.decoding
        }
    }

    private func makeURL(for request: TodosRequest) throws -> URL {
        guard var components = URLComponents(url: request.baseURL, resolvingAgainstBaseURL: false) else {
            throw NetworkError.transport(.badURL)
        }
        components.path = request.path
        components.queryItems = request.userId.map { [URLQueryItem(name: "userId", value: String($0))] }
        guard let url = components.url else {
            throw NetworkError.transport(.badURL)
        }
        return url
    }
}