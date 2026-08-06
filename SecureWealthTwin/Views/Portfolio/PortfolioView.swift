import SwiftUI

// MARK: - Portfolio View (mirrors Portfolio.js)

struct PortfolioView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm = PortfolioViewModel()

    private func s(_ key: String) -> String {
        // Portfolio has its own DICT — inline translations
        let dict: [String: [String: String]] = [
            "en": ["title": "Portfolio Strategy", "desc": "Your twin portfolio is optimized for institutional growth with a calculated risk profile.",
                   "export": "Export Ledger", "rebalance": "Execute Rebalance", "core_holdings": "Core Holdings",
                   "filter_placeholder": "Filter funds...", "review_adj": "Review Adjustment",
                   "curr_alloc": "CURRENT ALLOCATION", "target_alloc": "TARGET",
                   "inst_title": "Institutional Oversight for Individual Wealth",
                   "inst_desc": "We leverage the same AI-driven liquidity analysis tools used by tier-one investment banks to protect your capital."],
            "hi": ["title": "पोर्टफोलियो रणनीति", "desc": "आपका ट्विन पोर्टफोलियो एक परिकलित जोखिम प्रोफाइल के साथ संस्थागत विकास के लिए अनुकूलित है।",
                   "export": "बहीखाता निर्यात करें", "rebalance": "संतुलन निष्पादित करें",
                   "core_holdings": "मुख्य होल्डिंग्स", "filter_placeholder": "फंड छानें...",
                   "review_adj": "समीक्षा समायोजन", "curr_alloc": "वर्तमान आवंटन", "target_alloc": "लक्ष्य",
                   "inst_title": "व्यक्तिगत धन के लिए संस्थागत निरीक्षण",
                   "inst_desc": "हम आपकी पूंजी की सुरक्षा के लिए टियर-वन निवेश बैंकों द्वारा उपयोग किए जाने वाले समान एआई-संचालित तरलता विश्लेषण टूल का लाभ उठाते हैं।"],
        ]
        return dict[appState.language]?[key] ?? dict["en"]?[key] ?? key
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Header actions row
                    headerActionsSection

                    // Top Grid: Assets + Rebalancing
                    VStack(spacing: 14) {
                        assetMainCard
                        rebalanceCard
                    }

                    // Core Holdings Table
                    coreHoldingsCard

                    // Footer Banner
                    institutionalBanner

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 16)
            }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(s("title"))
        .navigationBarTitleDisplayMode(.large)
        .task { await vm.load(userId: appState.currentUserAPIId) }
        .refreshable { await vm.load(userId: appState.currentUserAPIId) }
        .overlay {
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

    // MARK: - Header Actions

    private var headerActionsSection: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(s("title")).font(.system(size: 20, weight: .bold))
                Text(s("desc")).font(.system(size: 12)).foregroundColor(.secondary).lineLimit(2)
            }
            Spacer()
            VStack(spacing: 8) {
                Button(action: {
                    Task {
                        await vm.executeSecurityGate(
                            action: { vm.notification = ("Ledger exported!", true) },
                            metadata: ["actionType": "EXPORT", "amount": 0]
                        )
                    }
                }) {
                    Text(s("export"))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Color(hex: "#005f52"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(hex: "#f0fdfa"))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: "#14b8a6"), lineWidth: 1))
                }

                Button(action: {
                    Task {
                        await vm.executeSecurityGate(
                            action: { vm.notification = ("Rebalance executed!", true) },
                            metadata: ["actionType": "REBALANCE", "amount": 248290]
                        )
                    }
                }) {
                    HStack(spacing: 4) {
                        Text("⇄")
                        Text(s("rebalance")).font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(hex: "#005f52"))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Asset Main Card

    private var assetMainCard: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL ASSETS UNDER MANAGEMENT")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.secondary)
                        .tracking(1)
                    Text(vm.totalAssets)
                        .font(.system(size: 26, weight: .bold))
                }
                Spacer()
                Text("+12.4%")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(Color(hex: "#059669"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(hex: "#d1fae5"))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }
            .padding(16)

            // Mini bar chart
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(Array(zip(vm.chartData.indices, vm.chartData)), id: \.0) { _, bar in
                    let h = Double(bar.height.replacingOccurrences(of: "%", with: "")) ?? 50
                    VStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color(hex: "#14b8a6").opacity(0.7))
                            .frame(width: 28, height: CGFloat(h / 100 * 80))
                        Text(bar.month)
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(height: 100)
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    // MARK: - Rebalance Card

    private var rebalanceCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundColor(Color(hex: "#d97706"))
                    .font(.system(size: 14))
                Text("REBALANCING SUGGESTION")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(Color(hex: "#d97706"))
                    .tracking(1)
            }

            Text("Your exposure to **Emerging Markets Tech** has drifted 8.4% above target threshold.")
                .font(.system(size: 13))

            VStack(spacing: 8) {
                HStack {
                    Text(s("curr_alloc")).font(.system(size: 11, weight: .semibold)).foregroundColor(.secondary)
                    Spacer()
                    Text(s("target_alloc")).font(.system(size: 11, weight: .semibold)).foregroundColor(.secondary)
                }
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 99).fill(Color(.systemGray5)).frame(height: 8)
                    RoundedRectangle(cornerRadius: 99).fill(Color(hex: "#f59e0b")).frame(width: UIScreen.main.bounds.width * 0.55, height: 8)
                    // Target marker
                    Rectangle().fill(Color(hex: "#005f52")).frame(width: 2, height: 16)
                        .offset(x: UIScreen.main.bounds.width * 0.38)
                }
                HStack {
                    Text("38.4%").font(.system(size: 13, weight: .bold))
                    Spacer()
                    Text("30.0%").font(.system(size: 13, weight: .bold))
                }
            }

            Button(action: {
                Task {
                    await vm.executeSecurityGate(
                        action: { vm.notification = ("Rebalancing adjustment applied!", true) },
                        metadata: ["actionType": "REBALANCE", "amount": 84000]
                    )
                }
            }) {
                Text(s("review_adj"))
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color(hex: "#f59e0b"))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    // MARK: - Core Holdings

    private var coreHoldingsCard: some View {
        VStack(spacing: 0) {
            HStack {
                Text(s("core_holdings")).font(.system(size: 15, weight: .semibold))
                Spacer()
                HStack {
                    Image(systemName: "magnifyingglass").foregroundColor(.secondary).font(.system(size: 14))
                    TextField(s("filter_placeholder"), text: $vm.filterText)
                        .font(.system(size: 13))
                        .frame(width: 130)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color(.systemGray6))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .padding(16)

            Divider()

            // Table Header
            HStack {
                Text("FUND").font(.system(size: 10, weight: .semibold)).foregroundColor(.secondary).frame(maxWidth: .infinity, alignment: .leading)
                Text("TYPE").font(.system(size: 10, weight: .semibold)).foregroundColor(.secondary).frame(width: 90, alignment: .leading)
                Text("VALUE").font(.system(size: 10, weight: .semibold)).foregroundColor(.secondary).frame(width: 70, alignment: .trailing)
                Text("RETURN").font(.system(size: 10, weight: .semibold)).foregroundColor(.secondary).frame(width: 55, alignment: .trailing)
                Text("STATUS").font(.system(size: 10, weight: .semibold)).foregroundColor(.secondary).frame(width: 75, alignment: .trailing)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color(.systemGray6))

            if vm.filteredHoldings.isEmpty {
              VStack(spacing: 16) {
                  Image(systemName: "chart.pie")
                      .font(.system(size: 48))
                      .foregroundColor(Color(.systemGray4))
                  Text("No investments yet")
                      .font(.system(size: 17, weight: .semibold))
                      .foregroundColor(.secondary)
                  Text("Add your mutual funds, stocks, FDs, and gold to see your portfolio analysis here.")
                      .font(.system(size: 14))
                      .foregroundColor(.secondary)
                      .multilineTextAlignment(.center)
                      .padding(.horizontal, 24)
              }
              .frame(maxWidth: .infinity)
              .padding(.vertical, 40)
          }
          ForEach(vm.filteredHoldings) { holding in
                HStack {
                    HStack(spacing: 10) {
                        // Fund icon
                        ZStack {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(fundColor(holding.id))
                                .frame(width: 32, height: 32)
                            Text(holding.id.prefix(2).uppercased())
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(holding.name).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                            Text(holding.code ?? "").font(.system(size: 10)).foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Text(holding.type)
                        .font(.system(size: 11))
                        .foregroundColor(.secondary)
                        .frame(width: 90, alignment: .leading)
                        .lineLimit(1)

                    Text(holding.value)
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: 70, alignment: .trailing)

                    Text(holding.return)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(holding.return.hasPrefix("-") ? Color(hex: "#dc2626") : Color(hex: "#059669"))
                        .frame(width: 55, alignment: .trailing)

                    statusBadge(holding.status, cls: holding.statusClass ?? "gray")
                        .frame(width: 75, alignment: .trailing)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                Divider().padding(.horizontal, 16)
            }
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    private func fundColor(_ id: String) -> Color {
        let colors: [String: Color] = [
            "HD": Color(hex: "#3b82f6"),
            "SB": Color(hex: "#f59e0b"),
            "IC": Color(hex: "#6b7280"),
            "AX": Color(hex: "#8b5cf6"),
        ]
        return colors[String(id.prefix(2))] ?? Color(hex: "#14b8a6")
    }

    private func statusBadge(_ status: String, cls: String) -> some View {
        let (fg, bg): (Color, Color) = {
            switch cls {
            case "blue": return (Color(hex: "#1d4ed8"), Color(hex: "#dbeafe"))
            case "orange": return (Color(hex: "#d97706"), Color(hex: "#fef3c7"))
            case "green": return (Color(hex: "#059669"), Color(hex: "#d1fae5"))
            default: return (Color(hex: "#6b7280"), Color(hex: "#f3f4f6"))
            }
        }()
        return Text(status)
            .font(.system(size: 9, weight: .bold))
            .foregroundColor(fg)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(bg)
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    // MARK: - Institutional Banner

    private var institutionalBanner: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(s("inst_title"))
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            Text(s("inst_desc"))
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.8))
            Button("Read Intelligence Report →") {}
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Color(hex: "#14b8a6"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(
            LinearGradient(colors: [Color(hex: "#0a1628"), Color(hex: "#0f2744")],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
    }
}
