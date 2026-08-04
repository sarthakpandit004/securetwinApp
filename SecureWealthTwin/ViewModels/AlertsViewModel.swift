import Foundation
import Combine

// MARK: - Alerts ViewModel (mirrors Alerts.js)

@MainActor
final class AlertsViewModel: ObservableObject {
    @Published var entries: [AuditEntry] = MockAuditEntries.all
    @Published var isSimulating: Bool = false
    @Published var activeFilter: AlertFilter = .all
    @Published var expandedId: String? = nil
    @Published var riskModal = RiskModalState()

    private var simulationTask: Task<Void, Never>?

    enum AlertFilter: String, CaseIterable {
        case all = "All"
        case security = "Security"
        case honeypot = "Honeypot"
        case blocked = "Blocked"
    }

    // MARK: - Filtered entries

    var filteredEntries: [AuditEntry] {
        let honeypotFirst = entries.filter { $0.type == .honeypot } + entries.filter { $0.type != .honeypot }
        return honeypotFirst.filter { entry in
            switch activeFilter {
            case .all: return true
            case .security: return entry.type == .security || entry.type == .honeypot
            case .honeypot: return entry.type == .honeypot
            case .blocked: return entry.status == .block || entry.type == .honeypot
            }
        }
    }

    // MARK: - Load live data

    func loadLiveData() async {
        do {
            let res = try await APIClient.shared.fetchRiskHistory()
            guard let rows = res.entries, !rows.isEmpty else { return }
            entries = rows.enumerated().map { i, e in
                let status: AuditStatus = e.decision == "HONEYPOT_TRIGGERED" ? .honeypot
                    : e.decision == "BLOCK" ? .block
                    : e.decision == "WARN" ? .warn : .allow
                let type: AuditEntryType = status == .honeypot ? .honeypot
                    : status == .allow ? .normal : .security
                let time = e.timestamp.flatMap { ts -> String? in
                    let df = ISO8601DateFormatter()
                    guard let d = df.date(from: ts) else { return nil }
                    let tf = DateFormatter()
                    tf.dateFormat = "HH:mm:ss"
                    return tf.string(from: d)
                } ?? ""
                let desc = "\(e.actionType ?? "Action") ₹\(Int(e.amount ?? 0).inrFull) · \(e.userId ?? "user")"
                return AuditEntry(id: "live-\(i)", desc: desc, score: Int(e.riskScore ?? 0),
                                  status: status, decision: e.decision, time: time,
                                  tooltip: (e.signalReasons ?? []).joined(separator: "; "),
                                  type: type)
            }
        } catch { /* keep mock */ }
    }

    // MARK: - Trigger Fraud Demo

    func triggerFraud(_ type: FraudTriggerType) async {
        if type == .honeypot {
            riskModal = RiskModalState(
                isOpen: true,
                decision: "BLOCK",
                riskScore: 100,
                message: "• Cyber deception system triggered.\n• Decoy user resource probe detected on route: /api/admin/users.\n• Client session terminated. Traffic redirected to simulated sandbox."
            )
            return
        }

        let amount: Double = type == .block ? 200_000 : type == .warn ? 50_000 : 5_000
        let payload: [String: Any] = [
            "user_id": "priya",
            "action_type": "large_transfer",
            "amount": amount,
            "device_id": "device_unknown",
            "login_timestamp": ISO8601DateFormatter().string(from: Date()),
            "action_timestamp": ISO8601DateFormatter().string(from: Date()),
            "otp_attempts": type == .block ? 4 : 1,
            "retry_count": 0
        ]

        do {
            let res = try await APIClient.shared.executeAction(payload)
            let reasons = (res.triggeredSignals ?? [])
                .filter { $0.triggered }
                .compactMap { $0.reason }
            var extra = ""
            if res.decision == "ALLOW" { extra = "\n\nSuggestion: Consider investing in ELSS for tax savings." }
            else if res.decision == "WARN" { extra = "\n\nSuggestion: Try a smaller amount or verify your device." }
            else if res.decision == "BLOCK" { extra = "\n\nSuggestion: Please verify your identity before proceeding." }

            riskModal = RiskModalState(
                isOpen: true,
                decision: res.decision,
                riskScore: res.riskScore ?? 0,
                message: (reasons.isEmpty ? "AI detected unusual behavior" : "• " + reasons.joined(separator: "\n• ")) + extra
            )
        } catch {
            riskModal = RiskModalState(isOpen: true, decision: "BLOCK", riskScore: 0,
                                       message: "Error connecting to backend.")
        }
    }

    enum FraudTriggerType { case block, warn, allow, honeypot }

    // MARK: - Auto Simulation

    func toggleSimulation() {
        isSimulating.toggle()
        if isSimulating {
            simulationTask = Task {
                // Trigger immediately on start — don't make user wait 6 seconds
                guard !Task.isCancelled && isSimulating else { return }
                let types: [FraudTriggerType] = [.block, .warn, .allow, .honeypot]
                await triggerFraud(types.randomElement()!)

                // Then repeat every 6 seconds
                while !Task.isCancelled && isSimulating {
                    try? await Task.sleep(for: .seconds(6))
                    guard !Task.isCancelled && isSimulating else { break }
                    await triggerFraud(types.randomElement()!)
                }
            }
        } else {
            simulationTask?.cancel()
        }
    }
}
