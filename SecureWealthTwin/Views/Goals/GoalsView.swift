import SwiftUI
import Charts

// MARK: - Goals View (mirrors Goals.js)

struct GoalsView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm = GoalsViewModel()

    var body: some View {
        ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Architectural Intent header
                    sectionHeader(
                        title: "Architectural Intent",
                        subtitle: "Visualize your capital allocation goals. Each pillar represents a cornerstone of your long-term liquidity strategy."
                    )

                    // Pillars grid
                    if vm.pillars.isEmpty {
                        VStack(spacing: 16) {
                            Image(systemName: "target")
                                .font(.system(size: 52)).foregroundColor(Color(hex: "#14b8a6"))
                            Text("Set Your First Goal")
                                .font(.system(size: 20, weight: .bold))
                            Text("Add goals like 'Buy a House', 'Emergency Fund', or 'Retirement' and track your progress with compound interest projections.")
                                .font(.system(size: 14)).foregroundColor(.secondary)
                                .multilineTextAlignment(.center).padding(.horizontal, 24)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, 40)
                        .padding(.horizontal, 16)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                            ForEach(vm.pillars) { pillar in
                                PillarCard(pillar: pillar)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    // Capital Simulator
                    capitalSimulatorSection

                    // Savings Simulator
                    savingsSimulatorSection

                    Spacer(minLength: 20)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Goals")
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
    }

    // MARK: - Capital Simulator

    private var capitalSimulatorSection: some View {
        VStack(spacing: 0) {
            sectionHeader(title: "Capital Simulator",
                          subtitle: "Stress-test your financial horizon by adjusting primary capital variables.")
                .padding(.horizontal, 16)

            VStack(spacing: 20) {
                // Controls
                VStack(spacing: 16) {
                    simulatorSlider(
                        label: "Monthly Contribution",
                        value: $vm.monthlyContribution,
                        displayValue: vm.monthlyContribution.inrFull,
                        range: 500...15000, step: 100
                    )

                    simulatorSlider(
                        label: "Expected Yield (%)",
                        value: $vm.expectedYield,
                        displayValue: "\(String(format: "%.1f", vm.expectedYield))%",
                        range: 1...20, step: 0.1
                    )

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Risk Appetite")
                                .font(.system(size: 13))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text(vm.riskOptions[vm.riskIdx])
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(riskColor)
                        }
                        Slider(value: Binding(
                            get: { Double(vm.riskIdx) },
                            set: { vm.riskIdx = Int($0.rounded()) }
                        ), in: 0...2, step: 1)
                        .tint(riskColor)
                    }
                }
                .padding(16)
                .background(Color(.systemBackground))
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))

                // Wealth Projection Chart
                wealthProjectionPanel

                Button(action: {
                    Haptic.medium()
                    Task { await vm.recalculate() }
                }) {
                    HStack(spacing: 8) {
                        if vm.isRecalculating {
                            ProgressView().progressViewStyle(.circular).tint(.white)
                        } else {
                            Image(systemName: "sparkles")
                        }
                        Text(vm.isRecalculating ? "Recalculating…" : "Recalculate Projections")
                            .font(.system(size: 15, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(vm.isRecalculating ? Color.gray : Color(hex: "#005f52"))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                .disabled(vm.isRecalculating)
            }
            .padding(.horizontal, 16)
        }
    }

    private var riskColor: Color {
        switch vm.riskIdx {
        case 0: return Color(hex: "#22c55e")
        case 2: return Color(hex: "#ef4444")
        default: return Color(hex: "#f59e0b")
        }
    }

    // MARK: - Wealth Projection Panel

    private var wealthProjectionPanel: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Wealth Projection")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Estimated Net Worth by 2045")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
                Spacer()
                HStack(spacing: 12) {
                    legendDot(color: Color(hex: "#005f52"), label: "Optimistic")
                    legendDot(color: Color(hex: "#e5e7eb"), label: "Standard")
                }
            }
            .padding(16)

            // Bar Chart
            HStack(alignment: .bottom, spacing: 12) {
                ForEach(Array(zip(GoalsViewModel.barYears, vm.optimisticBars)), id: \.0) { year, opt in
                    let stdIdx = GoalsViewModel.barYears.firstIndex(of: year) ?? 0
                    let std = vm.standardBars[stdIdx]
                    let isLast = year == 2045

                    VStack(spacing: 4) {
                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: "#e5e7eb"))
                                .frame(width: 22, height: barHeight(std))
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Color(hex: isLast ? "#005f52" : "#14b8a6"))
                                .frame(width: 22, height: barHeight(opt))
                                .overlay(
                                    isLast ? Image(systemName: "house.fill")
                                        .font(.system(size: 8)).foregroundColor(.white)
                                        .offset(y: -barHeight(opt) / 2 - 2) : nil
                                )
                        }
                        Text("\(year)")
                            .font(.system(size: 9))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(height: 150)
            .padding(.horizontal, 16)

            Divider().padding(.horizontal, 16)

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Peak Liquidity Event")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                    Text(vm.peakLiquidity.inrFormatted)
                        .font(.system(size: 18, weight: .bold))
                }
                Spacer()
                Text("Probability: \(vm.probability)%")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(Color(hex: "#005f52"))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(hex: "#f0fdfa"))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .padding(16)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    private func barHeight(_ pct: Double) -> CGFloat {
        CGFloat(pct / 100 * 130)
    }

    // MARK: - Savings Simulator

    private var savingsSimulatorSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Goal Savings Simulator — Buy a Car")
                    .font(.system(size: 15, weight: .semibold))
                    .padding(.horizontal, 16)
                Text("Target: ₹8,00,000 · Saved so far: ₹1,50,000")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 16)
            }

            VStack(spacing: 14) {
                simulatorSlider(
                    label: "Extra monthly SIP",
                    value: $vm.sipBoost,
                    displayValue: "+₹\(Int(vm.sipBoost).inrFull)/mo",
                    range: 0...15000, step: 500
                )
                .onChange(of: vm.sipBoost) { _ in
                    Task { await vm.crossCheckWithServer() }
                }

                simulatorSlider(
                    label: "Expected annual return",
                    value: $vm.annualReturn,
                    displayValue: "\(String(format: "%.1f", vm.annualReturn))%",
                    range: 6...15, step: 0.5
                )
                .onChange(of: vm.annualReturn) { _ in
                    Task { await vm.crossCheckWithServer() }
                }
            }
            .padding(.horizontal, 16)

            if vm.sipBoost > 0 {
                HStack(spacing: 4) {
                    Text("Save ₹\(Int(vm.sipBoost)) more/month →")
                        .font(.system(size: 13))
                    Text(vm.monthsSaved > 0 ? "reach goal \(vm.monthsSaved) months earlier" : "on same timeline")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color(hex: "#005f52"))
                }
                .padding(.horizontal, 16)
            }

            // Projection Chart
            savingsProjectionChart
                .frame(height: 200)
                .padding(.horizontal, 16)

            // Cross-check status
            serverStatusText
                .padding(.horizontal, 16)
        }
        .padding(.vertical, 16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
        .padding(.horizontal, 16)
    }

    private var savingsProjectionChart: some View {
        Chart {
            let base = vm.baseProjection
            let boost = vm.boostedProjection

            ForEach(base, id: \.month) { pt in
                LineMark(x: .value("Month", pt.month), y: .value("Balance", pt.balance))
                    .foregroundStyle(Color(hex: "#ccf2ed"))
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 2))
            }

            if vm.sipBoost > 0 {
                ForEach(boost, id: \.month) { pt in
                    LineMark(x: .value("Month", pt.month), y: .value("Balance", pt.balance))
                        .foregroundStyle(Color(hex: "#005f52"))
                        .interpolationMethod(.monotone)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                }
            }

            RuleMark(y: .value("Goal", GoalsViewModel.goalAmount))
                .foregroundStyle(Color(hex: "#005f52").opacity(0.6))
                .lineStyle(StrokeStyle(dash: [4]))
                .annotation(position: .trailing) {
                    Text("Goal").font(.system(size: 9)).foregroundColor(Color(hex: "#005f52"))
                }
        }
        .chartXAxisLabel("Months", position: .bottom)
        .chartYAxis {
            AxisMarks { val in
                AxisValueLabel {
                    if let v = val.as(Double.self) {
                        Text("₹\(String(format: "%.1f", v/100000))L").font(.system(size: 9))
                    }
                }
            }
        }
    }

    private var serverStatusText: some View {
        Group {
            switch vm.serverStatus {
            case .loading:
                Text("Cross-checking with wealth-engine model…").font(.system(size: 11)).foregroundColor(.secondary)
            case .ok:
                Text("Wealth-engine agrees: ~\(vm.serverMonths ?? 0) months at this contribution rate.")
                    .font(.system(size: 11)).foregroundColor(.secondary)
            case .unavailable:
                Text("Wealth-engine cross-check unavailable — showing client-side estimate only.")
                    .font(.system(size: 11)).foregroundColor(.secondary)
            case .idle:
                EmptyView()
            }
        }
    }

    private func simulatorSlider(label: String, value: Binding<Double>, displayValue: String, range: ClosedRange<Double>, step: Double) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(label)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                Spacer()
                Text(displayValue)
                    .font(.system(size: 13, weight: .semibold))
            }
            Slider(value: value, in: range, step: step)
                .tint(Color(hex: "#005f52"))
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2)
                .fill(color)
                .frame(width: 14, height: 4)
            Text(label)
                .font(.system(size: 11))
                .foregroundColor(.secondary)
        }
    }

    private func sectionHeader(title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 20, weight: .bold))
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }
}

// MARK: - Pillar Card (mirrors PillarCard component)

struct PillarCard: View {
    let pillar: GoalPillar
    @State private var progressWidth: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Spacer()
                Text(pillar.badge)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(Color(hex: "#005f52"))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color(hex: "#f0fdfa"))
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }

            Text(pillar.name)
                .font(.system(size: 14, weight: .bold))
            Text(pillar.description)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .lineLimit(2)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("Progress").font(.system(size: 11)).foregroundColor(.secondary)
                    Spacer()
                    Text("\(pillar.progress)%").font(.system(size: 11, weight: .bold))
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 99)
                            .fill(Color(.systemGray5))
                            .frame(height: 5)
                        RoundedRectangle(cornerRadius: 99)
                            .fill(Color(hex: "#005f52"))
                            .frame(width: progressWidth, height: 5)
                            .onAppear {
                                withAnimation(.easeOut(duration: 0.8)) {
                                    progressWidth = geo.size.width * CGFloat(pillar.progress) / 100
                                }
                            }
                    }
                }
                .frame(height: 5)

                HStack {
                    Text(pillar.minLabel).font(.system(size: 10)).foregroundColor(.secondary)
                    Spacer()
                    Text(pillar.maxLabel).font(.system(size: 10)).foregroundColor(.secondary)
                }
            }

            // Nudge
            HStack(alignment: .top, spacing: 8) {
                Circle()
                    .fill(nudgeColor)
                    .frame(width: 7, height: 7)
                    .padding(.top, 3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(pillar.nudge.label).font(.system(size: 11, weight: .bold)).foregroundColor(nudgeColor)
                    Text(pillar.nudge.text).font(.system(size: 11)).foregroundColor(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(10)
            .background(nudgeBg)
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding(14)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    private var nudgeColor: Color {
        switch pillar.nudge.type {
        case "success": return Color(hex: "#059669")
        case "warn": return Color(hex: "#d97706")
        default: return Color(hex: "#3b82f6")
        }
    }

    private var nudgeBg: Color {
        switch pillar.nudge.type {
        case "success": return Color(hex: "#d1fae5")
        case "warn": return Color(hex: "#fef3c7")
        default: return Color(hex: "#dbeafe")
        }
    }
}
