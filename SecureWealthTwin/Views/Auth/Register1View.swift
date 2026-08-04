import SwiftUI

// MARK: - Register Step 1 — Personal Information

struct Register1View: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var vm: RegisterViewModel

    var body: some View {
        authBackground {
            registerCard(step: "1 of 3", title: "Create Account", subtitle: "Personal information") {

                registrationField("FULL NAME", text: $vm.fullName, icon: "person.fill",
                                  placeholder: "Priya Sharma")

                registrationField("EMAIL ADDRESS", text: $vm.email, icon: "envelope.fill",
                                  placeholder: "priya@example.com", keyboardType: .emailAddress)

                registrationField("MOBILE NUMBER", text: $vm.phone, icon: "phone.fill",
                                  placeholder: "+91 98765 43210", keyboardType: .phonePad)

                registrationField("DATE OF BIRTH", text: $vm.dob, icon: "calendar",
                                  placeholder: "DD/MM/YYYY")

                registrationField("PAN NUMBER", text: $vm.panNumber, icon: "creditcard.fill",
                                  placeholder: "ABCDE1234F")

                if let err = vm.errorMsg { errorBanner(err) }

                actionButton("Continue →") {
                    if vm.validateStep1() { appState.authStep = .register2 }
                }

                footerLink("Already registered?", linkText: "Sign In") {
                    appState.authStep = .login
                }
            }
        }
    }
}

// MARK: - Register Step 2 — Financial Profile

struct Register2View: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var vm: RegisterViewModel

    let occupationOptions = ["Salaried", "Self-employed", "Business owner", "Retired", "Student"]

    var body: some View {
        authBackground {
            registerCard(step: "2 of 3", title: "Financial Profile", subtitle: "Investment preferences") {

                registrationField("ANNUAL INCOME (₹)", text: $vm.annualIncome,
                                  icon: "indianrupeesign.circle.fill",
                                  placeholder: "e.g. 12,00,000", keyboardType: .numberPad)

                // Occupation picker
                VStack(alignment: .leading, spacing: 6) {
                    Text("OCCUPATION")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.5)).tracking(1.5)
                    Menu {
                        ForEach(occupationOptions, id: \.self) { opt in
                            Button(opt) { vm.occupation = opt }
                        }
                    } label: {
                        HStack {
                            Text(vm.occupation.isEmpty ? "Select occupation" : vm.occupation)
                                .foregroundColor(vm.occupation.isEmpty ? Color.white.opacity(0.4) : .white)
                                .font(.system(size: 15))
                            Spacer()
                            Image(systemName: "chevron.down").foregroundColor(Color.white.opacity(0.4)).font(.system(size: 12))
                        }
                        .padding(.horizontal, 14).padding(.vertical, 13)
                        .background(Color.white.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
                    }
                }

                // Risk profile slider
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("RISK PROFILE")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(Color.white.opacity(0.5)).tracking(1.5)
                        Spacer()
                        Text(vm.riskOptions[vm.riskIdx])
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(riskColor)
                    }
                    Slider(value: Binding(
                        get: { Double(vm.riskIdx) },
                        set: { vm.riskIdx = Int($0.rounded()) }
                    ), in: 0...2, step: 1).tint(riskColor)
                    HStack {
                        Text("Conservative").font(.system(size: 10)).foregroundColor(Color.white.opacity(0.4))
                        Spacer()
                        Text("Aggressive").font(.system(size: 10)).foregroundColor(Color.white.opacity(0.4))
                    }
                }

                registrationField("INVESTMENT GOAL", text: $vm.investmentGoal, icon: "target",
                                  placeholder: "e.g. Retirement, House, Education")

                if let err = vm.errorMsg { errorBanner(err) }

                actionButton("Continue →") {
                    if vm.validateStep2() { appState.authStep = .register3 }
                }

                footerLink("Back to step 1", linkText: "Go back") {
                    appState.authStep = .register1
                }
            }
        }
    }

    private var riskColor: Color {
        switch vm.riskIdx {
        case 0: return Color(hex: "#22c55e")
        case 2: return Color(hex: "#ef4444")
        default: return Color(hex: "#f59e0b")
        }
    }
}

// MARK: - Register Step 3 — Credentials

struct Register3View: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var vm: RegisterViewModel

    var body: some View {
        authBackground {
            registerCard(step: "3 of 3", title: "Set Credentials", subtitle: "Create your secure access") {

                registrationField("CHOOSE USERNAME", text: $vm.username, icon: "at",
                                  placeholder: "yourname")

                registrationField("SET PASSPHRASE", text: $vm.password, icon: "lock.fill",
                                  placeholder: "Min 8 characters", isSecure: true)

                registrationField("CONFIRM PASSPHRASE", text: $vm.confirmPassword,
                                  icon: "checkmark.shield.fill",
                                  placeholder: "Re-enter passphrase", isSecure: true)

                // Terms toggle
                HStack(alignment: .top, spacing: 10) {
                    Toggle("", isOn: $vm.agreedToTerms).labelsHidden().tint(Color(hex: "#14b8a6"))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("I agree to the Terms & Conditions")
                            .font(.system(size: 13)).foregroundColor(Color.white.opacity(0.7))
                        Text("and Privacy Policy of SecureWealth Twin")
                            .font(.system(size: 12)).foregroundColor(Color.white.opacity(0.4))
                    }
                }
                .padding(.vertical, 4)

                if let err = vm.errorMsg { errorBanner(err) }

                Button(action: { Task { await vm.register() } }) {
                    HStack {
                        if vm.isLoading {
                            ProgressView().progressViewStyle(.circular).tint(.white)
                            Text("Creating account…").font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
                        } else {
                            Text("Create Account →").font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
                        }
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(
                        vm.agreedToTerms && !vm.isLoading
                            ? LinearGradient(colors: [Color(hex: "#14b8a6"), Color(hex: "#005f52")], startPoint: .leading, endPoint: .trailing)
                            : LinearGradient(colors: [Color.gray, Color.gray.opacity(0.7)], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(!vm.agreedToTerms || vm.isLoading)
                .onTapGesture { Haptic.medium() }

                footerLink("Already registered?", linkText: "Sign In") {
                    appState.authStep = .login
                }
            }
        }
        .onAppear { vm.attach(appState) }
    }
}

// MARK: - Shared UI helpers (auth screens)

func authBackground<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    ZStack {
        LinearGradient(
            colors: [Color(hex: "#0a1628"), Color(hex: "#0f2744"), Color(hex: "#0a1628")],
            startPoint: .topLeading, endPoint: .bottomTrailing
        ).ignoresSafeArea()
        ScrollView { content().padding(.vertical, 40) }
    }
}

func registerCard<Content: View>(
    step: String, title: String, subtitle: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(spacing: 0) {
        VStack(spacing: 6) {
            Text(step)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(Color(hex: "#14b8a6")).tracking(2)
            Text(title).font(.system(size: 26, weight: .bold)).foregroundColor(.white)
            Text(subtitle).font(.system(size: 13)).foregroundColor(Color.white.opacity(0.5))
        }
        .padding(.top, 32).padding(.bottom, 24)

        Divider().background(Color.white.opacity(0.08))
        VStack(spacing: 18) { content() }.padding(.horizontal, 28).padding(.vertical, 28)
    }
    .background(
        RoundedRectangle(cornerRadius: 20)
            .fill(Color(hex: "#1a2744").opacity(0.95))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.1), lineWidth: 1))
    )
    .padding(.horizontal, 24)
    .shadow(color: .black.opacity(0.4), radius: 30, x: 0, y: 10)
}

func registrationField(
    _ label: String, text: Binding<String>, icon: String,
    placeholder: String, keyboardType: UIKeyboardType = .default, isSecure: Bool = false
) -> some View {
    VStack(alignment: .leading, spacing: 6) {
        Text(label).font(.system(size: 11, weight: .semibold))
            .foregroundColor(Color.white.opacity(0.5)).tracking(1.5)
        HStack {
            Image(systemName: icon).foregroundColor(Color.white.opacity(0.4)).frame(width: 20)
            if isSecure {
                SecureField(placeholder, text: text)
                    .foregroundColor(.white).font(.system(size: 15)).tint(Color(hex: "#14b8a6"))
            } else {
                TextField(placeholder, text: text)
                    .keyboardType(keyboardType).textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundColor(.white).font(.system(size: 15)).tint(Color(hex: "#14b8a6"))
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 13)
        .background(Color.white.opacity(0.06))
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
    }
}

func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
    Button(action: { Haptic.medium(); action() }) {
        Text(title).font(.system(size: 16, weight: .semibold)).foregroundColor(.white)
            .frame(maxWidth: .infinity).padding(.vertical, 15)
            .background(LinearGradient(colors: [Color(hex: "#14b8a6"), Color(hex: "#005f52")],
                                       startPoint: .leading, endPoint: .trailing))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

func footerLink(_ prefix: String, linkText: String, action: @escaping () -> Void) -> some View {
    HStack(spacing: 4) {
        Text(prefix).font(.system(size: 13)).foregroundColor(Color.white.opacity(0.5))
        Button(linkText, action: action).font(.system(size: 13, weight: .semibold))
            .foregroundColor(Color(hex: "#14b8a6"))
    }
}

func errorBanner(_ msg: String) -> some View {
    HStack(spacing: 8) {
        Image(systemName: "exclamationmark.triangle.fill")
            .foregroundColor(Color(hex: "#ef4444")).font(.system(size: 13))
        Text(msg).font(.system(size: 13)).foregroundColor(Color(hex: "#ef4444"))
    }
    .padding(.horizontal, 12).padding(.vertical, 10)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(Color(hex: "#ef4444").opacity(0.1))
    .clipShape(RoundedRectangle(cornerRadius: 8))
}
