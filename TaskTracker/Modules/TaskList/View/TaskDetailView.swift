import SwiftUI

struct TaskDetailView: View {
    let taskId: UUID
    @ObservedObject var presenter: TaskListPresenter

    @State private var isAITipsExpanded: Bool = false
    @State private var showDeleteConfirmation: Bool = false
    @State private var pulseCompletedBadge: Bool = false

    private var task: TaskRowViewModel? {
        presenter.task(withId: taskId)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(UIColor.systemGroupedBackground),
                    Color.indigo.opacity(0.05),
                    Color(UIColor.systemGroupedBackground)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            if let task {
                ScrollView {
                    VStack(spacing: 18) {
                        DetailHeroCard(
                            task: task,
                            pulseCompletedBadge: pulseCompletedBadge,
                            onToggleComplete: {
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.65)) {
                                    pulseCompletedBadge.toggle()
                                    presenter.didTapComplete(task)
                                }
                            }
                        )

                        StatusTimelineCard(
                            currentStatus: task.status,
                            onSelectStatus: { newStatus in
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) {
                                    presenter.didChangeTaskStatus(id: task.id, status: newStatus)
                                }
                            }
                        )

                        NotesDetailCard(
                            notes: task.notes,
                            onEditTap: { presenter.didTapEditTask(task) }
                        )

                        AISmartBreakdownCard(
                            task: task,
                            isExpanded: $isAITipsExpanded
                        )

                        VStack(spacing: 12) {
                            Button {
                                presenter.didTapEditTask(task)
                            } label: {
                                HStack {
                                    Image(systemName: "slider.horizontal.3")
                                    Text("Редагувати завдання")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(
                                    LinearGradient(
                                        colors: [.indigo, .blue],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .shadow(color: Color.indigo.opacity(0.25), radius: 8, x: 0, y: 4)
                            }

                            Button(role: .destructive) {
                                showDeleteConfirmation = true
                            } label: {
                                HStack {
                                    Image(systemName: "trash")
                                    Text("Видалити завдання")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Color.red.opacity(0.12))
                                .foregroundStyle(.red)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                        }
                        .padding(.top, 4)
                    }
                    .padding(16)
                }
            } else {
                ContentUnavailableView(
                    "Завдання не знайдено",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Можливо, воно було видалене.")
                )
            }
        }
        .navigationTitle("Деталі завдання")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let task {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        presenter.didTapEditTask(task)
                    } label: {
                        Label("Змінити", systemImage: "pencil.circle.fill")
                            .foregroundStyle(.indigo)
                    }
                }
            }
        }
        .confirmationDialog(
            "Видалити це завдання?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Видалити", role: .destructive) {
                presenter.didTapDeleteTask(id: taskId)
            }
            Button("Скасувати", role: .cancel) { }
        } message: {
            Text("Цю дію неможливо скасувати. Ви повернетеся до списку завдань.")
        }
    }
}

private struct DetailHeroCard: View {
    let task: TaskRowViewModel
    let pulseCompletedBadge: Bool
    let onToggleComplete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                PriorityBadge(priority: task.priority, text: "Пріоритет: \(task.priorityText)")
                Spacer()
                StatusBadge(status: task.status)
            }

            Text(task.title)
                .font(.title2.bold())
                .strikethrough(task.isDone)
                .foregroundStyle(task.isDone ? .secondary : .primary)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            HStack(spacing: 12) {
                Image(systemName: task.hasDeadline ? "calendar.badge.clock" : "calendar.badge.minus")
                    .font(.title3)
                    .foregroundStyle(task.hasDeadline ? .indigo : .secondary)
                    .frame(width: 36, height: 36)
                    .background(Color.indigo.opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Дедлайн")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(task.dueText)
                        .font(.subheadline.weight(.semibold))
                }

                Spacer()

                Button(action: onToggleComplete) {
                    HStack(spacing: 6) {
                        Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                        Text(task.isDone ? "Виконано" : "Виконати")
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(task.isDone ? Color.green.opacity(0.18) : Color.indigo.opacity(0.14))
                    .foregroundStyle(task.isDone ? .green : .indigo)
                    .clipShape(Capsule())
                    .scaleEffect(pulseCompletedBadge ? 1.06 : 1.0)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 8, x: 0, y: 4)
    }
}

private struct StatusTimelineCard: View {
    let currentStatus: TaskStatus
    let onSelectStatus: (TaskStatus) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("Етап виконання", systemImage: "flag.checkered")
                    .font(.headline)
                Spacer()
                Text("Натисніть для зміни")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                ForEach(TaskStatus.allCases, id: \.self) { status in
                    let isSelected = (status == currentStatus)
                    Button {
                        onSelectStatus(status)
                    } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? color(for: status) : Color.secondary.opacity(0.12))
                                    .frame(width: 40, height: 40)

                                Image(systemName: icon(for: status))
                                    .font(.subheadline.bold())
                                    .foregroundStyle(isSelected ? .white : .secondary)
                                    .scaleEffect(isSelected ? 1.15 : 1.0)
                            }

                            Text(status.displayName)
                                .font(.caption.weight(isSelected ? .bold : .medium))
                                .foregroundStyle(isSelected ? color(for: status) : .secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(isSelected ? color(for: status).opacity(0.12) : Color.clear)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(isSelected ? color(for: status).opacity(0.4) : Color.clear, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(18)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private func icon(for status: TaskStatus) -> String {
        switch status {
        case .todo: return "list.bullet"
        case .inProgress: return "hourglass"
        case .done: return "checkmark"
        }
    }

    private func color(for status: TaskStatus) -> Color {
        switch status {
        case .todo: return .orange
        case .inProgress: return .indigo
        case .done: return .green
        }
    }
}

private struct NotesDetailCard: View {
    let notes: String
    let onEditTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Нотатки та опис", systemImage: "note.text")
                    .font(.headline)
                Spacer()
                Button("Змінити", action: onEditTap)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.indigo)
            }

            if notes.isEmpty {
                Text("Додаткових нотаток ще немає. Натисніть «Редагувати завдання», щоб додати опис або деталі.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .italic()
            } else {
                Text(notes)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

private struct AISmartBreakdownCard: View {
    let task: TaskRowViewModel
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [.purple, .indigo],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 40, height: 40)

                        Image(systemName: "sparkles")
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Рекомендації ШІ-асистента")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        Text(isExpanded ? "Натисніть, щоб згорнути план" : "Натисніть, щоб розгорнути кроки виконання")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.down")
                        .font(.subheadline.bold())
                        .foregroundStyle(.purple)
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                VStack(alignment: .leading, spacing: 10) {
                    Divider()

                    ForEach(Array(recommendations.enumerated()), id: \.offset) { index, tip in
                        HStack(alignment: .top, spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .frame(width: 22, height: 22)
                                .background(Circle().fill(Color.purple))

                            Text(tip)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(18)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Color.purple.opacity(0.22), lineWidth: 1)
        )
    }

    private var recommendations: [String] {
        var tips: [String] = []
        switch task.priority {
        case .high:
            tips.append("Високий пріоритет: рекомендується виконати це завдання першим у сьогоднішньому блоці фокусу (25–45 хв без відволікань).")
        case .medium:
            tips.append("Середній пріоритет: розбийте завдання на 2 підкроки та переведіть статус у «В процесі» після старту.")
        case .low:
            tips.append("Низький пріоритет: можна об'єднати з іншими дрібними справами наприкінці дня.")
        }

        if task.hasDeadline {
            tips.append("Контроль дедлайну (\(task.dueText)): заплануйте перевірку готовності за 2 години до кінцевого часу.")
        } else {
            tips.append("Завдання не має дедлайну: додайте орієнтовну дату через кнопку «Редагувати завдання», щоб воно не загубилося.")
        }
        return tips
    }
}
