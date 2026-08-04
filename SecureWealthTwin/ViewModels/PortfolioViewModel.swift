import Foundation

// MARK: - Portfolio ViewModel (mirrors Portfolio.js)

@MainActor
final class PortfolioViewModel: ObservableObject {
    @Published var isLoading: Bool = true
    @Published var totalAssets: String = "₹2,44,82,900"
    @Published var chartData: [ChartBarData] = defaultChartData
    @Published var holdings: [HoldingItem] = defaultHoldings
    @Published var filterText: String = ""
    @Published var riskModal = RiskModalState()
    @Published var pendingAction: (() -> Void)? = nil
    @Published var notification: (String, Bool)? = nil  // (message, isSuccess)

    static let defaultChartData: [ChartBarData] = [
        ChartBarData(month: "JAN", height: "30%"),
        ChartBarData(month: "FEB", height: "45%"),
        ChartBarData(month: "MAR", height: "35%"),
        ChartBarData(month: "APR", height: "55%"),
        ChartBarData(month: "MAY", height: "50%"),
        ChartBarData(month: "JUN", height: "70%"),
        ChartBarData(month: "JUL", height: "85%"),
    ]

    static let defaultHoldings: [HoldingItem] = [
        HoldingItem(id: "HD", name: "HDFC Flexi Cap Fund", code: "INF179K01YV8", type: "Equity · Flexi Cap", value: "₹8,42,000", return: "+18.2%", status: "OPTIMIZED", statusClass: "blue"),
        HoldingItem(id: "SB", name: "SBI Bluechip Fund", code: "INF200K01QX4", type: "Equity · Large Cap", value: "₹5,12,450", return: "+24.5%", status: "OVERWEIGHT", statusClass: "orange"),
        HoldingItem(id: "IC", name: "ICICI Pru Corporate Bond", code: "INF109K01Z48", type: "Debt · Corporate", value: "₹3,20,100", return: "-2.1%", status: "STABLE", statusClass: "gray"),
        HoldingItem(id: "AX", name: "Axis ELSS Tax Saver", code: "INF846K01CH7", type: "Equity · ELSS", value: "₹8,08,350", return: "+9.4%", status: "OPTIMIZED", statusClass: "blue"),
    ]

    var filteredHoldings: [HoldingItem] {
        guard !filterText.isEmpty else { return holdings }
        return holdings.filter {
            $0.name.localizedCaseInsensitiveContains(filterText) ||
            $0.type.localizedCaseInsensitiveContains(filterText)
        }
    }

    var chartHeights: [Double] {
        chartData.compactMap { item in
            let str = item.height.replacingOccurrences(of: "%", with: "")
            return Double(str)
        }
    }

    private var userAPIId: String = "2"

    func load(userId: String = "2") async {
        userAPIId = userId
        do {
            let res = try await APIClient.shared.fetchPortfolioHistory(userId: userId)
            if let data = res.chartData, !data.isEmpty { chartData = data }
            if let h = res.holdings, !h.isEmpty { holdings = h }
            if let t = res.totalAssets { totalAssets = t }
        } catch { /* use defaults */ }
        isLoading = false
    }

    func executeSecurityGate(action: @escaping () -> Void, metadata: [String: Any]) async {
        do {
            let res = try await APIClient.shared.executeAction(metadata)
            pendingAction = action
            riskModal = RiskModalState(isOpen: true, decision: res.decision,
                                       riskScore: res.riskScore ?? 0, message: res.message ?? "")
        } catch {
            pendingAction = action
            riskModal = RiskModalState(isOpen: true, decision: "BLOCK",
                                       message: "Security protocols offline. Wealth actions restricted.")
        }
    }
}
