import SwiftUI

// MARK: - Register Step 1 (mirrors Register1.js)

struct Register1View: View {
    @EnvironmentObject var appState: AppState
    @State private var fullName: String = ""
    @State private var email: String = ""
    @State private var phone: String = ""
    @State private var dob: String = ""
    @State private var pan: String = ""
    @State private var errorMsg: String? = nil

    var body: some View {
        authBackground {
            registerCard(
                step: "1 of 3",
                title: "Create Account",
                subtitle: "Personal information"
            ) {
                registrationField("FULL NAME", text: $fullName, icon: "person.fill", placeholder: "Priya Sharma")
                registrationField("EMAIL ADDRESS", text: $email, icon: "envelope.fill", placeholder: "priya@example.com", keyboardType: .emailAddress)
                registrationField("MOBILE NUMBER", text: $phone, icon: "phone.fill", placeholder: "+91 98765 43210", keyboardType: .phonePad)
                registrationField("DATE OF BIRTH", text: $dob, icon: "calendar", placeholder: "DD/MM/YYYY")
                registrationField("PAN NUMBER", text: $pan, icon: "creditcard.fill", placeholder: "ABCDE1234F")

                if let err = errorMsg {
                    errorBanner(err)
                }

                actionButton("Continue →") {
                    guard !fullName.isEmpty, !email.isEmpty else {
                        errorMsg = "Please fill in all required fields."
                        return
                    }
                    appState.authStep = .register2
                }

                footerLink("Already registered?", linkText: "Sign In") {
                    appState.authStep = .login
                }
            }
        }
    }
}

// MARK: - Register Step 2 (mirrors Register2.js)

struct Register2View: View {
    @EnvironmentObject var appState: AppState
    @State private var income: String = ""
    @State private var occupation: String = ""
    @State private var riskProfile: Int = 1
    @State private var investmentGoal: String = ""

    let riskOptions = ["Conservative", "Balanced", "Aggressive"]
    let occupationOptions = ["Salaried", "Self-employed", "Business owner", "Retired", "Student"]

    var body: some View {
        authBackground {
            registerCard(
                step: "2 of 3",
                title: "Financial Profile",
                subtitle: "Investment preferences"
            ) {
                registrationField("ANNUAL INCOME (₹)", text: $income, icon: "indianrupeesign.circle.fill", placeholder: "e.g. 12,00,000", keyboardType: .numberPad)

                // Occupation Picker
                VStack(alignment: .leading, spacing: 8) {
                    Text("OCCUPATION")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.5))
                        .tracking(1.5)
                    Menu {
                        ForEach(occupationOptions, id: \.self) { opt in
                            Button(opt) { occupation = opt }
                        }
                    } label: {
                        HStack {
                            Text(occupation.isEmpty ? "Select occupation" : occupation)
                                .foregroundColor(occupation.isEmpty ? Color.white.opacity(0.4) : .white)
                                .font(.system(size: 15))
                            Spacer()
                            Image(systemName: "chevron.down")
                                .foregroundColor(Color.white.opacity(0.4))
                                .font(.system(size: 12))
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 13)
                        .background(Color.white.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
                    }
                }

                // Risk Profile Slider
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("RISK PROFILE")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.5))
                            .tracking(1.5)
                        Spacer()
                        Text(riskOptions[riskProfile])
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(riskColor)
                    }
                    Slider(value: Binding(
                        get: { Double(riskProfile) },
                        set: { riskProfile = Int($0.rounded()) }
                    ), in: 0...2, step: 1)
                    .tint(riskColor)
                    HStack {
                        Text("Conservative").font(.system(size: 10)).foregroundColor(Color.white.opacity(0.4))
                        Spacer()
                        Text("Aggressive").font(.system(size: 10)).foregroundColor(Color.white.opacity(0.4))
                    }
                }

                registrationField("INVESTMENT GOAL", text: $investmentGoal, icon: "target", placeholder: "e.g. Retirement, House, Education")

                actionButton("Continue →") { appState.authStep = .register3 }
                footerLink("Back to step 1", linkText: "Go back") { appState.authStep = .register1 }
            }
        }
    }

    private var riskColor: Color {
        switch riskProfile {
        case 0: return Color(hex: "#22c55e")
        case 2: return Color(hex: "#ef4444")
        default: return Color(hex: "#f59e0b")
        }
    }
}

// MARK: - Register Step 3 (mirrors Register3.js)

struct Register3View: View {
    @EnvironmentObject var appState: AppState
    @State private var username: String = ""
    @State private var password: String = ""
    @State private var confirmPassword: String = ""
    @State private var agreed: Bool = false
    @State private var errorMsg: String? = nil
    @State private var isLoading: Bool = false

    var body: some View {
        authBackground {
            registerCard(
                step: "3 of 3",
                title: "Set Credentials",
                subtitle: "Create your secure access"
            ) {
                registrationField("CHOOSE USERNAME", text: $username, icon: "at", placeholder: "yourname")
                registrationField("SET PASSPHRASE", text: $password, icon: "lock.fill", placeholder: "Min 8 characters", isSecure: true)
                registrationField("CONFIRM PASSPHRASE", text: $confirmPassword, icon: "checkmark.shield.fill", placeholder: "Re-enter passphrase", isSecure: true)

                // T&C Toggle
                HStack(alignment: .top, spacing: 10) {
                    Toggle("", isOn: $agreed).labelsHidden().tint(Color(hex: "#14b8a6"))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("I agree to the Terms & Conditions")
                            .font(.system(size: 13))
                            .foregroundColor(Color.white.opacity(0.7))
                        Text("and Privacy Policy of SecureWealth Twin")
                            .font(.system(size: 12))
                            .foregroundColor(Color.white.opacity(0.4))
                    }
                }
                .padding(.vertical, 4)

                if let err = errorMsg {
                    errorBanner(err)
                }

                actionButton(isLoading ? "Creating account…" : "Create Account →") {
                    guard !username.isEmpty, !password.isEmpty else {
                        errorMsg = "Please fill in all fields."; return
                    }
                    guard password == confirmPassword else {
                        errorMsg = "Passphrases do not match."; return
                    }
                    guard agreed else {
                        errorMsg = "Please accept the terms and conditions."; return
                    }
                    isLoading = true
                    // Simulate account creation
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        isLoading = false
                        appState.authStep = .app
                    }
                }
                .disabled(!agreed || isLoading)
                .opacity((!agreed || isLoading) ? 0.6 : 1)

                footerLink("Already registered?", linkText: "Sign In") { appState.authStep = .login }
            }
        }
    }
}

// MARK: - Shared Register UI Helpers

private func authBackground<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    ZStack {
        LinearGradient(
            colors: [Color(hex: "#0a1628"), Color(hex: "#0f2744"), Color(hex: "#0a1628")],
            startPoint: .topLeading, endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
        ScrollView { content().padding(.vertical, 40) }
    }
}

private func registerCard<Content: View>(
    step: String, title: String, subtitle: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(spacing: 0) {
        VStack(spacing: 6) {
            Text(step)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(Color(hex: "#14b8a6"))
                .tracking(2)
            Text(title)
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(.white)
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundColor(Color.white.opacity(0.5))
        }
        .padding(.top, 32)
        .padding(.bottom, 24)

        Divider().background(Color.white.opacity(0.08))

        VStack(spacing: 18) { content() }
            .padding(.horizontal, 28)
            .padding(.vertical, 28)
    }
    .background(
        RoundedRectangle(cornerRadius: 20)
            .fill(Color(hex: "#1a2744").opacity(0.95))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.1), lineWidth: 1))
    )
    .padding(.horizontal, 24)
    .shadow(color: .black.opacity(0.4), radius: 30, x: 0, y: 10)
}

private func registrationField(
    _ label: String,
    text: Binding<String>,
    icon: String,
    placeholder: String,
    keyboardType: UIKeyboardType = .default,
    isSecure: Bool = false
) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(label)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.5))
            .tracking(1.5)
        HStack {
            Image(systemName: icon)
                .foregroundColor(Color.white.opacity(0.4))
                .frame(width: 20)
            if isSecure {
                SecureField(placeholder, text: text)
                    .foregroundColor(.white)
                    .font(.system(size: 15))
                    .tint(Color(hex: "#14b8a6"))
            } else {
                TextField(placeholder, text: text)
                    .keyboardType(keyboardType)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundColor(.white)
                    .font(.system(size: 15))
                    .tint(Color(hex: "#14b8a6"))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }
}

private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
    Button(action: { Haptic.medium(); action() }) {
        Text(title)
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                LinearGradient(colors: [Color(hex: "#14b8a6"), Color(hex: "#005f52")],
                               startPoint: .leading, endPoint: .trailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

private func footerLink(_ prefix: String, linkText: String, action: @escaping () -> Void) -> some View {
    HStack(spacing: 4) {
        Text(prefix)
            .font(.system(size: 13))
            .foregroundColor(Color.white.opacity(0.5))
        Button(linkText, action: action)
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Color(hex: "#14b8a6"))
    }
}

private func errorBanner(_ msg: String) -> some View {
    HStack(spacing: 8) {
        Image(systemName: "exclamationmark.triangle.fill")
            .foregroundColor(Color(hex: "#ef4444"))
            .font(.system(size: 13))
        Text(msg)
            .font(.system(size: 13))
            .foregroundColor(Color(hex: "#ef4444"))
    }
    .padding(.horizontal, 12)
    .padding(.vertical, 10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color(hex: "#ef4444").opacity(0.1))
    .clipShape(RoundedRectangle(cornerRadius: 8))
}
