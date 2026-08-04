import Foundation
import Speech
import AVFoundation

// MARK: - Chat Message

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: MessageRole
    let text: String
}

enum MessageRole { case user, ai }

// MARK: - Chat ViewModel (mirrors Chat.js)

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var inputText: String = ""
    @Published var isTyping: Bool = false
    @Published var isListening: Bool = false
    @Published var apiDown: Bool = false
    @Published var voiceReplyEnabled: Bool = UserDefaultsManager.shared.voiceReplyEnabled

    private var persona: Persona?
    private var language: String = "en"
    private let speechSynthesizer = AVSpeechSynthesizer()
    private var speechRecognizer: SFSpeechRecognizer?
    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    static let fallbackTips = [
        "Maintain an emergency fund covering 6 months of expenses before investing.",
        "Maximize your 80C deductions (up to ₹1.5L) through ELSS, PPF, or NPS before March 31.",
        "Review your SIP amount annually — increase by 10% each year to beat inflation.",
    ]

    func setup(persona: Persona, language: String) {
        self.persona = persona
        self.language = language
        if messages.isEmpty {
            let firstName = persona.name.components(separatedBy: " ").first ?? "there"
            messages = [ChatMessage(role: .ai, text: "Hi \(firstName), I'm your SecureWealth coach. Your health score is \(persona.score)/100. What would you like to work on today?")]
        }
    }

    // MARK: - Send Message

    func send(_ text: String? = nil) async {
        let msg = (text ?? inputText).trimmingCharacters(in: .whitespaces)
        guard !msg.isEmpty else { return }

        messages.append(ChatMessage(role: .user, text: msg))
        inputText = ""
        isTyping = true

        let user = UserDefaultsManager.shared.storedUser
        let history: [[String: String]] = messages.suffix(10).map { m in
            ["role": m.role == .user ? "user" : "assistant", "content": m.text]
        }

        do {
            let res = try await APIClient.shared.sendChatMessage(
                userId: user.map { "\($0.userId)" } ?? "demo-user",
                message: msg,
                history: history,
                language: language,
                profile: buildProfile()
            )
            isTyping = false
            let reply = res.text
            if reply.isEmpty {
                apiDown = true
                let tip = Self.fallbackTips.randomElement()!
                messages.append(ChatMessage(role: .ai, text: "Our AI advisor is temporarily unavailable.\n\n\(tip)"))
            } else {
                apiDown = false  // Clear the banner on successful response
                messages.append(ChatMessage(role: .ai, text: reply))
                if voiceReplyEnabled { speak(reply) }
            }
        } catch APIError.unauthorized {
            isTyping = false
            messages.append(ChatMessage(role: .ai, text: "Your session has expired. Please log out and log back in."))
        } catch {
            isTyping = false
            apiDown = true
            let tip = Self.fallbackTips.randomElement()!
            messages.append(ChatMessage(role: .ai, text: "Our AI advisor is temporarily unavailable.\n\n\(tip)"))
        }
    }

    private func buildProfile() -> [String: Any] {
        var profile: [String: Any] = [:]
        if let user = UserDefaultsManager.shared.storedUser {
            profile["userId"] = user.userId
            profile["name"] = user.name
        }
        return profile
    }

    // MARK: - Voice Input (replaces SpeechRecognition Web API)

    func toggleVoiceReply() {
        voiceReplyEnabled.toggle()
        UserDefaultsManager.shared.voiceReplyEnabled = voiceReplyEnabled
        if !voiceReplyEnabled { speechSynthesizer.stopSpeaking(at: .immediate) }
    }

    func startListening() {
        SFSpeechRecognizer.requestAuthorization { [weak self] status in
            guard status == .authorized else { return }
            Task { @MainActor [weak self] in
                self?.beginRecognition()
            }
        }
    }

    private func beginRecognition() {
        let locale = Locale(identifier: Languages.speechLocale(for: language))
        speechRecognizer = SFSpeechRecognizer(locale: locale)
        audioEngine = AVAudioEngine()
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()

        guard let engine = audioEngine, let request = recognitionRequest,
              let recognizer = speechRecognizer, recognizer.isAvailable else { return }

        request.shouldReportPartialResults = false

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let inputNode = engine.inputNode
            let format = inputNode.outputFormat(forBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buf, _ in
                request.append(buf)
            }
            engine.prepare()
            try engine.start()
            isListening = true

            recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                guard let self else { return }
                if let result {
                    let transcript = result.bestTranscription.formattedString
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        self.inputText = transcript
                        self.stopListening()
                        await self.send(transcript)
                    }
                }
                if error != nil { Task { @MainActor [weak self] in self?.stopListening() } }
            }
        } catch {
            stopListening()
        }
    }

    func stopListening() {
        audioEngine?.stop()
        audioEngine?.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        isListening = false
        try? AVAudioSession.sharedInstance().setActive(false)
    }

    private func speak(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: Languages.speechLocale(for: language))
        utterance.rate = 0.5
        speechSynthesizer.speak(utterance)
    }

    let starters = [
        "What is my biggest financial risk?",
        "How can I reach my goal faster?",
        "Should I continue SIPs in this market?",
        "How to maximise 80C tax savings?",
    ]
}
