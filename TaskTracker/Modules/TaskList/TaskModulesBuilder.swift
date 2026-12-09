import SwiftUI

/// BUILDER: місце, де ств й зв'язую всі комп VIPER-мод.
struct TaskModuleBuilder {
    private let repository: TaskRepositoryProtocol
    private let assistant: AIAssistantProtocol
        private let apiClient: TaskAPIClientProtocol
    // у init додай параметр: apiClient: TaskAPIClientProtocol = TaskAPIClient()
    // і всередині init: self.apiClient = apiClient

    init(repository: TaskRepositoryProtocol = InMemoryTaskRepository.demo(),
         assistant: AIAssistantProtocol = AIAssistantFacade()) {
        self.repository = repository
        self.assistant = assistant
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