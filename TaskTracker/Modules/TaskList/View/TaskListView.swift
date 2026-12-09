import SwiftUI

struct TaskListView: View {
    @ObservedObject var presenter: TaskListPresenter
    @ObservedObject var router: TaskListRouter

    @State private var isDashboardExpanded: Bool = true
    @Namespace private var filterAnimationNamespace

    var body: some View {
        NavigationStack(path: $router.path) {
            ZStack(alignment: .bottom) {
                LinearGradient(
                    colors: [
                        Color(UIColor.systemGroupedBackground),
                        Color.indigo.opacity(0.06),
                        Color(UIColor.systemGroupedBackground)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 16) {
                        ProgressDashboardCard(
                            totalCount: presenter.totalCount,
                            completedCount: presenter.completedCount,
                            inProgressCount: presenter.inProgressCount,
                            todoCount: presenter.todoCount,
                            progress: presenter.completionProgress,
                            nearestTask: presenter.nearestDeadlineTask,
                            isExpanded: $isDashboardExpanded,
                            onTapNearestTask: { task in
                                presenter.didTapTaskDetail(task)
                            }
                        )

                        FilterChipsBar(
                            selectedFilter: presenter.selectedFilter,
                            namespace: filterAnimationNamespace,
                            onSelect: { filter in
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                    presenter.didSelectFilter(filter)
                                }
                            }
                        )

                        if presenter.rows.isEmpty {
                            EmptyTasksCard(
                                filter: presenter.selectedFilter,
                                onCreateTap: { presenter.didTapAdd() },
                                onAITap: { presenter.didTapAIAssistant() }
                            )
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(presenter.rows) { row in
                                    TaskCardView(
                                        row: row,
                                        onToggleComplete: {
                                            withAnimation(.spring(response: 0.38, dampingFraction: 0.68)) {
                                                presenter.didTapComplete(row)
                                            }
                                        },
                                        onOpenDetail: {
                                            presenter.didTapTaskDetail(row)
                                        },
                                        onEdit: {
                                            presenter.didTapEditTask(row)
                                        }
                                    )
                                    .transition(.asymmetric(
                                        insertion: .opacity.combined(with: .move(edge: .bottom)),
                                        removal: .opacity.combined(with: .scale(scale: 0.92))
                                    ))
                                }
                            }
                            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: presenter.rows)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 100)
                }

                FloatingActionBar(
                    onTapAI: { presenter.didTapAIAssistant() },
                    onTapAdd: { presenter.didTapAdd() }
                )
            }
            .navigationTitle("TaskTracker")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Menu {
                        Picker("Сортування", selection: $presenter.selectedSort) {
                            ForEach(SortOption.allCases) { option in
                                Label(option.rawValue, systemImage: iconForSort(option))
                                    .tag(option)
                            }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.up.arrow.down.circle.fill")
                                .font(.title3)
                            Text(presenter.selectedSort.rawValue)
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.indigo)
                    }
                    .onChange(of: presenter.selectedSort) { _, newValue in
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                            presenter.didSelectSort(newValue)
                        }
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                            presenter.didTapRemoveCompleted()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                            Text("Очистити")
                                .font(.caption.weight(.semibold))
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.red.opacity(0.12))
                        .foregroundStyle(.red)
                        .clipShape(Capsule())
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        presenter.didTapImport()
                    } label: {
                        Image(systemName: "icloud.and.arrow.down")
                    }
                    .accessibilityLabel("Імпорт із сервера")
                }
            }
            .navigationDestination(for: TaskRoute.self) { route in
                router.destinationView(for: route, presenter: presenter)
            }
            .sheet(item: $router.activeSheet) { sheet in
                router.sheetView(for: sheet, presenter: presenter)
            }
            .alert("Повідомлення", isPresented: Binding<Bool>(
                get: { router.activeSheet == nil && (presenter.infoMessage != nil || presenter.errorMessage != nil) },
                set: { isPresented in
                    if !isPresented {
                        presenter.infoMessage = nil
                        presenter.errorMessage = nil
                    }
                }
            )) {
                Button("Зрозуміло", role: .cancel) { }
            } message: {
                Text(presenter.errorMessage ?? presenter.infoMessage ?? "")
            }
        }
        .onAppear {
            presenter.viewDidAppear()
        }
    }

    private func iconForSort(_ option: SortOption) -> String {
        switch option {
        case .date: return "calendar"
        case .priority: return "flame"
        case .title: return "textformat.abc"
        }
    }
}

private struct ProgressDashboardCard: View {
    let totalCount: Int
    let completedCount: Int
    let inProgressCount: Int
    let todoCount: Int
    let progress: Double
    let nearestTask: TaskRowViewModel?
    @Binding var isExpanded: Bool
    let onTapNearestTask: (TaskRowViewModel) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.2), lineWidth: 7)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            Color.white,
                            style: StrokeStyle(lineWidth: 7, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.6, dampingFraction: 0.75), value: progress)

                    Text("\(Int(progress * 100))%")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }
                .frame(width: 56, height: 56)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Твій прогрес сьогодні")
                        .font(.headline)
                        .foregroundStyle(.white)

                    Text("Виконано \(completedCount) з \(totalCount) завдань")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }

                Spacer()

                Button {
                    withAnimation(.spring(response: 0.38, dampingFraction: 0.75)) {
                        isExpanded.toggle()
                    }
                } label: {
                    Image(systemName: "chevron.down.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white.opacity(0.9))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
                .accessibilityLabel("Розгорнути або згорнути статистику")
            }

            if isExpanded {
                VStack(spacing: 12) {
                    Divider()
                        .overlay(Color.white.opacity(0.25))

                    HStack(spacing: 10) {
                        StatPill(title: "До виконання", value: "\(todoCount)", icon: "circle.dotted")
                        StatPill(title: "В процесі", value: "\(inProgressCount)", icon: "clock.fill")
                        StatPill(title: "Готово", value: "\(completedCount)", icon: "checkmark.seal.fill")
                    }

                    if let nearestTask {
                        Button {
                            onTapNearestTask(nearestTask)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "bell.badge.fill")
                                    .foregroundStyle(.yellow)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Найближчий дедлайн • \(nearestTask.dueText)")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.white.opacity(0.85))
                                    Text(nearestTask.title)
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                            .padding(10)
                            .background(Color.black.opacity(0.18))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.indigo, Color.purple.opacity(0.88)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.indigo.opacity(0.25), radius: 12, x: 0, y: 6)
    }
}

private struct StatPill: View {
    let title: String
    let value: String
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.caption2)
                Text(value)
                    .font(.subheadline.bold())
            }
            Text(title)
                .font(.caption2)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.14))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct FilterChipsBar: View {
    let selectedFilter: TaskFilterOption
    let namespace: Namespace.ID
    let onSelect: (TaskFilterOption) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(TaskFilterOption.allCases) { filter in
                    let isSelected = (filter == selectedFilter)
                    Button {
                        onSelect(filter)
                    } label: {
                        Text(filter.rawValue)
                            .font(.subheadline.weight(isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? .white : .primary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background {
                                if isSelected {
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [.indigo, .purple],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .matchedGeometryEffect(id: "ActiveFilterCapsule", in: namespace)
                                } else {
                                    Capsule()
                                        .fill(Color(UIColor.secondarySystemGroupedBackground))
                                }
                            }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }
}

struct TaskCardView: View {
    let row: TaskRowViewModel
    let onToggleComplete: () -> Void
    let onOpenDetail: () -> Void
    let onEdit: () -> Void

    @State private var isPressed = false

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(priorityColor(row.priority))
                .frame(width: 5)
                .padding(.vertical, 4)

            Button {
                isPressed = true
                onToggleComplete()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                    isPressed = false
                }
            } label: {
                ZStack {
                    Circle()
                        .fill(row.isDone ? Color.green.opacity(0.16) : Color.secondary.opacity(0.1))
                        .frame(width: 38, height: 38)

                    Image(systemName: statusIcon(row.status))
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(statusColor(row.status))
                        .scaleEffect(isPressed ? 1.28 : 1.0)
                        .animation(.spring(response: 0.25, dampingFraction: 0.5), value: isPressed)
                }
            }
            .buttonStyle(.plain)

            Button(action: onOpenDetail) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 8) {
                        Text(row.title)
                            .font(.headline)
                            .strikethrough(row.isDone)
                            .foregroundStyle(row.isDone ? .secondary : .primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        Spacer(minLength: 4)

                        PriorityBadge(priority: row.priority, text: row.priorityText)
                    }

                    if !row.notes.isEmpty {
                        Text(row.notes)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    HStack(spacing: 10) {
                        StatusBadge(status: row.status)

                        if row.hasDeadline {
                            HStack(spacing: 4) {
                                Image(systemName: "calendar.badge.clock")
                                Text(row.dueText)
                            }
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption2.bold())
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(row.isDone ? Color.green.opacity(0.25) : Color.primary.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 6, x: 0, y: 3)
        .opacity(row.isDone ? 0.82 : 1.0)
        .contextMenu {
            Button {
                onOpenDetail()
            } label: {
                Label("Відкрити деталі", systemImage: "info.circle")
            }
            Button {
                onEdit()
            } label: {
                Label("Редагувати", systemImage: "pencil")
            }
            Button {
                onToggleComplete()
            } label: {
                Label(row.isDone ? "Повернути в роботу" : "Позначити виконаним",
                      systemImage: row.isDone ? "arrow.uturn.backward.circle" : "checkmark.circle")
            }
        }
    }

    private func priorityColor(_ priority: Priority) -> Color {
        switch priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }

    private func statusIcon(_ status: TaskStatus) -> String {
        switch status {
        case .todo: return "circle"
        case .inProgress: return "timelapse"
        case .done: return "checkmark.circle.fill"
        }
    }

    private func statusColor(_ status: TaskStatus) -> Color {
        switch status {
        case .todo: return .secondary
        case .inProgress: return .indigo
        case .done: return .green
        }
    }
}

struct PriorityBadge: View {
    let priority: Priority
    let text: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
            Text(text)
                .font(.caption2.bold())
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.15))
        .foregroundStyle(color)
        .clipShape(Capsule())
        .fixedSize()
    }

    private var color: Color {
        switch priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }

    private var icon: String {
        switch priority {
        case .high: return "flame.fill"
        case .medium: return "bolt.fill"
        case .low: return "leaf.fill"
        }
    }
}

struct StatusBadge: View {
    let status: TaskStatus

    var body: some View {
        Text(status.displayName)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }

    private var color: Color {
        switch status {
        case .todo: return .secondary
        case .inProgress: return .indigo
        case .done: return .green
        }
    }
}

private struct EmptyTasksCard: View {
    let filter: TaskFilterOption
    let onCreateTap: () -> Void
    let onAITap: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.indigo.opacity(0.12))
                    .frame(width: 72, height: 72)
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.system(size: 30))
                    .foregroundStyle(.indigo)
            }

            Text(filter == .all ? "Список завдань порожній" : "Немає завдань у категорії «\(filter.rawValue)»")
                .font(.headline)
                .multilineTextAlignment(.center)

            Text("Створіть завдання вручну або надиктуйте його розумному ШІ-асистенту.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)

            if filter == .all {
                HStack(spacing: 12) {
                    Button(action: onAITap) {
                        Label("ШІ-ввід", systemImage: "waveform")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(Color.purple.opacity(0.14))
                            .foregroundStyle(.purple)
                            .clipShape(Capsule())
                    }

                    Button(action: onCreateTap) {
                        Label("Створити", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.indigo)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct FloatingActionBar: View {
    let onTapAI: () -> Void
    let onTapAdd: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onTapAI) {
                HStack(spacing: 8) {
                    Image(systemName: "waveform.badge.mic")
                        .font(.headline)
                    Text("ШІ-Асистент")
                        .font(.subheadline.weight(.semibold))
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [Color.purple, Color.indigo],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .shadow(color: Color.purple.opacity(0.35), radius: 8, x: 0, y: 4)
            }

            Spacer()

            Button(action: onTapAdd) {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .font(.headline.bold())
                    Text("Нове завдання")
                        .font(.subheadline.weight(.bold))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(Color.blue)
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .shadow(color: Color.blue.opacity(0.35), radius: 8, x: 0, y: 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 4)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
}
