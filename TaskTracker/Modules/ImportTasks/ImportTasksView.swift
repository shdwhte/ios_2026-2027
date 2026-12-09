import SwiftUI

/// Екран «Імпорт із сервера» (modal sheet). Показує 4 стани: завантаження, дані, порожньо, помилка.
struct ImportTasksView: View {
    @StateObject private var presenter: ImportTasksPresenter
    let onClose: () -> Void

    init(makePresenter: @escaping () -> ImportTasksPresenter, onClose: @escaping () -> Void) {
        // autoclosure StateObject виконується один раз, тому презентер не перестворюється при оновленні View
        _presenter = StateObject(wrappedValue: makePresenter())
        self.onClose = onClose
    }

    var body: some View {
        NavigationStack {
            content
                .animation(.easeInOut(duration: 0.25), value: presenter.state)
                .navigationTitle("Імпорт із сервера")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Закрити", action: onClose)
                    }
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Picker("Режим демонстрації", selection: $presenter.scenario) {
                                ForEach(DemoScenario.allCases) { scenario in
                                    Text(scenario.rawValue).tag(scenario)
                                }
                            }
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                        .accessibilityLabel("Режим демонстрації станів")
                    }
                }
        }
        .task { presenter.reload() }
        .onChange(of: presenter.scenario) { _, _ in presenter.reload() }
        .onDisappear { presenter.cancel() }
    }

    @ViewBuilder
    private var content: some View {
        switch presenter.state {
        case .idle, .loading:
            VStack(spacing: 12) {
                ProgressView()
                Text("Завантаження…")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityElement(children: .combine)

        case .loaded(let todos):
            VStack(spacing: 0) {
                List(todos) { todo in
                    RemoteTodoRow(todo: todo)
                }
                .listStyle(.insetGrouped)

                VStack(spacing: 8) {
                    if let info = presenter.infoMessage {
                        Text(info)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    Button {
                        if presenter.importLoaded() > 0 {
                            onClose()
                        }
                    } label: {
                        Label("Додати до списку (\(todos.count))", systemImage: "square.and.arrow.down")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
                .background(.bar)
            }

        case .empty:
            ContentUnavailableView {
                Label("Нічого не знайдено", systemImage: "tray")
            } description: {
                Text("Сервер не повернув жодного завдання для цього запиту.")
            } actions: {
                Button("Оновити") { presenter.reload() }
                    .buttonStyle(.bordered)
            }

        case .failed(let message):
            ContentUnavailableView {
                Label("Не вдалося завантажити", systemImage: "exclamationmark.triangle")
            } description: {
                Text(message)
            } actions: {
                Button("Повторити") { presenter.reload() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

private struct RemoteTodoRow: View {
    let todo: RemoteTodo

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: todo.completed ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(todo.completed ? .green : .secondary)
            Text(todo.title)
                .lineLimit(2)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(todo.title), \(todo.completed ? "виконано" : "не виконано")")
    }
}