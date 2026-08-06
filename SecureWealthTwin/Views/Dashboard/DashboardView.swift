import SwiftUI
import Charts

// MARK: - Dashboard View

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var vm = DashboardViewModel()
    @State private var showSettings = false
    @State private var showLanguagePicker = false

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                Color(.systemGroupedBackground).ignoresSafeArea()

                if vm.isLoading {
                    DashboardSkeletonView()
                } else {
                    ScrollView(showsIndicators: false) {
                        pullToRefreshHeader
                        VStack(spacing: 16) {
                            disclaimerBar
                            if vm.emergencyHeirMode { emergencyHeirBanner }
                            if let sleep = vm.sleepPending { sleepOnItBanner(sleep) }
                            MarketTickerStrip()
                            heroSection
                            nudgeStrip
                            chartsSection
                            MarketNewsSection(news: vm.news, language: appState.language)
                            insightsSection
                            goalsSection
                            Spacer(minLength: 20)
                        }
                        .padding(.horizontal, 16)
                    }
                    .refreshable { await refreshAll() }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showSettings) { settingsSheet }
        }
        .overlay {
            RiskInterceptModal(state: vm.riskModal, language: appState.language) {
                vm.pendingAction?(); vm.riskModal.isOpen = false; vm.pendingAction = nil
            } onCancel: {
                vm.riskModal.isOpen = false; vm.pendingAction = nil
            }
        }
        .overlay(alignment: .top) {
            if let msg = vm.toast {
                let isError = msg.lowercased().contains("failed") || msg.lowercased().contains("error") || msg.lowercased().contains("denied")
                ToastView(message: msg, type: isError ? .error : .success) { vm.toast = nil }
                    .padding(.top, 10).zIndex(999)
            }
        }
        .task { reload() }
        .onChange(of: appState.personaKey) { _ in reload() }
    }

    private func reload() {
        vm.load(personaKey: appState.personaKey, userId: appState.currentUserAPIId)
    }

    private func refreshAll() async {
        vm.load(personaKey: appState.personaKey, userId: appState.currentUserAPIId)
        try? await Task.sleep(for: .seconds(1))
    }

    // MARK: - Pull-to-refresh header placeholder
    private var pullToRefreshHeader: some View { Color.clear.frame(height: 0) }

    // MARK: - Disclaimer (subtle, non-intrusive)
    private var disclaimerBar: some View {
        HStack(spacing: 6) {
            Image(systemName: "info.circle")
                .font(.system(size: 10))
                .foregroundColor(Color(.systemGray3))
            Text(appState.disclaimerText)
                .font(.system(size: 10))
                .foregroundColor(Color(.systemGray3))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .padding(.horizontal, 12)
    }

    // MARK: - Emergency Heir Banner
    private var emergencyHeirBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "shield.exclamationmark.fill").font(.system(size: 13))
            Text("Nominee emergency view — wealth actions restricted.")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundColor(Color(hex: "#dc2626"))
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(Color(hex: "#fef2f2"))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    private func sleepOnItBanner(_ sleep: [String: Any]) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "moon.zzz.fill").font(.system(size: 13))
            VStack(alignment: .leading, spacing: 1) {
                Text("Sleep On It Active").font(.system(size: 13, weight: .bold))
                Text("You had a pending transaction. Markets up 0.8% since then.")
                    .font(.system(size: 12))
            }
            Spacer()
            HStack(spacing: 6) {
                Button("Proceed") {
                    UserDefaultsManager.shared.sleepOnItPending = nil
                    vm.sleepPending = nil; vm.toast = "Transaction resumed!"
                }
                .buttonStyle(.borderedProminent).tint(Color(hex: "#d97706"))
                .font(.system(size: 12, weight: .bold))
                Button("Cancel") {
                    UserDefaultsManager.shared.sleepOnItPending = nil; vm.sleepPending = nil
                }
                .buttonStyle(.bordered).font(.system(size: 12))
            }
        }
        .padding(12).foregroundColor(Color(hex: "#92400e"))
        .background(Color(hex: "#fffbeb"))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Hero Section
    private var heroSection: some View {
        let lang = appState.language
        return VStack(spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                AsyncImage(url: URL(string: "https://i.pravatar.cc/150?u=\(appState.personaKey)")) { img in
                    img.resizable().scaledToFill()
                } placeholder: {
                    ZStack {
                        Circle().fill(Color(hex: "#005f52").opacity(0.15))
                        Text(String(appState.currentPersona.name.prefix(1)))
                            .font(.system(size: 20, weight: .bold)).foregroundColor(Color(hex: "#005f52"))
                    }
                }
                .frame(width: 52, height: 52).clipShape(Circle())
                .overlay(Circle().stroke(Color(hex: "#14b8a6"), lineWidth: 2))

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(t(lang, "hi_greeting")), \(vm.profileName.components(separatedBy: " ").first ?? vm.profileName)")
                        .font(.system(size: 20, weight: .bold))
                    Text(vm.emergencyHeirMode ? t(lang, "nominee_access") : t(lang, "premium_member"))
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(Color(hex: "#14b8a6")).tracking(1.5)
                }
                Spacer()
                HealthScoreBadge(score: vm.animatedScore)
            }

            HStack(spacing: 0) {
                VStack(spacing: 2) {
                    Text(t(lang, "health_score")).font(.system(size: 11)).foregroundColor(.secondary)
                    Text("\(vm.animatedScore)/100").font(.system(size: 15, weight: .bold)).foregroundColor(scoreColor)
                }.frame(maxWidth: .infinity)
                Divider().frame(height: 30)
                VStack(spacing: 2) {
                    Text(t(lang, "portfolio_lbl")).font(.system(size: 11)).foregroundColor(.secondary)
                    Text(appState.currentPersona.invested.inrFormatted).font(.system(size: 15, weight: .bold))
                }.frame(maxWidth: .infinity)
                Divider().frame(height: 30)
                VStack(spacing: 2) {
                    Text(t(lang, "net_worth_lbl")).font(.system(size: 11)).foregroundColor(.secondary)
                    Text(appState.currentPersona.networth.inrFormatted).font(.system(size: 15, weight: .bold))
                }.frame(maxWidth: .infinity)
            }
            .padding(.vertical, 12)
            .background(Color(.systemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 10))
        }
        .padding(16).background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large)).cardShadow()
    }

    private var scoreColor: Color {
        vm.animatedScore >= 70 ? Color(hex: "#16a34a") :
        vm.animatedScore >= 55 ? Color(hex: "#d97706") : Color(hex: "#dc2626")
    }

    // MARK: - Nudge Strip
    private var nudgeStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(vm.nudges.enumerated()), id: \.offset) { i, nudge in
                    NudgeChip(nudge: nudge, colorIndex: i)
                }
            }
            .padding(.horizontal, 2)
        }
    }

    // MARK: - Charts
    private var chartsSection: some View {
        VStack(spacing: 16) {
            // Savings Velocity
            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(t(appState.language, "savings_velocity"))
                            .font(.system(size: 14, weight: .semibold))
                        Text(t(appState.language, "cumulative_growth"))
                            .font(.system(size: 12)).foregroundColor(.secondary)
                    }
                    Spacer()
                    HStack(spacing: 0) {
                        ForEach(["1M","6M","1Y"], id: \.self) { p in
                            Button(p) { vm.velocityPeriod = p }
                                .font(.system(size: 12, weight: vm.velocityPeriod == p ? .bold : .regular))
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(vm.velocityPeriod == p ? Color(hex: "#005f52") : Color.clear)
                                .foregroundColor(vm.velocityPeriod == p ? .white : .secondary)
                                .clipShape(RoundedRectangle(cornerRadius: 6))
                        }
                    }
                    .background(Color(.systemGray6)).clipShape(RoundedRectangle(cornerRadius: 8))
                }
                .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 12)

                SavingsVelocityChart(data: vm.computedVelocityData)
                    .frame(height: 140).padding(.horizontal, 8).padding(.bottom, 12)
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.large)).cardShadow()

            CapitalOutflowCard(data: vm.outflowData, totalLiabilities: appState.currentPersona.liabilities)
        }
    }

    // MARK: - Insights
    private var insightsSection: some View {
        let lang = appState.language
        return VStack(spacing: 12) {
            InsightCard(
                icon: "bolt.fill", iconBg: Color(hex: "#fef3c7"), iconFg: Color(hex: "#d97706"),
                tag: t(lang, "optimization_tip"), title: t(lang, "emergency_buffer"),
                desc: t(lang, "emergency_desc"), buttonText: t(lang, "execute_opt")
            ) { Task { await vm.executeSecurityGate(action: { vm.toast = "✅ " + t(lang, "execute_opt") }, metadata: ["actionType": "REBALANCE", "amount": 120000]) } }

            InsightCard(
                icon: "arrow.up.right", iconBg: Color(hex: "#ede9fe"), iconFg: Color(hex: "#7c3aed"),
                tag: t(lang, "investment_strat"), title: t(lang, "sector_rotation"),
                desc: t(lang, "sector_desc"), buttonText: t(lang, "review_analysis")
            ) { Task { await vm.executeSecurityGate(action: { vm.toast = "✅ " + t(lang, "review_analysis") }, metadata: ["actionType": "REBALANCE", "amount": 50000]) } }

            InsightCard(
                icon: "book.fill", iconBg: Color(hex: "#dbeafe"), iconFg: Color(hex: "#1d4ed8"),
                tag: t(lang, "tax_intel"), title: t(lang, "tax_harvest"),
                desc: t(lang, "tax_desc"), buttonText: t(lang, "simulate_impact")
            ) { Task { await vm.executeSecurityGate(action: { vm.toast = "✅ " + t(lang, "simulate_impact") }, metadata: ["actionType": "LIQUIDATE", "amount": 42205]) } }
        }
    }

    // MARK: - Goals Section
    private var goalsSection: some View {
        let lang = appState.language
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(t(lang, "your_goals")).font(.system(size: 16, weight: .bold))
                Spacer()
                Text("\(vm.goals.count) \(t(lang, "active"))").font(.system(size: 12)).foregroundColor(.secondary)
            }

            HStack(spacing: 10) {
                TextField(t(lang, "add_goal_ph"), text: $vm.newGoalTitle)
                    .textFieldStyle(.roundedBorder).font(.system(size: 14))
                    .onSubmit { Task { await vm.addGoal() } }
                Button(action: { Task { await vm.addGoal() } }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text(t(lang, "add"))
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(Color(hex: "#005f52"))
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }

            if vm.goals.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "target").foregroundColor(.secondary)
                    Text(t(lang, "no_goals")).font(.system(size: 13)).foregroundColor(.secondary)
                }
                .padding(.vertical, 8)
            } else {
                ForEach(vm.goals) { goal in
                    HStack(spacing: 12) {
                        ZStack {
                            Circle().fill(Color(hex: "#005f52").opacity(0.1)).frame(width: 36, height: 36)
                            Image(systemName: "target").foregroundColor(Color(hex: "#005f52")).font(.system(size: 15))
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(goal.title).font(.system(size: 14, weight: .semibold))
                            if let amount = goal.targetAmount {
                                Text("Target: \(amount.inrFormatted)").font(.system(size: 12)).foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        let pct = goal.progress ?? Int(goal.progressPct ?? 0)
                        if pct > 0 || goal.currentAmount != nil {
                            VStack(spacing: 3) {
                                Text("\(pct)%").font(.system(size: 12, weight: .bold))
                                    .foregroundColor(pct >= 70 ? Color(hex: "#059669") : Color(hex: "#d97706"))
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 99).fill(Color(.systemGray5)).frame(height: 4)
                                        RoundedRectangle(cornerRadius: 99)
                                            .fill(pct >= 70 ? Color(hex: "#059669") : Color(hex: "#14b8a6"))
                                            .frame(width: geo.size.width * CGFloat(max(0, min(100, pct))) / 100, height: 4)
                                    }
                                }.frame(width: 60, height: 4)
                            }
                        }
                    }
                    .padding(.vertical, 8)
                    Divider()
                }
            }
        }
        .padding(16)
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large))
        .cardShadow()
    }

    // MARK: - Toolbar
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .navigationBarLeading) {
            HStack(spacing: 6) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundColor(Color(hex: "#005f52"))
                    .font(.system(size: 16, weight: .semibold))
                Text("SecureWealth")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(Color(hex: "#005f52"))
            }
        }
        ToolbarItemGroup(placement: .navigationBarTrailing) {
            // Language picker — globe + 2-letter code (no emoji, avoids iOS 16 rendering bug)
            Menu {
                ForEach(Languages.all) { lang in
                    Button { appState.setLanguage(lang.id) } label: {
                        if appState.language == lang.id {
                            Label(lang.label, systemImage: "checkmark")
                        } else {
                            Text(lang.label)
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "globe")
                        .font(.system(size: 14))
                    Text(appState.language.uppercased())
                        .font(.system(size: 11, weight: .bold))
                }
                .foregroundColor(Color(hex: "#005f52"))
                .padding(.horizontal, 8).padding(.vertical, 5)
                .background(Color(hex: "#f0fdfa"))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }

            // Dark mode toggle
            Button(action: appState.toggleDark) {
                Image(systemName: appState.darkMode ? "sun.max.fill" : "moon.fill")
                    .font(.system(size: 15))
                    .foregroundColor(Color(hex: "#005f52"))
            }

            // Settings
            Button(action: { showSettings = true }) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 15))
                    .foregroundColor(Color(hex: "#005f52"))
            }

            // Logout
            Button(action: appState.logout) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 15))
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Settings Sheet
    private var settingsSheet: some View {
        let lang = appState.language
        return NavigationStack {
            Form {
                Section(t(lang, "switch_profile")) {
                ForEach([("arjun","Arjun Mehta","Aggressive · ₹87L"),
                         ("priya","Priya Sharma","Balanced · ₹9.8L"),
                         ("ramesh","Ramesh Kumar","Conservative · ₹45.2L")],
                        id: \.0) { key, name, sub in
                    Button {
                        appState.switchPersona(key)   // clears UUID, uses demo data
                        showSettings = false
                    } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(name).font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.primary)
                                    Text(sub).font(.system(size: 12)).foregroundColor(.secondary)
                                }
                                Spacer()
                                if appState.personaKey == key {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(Color(hex: "#005f52"))
                                }
                            }
                        }
                    }
                }

                Section {
                    Toggle(t(lang, "enable_night_lock"), isOn: $vm.nightLock.enabled)
                        .tint(Color(hex: "#005f52"))
                        .onChange(of: vm.nightLock.enabled) { _ in Task { await vm.saveNightLock() } }
                    if vm.nightLock.enabled {
                        HStack {
                            Text(t(lang, "lock_start"))
                            Spacer()
                            TextField("22:00", text: $vm.nightLock.start)
                                .textFieldStyle(.roundedBorder).frame(width: 80).multilineTextAlignment(.center)
                        }
                        HStack {
                            Text(t(lang, "lock_end"))
                            Spacer()
                            TextField("07:00", text: $vm.nightLock.end)
                                .textFieldStyle(.roundedBorder).frame(width: 80).multilineTextAlignment(.center)
                        }
                        Button(t(lang, "save_night_lock")) { Task { await vm.saveNightLock() } }
                            .foregroundColor(Color(hex: "#005f52"))
                    }
                } header: { Text("🌙 \(t(lang, "night_lock"))") }
                 footer: { Text(t(lang, "night_lock_footer")) }

                Section("👁️ \(t(lang, "trusted_contact"))") {
                    TextField(t(lang, "contact_name"), text: $vm.nomineeInput.name)
                    TextField(t(lang, "contact_phone"), text: $vm.nomineeInput.phone).keyboardType(.phonePad)
                    TextField(t(lang, "contact_relation"), text: $vm.nomineeInput.relation)
                    Toggle(t(lang, "nominee_mode"), isOn: $vm.nomineeInput.isEmergencyHeir)
                        .tint(Color(hex: "#dc2626"))
                    Button(t(lang, "save_nominee")) {
                        Task { await vm.saveNominee() }
                        showSettings = false
                        vm.toast = "✅ \(t(lang, "save_nominee"))"
                    }
                    .foregroundColor(Color(hex: "#005f52"))
                }

                Section {
                    Button(role: .destructive, action: appState.logout) {
                        Label(t(lang, "sign_out"), systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
            .navigationTitle(t(lang, "settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(t(lang, "done")) { showSettings = false }
                        .foregroundColor(Color(hex: "#005f52"))
                }
            }
        }
    }
}

// MARK: - Subcomponents (unchanged from before)

struct HealthScoreBadge: View {
    let score: Int
    var body: some View {
        ZStack {
            Circle().stroke(Color(.systemGray5), lineWidth: 8).frame(width: 72, height: 72)
            Circle().trim(from: 0, to: CGFloat(score) / 100)
                .stroke(scoreColor, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .frame(width: 72, height: 72).rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 1.2), value: score)
            VStack(spacing: 1) {
                Text("\(score)").font(.system(size: 20, weight: .bold)).foregroundColor(scoreColor)
                Text("SCORE").font(.system(size: 8, weight: .semibold)).foregroundColor(.secondary).tracking(1)
            }
        }
    }
    private var scoreColor: Color {
        score >= 70 ? Color(hex: "#16a34a") : score >= 55 ? Color(hex: "#d97706") : Color(hex: "#dc2626")
    }
}

struct MarketTickerStrip: View {
    @State private var tick: Int = 0
    private let timer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 18) {
                HStack(spacing: 5) {
                    Circle().fill(Color(hex: "#16a34a")).frame(width: 6, height: 6)
                    Text("Live").font(.system(size: 11, weight: .medium)).foregroundColor(.secondary)
                }
                tickerItem("Gold", value: "₹\(92400 + tick % 3 * 12)/10g", up: true)
                tickerItem("Nifty", value: "\(24180 + tick % 2 * 8)", up: tick % 4 != 3)
                tickerItem("FD", value: "7.2%", up: false)
                tickerItem("USD/INR", value: "₹\(String(format: "%.2f", 83.42 + Double(tick % 3) * 0.04))", up: tick % 3 == 0)
                tickerItem("Inflation", value: "5.8%", up: false)
            }
            .padding(.horizontal, 16)
        }
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .onReceive(timer) { _ in tick += 1 }
    }
    private func tickerItem(_ label: String, value: String, up: Bool) -> some View {
        HStack(spacing: 5) {
            Text(label).font(.system(size: 12)).foregroundColor(.secondary)
            Text(value).font(.system(size: 12, weight: .medium))
                .foregroundColor(up ? Color(hex: "#16a34a") : Color(hex: "#dc2626"))
        }
    }
}

struct SavingsVelocityChart: View {
    let data: [VelocityBar]
    var body: some View {
        Chart {
            ForEach(data) { bar in
                BarMark(x: .value("Month", bar.name), y: .value("Amount", bar.amt))
                    .foregroundStyle(bar.isCurrent ?
                        LinearGradient(colors: [Color(hex: "#005f52"), Color(hex: "#14b8a6")], startPoint: .top, endPoint: .bottom) :
                        LinearGradient(colors: [Color(hex: "#14b8a6"), Color(hex: "#ccf2ed")], startPoint: .top, endPoint: .bottom))
                    .cornerRadius(6)
            }
        }
        .chartXAxis { AxisMarks { _ in AxisValueLabel().font(.system(size: 10)).foregroundStyle(Color.secondary) } }
        .chartYAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { val in
                AxisGridLine(stroke: StrokeStyle(dash: [3]))
                AxisValueLabel { if let v = val.as(Double.self) { Text("\(Int(v/1000))k").font(.system(size: 10)).foregroundStyle(Color.secondary) } }
            }
        }
    }
}

// iOS 16-compatible donut chart drawn with Path arcs
struct DonutChart: View {
    let slices: [OutflowSlice]
    let lineWidth: CGFloat

    var body: some View {
        Canvas { context, size in
            let total = slices.reduce(0) { $0 + $1.value }
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) / 2
            var startAngle = Angle(degrees: -90)
            let gap = Angle(degrees: 2)

            for slice in slices {
                let sweep = Angle(degrees: (slice.value / total) * 360) - gap
                let endAngle = startAngle + sweep
                var path = Path()
                path.addArc(center: center, radius: radius - lineWidth / 2,
                            startAngle: startAngle, endAngle: endAngle, clockwise: false)
                context.stroke(path, with: .color(Color(hex: slice.colorHex)),
                               style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                startAngle = endAngle + gap
            }
        }
    }
}

struct CapitalOutflowCard: View {
    let data: [OutflowSlice]; let totalLiabilities: Double
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Capital Outflow").font(.system(size: 14, weight: .semibold))
                    Text("Allocation priority").font(.system(size: 12)).foregroundColor(.secondary)
                }
                Spacer()
            }
            .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 8)
            HStack(spacing: 16) {
                ZStack {
                    DonutChart(slices: data, lineWidth: 22)
                        .frame(width: 120, height: 120)
                    VStack(spacing: 2) {
                        Text("Total").font(.system(size: 10, weight: .medium)).foregroundColor(.secondary)
                        AnimatingNumber(value: totalLiabilities) { v in v.inrFormatted }
                            .font(.system(size: 13, weight: .bold))
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(data) { slice in
                        HStack(spacing: 8) {
                            Circle().fill(Color(hex: slice.colorHex)).frame(width: 8, height: 8)
                            Text(slice.name).font(.system(size: 12)).foregroundColor(.secondary).lineLimit(1)
                            Spacer()
                            Text("\(Int(slice.value))%").font(.system(size: 12, weight: .semibold))
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.bottom, 16)
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large)).cardShadow()
    }
}

struct MarketNewsSection: View {
    let news: [NewsArticle]; let language: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "newspaper.fill").foregroundColor(Color(hex: "#005f52")).font(.system(size: 14))
                Text(t(language, "market_news")).font(.system(size: 14, weight: .semibold))
            }
            ForEach(news) { article in
                HStack(alignment: .top, spacing: 10) {
                    Text(article.category)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(Color(hex: "#005f52"))
                        .padding(.horizontal, 5).padding(.vertical, 3)
                        .background(Color(hex: "#f0fdfa"))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .frame(width: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(article.headline).font(.system(size: 12)).lineLimit(2)
                        Text(article.time).font(.system(size: 11)).foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(article.tag)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(impactColor(article.impact))
                        .padding(.horizontal, 5).padding(.vertical, 3)
                        .background(impactBg(article.impact))
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                }
                .padding(.vertical, 5)
                Divider()
            }
        }
        .padding(16).background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large)).cardShadow()
    }
    private func impactColor(_ i: String) -> Color { i == "positive" ? Color(hex: "#059669") : i == "negative" ? Color(hex: "#dc2626") : Color(hex: "#d97706") }
    private func impactBg(_ i: String) -> Color { i == "positive" ? Color(hex: "#d1fae5") : i == "negative" ? Color(hex: "#fee2e2") : Color(hex: "#fef3c7") }
}

struct NudgeChip: View {
    let nudge: NudgeItem; let colorIndex: Int
    private let colors: [(Color, Color)] = [(Color(hex: "#005f52"), Color(hex: "#f0fdfa")), (Color(hex: "#1d4ed8"), Color(hex: "#dbeafe")), (Color(hex: "#d97706"), Color(hex: "#fef3c7"))]
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "bolt.fill").font(.system(size: 11)).foregroundColor(fg)
            Text(nudge.msg).font(.system(size: 12, weight: .medium)).foregroundColor(fg).lineLimit(1)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(bg).clipShape(RoundedRectangle(cornerRadius: AppRadius.round))
    }
    private var fg: Color { colors[colorIndex % colors.count].0 }
    private var bg: Color { colors[colorIndex % colors.count].1 }
}

struct InsightCard: View {
    let icon: String; let iconBg: Color; let iconFg: Color
    let tag: String; let title: String; let desc: String; let buttonText: String
    let onTap: () -> Void
    @State private var tapped = false
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8).fill(iconBg).frame(width: 36, height: 36)
                    Image(systemName: icon).foregroundColor(iconFg).font(.system(size: 16))
                }
                Text(tag).font(.system(size: 10, weight: .bold)).foregroundColor(iconFg).tracking(0.5)
                Spacer()
            }
            Text(title).font(.system(size: 15, weight: .bold))
            Text(desc).font(.system(size: 13)).foregroundColor(.secondary).fixedSize(horizontal: false, vertical: true)
            Button(action: { Haptic.medium(); tapped = true; onTap(); DispatchQueue.main.asyncAfter(deadline: .now() + 2) { tapped = false } }) {
                HStack {
                    Text(tapped ? "Processing…" : buttonText).font(.system(size: 13, weight: .semibold))
                    if !tapped { Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold)) }
                    else { ProgressView().progressViewStyle(.circular).scaleEffect(0.7) }
                }
                .foregroundColor(tapped ? .secondary : Color(hex: "#005f52"))
            }
            .disabled(tapped)
        }
        .padding(16).background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.large)).cardShadow()
    }
}

struct DashboardSkeletonView: View {
    var body: some View {
        VStack(spacing: 16) {
            ForEach(0..<5, id: \.self) { _ in
                RoundedRectangle(cornerRadius: AppRadius.large)
                    .fill(Color(.systemGray5)).frame(height: 100).shimmer()
            }
        }
        .padding(.horizontal, 16).padding(.top, 20)
    }
}
