import Foundation

// MARK: - Fraud Models (mirrors FRAUD_SCENARIOS in personas.js)

struct FraudScenario: Identifiable {
    let id: String
    let user: String
    let action: String
    let device: String
    let score: Int
    let level: FraudLevel
    let signals: [FraudSignal]
}

enum FraudLevel: String {
    case allow, warn, block
}

struct FraudSignal: Identifiable {
    let id = UUID()
    let label: String
    let pts: Int
}

// Mirrors FRAUD_SCENARIOS array
enum FraudScenarios {
    static let all: [FraudScenario] = [
        FraudScenario(
            id: "block",
            user: "Arjun",
            action: "Transfer ₹1,20,000",
            device: "New device (iPhone 15)",
            score: 72,
            level: .block,
            signals: [
                FraudSignal(label: "New device", pts: 20),
                FraudSignal(label: "Amount 3.1× avg", pts: 25),
                FraudSignal(label: "OTP retry", pts: 20),
                FraudSignal(label: "Night action", pts: 10),
            ]
        ),
        FraudScenario(
            id: "warn",
            user: "Priya",
            action: "Start SIP ₹25,000 in new fund",
            device: "Known device",
            score: 40,
            level: .warn,
            signals: [
                FraudSignal(label: "First-time fund", pts: 15),
                FraudSignal(label: "Amount 1.8× avg", pts: 15),
                FraudSignal(label: "Fast action", pts: 10),
            ]
        ),
        FraudScenario(
            id: "allow",
            user: "Ramesh",
            action: "SIP ₹5,000 HDFC Bluechip",
            device: "Known device",
            score: 8,
            level: .allow,
            signals: [
                FraudSignal(label: "Trusted device", pts: 0),
                FraudSignal(label: "Regular amount", pts: 8),
            ]
        ),
    ]
}

// MARK: - Risk Modal State (mirrors riskModal state in React components)

struct RiskModalState {
    var isOpen: Bool = false
    var decision: String = ""
    var riskScore: Double = 0
    var message: String = ""
}

// MARK: - Audit Log Entry (mirrors ALL_EVALUATIONS in Alerts.js)

struct AuditEntry: Identifiable {
    let id: String
    let desc: String
    let score: Int
    let status: AuditStatus
    let decision: String
    let time: String
    let tooltip: String
    let type: AuditEntryType
}

enum AuditStatus: String {
    case honeypot, block, warn, allow
}

enum AuditEntryType: String {
    case honeypot, security, normal
}

// Static fallback entries
enum MockAuditEntries {
    static let all: [AuditEntry] = [
        AuditEntry(id: "1", desc: "HONEYPOT PROBE — /api/admin/users", score: 100, status: .honeypot, decision: "HONEYPOT_TRIGGERED", time: "10:42:31", tooltip: "An automated attack probe accessed a decoy asset. Session terminated.", type: .honeypot),
        AuditEntry(id: "2", desc: "Transfer ₹1.2L · suspicious_actor", score: 90, status: .block, decision: "BLOCK", time: "10:38:12", tooltip: "Multiple fraud signals: new device, night transfer, amount 3x avg.", type: .security),
        AuditEntry(id: "3", desc: "ELSS ₹25k · Ramesh", score: 40, status: .warn, decision: "WARN", time: "10:30:05", tooltip: "First-time fund type detected.", type: .security),
        AuditEntry(id: "4", desc: "SIP ₹3k · Priya", score: 12, status: .allow, decision: "ALLOW", time: "10:22:18", tooltip: "No risk signals detected.", type: .normal),
        AuditEntry(id: "5", desc: "Gold buy · Priya", score: 8, status: .allow, decision: "ALLOW", time: "10:15:44", tooltip: "Low risk transaction.", type: .normal),
        AuditEntry(id: "6", desc: "NPS ₹5k · Neha", score: 20, status: .allow, decision: "ALLOW", time: "09:58:02", tooltip: "Trusted recurring contribution.", type: .normal),
    ]
}

// Signal weights for the fraud engine explainability panel
struct SignalWeight: Identifiable {
    let id = UUID()
    let label: String
    let weight: String
    let level: FraudLevel
}

enum MockSignalWeights {
    static let all: [SignalWeight] = [
        SignalWeight(label: "Honeypot triggered", weight: "+40", level: .block),
        SignalWeight(label: "New/untrusted device", weight: "+20", level: .warn),
        SignalWeight(label: "Action < 10s after login", weight: "+15", level: .warn),
        SignalWeight(label: "Amount > 2.5× 90-day avg", weight: "+25", level: .block),
        SignalWeight(label: "OTP retry > 2 attempts", weight: "+20", level: .warn),
        SignalWeight(label: "First-time fund type", weight: "+15", level: .warn),
        SignalWeight(label: "Cancel-retry loop > 3×", weight: "+10", level: .allow),
        SignalWeight(label: "Night transfer > ₹50k", weight: "+10", level: .allow),
    ]
}
