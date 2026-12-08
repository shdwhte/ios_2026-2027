import SwiftUI

enum TaskFormMode: Equatable {
    case create
    case edit(TaskRowViewModel)

    var navigationTitle: String {
        switch self {
        case .create: return "Нове завдання"
        case .edit: return "Редагування"
        }
    }

    var saveButtonTitle: String {
        switch self {
        case .create: return "Створити завдання"
        case .edit: return "Зберегти зміни"
        }
    }
}

struct AddTaskView: View {
    let mode: TaskFormMode
    var onSave: (String, String, Priority, TaskStatus, Date?) -> Void
    var onCancel: () -> Void

    @State private var title: String
    @State private var notes: String
    @State private var priority: Priority
    @State private var status: TaskStatus
    @State private var hasDeadline: Bool
    @State private var dueDate: Date

    @FocusState private var focusedField: FormField?

    private enum FormField: Hashable {
        case title
        case notes
    }

    init(
        mode: TaskFormMode = .create,
        onSave: @escaping (String, String, Priority, TaskStatus, Date?) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.mode = mode
        self.onSave = onSave
        self.onCancel = onCancel

        switch mode {
        case .create:
            _title = State(initialValue: "")
            _notes = State(initialValue: "")
            _priority = State(initialValue: .medium)
            _status = State(initialValue: .todo)
            _hasDeadline = State(initialValue: false)
            _dueDate = State(initialValue: Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date())
        case .edit(let task):
            _title = State(initialValue: task.title)
            _notes = State(initialValue: task.notes)
            _priority = State(initialValue: task.priority)
            _status = State(initialValue: task.status)
            _hasDeadline = State(initialValue: task.dueDate != nil)
            _dueDate = State(initialValue: task.dueDate ?? Date())
        }
    }

    private var isTitleValid: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        Label("Основна інформація", systemImage: "pencil.and.list.clipboard")
                            .font(.headline)
                            .foregroundStyle(.indigo)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Назва завдання *")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)

                            TextField("Наприклад: Підготувати звіт з лабораторної", text: $title)
                                .focused($focusedField, equals: .title)
                                .submitLabel(.next)
                                .onSubmit {
                                    focusedField = .notes
                                }
                                .padding(12)
                                .background(Color(UIColor.tertiarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Нотатки або критерії виконання")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)

                            TextField("Додайте деталі, посилання або підпункти...", text: $notes, axis: .vertical)
                                .lineLimit(3...6)
                                .focused($focusedField, equals: .notes)
                                .padding(12)
                                .background(Color(UIColor.tertiarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                    .padding(18)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Рівень пріоритету", systemImage: "flag.fill")
                            .font(.headline)
                            .foregroundStyle(.indigo)

                        HStack(spacing: 10) {
                            ForEach(Priority.allCases, id: \.self) { item in
                                let isSelected = (priority == item)
                                Button {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                        priority = item
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: icon(for: item))
                                            .font(.title3)
                                        Text(item.displayName)
                                            .font(.caption.weight(.bold))
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(isSelected ? color(for: item).opacity(0.18) : Color(UIColor.tertiarySystemGroupedBackground))
                                    .foregroundStyle(isSelected ? color(for: item) : .secondary)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(isSelected ? color(for: item) : Color.clear, lineWidth: 2)
                                    )
                                    .scaleEffect(isSelected ? 1.03 : 1.0)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(18)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Label("Статус завдання", systemImage: "checklist")
                            .font(.headline)
                            .foregroundStyle(.indigo)

                        Picker("Статус", selection: $status) {
                            ForEach(TaskStatus.allCases, id: \.self) { item in
                                Text(item.displayName).tag(item)
                            }
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(18)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(isOn: $hasDeadline.animation(.spring(response: 0.38, dampingFraction: 0.75))) {
                            Label("Встановити дедлайн", systemImage: "calendar.badge.clock")
                                .font(.headline)
                                .foregroundStyle(.indigo)
                        }
                        .tint(.indigo)

                        if hasDeadline {
                            VStack(alignment: .leading, spacing: 12) {
                                Divider()

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        QuickDateChip(title: "Сьогодні +3 год") {
                                            dueDate = Calendar.current.date(byAdding: .hour, value: 3, to: Date()) ?? Date()
                                        }
                                        QuickDateChip(title: "Завтра") {
                                            dueDate = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                                        }
                                        QuickDateChip(title: "Через 3 дні") {
                                            dueDate = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
                                        }
                                        QuickDateChip(title: "Наступний тиждень") {
                                            dueDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
                                        }
                                    }
                                }

                                DatePicker(
                                    "Дата та час",
                                    selection: $dueDate,
                                    displayedComponents: [.date, .hourAndMinute]
                                )
                                .datePickerStyle(.compact)
                                .environment(\.locale, Locale(identifier: "uk_UA"))
                            }
                            .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                    .padding(18)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

                    Button {
                        focusedField = nil
                        onSave(title, notes, priority, status, hasDeadline ? dueDate : nil)
                    } label: {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                            Text(mode.saveButtonTitle)
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(isTitleValid ? Color.indigo : Color.gray.opacity(0.4))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(!isTitleValid)
                }
                .padding(16)
            }
            .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(mode.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Скасувати") {
                        focusedField = nil
                        onCancel()
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Зберегти") {
                        focusedField = nil
                        onSave(title, notes, priority, status, hasDeadline ? dueDate : nil)
                    }
                    .fontWeight(.semibold)
                    .disabled(!isTitleValid)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Готово") {
                        focusedField = nil
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private func color(for priority: Priority) -> Color {
        switch priority {
        case .high: return .red
        case .medium: return .orange
        case .low: return .green
        }
    }

    private func icon(for priority: Priority) -> String {
        switch priority {
        case .high: return "flame.fill"
        case .medium: return "bolt.fill"
        case .low: return "leaf.fill"
        }
    }
}

private struct QuickDateChip: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color.indigo.opacity(0.12))
                .foregroundStyle(.indigo)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

struct AIAssistantSheetView: View {
    var onSubmit: (String) -> Void
    var onCancel: () -> Void

    @StateObject private var speechService = SpeechRecognizerService()
    @State private var inputText: String = ""
    @State private var isIdlePulseActive: Bool = false
    @State private var selectedDetent: PresentationDetent = .large
    @FocusState private var isInputFocused: Bool

    private let examples = [
        "Здати звіт з iOS завтра терміново",
        "Підготувати презентацію проєкту сьогодні важливо",
        "Повторити лекцію про Coordinator не терміново"
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 12) {
                        Button {
                            isInputFocused = false
                            speechService.toggleRecording()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill((speechService.isRecording ? Color.red : Color.purple).opacity(0.14))
                                    .frame(width: 112, height: 112)
                                    .scaleEffect(
                                        speechService.isRecording
                                        ? 1.0 + CGFloat(speechService.audioLevel) * 0.35
                                        : (isIdlePulseActive ? 1.12 : 0.94)
                                    )
                                    .animation(
                                        speechService.isRecording
                                        ? .easeOut(duration: 0.1)
                                        : .easeInOut(duration: 1.2).repeatForever(autoreverses: true),
                                        value: speechService.isRecording ? Double(speechService.audioLevel) : (isIdlePulseActive ? 1.0 : 0.0)
                                    )

                                if speechService.isRecording {
                                    Circle()
                                        .stroke(Color.red.opacity(0.35), lineWidth: 2)
                                        .frame(width: 90, height: 90)
                                        .scaleEffect(1.0 + CGFloat(speechService.audioLevel) * 0.25)
                                        .animation(.easeOut(duration: 0.1), value: speechService.audioLevel)
                                }

                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: speechService.isRecording ? [.red, .pink] : [.purple, .indigo],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 72, height: 72)
                                    .shadow(
                                        color: (speechService.isRecording ? Color.red : Color.purple).opacity(0.35),
                                        radius: 10,
                                        x: 0,
                                        y: 4
                                    )

                                Image(systemName: speechService.isRecording ? "stop.fill" : "mic.fill")
                                    .font(.system(size: 28, weight: .bold))
                                    .foregroundStyle(.white)
                                    .contentTransition(.symbolEffect(.replace))
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(speechService.isRecording ? "Зупинити запис голосу" : "Почати голосовий ввід")
                        .padding(.top, 6)

                        if speechService.isRecording {
                            VoiceEqualizerView(level: speechService.audioLevel)
                                .transition(.opacity.combined(with: .scale))
                        }

                        Text(speechService.isRecording ? "Слухаю вас..." : "Розумний ШІ-Асистент")
                            .font(.title3.bold())
                            .foregroundStyle(speechService.isRecording ? .red : .primary)

                        Text(
                            speechService.isRecording
                            ? "Говоріть українською, текст з'являється нижче. Натисніть червону кнопку, щоб зупинити."
                            : "Натисніть на мікрофон, щоб надиктувати завдання, або введіть запит вручну — ШІ визначить назву, пріоритет і дедлайн."
                        )
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 12)
                    }
                    .animation(.spring(response: 0.35, dampingFraction: 0.78), value: speechService.isRecording)

                    if let voiceError = speechService.errorMessage {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            Text(voiceError)
                                .font(.caption)
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Button {
                                speechService.errorMessage = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.orange.opacity(0.12))
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Ваш запит")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Spacer()
                            if !inputText.isEmpty {
                                Button("Очистити") {
                                    speechService.stopRecording()
                                    inputText = ""
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.purple)
                            }
                        }

                        TextField("Наприклад: Здати лабу завтра терміново...", text: $inputText, axis: .vertical)
                            .lineLimit(2...4)
                            .focused($isInputFocused)
                            .padding(14)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .stroke((speechService.isRecording ? Color.red : Color.purple).opacity(0.45), lineWidth: speechService.isRecording ? 1.5 : 1)
                            )
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Спробуйте приклад одним натисканням:")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ForEach(examples, id: \.self) { sample in
                            Button {
                                speechService.stopRecording()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                                    inputText = sample
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "sparkles")
                                        .foregroundStyle(.purple)
                                    Text("«\(sample)»")
                                        .font(.caption)
                                        .foregroundStyle(.primary)
                                        .multilineTextAlignment(.leading)
                                    Spacer()
                                    Image(systemName: "arrow.up.left.circle.fill")
                                        .foregroundStyle(.purple.opacity(0.7))
                                }
                                .padding(12)
                                .background(Color(UIColor.secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Button {
                        speechService.stopRecording()
                        isInputFocused = false
                        onSubmit(inputText)
                    } label: {
                        HStack {
                            Image(systemName: "wand.and.stars")
                            Text("Розпізнати та створити")
                                .fontWeight(.bold)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? AnyShapeStyle(Color.gray.opacity(0.4))
                            : AnyShapeStyle(LinearGradient(colors: [.purple, .indigo], startPoint: .leading, endPoint: .trailing))
                        )
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(18)
            }
            .background(Color(UIColor.systemGroupedBackground).ignoresSafeArea())
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("ШІ-Асистент")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Закрити") {
                        speechService.stopRecording()
                        onCancel()
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Готово") {
                        isInputFocused = false
                    }
                }
            }
            .onAppear {
                isIdlePulseActive = true
            }
            .onDisappear {
                speechService.stopRecording()
            }
            .onChange(of: speechService.transcript) { _, newValue in
                if !newValue.isEmpty {
                    inputText = newValue
                }
            }
            .onChange(of: isInputFocused) { _, focused in
                if focused && speechService.isRecording {
                    speechService.stopRecording()
                }
            }
        }
        .presentationDetents([.medium, .large], selection: $selectedDetent)
    }
}

private struct VoiceEqualizerView: View {
    let level: Float
    private let multipliers: [CGFloat] = [0.45, 0.8, 1.0, 0.75, 0.5]

    var body: some View {
        HStack(spacing: 5) {
            ForEach(Array(multipliers.enumerated()), id: \.offset) { _, multiplier in
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [.red, .purple],
                            startPoint: .bottom,
                            endPoint: .top
                        )
                    )
                    .frame(width: 5, height: max(8, 28 * CGFloat(level) * multiplier + 8))
                    .animation(.easeOut(duration: 0.1), value: level)
            }
        }
        .frame(height: 30)
    }
}
