import SwiftUI

// MARK: - OTP View (mirrors OTP.js / OTP.css)

struct OTPView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm = AuthViewModel()
    @FocusState private var focusedField: Int?
    @State private var countdown: Int = 30
    @State private var canResend: Bool = false
    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "#0a1628"), Color(hex: "#0f2744"), Color(hex: "#0a1628")],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer(minLength: 80)

                VStack(spacing: 0) {
                    headerSection
                    Divider().background(Color.white.opacity(0.08))
                    otpInputSection
                    Divider().background(Color.white.opacity(0.08))
                    footerSection
                }
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color(hex: "#1a2744").opacity(0.95))
                        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.white.opacity(0.1), lineWidth: 1))
                )
                .padding(.horizontal, 24)
                .shadow(color: .black.opacity(0.4), radius: 30, x: 0, y: 10)

                Spacer()
            }
        }
        .onAppear { vm.attach(appState) }
        .onReceive(timer) { _ in
            if countdown > 0 { countdown -= 1 }
            else { canResend = true }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color(hex: "#14b8a6").opacity(0.15))
                    .frame(width: 64, height: 64)
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 28))
                    .foregroundColor(Color(hex: "#14b8a6"))
            }
            Text("VERIFICATION")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(Color(hex: "#14b8a6"))
                .tracking(3)
            Text("Enter OTP")
                .font(.system(size: 26, weight: .bold))
                .foregroundColor(.white)
            Text("We've sent a 6-digit code to your registered device")
                .font(.system(size: 13))
                .foregroundColor(Color.white.opacity(0.5))
                .multilineTextAlignment(.center)
        }
        .padding(.top, 36)
        .padding(.bottom, 28)
        .padding(.horizontal, 24)
    }

    private var otpInputSection: some View {
        VStack(spacing: 24) {
            // OTP Digit Boxes
            HStack(spacing: 10) {
                ForEach(0..<6, id: \.self) { i in
                    OTPDigitField(
                        digit: $vm.otpDigits[i],
                        index: i,
                        focused: _focusedField,
                        onCommit: {
                            if i < 5 { focusedField = i + 1 }
                        },
                        onDelete: {
                            if i > 0 && vm.otpDigits[i].isEmpty {
                                focusedField = i - 1
                            }
                        }
                    )
                }
            }

            // Verify Button
            Button(action: {
                Haptic.medium()
                vm.verifyOTP()
            }) {
                Text("Verify Code")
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
            .disabled(vm.otpDigits.joined().count < 6)
            .opacity(vm.otpDigits.joined().count < 6 ? 0.5 : 1)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 28)
    }

    private var footerSection: some View {
        HStack(spacing: 4) {
            Text("Didn't receive?")
                .font(.system(size: 13))
                .foregroundColor(Color.white.opacity(0.5))
            if canResend {
                Button("Resend OTP") {
                    vm.resendOTP()
                    countdown = 30
                    canResend = false
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color(hex: "#14b8a6"))
            } else {
                Text("Resend in \(countdown)s")
                    .font(.system(size: 13))
                    .foregroundColor(Color.white.opacity(0.4))
            }
        }
        .padding(.vertical, 20)
    }
}

// MARK: - OTP Digit Field Component

private struct OTPDigitField: View {
    @Binding var digit: String
    let index: Int
    @FocusState var focused: Int?
    let onCommit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        TextField("", text: $digit)
            .keyboardType(.numberPad)
            .textContentType(.oneTimeCode)
            .multilineTextAlignment(.center)
            .font(.system(size: 22, weight: .bold, design: .monospaced))
            .foregroundColor(.white)
            .frame(width: 44, height: 52)
            .background(Color.white.opacity(digit.isEmpty ? 0.06 : 0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(focused == index ? Color(hex: "#14b8a6") : Color.white.opacity(0.12), lineWidth: focused == index ? 1.5 : 1)
            )
            .focused($focused, equals: index)
            .onChange(of: digit) { _, new in
                let clean = new.filter { $0.isNumber }
                if clean.count > 1 { digit = String(clean.suffix(1)) }
                else { digit = clean }
                if !digit.isEmpty { onCommit() }
                else if new.isEmpty { onDelete() }
            }
            .onTapGesture { focused = index }
    }
}
