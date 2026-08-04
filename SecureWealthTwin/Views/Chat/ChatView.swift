import SwiftUI

// MARK: - Chat View (no inner NavigationStack — TabView provides the nav context)

struct ChatView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm = ChatViewModel()
    @FocusState private var inputFocused: Bool

    var body: some View {
        VStack(spacing: 0) {
            chatHeader
            if vm.apiDown {
                apiDownBanner
            }
            starterChips
            Divider()
            messageList
            Divider()
            inputBar
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("AI Coach")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: vm.toggleVoiceReply) {
                    Image(systemName: vm.voiceReplyEnabled ? "speaker.wave.2.fill" : "speaker.slash.fill")
                        .foregroundColor(vm.voiceReplyEnabled ? Color(hex: "#005f52") : .secondary)
                }
            }
        }
        .onAppear {
            vm.setup(persona: appState.currentPersona, language: appState.language)
        }
        .onChange(of: appState.personaKey) { _, _ in
            vm.setup(persona: appState.currentPersona, language: appState.language)
        }
    }

    // MARK: - Header

    private var chatHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color(hex: "#005f52")).frame(width: 38, height: 38)
                Text("W").font(.system(size: 16, weight: .bold)).foregroundColor(.white)
                Circle()
                    .fill(Color(hex: "#22c55e"))
                    .frame(width: 10, height: 10)
                    .offset(x: 13, y: 13)
            }
            VStack(alignment: .leading, spacing: 1) {
                Text("SecureWealth AI")
                    .font(.system(size: 15, weight: .semibold))
                Text(vm.apiDown ? "Offline — showing tips" : "Online · Powered by Llama 3.3")
                    .font(.system(size: 11))
                    .foregroundColor(vm.apiDown ? Color(hex: "#d97706") : Color(hex: "#22c55e"))
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }

    // MARK: - API Down Banner

    private var apiDownBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(Color(hex: "#d97706"))
                .font(.system(size: 12))
            Text("AI service offline — showing general tips.")
                .font(.system(size: 12))
                .foregroundColor(Color(hex: "#92400e"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(Color(hex: "#fef3c7"))
    }

    // MARK: - Starter Chips

    private var starterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(vm.starters, id: \.self) { prompt in
                    Button(action: { Task { await vm.send(prompt) } }) {
                        Text(prompt)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Color(.systemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: AppRadius.round))
                            .overlay(RoundedRectangle(cornerRadius: AppRadius.round)
                                .stroke(Color(.separator), lineWidth: 0.5))
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 10)
        .background(Color(.systemGroupedBackground))
    }

    // MARK: - Message List

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(vm.messages) { msg in
                        MessageBubble(message: msg, persona: appState.currentPersona)
                            .id(msg.id)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 5)
                    }
                    if vm.isTyping { TypingIndicator().padding(.horizontal, 16).padding(.vertical, 5) }
                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.vertical, 8)
            }
            .onChange(of: vm.messages.count) { _, _ in withAnimation { proxy.scrollTo("bottom") } }
            .onChange(of: vm.isTyping) { _, _ in withAnimation { proxy.scrollTo("bottom") } }
        }
    }

    // MARK: - Input Bar

    private var inputBar: some View {
        HStack(spacing: 10) {
            TextField("Ask anything about your finances…", text: $vm.inputText, axis: .vertical)
                .font(.system(size: 14))
                .lineLimit(1...4)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.systemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(.separator), lineWidth: 0.5))
                .focused($inputFocused)
                .onSubmit { Task { await vm.send() } }

            Button(action: {
                if vm.isListening { vm.stopListening() } else { vm.startListening() }
            }) {
                ZStack {
                    Circle()
                        .fill(vm.isListening ? Color(hex: "#fee2e2") : Color(.systemGroupedBackground))
                        .frame(width: 40, height: 40)
                        .overlay(Circle().stroke(vm.isListening ? Color(hex: "#ef4444") : Color(.separator), lineWidth: 0.5))
                    Image(systemName: vm.isListening ? "waveform" : "mic.fill")
                        .font(.system(size: 16))
                        .foregroundColor(vm.isListening ? Color(hex: "#ef4444") : .secondary)
                }
            }

            Button(action: { Task { await vm.send() } }) {
                ZStack {
                    Circle()
                        .fill(vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty ? Color(.systemGray4) : Color(hex: "#005f52"))
                        .frame(width: 40, height: 40)
                    Image(systemName: "paperplane.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.white)
                }
            }
            .disabled(vm.inputText.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage
    let persona: Persona

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if message.role == .ai {
                ZStack {
                    Circle().fill(Color(hex: "#005f52")).frame(width: 30, height: 30)
                    Text("W").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(message.text)
                        .font(.system(size: 14))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.04), radius: 4, x: 0, y: 1)
                        .frame(maxWidth: UIScreen.main.bounds.width * 0.72, alignment: .leading)
                }
                Spacer()
            } else {
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(message.text)
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(hex: "#005f52"))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .frame(maxWidth: UIScreen.main.bounds.width * 0.72, alignment: .trailing)
                }
                ZStack {
                    Circle().fill(Color(.systemGray4)).frame(width: 30, height: 30)
                    Text(String(persona.name.prefix(1)))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

// MARK: - Typing Indicator

struct TypingIndicator: View {
    @State private var phase: Int = 0
    private let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            ZStack {
                Circle().fill(Color(hex: "#005f52")).frame(width: 30, height: 30)
                Text("W").font(.system(size: 12, weight: .bold)).foregroundColor(.white)
            }
            HStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.secondary.opacity(phase == i ? 1.0 : 0.3))
                        .frame(width: 7, height: 7)
                        .scaleEffect(phase == i ? 1.2 : 1.0)
                        .animation(.easeInOut(duration: 0.3), value: phase)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
            Spacer()
        }
        .onReceive(timer) { _ in phase = (phase + 1) % 3 }
    }
}
