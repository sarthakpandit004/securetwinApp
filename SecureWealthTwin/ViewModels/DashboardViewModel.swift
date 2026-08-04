import Foundation
import SwiftUI
import Combine

// MARK: - Dashboard ViewModel (mirrors Dashboard.js state + effects)

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var isLoading: Bool = true
    @Published var profileName: String = "Loading..."
    @Published var healthScore: Int = 0
    @Published var animatedScore: Int = 0
    @Published var velocityPeriod: String = "6M"
    @Published var velocityData: [VelocityBar] = MockVelocityData.all
    @Published var outflowData: [OutflowSlice] = MockOutflowData.all
    @Published var nudges: [NudgeItem] = []
    @Published var goals: [GoalItem] = []
    @Published var newGoalTitle: String = ""
    @Published var news: [NewsArticle] = MockMarketData.news
    @Published var toast: String? = nil
    @Published var emergencyHeirMode: Bool = false
    @Published var sleepPending: [String: Any]? = nil
    @Published var nightLock = NightLockState()
    @Published var nomineeInput = NomineeInput()
    @Published var showSettings: Bool = false
    @Published var riskModal = RiskModalState()
    @Published var pendingAction: (() -> Void)? = nil
    @Published var transactions: [Transaction] = []

    private var scoreTimer: Timer?

    struct NightLockState {
        var enabled: Bool = false
        var start: String = "22:00"
        var end: String = "07:00"
    }

    // MARK: - Load data

    func load(personaKey: String, userId: Int = 2) {
        legacyUserId = userId
        nudges = MockNudges.nudges(for: personaKey)
        sleepPending = UserDefaultsManager.shared.sleepOnItPending

        Task {
            await fetchDashboard()
            await fetchNews()
        }
    }

    private var legacyUserId: Int = 2

    func setUserId(_ id: Int) { legacyUserId = id }

    private func fetchDashboard() async {
        // If a newly registered user has a UUID, use it directly; otherwise use legacy int
        let userIdForAPI: String
        if let uuid = UserDefaultsManager.shared.registeredUserUUID {
            userIdForAPI = uuid
        } else {
            userIdForAPI = "\(legacyUserId)"
        }
        do {
            let res = try await APIClient.shared.fetchDashboardByStringId(userId: userIdForAPI)
            profileName = res.user?.name ?? "User"
            healthScore = res.user?.healthScore ?? 72
            transactions = res.transactions ?? []

            // Apply security settings from backend
            if let u = res.user {
                nightLock.enabled = u.nightLockEnabled ?? false
                nightLock.start   = u.nightLockStart ?? "22:00"
                nightLock.end     = u.nightLockEnd ?? "07:00"
                emergencyHeirMode = u.isEmergencyHeirMode ?? false
                if let name  = u.nomineeName  { nomineeInput.name  = name  }
                if let phone = u.nomineePhone { nomineeInput.phone = phone }
                if let rel   = u.nomineeRelation { nomineeInput.relation = rel }
            }

            animateScore()

            // Load goals from backend
            let goalsRes = try? await APIClient.shared.fetchGoals(userId: legacyUserId)
            goals = goalsRes ?? []
        } catch {
            finishLoading(personaFallback: true)
        }
        isLoading = false
    }

    private func finishLoading(personaFallback: Bool) {
        if personaFallback {
            profileName = "Priya Sharma"
            healthScore = 72
        }
        animateScore()
        isLoading = false
    }

    private func animateScore() {
        let target = healthScore
        var current = 0
        scoreTimer?.invalidate()
        scoreTimer = Timer.scheduledTimer(withTimeInterval: 0.04, repeats: true) { [weak self] t in
            guard let self else { t.invalidate(); return }
            current = min(current + max(1, target / 30), target)
            Task { @MainActor in self.animatedScore = current }
            if current >= target { t.invalidate() }
        }
    }

    private func fetchNews() async {
        do {
            let res = try await APIClient.shared.fetchNews()
            if let articles = res.articles, !articles.isEmpty {
                news = articles
            }
        } catch { /* keep mock */ }
    }

    // MARK: - Velocity Chart logic (mirrors getVelocityChartData in Dashboard.js)

    var computedVelocityData: [VelocityBar] {
        if transactions.isEmpty { return staticVelocityFallback }
        return buildVelocityFromTransactions()
    }

    private var staticVelocityFallback: [VelocityBar] {
        switch velocityPeriod {
        case "1M":
            let total = MockVelocityData.all.last?.amt ?? 135000
            let weights = [0.20, 0.24, 0.26, 0.30]
            return weights.enumerated().map { i, w in
                VelocityBar(id: "w\(i)", name: "Week \(i+1)", amt: (total * w).rounded(),
                            isCurrent: i == weights.count - 1)
            }
        case "1Y":
            let earlier = [
                VelocityBar(id: "sep", name: "Sep", amt: 42000),
                VelocityBar(id: "oct", name: "Oct", amt: 48000),
                VelocityBar(id: "nov", name: "Nov", amt: 51000),
                VelocityBar(id: "dec2", name: "Dec", amt: 47000),
            ]
            return earlier + MockVelocityData.all
        default: // 6M
            return Array(MockVelocityData.all.suffix(6))
        }
    }

    private func buildVelocityFromTransactions() -> [VelocityBar] {
        let sorted = transactions.sorted { a, b in
            let df = ISO8601DateFormatter()
            let da = df.date(from: a.date) ?? Date.distantPast
            let db = df.date(from: b.date) ?? Date.distantPast
            return da < db
        }
        guard let lastDate = sorted.last.flatMap({ ISO8601DateFormatter().date(from: $0.date) }) else {
            return staticVelocityFallback
        }

        if velocityPeriod == "1M" {
            let startDate = Calendar.current.date(byAdding: .day, value: -30, to: lastDate)!
            var weeks: [VelocityBar] = (1...4).map { i in
                VelocityBar(id: "w\(i)", name: "Week \(i)", amt: 0)
            }
            let df = ISO8601DateFormatter()
            for tx in sorted {
                guard let d = df.date(from: tx.date), d >= startDate, d <= lastDate else { continue }
                let diff = d.timeIntervalSince(startDate)
                let weekIdx = min(3, Int(diff / (60*60*24*7.5)))
                weeks[weekIdx].amt += tx.type == "credit" ? tx.amount : -tx.amount
            }
            return weeks.map { b in VelocityBar(id: b.id, name: b.name, amt: max(0, b.amt)) }
        }

        let count = velocityPeriod == "6M" ? 6 : 12
        var months: [(year: Int, month: Int, name: String, amt: Double)] = []
        let cal = Calendar.current
        let df2 = ISO8601DateFormatter()
        for i in stride(from: count-1, through: 0, by: -1) {
            let d = cal.date(byAdding: .month, value: -i, to: lastDate)!
            let comps = cal.dateComponents([.year, .month], from: d)
            let name = d.formatted(.dateTime.month(.abbreviated))
            months.append((comps.year!, comps.month!, name, 0))
        }
        for tx in sorted {
            guard let d = df2.date(from: tx.date) else { continue }
            let comps = cal.dateComponents([.year, .month], from: d)
            if let idx = months.firstIndex(where: { $0.year == comps.year && $0.month == comps.month }) {
                months[idx].amt += tx.type == "credit" ? tx.amount : -tx.amount
            }
        }
        return months.enumerated().map { i, m in
            VelocityBar(id: "m\(i)", name: m.name, amt: max(0, m.amt))
        }
    }

    // MARK: - Actions

    func addGoal() async {
        let title = newGoalTitle.trimmingCharacters(in: .whitespaces)
        guard !title.isEmpty else { toast = "Please enter a valid goal title."; return }

        do {
            let goal = try await APIClient.shared.addGoal(
                userId: legacyUserId,
                title: title,
                targetAmount: 100000,
                deadline: "2026-12-31"
            )
            goals.append(goal)
            newGoalTitle = ""
            toast = "Goal added successfully"
        } catch {
            toast = "Failed to add goal"
        }
    }

    func executeSecurityGate(action: @escaping () -> Void, metadata: [String: Any]) async {
        if emergencyHeirMode {
            toast = "Access Denied: Nominee emergency view mode is active."
            return
        }
        do {
            let res = try await APIClient.shared.executeAction(metadata)
            let reasons = (res.triggeredSignals ?? [])
                .filter { $0.triggered }
                .compactMap { $0.reason }
                .joined(separator: "\n• ")
            pendingAction = action
            riskModal = RiskModalState(
                isOpen: true,
                decision: res.decision,
                riskScore: res.riskScore ?? 0,
                message: reasons.isEmpty ? "No major risk signals detected." : "• " + reasons
            )
        } catch {
            pendingAction = action
            riskModal = RiskModalState(isOpen: true, decision: "BLOCK", riskScore: 0,
                                       message: "Security protocols offline. Wealth actions restricted.")
        }
    }

    func loadProfile() async {
        do {
            let res = try await APIClient.shared.loadProfile()
            if let u = res.user {
                nightLock.enabled = u.nightLockEnabled ?? false
                nightLock.start = u.nightLockStart ?? "22:00"
                nightLock.end = u.nightLockEnd ?? "07:00"
                if let nom = u.nominee {
                    nomineeInput = NomineeInput(name: nom.name, phone: nom.phone, relation: nom.relation, isEmergencyHeir: nom.isEmergencyHeir)
                    emergencyHeirMode = nom.isEmergencyHeir
                }
            }
        } catch { /* use defaults */ }
    }

    func saveNightLock() async {
        do {
            try await APIClient.shared.saveNightLock(
                enabled: nightLock.enabled,
                start: nightLock.start,
                end: nightLock.end
            )
        } catch { /* ignore */ }
    }

    func saveNominee() async {
        do {
            try await APIClient.shared.saveNominee(nomineeInput)
            emergencyHeirMode = nomineeInput.isEmergencyHeir
        } catch { /* ignore */ }
    }
}
