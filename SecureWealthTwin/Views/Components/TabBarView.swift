import SwiftUI

// MARK: - Floating AI Button (visible on every tab except Chat)

struct FloatingAIButton: View {
    let action: () -> Void
    @State private var pulsing = false
    @State private var bounce = false

    var body: some View {
        Button(action: { action(); Haptic.medium() }) {
            ZStack {
                // Pulse ring
                Circle()
                    .fill(Color(hex: "#005f52").opacity(0.25))
                    .frame(width: 66, height: 66)
                    .scaleEffect(pulsing ? 1.25 : 1.0)
                    .opacity(pulsing ? 0 : 0.6)
                    .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false), value: pulsing)

                // Main button
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: "#14b8a6"), Color(hex: "#005f52")],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 54, height: 54)
                    .shadow(color: Color(hex: "#005f52").opacity(0.45), radius: 12, x: 0, y: 6)
                    .scaleEffect(bounce ? 0.92 : 1.0)

                // Icon
                VStack(spacing: 1) {
                    Text("W")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("AI")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.white.opacity(0.85))
                        .tracking(1)
                }

                // Online dot
                Circle()
                    .fill(Color(hex: "#22c55e"))
                    .frame(width: 11, height: 11)
                    .overlay(Circle().stroke(Color.white, lineWidth: 2))
                    .offset(x: 18, y: -18)
            }
        }
        .buttonStyle(PlainButtonStyle())
        .onAppear { pulsing = true }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in withAnimation(.spring(duration: 0.15)) { bounce = true } }
                .onEnded { _ in withAnimation(.spring(duration: 0.3)) { bounce = false } }
        )
    }
}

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
    @State private var showAIChat: Bool = false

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
            .onChange(of: selectedTab) { new in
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

            // Amber banner — only show when backend is truly unreachable, auto-hide when back
            if appState.showAmberBanner {
                VStack {
                    HStack(spacing: 8) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.system(size: 13))
                        Text("Connecting to server… Demo data shown.")
                            .font(.system(size: 12, weight: .medium))
                        Spacer()
                        Button(action: { appState.showAmberBanner = false }) {
                            Image(systemName: "xmark")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(.white.opacity(0.8))
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    .background(Color(hex: "#f59e0b"))
                    Spacer()
                }
                .zIndex(500)
                .transition(.move(edge: .top).combined(with: .opacity))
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

            // ─── Floating AI Button (hidden on Chat tab) ──────────────────
            if selectedTab != .chat {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        FloatingAIButton { showAIChat = true }
                            .padding(.trailing, 20)
                            .padding(.bottom, 90) // above tab bar
                    }
                }
                .zIndex(900)
                .transition(.scale(scale: 0.6).combined(with: .opacity))
                .animation(.spring(response: 0.4, dampingFraction: 0.7), value: selectedTab)
            }
        }
        .sheet(isPresented: $showAIChat) {
            NavigationStack {
                ChatView()
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button("Done") { showAIChat = false }
                                .foregroundColor(Color(hex: "#005f52"))
                        }
                    }
            }
            .environmentObject(appState)
        }
        .task {
            await checkHealth()
            await fetchDisclaimer()
        }
    }

    private func checkHealth() async {
        // Retry up to 3 times before showing banner (avoids false alarm on startup)
        for attempt in 1...3 {
            do {
                _ = try await APIClient.shared.checkHealth()
                withAnimation { appState.showAmberBanner = false }
                return
            } catch {
                if attempt == 3 { withAnimation { appState.showAmberBanner = true } }
                else { try? await Task.sleep(for: .seconds(2)) }
            }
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
