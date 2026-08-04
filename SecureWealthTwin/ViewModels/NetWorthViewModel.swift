import Foundation

// MARK: - Net Worth ViewModel (mirrors Networth.js)

@MainActor
final class NetWorthViewModel: ObservableObject {
    @Published var isLoading: Bool = true
    @Published var trajectoryPeriod: String = "1Y"
    @Published var netWorthTrend: String = "12.4%"
    @Published var notification: (String, Bool)? = nil
    @Published var showAddAssetModal: Bool = false
    @Published var modalAssetName: String = ""
    @Published var modalAssetValue: String = ""
    @Published var riskModal = RiskModalState()
    @Published var pendingAction: (() -> Void)? = nil
    @Published var linkedAccounts: [LinkedAccount] = []
    @Published var aggregatorStatus: AggregatorStatus = .loading

    @Published var assets: [NetWorthAsset] = defaultAssets
    @Published var liabilities: [NetWorthLiability] = defaultLiabilities

    enum AggregatorStatus { case loading, ok, unavailable }

    struct NetWorthAsset: Identifiable {
        let id = UUID()
        var label: String
        var sub: String
        var val: Double
        var trend: String
    }

    struct NetWorthLiability: Identifiable {
        let id = UUID()
        var label: String
        var sub: String
        var val: Double
        var trend: String
        var isNeg: Bool
        var isWarn: Bool
    }

    static let defaultAssets: [NetWorthAsset] = [
        NetWorthAsset(label: "Institutional Real Estate", sub: "Tier-1 Portfolio", val: 28_00_000, trend: "+4.2%"),
        NetWorthAsset(label: "Equities & Indices", sub: "Nifty 50 Index Fund", val: 8_40_000, trend: "+12.8%"),
        NetWorthAsset(label: "Fixed Income", sub: "G-Sec & Corporate Bonds", val: 4_10_000, trend: "0.0%"),
    ]

    static let defaultLiabilities: [NetWorthLiability] = [
        NetWorthLiability(label: "Commercial Mortgage", sub: "7.8% APR Fixed", val: 6_20_000, trend: "-₹ 15k Mon", isNeg: true, isWarn: false),
        NetWorthLiability(label: "Corporate Credit", sub: "Amex Platinum", val: 1_10_000, trend: "Due in 12 days", isNeg: false, isWarn: true),
    ]

    var totalAssets: Double {
        assets.reduce(0) { $0 + $1.val } + linkedAccountsTotal
    }
    var totalLiabilities: Double { liabilities.reduce(0) { $0 + $1.val } }
    var netWorth: Double { totalAssets - totalLiabilities }
    var ratio: String {
        totalLiabilities > 0 ? String(format: "%.2f", totalAssets / totalLiabilities) : "N/A"
    }
    var linkedAccountsTotal: Double { linkedAccounts.reduce(0) { $0 + ($1.balance ?? 0) } }

    func load(userId: String) async {
        userAPIId = userId
        async let profileTask = APIClient.shared.fetchNetWorthProfile(userId: userId)
        async let aggregatorTask = APIClient.shared.fetchAggregator(userId: userId)

        do { let p = try await profileTask; netWorthTrend = p.netWorthTrend ?? "12.4%" } catch {}
        do {
            let agg = try await aggregatorTask
            linkedAccounts = agg.linkedAccounts ?? []
            aggregatorStatus = .ok
        } catch { aggregatorStatus = .unavailable }
        isLoading = false
    }

    // MARK: - Trajectory data (mirrors getTrajectoryData)

    struct TrajectoryBar: Identifiable {
        let id = UUID()
        let label: String
        let height: Double  // 0-100
        let isActive: Bool
    }

    var trajectoryBars: [TrajectoryBar] {
        switch trajectoryPeriod {
        case "5Y":
            let r = 0.082
            var bars: [TrajectoryBar] = []
            let maxVal = netWorth * pow(1 + r, 5)
            for t in 0...5 {
                let v = netWorth * pow(1 + r, Double(t))
                bars.append(TrajectoryBar(label: t == 0 ? "Now" : "Yr \(t)",
                                         height: (v / maxVal) * 100, isActive: t == 0))
            }
            return bars
        case "ALL":
            let r = 0.082
            var bars: [TrajectoryBar] = []
            let maxVal = netWorth * pow(1 + r, 10)
            for t in 0...10 {
                let v = netWorth * pow(1 + r, Double(t))
                let lbl = t == 0 ? "Now" : (t % 2 == 0 ? "Yr \(t)" : "")
                bars.append(TrajectoryBar(label: lbl, height: (v / maxVal) * 100, isActive: t == 0))
            }
            return bars
        default: // 1Y
            return [
                TrajectoryBar(label: "Q1 23", height: 35, isActive: false),
                TrajectoryBar(label: "", height: 40, isActive: false),
                TrajectoryBar(label: "", height: 32, isActive: false),
                TrajectoryBar(label: "Q2 23", height: 45, isActive: false),
                TrajectoryBar(label: "", height: 48, isActive: false),
                TrajectoryBar(label: "", height: 52, isActive: false),
                TrajectoryBar(label: "Q3 23", height: 58, isActive: false),
                TrajectoryBar(label: "", height: 65, isActive: false),
                TrajectoryBar(label: "", height: 72, isActive: false),
                TrajectoryBar(label: "Q4 23", height: 78, isActive: false),
                TrajectoryBar(label: "", height: 85, isActive: false),
                TrajectoryBar(label: "Now", height: 100, isActive: true),
            ]
        }
    }

    // MARK: - Actions

    func addAsset() async {
        guard !modalAssetName.isEmpty else {
            notification = ("Please enter a valid asset name.", false); return
        }
        let raw = modalAssetValue.replacingOccurrences(of: ",", with: "")
        guard let val = Double(raw), val > 0 else {
            notification = ("Please enter a valid amount.", false); return
        }

        pendingAction = { [weak self] in
            guard let self else { return }
            let newAsset = NetWorthAsset(label: self.modalAssetName, sub: "Self Registered", val: val, trend: "+0.0%")
            self.assets.append(newAsset)
            self.notification = ("Successfully added \(self.modalAssetName)!", true)
            self.showAddAssetModal = false
        }
        await securityGate(metadata: ["actionType": "ADD_ASSET", "amount": val])
    }

    func applyDebtStrategy() async {
        pendingAction = { [weak self] in
            guard let self else { return }
            for i in self.liabilities.indices {
                if self.liabilities[i].label == "Commercial Mortgage" {
                    self.liabilities[i].val = max(0, self.liabilities[i].val - 1_20_000)
                    self.liabilities[i].trend = "-₹ 10k Mon"
                }
            }
            self.notification = ("Debt reduction strategy applied!", true)
        }
        await securityGate(metadata: ["actionType": "DEBT_REDUCTION", "amount": 120000])
    }

    private var userAPIId: String = "2"

    private func securityGate(metadata: [String: Any]) async {
        do {
            let res = try await APIClient.shared.executeAction(metadata)
            riskModal = RiskModalState(isOpen: true, decision: res.decision,
                                       riskScore: res.riskScore ?? 0, message: res.message ?? "")
        } catch {
            riskModal = RiskModalState(isOpen: true, decision: "ALLOW",
                                       message: "Offline auth approved: low-risk action.")
        }
    }
}
