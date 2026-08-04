import Foundation

// MARK: - API Response Models

// Backend wraps every response in { success, data, timestamp }
struct BackendEnvelope<T: Codable>: Codable {
    let success: Bool
    let data: T
}

// Decodable-only version for use in perform<T: Decodable>
struct BackendEnvelopeDecoder<T: Decodable>: Decodable {
    let success: Bool
    let data: T
}

struct LoginResponse: Codable {
    let token: String
    let refreshToken: String?
    let user: LegacyUserData
}

// Legacy login returns { userId, name, email, role }
struct LegacyUserData: Codable {
    let userId: Int
    let name: String
    let email: String
    let role: String?
}

// Register response — backend returns UUID as "id", not "userId"
struct RegisterResponse: Codable {
    let accessToken: String
    let refreshToken: String?
    let user: RegisteredUser

    struct RegisteredUser: Codable {
        let id: String?          // UUID from backend /auth/register
        let name: String?
        let email: String?
        let role: String?
    }
}

// Full user profile from /auth/profile
struct FullUserData: Codable {
    let userId: String?
    let name: String
    let email: String?
    let role: String?
    let healthScore: Int?
    let netWorth: Double?
    let riskProfile: String?
    let nightLockEnabled: Bool?
    let nightLockStart: String?
    let nightLockEnd: String?
    let isEmergencyHeirMode: Bool?
    let nomineeName: String?
    let nomineePhone: String?
    let nomineeRelation: String?

    enum CodingKeys: String, CodingKey {
        case userId = "id"
        case name, email, role
        case healthScore = "health_score"
        case netWorth = "net_worth"
        case riskProfile = "riskProfile"
        case nightLockEnabled = "nightLockEnabled"
        case nightLockStart = "nightLockStart"
        case nightLockEnd = "nightLockEnd"
        case isEmergencyHeirMode = "isEmergencyHeirMode"
        case nomineeName = "nomineeName"
        case nomineePhone = "nomineePhone"
        case nomineeRelation = "nomineeRelation"
    }
}

struct UserData: Codable {
    let userId: Int
    let name: String
    var healthScore: Int?
    init(userId: Int, name: String) { self.userId = userId; self.name = name }
    var nightLockEnabled: Bool?
    var nightLockStart: String?
    var nightLockEnd: String?
    var nominee: NomineeData?

    enum CodingKeys: String, CodingKey {
        case userId, name
        case healthScore = "health_score"
        case nightLockEnabled = "night_lock_enabled"
        case nightLockStart = "night_lock_start"
        case nightLockEnd = "night_lock_end"
        case nominee
    }
}

struct NomineeData: Codable {
    var name: String
    var phone: String
    var relation: String
    var isEmergencyHeir: Bool

    enum CodingKeys: String, CodingKey {
        case name, phone, relation, isEmergencyHeir
    }
}

struct NomineeInput {
    var name: String = "Sunita Mehta"
    var phone: String = "+919876543210"
    var relation: String = "Spouse"
    var isEmergencyHeir: Bool = false
}

struct ProfileResponse: Codable {
    let user: UserData?
}

struct DashboardResponse: Codable {
    let user: DashboardUserInfo?
    let summary: DashboardSummary?
    let transactions: [Transaction]?
    let goals: [GoalItem]?
    let unreadNotifications: Int?
}

struct DashboardUserInfo: Codable {
    let id: String?
    let name: String?
    let email: String?
    let healthScore: Int?
    let riskProfile: String?
    let netWorth: Double?
    let isEmergencyHeirMode: Bool?
    let nightLockEnabled: Bool?
    let nightLockStart: String?
    let nightLockEnd: String?
    let nomineeName: String?
    let nomineePhone: String?
    let nomineeRelation: String?

    enum CodingKeys: String, CodingKey {
        case id, name, email, riskProfile, netWorth
        case healthScore = "health_score"
        case isEmergencyHeirMode = "isEmergencyHeirMode"
        case nightLockEnabled, nightLockStart, nightLockEnd
        case nomineeName, nomineePhone, nomineeRelation
    }
}

struct DashboardSummary: Codable {
    let totalAssets: Double?
    let totalLiabilities: Double?
    let netWorth: Double?
    let investedAmount: Double?
    let totalGainLoss: Double?
}

struct Transaction: Codable, Identifiable {
    let id: String?
    let type: String  // "credit" | "debit"
    let amount: Double
    let date: String
    let description: String?

    enum CodingKeys: String, CodingKey {
        case id, type, amount, date, description
    }
}

struct GoalItem: Codable, Identifiable {
    let id: String?          // UUID from backend
    var title: String
    var targetAmount: Double?
    var currentAmount: Double?
    var monthlyContrib: Double?
    var deadline: String?
    var status: String?
    var progress: Int?       // mapped from progressPct
    var progressPct: Double?
    var onTrack: Bool?
    var icon: String?
    var badge: String?
    var description: String?

    enum CodingKeys: String, CodingKey {
        case id, title, deadline, status, icon, badge, description
        case targetAmount, currentAmount, monthlyContrib
        case progress      // client-side alias populated from progressPct
        case progressPct
        case onTrack
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id            = try c.decodeIfPresent(String.self, forKey: .id)
        title         = try c.decode(String.self, forKey: .title)
        targetAmount  = try c.decodeIfPresent(Double.self, forKey: .targetAmount)
        currentAmount = try c.decodeIfPresent(Double.self, forKey: .currentAmount)
        monthlyContrib = try c.decodeIfPresent(Double.self, forKey: .monthlyContrib)
        deadline      = try c.decodeIfPresent(String.self, forKey: .deadline)
        status        = try c.decodeIfPresent(String.self, forKey: .status)
        icon          = try c.decodeIfPresent(String.self, forKey: .icon)
        badge         = try c.decodeIfPresent(String.self, forKey: .badge)
        description   = try c.decodeIfPresent(String.self, forKey: .description)
        onTrack       = try c.decodeIfPresent(Bool.self, forKey: .onTrack)
        // Map progressPct → progress
        let rawPct = try c.decodeIfPresent(Double.self, forKey: .progressPct)
        let rawProgress = try c.decodeIfPresent(Int.self, forKey: .progress)
        progress = rawProgress ?? rawPct.map { Int($0) }
        progressPct = rawPct
    }
}

struct NewsResponse: Codable {
    let articles: [NewsArticle]?
}

struct NewsArticle: Codable, Identifiable {
    var id: String { headline }
    let category: String
    let headline: String
    let time: String
    let impact: String
    let tag: String
    let source: String?
}

struct ComplianceResponse: Codable {
    let simulationBanner: String?

    enum CodingKeys: String, CodingKey {
        case simulationBanner = "simulation_banner"
    }
}

struct AssetItem: Codable, Identifiable {
    let id: Int?
    var label: String
    var value: Double
    var trend: String?

    enum CodingKeys: String, CodingKey {
        case id, label, value, trend
    }
}

struct FraudActionResponse: Codable {
    let decision: String
    let riskScore: Double?
    let message: String?
    let triggeredSignals: [SignalItem]?

    enum CodingKeys: String, CodingKey {
        case decision
        case riskScore = "risk_score"
        case message
        case triggeredSignals = "triggered_signals"
    }
}

struct SignalItem: Codable {
    let triggered: Bool
    let reason: String?
    let label: String?
    let pts: Int?
}

struct RiskHistoryResponse: Codable {
    let entries: [RiskEntry]?
}

struct RiskEntry: Codable {
    let decision: String
    let actionType: String?
    let amount: Double?
    let userId: String?
    let riskScore: Double?
    let timestamp: String?
    let signalReasons: [String]?

    enum CodingKeys: String, CodingKey {
        case decision
        case actionType = "action_type"
        case amount
        case userId = "user_id"
        case riskScore = "risk_score"
        case timestamp
        case signalReasons = "signal_reasons"
    }
}

struct ChatResponse: Codable {
    let reply: String?
    let response: String?

    var text: String { reply ?? response ?? "" }
}

struct PortfolioHistoryResponse: Codable {
    let chartData: [ChartBarData]?
    let holdings: [HoldingItem]?
    let totalAssets: String?
}

struct ChartBarData: Codable {
    let month: String
    let height: String
}

struct HoldingItem: Codable, Identifiable {
    let id: String
    let name: String
    let code: String?
    let type: String
    let value: String
    let `return`: String
    let status: String
    let statusClass: String?

    enum CodingKeys: String, CodingKey {
        case id, name, code, type, value
        case `return` = "return"
        case status, statusClass
    }
}

struct NetWorthProfileResponse: Codable {
    let netWorthTrend: String?
}

struct AggregatorResponse: Codable {
    let linkedAccounts: [LinkedAccount]?

    enum CodingKeys: String, CodingKey {
        case linkedAccounts = "linked_accounts"
    }
}

struct LinkedAccount: Codable, Identifiable {
    var id: String { bank + account }
    let bank: String
    let type: String
    let account: String
    let balance: Double?
}

struct GoalProjectionResponse: Codable {
    let projectedMonths: Int?

    enum CodingKeys: String, CodingKey {
        case projectedMonths = "projected_months"
    }
}
