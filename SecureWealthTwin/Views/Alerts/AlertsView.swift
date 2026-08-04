import SwiftUI

// MARK: - Alerts / Fraud Intercept View (mirrors Alerts.js)

struct AlertsView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm = AlertsViewModel()

    var body: some View {
        ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Two-column grid
                    VStack(spacing: 14) {
                        // Signal Weights
                        signalWeightsCard
                        // Audit Log
                        auditLogCard
                    }

                    // Demo Triggers
                    demoTriggersCard

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 16)
            }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Fraud Intercept")
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: 8) {
                    // Pulsing dot when active
                    if vm.isSimulating {
                        PulsingDot()
                    }
                    Text("Live sim")
                        .font(.system(size: 12))
                        .foregroundColor(vm.isSimulating ? Color(hex: "#dc2626") : .secondary)
                        .fontWeight(vm.isSimulating ? .semibold : .regular)
                    Toggle("", isOn: Binding(
                        get: { vm.isSimulating },
                        set: { _ in vm.toggleSimulation() }
                    ))
                    .labelsHidden()
                    .tint(Color(hex: "#dc2626"))
                    .scaleEffect(0.8)
                }
            }
        }
        .task { await vm.loadLiveData() }
        .refreshable { await vm.loadLiveData() }
        .overlay {
            RiskInterceptModal(state: vm.riskModal) {
                vm.riskModal.isOpen = false
            } onCancel: {
                vm.riskModal.isOpen = false
            }
        }
    }

    // MARK: - Signal Weights Card

    private var signalWeightsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Signal weights")
                .font(.system(size: 15, weight: .semibold))

            ForEach(MockSignalWeights.all) { signal in
                HStack {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(signalColor(signal.level))
                            .frame(width: 8, height: 8)
                        Text(signal.label)
                            .font(.system(size: 13))
                    }
                    Spacer()
                    Text(signal.weight)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(signalColor(signal.level))
                }
                .padding(.vertical, 5)
                Divider()
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    // MARK: - Audit Log Card

    private var auditLogCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Audit log")
                    .font(.system(size: 15, weight: .semibold))
                Spacer()
                // Filter buttons
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(AlertsViewModel.AlertFilter.allCases, id: \.self) { filter in
                            filterButton(filter)
                        }
                    }
                }
            }

            ForEach(vm.filteredEntries) { entry in
                auditEntryRow(entry)
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    private func filterButton(_ filter: AlertsViewModel.AlertFilter) -> some View {
        Button(action: { vm.activeFilter = filter }) {
            HStack(spacing: 4) {
                if filter == .honeypot {
                    Image(systemName: "ant.fill").font(.system(size: 10))
                }
                Text(filter.rawValue).font(.system(size: 11, weight: .semibold))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .foregroundColor(vm.activeFilter == filter ? .white : .secondary)
            .background(vm.activeFilter == filter ? Color(hex: "#005f52") : Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
    }

    @ViewBuilder
    private func auditEntryRow(_ entry: AuditEntry) -> some View {
        if entry.type == .honeypot {
            honeyPotRow(entry)
        } else {
            normalRow(entry)
        }
        Divider()
    }

    private func honeyPotRow(_ entry: AuditEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "ant.fill")
                        .foregroundColor(Color(hex: "#dc2626"))
                        .font(.system(size: 14))
                    Text("CYBER DECEPTION TRIGGERED")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(Color(hex: "#dc2626"))
                }
                Spacer()
                HStack(spacing: 8) {
                    Text("Score \(entry.score)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: "#dc2626"))
                    Text(entry.time)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
            Text(entry.desc).font(.system(size: 12)).foregroundColor(.secondary)
            if vm.expandedId == entry.id {
                Text(entry.tooltip)
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "#dc2626"))
                    .padding(10)
                    .background(Color(hex: "#fef2f2"))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture { vm.expandedId = vm.expandedId == entry.id ? nil : entry.id }
        .background(Color(hex: "#fef2f2").opacity(0.3))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private func normalRow(_ entry: AuditEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(entry.desc)
                    .font(.system(size: 13))
                    .lineLimit(vm.expandedId == entry.id ? nil : 1)
                Spacer()
                HStack(spacing: 8) {
                    Text("Score \(entry.score)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondary)
                    decisionPill(entry.decision, status: entry.status)
                }
            }
            if vm.expandedId == entry.id {
                Text(entry.tooltip)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(8)
                    .background(Color(.systemGray6))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            Text(entry.time)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .onTapGesture { vm.expandedId = vm.expandedId == entry.id ? nil : entry.id }
    }

    private func decisionPill(_ decision: String, status: AuditStatus) -> some View {
        let (fg, bg): (Color, Color) = {
            switch status {
            case .block: return (Color(hex: "#dc2626"), Color(hex: "#fee2e2"))
            case .warn: return (Color(hex: "#d97706"), Color(hex: "#fef3c7"))
            case .allow: return (Color(hex: "#059669"), Color(hex: "#d1fae5"))
            case .honeypot: return (Color(hex: "#dc2626"), Color(hex: "#fee2e2"))
            }
        }()
        return Text(decision)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(fg)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    // MARK: - Demo Triggers

    private var demoTriggersCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Demo triggers")
                .font(.system(size: 15, weight: .semibold))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                triggerButton("Block Gate · Score 90", fg: Color(hex: "#dc2626"), bg: Color(hex: "#fee2e2")) {
                    Task { await vm.triggerFraud(.block) }
                }
                triggerButton("Warn Gate · Score 40", fg: Color(hex: "#d97706"), bg: Color(hex: "#fef3c7")) {
                    Task { await vm.triggerFraud(.warn) }
                }
                triggerButton("Allow Gate · Score 8", fg: Color(hex: "#059669"), bg: Color(hex: "#d1fae5")) {
                    Task { await vm.triggerFraud(.allow) }
                }
                triggerButton("Honeypot Probe", fg: Color(hex: "#7c3aed"), bg: Color(hex: "#ede9fe")) {
                    Task { await vm.triggerFraud(.honeypot) }
                }
            }

            Text("Toggle live simulation to auto-trigger scenarios every 6 seconds. Hit the honeypot probe to simulate a cyber deception event.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .padding(12)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    private func triggerButton(_ label: String, fg: Color, bg: Color, action: @escaping () -> Void) -> some View {
        Button(action: { Haptic.medium(); action() }) {
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(fg)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(bg)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }

    private func signalColor(_ level: FraudLevel) -> Color {
        switch level {
        case .block: return Color(hex: "#dc2626")
        case .warn: return Color(hex: "#d97706")
        case .allow: return Color(hex: "#059669")
        }
    }
}

// MARK: - Pulsing dot indicator for live simulation

struct PulsingDot: View {
    @State private var scale: CGFloat = 1.0
    @State private var opacity: Double = 1.0

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(hex: "#dc2626").opacity(0.3))
                .frame(width: 12, height: 12)
                .scaleEffect(scale)
                .opacity(opacity)
            Circle()
                .fill(Color(hex: "#dc2626"))
                .frame(width: 7, height: 7)
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                scale = 1.8
                opacity = 0
            }
        }
    }
}
