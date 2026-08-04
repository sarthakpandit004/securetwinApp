import SwiftUI

// MARK: - Risk Intercept Modal (mirrors RiskInterceptModal.js)

struct RiskInterceptModal: View {
    let state: RiskModalState
    let language: String
    let onAllow: () -> Void
    let onCancel: () -> Void

    init(state: RiskModalState, language: String = "en", onAllow: @escaping () -> Void, onCancel: @escaping () -> Void) {
        self.state = state
        self.language = language
        self.onAllow = onAllow
        self.onCancel = onCancel
    }

    var body: some View {
        if state.isOpen {
            ZStack {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                    .onTapGesture { onCancel() }

                VStack(spacing: 0) {
                    // Header
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(palette.bgColor.opacity(0.15))
                                .frame(width: 44, height: 44)
                            Image(systemName: palette.icon)
                                .foregroundColor(palette.fgColor)
                                .font(.system(size: 20))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(palette.title)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(palette.fgColor)
                            Text("Risk Assessment Engine")
                                .font(.system(size: 12))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: onCancel) {
                            Image(systemName: "xmark")
                                .foregroundColor(.secondary)
                                .font(.system(size: 14, weight: .semibold))
                        }
                    }
                    .padding(20)
                    .background(palette.bgColor.opacity(0.08))

                    // Score Ring
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .stroke(Color(.systemGray5), lineWidth: 8)
                                .frame(width: 80, height: 80)
                            Circle()
                                .trim(from: 0, to: CGFloat(state.riskScore) / 100)
                                .stroke(palette.fgColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .frame(width: 80, height: 80)
                                .rotationEffect(.degrees(-90))
                                .animation(.easeOut(duration: 0.8), value: state.riskScore)
                            Text("\(Int(state.riskScore))")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(palette.fgColor)
                        }
                        Text("RISK SCORE")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.secondary)
                            .tracking(1)
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 16)

                    // Signal list
                    VStack(alignment: .leading, spacing: 0) {
                        let signals = state.message.components(separatedBy: "\n").filter { !$0.isEmpty }
                        ForEach(Array(signals.enumerated()), id: \.offset) { idx, signal in
                            HStack(alignment: .top, spacing: 10) {
                                Circle()
                                    .fill(palette.fgColor)
                                    .frame(width: 6, height: 6)
                                    .padding(.top, 5)
                                Text(signal.hasPrefix("•") ? String(signal.dropFirst(2)) : signal)
                                    .font(.system(size: 13))
                                    .foregroundColor(.primary)
                                Spacer()
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 8)
                            if idx < signals.count - 1 {
                                Divider().padding(.horizontal, 20)
                            }
                        }
                    }
                    .padding(.vertical, 8)

                    Divider()

                    // Action Buttons
                    HStack(spacing: 12) {
                        if state.decision != "BLOCK" {
                            Button(action: { Haptic.success(); onAllow() }) {
                                Text(state.decision == "ALLOW" ? "Proceed" : "Proceed Anyway")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(palette.fgColor)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }
                        } else {
                            Button(action: { Haptic.warning(); onCancel() }) {
                                Text("Call helpline")
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundColor(Color(hex: "#dc2626"))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(Color(hex: "#fef2f2"))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: "#fecaca"), lineWidth: 1))
                            }
                        }
                        Button(action: { Haptic.light(); onCancel() }) {
                            Text("Cancel")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Color(.systemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(.separator), lineWidth: 1))
                        }
                    }
                    .padding(20)
                }
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal, 24)
                .shadow(color: .black.opacity(0.2), radius: 30, x: 0, y: 10)
            }
        }
    }

    private var palette: ModalPalette {
        switch state.decision {
        case "ALLOW":
            return ModalPalette(fgColor: Color(hex: "#059669"), bgColor: Color(hex: "#d1fae5"),
                                icon: "checkmark.shield.fill", title: "Transaction Cleared")
        case "WARN":
            return ModalPalette(fgColor: Color(hex: "#d97706"), bgColor: Color(hex: "#fef3c7"),
                                icon: "exclamationmark.triangle.fill", title: "Suspicious Activity")
        case "HONEYPOT_TRIGGERED":
            return ModalPalette(fgColor: Color(hex: "#dc2626"), bgColor: Color(hex: "#fee2e2"),
                                icon: "ant.fill", title: "Honeypot Triggered")
        default: // BLOCK
            return ModalPalette(fgColor: Color(hex: "#dc2626"), bgColor: Color(hex: "#fee2e2"),
                                icon: "xmark.shield.fill", title: "Transaction Blocked")
        }
    }

    private struct ModalPalette {
        let fgColor: Color
        let bgColor: Color
        let icon: String
        let title: String
    }
}

// MARK: - Fraud Modal (mirrors FraudModal in App.js — the demo variant)

struct FraudModal: View {
    let scenario: FraudScenario
    let onClose: () -> Void

    @State private var cooldown: Int = 30
    @State private var unlocked: Bool

    init(scenario: FraudScenario, onClose: @escaping () -> Void) {
        self.scenario = scenario
        self.onClose = onClose
        self._unlocked = State(initialValue: scenario.level != .warn)
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture { onClose() }

            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 4) {
                    Text(palette.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(palette.fgColor)
                    Text("\(scenario.action) · \(scenario.device)")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(palette.bgColor.opacity(0.15))

                // Score
                VStack(spacing: 4) {
                    Text("\(scenario.score)")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundColor(palette.fgColor)
                    Text("Risk score · \(scenario.level.rawValue) zone")
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(Color(.systemGroupedBackground))
                .padding(16)
                .background(Color(.systemBackground))

                // Signals
                VStack(spacing: 0) {
                    ForEach(scenario.signals) { signal in
                        HStack {
                            Circle()
                                .fill(palette.fgColor)
                                .frame(width: 6, height: 6)
                            Text(signal.label)
                                .font(.system(size: 13))
                            Spacer()
                            Text("+\(signal.pts)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.fgColor)
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        Divider().padding(.horizontal, 20)
                    }
                }

                // Cooldown
                if scenario.level == .warn && !unlocked {
                    VStack(spacing: 4) {
                        Text("\(cooldown)s")
                            .font(.system(size: 32, weight: .bold))
                            .foregroundColor(Color(hex: "#d97706"))
                        Text("Cooling-off period")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 12)
                    .onAppear { startCooldown() }
                }

                // Buttons
                HStack(spacing: 10) {
                    if scenario.level != .block {
                        Button(action: { if unlocked { onClose() } }) {
                            Text(unlocked ? "Proceed" : "Wait \(cooldown)s")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(unlocked ? .white : .secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(unlocked ? palette.fgColor : Color(.systemGray5))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .disabled(!unlocked)
                    } else {
                        Button(action: onClose) {
                            Text("Call helpline")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(Color(hex: "#dc2626"))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color(hex: "#fef2f2"))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                    }
                    Button(action: onClose) {
                        Text("Cancel")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(.systemGray6))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                .padding(20)
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal, 24)
            .shadow(color: .black.opacity(0.2), radius: 30, x: 0, y: 10)
        }
    }

    private func startCooldown() {
        guard scenario.level == .warn else { return }
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            Task { @MainActor in
                if cooldown <= 1 { unlocked = true; timer.invalidate() }
                else { cooldown -= 1 }
            }
        }
    }

    private var palette: (fgColor: Color, bgColor: Color, title: String) {
        switch scenario.level {
        case .allow: return (Color(hex: "#059669"), Color(hex: "#d1fae5"), "Transaction cleared")
        case .warn: return (Color(hex: "#d97706"), Color(hex: "#fef3c7"), "Suspicious activity")
        case .block: return (Color(hex: "#dc2626"), Color(hex: "#fee2e2"), "Transaction blocked")
        }
    }
}

// MARK: - Consent Modal (mirrors ConsentModal.js)

struct ConsentModal: View {
    let onAccept: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Image(systemName: "lock.shield.fill")
                        .foregroundColor(Color(hex: "#14b8a6"))
                        .font(.system(size: 24))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Data Consent")
                            .font(.system(size: 17, weight: .bold))
                        Text("SecureWealth Twin")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .background(Color(.systemGroupedBackground))

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("Before we begin, please read and accept our data usage terms.")
                            .font(.system(size: 14))
                            .foregroundColor(.primary)

                        consentItem("shield.lefthalf.filled", color: Color(hex: "#14b8a6"),
                                    title: "RBI Account Aggregator Framework",
                                    desc: "Your financial data is shared securely per the RBI Account Aggregator framework.")
                        consentItem("cpu", color: Color(hex: "#6366f1"),
                                    title: "AI-Powered Analysis",
                                    desc: "We use AI to simulate portfolio strategies. This is educational, not financial advice.")
                        consentItem("eye.slash.fill", color: Color(hex: "#f59e0b"),
                                    title: "No Data Sold",
                                    desc: "Your data is never sold to third parties or used for advertising.")
                        consentItem("lock.fill", color: Color(hex: "#059669"),
                                    title: "Bank-Grade Security",
                                    desc: "End-to-end encryption and zero-knowledge architecture protect all transactions.")

                        Text("By continuing, you acknowledge this is a simulation platform for educational purposes only.")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .italic()
                    }
                    .padding(20)
                }
                .frame(maxHeight: 300)

                Divider()

                Button(action: { Haptic.success(); onAccept() }) {
                    Text("I Understand & Accept")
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
                .padding(20)
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal, 20)
            .shadow(color: .black.opacity(0.3), radius: 30, x: 0, y: 10)
        }
    }

    private func consentItem(_ icon: String, color: Color, title: String, desc: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                Circle().fill(color.opacity(0.1)).frame(width: 36, height: 36)
                Image(systemName: icon).foregroundColor(color).font(.system(size: 16))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(desc).font(.system(size: 12)).foregroundColor(.secondary)
            }
        }
    }
}
