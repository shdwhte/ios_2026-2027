import Foundation
import Combine
import Speech
import AVFoundation

@MainActor
final class SpeechRecognizerService: ObservableObject {
    @Published private(set) var transcript: String = ""
    @Published private(set) var isRecording: Bool = false
    @Published private(set) var audioLevel: Float = 0
    @Published var errorMessage: String?

    private let speechRecognizer: SFSpeechRecognizer?
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var hasTapInstalled = false

    init(locale: Locale = Locale(identifier: "uk-UA")) {
        self.speechRecognizer = SFSpeechRecognizer(locale: locale) ?? SFSpeechRecognizer()
    }

    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            Task {
                await startRecording()
            }
        }
    }

    func startRecording() async {
        guard !isRecording else { return }
        errorMessage = nil

        guard let recognizer = speechRecognizer else {
            errorMessage = "Розпізнавання мовлення не підтримується на цьому пристрої."
            return
        }

        let speechStatus = await Self.requestSpeechAuthorization()
        guard speechStatus == .authorized else {
            switch speechStatus {
            case .denied:
                errorMessage = "Доступ до розпізнавання мовлення заборонено. Увімкніть його в Налаштуваннях."
            case .restricted:
                errorMessage = "Розпізнавання мовлення обмежено на цьому пристрої."
            default:
                errorMessage = "Потрібен дозвіл на розпізнавання мовлення."
            }
            return
        }

        let micGranted = await AVAudioApplication.requestRecordPermission()
        guard micGranted else {
            errorMessage = "Доступ до мікрофона заборонено. Увімкніть мікрофон у Налаштуваннях."
            return
        }

        guard recognizer.isAvailable else {
            errorMessage = "Сервіс розпізнавання мовлення тимчасово недоступний. Перевірте інтернет або увімкніть диктування."
            return
        }

        do {
            try configureAndStartEngine(with: recognizer)
        } catch {
            stopRecording()
            errorMessage = "Не вдалося запустити запис голосу: \(error.localizedDescription)"
        }
    }

    func stopRecording() {
        let wasRecording = isRecording
        isRecording = false
        audioLevel = 0

        if audioEngine.isRunning {
            audioEngine.stop()
        }
        if hasTapInstalled {
            audioEngine.inputNode.removeTap(onBus: 0)
            hasTapInstalled = false
        }

        recognitionRequest?.endAudio()
        recognitionRequest = nil

        recognitionTask?.cancel()
        recognitionTask = nil

        if wasRecording {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func configureAndStartEngine(with recognizer: SFSpeechRecognizer) throws {
        stopRecording()

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        guard recordingFormat.sampleRate > 0, recordingFormat.channelCount > 0 else {
            errorMessage = "Мікрофон недоступний. Перевірте аудіовхід пристрою або симулятора."
            try? audioSession.setActive(false, options: .notifyOthersOnDeactivation)
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = false
        recognitionRequest = request

        transcript = ""
        isRecording = true

        Self.installAudioTap(
            on: inputNode,
            format: recordingFormat,
            request: request,
            onLevel: { [weak self] level in
                Task { @MainActor [weak self] in
                    guard let self, self.isRecording else { return }
                    self.audioLevel = (self.audioLevel * 0.65) + (level * 0.35)
                }
            }
        )
        hasTapInstalled = true

        audioEngine.prepare()
        try audioEngine.start()

        recognitionTask = Self.startRecognitionTask(
            recognizer: recognizer,
            request: request,
            onResult: { [weak self] text, isFinal in
                Task { @MainActor [weak self] in
                    guard let self, self.isRecording else { return }
                    self.transcript = text
                    if isFinal {
                        self.stopRecording()
                    }
                }
            },
            onError: { [weak self] error in
                Task { @MainActor [weak self] in
                    guard let self, self.isRecording else { return }
                    self.stopRecording()
                    let nsError = error as NSError
                    let isCancellation = (nsError.domain == "kAFAssistantErrorDomain" && [209, 216, 1110].contains(nsError.code))
                    if !isCancellation {
                        self.errorMessage = "Помилка розпізнавання голосу. Спробуйте ще раз або введіть текст вручну."
                    }
                }
            }
        )
    }

    private nonisolated static func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    private nonisolated static func installAudioTap(
        on inputNode: AVAudioInputNode,
        format: AVAudioFormat,
        request: SFSpeechAudioBufferRecognitionRequest,
        onLevel: @escaping @Sendable (Float) -> Void
    ) {
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
            onLevel(calculateAudioLevel(from: buffer))
        }
    }

    private nonisolated static func startRecognitionTask(
        recognizer: SFSpeechRecognizer,
        request: SFSpeechAudioBufferRecognitionRequest,
        onResult: @escaping @Sendable (String, Bool) -> Void,
        onError: @escaping @Sendable (Error) -> Void
    ) -> SFSpeechRecognitionTask {
        recognizer.recognitionTask(with: request) { result, error in
            if let result {
                onResult(result.bestTranscription.formattedString, result.isFinal)
            }
            if let error {
                onError(error)
            }
        }
    }

    private nonisolated static func calculateAudioLevel(from buffer: AVAudioPCMBuffer) -> Float {
        guard let channelData = buffer.floatChannelData?[0] else { return 0 }
        let frameLength = Int(buffer.frameLength)
        guard frameLength > 0 else { return 0 }

        var sum: Float = 0
        for index in 0..<frameLength {
            let sample = channelData[index]
            sum += sample * sample
        }
        let rms = sqrt(sum / Float(frameLength))
        let normalized = min(max(rms * 8.0, 0), 1)
        return normalized
    }
}
