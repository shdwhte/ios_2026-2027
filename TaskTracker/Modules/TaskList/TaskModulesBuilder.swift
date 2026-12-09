import SwiftUI

/// BUILDER: місце, де ств й зв'язую всі комп VIPER-мод.
struct TaskModuleBuilder {
    private let repository: TaskRepositoryProtocol
    private let assistant: AIAssistantProtocol
    private let apiClient: TaskAPIClientProtocol

    init(repository: TaskRepositoryProtocol = InMemoryTaskRepository.demo(),
         assistant: AIAssistantProtocol = AIAssistantFacade(),
         apiClient: TaskAPIClientProtocol = TaskAPIClient()) {
        self.repository = repository
        self.assistant = assistant
        self.apiClient = apiClient
    }

    func makePresenter() -> TaskListPresenter {
        let interactor = TaskListInteractor(repository: repository, assistant: assistant)
        let router = TaskListRouter()
        let apiClient = self.apiClient
        router.importPresenterFactory = { [weak interactor] in
            ImportTasksPresenter(client: apiClient,
                                 importer: { tasks in interactor?.importTasks(tasks) ?? 0 })
        }
        let presenter = TaskListPresenter(interactor: interactor, router: router)
        interactor.output = presenter
        return presenter
    }

    func build() -> TaskListView {
        let presenter = makePresenter()
        return TaskListView(presenter: presenter, router: presenter.router)
    }
}