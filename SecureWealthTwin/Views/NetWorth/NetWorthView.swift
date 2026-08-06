import SwiftUI
import Charts

// MARK: - Net Worth View (mirrors Networth.js)

struct NetWorthView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm = NetWorthViewModel()

    private func s(_ key: String) -> String { t(appState.language, key) }

    var body: some View {
        ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Hero
                    heroSection
                    // Trajectory Chart
                    trajectorySection
                    // Assets & Liabilities
                    dataGrid
                    // Bottom Stats
                    statsRow

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 16)
            }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Net Worth")
        .navigationBarTitleDisplayMode(.large)
        .task { await vm.load(userId: appState.currentUserAPIId) }
        .refreshable { await vm.load(userId: appState.currentUserAPIId) }
        .overlay {
            if vm.showAddAssetModal { addAssetModal }
            RiskInterceptModal(state: vm.riskModal, language: appState.language) {
                vm.pendingAction?()
                vm.riskModal.isOpen = false
                vm.pendingAction = nil
            } onCancel: {
                vm.riskModal.isOpen = false
                vm.pendingAction = nil
            }
        }
        .overlay(alignment: .top) {
            if let (msg, isSuccess) = vm.notification {
                ToastView(message: msg, type: isSuccess ? .success : .error) { vm.notification = nil }
                    .padding(.top, 10)
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(s("exec_summary"))
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(Color(hex: "#14b8a6"))
                .tracking(2)

            HStack(alignment: .center, spacing: 16) {
                ZStack {
                    Circle().fill(Color(hex: "#14b8a6").opacity(0.1)).frame(width: 52, height: 52)
                    Text("₹").font(.system(size: 24, weight: .bold)).foregroundColor(Color(hex: "#14b8a6"))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(s("aggregate"))
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    AnimatingNumber(value: vm.netWorth) { v in v.inrFull }
                        .font(.system(size: 28, weight: .bold))
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("+\(vm.netWorthTrend)")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(Color(hex: "#16a34a"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(hex: "#d1fae5"))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    Text(s("vs_last"))
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(20)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    // MARK: - Trajectory Chart

    private var trajectorySection: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(s("trajectory")).font(.system(size: 14, weight: .semibold))
                    Text(s("traj_desc")).font(.system(size: 12)).foregroundColor(.secondary)
                }
                Spacer()
                HStack(spacing: 0) {
                    ForEach(["1Y", "5Y", "ALL"], id: \.self) { p in
                        Button(p) { vm.trajectoryPeriod = p }
                            .font(.system(size: 12, weight: vm.trajectoryPeriod == p ? .bold : .regular))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(vm.trajectoryPeriod == p ? Color(hex: "#005f52") : Color.clear)
                            .foregroundColor(vm.trajectoryPeriod == p ? .white : .secondary)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                }
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .padding(16)

            // Bar chart
            HStack(alignment: .bottom, spacing: 4) {
                ForEach(vm.trajectoryBars) { bar in
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(bar.isActive ? Color(hex: "#005f52") : Color(hex: "#14b8a6").opacity(0.4))
                            .frame(width: 22, height: max(2, CGFloat(bar.height / 100 * 120)))
                            .animation(.easeOut(duration: 0.6), value: vm.trajectoryPeriod)
                        Text(bar.label)
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .frame(height: 140)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    // MARK: - Data Grid

    private var dataGrid: some View {
        VStack(spacing: 14) {
            // Assets card
            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6).fill(Color(hex: "#d1fae5")).frame(width: 30, height: 30)
                            Image(systemName: "chart.pie.fill").foregroundColor(Color(hex: "#059669")).font(.system(size: 13))
                        }
                        Text(s("liquid_fixed")).font(.system(size: 14, weight: .semibold))
                    }
                    Spacer()
                    Text("\(s("total_lbl")): \(vm.totalAssets.inrFull)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: "#059669"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(hex: "#f0fdfa"))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .padding(16)
                Divider()
              if vm.assets.isEmpty {
                  VStack(spacing: 10) {
                      Image(systemName: "building.columns")
                          .font(.system(size: 36)).foregroundColor(Color(.systemGray4))
                      Text("No assets added yet")
                          .font(.system(size: 15, weight: .semibold)).foregroundColor(.secondary)
                      Text("Tap '+' below to add your bank accounts, investments, and property.")
                          .font(.system(size: 13)).foregroundColor(.secondary)
                          .multilineTextAlignment(.center).padding(.horizontal, 20)
                  }
                  .frame(maxWidth: .infinity).padding(.vertical, 28)
              }
              ForEach(vm.assets) { a in
                  assetRow(label: a.label, sub: a.sub, val: a.val.inrFull, trend: a.trend, isNeg: false, isWarn: false)
                  Divider().padding(.leading, 16)
              }

                // Linked accounts
                linkedAccountsSection

                Button {
                    vm.showAddAssetModal = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus.circle.fill")
                        Text(s("add_asset"))
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(Color(hex: "#005f52"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
            .cardShadow()

            // Liabilities card
            VStack(spacing: 0) {
                HStack {
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 6).fill(Color(hex: "#fee2e2")).frame(width: 30, height: 30)
                            Image(systemName: "creditcard.fill").foregroundColor(Color(hex: "#dc2626")).font(.system(size: 13))
                        }
                        Text(s("liabilities_debt")).font(.system(size: 14, weight: .semibold))
                    }
                    Spacer()
                    Text("\(s("total_lbl")): \(vm.totalLiabilities.inrFull)")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color(hex: "#dc2626"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color(hex: "#fef2f2"))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .padding(16)
                Divider()
                ForEach(vm.liabilities) { l in
                    assetRow(label: l.label, sub: l.sub, val: l.val.inrFull, trend: l.trend, isNeg: l.isNeg, isWarn: l.isWarn)
                    Divider().padding(.leading, 16)
                }

                // Debt reduction strategy
                VStack(alignment: .leading, spacing: 8) {
                    Text(s("debt_reduction")).font(.system(size: 13, weight: .semibold))
                    Text(s("debt_desc")).font(.system(size: 12)).foregroundColor(.secondary)
                    Button {
                        Task { await vm.applyDebtStrategy() }
                    } label: {
                        HStack {
                            Text(s("apply_strategy")).font(.system(size: 13, weight: .semibold))
                            Image(systemName: "chevron.right").font(.system(size: 11))
                        }
                        .foregroundColor(Color(hex: "#005f52"))
                    }
                }
                .padding(16)
                .background(Color(.systemGroupedBackground))
                .padding(12)
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
            .cardShadow()
        }
    }

    @ViewBuilder
    private var linkedAccountsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Linked Accounts (Account Aggregator)")
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                if vm.linkedAccountsTotal > 0 {
                    Text(vm.linkedAccountsTotal.inrFull)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color(hex: "#059669"))
                }
            }

            switch vm.aggregatorStatus {
            case .loading:
                Text("Fetching accounts from linked banks…").font(.system(size: 12)).foregroundColor(.secondary)
            case .unavailable:
                Text("Account Aggregator is currently unreachable.").font(.system(size: 12)).foregroundColor(.secondary)
            case .ok:
                if vm.linkedAccounts.isEmpty {
                    Text("No external bank accounts linked yet.").font(.system(size: 12)).foregroundColor(.secondary)
                } else {
                    ForEach(vm.linkedAccounts) { acc in
                        assetRow(label: acc.bank, sub: "\(acc.type) · \(acc.account)",
                                 val: (acc.balance ?? 0).inrFull, trend: "", isNeg: false, isWarn: false)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(icon: "scalemass.fill", label: s("ratio_lbl"), val: vm.ratio, sub: s("ratio_sub"), type: "tax")
            statCard(icon: "clock.fill", label: s("freedom_lbl"), val: "14.2 Yrs", sub: s("freedom_sub"), type: "tip")
            statCard(icon: "bolt.fill", label: s("velocity_lbl"), val: "+1.8%/Mo", sub: s("velocity_sub"), type: "strategy")
        }
    }

    private func statCard(icon: String, label: String, val: String, sub: String, type: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 8).fill(statBg(type)).frame(width: 32, height: 32)
                Image(systemName: icon).foregroundColor(statFg(type)).font(.system(size: 14))
            }
            Text(label).font(.system(size: 10, weight: .semibold)).foregroundColor(.secondary)
            Text(val).font(.system(size: 15, weight: .bold))
            Text(sub).font(.system(size: 11)).foregroundColor(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    private func statBg(_ type: String) -> Color {
        switch type {
        case "tip": return Color(hex: "#fef3c7")
        case "strategy": return Color(hex: "#ede9fe")
        default: return Color(hex: "#dbeafe")
        }
    }
    private func statFg(_ type: String) -> Color {
        switch type {
        case "tip": return Color(hex: "#d97706")
        case "strategy": return Color(hex: "#7c3aed")
        default: return Color(hex: "#1d4ed8")
        }
    }

    // MARK: - Asset Row

    private func assetRow(label: String, sub: String, val: String, trend: String, isNeg: Bool, isWarn: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(label).font(.system(size: 14, weight: .semibold))
                Text(sub).font(.system(size: 12)).foregroundColor(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 3) {
                Text(val).font(.system(size: 14, weight: .semibold))
                if !trend.isEmpty {
                    Text(trend)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(isNeg ? Color(hex: "#ef4444") : isWarn ? Color(hex: "#f59e0b") : Color(hex: "#10b981"))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - Add Asset Modal

    private var addAssetModal: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { vm.showAddAssetModal = false }

            VStack(spacing: 0) {
                Text(s("modal_title"))
                    .font(.system(size: 18, weight: .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(20)

                Divider()

                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s("modal_name"))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                        TextField("e.g. Mutual Funds", text: $vm.modalAssetName)
                            .textFieldStyle(.roundedBorder)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text(s("modal_val"))
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.secondary)
                        TextField("e.g. 500000", text: $vm.modalAssetValue)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.decimalPad)
                    }
                }
                .padding(20)

                Divider()

                HStack(spacing: 12) {
                    Button(s("cancel")) { vm.showAddAssetModal = false }
                        .foregroundColor(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.systemGray6))
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                    Button(s("add_btn")) { Task { await vm.addAsset() } }
                        .foregroundColor(.white)
                        .font(.system(size: 15, weight: .semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(hex: "#005f52"))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .padding(20)
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .padding(.horizontal, 24)
            .shadow(color: .black.opacity(0.2), radius: 30)
        }
    }
}
