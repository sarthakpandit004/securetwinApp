import SwiftUI

// MARK: - Login View (mirrors Login.js + Login.css)

struct LoginView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm: AuthViewModel = AuthViewModel()
    @State private var showPassword: Bool = false

    init() {}

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [Color(hex: "#0a1628"), Color(hex: "#0f2744"), Color(hex: "#0a1628")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 0) {
                    Spacer(minLength: 60)
                    loginCard
                    Spacer(minLength: 40)
                }
            }
        }
        .onAppear {
            vm.attach(appState)
        }
    }

    private var loginCard: some View {
        VStack(spacing: 0) {
            // Header
            let lang = UserDefaultsManager.shared.preferredLanguage
            VStack(spacing: 8) {
                Text(t(lang, "secure_access"))
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(Color(hex: "#14b8a6"))
                    .tracking(3)

                Text("SecureWealth Twin")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundColor(.white)

                Text(t(lang, "subtitle"))
                    .font(.system(size: 13))
                    .foregroundColor(Color.white.opacity(0.5))
            }
            .padding(.top, 36)
            .padding(.bottom, 32)

            Divider().background(Color.white.opacity(0.08))

            VStack(spacing: 20) {
                // Username Field
                VStack(alignment: .leading, spacing: 6) {
                    Text("USERNAME")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.5))
                        .tracking(1.5)
                    HStack {
                        Image(systemName: "person.fill")
                            .foregroundColor(Color.white.opacity(0.4))
                            .frame(width: 20)
                        TextField("priya", text: $vm.username)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .foregroundColor(.white)
                            .font(.system(size: 15))
                            .tint(Color(hex: "#14b8a6"))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
                }

                // Passphrase Field
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("PASSPHRASE")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.5))
                            .tracking(1.5)
                        Spacer()
                        Button("Forgot?") {}
                            .font(.system(size: 11))
                            .foregroundColor(Color(hex: "#14b8a6"))
                    }
                    HStack {
                        if showPassword {
                            TextField("••••••••", text: $vm.password)
                                .foregroundColor(.white)
                                .font(.system(size: 15))
                                .tint(Color(hex: "#14b8a6"))
                        } else {
                            SecureField("••••••••", text: $vm.password)
                                .foregroundColor(.white)
                                .font(.system(size: 15))
                                .tint(Color(hex: "#14b8a6"))
                        }
                        Button(action: { showPassword.toggle() }) {
                            Image(systemName: showPassword ? "eye.slash.fill" : "eye.fill")
                                .foregroundColor(Color.white.opacity(0.4))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 13)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
                }

                // CAPTCHA Block
                captchaBlock

                // Error message
                if let error = vm.errorMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(Color(hex: "#ef4444"))
                            .font(.system(size: 13))
                        Text(error)
                            .font(.system(size: 13))
                            .foregroundColor(Color(hex: "#ef4444"))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(hex: "#ef4444").opacity(0.1))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }

                // Submit Button
                Button(action: {
                    Haptic.medium()
                    Task { await vm.login() }
                }) {
                    HStack {
                        if vm.isLoading {
                            ProgressView().progressViewStyle(.circular).tint(.white)
                        } else {
                            Text("Login")
                                .font(.system(size: 16, weight: .semibold))
                            Image(systemName: "arrow.right")
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(
                        LinearGradient(colors: [Color(hex: "#14b8a6"), Color(hex: "#005f52")],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(vm.isLoading)
            }
            .padding(.horizontal, 28)
            .padding(.vertical, 28)

            Divider().background(Color.white.opacity(0.08))

            // Footer
            HStack(spacing: 4) {
                Text("New to the platform?")
                    .font(.system(size: 13))
                    .foregroundColor(Color.white.opacity(0.5))
                Button("Register Now") {
                    appState.authStep = .register1
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color(hex: "#14b8a6"))
            }
            .padding(.vertical, 20)
        }
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(hex: "#1a2744").opacity(0.95))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.1), lineWidth: 1))
        )
        .padding(.horizontal, 24)
        .shadow(color: .black.opacity(0.4), radius: 30, x: 0, y: 10)
    }

    private var captchaBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("SECURITY VERIFICATION")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(Color.white.opacity(0.5))
                    .tracking(1.5)
                Spacer()
                Button(action: {
                    vm.generateCaptcha()
                    Haptic.light()
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "#14b8a6"))
                }
            }

            HStack(spacing: 4) {
                // CAPTCHA display
                HStack(spacing: 2) {
                    ForEach(vm.captchaChars.indices, id: \.self) { i in
                        let (char, rot) = vm.captchaChars[i]
                        Text(char)
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundColor(captchaColor(i))
                            .rotationEffect(.degrees(rot))
                            .padding(.horizontal, 2)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.1), lineWidth: 1))

                Spacer()

                TextField("Type letters", text: $vm.captchaInput)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .foregroundColor(.white)
                    .font(.system(size: 15, design: .monospaced))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.12), lineWidth: 1))
                    .frame(maxWidth: 130)
                    .onChange(of: vm.captchaInput) { new in
                        if new.count > 5 { vm.captchaInput = String(new.prefix(5)) }
                    }
            }
        }
    }

    private func captchaColor(_ index: Int) -> Color {
        let colors: [Color] = [
            Color(hex: "#14b8a6"), Color(hex: "#f59e0b"),
            Color(hex: "#6366f1"), Color(hex: "#ef4444"),
            Color(hex: "#22c55e")
        ]
        return colors[index % colors.count]
    }
}

