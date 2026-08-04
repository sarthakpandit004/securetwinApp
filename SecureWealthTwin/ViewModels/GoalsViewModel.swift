import Foundation

// MARK: - Goals ViewModel (mirrors Goals.js)

@MainActor
final class GoalsViewModel: ObservableObject {
    @Published var pillars: [GoalPillar] = GoalPillar.defaultPillars
    @Published var monthlyContribution: Double = 4500
    @Published var expectedYield: Double = 7.2
    @Published var riskIdx: Int = 1
    @Published var isRecalculating: Bool = false
    @Published var peakLiquidity: Double = 82_41_500
    @Published var probability: Int = 38
    @Published var optimisticBars: [Double] = [14, 22, 34, 50, 68, 100]
    @Published var standardBars: [Double] = [11, 18, 27, 40, 54, 80]
    @Published var riskModal = RiskModalState()
    @Published var pendingAction: (() -> Void)? = nil

    // Savings Simulator
    @Published var sipBoost: Double = 0
    @Published var annualReturn: Double = 8
    @Published var serverMonths: Int? = nil
    @Published var serverStatus: ServerStatus = .idle

    enum ServerStatus { case idle, loading, ok, unavailable }

    static let barYears = [2024, 2028, 2032, 2036, 2040, 2045]
    let riskOptions = ["Conservative", "Balanced", "Aggressive"]

    private var userAPIId: String = "2"

    // MARK: - Load

    func load(userId: String = "2") async {
        userAPIId = userId
        do {
            let res = try await APIClient.shared.fetchGoals(userId: userId)
            if !res.isEmpty {
                pillars = res.map { goal in
                    GoalPillar(
                        id: goal.id ?? UUID().uuidString,
                        icon: goal.icon ?? "🏠",
                        badge: goal.badge ?? "Target",
                        name: goal.title,
                        description: goal.description ?? "",
                        progress: goal.progress ?? 0,
                        minLabel: "₹0",
                        maxLabel: goal.targetAmount.map { Double($0).inrFormatted + " Target" } ?? "Target",
                        nudge: GoalPillar.Nudge(type: "info", label: "Info", text: "Track your progress.")
                    )
                }
            }
        } catch { /* use defaults */ }
    }

    // MARK: - Capital Simulator (mirrors handleRecalc)

    func recalculate() async {
        isRecalculating = true
        try? await Task.sleep(for: .seconds(0.7))
        let scale = (monthlyContribution / 4500) * (expectedYield / 7.2) * (1 + Double(riskIdx - 1) * 0.12)
        optimisticBars = [14, 22, 34, 50, 68, 100].map { min(100, ($0 * scale).rounded()) }
        standardBars = [11, 18, 27, 40, 54, 80].map { min(100, ($0 * scale).rounded()) }
        peakLiquidity = (82_41_500 * scale).rounded()
        probability = min(95, Int((38 * scale).rounded()))
        isRecalculating = false
    }

    // MARK: - Savings Simulator projection

    static let goalAmount: Double = 8_00_000
    static let goalSaved: Double = 1_50_000
    static let baseSIP: Double = 5_000

    func buildProjection(sip: Double, annualReturn: Double) -> [(month: Int, balance: Double)] {
        let monthlyReturn = annualReturn / 100 / 12
        var data: [(Int, Double)] = []
        var balance = Self.goalSaved
        for m in 0...120 {
            balance = balance * (1 + monthlyReturn) + sip
            data.append((m, balance.rounded()))
            if balance >= Self.goalAmount { break }
        }
        return data
    }

    var baseProjection: [(month: Int, balance: Double)] {
        buildProjection(sip: Self.baseSIP, annualReturn: annualReturn)
    }

    var boostedProjection: [(month: Int, balance: Double)] {
        buildProjection(sip: Self.baseSIP + sipBoost, annualReturn: annualReturn)
    }

    var baseMonths: Int { max(0, baseProjection.count - 1) }
    var newMonths: Int { max(0, boostedProjection.count - 1) }
    var monthsSaved: Int { baseMonths - newMonths }

    func crossCheckWithServer() async {
        serverStatus = .loading
        do {
            let res = try await APIClient.shared.fetchGoalProjection(
                currentSavings: Self.goalSaved,
                monthlyContribution: Self.baseSIP + sipBoost,
                goalAmount: Self.goalAmount,
                expectedReturn: annualReturn,
                monthsRemaining: 120
            )
            if let m = res.projectedMonths, m >= 0 {
                serverMonths = m
                serverStatus = .ok
            } else {
                serverStatus = .unavailable
            }
        } catch { serverStatus = .unavailable }
    }

    // MARK: - Security gate for goal actions

    func securityGate(action: @escaping () -> Void, metadata: [String: Any]) async {
        // From Goals.js - always shows error for emergency heir mode
        // In practice, checks user from localStorage
        do {
            let res = try await APIClient.shared.executeAction(metadata)
            pendingAction = action
            riskModal = RiskModalState(isOpen: true, decision: res.decision,
                                       riskScore: res.riskScore ?? 0, message: res.message ?? "")
        } catch {
            pendingAction = action
            riskModal = RiskModalState(isOpen: true, decision: "BLOCK",
                                       message: "Security protocols offline.")
        }
    }
}

// MARK: - GoalPillar (mirrors PILLARS array in Goals.js)

struct GoalPillar: Identifiable {
    let id: String
    let icon: String
    let badge: String
    let name: String
    let description: String
    let progress: Int
    let minLabel: String
    let maxLabel: String
    let nudge: Nudge

    struct Nudge {
        let type: String  // "success" | "warn" | "info"
        let label: String
        let text: String
    }

    static let defaultPillars: [GoalPillar] = [
        GoalPillar(id: "estate", icon: "🏠", badge: "Target 2026",
                   name: "Estate Acquisition", description: "Down payment for primary residence.",
                   progress: 64, minLabel: "₹0", maxLabel: "₹25,00,000 Target",
                   nudge: Nudge(type: "success", label: "Nudge",
                                text: "Increasing monthly allocation by ₹42,205 reaches target 4 months earlier.")),
        GoalPillar(id: "education", icon: "🎓", badge: "Target 2032",
                   name: "Legacy Education", description: "University fund for descendants.",
                   progress: 31, minLabel: "₹0", maxLabel: "₹19,00,000 Target",
                   nudge: Nudge(type: "warn", label: "Attention",
                                text: "Inflation projections suggest a 12% increase in cost. Adjust target?")),
        GoalPillar(id: "liquidity", icon: "🌱", badge: "Target 2045",
                   name: "Liquidity Freedom", description: "Full passive income retirement.",
                   progress: 12, minLabel: "₹0", maxLabel: "₹4.9cr Target",
                   nudge: Nudge(type: "info", label: "Momentum",
                                text: "Compounding interest has accelerated your timeline by 18 months.")),
    ]
}
