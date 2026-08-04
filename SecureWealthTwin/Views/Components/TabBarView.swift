import SwiftUI

// MARK: - Tab identifiers

enum AppTab: String, CaseIterable {
    case dashboard = "dashboard"
    case goals = "goals"
    case networth = "networth"
    case portfolio = "portfolio"
    case chat = "chat"
    case alerts = "alerts"

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2.fill"
        case .goals: return "target"
        case .networth: return "building.columns.fill"
        case .portfolio: return "chart.pie.fill"
        case .chat: return "bubble.left.and.bubble.right.fill"
        case .alerts: return "shield.exclamationmark.fill"
        }
    }

    var label: String {
        switch self {
        case .dashboard: return "Dashboard"
        case .goals: return "Goals"
        case .networth: return "Net Worth"
        case .portfolio: return "Portfolio"
        case .chat: return "AI Coach"
        case .alerts: return "Alerts"
        }
    }

    var localized: String { label } // Could use t() here per language
}

// MARK: - Main Tab View (replaces Navbar.js sidebar with native iOS tab bar)

struct MainTabView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedTab: AppTab = .dashboard
    @State private var showFraudModal: Bool = false
    @State private var showConsentModal: Bool = false

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                // Dashboard has its own NavigationStack internally
                DashboardView()
                    .tabItem { Label(AppTab.dashboard.label, systemImage: AppTab.dashboard.icon) }
                    .tag(AppTab.dashboard)

                NavigationStack {
                    GoalsView()
                }
                .tabItem { Label(AppTab.goals.label, systemImage: AppTab.goals.icon) }
                .tag(AppTab.goals)

                NavigationStack {
                    NetWorthView()
                }
                .tabItem { Label(AppTab.networth.label, systemImage: AppTab.networth.icon) }
                .tag(AppTab.networth)

                NavigationStack {
                    PortfolioView()
                }
                .tabItem { Label(AppTab.portfolio.label, systemImage: AppTab.portfolio.icon) }
                .tag(AppTab.portfolio)

                // Chat gets its own NavigationStack — no inner one in ChatView
                NavigationStack {
                    ChatView()
                }
                .tabItem { Label(AppTab.chat.label, systemImage: AppTab.chat.icon) }
                .tag(AppTab.chat)

                NavigationStack {
                    AlertsView()
                }
                .tabItem { Label(AppTab.alerts.label, systemImage: AppTab.alerts.icon) }
                .tag(AppTab.alerts)
            }
            .tint(Color(hex: "#005f52"))
            .onChange(of: selectedTab) { _, new in
                if [.portfolio, .dashboard, .networth].contains(new) {
                    UserDefaultsManager.shared.lastLossViewTimestamp = Date()
                }
            }

            // Consent modal overlay
            if !appState.consentGiven {
                ConsentModal {
                    appState.consentGiven = true
                    UserDefaultsManager.shared.consentAccepted = true
                }
            }

            // Fraud scenario modal overlay
            if let scenario = appState.activeFraudScenario {
                FraudModal(scenario: scenario) {
                    appState.activeFraudScenario = nil
                }
            }

            // Global amber banner (service unavailable)
            if appState.showAmberBanner {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 13))
                        Text("Some services are unavailable. Demo mode active.")
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .padding(.horizontal, 16)
                    .background(Color(hex: "#d97706"))
                    Spacer()
                }
                .zIndex(500)
            }

            // Global toast notifications
            if let err = appState.toastError {
                VStack {
                    ToastView(message: err, type: .error) { appState.toastError = nil }
                        .padding(.top, 60)
                    Spacer()
                }
                .zIndex(999)
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.spring(duration: 0.35), value: err)
            }
            if let suc = appState.toastSuccess {
                VStack {
                    ToastView(message: suc, type: .success) { appState.toastSuccess = nil }
                        .padding(.top, 60)
                    Spacer()
                }
                .zIndex(999)
                .transition(.move(edge: .top).combined(with: .opacity))
                .animation(.spring(duration: 0.35), value: suc)
            }
        }
        .task {
            await checkHealth()
            await fetchDisclaimer()
        }
    }

    private func checkHealth() async {
        do {
            _ = try await APIClient.shared.checkHealth()
            appState.showAmberBanner = false
        } catch {
            appState.showAmberBanner = true
        }
    }

    private func fetchDisclaimer() async {
        do {
            let res = try await APIClient.shared.fetchCompliance()
            if let banner = res.simulationBanner {
                appState.disclaimerText = banner
            }
        } catch {}
    }
}
